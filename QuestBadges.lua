-- Bagsy: quest item badges.
--
-- The game marks quest items with a gold border (and items that start a quest with "!"), and the
-- gold border stays whether you still need the item, have enough, or finished the quest long ago.
-- Bagsy checks each quest item against every quest in your log (titles, objectives, descriptions,
-- and items a quest gives you to use) and shows one of three states:
--   still needed   Blizzard's gold border, unchanged; plus a gold "?" while an objective is
--                  still counting it (e.g. "Gnoll Paw: 3/8")
--   enough         green border + checkmark: every objective naming it is done (an item only in
--                  a quest's text, e.g. one to deliver: that quest is complete)
--   not needed     red border + "?": no quest in the log mentions it; tooltip says it's safe
--                  to remove
-- Items that start a quest ("!") are left alone.
--
-- Ordinary items an objective counts (a reagent, meat, cloth: "Crisp Spider Meat: 2/5") get the
-- same treatment while that quest is in your log: a gold border and "?" while you're collecting,
-- green and a checkmark once you have enough. They're matched by their exact name in an item
-- objective only, and never get the red "safe to remove" badge.
--
-- Quest progress: for an item an objective counts (e.g. "Gnoll Paw: 8/15"), the stack number in
-- the corner shows that progress instead, "8/15", in green once it's complete. Blizzard's own
-- count is made transparent while Bagsy's shows; the numbers are the quest log's own.
--
-- Read only: the badge and red border are Bagsy's own textures on the button. Blizzard's gold
-- border is only made transparent while Bagsy's red one shows (SetAlpha on the texture region;
-- no script runs). The tooltip line goes through TooltipDataProcessor, which Blizzard runs in
-- isolation for addons.

local _, ns = ...
local L = ns.L

L.NO_QUEST_TOOLTIP = "No quest in your log needs this item. It's safe to remove."
L.ENOUGH_TOOLTIP = "You have enough of this for your quests. Ready to turn in."

local quests = {}            -- { text, objectives = { { text, finished } }, complete, useItem }
local wanted = {}            -- item name (lower case) -> { have, need, done } from item objectives
local ready = false          -- the quest log has reported at least once
local itemState = {}         -- itemID -> "enough" | "unneeded", for the tooltip

local STATES = {
	collecting = { art = "BadgeInProgress", keepGold = true }, -- badge only; Blizzard's gold border stays
	collectingPlain = { art = "BadgeInProgress", r = 1, g = 0.82, b = 0 }, -- an ordinary item: our gold border
	unneeded = { art = "BadgeNoQuest", r = 1, g = 0.22, b = 0.15 },
	enough = { atlas = "common-icon-checkmark", fallback = [[Interface\RaidFrame\ReadyCheck-Ready]], r = 0.3, g = 1, b = 0.3 },
}
local overlays = setmetatable({}, { __mode = "k" }) -- button -> { border, badge }

local function Enabled()
	return ns.db and ns.db.markUnneededQuestItems
end

--------------------------------------------------------------------------------
-- What the quest log needs
--------------------------------------------------------------------------------

-- The item an objective counts, from its text: "Crisp Spider Meat: 2/5" (or "2/5 Crisp Spider
-- Meat"). nil when the text has no count.
local function ObjectiveItem(text)
	return text:match("^(.-):%s*%d+%s*/%s*%d+%s*$") or text:match("^%d+%s*/%s*%d+%s+(.-)%s*$")
end

-- Adds an item objective to `wanted`. An item two quests count is still being collected while
-- either needs more; the corner shows the first that does.
local function Want(list, objective)
	if objective.type and objective.type ~= "item" then
		return
	end
	local name = ObjectiveItem(objective.text)
	local need = objective.need
	if not (name and name ~= "" and need and need > 0) then
		return
	end
	local entry = { have = objective.finished and need or (objective.have or 0), need = need, done = objective.finished }
	local old = list[name]
	if not old or (old.done and not entry.done) then
		list[name] = entry
	end
end

local function RebuildQuestText()
	local list, want = {}, {}
	local count = C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries() or 0
	for index = 1, count do
		local info = C_QuestLog.GetInfo(index)
		if info and not info.isHeader then
			local parts = { info.title or "" }
			local ok, description, objectivesText = pcall(GetQuestLogQuestText, index)
			if ok then
				parts[#parts + 1] = description or ""
				parts[#parts + 1] = objectivesText or ""
			end
			local quest = { objectives = {} }
			if info.questID and C_QuestLog.GetQuestObjectives then
				for _, objective in ipairs(C_QuestLog.GetQuestObjectives(info.questID) or {}) do
					local text = (objective.text or ""):lower()
					parts[#parts + 1] = text
					local entry = {
						text = text,
						type = objective.type,
						finished = objective.finished and true or false,
						have = objective.numFulfilled,
						need = objective.numRequired,
					}
					quest.objectives[#quest.objectives + 1] = entry
					Want(want, entry)
				end
			end
			if info.questID and C_QuestLog.IsComplete then
				quest.complete = C_QuestLog.IsComplete(info.questID) and true or false
			else
				quest.complete = info.isComplete and true or false
			end
			if GetQuestLogSpecialItemInfo then
				local link = GetQuestLogSpecialItemInfo(index)
				quest.useItem = link and C_Item.GetItemInfoInstant(link) or nil
			end
			quest.text = table.concat(parts, "\n"):lower()
			list[#list + 1] = quest
		end
	end
	quests, wanted = list, want
end

-- How an item's name can appear in quest text. Quest text rarely spells out a delivery item's
-- full name ("A Letter to Grelin Whitebeard" is "this letter to Grelin Whitebeard"), so besides
-- the exact name, the name without a leading article counts, and so does a quest that names all
-- of the item's distinctive words. This errs toward "needed": a quest item wrongly called safe
-- to remove is the mistake that costs a player something.
local COMMON = { with = true, from = true, this = true, that = true, into = true, your = true, of = true }

local function NameMatcher(name)
	local core = name:gsub("^an? ", ""):gsub("^the ", "")
	local words = {}
	for word in core:gmatch("[%a']+") do
		word = word:gsub("'s$", "")
		if #word >= 4 and not COMMON[word] then
			words[#words + 1] = word
		end
	end
	return { name = name, core = core, words = words }
end

local function Names(text, item)
	return text:find(item.name, 1, true) ~= nil or text:find(item.core, 1, true) ~= nil
end

local function Mentions(text, item)
	if Names(text, item) then
		return true
	end
	if #item.words == 0 then
		return false
	end
	for _, word in ipairs(item.words) do
		if not text:find(word, 1, true) then
			return false
		end
	end
	return true
end

-- "needed", "enough" or "unneeded" for an item, by name and ID, against the quest log; plus the
-- objective that counts it (have / need), when there is one: the first unfinished one, or else
-- the first finished one.
local function StateFor(name, id)
	local item = NameMatcher(name)
	local mentioned, state, progress = false, nil, nil
	for _, quest in ipairs(quests) do
		if quest.useItem == id then
			return "needed" -- a quest gave it to you to use
		end
		if Mentions(quest.text, item) then
			mentioned = true
			local inObjective = false
			for _, objective in ipairs(quest.objectives) do
				if Names(objective.text, item) then
					inObjective = true
					local counted = objective.need and objective.need > 0
					if not objective.finished then
						state = "needed"
						if counted and (not progress or progress.done) then
							progress = { have = objective.have or 0, need = objective.need }
						end
					elseif counted and not progress then
						progress = { have = objective.need, need = objective.need, done = true }
					end
				end
			end
			if not inObjective and not quest.complete then
				state = "needed" -- e.g. an item to deliver: needed until the quest is complete
			end
		end
	end
	if not mentioned then
		return "unneeded"
	end
	return state or "enough", progress
end

-- Whether an item objective in your quest log counts this item, by name (Categories.lua files
-- such items under Quest while the quest lasts).
function ns.QuestCounts(name)
	return name ~= nil and wanted[name:lower()] ~= nil
end

-- An ordinary item that an item objective in the log counts: "collectingPlain" or "enough", the
-- progress, or nil.
local function PlainState(name)
	local want = wanted[name]
	if not want then
		return nil
	end
	local done = want.done or want.have >= want.need
	return done and "enough" or "collectingPlain", { have = want.have, need = want.need, done = done }
end

-- The state of a quest item (gold border, not "!") or of an ordinary item a quest objective
-- counts; nil for anything else.
local ItemState

-- The quest state of a bag or bank slot (Bank.lua takes the needed ones out of the bank).
function ns.QuestItemState(bag, slot)
	return (ItemState(bag, slot))
end

function ItemState(bag, slot)
	local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
	if quest and quest.questID then
		return nil -- starts a quest: Blizzard's "!"
	end
	local isQuestItem = quest and quest.isQuestItem
	if not isQuestItem and not next(wanted) then
		return nil
	end
	local info = C_Container.GetContainerItemInfo(bag, slot)
	local id = info and info.itemID
	if not id then
		return nil
	end
	local name = info.itemName or C_Item.GetItemNameByID(id)
	if not name or name == "" then
		return nil -- not loaded yet; checked again on the next update
	end
	if not isQuestItem then
		local state, progress = PlainState(name:lower())
		return state, state and id, progress
	end
	local state, progress = StateFor(name:lower(), id)
	return state, id, progress
end

--------------------------------------------------------------------------------
-- Badges
--------------------------------------------------------------------------------

local function Overlay(button)
	local o = overlays[button]
	if o then
		return o
	end
	o = {}
	o.border = button:CreateTexture(nil, "OVERLAY", nil, 2)
	o.border:SetTexture(TEXTURE_ITEM_QUEST_BORDER)
	o.border:SetDesaturated(true)
	if button.IconQuestTexture then
		o.border:SetAllPoints(button.IconQuestTexture)
	else
		o.border:SetAllPoints(button)
	end
	o.badge = button:CreateTexture(nil, "OVERLAY", nil, 6)
	o.badge:SetSize(18, 18)
	o.badge:SetPoint("TOPLEFT", button, "TOPLEFT", -1, 1)
	o.border:Hide()
	o.badge:Hide()
	overlays[button] = o
	return o
end

-- Whether a button shows quest progress in its corner (Categories.lua leaves those alone).
function ns.QuestProgressShown(button)
	local o = overlays[button]
	return o ~= nil and o.progress ~= nil and o.progress:IsShown()
end

-- "8/15" in the stack corner, over Blizzard's count (made transparent meanwhile).
local function SetProgress(button, progress)
	local o = overlays[button]
	if progress then
		o = Overlay(button)
		if not o.progress then
			o.progress = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
			o.progress:SetJustifyH("RIGHT")
			if button.Count then
				o.progress:SetPoint("BOTTOMRIGHT", button.Count, "BOTTOMRIGHT", 0, 0)
			else
				o.progress:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
			end
		end
		o.progress:SetText(("%d/%d"):format(math.min(progress.have, progress.need), progress.need))
		if progress.done or progress.have >= progress.need then
			o.progress:SetTextColor(0.4, 1, 0.4)
		else
			o.progress:SetTextColor(1, 1, 1)
		end
		o.progress:Show()
		if button.Count then
			button.Count:SetAlpha(0)
		end
	elseif o and o.progress and o.progress:IsShown() then
		o.progress:Hide()
		if button.Count then
			button.Count:SetAlpha(1)
		end
	end
end

local function SetState(button, state)
	local look = state and STATES[state]
	if look then
		local o = Overlay(button)
		if look.art then
			ns.SetArt(o.badge, look.art)
		elseif not o.badge:SetAtlas(look.atlas) then
			o.badge:SetTexture(look.fallback)
			o.badge:SetTexCoord(0, 1, 0, 1)
		end
		o.badge:SetSize(look.art and 18 or 16, look.art and 18 or 16)
		o.badge:Show()
		if look.keepGold then
			o.border:Hide()
			if button.IconQuestTexture then
				button.IconQuestTexture:SetAlpha(1)
			end
		else
			o.border:SetVertexColor(look.r, look.g, look.b)
			o.border:Show()
			if button.IconQuestTexture then
				button.IconQuestTexture:SetAlpha(0) -- Bagsy's coloured border replaces the gold one
			end
		end
	elseif overlays[button] then
		overlays[button].border:Hide()
		overlays[button].badge:Hide()
		if button.IconQuestTexture then
			button.IconQuestTexture:SetAlpha(1)
		end
	end
end

-- Badge and progress for one button showing bag, slot (bag items here, bank items Bank.lua).
local function Mark(button, bag, slot)
	local on = Enabled() and ready
	local showProgress = ready and ns.db and ns.db.showQuestProgress
	local state, id, progress = nil, nil, nil
	if on or showProgress then
		state, id, progress = ItemState(bag, slot)
	end
	SetProgress(button, showProgress and progress or nil)
	if not on then
		state = nil
	elseif state == "needed" and progress and not progress.done then
		state = "collecting"
	end
	SetState(button, state)
	if id and (state == "enough" or state == "unneeded") then
		itemState[id] = state
	end
end
ns.MarkQuestItem = Mark

function ns:UpdateQuestBadges()
	local F = ns.frame
	if F and F:IsShown() then
		wipe(itemState)
		for _, button in F:EnumerateValidItems() do
			Mark(button, button:GetBagID(), button:GetID())
		end
	end
	if ns.UpdateBankMarks then
		ns:UpdateBankMarks() -- Bank.lua
	end
end

--------------------------------------------------------------------------------
-- Tooltip
--------------------------------------------------------------------------------

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
		local state = Enabled() and data and data.id and itemState[data.id]
		if not (state and tooltip.AddLine) then
			return
		end
		if state == "unneeded" then
			tooltip:AddLine(L.NO_QUEST_TOOLTIP, 1, 0.35, 0.3, true)
		else
			tooltip:AddLine(L.ENOUGH_TOOLTIP, 0.35, 1, 0.35, true)
		end
	end)
end

--------------------------------------------------------------------------------
-- Updates
--------------------------------------------------------------------------------

local queued = false
local function Queue()
	if queued then
		return
	end
	queued = true
	RunNextFrame(function()
		queued = false
		ns:UpdateQuestBadges()
	end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("QUEST_LOG_UPDATE")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("GET_ITEM_INFO_RECEIVED")
events:SetScript("OnEvent", function(_, event)
	if event == "QUEST_LOG_UPDATE" then
		ready = true
		RebuildQuestText()
	end
	Queue()
end)

ns:On("SettingsChanged", function(key)
	if key == "markUnneededQuestItems" or key == "showQuestProgress" then
		ns:UpdateQuestBadges()
	end
end)

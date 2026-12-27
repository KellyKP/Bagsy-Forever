-- Bagsy: the "By type" layout's sorting.
--
-- Sections by what an item is, not which bag holds it: Quest, Equipment, Consumables, Trade Goods,
-- Ammo, Keys, Junk, Other, then the empty slots. Items stay in their real bags; only the game's
-- own item buttons are arranged, so drag and drop, use, tooltips and the controller work as ever.
--
-- Held steady: the sort is taken when the window opens and kept while it stays open, so looting
-- never shifts things under the cursor. A new item shows where the empty slot it filled was; a
-- used-up item leaves an empty slot in place. The next time the window opens, everything is
-- sorted again. If items swap slots while it's open (Clean Up Bags, a bag swap), the sort is
-- taken again at once.
--
-- Unify stacks (ns.db.unifyStacks, any layout): several stacks of one stackable item show as one
-- button with the total in its corner. By bag merges within each bag; By type and Unified merge
-- across all bags. The extra stacks are tucked invisible under the one shown (Sections.lua). The
-- groups come from the held-steady snapshot too; a stack dragged out of a unified slot (or looted)
-- into a slot that was empty joins its group at once, and a slot it leaves shows as empty.
--
-- Read only: categories come from the game's item data (C_Container, C_Item). Bagsy's total is
-- its own font string on the button; Blizzard's own count is only made transparent. The tooltip
-- lines go through TooltipDataProcessor, which runs addon callbacks isolated from Blizzard's
-- tooltip code.

local _, ns = ...
local L = ns.L

L.LAYOUT_BYTYPE = "By type"
L.CAT_QUEST = "Quest"
L.CAT_EQUIPMENT = "Equipment"
L.CAT_CONSUMABLE = "Consumables"
L.CAT_TRADE = "Trade Goods"
L.CAT_AMMO = "Ammo"
L.CAT_KEYS = "Keys"
L.CAT_JUNK = "Junk"
L.CAT_OTHER = "Other"
L.CAT_EMPTY = "Empty slots"
L.TIP_IN = "In %s"
L.TIP_SLOTS = "|TInterface\\Buttons\\Button-Backpack-Up:0|t Uses %d bag spaces"
L.NOMOVE_ALERT = "Unified stacks can't be moved. Turn off Unify stacks to rearrange them."

-- In this order, top to bottom.
ns.CATEGORIES = {
	{ id = "quest", label = L.CAT_QUEST, icon = [[Interface\Icons\INV_Misc_Note_01]] },
	{ id = "equipment", label = L.CAT_EQUIPMENT, icon = [[Interface\Icons\INV_Chest_Chain]] },
	{ id = "consumable", label = L.CAT_CONSUMABLE, icon = [[Interface\Icons\INV_Potion_51]] },
	{ id = "trade", label = L.CAT_TRADE, icon = [[Interface\Icons\INV_Fabric_Linen_01]] },
	{ id = "ammo", label = L.CAT_AMMO, icon = [[Interface\Icons\INV_Ammo_Arrow_02]] },
	{ id = "keys", label = L.CAT_KEYS, icon = [[Interface\Icons\INV_Misc_Key_03]] },
	{ id = "junk", label = L.CAT_JUNK, icon = [[Interface\Icons\INV_Misc_Bone_01]] },
	{ id = "other", label = L.CAT_OTHER, icon = [[Interface\Icons\INV_Misc_QuestionMark]] },
	{ id = "empty", label = L.CAT_EMPTY, icon = [[Interface\PaperDoll\UI-Backpack-EmptySlot]] },
}

-- Item classes (Enum.ItemClass): 0 consumable, 2 weapon, 4 armor, 5 reagent, 6 projectile,
-- 7 trade goods, 12 quest, 13 key.
local CLASS_CATEGORY = { [0] = "consumable", [2] = "equipment", [4] = "equipment", [5] = "trade", [6] = "ammo",
	[7] = "trade", [12] = "quest", [13] = "keys" }

-- One slot's category and sort key ("empty" for an empty slot).
local Classify

-- An item's By type category id (Bank.lua deposits a whole category).
function ns.SlotCategory(bag, slot)
	local c = Classify(bag, slot)
	return c and c.cat
end

function Classify(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) then
		return { cat = "empty", key = string.format("%03d%03d", bag + 10, slot) }
	end
	local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(info.itemID)
	local quest = C_Container.GetContainerItemQuestInfo(bag, slot)
	local name = (info.hyperlink and info.hyperlink:match("%[(.-)%]")) or info.itemName
	local cat
	if (quest and (quest.isQuestItem or quest.questID)) or classID == 12 then
		cat = "quest"
	elseif ns.QuestCounts and ns.QuestCounts(name) then
		cat = "quest" -- an ordinary item a quest in your log asks for: here while the quest lasts
	elseif ns.IsKeyring(bag) or classID == 13 then
		cat = "keys"
	elseif info.quality == 0 then
		cat = "junk"
	else
		cat = CLASS_CATEGORY[classID] or "other"
	end
	name = name or tostring(info.itemID)
	local maxStack = C_Item.GetItemMaxStackSizeByID and C_Item.GetItemMaxStackSizeByID(info.itemID)
	return {
		cat = cat,
		item = info.itemID,
		-- Better quality first, then by name; the same item together.
		key = string.format("%d%s%010d", 9 - (info.quality or 1), name:lower(), info.itemID),
		stack = (maxStack and maxStack > 1) or (info.stackCount or 1) > 1,
	}
end

--------------------------------------------------------------------------------
-- The held-steady sort
--------------------------------------------------------------------------------

local snapshot -- [bag][slot] = Classify result, while the window is open

function ns.ResetCategorySort()
	snapshot = nil
end

local function TakeSnapshot(bags, byBag)
	snapshot = {}
	for _, bag in ipairs(bags) do
		snapshot[bag] = {}
		for _, button in ipairs(byBag[bag]) do
			local slot = button:GetID()
			snapshot[bag][slot] = Classify(bag, slot)
		end
	end
end

-- Items that swapped slots (a different item where one was) mean the snapshot no longer fits.
-- Looting into an empty slot or using up a stack doesn't count: those stay where they were.
local function SnapshotStale(bags, byBag)
	for _, bag in ipairs(bags) do
		local saved = snapshot[bag]
		if not saved then
			return true
		end
		for _, button in ipairs(byBag[bag]) do
			local slot = button:GetID()
			local was = saved[slot]
			if not was then
				return true
			end
			local info = C_Container.GetContainerItemInfo(bag, slot)
			local now = info and info.itemID
			if now and was.item and now ~= was.item then
				return true
			end
		end
	end
	return false
end

local function EnsureSnapshot(bags, byBag)
	if not snapshot or SnapshotStale(bags, byBag) then
		TakeSnapshot(bags, byBag)
	end
end

--------------------------------------------------------------------------------
-- Unify stacks
--------------------------------------------------------------------------------

ns.unifiedGroups = setmetatable({}, { __mode = "k" }) -- the stack shown -> all the group's stacks

-- Start of every layout pass: forget the last pass's groups.
function ns.ResetUnifyGroups()
	wipe(ns.unifiedGroups)
	wipe(ns.buttonCategory)
end

local function HasItem(button)
	local info = C_Container.GetContainerItemInfo(button:GetBagID(), button:GetID())
	return info ~= nil and info.itemID ~= nil
end

-- The grouping key of a slot (an item ID, for stackable items), from the snapshot. A slot that was
-- empty when the window opened and now holds a stack of an item that already has stacks here
-- joins them at once. Other new items keep their empty slot's place.
local function GroupKeys(buttons)
	local known = {}
	for _, button in ipairs(buttons) do
		local s = snapshot[button:GetBagID()] and snapshot[button:GetBagID()][button:GetID()]
		if s and s.stack and s.item then
			known[s.item] = true
		end
	end
	return function(button)
		local s = snapshot[button:GetBagID()] and snapshot[button:GetBagID()][button:GetID()]
		if not s then
			return nil, nil
		end
		if s.cat ~= "empty" then
			return s.stack and s.item or nil, s
		end
		local live = Classify(button:GetBagID(), button:GetID())
		if live.item and live.stack and known[live.item] then
			return live.item, live
		end
		return nil, s
	end
end

-- A group's stacks that still hold something, and the slots emptied since the window opened (a
-- stack dragged out, say): those leave the group and show as empty slots. A group with nothing
-- left keeps one empty slot in its place.
local function SplitEmptied(buttons)
	if #buttons < 2 then
		return buttons, {}
	end
	local full, emptied = {}, {}
	for _, b in ipairs(buttons) do
		if HasItem(b) then
			full[#full + 1] = b
		else
			emptied[#emptied + 1] = b
		end
	end
	if #full == 0 then
		return buttons, {}
	end
	return full, emptied
end

-- Shows one stack of a group (the first that still holds something) and tucks the rest under it.
local function ShowGroup(buttons, tuck)
	if #buttons < 2 then
		return buttons[1]
	end
	local rep = buttons[1]
	for _, b in ipairs(buttons) do
		if HasItem(b) then
			rep = b
			break
		end
	end
	local others = {}
	for _, b in ipairs(buttons) do
		if b ~= rep then
			others[#others + 1] = b
		end
	end
	tuck(others, rep)
	ns.unifiedGroups[rep] = buttons
	return rep
end

-- By bag and Unified: `buttons` (in their usual order) with each item's stacks merged into one, at
-- the first stack's place; emptied stacks show at their own place. Returns the buttons to show.
function ns.UnifyButtons(bags, byBag, buttons, tuck)
	if not ns.db.unifyStacks then
		return buttons
	end
	EnsureSnapshot(bags, byBag)
	local KeyOf = GroupKeys(buttons)
	local entries, groupOf = {}, {}
	for _, button in ipairs(buttons) do
		local key = KeyOf(button)
		local entry = key and groupOf[key]
		if entry then
			table.insert(entry, button)
		else
			entry = { button }
			entries[#entries + 1] = entry
			if key then
				groupOf[key] = entry
			end
		end
	end
	local anchorOf, freed = {}, {}
	for _, entry in ipairs(entries) do
		local members, emptied = SplitEmptied(entry)
		anchorOf[entry[1]] = members
		for _, b in ipairs(emptied) do
			freed[b] = true
		end
	end
	local shown = {}
	for _, button in ipairs(buttons) do
		local members = anchorOf[button]
		if members then
			shown[#shown + 1] = ShowGroup(members, tuck)
		elseif freed[button] then
			shown[#shown + 1] = button
		end
	end
	return shown
end

--------------------------------------------------------------------------------
-- By type
--------------------------------------------------------------------------------

-- Lays out the item buttons by category. Returns the content height. Tools from the bag layout
-- (Sections.lua): Place(buttons, startIndex, top), Park(buttons), Tuck(buttons, under),
-- Header(cat, count) -> header, content.
function ns.LayoutByType(bags, byBag, tools)
	EnsureSnapshot(bags, byBag)
	local unify = ns.db.unifyStacks
	local entries = {} -- [cat] = { { buttons = {...}, key = } }
	local groupOf = {} -- unify: [cat .. itemID] = entry
	local all = {}
	for _, bag in ipairs(bags) do
		for _, button in ipairs(byBag[bag]) do
			all[#all + 1] = button
		end
	end
	local KeyOf = GroupKeys(all)
	local joiners = {} -- added after the snapshot's own stacks, so a group keeps its place
	for _, bag in ipairs(bags) do
		local lockedKeyring = ns.IsKeyring(bag) and not ns.KeyringShown()
		local hidden = lockedKeyring or ns.IsCollapsed(bag) -- Blizzard's own collapse still applies
		for _, button in ipairs(byBag[bag]) do
			local s = snapshot[bag][button:GetID()]
			local joinKey, live = KeyOf(button)
			if hidden or (s.cat == "empty" and ns.IsKeyring(bag)) then
				tools.Park({ button }) -- a keyring's empty slots would flood Empty slots
			elseif unify and s.cat == "empty" and joinKey then
				joiners[#joiners + 1] = { button = button, key = live.cat .. joinKey, s = s }
			else
				entries[s.cat] = entries[s.cat] or {}
				local groupKey = unify and s.stack and s.item and (s.cat .. s.item)
				local entry = groupKey and groupOf[groupKey]
				if entry then
					table.insert(entry.buttons, button)
				else
					entry = { buttons = { button }, key = s.key }
					table.insert(entries[s.cat], entry)
					if groupKey then
						groupOf[groupKey] = entry
					end
				end
			end
		end
	end
	for _, joiner in ipairs(joiners) do
		local entry = groupOf[joiner.key]
		if entry then
			table.insert(entry.buttons, joiner.button)
		else
			entries.empty = entries.empty or {}
			table.insert(entries.empty, { buttons = { joiner.button }, key = joiner.s.key })
		end
	end
	for cat, list in pairs(entries) do
		if cat ~= "empty" then
			for _, entry in ipairs(list) do
				local members, emptied = SplitEmptied(entry.buttons)
				entry.buttons = members
				for _, b in ipairs(emptied) do
					entries.empty = entries.empty or {}
					table.insert(entries.empty, { buttons = { b }, key = string.format("%03d%03d", b:GetBagID() + 10, b:GetID()) })
				end
			end
		end
	end

	local y = 0
	for _, cat in ipairs(ns.CATEGORIES) do
		local list = entries[cat.id]
		if list and #list > 0 then
			table.sort(list, function(a, b)
				return a.key < b.key
			end)
			local slots = 0
			for _, entry in ipairs(list) do
				slots = slots + #entry.buttons
			end
			local header = tools.Header(cat, slots)
			header:SetPoint("TOPLEFT", tools.content, "TOPLEFT", -2, -y)
			y = y + ns.M.HEADER_H + ns.M.HEADER_GAP
			ns.sectionOrder[#ns.sectionOrder + 1] = cat.id
			if ns.IsCategoryCollapsed(cat.id) then
				for _, entry in ipairs(list) do
					tools.Park(entry.buttons)
				end
				y = y + ns.M.COLLAPSED_GAP - ns.M.HEADER_GAP
			else
				local buttons = {}
				for _, entry in ipairs(list) do
					buttons[#buttons + 1] = ShowGroup(entry.buttons, tools.Tuck)
				end
				tools.Place(buttons, 1, y)
				for _, b in ipairs(buttons) do
					ns.buttonCategory[b] = cat.id
				end
				ns.firstItemByBag[cat.id] = buttons[1]
				y = y + math.ceil(#buttons / ns.M.COLS) * ns.M.STEP - ns.M.GAP + ns.M.SECTION_GAP
			end
		end
	end
	return math.max(y - ns.M.SECTION_GAP, 0)
end

ns.buttonCategory = setmetatable({}, { __mode = "k" }) -- shown button -> its category (LB / RB)

--------------------------------------------------------------------------------
-- Folding a category away (per character)
--------------------------------------------------------------------------------

function ns.IsCategoryCollapsed(cat)
	return ns.cdb and ns.cdb.collapsedCategories and ns.cdb.collapsedCategories[cat] or false
end

function ns:ToggleCategory(cat)
	ns.cdb.collapsedCategories = ns.cdb.collapsedCategories or {}
	ns.cdb.collapsedCategories[cat] = not ns.cdb.collapsedCategories[cat] or nil
	ns:Relayout()
end

--------------------------------------------------------------------------------
-- Unified stack totals
--------------------------------------------------------------------------------

local totals = setmetatable({}, { __mode = "k" }) -- button -> Bagsy's count font string
local dimmed = setmetatable({}, { __mode = "k" }) -- buttons whose own count Bagsy made transparent

local function Total(buttons)
	local n = 0
	for _, b in ipairs(buttons) do
		local info = C_Container.GetContainerItemInfo(b:GetBagID(), b:GetID())
		n = n + (info and info.stackCount or 0)
	end
	return n
end

-- After the quest badges (which may show "8/15" in the same corner): each unified stack's total.
function ns:UpdateStackCounts()
	for _, button in ns.frame:EnumerateValidItems() do
		local group = ns.unifiedGroups[button]
		local fs = totals[button]
		if group and not ns.QuestProgressShown(button) then
			if not fs then
				fs = button:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
				fs:SetJustifyH("RIGHT")
				if button.Count then
					fs:SetPoint("BOTTOMRIGHT", button.Count, "BOTTOMRIGHT", 0, 0)
				else
					fs:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", -2, 2)
				end
				totals[button] = fs
			end
			fs:SetText(Total(group))
			fs:Show()
			if button.Count and not dimmed[button] then
				button.Count:SetAlpha(0)
				dimmed[button] = true
			end
		else
			if fs then
				fs:Hide()
			end
			if dimmed[button] then
				dimmed[button] = nil
				if button.Count and not ns.QuestProgressShown(button) then
					button.Count:SetAlpha(1)
				end
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Tooltip: which bags hold the item (outside By bag) and how many slots a unified item takes
--------------------------------------------------------------------------------

local function TooltipLines(tooltip, data)
	if not (ns.db and data and data.id and ns.frame and ns.frame:IsShown()) then
		return
	end
	local owner = tooltip.GetOwner and tooltip:GetOwner()
	if not owner then
		return
	end
	local names, seen, ours = {}, {}, false
	for _, button in ns.frame:EnumerateValidItems() do
		ours = ours or button == owner -- only for the bag window's own item buttons
		local bag = button:GetBagID()
		local info = C_Container.GetContainerItemInfo(bag, button:GetID())
		if info and info.itemID == data.id and not seen[bag] then
			seen[bag] = true
			names[#names + 1] = { key = ns.BagSortKey(bag), name = ns.GetBagDisplayName(bag) }
		end
	end
	if not ours or #names == 0 then
		return
	end
	if ns.db.layout ~= "separate" then -- in By bag, the section already says
		table.sort(names, function(a, b)
			return a.key < b.key
		end)
		local list = {}
		for i, n in ipairs(names) do
			list[i] = n.name
		end
		tooltip:AddLine(L.TIP_IN:format(table.concat(list, ", ")), 0.75, 0.75, 0.75)
	end
	local group = ns.unifiedGroups[owner]
	if group then
		tooltip:AddLine(L.TIP_SLOTS:format(#group), 0.75, 0.75, 0.75)
	end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, TooltipLines)
end

--------------------------------------------------------------------------------
-- When to sort again
--------------------------------------------------------------------------------

ns:On("Init", function()
	if ns.frame then
		ns.frame:HookScript("OnHide", ns.ResetCategorySort) -- next opening sorts again
	end
end)

ns:On("SettingsChanged", function(key)
	if key == "layout" or key == "unifyStacks" then
		snapshot = nil
	end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("BAG_CONTAINER_UPDATE") -- bags equipped, removed or swapped
events:SetScript("OnEvent", function()
	snapshot = nil
end)

-- Picking up a unified stack (A, or the mouse): a moved stack would only rejoin its group, so say
-- so as it happens, where the game shows its own errors. The game locks a slot when its item goes
-- on the cursor; X at the bank locks it too, but puts nothing on the cursor.
local pickup = CreateFrame("Frame")
pickup:RegisterEvent("ITEM_LOCK_CHANGED")
pickup:SetScript("OnEvent", function(_, _, bag, slot)
	if not (slot and ns.db and ns.db.unifyStacks and CursorHasItem()) then
		return
	end
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.isLocked) then
		return
	end
	for rep, group in pairs(ns.unifiedGroups) do
		if #group > 1 and rep:GetBagID() == bag and rep:GetID() == slot then
			UIErrorsFrame:AddMessage(L.NOMOVE_ALERT, 1, 0.13, 0.13)
			return
		end
	end
end)

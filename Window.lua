-- Bagsy: keeps the vanilla Combined Backpack window (borders, portrait, title, free count,
-- search) and takes over only the item layout:
--   * items are grouped into physical-bag sections (or one unified grid) and anchored exactly
--     where vanilla anchors them: on top of the MoneyFrame
--   * the bag buttons live in a dock that slides out of the window's left edge (Drawer.lua)
--   * small cleanup / settings buttons sit in the title bar next to the portrait
--
-- Controller rule: inside this window the vanilla prompt footer always owns A,
-- and it only acts on items and bag buttons. So every controller-facing control here is a
-- *vanilla* button: items, the dock's bag buttons, and the vanilla PortraitButton (Y = Blizzard's
-- bag menu, extended with Bagsy entries).
-- Bagsy's own buttons are mouse conveniences and are hidden from controller navigation.

local _, ns = ...
local L = ns.L

local M = {
	SLOT = 37,
	GAP = 5,
	STEP = 42,
	COLS = 10,           -- vanilla ContainerFrameCombinedBagsMixin:GetColumns()
	HEADER_H = 22,
	HEADER_GAP = 4,
	SECTION_GAP = 6,
	COLLAPSED_GAP = 4,
	DOCK_W = 78,         -- bag dock that slides out from the left edge
	DOCK_ROW = 56,       -- bag button + its name label
}
M.GRID_W = M.COLS * M.STEP - M.GAP
M.FRAME_W = M.GRID_W + 15 -- vanilla ContainerFrameCombinedBagsMixin:CalculateWidth() padding
ns.M = M

local F -- ContainerFrameCombinedBags, resolved at Init

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- Whole-image art: the files are padded to power-of-two sizes, so map only the real pixels.
function ns.SetArt(texture, name)
	local art = ns.ART[name]
	texture:SetTexture(ns.MEDIA .. name)
	texture:SetTexCoord(0, art.w / art.pw, 0, art.h / art.ph)
end

function ns.IsGamepadUI()
	return InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled() or false
end

function ns.IsActive()
	return F ~= nil and ContainerFrameSettingsManager and ContainerFrameSettingsManager:IsUsingCombinedBags()
end

--------------------------------------------------------------------------------
-- Content anchor
--------------------------------------------------------------------------------

local content

local settingsButton
local MoneyOffset, lastMoneyOffset -- the money row's height above the window's bottom (below)

-- Right end of the title bar, left of the close button when vanilla shows one (mouse UI).
local function AnchorSettingsButton()
	if not settingsButton then
		return
	end
	settingsButton:ClearAllPoints()
	local close = F.CloseButton
	if close and close:IsShown() then
		settingsButton:SetPoint("RIGHT", close, "LEFT", 0, 0)
	else
		settingsButton:SetPoint("TOPRIGHT", F, "TOPRIGHT", -6, -1)
	end
end

local function CreateChrome()
	-- Items anchor where vanilla anchors them (ContainerFrameCombinedBagsMixin:GetInitialItemAnchor).
	content = CreateFrame("Frame", nil, F)
	content:SetPoint("BOTTOMRIGHT", F.MoneyFrame, "TOPRIGHT", 0, 4)
	content:SetSize(M.GRID_W, 1)
	ns.content = content

	-- Another addon can move the money row after Bagsy's layout (when it adds its own line). Look
	-- four times a second while the window is open, and lay out again if it moved.
	local guard = CreateFrame("Frame", nil, F)
	local elapsedSince = 0
	guard:SetScript("OnUpdate", function(_, elapsed)
		elapsedSince = elapsedSince + elapsed
		if elapsedSince < 0.25 then
			return
		end
		elapsedSince = 0
		local offset = MoneyOffset()
		if offset and lastMoneyOffset and math.abs(offset - lastMoneyOffset) > 0.5 then
			ns:Relayout()
		end
	end)

	-- Settings cog in the title bar. Mouse: click. Controller: move onto it and press A (the focus
	-- watcher in Navigation.lua reads A itself; landing on it does nothing).
	settingsButton = CreateFrame("Button", nil, F)
	settingsButton:SetSize(22, 22)
	settingsButton:SetFrameLevel(F:GetFrameLevel() + 510) -- above the window's border (level 500)
	settingsButton:RegisterForClicks("LeftButtonUp")
	local art = settingsButton:CreateTexture(nil, "ARTWORK")
	art:SetAllPoints()
	ns.SetArt(art, "ButtonSettings")
	local hl = settingsButton:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	ns.SetArt(hl, "ButtonSettings")
	hl:SetBlendMode("ADD")
	hl:SetAlpha(0.35)
	settingsButton:SetScript("OnClick", function(self)
		PlaySound(SOUNDKIT.IG_MAINMENU_OPTION)
		ns:ShowQuickMenu(self) -- Panel.lua
	end)
	-- No OnEnter/OnLeave: controller focus calls those from Blizzard's selection code, and a Bagsy
	-- script there would taint it.
	ns.settingsButton = settingsButton
	AnchorSettingsButton()
end

--------------------------------------------------------------------------------
-- Vanilla touch-ups
--------------------------------------------------------------------------------

-- Capacity display on the vanilla portrait count (gamepad UI shows it; vanilla writes it in Update).
function ns:UpdateCapacity()
	local count = F and F.CountContainer and F.CountContainer.Count
	if not (count and ns.IsGamepadUI()) then
		return
	end
	local used, total, free = ns.GetGeneralCapacity()
	local mode = ns.db.capacityMode
	if mode == "hidden" then
		count:Hide()
		return
	end
	count:Show()
	if mode == "usedtotal" then
		count:SetText(L.USED_TOTAL:format(used, total))
	else
		count:SetText((BACKPACK_FREESLOTS_FORMAT or "(%d)"):format(free))
	end
	local color = ns.COLORS.primary
	if free == 0 then
		color = ns.COLORS.critical
	elseif free <= math.max(4, math.floor(total * 0.1)) then
		color = ns.COLORS.warning
	end
	count:SetTextColor(color:GetRGB())
end

--------------------------------------------------------------------------------
-- Bagsy entries in Blizzard's own Combined Backpack menu (Y on the portrait).
-- Menu.ModifyMenu is the supported extension point; Blizzard opens the menu from secure code.
--------------------------------------------------------------------------------

local function ExtendVanillaMenu()
	if not (Menu and Menu.ModifyMenu) then
		return
	end
	Menu.ModifyMenu("MENU_CONTAINER_FRAME_COMBINED", function(_, root)
		-- Mouse/keyboard only. With the controller UI, entries an addon adds to this Blizzard menu
		-- make the game distrust the whole menu, and the D-pad can no longer move through it.
		-- Controller users have the dock tab and the title-bar cog (A on either).
		if ns.IsGamepadUI() then
			return
		end
		root:CreateDivider()
		root:CreateTitle(L.PANEL_TITLE)
		root:CreateButton(ns.dockOpen and L.HIDE_DOCK or L.SHOW_DOCK, function()
			RunNextFrame(function()
				ns:ToggleDrawer()
			end)
		end)
		root:CreateButton(L.OPEN_PANEL, function()
			-- Open after the menu has closed and handed controller focus back.
			RunNextFrame(function()
				ns:OpenPanel()
			end)
		end)
	end)
end

--------------------------------------------------------------------------------
-- Layout orchestration
--------------------------------------------------------------------------------

local inLayout = false

-- Full layout pass: section placement + frame size. Safe in combat (no SmartNavigation calls).
-- Each step is isolated: a failure in one step can neither skip the others nor leave the
-- re-entry guard stuck (which would silently stop every later pass).
local reported = {}
local function ReportOnce(step, err)
	ns.debug.lastError = step .. ": " .. tostring(err)
	local key = step .. tostring(err)
	if reported[key] then
		return
	end
	reported[key] = true
	DEFAULT_CHAT_FRAME:AddMessage(("|cffffd100Bagsy:|r layout step '%s' failed: %s"):format(step, tostring(err)))
	local handler = geterrorhandler and geterrorhandler()
	if handler then
		pcall(handler, "Bagsy " .. step .. ": " .. tostring(err))
	end
end

local function Step(name, fn)
	local ok, err = xpcall(fn, function(e)
		return tostring(e) .. (debugstack and ("\n" .. debugstack(2, 6, 0)) or "")
	end)
	if not ok then
		ReportOnce(name, err)
	end
end

ns.debug = { hooks = {}, layouts = 0, deferred = 0 }

function ns:CountHook(name)
	ns.debug.hooks[name] = (ns.debug.hooks[name] or 0) + 1
end

-- Run a layout pass now and once more on the next frame, after anything vanilla defers
-- (e.g. ContainerFrameCombinedBagsMixin:OnShow's RunNextFrame). Repeated requests in the
-- same frame share one deferred pass.
local deferredPending = false
function ns:RequestLayout()
	ns:Layout()
	ns:RequestLayoutSoon()
end

-- Only the deferred pass: for changes that needn't show in the same frame (bag contents).
function ns:RequestLayoutSoon()
	if not deferredPending then
		deferredPending = true
		RunNextFrame(function()
			deferredPending = false
			ns.debug.deferred = ns.debug.deferred + 1
			if F and F:IsShown() then
				ns:Layout()
				ns:RefreshNavigation()
			end
		end)
	end
end

function ns:Layout()
	if not ns.IsActive() or inLayout then
		return
	end
	inLayout = true
	ns.debug.layouts = ns.debug.layouts + 1
	Step("sections", function()
		if not content then
			return
		end
		local contentHeight = ns:LayoutSections(content) -- Sections.lua
		content:SetHeight(math.max(contentHeight, 1))
		ns.contentHeight = contentHeight
	end)
	Step("size", function()
		ns:ApplyFrameHeight()
	end)
	Step("dock", function()
		ns:LayoutDrawer() -- Drawer.lua
	end)
	Step("settingsButton", AnchorSettingsButton)
	Step("locks", function()
		ns:UpdateLocks()
	end)
	Step("questBadges", function()
		ns:UpdateQuestBadges()
	end)
	Step("stacks", function()
		ns:UpdateStackCounts() -- Categories.lua; after the quest badges, which share the corner
	end)
	Step("capacity", function()
		ns:UpdateCapacity()
	end)
	inLayout = false
end

-- The search box, when the window shows one (read only).
local function SearchBox()
	local box = F.SearchBox or BagItemSearchBox
	if box and box:IsShown() and box:GetParent() == F then
		return box
	end
end

local TOP_GAP = 4 -- below the search box

-- Where the money row actually sits, above the window's bottom edge (another addon may have
-- pushed it up to fit a line of its own underneath), or nil before the window has a position.
function MoneyOffset()
	local money, bottom = F.MoneyFrame, F:GetBottom()
	local top = money and money:GetTop()
	return top and bottom and (top - bottom) or nil
end

-- The height the window needs, measured: everything from the top edge to below the search box,
-- the sections, and everything from the money row down. nil when it can't be measured yet.
local function MeasuredHeight()
	local box, money, top = SearchBox(), MoneyOffset(), F:GetTop()
	local boxBottom = box and box:GetBottom()
	if not (boxBottom and money and top) then
		return nil
	end
	return (top - boxBottom + TOP_GAP) + (ns.contentHeight or 0) + 4 + money
end

-- Vanilla's own formula (ContainerFrameMixin:CalculateHeight) with our section height as the
-- items height; taller when measuring shows it isn't enough. Other addons add lines to this window
-- (a bag value under the money, say) that the formula doesn't know about, and would otherwise
-- push the sections up under the search box.
function ns:ApplyFrameHeight()
	local height = (ns.contentHeight or 0) + F:GetPaddingHeight() + F:CalculateExtraHeight()
	local measured = MeasuredHeight()
	if measured and measured > height then
		height = math.ceil(measured)
	end
	lastMoneyOffset = MoneyOffset()
	F:SetSize(M.FRAME_W, height)
	if NineSliceUtil and NineSliceUtil.UpdateCornerCropping then
		NineSliceUtil.UpdateCornerCropping(F, height)
	end
end

-- After anything that changes which buttons are visible, tell SmartNavigation (out of combat only).
function ns:RefreshNavigation()
	ns:WhenUnrestricted("refreshNav", function()
		if F:IsShown() and SmartNavigation and ns.IsGamepadUI() then
			SmartNavigation:RefreshButtonGroups(F)
		end
	end)
end

function ns:Relayout()
	ns:Layout()
	ns:RefreshNavigation()
end

--------------------------------------------------------------------------------
-- Init: hooks into vanilla
--------------------------------------------------------------------------------

ns:On("Init", function()
	F = ContainerFrameCombinedBags
	if not F then
		return
	end
	ns.frame = F

	-- Hooks first, so a failure in any later setup step cannot leave vanilla's layout in charge.
	-- Every vanilla layout pass is followed by ours, now and again on the next frame.
	Step("init:hooks", function()
		hooksecurefunc(F, "UpdateFrameSize", function()
			ns:CountHook("UpdateFrameSize")
			ns:RequestLayout()
		end)
		hooksecurefunc(F, "UpdateItemLayout", function()
			ns:CountHook("UpdateItemLayout")
			ns:RequestLayout()
		end)
		hooksecurefunc(F, "Update", function()
			ns:CountHook("Update")
			ns:UpdateCapacity()
		end)
		-- Opening is handled by the UpdateFrameSize/UpdateItemLayout hooks (vanilla OnShow calls
		-- both) and by the focus watcher's "just opened" check in Navigation.lua.
	end)
	Step("init:chrome", CreateChrome)
	Step("init:dock", function()
		ns:CreateDrawer() -- Drawer.lua
	end)
	Step("init:navigation", function()
		ns:InitNavigation() -- Navigation.lua
	end)
	Step("init:menu", ExtendVanillaMenu)

	if F:IsShown() then
		ns:RequestLayout()
	end
end)

ns:On("BagsChanged", function()
	if F and F:IsShown() then
		ns:UpdateCapacity()
		ns:RefreshSectionText()   -- Sections.lua
		ns:RefreshDrawerText()    -- Drawer.lua
		-- Unify stacks: a stack moved, split or merged changes which stack stands for a group and
		-- its total, and Blizzard doesn't rebuild the window for moves within the bags.
		if ns.db.unifyStacks then
			ns:RequestLayoutSoon()
		end
	end
end)

ns:On("NamesChanged", function()
	if F and F:IsShown() then
		ns:RefreshSectionText()
		ns:RefreshDrawerText()
	end
end)

ns:On("SettingsChanged", function()
	if F and F:IsShown() then
		ns:Relayout()
	end
end)

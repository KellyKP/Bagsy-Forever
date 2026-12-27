-- Bagsy: options for one bag, opened from its section header.
--
-- Controller: select a header and press Y (read by the focus watcher in Navigation.lua).
-- Mouse UI: right-click a header or a docked bag for the same options as a menu.
--
-- The options are vanilla's own bag-menu settings (ContainerFrame_AddButtons_BagFilters /
-- _BagCleanup): Assign To, Ignore Clean Up, Ignore Sell Junk; plus Bagsy's Move Up / Move Down,
-- Rename and Empty & Unequip. Blizzard's menu itself can't be opened from addon code with a controller
-- (the D-pad stops working in it), so the window is Bagsy's own, registered with the gamepad
-- frame manager like the settings panel. Settings are changed with the same C_Container calls
-- vanilla uses; the game's BAG_SLOT_FLAGS_UPDATED then refreshes vanilla's own state.

local _, ns = ...
local L = ns.L

L.OPTIONS_COMBAT = "Can't open bag options in combat."

--------------------------------------------------------------------------------
-- The options (shared by the window and the mouse menu)
--------------------------------------------------------------------------------

local function IsBackpack(bag)
	return bag == Enum.BagIndex.Backpack
end

local function CanAssign(bag)
	return ContainerFrame_CanContainerUseFilterMenu and ContainerFrame_CanContainerUseFilterMenu(bag)
end

local function GetFlag(bag, flag)
	return C_Container.GetBagSlotFlag(bag, flag) and true or false
end

local function ToggleFlag(bag, flag)
	C_Container.SetBagSlotFlag(bag, flag, not GetFlag(bag, flag))
end

local function GetIgnoreCleanup(bag)
	if IsBackpack(bag) then
		return C_Container.GetBackpackAutosortDisabled() and true or false
	end
	return GetFlag(bag, Enum.BagSlotFlags.DisableAutoSort)
end

local function ToggleIgnoreCleanup(bag)
	if IsBackpack(bag) then
		C_Container.SetBackpackAutosortDisabled(not GetIgnoreCleanup(bag))
	else
		ToggleFlag(bag, Enum.BagSlotFlags.DisableAutoSort)
	end
end

local function GetIgnoreJunk(bag)
	if IsBackpack(bag) then
		return C_Container.GetBackpackSellJunkDisabled() and true or false
	end
	return GetFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
end

local function ToggleIgnoreJunk(bag)
	if IsBackpack(bag) then
		C_Container.SetBackpackSellJunkDisabled(not GetIgnoreJunk(bag))
	else
		ToggleFlag(bag, Enum.BagSlotFlags.ExcludeJunkSell)
	end
end

-- Calls `add(kind, ...)` for each entry, in vanilla's order:
--   "title", text | "check", text, isChecked(), toggle() | "button", text, onClick()
local function EachOption(bag, add)
	if CanAssign(bag) and ContainerFrameUtil_EnumerateBagGearFilters then
		add("title", BAG_FILTER_ASSIGN_TO)
		for _, flag in ContainerFrameUtil_EnumerateBagGearFilters() do
			add("check", BAG_FILTER_LABELS[flag], function()
				return GetFlag(bag, flag)
			end, function()
				ToggleFlag(bag, flag)
			end)
		end
	end
	if not ns.IsKeyring(bag) then
		add("title", BAG_FILTER_IGNORE)
		add("check", BAG_FILTER_CLEANUP, function()
			return GetIgnoreCleanup(bag)
		end, function()
			ToggleIgnoreCleanup(bag)
		end)
		add("check", SELL_ALL_JUNK_ITEMS_EXCLUDE_FLAG, function()
			return GetIgnoreJunk(bag)
		end, function()
			ToggleIgnoreJunk(bag)
		end)
	end
	add("title", "Bagsy")
	-- Move Up / Down: standard bag slots only (not the backpack, reagent bag or keyring).
	if ns.BagMoveTarget(bag, -1) then
		add("button", L.MOVE_UP, function()
			ns:MoveBag(bag, -1)
		end)
	end
	if ns.BagMoveTarget(bag, 1) then
		add("button", L.MOVE_DOWN, function()
			ns:MoveBag(bag, 1)
		end)
	end
	add("button", L.RENAME_BAG, function()
		ns:ShowRenameDialog(bag)
	end)
	if ns.BankOpen and ns.BankOpen() and bag >= 0 and not ns.IsKeyring(bag) then -- Bank.lua
		add("button", L.BANK_DEPOSIT_BAG, function()
			ns:BankDepositBag(bag)
		end)
	end
	local ammo = ns.AmmoBagKind and ns.AmmoBagKind(bag) -- AmmoVendors.lua
	if ammo then
		add("button", ammo == "a" and L.FIND_ARROWS or L.FIND_BULLETS, function()
			ns:FindAmmoVendor(ammo)
		end)
	end
	if ns.CanUnequip(bag) then
		add("button", L.EMPTY_UNEQUIP, function()
			ns:EmptyAndUnequip(bag)
		end)
	end
end

--------------------------------------------------------------------------------
-- Mouse UI: right-click menu (Bagsy's own menu; fine without the controller UI)
--------------------------------------------------------------------------------

function ns:ShowBagMenu(owner, bag)
	if ns.IsGamepadUI() or not (MenuUtil and MenuUtil.CreateContextMenu) then
		return false
	end
	MenuUtil.CreateContextMenu(owner, function(_, root)
		local name = ns.GetBagDisplayName(bag)
		if name ~= "" then
			root:CreateTitle(name)
		end
		EachOption(bag, function(kind, text, a, b)
			if kind == "title" then
				root:CreateDivider()
				root:CreateTitle(text)
			elseif kind == "check" then
				root:CreateCheckbox(text, a, b):SetResponse(MenuResponse.Close)
			else
				root:CreateButton(text, a)
			end
		end)
	end)
	return true
end

--------------------------------------------------------------------------------
-- Bagsy's own menu window, styled like Blizzard's menus (the bag options and the cog's quick
-- menu use it)
--   Same art and fonts as the game's dropdown menus (Blizzard_Menu, MenuStyle1 / MenuVariants):
--   the "common-dropdown-bg" backing, gold titles, white entries, the tick-square checkbox (or
--   radio circle) with the yellow tick, the tooltip divider and the quest-title highlight. B
--   closes it (like a menu); with the mouse, a click outside closes it.
--   Rows have no OnEnter/OnLeave scripts (the controller's selection code would run them); the
--   highlight follows the controller cursor by polling, and the mouse via the HIGHLIGHT layer.
--
-- ns:ShowMenu(title, each, anchor, side, opts): `each(add)` calls
--   add("title", text) | add("check", text, isChecked, toggle) | add("radio", text, isChecked,
--   select) | add("button", text, onClick)
-- Checks and radios stay open; buttons close the menu, then run.
--------------------------------------------------------------------------------

local window
local rows = {}
local ROW_H, DIVIDER_H = 20, 13
local INSET_L, INSET_T, INSET_R, INSET_B = 8, 8, 8, 15 -- MenuStyle1Mixin:GetInset()
local MIN_W = 120

local function HasAtlas(name)
	return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(name) ~= nil
end

local function NewHighlight(button, layer)
	local t = button:CreateTexture(nil, layer)
	t:SetAllPoints()
	t:SetBlendMode("ADD")
	t:SetTexture([[Interface\QuestFrame\UI-QuestTitleHighlight]])
	return t
end

local function Row(index)
	local row = rows[index]
	if row then
		return row
	end
	row = CreateFrame("Button", nil, window)
	row:SetHeight(ROW_H)
	row:RegisterForClicks("LeftButtonUp")
	NewHighlight(row, "HIGHLIGHT")                      -- mouse
	row.Selected = NewHighlight(row, "BACKGROUND")      -- controller cursor
	row.Selected:Hide()
	row.Box = row:CreateTexture(nil, "ARTWORK")
	row.Box:SetPoint("LEFT")
	row.Check = row:CreateTexture(nil, "OVERLAY")
	row.Check:SetPoint("CENTER", row.Box, "CENTER", 2, 1)
	row.Text = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
	row.Text:SetJustifyH("LEFT")
	row.Text:SetHeight(ROW_H)
	-- Titles and dividers are plain regions on the window, not buttons.
	row.Title = window:CreateFontString(nil, "ARTWORK", "GameFontNormal")
	row.Title:SetJustifyH("LEFT")
	row.Title:SetHeight(ROW_H)
	row.Divider = window:CreateTexture(nil, "ARTWORK")
	row.Divider:SetTexture([[Interface\Common\UI-TooltipDivider-Transparent]])
	row.Divider:SetHeight(DIVIDER_H)
	rows[index] = row
	return row
end

local function HideRow(row)
	row:Hide()
	row.Title:Hide()
	row.Divider:Hide()
	row.isChecked, row.onClick = nil, nil
end

local function Refresh()
	if not (window and window:IsShown()) then
		return
	end
	for _, row in ipairs(rows) do
		if row.isChecked and row:IsShown() then
			row.Check:SetShown(row.isChecked() and true or false)
		end
	end
end

-- The tick box: square for checks, round for radios (Blizzard's own pair).
local function SetBox(row, radio)
	if radio and HasAtlas("common-dropdown-tickradial") then
		row.Box:SetAtlas("common-dropdown-tickradial", true)
		row.Check:SetAtlas(HasAtlas("common-dropdown-icon-radialtick-yellow") and "common-dropdown-icon-radialtick-yellow"
			or "common-dropdown-icon-checkmark-yellow", true)
	else
		row.Box:SetAtlas("common-dropdown-ticksquare", true)
		row.Check:SetAtlas("common-dropdown-icon-checkmark-yellow", true)
	end
end

local function Build(title, each)
	for _, row in ipairs(rows) do
		HideRow(row)
	end
	local y, n, width = INSET_T, 0, MIN_W
	local function Next()
		n = n + 1
		return Row(n)
	end

	local first = true
	local function Title(text)
		if not first then
			local d = Next()
			d.Divider:ClearAllPoints()
			d.Divider:SetPoint("TOPLEFT", window, "TOPLEFT", INSET_L, -y)
			d.Divider:SetPoint("TOPRIGHT", window, "TOPRIGHT", -INSET_R, -y)
			d.Divider:Show()
			y = y + DIVIDER_H
		end
		first = false
		local t = Next()
		t.Title:ClearAllPoints()
		t.Title:SetPoint("TOPLEFT", window, "TOPLEFT", INSET_L, -y)
		t.Title:SetText(text)
		t.Title:Show()
		width = math.max(width, t.Title:GetUnboundedStringWidth())
		y = y + ROW_H
	end
	if title and title ~= "" then
		Title(title)
	end

	each(function(kind, text, a, b)
		if kind == "title" then
			Title(text)
			return
		end
		local row = Next()
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", window, "TOPLEFT", INSET_L, -y)
		row:SetPoint("RIGHT", window, "RIGHT", -INSET_R, 0)
		row.Text:ClearAllPoints()
		row.Text:SetText(text)
		row.Text:SetTextColor(1, 1, 1)
		row:Enable()
		local textW = row.Text:GetUnboundedStringWidth()
		if kind == "check" or kind == "radio" then
			SetBox(row, kind == "radio")
			row.Box:Show()
			row.Text:SetPoint("LEFT", row.Box, "RIGHT", 7, 1)
			row.isChecked = a
			row.Check:SetShown(a() and true or false)
			row:SetScript("OnClick", function()
				PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
				b()
				Refresh()
			end)
			textW = textW + row.Box:GetWidth() + 7
		else
			row.Box:Hide()
			row.Check:Hide()
			row.Text:SetPoint("LEFT", row, "LEFT", 0, 0)
			row:SetScript("OnClick", function()
				PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
				window:Hide()
				a()
			end)
		end
		row.Check:ClearAllPoints()
		row.Check:SetPoint("CENTER", row.Box, "CENTER", 2, 1)
		row:Show()
		width = math.max(width, textW)
		y = y + ROW_H
	end)

	window:SetSize(INSET_L + width + 20 + INSET_R, y + INSET_B) -- 20: GetChildExtentPadding
end

local EDGE_MARGIN = 4 -- UI units kept between a menu and the screen edge

local function CreateWindow()
	window = CreateFrame("Frame", "BagsyBagOptions", UIParent)
	window:SetFrameStrata("FULLSCREEN_DIALOG")
	window:EnableMouse(true)
	-- Never off screen: ShowMenu opens on the side with room, and clamping (counting the
	-- background's overhang below, plus a small margin) catches the rest.
	window:SetClampedToScreen(true)
	window:SetClampRectInsets(-(10 + EDGE_MARGIN), 10 + EDGE_MARGIN, 3 + EDGE_MARGIN, -(3 + EDGE_MARGIN))
	window:Hide()

	local bg = window:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAtlas("common-dropdown-bg")
	bg:SetPoint("TOPLEFT", -10, 3)
	bg:SetPoint("BOTTOMRIGHT", 10, -3)
	bg:SetAlpha(0.925)

	-- B on a controller: SmartNavigation calls this through its taint-safe optional-call helper.
	window.SmartNavigationCloseHandler = function()
		window:Hide()
		return true
	end
	window:HookScript("OnShow", function(self)
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameShown(self)
		end
	end)
	window:HookScript("OnHide", function(self)
		for _, row in ipairs(rows) do
			row.Selected:Hide()
		end
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameHidden(self)
		end
	end)

	-- Controller highlight follows the cursor; a mouse click outside closes, as a menu does; and
	-- a menu opened from the bag window closes with it.
	window:SetScript("OnUpdate", function(self)
		local current = SmartNavigation and SmartNavigation.GetCurrentButton and SmartNavigation:GetCurrentButton()
		for _, row in ipairs(rows) do
			row.Selected:SetShown(row == current and row:IsShown())
		end
		if (IsMouseButtonDown("LeftButton") or IsMouseButtonDown("RightButton")) and not self:IsMouseOver() then
			self:Hide()
		elseif self.withBags and ns.frame and not ns.frame:IsShown() then
			self:Hide()
		end
	end)
	window:RegisterEvent("BAG_SLOT_FLAGS_UPDATED")
	window:RegisterEvent("BAG_UPDATE_DELAYED")
	window:SetScript("OnEvent", Refresh)
end

-- side: "left" (beside a bag header), "below" (under the cog), "auto" (above or below, whichever
-- has room: the ammo counter can be anywhere). opts.free: not tied to the bag window;
-- opts.combat: the message when combat keeps it shut (controller UI).
function ns:ShowMenu(title, each, anchor, side, opts)
	if ns:IsRestricted() and ns.IsGamepadUI() then
		UIErrorsFrame:AddMessage(opts and opts.combat or L.OPTIONS_COMBAT, ns.COLORS.warning:GetRGB())
		return
	end
	if not window then
		CreateWindow()
	end
	window:Hide()
	window.withBags = not (opts and opts.free)
	Build(title, each)
	window:ClearAllPoints()
	if anchor and anchor.GetLeft and anchor:GetLeft() then
		-- The anchor's edges in screen (UIParent) units: it may sit in a scaled window.
		local k = anchor:GetEffectiveScale() / UIParent:GetEffectiveScale()
		local left, right = anchor:GetLeft() * k, anchor:GetRight() * k
		local top, bottom = anchor:GetTop() * k, anchor:GetBottom() * k
		local w = window:GetWidth() + 10 + EDGE_MARGIN -- with the background's overhang
		local h = window:GetHeight() + 3 + EDGE_MARGIN
		if side == "below" then
			-- Under the cog; above it when there isn't room below.
			if bottom - 6 - h >= 0 then
				window:SetPoint("TOPRIGHT", anchor, "BOTTOMRIGHT", 6, -6)
			else
				window:SetPoint("BOTTOMRIGHT", anchor, "TOPRIGHT", 6, 6)
			end
		elseif side == "auto" then
			-- Below or above, whichever has more room (the ammo counter can be anywhere).
			if bottom > UIParent:GetHeight() - top then
				window:SetPoint("TOP", anchor, "BOTTOM", 0, -8)
			else
				window:SetPoint("BOTTOM", anchor, "TOP", 0, 8)
			end
		else
			-- Like a dropdown: just left of the header, top edge level with it; on the right when
			-- the window is too close to the left edge.
			local roomLeft, roomRight = left - 14, UIParent:GetWidth() - right - 14
			if roomLeft >= w or roomLeft >= roomRight then
				window:SetPoint("TOPRIGHT", anchor, "TOPLEFT", -14, 4)
			else
				window:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 14, 4)
			end
		end
	else
		window:SetPoint("CENTER", UIParent, "CENTER", 0, 80)
	end
	window:Show()
	Refresh()
end

function ns:ShowBagOptions(bag, anchor)
	ns:ShowMenu(ns.GetBagDisplayName(bag), function(add)
		EachOption(bag, add)
	end, anchor, "left")
end

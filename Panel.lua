-- Bagsy: settings and bag names panel.
--
-- Its own window, not a page in Blizzard's Options: on Forever, opening the Settings panel from
-- addon code is blocked. This panel registers with the game's controller frame manager through its
-- public (out-of-combat) entry point, so D-pad, A and B work natively inside it. It uses Blizzard
-- widgets throughout (DefaultPanelFlatTemplate, UICheckButtonTemplate, UIPanelButtonTemplate, UIPanelCloseButton).

local _, ns = ...
local L = ns.L

local panel
local rows = {}        -- refreshable widgets
local bagRows = {}

local WIDTH = 400
local PAD = 26

local function GamepadShown(frame)
	if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
		GamepadMode.FrameControlsManager:FrameShown(frame)
	end
end

local function GamepadHidden(frame)
	if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
		GamepadMode.FrameControlsManager:FrameHidden(frame)
	end
end

local function Changed(key)
	ns:Fire("SettingsChanged", key)
	for _, refresh in ipairs(rows) do
		refresh()
	end
end

--------------------------------------------------------------------------------
-- Row builders (y grows downward from the top padding)
--------------------------------------------------------------------------------

local y

local function SectionTitle(text)
	y = y + 10
	local fs = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	fs:SetPoint("TOPLEFT", PAD, -y)
	fs:SetText(text)
	fs:SetTextColor(ns.COLORS.section:GetRGB())
	local divider = panel:CreateTexture(nil, "ARTWORK")
	divider:SetAtlas("Options_HorizontalDivider", true)
	divider:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", -4, -2)
	divider:SetPoint("RIGHT", panel, "RIGHT", -PAD + 4, 0)
	divider:SetAlpha(0.6)
	y = y + 26
end

local function Checkbox(key, label)
	local check = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
	check:SetSize(26, 26)
	check:SetPoint("TOPLEFT", PAD - 4, -y)
	local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("LEFT", check, "RIGHT", 4, 0)
	text:SetText(label)
	text:SetTextColor(ns.COLORS.primary:GetRGB())
	check:SetScript("OnClick", function(self)
		ns.db[key] = self:GetChecked() and true or false
		Changed(key)
	end)
	table.insert(rows, function()
		check:SetChecked(ns.db[key])
	end)
	y = y + 30
end

local function Cycle(key, label, choices)
	local text = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	text:SetPoint("TOPLEFT", PAD, -(y + 5))
	text:SetText(label)
	text:SetTextColor(ns.COLORS.primary:GetRGB())
	local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	button:SetSize(170, 24)
	button:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -y)
	local function Index()
		for i, c in ipairs(choices) do
			if c[1] == ns.db[key] then
				return i
			end
		end
		return 1
	end
	button:SetScript("OnClick", function()
		local nextChoice = choices[(Index() % #choices) + 1]
		ns.db[key] = nextChoice[1]
		Changed(key)
	end)
	table.insert(rows, function()
		button:SetText(choices[Index()][2])
	end)
	y = y + 30
end

local function BagRow(index)
	local row = {}
	row.Icon = panel:CreateTexture(nil, "ARTWORK")
	row.Icon:SetSize(24, 24)
	row.Icon:SetPoint("TOPLEFT", PAD, -y)
	row.Name = panel:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
	row.Name:SetPoint("LEFT", row.Icon, "RIGHT", 8, 0)
	row.Name:SetWidth(150)
	row.Name:SetJustifyH("LEFT")
	row.Name:SetWordWrap(false)
	row.Clear = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	row.Clear:SetSize(70, 24)
	row.Clear:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -PAD, -y)
	row.Clear:SetText(L.CLEAR)
	row.Clear:SetScript("OnClick", function()
		ns.SetCustomName(row.bag, nil)
	end)
	row.Rename = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
	row.Rename:SetSize(90, 24)
	row.Rename:SetPoint("RIGHT", row.Clear, "LEFT", -6, 0)
	row.Rename:SetText(L.RENAME)
	row.Rename:SetScript("OnClick", function()
		ns:ShowRenameDialog(row.bag)
	end)
	bagRows[index] = row
	y = y + 30
	return row
end

local function RefreshBagRows()
	local bags = ns.DrawerBagList()
	for i, row in ipairs(bagRows) do
		local bag = bags[i]
		row.bag = bag
		local shown = bag ~= nil
		row.Icon:SetShown(shown)
		row.Name:SetShown(shown)
		row.Rename:SetShown(shown)
		row.Clear:SetShown(shown)
		if shown then
			local icon = ns.GetBagIcon(bag)
			row.Icon:SetTexture(icon or [[Interface\PaperDoll\UI-PaperDoll-Slot-Bag]])
			row.Icon:SetDesaturated(icon == nil)
			local custom = ns.GetCustomName(bag)
			row.Name:SetText(ns.GetBagDisplayName(bag) ~= "" and ns.GetBagDisplayName(bag) or L.EMPTY_SLOT)
			row.Name:SetTextColor((custom and ns.COLORS.accent or ns.COLORS.primary):GetRGB())
			row.Clear:SetEnabled(custom ~= nil)
		end
	end
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

local function CreatePanel()
	-- Vanilla flat panel (same NineSlice and background family as the bag window).
	panel = CreateFrame("Frame", "BagsyPanel", UIParent, "DefaultPanelFlatTemplate")
	panel:SetFrameStrata("DIALOG")
	panel:SetPoint("CENTER", UIParent, "CENTER", -120, 40)
	panel:EnableMouse(true)
	panel:SetMovable(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", panel.StartMoving)
	panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
	panel:Hide()
	if panel.TitleContainer and panel.TitleContainer.TitleText then
		panel.TitleContainer.TitleText:SetText(L.PANEL_TITLE)
	end

	local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
	close:SetPoint("TOPRIGHT", 2, 1)
	-- B on a controller: called by SmartNavigation through its taint-safe optional-call helper.
	panel.SmartNavigationCloseHandler = function()
		panel:Hide()
		return true
	end

	y = 40
	SectionTitle(L.DISPLAY)
	Cycle("capacityMode", L.CAPACITY, { { "free", L.FREE_SLOTS }, { "usedtotal", L.USED_TOTAL_LABEL }, { "hidden", HIDE or "Hidden" } })
	Cycle("layout", L.LAYOUT, { { "separate", L.SEPARATE }, { "unified", L.UNIFIED } })
	Checkbox("showHeaderNames", L.SHOW_NAMES)
	Checkbox("showHeaderCapacity", L.SHOW_CAPACITIES)

	SectionTitle(L.DRAWER)
	Checkbox("showBagCapacity", L.SHOW_BAG_FREE)
	Checkbox("animateDrawer", L.ANIMATE)
	Cycle("animSpeed", L.ANIM_SPEED, { { 1, L.SLOW }, { 2, L.NORMAL }, { 3, L.FAST } })

	SectionTitle(L.CONTROLLER)
	Checkbox("shoulderSections", L.LBRB)

	SectionTitle(L.BAG_NAMES)
	for i = 1, #ns.DrawerBagList() + 1 do -- +1 spare for a keyring toggled on later
		BagRow(i)
	end

	panel:SetSize(WIDTH, y + PAD)
	table.insert(rows, RefreshBagRows)

	panel:HookScript("OnShow", GamepadShown)
	panel:HookScript("OnHide", GamepadHidden)
end

function ns:OpenPanel()
	if ns:IsRestricted() and ns.IsGamepadUI() then
		UIErrorsFrame:AddMessage(L.PANEL_COMBAT, ns.COLORS.warning:GetRGB())
		return
	end
	if not panel then
		CreatePanel()
	end
	for _, refresh in ipairs(rows) do
		refresh()
	end
	panel:Show()
end

ns:On("BagsChanged", function()
	if panel and panel:IsShown() then
		RefreshBagRows()
	end
end)

ns:On("NamesChanged", function()
	if panel and panel:IsShown() then
		RefreshBagRows()
	end
end)

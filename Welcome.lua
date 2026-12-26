-- Bagsy: the welcome screen.
--
-- Shown once per account, a few seconds after login (never in combat): what Bagsy does on the
-- left, the main choices on the right, then "Open settings" or "Done". Players updating from an
-- earlier version see it once too, since there's a lot new. "/bagsy welcome" and the button on
-- the settings' General tab bring it back.
--
-- Built from the settings panel's look and controls (ns.PanelUI); its switches are the same ones,
-- bound to the same settings. Controller: registered with the game's controller frame manager
-- like the panel, so the D-pad, A and B work; B closes.

local _, ns = ...
local L = ns.L

L.WELCOME_TITLE = "Welcome to Bagsy"
L.WELCOME_SUB = "Blizzard's Combined Backpack, organized by bag, with full controller support."
L.WHAT_IT_DOES = "What Bagsy does"
L.SET_UP = "Let's set you up"
L.F_SECTIONS = "Bag sections"
L.F_SECTIONS_DESC = "Every bag gets its own titled section."
L.F_DOCK = "The bag dock"
L.F_DOCK_DESC = "Slide out your bags and collapse any of them."
L.F_MENU = "A menu for each bag"
L.F_MENU_DESC = "Rename, reorder, or empty and unequip a bag."
L.F_QUEST = "Quest item badges"
L.F_QUEST_DESC = "See what's still needed, done, or safe to remove."
L.F_AMMO = "Ammo counter"
L.F_AMMO_DESC = "Your ammo at a glance, anywhere on screen."
L.F_PAD = "Made for controllers"
L.F_PAD_DESC = "Reach every bag, header and menu with the pad."
L.W_LAYOUT = "Layout"
L.W_BADGES = "Quest item badges"
L.W_PROGRESS = "Quest progress on items"
L.W_PROGRESS_DESC = "\"3/8\" in place of the stack number."
L.W_AMMO = "Ammo counter"
L.W_LBRB = "LB / RB jumps between bags"
L.OPEN_SETTINGS = "Open settings"
L.DONE = DONE or "Done"

local W, H, TITLE_H = 780, 500, 46
local PAD = 26

local welcome

local function Heading(parent, text, x, y, width)
	local UI = ns.PanelUI
	local h = UI.Text(parent, "GameFontNormalLarge", UI.C.gold, 17)
	h:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
	h:SetText(text)
	local line = parent:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 1)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", h, "BOTTOMLEFT", 0, -8)
	line:SetWidth(width)
	local b = UI.C.brass
	line:SetGradient("HORIZONTAL", CreateColor(b[1], b[2], b[3], 1), CreateColor(b[1], b[2], b[3], 0))
end

-- One line of "What Bagsy does": an icon (or a controller glyph), a name, a short line.
local function Feature(parent, y, icon, name, desc)
	local UI = ns.PanelUI
	local art
	if icon:find("\\") then
		art = parent:CreateTexture(nil, "ARTWORK")
		art:SetTexture(icon)
		art:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		art:SetSize(34, 34)
	else
		art = UI.Glyph(parent, icon, 34)
	end
	art:SetPoint("TOPLEFT", parent, "TOPLEFT", PAD, -y)
	local n = UI.Text(parent, "GameFontHighlight", UI.C.text, 14)
	n:SetPoint("TOPLEFT", art, "TOPRIGHT", 12, -1)
	n:SetText(name)
	local d = UI.Text(parent, "GameFontHighlightSmall", UI.C.muted, 12)
	d:SetPoint("TOPLEFT", n, "BOTTOMLEFT", 0, -3)
	d:SetText(desc)
end

-- One choice on the right: a label (and a short line under it) with its control on the right.
local function Choice(box, y, label, desc, control)
	local UI = ns.PanelUI
	local l = UI.Text(box, "GameFontHighlight", UI.C.text, 14)
	l:SetPoint("TOPLEFT", box, "TOPLEFT", 18, -y)
	l:SetText(label)
	if desc then
		local d = UI.Text(box, "GameFontHighlightSmall", UI.C.muted, 12)
		d:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
		d:SetPoint("RIGHT", control, "LEFT", -12, 0)
		d:SetText(desc)
	end
	control:ClearAllPoints()
	control:SetPoint("RIGHT", box, "RIGHT", -16, 0)
	control:SetPoint("TOP", l, "TOP", 0, control:GetHeight() > 30 and 6 or 3)
end

local function Close()
	welcome:Hide()
end

local function Build()
	local UI = ns.PanelUI
	local C = UI.C

	welcome = CreateFrame("Frame", "BagsyWelcome", UIParent)
	welcome:SetSize(W, H)
	welcome:SetFrameStrata("DIALOG")
	welcome:SetClampedToScreen(true)
	welcome:EnableMouse(true)
	welcome:Hide()
	UI.Solid(welcome, "BACKGROUND", C.ground):SetAllPoints()
	UI.Outline(welcome, C.brass, 2, "OVERLAY")

	-- Title band.
	local title = CreateFrame("Frame", nil, welcome)
	title:SetPoint("TOPLEFT", 2, -2)
	title:SetPoint("TOPRIGHT", -2, -2)
	title:SetHeight(TITLE_H - 2)
	local band = title:CreateTexture(nil, "BACKGROUND")
	band:SetAllPoints()
	band:SetColorTexture(1, 1, 1, 1)
	band:SetGradient("VERTICAL", CreateColor(0.149, 0.098, 0.059, 1), CreateColor(0.227, 0.157, 0.086, 1))
	local rule = UI.Solid(title, "BORDER", C.brass)
	rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetHeight(1)
	local bagIcon = title:CreateTexture(nil, "ARTWORK")
	bagIcon:SetSize(26, 26)
	bagIcon:SetPoint("LEFT", title, "LEFT", 14, 0)
	bagIcon:SetTexture([[Interface\Icons\INV_Misc_Bag_08]])
	bagIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local name = UI.Text(title, "GameFontNormalLarge", C.gold, 20)
	name:SetPoint("LEFT", bagIcon, "RIGHT", 10, 0)
	name:SetText(L.WELCOME_TITLE)
	local close = CreateFrame("Button", nil, title, "UIPanelCloseButton")
	close:SetPoint("RIGHT", title, "RIGHT", -6, 0)
	close:SetScript("OnClick", Close) -- the template would hide only the title band

	local sub = UI.Text(welcome, "GameFontHighlight", C.soft, 14)
	sub:SetPoint("TOP", welcome, "TOP", 0, -(TITLE_H + 16))
	sub:SetJustifyH("CENTER")
	sub:SetText(L.WELCOME_SUB)

	-- Left: what Bagsy does.
	local top = TITLE_H + 52
	local leftW = 330
	Heading(welcome, L.WHAT_IT_DOES, PAD, top, leftW)
	local features = {
		{ [[Interface\Icons\INV_Misc_Bag_08]], L.F_SECTIONS, L.F_SECTIONS_DESC },
		{ [[Interface\Icons\INV_Misc_Bag_10]], L.F_DOCK, L.F_DOCK_DESC },
		{ [[Interface\Icons\INV_Misc_Gear_01]], L.F_MENU, L.F_MENU_DESC },
		{ [[Interface\Icons\INV_Misc_Note_01]], L.F_QUEST, L.F_QUEST_DESC },
		{ [[Interface\Icons\INV_Ammo_Arrow_02]], L.F_AMMO, L.F_AMMO_DESC },
		{ "A", L.F_PAD, L.F_PAD_DESC },
	}
	for i, f in ipairs(features) do
		Feature(welcome, top + 36 + (i - 1) * 46, f[1], f[2], f[3])
	end

	-- Right: the main choices, in an inset.
	local box = CreateFrame("Frame", nil, welcome)
	box:SetPoint("TOPLEFT", welcome, "TOPLEFT", PAD + leftW + 30, -top)
	box:SetPoint("RIGHT", welcome, "RIGHT", -PAD, 0)
	box:SetHeight(318)
	UI.Solid(box, "BACKGROUND", C.inset):SetAllPoints()
	UI.Outline(box, C.line)
	Heading(box, L.SET_UP, 18, 14, 320)
	local first = UI.Segmented(box, "layout", { { "separate", L.LAYOUT_BYBAG }, { "type", L.LAYOUT_BYTYPE }, { "unified", L.UNIFIED } })
	Choice(box, 58, L.W_LAYOUT, nil, first)
	Choice(box, 108, L.W_BADGES, nil, UI.Switch(box, "markUnneededQuestItems"))
	Choice(box, 152, L.W_PROGRESS, L.W_PROGRESS_DESC, UI.Switch(box, "showQuestProgress"))
	Choice(box, 208, L.W_AMMO, L.AMMO_SHOW_DESC, UI.Switch(box, "showAmmoCounter"))
	Choice(box, 264, L.W_LBRB, nil, UI.Switch(box, "shoulderSections"))

	-- Off you go.
	local done = UI.GoldButton(welcome, L.DONE, Close)
	done:SetSize(180, 40)
	done:SetPoint("BOTTOMLEFT", welcome, "BOTTOM", 8, 22)
	local settings = UI.GoldButton(welcome, L.OPEN_SETTINGS, function()
		Close()
		RunNextFrame(function()
			ns:OpenPanel()
		end)
	end)
	settings:SetSize(180, 40)
	settings:SetPoint("BOTTOMRIGHT", welcome, "BOTTOM", -8, 22)
	welcome.focus = done

	-- Seen once it closes, however it closes.
	welcome:HookScript("OnHide", function(self)
		ns.adb.seenWelcome = true
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameHidden(self)
		end
	end)
	welcome:HookScript("OnShow", function(self)
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameShown(self)
		end
	end)
	-- B on a controller.
	welcome.SmartNavigationCloseHandler = function()
		Close()
		return true
	end
end

function ns:ShowWelcome()
	ns:WhenUnrestricted("welcome", function()
		if not welcome then
			Build()
		end
		ns.PanelUI.Refresh()
		welcome:ClearAllPoints()
		welcome:SetPoint("CENTER", UIParent, "CENTER", 0, 20)
		welcome:Show()
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_OPEN)
		-- Controller: start on Done.
		if ns.IsGamepadUI() and SmartNavigation then
			SmartNavigation:RefreshButtonGroups(welcome)
			SmartNavigation:SetTargetButtonForFrame(welcome, welcome.focus)
		end
	end)
end

ns:On("Init", function()
	if ns.adb.seenWelcome then
		return
	end
	C_Timer.After(3, function()
		if not ns.adb.seenWelcome then
			ns:ShowWelcome()
		end
	end)
end)

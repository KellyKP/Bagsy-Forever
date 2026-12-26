-- Bagsy: the settings panel.
--
-- Its own window, not a page in Blizzard's Options (opening the Settings panel from addon code is
-- blocked on Forever). Tabs on the left (General, Quest Items, Bag Dock, Ammo, Controller, Bags),
-- one page each; on/off switches and segmented choices; previews of the quest badges and the ammo
-- counter; a bag list with rename and Move Up / Move Down. Styled after the bag dock: dark
-- leather, brass trim, gold dividers.
--
-- Controller: the panel registers with the game's controller frame manager through its public
-- (out-of-combat) entry point, so the D-pad, A and B work natively. LB / RB switch tabs (read with
-- IsKeyDown, no binding). All buttons are Bagsy's own frames.

local _, ns = ...
local L = ns.L

L.SETTINGS = "Settings"
L.TAB_GENERAL = "General"
L.TAB_QUEST = "Quest Items"
L.TAB_DOCK = "Bag Dock"
L.TAB_AMMO = "Ammo"
L.TAB_CONTROLLER = "Controller"
L.TAB_BAGS = "Bags"
L.LAYOUT_LABEL = "Inventory layout"
L.LAYOUT_DESC = "A section per bag, a section per kind of item, or one grid."
L.LAYOUT_BYBAG = "By bag"
L.PORTRAIT_LABEL = "Portrait count"
L.PORTRAIT_DESC = "The number on the bag portrait."
L.FREE_SHORT = "Free"
L.NAMES_LABEL = "Bag names in headers"
L.NAMES_DESC = "Each section shows its bag's name."
L.CAPS_LABEL = "Capacities in headers"
L.CAPS_DESC = "Used / total beside each bag's name."
L.Q_COLLECTING = "Still collecting"
L.Q_READY = "Ready to turn in"
L.Q_UNNEEDED = "No longer needed"
L.BADGES_LABEL = "Quest item badges"
L.BADGES_DESC = "Gold, green and red marks with tooltip notes, also on items a quest asks you to collect."
L.PROGRESS_LABEL = "Quest progress on items"
L.PROGRESS_DESC = "\"3/8\" in place of the stack number."
L.UNIFY_LABEL = "Unify stacks"
L.UNIFY_DESC = "Several stacks of one item show as one, with the total (By bag: within each bag)."
L.QUICK_LAYOUT = "Inventory layout"
L.QUICK_DOCK = "Bag dock"
L.QUICK_OPEN_DOCK = "Open the bag dock"
L.DOCK_SHOW_LABEL = "Show the bag dock"
L.DOCK_SHOW_DESC = "Off: no dock or tab. LT (or the dock key binding) still brings it out for a while."
L.FREE_LABEL = "Free space on docked bags"
L.FREE_DESC = "The free-slot number on each bag in the dock."
L.ANIM_LABEL = "Animate the dock"
L.ANIM_DESC = "Slide in and out instead of appearing."
L.SPEED_LABEL = "Animation speed"
L.SPEED_DESC = "How fast the dock slides."
L.AMMO_PREVIEW = "Preview. Turns yellow below 200 and red below 50. Shift-drag it anywhere on screen with the mouse."
L.AMMO_SHOW_LABEL = "Show the ammo counter"
L.AMMO_SHOW_DESC = "Only on characters whose ranged weapon uses ammo."
L.AMMO_THEME_LABEL = "Look"
L.AMMO_THEME_DESC = "An item slot, an icon on a plate, or a big number."
L.AMMO_THEME_SLOT = "Slot"
L.AMMO_THEME_PLATE = "Plate"
L.AMMO_THEME_NUMBER = "Number"
L.RESET_POSITION = "Reset position"
L.LBRB_LABEL = "LB / RB jumps between bags"
L.LBRB_DESC = "Lands on the first slot of the previous or next bag."
L.LT_LABEL = "LT opens the bag dock"
L.LT_DESC = "Press LT to open or close the dock, with the cursor on its first bag."
L.RT_LABEL = "RT jumps to settings"
L.RT_DESC = "Press RT to put the cursor on the settings cog. Press it again to go back."
L.HINT_A = "Tab or cog: open it"
L.HINT_Y = "Header: bag options"
L.HINT_X = "Docked bag: collapse"
L.HINT_LB = "Previous bag section"
L.BAGS_DESC = "Rename a bag, or move it up or down. Its name and settings go with it."
L.FIXED_SLOT = "fixed slot"
L.EVERYTHING = "Everything"
L.FOOT_TABS = "Switch tab"
L.FOOT_CHANGE = "Change"
L.FOOT_CLOSE = "Close"
L.SHOW_WELCOME = "Show the welcome screen"

local C = {
	ground = { 0.118, 0.082, 0.055 },    -- #1e150e
	rail = { 0.094, 0.059, 0.035 },      -- #180f09
	inset = { 0.090, 0.059, 0.035 },     -- #170f09
	raised = { 0.173, 0.122, 0.082 },    -- #2c1f15
	activeTab = { 0.227, 0.157, 0.086 }, -- #3a2816
	line = { 0.239, 0.173, 0.094 },      -- #3d2c18
	brass = { 0.722, 0.537, 0.184 },     -- #b8892f
	brassDim = { 0.361, 0.263, 0.125 },  -- #5c4320
	gold = { 0.941, 0.788, 0.416 },      -- #f0c96a
	text = { 0.945, 0.906, 0.816 },      -- #f1e7d0
	soft = { 0.894, 0.847, 0.749 },      -- #e4d8bf
	muted = { 0.749, 0.682, 0.557 },     -- #bfae8e
	off = { 0.227, 0.165, 0.110 },       -- #3a2a1c
	knobOff = { 0.553, 0.478, 0.353 },   -- #8d7a5a
	dark = { 0.102, 0.071, 0.047 },      -- #1a120c
	chip = { 0.227, 0.165, 0.094 },      -- #3a2a18
	deep = { 0.082, 0.055, 0.031 },      -- #150e08
}

local W, H, TITLE_H, FOOT_H, RAIL_W = 800, 540, 46, 36, 190
local PAGE_PAD = 26

local panel
local pages, tabButtons, refreshers, bagRows = {}, {}, {}, {}
local current = "general"

--------------------------------------------------------------------------------
-- Drawing helpers
--------------------------------------------------------------------------------

local function Solid(parent, layer, color, alpha, sublevel)
	local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sublevel)
	t:SetColorTexture(color[1], color[2], color[3], alpha or 1)
	return t
end

-- A `size`-pixel frame of `color` around `frame`.
local function Outline(frame, color, size, layer)
	size = size or 1
	local parts = {}
	for i = 1, 4 do
		parts[i] = Solid(frame, layer or "BORDER", color)
	end
	parts[1]:SetPoint("TOPLEFT"); parts[1]:SetPoint("TOPRIGHT"); parts[1]:SetHeight(size)
	parts[2]:SetPoint("BOTTOMLEFT"); parts[2]:SetPoint("BOTTOMRIGHT"); parts[2]:SetHeight(size)
	parts[3]:SetPoint("TOPLEFT"); parts[3]:SetPoint("BOTTOMLEFT"); parts[3]:SetWidth(size)
	parts[4]:SetPoint("TOPRIGHT"); parts[4]:SetPoint("BOTTOMRIGHT"); parts[4]:SetWidth(size)
	return parts
end

local function SetOutlineColor(parts, color)
	for _, p in ipairs(parts) do
		p:SetColorTexture(color[1], color[2], color[3], 1)
	end
end

local function Text(parent, template, color, size)
	local fs = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
	if size then
		local font, _, flags = fs:GetFont()
		if font then
			fs:SetFont(font, size, flags)
		end
	end
	if color then
		fs:SetTextColor(color[1], color[2], color[3])
	end
	fs:SetJustifyH("LEFT")
	return fs
end

local function Changed(key)
	ns:Fire("SettingsChanged", key)
	for _, refresh in ipairs(refreshers) do
		refresh()
	end
end

--------------------------------------------------------------------------------
-- Controls
--------------------------------------------------------------------------------

-- On/off switch bound to ns.db[key].
local function Switch(parent, key)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(48, 24)
	b.track = Solid(b, "BACKGROUND", C.off)
	b.track:SetAllPoints()
	Outline(b, C.brass)
	b.knob = Solid(b, "ARTWORK", C.knobOff)
	b.knob:SetSize(18, 18)
	table.insert(refreshers, function()
		local on = ns.db[key] and true or false
		b.track:SetColorTexture(unpack(on and C.brass or C.off))
		b.knob:SetColorTexture(unpack(on and C.dark or C.knobOff))
		b.knob:ClearAllPoints()
		if on then
			b.knob:SetPoint("RIGHT", b, "RIGHT", -3, 0)
		else
			b.knob:SetPoint("LEFT", b, "LEFT", 3, 0)
		end
	end)
	b:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
		ns.db[key] = not ns.db[key]
		Changed(key)
	end)
	return b
end

-- Segmented choice bound to ns.db[key]: choices = { { value, label }, ... }.
local function Segmented(parent, key, choices)
	local box = CreateFrame("Frame", nil, parent)
	Solid(box, "BACKGROUND", C.deep):SetAllPoints()
	Outline(box, C.brassDim)
	local x, buttons = 3, {}
	for _, choice in ipairs(choices) do
		local b = CreateFrame("Button", nil, box)
		b.label = Text(b, "GameFontHighlight", C.soft, 13)
		b.label:SetPoint("CENTER")
		b.label:SetText(choice[2])
		local w = math.ceil(b.label:GetUnboundedStringWidth()) + 24
		b:SetSize(w, 28)
		b:SetPoint("LEFT", box, "LEFT", x, 0)
		b.bg = Solid(b, "BACKGROUND", C.brass, 1, 1)
		b.bg:SetAllPoints()
		local hl = Solid(b, "HIGHLIGHT", C.brass, 0.25)
		hl:SetAllPoints()
		b.value = choice[1]
		b:SetScript("OnClick", function()
			PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
			ns.db[key] = choice[1]
			Changed(key)
		end)
		x = x + w + 3
		buttons[#buttons + 1] = b
	end
	box:SetSize(x, 34)
	table.insert(refreshers, function()
		for _, b in ipairs(buttons) do
			local active = ns.db[key] == b.value
			b.bg:SetShown(active)
			b.label:SetTextColor(unpack(active and C.dark or C.soft))
		end
	end)
	return box
end

local function GoldButton(parent, label, onClick)
	local b = CreateFrame("Button", nil, parent)
	b.label = Text(b, "GameFontNormal", C.gold, 14)
	b.label:SetPoint("CENTER")
	b.label:SetText(label)
	b:SetSize(math.ceil(b.label:GetUnboundedStringWidth()) + 32, 32)
	Solid(b, "BACKGROUND", C.raised):SetAllPoints()
	Outline(b, C.brass)
	local hl = Solid(b, "HIGHLIGHT", C.brass, 0.25)
	hl:SetAllPoints()
	b:SetScript("OnClick", onClick)
	return b
end

--------------------------------------------------------------------------------
-- Pages
--------------------------------------------------------------------------------

local function NewPage(id, title)
	local page = CreateFrame("Frame", nil, panel)
	page:SetPoint("TOPLEFT", panel, "TOPLEFT", RAIL_W + PAGE_PAD, -(TITLE_H + 20))
	page:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -PAGE_PAD, FOOT_H + 12)
	page:Hide()
	local heading = Text(page, "GameFontNormalLarge", C.gold, 20)
	heading:SetPoint("TOPLEFT")
	heading:SetText(title)
	local line = page:CreateTexture(nil, "ARTWORK")
	line:SetColorTexture(1, 1, 1, 1)
	line:SetHeight(1)
	line:SetPoint("TOPLEFT", heading, "BOTTOMLEFT", 0, -9)
	line:SetPoint("RIGHT", page, "RIGHT")
	line:SetGradient("HORIZONTAL", CreateColor(C.brass[1], C.brass[2], C.brass[3], 1),
		CreateColor(C.brass[1], C.brass[2], C.brass[3], 0))
	page.y = 44
	pages[id] = page
	return page
end

-- A label and description on the left, a control on the right.
local function Row(page, label, desc, control)
	local l = Text(page, "GameFontHighlight", C.text, 15)
	l:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.y)
	l:SetText(label)
	local d = Text(page, "GameFontHighlightSmall", C.muted, 13)
	d:SetPoint("TOPLEFT", l, "BOTTOMLEFT", 0, -3)
	d:SetPoint("RIGHT", page, "RIGHT", -((control and control:GetWidth() or 0) + 16), 0)
	d:SetText(desc)
	if control then
		control:ClearAllPoints()
		control:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -(page.y + 18 - control:GetHeight() / 2))
	end
	page.y = page.y + 52
end

-- A framed inset box across the page, `height` tall.
local function Inset(page, height)
	local box = CreateFrame("Frame", nil, page)
	box:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.y)
	box:SetPoint("RIGHT", page, "RIGHT")
	box:SetHeight(height)
	Solid(box, "BACKGROUND", C.inset):SetAllPoints()
	Outline(box, C.line)
	page.y = page.y + height + 18
	return box
end

local function BuildGeneral()
	local page = NewPage("general", L.TAB_GENERAL)
	Row(page, L.LAYOUT_LABEL, L.LAYOUT_DESC,
		Segmented(page, "layout", { { "separate", L.LAYOUT_BYBAG }, { "type", L.LAYOUT_BYTYPE }, { "unified", L.UNIFIED } }))
	Row(page, L.UNIFY_LABEL, L.UNIFY_DESC, Switch(page, "unifyStacks"))
	Row(page, L.PORTRAIT_LABEL, L.PORTRAIT_DESC,
		Segmented(page, "capacityMode", { { "free", L.FREE_SHORT }, { "usedtotal", L.USED_TOTAL_LABEL }, { "hidden", HIDE or "Hidden" } }))
	Row(page, L.NAMES_LABEL, L.NAMES_DESC, Switch(page, "showHeaderNames"))
	Row(page, L.CAPS_LABEL, L.CAPS_DESC, Switch(page, "showHeaderCapacity"))
	local again = GoldButton(page, L.SHOW_WELCOME, function()
		panel:Hide()
		ns:ShowWelcome()
	end)
	again:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -(page.y + 6))
end

-- One preview slot: an icon, a quest border (`color` nil: Blizzard's gold), a badge, a count.
local function PreviewSlot(box, x, icon, color, badge, count, countColor, caption)
	local slot = CreateFrame("Frame", nil, box)
	slot:SetSize(40, 40)
	slot:SetPoint("TOPLEFT", box, "TOPLEFT", x + 40, -14)
	local tex = slot:CreateTexture(nil, "ARTWORK")
	tex:SetAllPoints()
	tex:SetTexture(icon)
	local border = slot:CreateTexture(nil, "OVERLAY", nil, 1)
	border:SetAllPoints()
	border:SetTexture(TEXTURE_ITEM_QUEST_BORDER)
	if color then
		border:SetDesaturated(true)
		border:SetVertexColor(color[1], color[2], color[3])
	end
	local b = slot:CreateTexture(nil, "OVERLAY", nil, 6)
	b:SetSize(18, 18)
	b:SetPoint("TOPLEFT", slot, "TOPLEFT", -3, 3)
	if badge == "check" then
		if not b:SetAtlas("common-icon-checkmark") then
			b:SetTexture([[Interface\RaidFrame\ReadyCheck-Ready]])
		end
	else
		ns.SetArt(b, badge)
	end
	local n = Text(slot, "NumberFontNormal", countColor or C.text)
	n:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -2, 2)
	n:SetJustifyH("RIGHT")
	n:SetText(count)
	local cap = Text(box, "GameFontHighlightSmall", C.muted, 12)
	cap:SetPoint("TOP", slot, "BOTTOM", 0, -6)
	cap:SetJustifyH("CENTER")
	cap:SetText(caption)
end

local function BuildQuest()
	local page = NewPage("quest", L.TAB_QUEST)
	local box = Inset(page, 92)
	PreviewSlot(box, 0, [[Interface\Icons\INV_Misc_Bone_01]], nil, "BadgeInProgress", "3/8", C.text, L.Q_COLLECTING)
	PreviewSlot(box, 130, [[Interface\Icons\INV_Misc_Candle_01]], { 0.3, 1, 0.3 }, "check", "8/8", { 0.45, 1, 0.45 }, L.Q_READY)
	PreviewSlot(box, 260, [[Interface\Icons\INV_Misc_Bone_02]], { 1, 0.22, 0.15 }, "BadgeNoQuest", "2", C.text, L.Q_UNNEEDED)
	Row(page, L.BADGES_LABEL, L.BADGES_DESC, Switch(page, "markUnneededQuestItems"))
	Row(page, L.PROGRESS_LABEL, L.PROGRESS_DESC, Switch(page, "showQuestProgress"))
end

local function BuildDock()
	local page = NewPage("dock", L.TAB_DOCK)
	Row(page, L.DOCK_SHOW_LABEL, L.DOCK_SHOW_DESC, Switch(page, "showDock"))
	Row(page, L.FREE_LABEL, L.FREE_DESC, Switch(page, "showBagCapacity"))
	Row(page, L.ANIM_LABEL, L.ANIM_DESC, Switch(page, "animateDrawer"))
	Row(page, L.SPEED_LABEL, L.SPEED_DESC,
		Segmented(page, "animSpeed", { { 1, L.SLOW }, { 2, L.NORMAL }, { 3, L.FAST } }))
end

local function BuildAmmo()
	local page = NewPage("ammo", L.TAB_AMMO)
	local box = Inset(page, 70)
	local badge = ns.CreateAmmoBadge(box)
	badge:SetPoint("LEFT", box, "LEFT", 22, 0)
	local note = Text(box, "GameFontHighlightSmall", C.muted, 13)
	note:SetPoint("LEFT", badge, "RIGHT", 22, 0)
	note:SetPoint("RIGHT", box, "RIGHT", -14, 0)
	note:SetText(L.AMMO_PREVIEW)
	table.insert(refreshers, function()
		-- In the chosen look, with the character's own ammo when it has some; otherwise a sample.
		ns.ApplyAmmoTheme(badge, ns.db.ammoTheme)
		ns.FillAmmoBadge(badge, 1342)
	end)
	Row(page, L.AMMO_SHOW_LABEL, L.AMMO_SHOW_DESC, Switch(page, "showAmmoCounter"))
	Row(page, L.AMMO_THEME_LABEL, L.AMMO_THEME_DESC, Segmented(page, "ammoTheme",
		{ { "slot", L.AMMO_THEME_SLOT }, { "plate", L.AMMO_THEME_PLATE }, { "number", L.AMMO_THEME_NUMBER } }))

	local reset = GoldButton(page, L.RESET_POSITION, function()
		ns:ResetAmmoCounter()
	end)
	reset:SetPoint("TOPRIGHT", page, "TOPRIGHT", 0, -page.y)
end

-- The game's own controller glyph for a button (follows the active controller's icon set).
local PAD_KEYS = {
	A = { "GAMEPAD_FACE_BOTTOM", "PAD1" },
	B = { "GAMEPAD_FACE_RIGHT", "PAD2" },
	X = { "GAMEPAD_FACE_LEFT", "PAD3" },
	Y = { "GAMEPAD_FACE_TOP", "PAD4" },
	LB = { "GAMEPAD_SHOULDER_LEFT", "PADLSHOULDER" },
	RB = { "GAMEPAD_SHOULDER_RIGHT", "PADRSHOULDER" },
}

local function Glyph(parent, key, size)
	local pad = PAD_KEYS[key]
	local input = pad and (_G[pad[1]] or pad[2])
	local ok, icon = pcall(CreateFrame, "Frame", nil, parent, "InputIconTextureFrameTemplate")
	if ok and icon and icon.SetInputKey and pcall(icon.SetInputKey, icon, input) then
		icon:SetSize(size, size)
		return icon
	end
	-- Fallback (template missing): a lettered chip.
	if icon then
		icon:Hide()
	end
	local chip = CreateFrame("Frame", nil, parent)
	chip:SetSize(key:len() > 1 and size + 6 or size, size)
	Solid(chip, "BACKGROUND", C.chip):SetAllPoints()
	local k = Text(chip, "GameFontNormalSmall", C.gold)
	k:SetPoint("CENTER")
	k:SetText(key)
	return chip
end

local function HintTile(page, x, y, key, text)
	local tile = CreateFrame("Frame", nil, page)
	tile:SetPoint("TOPLEFT", page, "TOPLEFT", x, -y)
	tile:SetSize(266, 40)
	Solid(tile, "BACKGROUND", C.inset):SetAllPoints()
	Outline(tile, C.line)
	local chip = Glyph(tile, key, 26)
	chip:SetPoint("LEFT", tile, "LEFT", 10, 0)
	local t = Text(tile, "GameFontHighlight", C.text, 13)
	t:SetPoint("LEFT", chip, "RIGHT", 10, 0)
	t:SetText(text)
end

local function BuildController()
	local page = NewPage("pad", L.TAB_CONTROLLER)
	Row(page, L.LBRB_LABEL, L.LBRB_DESC, Switch(page, "shoulderSections"))
	Row(page, L.LT_LABEL, L.LT_DESC, Switch(page, "triggerDock"))
	Row(page, L.RT_LABEL, L.RT_DESC, Switch(page, "triggerTop"))
	local y = page.y
	HintTile(page, 0, y, "A", L.HINT_A)
	HintTile(page, 278, y, "Y", L.HINT_Y)
	HintTile(page, 0, y + 50, "X", L.HINT_X)
	HintTile(page, 278, y + 50, "LB", L.HINT_LB)
end

local function SlotLabel(bag)
	if ns.IsBackpack(bag) then
		return BAG_NAME_BACKPACK or "Backpack"
	elseif ns.IsKeyring(bag) then
		return KEYRING or "Keyring"
	elseif ns.IsReagentBag(bag) then
		return "Reagent bag"
	end
	return "Bag " .. bag
end

local function SmallArrow(parent, up, onClick)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(28, 28)
	Solid(b, "BACKGROUND", { 0.141, 0.098, 0.063 }):SetAllPoints()
	Outline(b, C.brassDim)
	local arrow = b:CreateTexture(nil, "ARTWORK")
	arrow:SetSize(16, 16)
	arrow:SetPoint("CENTER")
	arrow:SetTexture([[Interface\Buttons\Arrow-Up-Up]])
	if not up then
		arrow:SetTexCoord(0, 1, 1, 0)
	end
	arrow:SetVertexColor(C.gold[1], C.gold[2], C.gold[3])
	local hl = Solid(b, "HIGHLIGHT", C.brass, 0.25)
	hl:SetAllPoints()
	b:SetScript("OnClick", onClick)
	return b
end

local function BuildBags()
	local page = NewPage("names", L.TAB_BAGS)
	local intro = Text(page, "GameFontHighlightSmall", C.muted, 13)
	intro:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -page.y)
	intro:SetText(L.BAGS_DESC)
	page.y = page.y + 24
	for i = 1, 7 do
		local row = CreateFrame("Frame", nil, page)
		row:SetPoint("TOPLEFT", page, "TOPLEFT", 0, -(page.y + (i - 1) * 44))
		row:SetPoint("RIGHT", page, "RIGHT")
		row:SetHeight(40)
		row.icon = row:CreateTexture(nil, "ARTWORK")
		row.icon:SetSize(30, 30)
		row.icon:SetPoint("LEFT", row, "LEFT", 4, 0)
		row.slot = Text(row, "GameFontHighlightSmall", C.muted, 11)
		row.slot:SetPoint("TOPLEFT", row.icon, "TOPRIGHT", 12, 3)
		-- The name: a button that opens the rename box (works with mouse and controller).
		row.name = CreateFrame("Button", nil, row)
		row.name:SetPoint("BOTTOMLEFT", row.icon, "BOTTOMRIGHT", 12, -3)
		row.name:SetSize(230, 20)
		row.name.text = Text(row.name, "GameFontHighlight", C.text, 15)
		row.name.text:SetPoint("LEFT")
		row.name.text:SetPoint("RIGHT")
		row.name.text:SetWordWrap(false)
		local underline = Solid(row.name, "ARTWORK", C.brassDim)
		underline:SetHeight(1)
		underline:SetPoint("BOTTOMLEFT", row.name, "BOTTOMLEFT", 0, -1)
		underline:SetPoint("BOTTOMRIGHT", row.name, "BOTTOMRIGHT", 0, -1)
		local hl = Solid(row.name, "HIGHLIGHT", C.brass, 0.18)
		hl:SetAllPoints()
		row.name:SetScript("OnClick", function()
			ns:ShowRenameDialog(row.bag)
		end)
		row.down = SmallArrow(row, false, function()
			ns:MoveBag(row.bag, 1)
		end)
		row.down:SetPoint("RIGHT", row, "RIGHT", 0, 0)
		row.up = SmallArrow(row, true, function()
			ns:MoveBag(row.bag, -1)
		end)
		row.up:SetPoint("RIGHT", row.down, "LEFT", -6, 0)
		row.fixed = Text(row, "GameFontHighlightSmall", { 0.671, 0.604, 0.482 }, 12)
		row.fixed:SetPoint("RIGHT", row, "RIGHT", -2, 0)
		row.fixed:SetText(L.FIXED_SLOT)
		row.chip = CreateFrame("Frame", nil, row)
		row.chip:SetHeight(20)
		row.chip:SetPoint("RIGHT", row, "RIGHT", -82, 0)
		Outline(row.chip, C.brassDim)
		row.chip.text = Text(row.chip, "GameFontHighlightSmall", C.gold, 12)
		row.chip.text:SetPoint("CENTER")
		bagRows[i] = row
	end
end

local function RefreshBags()
	local bags = ns.DrawerBagList()
	for i, row in ipairs(bagRows) do
		local bag = bags[i]
		row.bag = bag
		row:SetShown(bag ~= nil)
		if bag ~= nil then
			local icon = ns.GetBagIcon(bag)
			row.icon:SetTexture(icon or [[Interface\PaperDoll\UI-PaperDoll-Slot-Bag]])
			row.icon:SetDesaturated(icon == nil)
			row.slot:SetText(SlotLabel(bag))
			local name = ns.GetBagDisplayName(bag)
			row.name.text:SetText(name ~= "" and name or L.EMPTY_SLOT)
			row.name.text:SetTextColor(unpack(ns.GetCustomName(bag) and C.gold or C.text))
			local assign = ns.GetAssignment(bag)
			if not assign and ns.IsBackpack(bag) then
				assign = L.EVERYTHING
			end
			row.chip:SetShown(assign ~= nil)
			row.chip.text:SetText(assign or "")
			row.chip:SetWidth(math.ceil(row.chip.text:GetUnboundedStringWidth()) + 18)
			local upTarget, downTarget = ns.BagMoveTarget(bag, -1), ns.BagMoveTarget(bag, 1)
			local movable = ns.IsStandardBagSlot(bag)
			row.up:SetShown(movable)
			row.down:SetShown(movable)
			row.up:SetEnabled(upTarget ~= nil)
			row.down:SetEnabled(downTarget ~= nil)
			row.up:SetAlpha(upTarget and 1 or 0.35)
			row.down:SetAlpha(downTarget and 1 or 0.35)
			row.fixed:SetShown(not movable)
		end
	end
end

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------

local TABS = {
	{ id = "general", label = L.TAB_GENERAL, icon = [[Interface\Icons\INV_Misc_Bag_08]] },
	{ id = "quest", label = L.TAB_QUEST, icon = [[Interface\Icons\INV_Misc_Note_01]] },
	{ id = "dock", label = L.TAB_DOCK, icon = [[Interface\Icons\INV_Misc_Bag_10]] },
	{ id = "ammo", label = L.TAB_AMMO, icon = [[Interface\Icons\INV_Ammo_Arrow_02]] },
	{ id = "pad", label = L.TAB_CONTROLLER, icon = [[Interface\Icons\INV_Misc_Gear_01]] },
	{ id = "names", label = L.TAB_BAGS, icon = [[Interface\Icons\INV_Misc_Bag_07]] },
}

-- Controller: after a page change, let SmartNavigation see the new page's buttons (and move the
-- cursor to the tab when LB / RB changed it). Public, wrapped setters; out of combat only.
local function NavRefresh(focus)
	if not (ns.IsGamepadUI() and SmartNavigation and panel:IsShown()) then
		return
	end
	ns:WhenUnrestricted("panelNav", function()
		if panel:IsShown() then
			SmartNavigation:RefreshButtonGroups(panel)
			if focus and focus:IsVisible() then
				SmartNavigation:SetTargetButtonForFrame(panel, focus)
			end
		end
	end)
end

local function ShowTab(id, moveFocus)
	current = id
	for tid, page in pairs(pages) do
		page:SetShown(tid == id)
	end
	local focus
	for _, b in ipairs(tabButtons) do
		local active = b.id == id
		b.bg:SetShown(active)
		SetOutlineColor(b.outline, active and C.brass or C.rail)
		b.label:SetTextColor(unpack(active and C.gold or C.soft))
		if active then
			focus = b
		end
	end
	if id == "names" then
		RefreshBags()
	end
	NavRefresh(moveFocus and focus or nil)
end

local function StepTab(dir)
	for i, tab in ipairs(TABS) do
		if tab.id == current then
			local nextTab = TABS[((i - 1 + dir) % #TABS) + 1]
			PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
			ShowTab(nextTab.id, true)
			return
		end
	end
end

local function BuildRail()
	local rail = CreateFrame("Frame", nil, panel)
	rail:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -TITLE_H)
	rail:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 2, FOOT_H)
	rail:SetWidth(RAIL_W)
	Solid(rail, "BACKGROUND", C.rail):SetAllPoints()
	local edge = Solid(rail, "BORDER", C.line)
	edge:SetPoint("TOPRIGHT"); edge:SetPoint("BOTTOMRIGHT"); edge:SetWidth(1)
	for i, tab in ipairs(TABS) do
		local b = CreateFrame("Button", nil, rail)
		b.id = tab.id
		b:SetSize(RAIL_W - 20, 42)
		b:SetPoint("TOPLEFT", rail, "TOPLEFT", 10, -14 - (i - 1) * 46)
		b.bg = Solid(b, "BACKGROUND", C.activeTab)
		b.bg:SetAllPoints()
		b.outline = Outline(b, C.rail)
		local hl = Solid(b, "HIGHLIGHT", C.activeTab, 0.6)
		hl:SetAllPoints()
		local icon = b:CreateTexture(nil, "ARTWORK")
		icon:SetSize(24, 24)
		icon:SetPoint("LEFT", b, "LEFT", 10, 0)
		icon:SetTexture(tab.icon)
		icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		b.label = Text(b, "GameFontHighlight", C.soft, 15)
		b.label:SetPoint("LEFT", icon, "RIGHT", 10, 0)
		b.label:SetText(tab.label)
		b:SetScript("OnClick", function()
			PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
			ShowTab(tab.id)
		end)
		tabButtons[#tabButtons + 1] = b
	end
end

--------------------------------------------------------------------------------
-- Frame
--------------------------------------------------------------------------------

-- Button chips then a label, starting at `x`; returns the x after the label.
local function FootHint(foot, x, keys, text)
	for _, key in ipairs(keys) do
		local chip = Glyph(foot, key, 22)
		chip:SetPoint("LEFT", foot, "LEFT", x, 0)
		x = x + chip:GetWidth() + 4
	end
	local t = Text(foot, "GameFontHighlightSmall", C.muted, 13)
	t:SetPoint("LEFT", foot, "LEFT", x + 3, 0)
	t:SetText(text)
	return x + 3 + math.ceil(t:GetUnboundedStringWidth()) + 22
end

local function CreatePanel()
	panel = CreateFrame("Frame", "BagsyPanel", UIParent)
	panel:SetSize(W, H)
	panel:SetFrameStrata("DIALOG")
	panel:SetPoint("CENTER", UIParent, "CENTER", -80, 30)
	panel:SetClampedToScreen(true)
	panel:EnableMouse(true)
	panel:SetMovable(true)
	panel:Hide()

	Solid(panel, "BACKGROUND", C.ground):SetAllPoints()
	Outline(panel, C.brass, 2, "OVERLAY")

	-- Title band (drag it to move the panel).
	local title = CreateFrame("Frame", nil, panel)
	title:SetPoint("TOPLEFT", 2, -2)
	title:SetPoint("TOPRIGHT", -2, -2)
	title:SetHeight(TITLE_H - 2)
	local band = title:CreateTexture(nil, "BACKGROUND")
	band:SetAllPoints()
	band:SetColorTexture(1, 1, 1, 1)
	band:SetGradient("VERTICAL", CreateColor(0.149, 0.098, 0.059, 1), CreateColor(0.227, 0.157, 0.086, 1))
	local rule = Solid(title, "BORDER", C.brass)
	rule:SetPoint("BOTTOMLEFT"); rule:SetPoint("BOTTOMRIGHT"); rule:SetHeight(1)
	title:EnableMouse(true)
	title:RegisterForDrag("LeftButton")
	title:SetScript("OnDragStart", function()
		panel:StartMoving()
	end)
	title:SetScript("OnDragStop", function()
		panel:StopMovingOrSizing()
		panel:SetUserPlaced(false)
	end)
	local bagIcon = title:CreateTexture(nil, "ARTWORK")
	bagIcon:SetSize(26, 26)
	bagIcon:SetPoint("LEFT", title, "LEFT", 14, 0)
	bagIcon:SetTexture([[Interface\Icons\INV_Misc_Bag_08]])
	bagIcon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
	local name = Text(title, "GameFontNormalLarge", C.gold, 20)
	name:SetPoint("LEFT", bagIcon, "RIGHT", 10, 0)
	name:SetText(L.PANEL_TITLE)
	local sub = Text(title, "GameFontHighlight", C.muted, 14)
	sub:SetPoint("LEFT", name, "RIGHT", 10, -1)
	sub:SetText(L.SETTINGS)
	local close = CreateFrame("Button", nil, title, "UIPanelCloseButton")
	close:SetPoint("RIGHT", title, "RIGHT", -6, 0)
	close:SetScript("OnClick", function() -- the template would hide only the title band
		panel:Hide()
	end)

	BuildRail()
	BuildGeneral()
	BuildQuest()
	BuildDock()
	BuildAmmo()
	BuildController()
	BuildBags()

	-- Controller hints (shown in the controller UI only).
	local foot = CreateFrame("Frame", nil, panel)
	foot:SetPoint("BOTTOMLEFT", 2, 2)
	foot:SetPoint("BOTTOMRIGHT", -2, 2)
	foot:SetHeight(FOOT_H - 2)
	Solid(foot, "BACKGROUND", C.deep):SetAllPoints()
	local footRule = Solid(foot, "BORDER", C.line)
	footRule:SetPoint("TOPLEFT"); footRule:SetPoint("TOPRIGHT"); footRule:SetHeight(1)
	local x = FootHint(foot, 18, { "LB", "RB" }, L.FOOT_TABS)
	x = FootHint(foot, x, { "A" }, L.FOOT_CHANGE)
	FootHint(foot, x, { "B" }, L.FOOT_CLOSE)
	panel.foot = foot

	-- B on a controller: SmartNavigation calls this through its taint-safe optional-call helper.
	panel.SmartNavigationCloseHandler = function()
		panel:Hide()
		return true
	end
	panel:HookScript("OnShow", function(self)
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameShown(self)
		end
	end)
	panel:HookScript("OnHide", function(self)
		if GamepadMode and GamepadMode.FrameControlsManager and ns.IsGamepadUI() then
			GamepadMode.FrameControlsManager:FrameHidden(self)
		end
	end)

	-- LB / RB switch tabs (a fresh press each).
	local lbWas, rbWas = false, false
	panel:SetScript("OnUpdate", function()
		if not ns.IsGamepadUI() then
			return
		end
		local lb = IsKeyDown(GAMEPAD_SHOULDER_LEFT or "PADLSHOULDER") and true or false
		local rb = IsKeyDown(GAMEPAD_SHOULDER_RIGHT or "PADRSHOULDER") and true or false
		if lb and not lbWas then
			StepTab(-1)
		elseif rb and not rbWas then
			StepTab(1)
		end
		lbWas, rbWas = lb, rb
	end)

	table.insert(refreshers, RefreshBags)
end

-- Change a setting from outside the panel (the cog's quick menu).
function ns:SetSetting(key, value)
	ns.db[key] = value
	Changed(key)
end

-- tab: open on that page ("general", "quest", "dock", "ammo", "pad", "names").
function ns:OpenPanel(tab)
	if ns:IsRestricted() and ns.IsGamepadUI() then
		UIErrorsFrame:AddMessage(L.PANEL_COMBAT, ns.COLORS.warning:GetRGB())
		return
	end
	if not panel then
		CreatePanel()
	end
	panel.foot:SetShown(ns.IsGamepadUI())
	for _, refresh in ipairs(refreshers) do
		refresh()
	end
	if tab and pages[tab] then
		current = tab
	end
	ShowTab(current)
	panel:Show()
	NavRefresh()
end

-- The cog's quick menu: the layout, the bag dock (shown or not, and open it now, even when it's
-- hidden), and a way into each settings page. Bagsy's own menu window (BagOptions.lua).
function ns:ShowQuickMenu(anchor)
	ns:ShowMenu(L.PANEL_TITLE, function(add)
		add("title", L.QUICK_LAYOUT)
		for _, choice in ipairs({ { "separate", L.LAYOUT_BYBAG }, { "type", L.LAYOUT_BYTYPE }, { "unified", L.UNIFIED } }) do
			add("radio", choice[2], function()
				return ns.db.layout == choice[1]
			end, function()
				ns:SetSetting("layout", choice[1])
			end)
		end
		add("check", L.UNIFY_LABEL, function()
			return ns.db.unifyStacks
		end, function()
			ns:SetSetting("unifyStacks", not ns.db.unifyStacks)
		end)
		add("title", L.QUICK_DOCK)
		add("check", L.DOCK_SHOW_LABEL, function()
			return ns.db.showDock
		end, function()
			ns:SetSetting("showDock", not ns.db.showDock)
		end)
		add("button", L.QUICK_OPEN_DOCK, function()
			if ns.DockHidden() then
				ns:PeekDock()
			else
				ns:SetDrawerOpen(true, false, true)
			end
		end)
		add("title", L.SETTINGS)
		for _, t in ipairs(TABS) do
			add("button", t.label, function()
				-- Open after the menu has closed and handed controller focus back.
				RunNextFrame(function()
					ns:OpenPanel(t.id)
				end)
			end)
		end
	end, anchor, "below", { combat = L.PANEL_COMBAT })
end

-- The look and controls, shared with the welcome screen (Welcome.lua). Their switches register
-- in the same refresh list, so a change in one window shows in the other.
ns.PanelUI = {
	C = C,
	Solid = Solid,
	Outline = Outline,
	Text = Text,
	Switch = Switch,
	Segmented = Segmented,
	GoldButton = GoldButton,
	Glyph = Glyph,
	Refresh = function()
		for _, refresh in ipairs(refreshers) do
			refresh()
		end
	end,
}

ns:On("BagsChanged", function()
	if panel and panel:IsShown() then
		RefreshBags()
	end
end)

ns:On("NamesChanged", function()
	if panel and panel:IsShown() then
		RefreshBags()
	end
end)

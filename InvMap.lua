-- Bagsy: an inventory map. Off by default (General: "Inventory map").
--
-- Always on screen once turned on, in the style of FFXIV's inventory grid: each bag is a block of
-- little bubbles (COLS across, room for ROWS down: the biggest bag is 22 slots) with its icon
-- on top, the blocks side by side, and how much
-- general space is free under them, and your gold at the bottom right (hover it for the gold on
-- every character: Alts.lua). A bubble holding something takes its item's quality colour; an
-- empty one is dim, with a fainter shine. Special bags (quivers, ammo, soul, profession and
-- reagent bags) have teal empty dots. There's no background or border: the dots, icons and text
-- carry a drop shadow so they stand out from the game behind them. Each bubble is Bagsy's own art (made by
-- art_src/make_dot.py): a shaded sphere (Media\Dot.tga) tinted with the colour, and a white
-- highlight (Media\DotShine.tga) on top, left untinted so the shine stays white. Edit Mode sets the dot size and the
-- text size (ns.db.invMapDot, ns.db.invMapText) as well as the overall scale.
--
-- Gear wear is left to the game's own durability figure, which shows when it matters.
--
-- In Edit Mode (EditMode.lua) it can be moved and scaled, and its bag icons, "spaces free" and
-- gold each switched off. Shift-drag moves it too. The Ammo & Reagents tab's "Reset position"
-- moves it back with the counters. Hover for each bag's space.
--
-- Clicking the map opens or closes your bags. The click goes through a secure button of Bagsy's
-- (SecureActionButtonTemplate, type "click") that presses the game's own backpack button, so the
-- bag window is opened by Blizzard's code, untainted, as if you'd clicked the backpack, and it
-- works in combat. That button is laid over the map but not anchored to it (anchoring would make
-- the map protected), and only moved or shown out of combat; in Edit Mode it steps aside so the
-- map can be selected.

local _, ns = ...
local L = ns.L

L.INVMAP_FREE = "%d |4space:spaces; free"
L.INVMAP_TITLE = "Bag space"
L.INVMAP_BAG = "%d / %d"
L.INVMAP_HINT = "Click to open your bags. Shift-drag to move, or use Edit Mode."
L.INVMAP_EDIT_NAME = "Bagsy: Inventory map"
L.INVMAP_EDIT_ICONS = "Bag icons"
L.INVMAP_EDIT_FREE = "Spaces free"
L.INVMAP_EDIT_GOLD = "Gold"
L.INVMAP_EDIT_DOT = "Dot size"
L.INVMAP_EDIT_TEXT = "Text size"

local COLS, ROWS, BLOCK_GAP, PAD, ICON = 4, 6, 7, 3, 14
local SHADOW = { 0, 0, 0, 0.85 } -- under every dot, icon and the text, down and right
local DOT = ns.MEDIA .. "Dot" -- a shaded sphere, tinted
local DOT_SHINE = ns.MEDIA .. "DotShine" -- its highlight, untinted
local SHINE_EMPTY = 0.4 -- an empty bubble's shine

-- Dot size (pixels) and the gap between dots, which grows with it.
local function Cell()
	return ns.db.invMapDot or 7
end
local function Gap()
	return math.max(2, math.floor(Cell() * 0.4 + 0.5))
end
local DEFAULT = { point = "BOTTOMRIGHT", x = -260, y = 150 }
local EMPTY = { 0.62, 0.58, 0.52, 0.55 }
local EMPTY_SPECIAL = { 0.35, 0.75, 0.8, 0.6 }
local BACKPACK_ICON = [[Interface\Icons\Inv_misc_bag_08]]

local plate, freeText, goldText, goldHover, click
local clickPending = false
local cells, icons = {}, {}

local function Wanted()
	return ns.db and ns.db.showInvMap
end

local function QualityColour(q)
	local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then
		return c.r, c.g, c.b
	end
	return 1, 1, 1
end

local function BagIcon(bag)
	if bag == (BACKPACK_CONTAINER or 0) then
		return BACKPACK_ICON
	end
	local inv = C_Container.ContainerIDToInventoryID and C_Container.ContainerIDToInventoryID(bag)
	return inv and GetInventoryItemTexture("player", inv) or BACKPACK_ICON
end

-- Smooth at any scale: the disc is filtered (mipmapped) rather than nearest-pixel and doesn't snap
-- to the pixel grid, which would make round edges jagged once scaled. Its texture is set once,
-- when the dot is made. (Bag icons are left plain and set only when they change: asking the game
-- to reload an icon with a filter mode on every redraw crashed it.)
local function Smooth(tex, file)
	if file then
		tex:SetTexture(file, nil, nil, "TRILINEAR")
	end
	if tex.SetSnapToPixelGrid then
		tex:SetSnapToPixelGrid(false)
		tex:SetTexelSnappingBias(0)
	end
end

local function DotAt(i)
	local c = cells[i]
	if not c then
		c = {}
		c.fill = plate:CreateTexture(nil, "ARTWORK")
		Smooth(c.fill, DOT)
		c.shine = plate:CreateTexture(nil, "OVERLAY")
		Smooth(c.shine, DOT_SHINE)
		c.shine:SetAllPoints(c.fill)
		c.shadow = plate:CreateTexture(nil, "BORDER")
		Smooth(c.shadow, DOT)
		c.shadow:SetPoint("TOPLEFT", c.fill, "TOPLEFT", 0, -1)
		c.shadow:SetVertexColor(SHADOW[1], SHADOW[2], SHADOW[3], SHADOW[4])
		cells[i] = c
	end
	return c
end

local function Icon(i)
	local t = icons[i]
	if not t then
		t = plate:CreateTexture(nil, "ARTWORK")
		t:SetSize(ICON, ICON)
		t:SetTexCoord(0.08, 0.92, 0.08, 0.92)
		t.shadow = plate:CreateTexture(nil, "BORDER")
		t.shadow:SetColorTexture(SHADOW[1], SHADOW[2], SHADOW[3], SHADOW[4])
		t.shadow:SetSize(ICON, ICON)
		t.shadow:SetPoint("TOPLEFT", t, "TOPLEFT", 1, -1)
		icons[i] = t
	end
	return t
end

local baseFont
local function SetTextSize(fs, size)
	if not baseFont then
		baseFont = { fs:GetFont() }
	end
	if baseFont[1] then
		fs:SetFont(baseFont[1], size, baseFont[3])
	end
end

local function Layout()
	-- Every block has room for ROWS rows, so the map keeps its height whatever bags you carry; a
	-- bag too big for that gets more columns instead.
	local showIcons, showFree, showGold = ns.db.invMapIcons, ns.db.invMapFree, ns.db.invMapGold
	local head = showIcons and (ICON + 3) or 0
	local CELL, GAP = Cell(), Gap()
	local textSize = ns.db.invMapText or 14
	local n, b, x = 0, 0, PAD
	local tallest = PAD + head + ROWS * (CELL + GAP) - GAP
	for _, bag in ipairs(ns.PLAYER_BAGS) do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		if slots > 0 then
			local _, _, family = ns.GetBagCounts(bag)
			local special = (family or 0) ~= 0 or (ns.IsReagentBag and ns.IsReagentBag(bag))
			if showIcons then
				b = b + 1
				local icon = Icon(b)
				local file = BagIcon(bag)
				if icon.file ~= file then
					icon.file = file
					icon:SetTexture(file)
				end
				icon:ClearAllPoints()
				icon:SetPoint("TOPLEFT", plate, "TOPLEFT", x, -PAD)
				icon:Show()
				icon.shadow:Show()
			end
			local top = PAD + head
			local cols = math.max(COLS, math.ceil(slots / ROWS))
			for slot = 1, slots do
				n = n + 1
				local c = DotAt(n)
				c.fill:SetSize(CELL, CELL)
				c.shadow:SetSize(CELL + 1, CELL + 1)
				local col, row = (slot - 1) % cols, math.floor((slot - 1) / cols)
				c.fill:ClearAllPoints()
				c.fill:SetPoint("TOPLEFT", plate, "TOPLEFT", x + col * (CELL + GAP), -(top + row * (CELL + GAP)))
				local info = C_Container.GetContainerItemInfo(bag, slot)
				if info then
					local r, g, b2 = QualityColour(info.quality)
					c.fill:SetVertexColor(r, g, b2, 1)
					c.shine:SetAlpha(1)
				else
					local e = special and EMPTY_SPECIAL or EMPTY
					c.fill:SetVertexColor(e[1], e[2], e[3], e[4])
					c.shine:SetAlpha(SHINE_EMPTY)
				end
				c.fill:Show()
				c.shine:Show()
				c.shadow:Show()
			end
			x = x + cols * (CELL + GAP) - GAP + BLOCK_GAP
		end
	end
	for j = n + 1, #cells do
		cells[j].fill:Hide()
		cells[j].shine:Hide()
		cells[j].shadow:Hide()
	end
	for j = b + 1, #icons do
		icons[j]:Hide()
		icons[j].shadow:Hide()
	end
	SetTextSize(freeText, textSize)
	SetTextSize(goldText, textSize)
	local _, _, free = ns.GetGeneralCapacity()
	freeText:SetText(showFree and L.INVMAP_FREE:format(free) or "")
	freeText:SetShown(showFree)
	freeText:ClearAllPoints()
	freeText:SetPoint("TOPLEFT", plate, "TOPLEFT", PAD, -(tallest + 3))
	goldText:SetText(showGold and ns.MoneyString(GetMoney()) or "")
	goldText:SetShown(showGold)
	goldHover:SetShown(showGold)
	goldText:ClearAllPoints()
	local freeW = showFree and (freeText:GetStringWidth() or 0) or 0
	local goldW = showGold and (goldText:GetStringWidth() or 0) or 0
	local width = math.max(x - BLOCK_GAP + PAD, PAD + freeW + 10 + goldW + PAD)
	goldText:SetPoint("TOPRIGHT", plate, "TOPLEFT", width - PAD, -(tallest + 3))
	local foot = (showFree or showGold) and (3 + textSize) or 0
	plate:SetSize(width, tallest + foot + PAD)
end

-- Lay the click button over the map, sized and scaled to match. Out of combat only: it's protected.
local function SyncClick()
	if not click then
		return
	end
	if InCombatLockdown() then
		clickPending = true
		return
	end
	clickPending = false
	local left, bottom, width, height
	if plate:IsShown() and not ns.IsEditing() then
		left, bottom, width, height = plate:GetRect()
	end
	if not left then
		click:Hide()
		return
	end
	local s = plate:GetEffectiveScale() / UIParent:GetEffectiveScale()
	click:ClearAllPoints()
	click:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * s, bottom * s)
	click:SetSize(width * s, height * s)
	click:Show()
end

local function Update()
	if not plate then
		return
	end
	if not ns.EditShown(plate, Wanted()) then
		plate:Hide()
		SyncClick()
		return
	end
	Layout()
	plate:Show()
	SyncClick()
end
ns.UpdateInvMap = Update

local function ShowTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	GameTooltip:AddLine(L.INVMAP_TITLE)
	for _, bag in ipairs(ns.PLAYER_BAGS) do
		local slots = C_Container.GetContainerNumSlots(bag) or 0
		if slots > 0 then
			local _, free = ns.GetBagCounts(bag)
			local name = C_Container.GetBagName and C_Container.GetBagName(bag) or (bag == 0 and BACKPACK_TOOLTIP) or ("Bag " .. bag)
			GameTooltip:AddDoubleLine(name, L.INVMAP_BAG:format(slots - free, slots), 1, 1, 1, 1, 1, 1)
		end
	end
	GameTooltip:AddLine(L.INVMAP_HINT, 0.6, 0.6, 0.6)
	GameTooltip:Show()
end

function ns:ResetInvMap()
	if plate then
		ns.EditReset(plate)
		SyncClick()
	end
end

-- The tooltip under the mouse on the click button: the gold's over the gold, else the map's.
local function ClickTooltip(self)
	local overGold = goldHover:IsShown() and goldHover:IsMouseOver()
	if self.tip == overGold then
		return
	end
	self.tip = overGold
	if overGold then
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		ns.AddGoldTooltip(GameTooltip)
		GameTooltip:Show()
	else
		ShowTooltip(self)
	end
end

local function CreateClick()
	local backpack = MainMenuBarBackpackButton
	if click or not backpack then
		return
	end
	if InCombatLockdown() then -- a /reload in combat: set it up once combat ends
		clickPending = true
		return
	end
	click = CreateFrame("Button", "BagsyInvMapClick", UIParent, "SecureActionButtonTemplate")
	click:SetFrameStrata(plate:GetFrameStrata())
	click:SetFrameLevel(plate:GetFrameLevel() + 10)
	click:RegisterForClicks("LeftButtonUp")
	click:SetAttribute("useOnKeyDown", false) -- act on the release, whatever ActionButtonUseKeyDown says
	click:SetAttribute("type1", "click")
	click:SetAttribute("clickbutton1", backpack)
	click:SetAttribute("shift-type1", "") -- shift is for moving the map
	click:RegisterForDrag("LeftButton")
	click:SetScript("OnDragStart", function()
		ns.EditDragStart(plate)
	end)
	click:SetScript("OnDragStop", function()
		ns.EditDragStop(plate)
		SyncClick()
	end)
	click:SetScript("OnEnter", function(self)
		self.tip = nil
		ClickTooltip(self)
		self:SetScript("OnUpdate", ClickTooltip)
	end)
	click:SetScript("OnLeave", function(self)
		self:SetScript("OnUpdate", nil)
		self.tip = nil
		GameTooltip_Hide()
	end)
	click:Hide()
end

local function Create()
	plate = CreateFrame("Frame", "BagsyInvMap", UIParent)
	plate:SetFrameStrata("MEDIUM")
	plate:SetClampedToScreen(true)
	plate:SetMovable(true)
	plate:EnableMouse(true)
	plate:RegisterForDrag("LeftButton")
	plate:Hide()
	freeText = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightExtraSmall")
	freeText:SetShadowOffset(1, -1)
	freeText:SetShadowColor(SHADOW[1], SHADOW[2], SHADOW[3], 1)
	goldText = plate:CreateFontString(nil, "OVERLAY", "GameFontHighlightExtraSmall")
	goldText:SetShadowOffset(1, -1)
	goldText:SetShadowColor(SHADOW[1], SHADOW[2], SHADOW[3], 1)
	goldText:SetJustifyH("RIGHT")
	-- Hovering the gold shows every character's (Alts.lua); dragging still moves the map.
	goldHover = CreateFrame("Frame", nil, plate)
	goldHover:SetPoint("TOPLEFT", goldText, "TOPLEFT", -2, 2)
	goldHover:SetPoint("BOTTOMRIGHT", goldText, "BOTTOMRIGHT", 2, -2)
	goldHover:EnableMouse(true)
	goldHover:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		ns.AddGoldTooltip(GameTooltip)
		GameTooltip:Show()
	end)
	goldHover:SetScript("OnLeave", GameTooltip_Hide)
	goldHover:RegisterForDrag("LeftButton")
	goldHover:SetScript("OnDragStart", function()
		ns.EditDragStart(plate)
	end)
	goldHover:SetScript("OnDragStop", function()
		ns.EditDragStop(plate)
	end)
	plate:SetScript("OnDragStart", ns.EditDragStart)
	plate:SetScript("OnDragStop", ns.EditDragStop)
	plate:SetScript("OnEnter", ShowTooltip)
	plate:SetScript("OnLeave", GameTooltip_Hide)
	ns.Editable(plate, {
		key = "invMap",
		name = L.INVMAP_EDIT_NAME,
		default = DEFAULT,
		showKey = "showInvMap",
		refresh = function()
			ns.UpdateInvMap()
		end,
		settings = {
			ns.EditSetting("Checkbox", "invMapIcons", L.INVMAP_EDIT_ICONS),
			ns.EditSetting("Checkbox", "invMapFree", L.INVMAP_EDIT_FREE),
			ns.EditSetting("Checkbox", "invMapGold", L.INVMAP_EDIT_GOLD),
			ns.EditSetting("Slider", "invMapDot", L.INVMAP_EDIT_DOT, {
				minValue = 3, maxValue = 16, valueStep = 1,
				formatter = function(v)
					return math.floor(v + 0.5)
				end,
			}),
			ns.EditSetting("Slider", "invMapText", L.INVMAP_EDIT_TEXT, {
				minValue = 8, maxValue = 22, valueStep = 1,
				formatter = function(v)
					return math.floor(v + 0.5)
				end,
			}),
		},
	})
	CreateClick()
end

ns:On("Init", function()
	Create()
	Update()
end)

ns:On("CombatEnd", function()
	if clickPending and plate then
		CreateClick()
		SyncClick()
	end
end)

ns:On("SettingsChanged", function(key)
	if key == "showInvMap" or key == "invMapIcons" or key == "invMapFree" or key == "invMapGold"
		or key == "invMapDot" or key == "invMapText" then
		Update()
	end
end)

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "PLAYER_EQUIPMENT_CHANGED", "PLAYER_MONEY" }) do
	events:RegisterEvent(e)
end
events:SetScript("OnEvent", function()
	if plate and plate:IsShown() or Wanted() then
		Update()
	end
end)

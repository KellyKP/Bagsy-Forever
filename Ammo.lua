-- Bagsy: an ammo counter you can place anywhere on screen.
--
-- For characters whose ranged weapon uses ammo (UnitUsesAmmo, as the character sheet checks):
-- a single item-slot-style badge: the equipped ammo's icon with how much of it you carry in the
-- corner, like a stack count (GetInventoryItemCount on the ammo
-- slot: the game's own total across your bags). Yellow below 200, red below 50; with no ammo
-- equipped, the ammo slot's own empty background (as on the character sheet) and a red 0.
--
-- Shift-drag it with the mouse; each character remembers its spot. (Shift, so a stray drag
-- never moves it; the tooltip works either way.) It is Bagsy's own frame on UIParent, never registered with
-- the gamepad frame manager, so the controller cursor never stops on it.

local _, ns = ...
local L = ns.L

L.AMMO_RESET = "Ammo counter moved back to its default spot."
L.AMMO_NONE = "No ammo equipped"
L.AMMO_TOTAL = "Total: %s"

local LOW, VERY_LOW = 200, 50
local DEFAULT_POINT = { "BOTTOM", "BOTTOM", 0, 230 }
local FALLBACK_EMPTY = [[Interface\PaperDoll\UI-PaperDoll-Slot-Ammo]]

local counter
local ammoSlot, emptyTexture

-- The ammo slot's ID and its empty-slot background, both from the game (as the character sheet
-- gets them).
local function AmmoSlot()
	if not ammoSlot then
		local ok, id, texture = pcall(GetInventorySlotInfo, "AmmoSlot")
		ammoSlot = ok and id or 0
		emptyTexture = ok and texture or FALLBACK_EMPTY
	end
	return ammoSlot
end

local function Wanted()
	return ns.db and ns.db.showAmmoCounter and UnitUsesAmmo and UnitUsesAmmo("player")
end

local function SavePosition()
	local point, _, relativePoint, x, y = counter:GetPoint(1)
	ns.cdb.ammoPos = { point, relativePoint, x, y }
end

local function ApplyPosition()
	local p = ns.cdb and ns.cdb.ammoPos or DEFAULT_POINT
	counter:ClearAllPoints()
	counter:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

-- The badge's looks (ns.db.ammoTheme):
--   "slot"    an item slot (icon, the bag-slot border) with the count in the corner (the default)
--   "plate"   the icon and the full count on a dark plate
--   "number"  a small icon and a big count, no backing
-- Panel.lua builds its preview from the same pieces.
local SIZE = 38

local function Edge(frame, r, g, b)
	local parts = {}
	for i = 1, 4 do
		local t = frame:CreateTexture(nil, "BORDER")
		t:SetColorTexture(r, g, b, 1)
		parts[i] = t
	end
	parts[1]:SetPoint("TOPLEFT"); parts[1]:SetPoint("TOPRIGHT"); parts[1]:SetHeight(1)
	parts[2]:SetPoint("BOTTOMLEFT"); parts[2]:SetPoint("BOTTOMRIGHT"); parts[2]:SetHeight(1)
	parts[3]:SetPoint("TOPLEFT"); parts[3]:SetPoint("BOTTOMLEFT"); parts[3]:SetWidth(1)
	parts[4]:SetPoint("TOPRIGHT"); parts[4]:SetPoint("BOTTOMRIGHT"); parts[4]:SetWidth(1)
	return parts
end

function ns.CreateAmmoBadge(parent, name)
	local badge = CreateFrame("Frame", name, parent)
	badge:SetSize(SIZE, SIZE)
	badge.Plate = badge:CreateTexture(nil, "BACKGROUND")
	badge.Plate:SetAllPoints()
	badge.Plate:SetColorTexture(0.047, 0.031, 0.024, 0.88)
	badge.Edge = Edge(badge, 0.45, 0.33, 0.14)
	badge.Icon = badge:CreateTexture(nil, "ARTWORK")
	badge.SlotBorder = badge:CreateTexture(nil, "OVERLAY")
	badge.SlotBorder:SetTexture([[Interface\Buttons\UI-Quickslot2]])
	badge.SlotBorder:SetSize(SIZE * 64 / 37, SIZE * 64 / 37)
	badge.SlotBorder:SetPoint("CENTER")
	badge.Count = badge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	badge.Count:SetJustifyH("RIGHT")
	ns.ApplyAmmoTheme(badge, "slot")
	return badge
end

function ns.ApplyAmmoTheme(badge, theme)
	theme = (theme == "plate" or theme == "number") and theme or "slot"
	badge.theme = theme
	local plate = theme == "plate"
	badge.Plate:SetShown(plate)
	for _, part in ipairs(badge.Edge) do
		part:SetShown(plate)
	end
	badge.SlotBorder:SetShown(theme == "slot")
	badge.Icon:ClearAllPoints()
	badge.Count:ClearAllPoints()
	if theme == "plate" then
		badge.Icon:SetSize(28, 28)
		badge.Icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		badge.Icon:SetPoint("LEFT", badge, "LEFT", 6, 0)
		badge.Count:SetFontObject("GameFontHighlightLarge")
		badge.Count:SetPoint("LEFT", badge.Icon, "RIGHT", 8, 0)
	elseif theme == "number" then
		badge.Icon:SetSize(22, 22)
		badge.Icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
		badge.Icon:SetPoint("LEFT", badge, "LEFT", 0, 0)
		badge.Count:SetFontObject("NumberFontNormal")
		local font = badge.Count:GetFont()
		if font then
			badge.Count:SetFont(font, 24, "OUTLINE")
		end
		badge.Count:SetPoint("LEFT", badge.Icon, "RIGHT", 6, 0)
	else -- slot: as it has always looked
		badge.Icon:SetTexCoord(0, 1, 0, 1)
		badge.Icon:SetAllPoints()
		badge.Count:SetFontObject("NumberFontNormal")
		badge.Count:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", -1, 2)
		badge:SetSize(SIZE, SIZE)
	end
end

-- 950, 1.3k, 12k: short enough to sit in the slot's corner.
local function Short(n)
	if n < 1000 then
		return tostring(n)
	elseif n < 10000 then
		local s = string.format("%.1fk", math.floor(n / 100) / 10)
		return (s:gsub("%.0k$", "k"))
	end
	return math.floor(n / 1000) .. "k"
end

-- Fill a badge from the ammo slot; `sample` stands in when none is equipped (for the preview).
function ns.FillAmmoBadge(badge, sample)
	local slot = AmmoSlot()
	local texture = GetInventoryItemTexture("player", slot)
	local count = texture and GetInventoryItemCount("player", slot) or 0
	if texture then
		badge.Icon:SetTexture(texture)
	elseif sample then
		badge.Icon:SetTexture([[Interface\Icons\INV_Ammo_Arrow_02]])
		count = sample
	else
		badge.Icon:SetTexture(emptyTexture or FALLBACK_EMPTY) -- the empty ammo slot's art
	end
	badge.count = count
	local theme = badge.theme or "slot"
	badge.Count:SetText(theme == "slot" and Short(count) or (BreakUpLargeNumbers and BreakUpLargeNumbers(count) or tostring(count)))
	if count < VERY_LOW then
		badge.Count:SetTextColor(1, 0.25, 0.2)
	elseif count < LOW then
		badge.Count:SetTextColor(1, 0.82, 0.2)
	else
		badge.Count:SetTextColor(1, 1, 1)
	end
	-- Plate and number grow with the count.
	local textW = math.ceil(badge.Count:GetUnboundedStringWidth())
	if theme == "plate" then
		badge:SetSize(6 + 28 + 8 + textW + 12, 40)
	elseif theme == "number" then
		badge:SetSize(22 + 6 + textW, 30)
	end
end

function ns:UpdateAmmoCounter()
	if not counter then
		return
	end
	if not Wanted() then
		counter:Hide()
		return
	end
	if counter.theme ~= ns.db.ammoTheme then
		ns.ApplyAmmoTheme(counter, ns.db.ammoTheme)
	end
	ns.FillAmmoBadge(counter)
	counter:Show()
end

local function CreateCounter()
	counter = ns.CreateAmmoBadge(UIParent, "BagsyAmmoCounter")
	counter:SetFrameStrata("MEDIUM")
	counter:SetClampedToScreen(true)
	counter:SetMovable(true)
	counter:RegisterForDrag("LeftButton")
	counter:Hide()

	counter:SetScript("OnDragStart", function(self)
		if IsShiftKeyDown() then
			self:StartMoving()
		end
	end)
	counter:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		self:SetUserPlaced(false) -- Bagsy saves the spot per character
		SavePosition()
	end)
	counter:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if GetInventoryItemTexture("player", AmmoSlot()) then
			GameTooltip:SetInventoryItem("player", AmmoSlot())
			local total = self.count or 0
			GameTooltip:AddLine(L.AMMO_TOTAL:format(BreakUpLargeNumbers and BreakUpLargeNumbers(total) or total), 1, 1, 1)
		else
			GameTooltip:SetText(L.AMMO_NONE)
		end
		GameTooltip:Show()
	end)
	counter:SetScript("OnLeave", GameTooltip_Hide)

	counter:EnableMouse(true)
	ApplyPosition()
end

function ns:ResetAmmoCounter()
	ns.cdb.ammoPos = nil
	if counter then
		ApplyPosition()
	end
	DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bagsy:|r " .. L.AMMO_RESET)
end

ns:On("Init", function()
	CreateCounter()
	ns:UpdateAmmoCounter()
end)

ns:On("SettingsChanged", function(key)
	if key == "showAmmoCounter" or key == "ammoTheme" then
		ns:UpdateAmmoCounter()
	end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
events:SetScript("OnEvent", function()
	ns:UpdateAmmoCounter()
end)

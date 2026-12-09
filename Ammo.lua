-- Bagsy: an ammo counter you can place anywhere on screen.
--
-- For characters whose ranged weapon uses ammo (UnitUsesAmmo, as the character sheet checks):
-- a single item-slot-style badge: the equipped ammo's icon with how much of it you carry in the
-- corner, like a stack count (GetInventoryItemCount on the ammo
-- slot: the game's own total across your bags). Yellow below 200, red below 50; with no ammo
-- equipped, the ammo slot's own empty background (as on the character sheet) and a red 0.
--
-- Drag it with the mouse; each character remembers its spot. "Lock ammo counter" stops it
-- taking mouse clicks once placed. It is Bagsy's own frame on UIParent, never registered with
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

local function ApplyLock()
	counter:EnableMouse(not ns.db.lockAmmoCounter)
end

-- The badge's look: an item slot (icon, the bag-slot border) with the count in the corner.
-- Panel.lua builds its preview from the same pieces.
local SIZE = 38

function ns.CreateAmmoBadge(parent, name)
	local badge = CreateFrame("Frame", name, parent)
	badge:SetSize(SIZE, SIZE)
	badge.Icon = badge:CreateTexture(nil, "ARTWORK")
	badge.Icon:SetAllPoints()
	local border = badge:CreateTexture(nil, "OVERLAY")
	border:SetTexture([[Interface\Buttons\UI-Quickslot2]])
	border:SetSize(SIZE * 64 / 37, SIZE * 64 / 37)
	border:SetPoint("CENTER")
	badge.Count = badge:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
	badge.Count:SetPoint("BOTTOMRIGHT", badge, "BOTTOMRIGHT", -1, 2)
	badge.Count:SetJustifyH("RIGHT")
	return badge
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
	badge.Count:SetText(Short(count))
	if count < VERY_LOW then
		badge.Count:SetTextColor(1, 0.25, 0.2)
	elseif count < LOW then
		badge.Count:SetTextColor(1, 0.82, 0.2)
	else
		badge.Count:SetTextColor(1, 1, 1)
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
		if not ns.db.lockAmmoCounter then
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

	ApplyPosition()
	ApplyLock()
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
	if key == "lockAmmoCounter" and counter then
		ApplyLock()
	elseif key == "showAmmoCounter" then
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

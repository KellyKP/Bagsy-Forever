-- Bagsy: an ammo counter you can place anywhere on screen.
--
-- For characters whose ranged weapon uses ammo (UnitUsesAmmo, as the character sheet checks):
-- a single item-slot-style badge: the equipped ammo's icon with how much of it you carry in the
-- corner, like a stack count (GetInventoryItemCount on the ammo
-- slot: the game's own total across your bags). Yellow below the warning amount (ns.db.ammoWarn,
-- 200 by default), red below a quarter of it; with no ammo equipped, the ammo slot's own empty
-- background (as on the character sheet) and a red 0.
--
-- Low ammo: once the count drops below the warning amount, one message (mid-screen and in chat)
-- says what's left; it comes again only after you've restocked above it. Clicking the counter,
-- or the "Find the nearest ammo vendor" key binding, runs Find arrows / bullets (AmmoVendors.lua).
--
-- In Edit Mode (EditMode.lua) it can be moved and scaled, its look chosen and switched off.
-- Shift-drag moves it too (shift, so a stray drag never moves it; the tooltip works either way). It is Bagsy's own frame on UIParent, never registered with
-- the gamepad frame manager, so the controller cursor never stops on it.

local _, ns = ...
local L = ns.L

L.AMMO_RESET = "Counters moved back to their default spots."
L.AMMO_NONE = "No ammo equipped"
L.AMMO_TOTAL = "Total: %s"
L.AMMO_LOW = "Ammo low: %s %s left."
L.AMMO_OUT = "Out of ammo!"
L.AMMO_FIND_HINT = "Click the ammo counter to find the nearest vendor."
L.AMMO_CLICK = "Click: find the nearest %s vendor"
L.AMMO_KIND_ARROWS = "arrows"
L.AMMO_KIND_BULLETS = "bullets"
L.AMMO_EDIT_NAME = "Bagsy: Ammo counter"
L.AMMO_EDIT_LOOK = "Look"
L.AMMO_EDIT_LOOK_DESC = "The reagent counters use the same look."

-- Yellow below the warning amount, red below a quarter of it (200 and 50 by default).
local function Low()
	local warn = ns.db and ns.db.ammoWarn
	return (warn and warn > 0) and warn or 200
end
local function VeryLow()
	return math.max(1, math.floor(Low() / 4))
end
local DEFAULT = { point = "BOTTOM", x = 0, y = 230 }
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

local function Applies()
	return UnitUsesAmmo and UnitUsesAmmo("player")
end

-- Whether ammo concerns this character, for the settings: a class that can use bows, guns and
-- crossbows (the rest have wands at most), or anyone who has an ammo weapon equipped or ammo in
-- the ammo slot right now (Forever can differ from Classic, and it costs nothing to be sure).
local AMMO_CLASSES = { HUNTER = true, WARRIOR = true, ROGUE = true }
function ns.UsesAmmo()
	local _, class = UnitClass("player")
	if AMMO_CLASSES[class or ""] then
		return true
	end
	if Applies() then
		return true
	end
	return GetInventoryItemTexture("player", AmmoSlot()) ~= nil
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
	ns.SetBadgeCount(badge, count, Low(), VeryLow())
end

-- A badge's count in its look: red below veryLow, yellow below low, white otherwise. Plate and
-- number grow with it. (The reagent counters use it too: Reagents.lua.)
function ns.SetBadgeCount(badge, count, low, veryLow)
	badge.count = count
	local theme = badge.theme or "slot"
	badge.Count:SetText(theme == "slot" and Short(count) or (BreakUpLargeNumbers and BreakUpLargeNumbers(count) or tostring(count)))
	if count < veryLow then
		badge.Count:SetTextColor(1, 0.25, 0.2)
	elseif count < low then
		badge.Count:SetTextColor(1, 0.82, 0.2)
	else
		badge.Count:SetTextColor(1, 1, 1)
	end
	local textW = math.ceil(badge.Count:GetUnboundedStringWidth())
	if theme == "plate" then
		badge:SetSize(6 + 28 + 8 + textW + 12, 40)
	elseif theme == "number" then
		badge:SetSize(22 + 6 + textW, 30)
	end
end

-- "a" for arrows, "b" for bullets: the equipped ammo, or else what the ranged weapon fires.
function ns.AmmoKind()
	local itemID = GetInventoryItemID("player", AmmoSlot())
	if itemID then
		local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
		if classID == 6 then -- Enum.ItemClass.Projectile
			return subclassID == 3 and "b" or "a"
		end
	end
	local ok, rangedSlot = pcall(GetInventorySlotInfo, "RangedSlot")
	local weapon = ok and GetInventoryItemID("player", rangedSlot)
	if weapon then
		local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(weapon)
		if classID == 2 and subclassID == 3 then -- a gun
			return "b"
		end
	end
	return "a"
end

local function KindName(kind)
	return kind == "b" and L.AMMO_KIND_BULLETS or L.AMMO_KIND_ARROWS
end

function ns:FindAmmo()
	if ns.FindAmmoVendor then
		ns:FindAmmoVendor(ns.AmmoKind()) -- AmmoVendors.lua
	end
end

-- Low ammo: one message per drop below the warning amount.
local warned, warnReady = false, false
local function CheckLowAmmo()
	local warn = ns.db and ns.db.ammoWarn or 0
	if not (warnReady and warn > 0 and UnitUsesAmmo and UnitUsesAmmo("player")) then
		return
	end
	local slot = AmmoSlot()
	local count = GetInventoryItemTexture("player", slot) and GetInventoryItemCount("player", slot) or 0
	if count >= warn then
		warned = false
		return
	end
	if warned then
		return
	end
	warned = true
	local text = count == 0 and L.AMMO_OUT
		or L.AMMO_LOW:format(BreakUpLargeNumbers and BreakUpLargeNumbers(count) or count, KindName(ns.AmmoKind()))
	ns.Alert(text, L.AMMO_FIND_HINT)
end

function ns:UpdateAmmoCounter()
	if not counter then
		return
	end
	if not ns.EditShown(counter, Wanted()) then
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

	counter:SetScript("OnDragStart", ns.EditDragStart)
	counter:SetScript("OnMouseUp", function(self, button)
		-- A click (not a shift-drag) finds the nearest vendor.
		if button == "LeftButton" and not IsShiftKeyDown() and not self.dragging then
			ns:FindAmmo()
		end
		self.dragging = false
	end)
	counter:SetScript("OnDragStop", function(self)
		self.dragging = self.bagsyMoving
		ns.EditDragStop(self)
	end)
	counter:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		if GetInventoryItemTexture("player", AmmoSlot()) then
			GameTooltip:SetInventoryItem("player", AmmoSlot())
			local total = self.count or 0
			GameTooltip:AddLine(L.AMMO_TOTAL:format(BreakUpLargeNumbers and BreakUpLargeNumbers(total) or total), 1, 1, 1)
			GameTooltip:AddLine(L.AMMO_CLICK:format(KindName(ns.AmmoKind())), 0.6, 0.6, 0.6)
		else
			GameTooltip:SetText(L.AMMO_NONE)
		end
		GameTooltip:Show()
	end)
	counter:SetScript("OnLeave", GameTooltip_Hide)

	counter:EnableMouse(true)
	ns.Editable(counter, {
		key = "ammo",
		name = L.AMMO_EDIT_NAME,
		default = DEFAULT,
		showKey = "showAmmoCounter",
		applies = Applies,
		refresh = function()
			ns:UpdateAmmoCounter()
		end,
		settings = {
			ns.EditSetting("Dropdown", "ammoTheme", L.AMMO_EDIT_LOOK, {
				desc = L.AMMO_EDIT_LOOK_DESC,
				values = {
					{ text = L.AMMO_THEME_SLOT, value = "slot" },
					{ text = L.AMMO_THEME_PLATE, value = "plate" },
					{ text = L.AMMO_THEME_NUMBER, value = "number" },
				},
			}),
		},
	})
end

function ns:ResetAmmoCounter()
	if counter then
		ns.EditReset(counter)
	end
	if ns.ResetReagents then
		ns:ResetReagents() -- Reagents.lua: the same button moves the reagent bar back
	end
	if ns.ResetInvMap then
		ns:ResetInvMap() -- InvMap.lua: and the inventory map
	end
	ns.Print(L.AMMO_RESET)
end

ns:On("Init", function()
	CreateCounter()
	ns:UpdateAmmoCounter()
end)

ns:On("SettingsChanged", function(key)
	if key == "showAmmoCounter" or key == "ammoTheme" or key == "ammoWarn" then
		ns:UpdateAmmoCounter()
	end
	if key == "ammoWarn" then
		warned = false
		CheckLowAmmo()
	end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
events:SetScript("OnEvent", function(_, event)
	ns:UpdateAmmoCounter()
	if event == "PLAYER_ENTERING_WORLD" and not warnReady then
		-- Bags and the ammo slot report late on login: wait before the first check.
		C_Timer.After(5, function()
			warnReady = true
			CheckLowAmmo()
		end)
	else
		CheckLowAmmo()
	end
end)

-- Bagsy: class reagent counters, one bar per class.
--
-- Each class with reagents gets one bar of counters: the same badge as the ammo counter (Ammo.lua,
-- its look following ns.db.ammoTheme), the reagent's icon with how many you carry. Red at none,
-- yellow below the reagent's low amount. A counter shows once you know a spell that needs its
-- reagent (IsPlayerSpell), so a low-level character's bar stays short; where each rank of a spell
-- takes a different reagent (Rebirth's seeds, Prayer of Fortitude's candles, Gift of the Wild),
-- the counter follows your highest rank. Soul shards always show for Warlocks. Each counter can be
-- switched off on its own (ns.db.reagentOff[key]); the whole bar with ns.db.showReagents.
--
-- Low warning (ns.db.reagentWarn): one message, mid-screen and in chat, when a reagent drops
-- below its low amount; it comes again only after you've restocked above it.
--
-- Restock (ns.db.reagentRestock, off by default): at a vendor that sells a reagent you use, buy
-- it up to its restock amount (only for gold, never for special currencies or items, and never
-- more than you can afford), with one chat line saying what was bought and what it cost.
--
-- The bar is one element in Edit Mode (EditMode.lua): move it, scale it, switch it off. In Edit
-- Mode a character who knows none of the spells yet sees all of the class's counters, faded, so
-- the bar can still be placed. Hover a counter for the reagent's own tooltip.

local _, ns = ...
local L = ns.L

L.REAGENTS_EDIT_NAME = "Bagsy: Reagents"
L.REAGENTS_LOW = "Low on %s: %d left."
L.REAGENTS_OUT = "Out of %s!"
L.REAGENTS_BOUGHT = "Restocked %s for %s."
L.REAGENTS_CARRYING = "Carrying: %d"

local GAP = 6
local DEFAULT = { point = "BOTTOM", x = 70, y = 230 } -- beside the ammo counter

-- Per class: key, item (or ranks = { { spellID, itemID }, ... } lowest first), spells that need
-- it (any one known shows it), always (shown without a spell), low (yellow below), restock (buy
-- up to; nil: not sold), name and use (English fallbacks for the settings page).
local CLASSES = {
	MAGE = {
		{ key = "teleport", item = 17031, spells = { 3561, 3562, 3563, 3565, 3566, 3567 }, low = 3, restock = 10,
			name = "Rune of Teleportation", use = "Teleport" },
		{ key = "portal", item = 17032, spells = { 10059, 11416, 11417, 11418, 11419, 11420 }, low = 3, restock = 10,
			name = "Rune of Portals", use = "Portal" },
		{ key = "powder", item = 17020, spells = { 23028 }, low = 10, restock = 20,
			name = "Arcane Powder", use = "Arcane Brilliance" },
		{ key = "feather", item = 17056, spells = { 130 }, low = 5, restock = 20,
			name = "Light Feather", use = "Slow Fall" },
	},
	PRIEST = {
		{ key = "candle", ranks = { { 21562, 17028 }, { 21564, 17029 } }, low = 5, restock = 20,
			name = "Holy / Sacred Candle", use = "Prayer of Fortitude" },
		{ key = "feather", item = 17056, spells = { 1706 }, low = 5, restock = 20,
			name = "Light Feather", use = "Levitate" },
	},
	ROGUE = {
		{ key = "flash", item = 5140, spells = { 1856 }, low = 3, restock = 10,
			name = "Flash Powder", use = "Vanish" },
		{ key = "blind", item = 5530, spells = { 2094 }, low = 3, restock = 10,
			name = "Blinding Powder", use = "Blind" },
	},
	SHAMAN = {
		{ key = "ankh", item = 17030, spells = { 20608 }, low = 1, restock = 5,
			name = "Ankh", use = "Reincarnation" },
	},
	DRUID = {
		{ key = "seed", ranks = { { 20484, 17034 }, { 20739, 17035 }, { 20742, 17036 }, { 20747, 17037 }, { 20748, 17038 } },
			low = 1, restock = 5, name = "Rebirth seed", use = "Rebirth" },
		{ key = "gift", ranks = { { 21849, 17021 }, { 21850, 17026 } }, low = 5, restock = 20,
			name = "Wild Berries / Thornroot", use = "Gift of the Wild" },
	},
	PALADIN = {
		{ key = "divinity", item = 17033, spells = { 19752 }, low = 1, restock = 5,
			name = "Symbol of Divinity", use = "Divine Intervention" },
		{ key = "kings", item = 21177, spells = { 25782, 25894, 25898, 25895, 25890, 25899 }, low = 10, restock = 40,
			name = "Symbol of Kings", use = "Greater Blessings" },
	},
	WARLOCK = {
		{ key = "shard", item = 6265, always = true, low = 3,
			name = "Soul Shard", use = "summons, soulstones and more" },
		{ key = "infernal", item = 5565, spells = { 1122 }, low = 1, restock = 5,
			name = "Infernal Stone", use = "Inferno" },
		{ key = "figurine", item = 16583, spells = { 18540 }, low = 1, restock = 3,
			name = "Demonic Figurine", use = "Ritual of Doom" },
	},
}

local bar
local badges = {} -- reused, in order

local function Class()
	local _, class = UnitClass("player")
	return class
end

-- This class's reagents (nil for classes without any).
function ns.ClassReagents()
	return CLASSES[Class() or ""]
end

local function Knows(spellID)
	if IsPlayerSpell then
		return IsPlayerSpell(spellID)
	end
	return IsSpellKnown and IsSpellKnown(spellID)
end

-- The item a reagent counter shows now, or nil while no spell needing it is known.
-- `anyway`: the item even when unknown (the Edit Mode preview).
local function ItemFor(r, anyway)
	if r.ranks then
		for i = #r.ranks, 1, -1 do
			if Knows(r.ranks[i][1]) then
				return r.ranks[i][2]
			end
		end
		return anyway and r.ranks[1][2] or nil
	end
	if r.always or anyway then
		return r.item
	end
	for _, id in ipairs(r.spells) do
		if Knows(id) then
			return r.item
		end
	end
end

function ns.ReagentEnabled(key)
	return not (ns.db.reagentOff and ns.db.reagentOff[key])
end

function ns.SetReagentEnabled(key, on)
	ns.db.reagentOff = ns.db.reagentOff or {}
	ns.db.reagentOff[key] = (not on) or nil
end

-- The counters to show: { reagent, itemID } for each one switched on and known.
local function Active(anyway)
	local list = {}
	for _, r in ipairs(ns.ClassReagents() or {}) do
		if ns.ReagentEnabled(r.key) then
			local item = ItemFor(r, anyway)
			if item then
				list[#list + 1] = { r = r, item = item }
			end
		end
	end
	return list
end
ns.ActiveReagents = Active

local function Count(item)
	local getCount = (C_Item and C_Item.GetItemCount) or GetItemCount
	return getCount and getCount(item) or 0
end

local function ItemName(item, fallback)
	local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(item)
	return name or fallback
end
ns.ReagentName = ItemName

local function Icon(item)
	return C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(item) or 134400
end

--------------------------------------------------------------------------------
-- The bar
--------------------------------------------------------------------------------

local function Badge(i)
	local b = badges[i]
	if not b then
		b = ns.CreateAmmoBadge(bar)
		b:EnableMouse(true)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetItemByID(self.item)
			GameTooltip:AddLine(L.REAGENTS_CARRYING:format(self.count or 0), 1, 1, 1)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", GameTooltip_Hide)
		-- Dragging a counter moves the bar (shift-drag; Edit Mode moves it too).
		b:RegisterForDrag("LeftButton")
		b:SetScript("OnDragStart", function()
			ns.EditDragStart(bar)
		end)
		b:SetScript("OnDragStop", function()
			ns.EditDragStop(bar)
		end)
		badges[i] = b
	end
	return b
end

local function Wanted()
	return ns.db and ns.db.showReagents and ns.ClassReagents() ~= nil
end

function ns:UpdateReagents()
	if not bar then
		return
	end
	local list = Active()
	local preview = false
	if #list == 0 and ns.IsEditing() and ns.ClassReagents() then
		list, preview = Active(true), true
	end
	if #list == 0 or not ns.EditShown(bar, Wanted() and not preview) then
		bar:Hide()
		return
	end
	local x, h = 0, 0
	for i, entry in ipairs(list) do
		local b = Badge(i)
		ns.ApplyAmmoTheme(b, ns.db.ammoTheme)
		b.item = entry.item
		b.Icon:SetTexture(Icon(entry.item))
		ns.SetBadgeCount(b, Count(entry.item), entry.r.low, 1)
		b:ClearAllPoints()
		b:SetPoint("LEFT", bar, "LEFT", x, 0)
		b:Show()
		x = x + b:GetWidth() + GAP
		h = math.max(h, b:GetHeight())
	end
	for i = #list + 1, #badges do
		badges[i]:Hide()
	end
	bar:SetSize(math.max(x - GAP, 1), math.max(h, 1))
	bar:Show()
end

function ns:ResetReagents()
	if bar then
		ns.EditReset(bar)
	end
end

--------------------------------------------------------------------------------
-- Low warning
--------------------------------------------------------------------------------

local warned, warnReady = {}, false
local function CheckLow()
	if not (warnReady and ns.db.reagentWarn and Wanted()) then
		return
	end
	for _, entry in ipairs(Active()) do
		local key, count = entry.r.key, Count(entry.item)
		if count >= entry.r.low then
			warned[key] = nil
		elseif not warned[key] then
			warned[key] = true
			local name = ItemName(entry.item, entry.r.name)
			local text = count == 0 and L.REAGENTS_OUT:format(name) or L.REAGENTS_LOW:format(name, count)
			ns.Alert(text)
		end
	end
end

--------------------------------------------------------------------------------
-- Restock at vendors
--------------------------------------------------------------------------------

local function MerchantItem(index)
	if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
		return C_MerchantFrame.GetItemInfo(index)
	end
	local name, texture, price, stackCount, numAvailable, isPurchasable, _, hasExtendedCost = GetMerchantItemInfo(index)
	return { name = name, texture = texture, price = price, stackCount = stackCount, numAvailable = numAvailable,
		isPurchasable = isPurchasable, hasExtendedCost = hasExtendedCost }
end

-- Buy each known reagent up to its restock amount from the open vendor. Returns what was bought.
function ns:RestockReagents()
	if not (ns.db.reagentRestock and ns.ClassReagents()) then
		return
	end
	local wanted = {}
	for _, entry in ipairs(Active()) do
		if entry.r.restock then
			wanted[entry.item] = entry
		end
	end
	local bought, spent = {}, 0
	for index = 1, GetMerchantNumItems() do
		local entry = wanted[GetMerchantItemID(index)]
		local info = entry and MerchantItem(index)
		if info and info.isPurchasable ~= false and not info.hasExtendedCost and (info.price or 0) > 0 then
			local need = entry.r.restock - Count(entry.item)
			local per = info.price / math.max(info.stackCount or 1, 1)
			local afford = math.floor((GetMoney() - spent) / per)
			local avail = (info.numAvailable and info.numAvailable >= 0) and info.numAvailable or need
			local n = math.min(need, afford, avail)
			local maxStack = GetMerchantItemMaxStack(index) or n
			local done = 0
			while n - done > 0 and maxStack > 0 do
				local chunk = math.min(n - done, maxStack)
				BuyMerchantItem(index, chunk)
				done = done + chunk
			end
			if done > 0 then
				spent = spent + math.floor(per * done + 0.5)
				bought[#bought + 1] = done .. " " .. ItemName(entry.item, entry.r.name)
			end
			wanted[entry.item] = nil
		end
	end
	if #bought > 0 then
		ns.Print(L.REAGENTS_BOUGHT:format(table.concat(bought, ", "), ns.MoneyString(spent)))
	end
	return bought, spent
end

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

-- From the separate soul shard counter (up to 1.3.32): its switch and its spots.
local function Migrate()
	if ns.db.showShardCounter == false then
		ns.SetReagentEnabled("shard", false)
	end
	ns.db.showShardCounter = nil
	if Class() == "WARLOCK" then
		if ns.cdb.shardPos and not ns.cdb.reagentsPos then
			ns.cdb.reagentsPos = ns.cdb.shardPos
		end
		for _, per in pairs(ns.cdb.layoutPos or {}) do
			if per.shard and not per.reagents then
				per.reagents = per.shard
			end
		end
		if ns.db.shardScale and ns.db.shardScale ~= 1 and (ns.db.reagentsScale or 1) == 1 then
			ns.db.reagentsScale = ns.db.shardScale
		end
	end
	ns.cdb.shardPos = nil
	for _, per in pairs(ns.cdb.layoutPos or {}) do
		per.shard = nil
	end
	ns.db.shardScale = nil
end

local function Create()
	bar = CreateFrame("Frame", "BagsyReagentBar", UIParent)
	bar:SetFrameStrata("MEDIUM")
	bar:SetClampedToScreen(true)
	bar:SetMovable(true)
	bar:SetSize(1, 1)
	bar:Hide()
	ns.Editable(bar, {
		key = "reagents",
		name = L.REAGENTS_EDIT_NAME,
		default = DEFAULT,
		showKey = "showReagents",
		applies = function()
			return ns.ClassReagents() ~= nil
		end,
		refresh = function()
			ns:UpdateReagents()
		end,
	})
end

ns:On("Init", function()
	Migrate()
	Create()
	ns:UpdateReagents()
end)

ns:On("SettingsChanged", function(key)
	if key == "showReagents" or key == "ammoTheme" or key == "reagentOff" then
		ns:UpdateReagents()
	end
	if key == "reagentWarn" or key == "reagentOff" then
		wipe(warned)
		CheckLow()
	end
end)

local events = CreateFrame("Frame")
for _, e in ipairs({ "PLAYER_ENTERING_WORLD", "BAG_UPDATE_DELAYED", "SPELLS_CHANGED", "LEARNED_SPELL_IN_TAB", "MERCHANT_SHOW" }) do
	pcall(events.RegisterEvent, events, e)
end
events:SetScript("OnEvent", function(_, event)
	if event == "MERCHANT_SHOW" then
		-- A moment after the vendor opens (selling junk and repairing go first: Vendor.lua).
		C_Timer.After(0.5, function()
			if ns.MerchantOpen and ns.MerchantOpen() then
				ns:RestockReagents()
			end
		end)
		return
	end
	ns:UpdateReagents()
	if event == "PLAYER_ENTERING_WORLD" and not warnReady then
		-- Bags and spells report late on login: wait before the first check.
		C_Timer.After(5, function()
			warnReady = true
			CheckLow()
		end)
	else
		CheckLow()
	end
end)

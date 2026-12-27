-- Bagsy: items on your other characters, in item tooltips.
--
-- Each character's bags are remembered as you play (and their bank whenever it's open), per
-- realm, account-wide (BagsyDB.chars). An item's tooltip then lists who else has it:
--   [race icon] Kelda        40  (bags 30, bank 10)
-- under a "Your characters" header, names in their class colour, plus "Your bank" (your bags you
-- can see). With two or more lines, a total. The game draws portraits only for characters it can
-- see, so an alt who's logged out shows their race icon instead.
--
-- The lines go in through the game's own hook for item tooltips (TooltipDataProcessor's post
-- call), on GameTooltip and ItemRefTooltip only. Switch: "Items on other characters" (General).

local _, ns = ...
local L = ns.L

L.ALTS_BAGS = "bags %d"
L.ALTS_BANK = "bank %d"
L.ALTS_TOTAL = "Total"
L.ALTS_HEADER = "Your characters"
L.ALTS_YOU = "Your bank"
L.GOLD_TITLE = "Gold"

local SCAN_DELAY = 1 -- seconds after the last bag change before counting

local me -- this character's record
local function Realm()
	return GetRealmName() or "?"
end

local function Record()
	if me then
		return me
	end
	ns.adb.chars = ns.adb.chars or {}
	local realm = Realm()
	ns.adb.chars[realm] = ns.adb.chars[realm] or {}
	local name = UnitName("player")
	local _, class = UnitClass("player")
	local _, race = UnitRace("player")
	local rec = ns.adb.chars[realm][name] or {}
	rec.class, rec.race, rec.sex = class, race, UnitSex("player")
	rec.faction = UnitFactionGroup("player")
	rec.bags = rec.bags or {}
	rec.bank = rec.bank or {}
	ns.adb.chars[realm][name] = rec
	me = rec
	return rec
end

local function Count(containers)
	local counts = {}
	for _, bag in ipairs(containers) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				counts[info.itemID] = (counts[info.itemID] or 0) + (info.stackCount or 1)
			end
		end
	end
	return counts
end


local function ScanBags()
	Record().bags = Count(ns.PLAYER_BAGS)
end

local function ScanMoney()
	Record().money = GetMoney()
end

local function ScanBank()
	if not (ns.BankOpen and ns.BankOpen() and ns.BankContainersOf) then
		return
	end
	Record().bank = Count(ns.BankContainersOf(Enum.BankType.Character)) -- Bank.lua
end

--------------------------------------------------------------------------------
-- The tooltip
--------------------------------------------------------------------------------

local function Colour(class)
	local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
	return c and c.colorStr and ("|c" .. c.colorStr) or "|cffffffff"
end

local function RaceIcon(rec)
	if not (rec.race and GetRaceAtlas) then
		return ""
	end
	local ok, atlas = pcall(GetRaceAtlas, rec.race:lower(), rec.sex == 3 and "female" or "male")
	return ok and atlas and ("|A:" .. atlas .. ":14:14|a ") or ""
end

local function Detail(bags, bank)
	if bags > 0 and bank > 0 then
		return "  (" .. L.ALTS_BAGS:format(bags) .. ", " .. L.ALTS_BANK:format(bank) .. ")"
	elseif bank > 0 then
		return "  (" .. L.ALTS_BANK:format(bank) .. ")"
	end
	return ""
end

-- The lines for an item: { left, right }, and the total.
function ns.AltLines(itemID)
	local realm = ns.adb and ns.adb.chars and ns.adb.chars[Realm()]
	if not realm then
		return {}, 0
	end
	local myName = UnitName("player")
	local lines, total = {}, 0
	local names = {}
	for name in pairs(realm) do
		names[#names + 1] = name
	end
	table.sort(names)
	for _, name in ipairs(names) do
		local rec = realm[name]
		local bags = (rec.bags and rec.bags[itemID]) or 0
		local bank = (rec.bank and rec.bank[itemID]) or 0
		if name == myName then
			bags = 0 -- your bags you can see; your bank you can't
		end
		if bags + bank > 0 then
			if name == myName then
				lines[#lines + 1] = { RaceIcon(rec) .. Colour(rec.class) .. L.ALTS_YOU .. "|r", tostring(bank) }
			else
				lines[#lines + 1] = { RaceIcon(rec) .. Colour(rec.class) .. name .. "|r", (bags + bank) .. Detail(bags, bank) }
			end
			total = total + bags + bank
		end
	end
	return lines, total
end

-- Gold on every character on this realm, richest first, under a "Your characters" header, with
-- a total when there's more than one (the inventory map's gold, InvMap.lua).
function ns.AddGoldTooltip(tooltip)
	tooltip:AddLine(L.GOLD_TITLE)
	local realm = ns.adb and ns.adb.chars and ns.adb.chars[Realm()]
	if not realm then
		return
	end
	local names, total = {}, 0
	for name, rec in pairs(realm) do
		if (rec.money or 0) > 0 then
			names[#names + 1] = name
			total = total + rec.money
		end
	end
	table.sort(names, function(a, b)
		return realm[a].money > realm[b].money
	end)
	if #names == 0 then
		return
	end
	tooltip:AddLine(L.ALTS_HEADER, 1, 0.82, 0)
	for _, name in ipairs(names) do
		local rec = realm[name]
		tooltip:AddDoubleLine(RaceIcon(rec) .. Colour(rec.class) .. name .. "|r", ns.MoneyString(rec.money), 1, 1, 1, 1, 1, 1)
	end
	if #names > 1 then
		tooltip:AddDoubleLine(L.ALTS_TOTAL, ns.MoneyString(total), 0.6, 0.6, 0.6, 1, 1, 1)
	end
end

local function OnItemTooltip(tooltip, data)
	if not (ns.db and ns.db.showAltCounts) then
		return
	end
	if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then
		return
	end
	local itemID = data and data.id
	if type(itemID) ~= "number" then
		return
	end
	local lines, total = ns.AltLines(itemID)
	if #lines == 0 then
		return
	end
	tooltip:AddLine(" ")
	tooltip:AddLine(L.ALTS_HEADER, 1, 0.82, 0) -- a list follows
	for _, line in ipairs(lines) do
		tooltip:AddDoubleLine(line[1], line[2], 1, 1, 1, 1, 1, 1)
	end
	if #lines > 1 then
		tooltip:AddDoubleLine(L.ALTS_TOTAL, tostring(total), 0.6, 0.6, 0.6, 1, 1, 1)
	end
end

if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum.TooltipDataType then
	TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItemTooltip)
end

--------------------------------------------------------------------------------
-- Keeping count
--------------------------------------------------------------------------------

local pending = false
local function ScanSoon()
	if pending then
		return
	end
	pending = true
	C_Timer.After(SCAN_DELAY, function()
		pending = false
		ScanBags()
		ScanBank()
	end)
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("BANKFRAME_OPENED")
events:RegisterEvent("PLAYERBANKSLOTS_CHANGED")
events:RegisterEvent("PLAYER_MONEY")
events:SetScript("OnEvent", function(_, event)
	if not ns.adb then
		return
	end
	if event == "PLAYER_MONEY" or event == "PLAYER_ENTERING_WORLD" then
		ScanMoney()
	end
	if event ~= "PLAYER_MONEY" then
		ScanSoon()
	end
end)

local _, ns = ...
local L = ns.L

--------------------------------------------------------------------------------
-- Find the nearest ammo vendor: "Find arrows" on a quiver's options, "Find bullets" on an ammo
-- pouch's. Bagsy sets a map pin on the nearest vendor of your faction (or a neutral one) on
-- your continent and tracks it, so the arrow shows on screen and on the minimap.
--
-- Where vendors are comes from two places:
--   * A starter list of spots, from Wowhead's WoW: Forever item pages (the arrows and bullets
--     sold by vendors, with their map pins), 2026-12. The game can't tell an addon who sells
--     what, so the list ships with Bagsy.
--   * What you see: opening a vendor who sells arrows or bullets saves where they stand and
--     what they sell (account-wide, BagsyDB.ammoVendors). These always win: a starter spot
--     next to a vendor you've visited is replaced by it, and a vendor who stops selling ammo
--     is forgotten.
--------------------------------------------------------------------------------

L.FIND_ARROWS = "Find arrows"
L.FIND_BULLETS = "Find bullets"
L.FIND_ARROWS_KIND = "arrows"
L.FIND_BULLETS_KIND = "bullets"
L.FIND_FOUND_NAMED = "Nearest %s: %s, %s (%.1f, %.1f), about %d yards. Map pin set."
L.FIND_FOUND = "Nearest %s: %s (%.1f, %.1f), about %d yards. Map pin set."
L.FIND_NONE = "No %s vendor known on this continent yet. Visit one and Bagsy will remember it."
L.FIND_NOWHERE = "Bagsy can't tell where you are here."
L.FIND_NOPIN = "The map can't take a pin there."

-- { uiMapId, x, y, faction ("A" Alliance, "H" Horde, "B" both), sells ("a" arrows, "b" bullets) }
local SPOTS = {
	{ 1411, 42.6, 67.4, "H", "a" },
	{ 1411, 53.0, 41.0, "H", "a" },
	{ 1411, 56.2, 73.5, "H", "b" },
	{ 1412, 45.0, 61.8, "H", "b" },
	{ 1412, 45.0, 76.7, "H", "a" },
	{ 1412, 45.5, 58.4, "H", "b" },
	{ 1413, 51.6, 30.0, "H", "ab" },
	{ 1416, 17.2, 71.5, "A", "a" },
	{ 1417, 46.4, 47.4, "A", "b" },
	{ 1417, 72.5, 33.5, "H", "a" },
	{ 1417, 74.0, 32.4, "H", "b" },
	{ 1418, 3.0, 46.0, "H", "ab" },
	{ 1420, 32.2, 65.5, "H", "a" },
	{ 1420, 61.0, 52.5, "H", "b" },
	{ 1421, 45.0, 39.5, "H", "ab" },
	{ 1423, 69.9, 53.5, "B", "ab" },
	{ 1423, 79.5, 63.7, "B", "ab" },
	{ 1424, 49.0, 55.2, "A", "ab" },
	{ 1424, 62.4, 19.8, "H", "ab" },
	{ 1425, 76.8, 81.2, "H", "a" },
	{ 1426, 30.0, 71.5, "A", "a" },
	{ 1426, 40.6, 65.0, "A", "b" },
	{ 1429, 42.0, 66.5, "A", "b" },
	{ 1429, 83.2, 66.0, "A", "ab" },
	{ 1431, 73.1, 44.6, "A", "ab" },
	{ 1432, 34.8, 48.5, "A", "a" },
	{ 1432, 35.6, 43.2, "A", "b" },
	{ 1432, 83.0, 63.0, "A", "ab" },
	{ 1433, 18.6, 41.5, "A", "b" },
	{ 1433, 21.8, 45.5, "A", "a" },
	{ 1433, 23.5, 47.5, "A", "a" },
	{ 1433, 23.7, 41.5, "A", "b" },
	{ 1433, 27.0, 45.5, "A", "a" },
	{ 1433, 28.7, 47.5, "A", "a" },
	{ 1434, 28.2, 74.5, "B", "a" },
	{ 1434, 31.4, 28.0, "H", "ab" },
	{ 1434, 38.0, 3.0, "A", "b" },
	{ 1436, 56.8, 47.2, "A", "ab" },
	{ 1436, 57.5, 53.8, "A", "a" },
	{ 1437, 11.2, 58.5, "A", "ab" },
	{ 1438, 55.5, 57.1, "A", "b" },
	{ 1438, 55.8, 59.2, "A", "a" },
	{ 1438, 59.4, 41.2, "A", "a" },
	{ 1439, 37.5, 40.5, "A", "ab" },
	{ 1440, 34.8, 50.8, "A", "ab" },
	{ 1440, 50.2, 67.2, "A", "a" },
	{ 1441, 45.0, 50.5, "H", "ab" },
	{ 1441, 80.4, 76.8, "H", "b" },
	{ 1442, 35.4, 6.2, "A", "b" },
	{ 1442, 45.8, 58.6, "H", "a" },
	{ 1443, 25.0, 71.8, "H", "ab" },
	{ 1443, 66.4, 6.8, "A", "ab" },
	{ 1444, 30.6, 43.4, "A", "ab" },
	{ 1444, 74.8, 45.4, "H", "a" },
	{ 1445, 35.4, 30.2, "H", "a" },
	{ 1445, 67.4, 48.0, "A", "b" },
	{ 1445, 67.8, 49.8, "A", "a" },
	{ 1446, 50.8, 27.5, "B", "b" },
	{ 1446, 67.0, 22.0, "B", "ab" },
	{ 1447, 12.0, 78.2, "A", "a" },
	{ 1448, 62.2, 25.4, "H", "ab" },
	{ 1448, 65.2, 2.6, "A", "ab" },
	{ 1449, 43.2, 7.8, "B", "ab" },
	{ 1450, 45.3, 34.5, "B", "ab" },
	{ 1450, 53.2, 42.6, "B", "a" },
	{ 1451, 51.8, 39.0, "B", "ab" },
	{ 1452, 51.4, 30.8, "A", "ab" },
	{ 1452, 61.6, 38.0, "A", "b" },
	{ 1453, 58.5, 69.0, "A", "ab" },
	{ 1453, 64.5, 72.0, "A", "ab" },
	{ 1454, 46.0, 40.5, "H", "ab" },
	{ 1454, 48.0, 80.4, "H", "ab" },
	{ 1454, 77.7, 38.5, "H", "a" },
	{ 1455, 39.1, 74.0, "A", "ab" },
	{ 1455, 71.8, 66.4, "A", "ab" },
	{ 1456, 39.1, 63.8, "H", "a" },
	{ 1456, 41.5, 61.5, "H", "b" },
	{ 1456, 46.6, 45.7, "H", "a" },
	{ 1456, 55.5, 56.5, "H", "b" },
	{ 1457, 58.5, 44.6, "A", "a" },
	{ 1457, 63.1, 66.9, "A", "a" },
	{ 1457, 64.5, 53.0, "A", "ab" },
	{ 1457, 70.5, 45.0, "A", "ab" },
	{ 1458, 62.1, 27.3, "H", "b" },
	{ 1458, 68.7, 48.4, "H", "ab" },
	{ 2482, 70.8, 50.6, "B", "ab" },
	{ 2521, 44.8, 44.2, "B", "ab" },
	{ 2548, 58.2, 45.8, "H", "a" },
	{ 2548, 78.5, 53.5, "H", "b" },
}

local REPLACE_RADIUS = 2.5 -- map percent: a starter spot this close to a visited vendor is that vendor

local function FactionLetter(unit)
	local group = UnitFactionGroup(unit)
	return (group == "Alliance" and "A") or (group == "Horde" and "H") or "B"
end

local function Learned()
	ns.adb.ammoVendors = ns.adb.ammoVendors or {}
	return ns.adb.ammoVendors
end

-- The kind of ammo a bag holds: "a" for a quiver, "b" for an ammo pouch, else nil.
function ns.AmmoBagKind(bag)
	if not (bag and bag >= 1 and bag <= (NUM_BAG_SLOTS or 4)) then
		return nil
	end
	local inv = C_Container.ContainerIDToInventoryID and C_Container.ContainerIDToInventoryID(bag)
	local itemID = inv and GetInventoryItemID("player", inv)
	if not itemID then
		return nil
	end
	local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(itemID)
	if classID == 11 then -- Enum.ItemClass.Quiver
		return (subclassID == 2 and "a") or (subclassID == 3 and "b") or nil
	end
	return nil
end

--------------------------------------------------------------------------------
-- Learning from vendors you open
--------------------------------------------------------------------------------

local function ScanMerchant()
	local guid = UnitGUID("npc")
	local npcID = guid and tonumber((select(6, strsplit("-", guid)))) -- one value only
	if not npcID then
		return
	end
	local arrows, bullets, complete = false, false, true
	for i = 1, GetMerchantNumItems() do
		local link = GetMerchantItemLink(i)
		if link then
			local _, _, _, _, _, classID, subclassID = C_Item.GetItemInfoInstant(link)
			if classID == 6 then -- Enum.ItemClass.Projectile
				arrows = arrows or subclassID == 2
				bullets = bullets or subclassID == 3
			end
		else
			complete = false -- not loaded yet; MERCHANT_UPDATE scans again
		end
	end
	local learned = Learned()
	if not (arrows or bullets) then
		if complete then
			learned[npcID] = nil -- sold ammo once, doesn't now
		end
		return
	end
	local map = C_Map.GetBestMapForUnit("player")
	local pos = map and C_Map.GetPlayerMapPosition(map, "player")
	if not pos then
		return
	end
	local x, y = pos:GetXY()
	learned[npcID] = {
		map = map, x = x * 100, y = y * 100,
		faction = FactionLetter("npc"),
		sells = (arrows and "a" or "") .. (bullets and "b" or ""),
		name = UnitName("npc"),
	}
end

local events = CreateFrame("Frame")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_UPDATE")
events:SetScript("OnEvent", function()
	pcall(ScanMerchant) -- never let a vendor window break on Bagsy's account
end)

--------------------------------------------------------------------------------
-- Finding the nearest
--------------------------------------------------------------------------------

local worldCache = {}

-- Continent and world position (yards) of a spot on a map; nil if the map can't say.
local function WorldPos(map, x, y)
	local key = map .. ":" .. x .. ":" .. y
	local cached = worldCache[key]
	if cached == nil then
		local continent, pos = C_Map.GetWorldPosFromMapPos(map, CreateVector2D(x / 100, y / 100))
		cached = (continent and pos) and { continent, pos:GetXY() } or false
		worldCache[key] = cached
	end
	if cached then
		return cached[1], cached[2], cached[3]
	end
end

-- Every place you could buy this kind of ammo: { map, x, y, name }. A starter spot is left out
-- when a vendor you've visited who sells this kind stands right there (that's the one it meant).
local function Candidates(kind)
	local mine = FactionLetter("player")
	local list, visited = {}, {}
	for _, v in pairs(Learned()) do
		if v.sells:find(kind, 1, true) then
			if v.faction == "B" or v.faction == mine then
				list[#list + 1] = { v.map, v.x, v.y, v.name }
			end
			visited[#visited + 1] = v -- the real vendor at a starter spot nearby
		end
	end
	for _, s in ipairs(SPOTS) do
		local map, x, y, faction, sells = s[1], s[2], s[3], s[4], s[5]
		if sells:find(kind, 1, true) and (faction == "B" or faction == mine) then
			local replaced = false
			for _, v in ipairs(visited) do
				if v.map == map and math.abs(v.x - x) < REPLACE_RADIUS and math.abs(v.y - y) < REPLACE_RADIUS then
					replaced = true
					break
				end
			end
			if not replaced then
				list[#list + 1] = { map, x, y }
			end
		end
	end
	return list
end

-- The nearest candidate on your continent: map, x, y, name, distance (yards); nil if none.
function ns.NearestAmmoVendor(kind)
	local here = C_Map.GetBestMapForUnit("player")
	local pos = here and C_Map.GetPlayerMapPosition(here, "player")
	if not pos then
		return nil, "nowhere"
	end
	local px, py = pos:GetXY()
	local continent, wx, wy = WorldPos(here, px * 100, py * 100)
	if not continent then
		return nil, "nowhere"
	end
	local best, bestDist
	for _, c in ipairs(Candidates(kind)) do
		local cc, cx, cy = WorldPos(c[1], c[2], c[3])
		if cc == continent then
			local d = math.sqrt((cx - wx) ^ 2 + (cy - wy) ^ 2)
			if not bestDist or d < bestDist then
				best, bestDist = c, d
			end
		end
	end
	if not best then
		return nil, "none"
	end
	return best[1], best[2], best[3], best[4], bestDist
end

local Say = ns.Print

function ns:FindAmmoVendor(kind)
	local what = kind == "a" and L.FIND_ARROWS_KIND or L.FIND_BULLETS_KIND
	local map, x, y, name, dist = ns.NearestAmmoVendor(kind)
	if not map then
		Say(x == "nowhere" and L.FIND_NOWHERE or L.FIND_NONE:format(what))
		return
	end
	if C_Map.CanSetUserWaypointOnMap and not C_Map.CanSetUserWaypointOnMap(map) then
		Say(L.FIND_NOPIN)
		return
	end
	C_Map.SetUserWaypoint(UiMapPoint.CreateFromCoordinates(map, x / 100, y / 100))
	if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
		C_SuperTrack.SetSuperTrackedUserWaypoint(true)
	end
	local info = C_Map.GetMapInfo(map)
	local zone = info and info.name or "?"
	if name then
		Say(L.FIND_FOUND_NAMED:format(what, name, zone, x, y, dist))
	else
		Say(L.FIND_FOUND:format(what, zone, x, y, dist))
	end
end

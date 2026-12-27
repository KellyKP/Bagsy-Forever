-- Bagsy: a warning when your bags are nearly full. Off by default.
--
-- Counts free space in your general bags only (ns.GetGeneralCapacity: backpack and Bag 1-4 that
-- hold anything), so a quiver, soul bag or herb bag doesn't hide a full inventory. One message
-- when free space drops to the chosen amount, one more when the bags are full, and nothing again
-- until you've made room above the amount. Setting: General, "Warn when bags are nearly full".

local _, ns = ...
local L = ns.L

L.BAGSFULL_LOW = "Bags nearly full: %d free |4space:spaces; left."
L.BAGSFULL_FULL = "Bags full."

local stage, ready = 0, false -- 0 armed, 1 warned low, 2 warned full

local Say = ns.Alert

local function Check()
	local warn = ns.db and ns.db.bagsFullWarn or 0
	if not (ready and warn > 0) then
		return
	end
	local _, total, free = ns.GetGeneralCapacity()
	if total == 0 then
		return
	end
	if free > warn then
		stage = 0
	elseif free == 0 and stage < 2 then
		stage = 2
		Say(L.BAGSFULL_FULL)
	elseif free > 0 and stage < 1 then
		stage = 1
		Say(L.BAGSFULL_LOW:format(free))
	end
end

ns:On("SettingsChanged", function(key)
	if key == "bagsFullWarn" then
		stage = 0
		Check()
	end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:SetScript("OnEvent", function(_, event)
	if event == "PLAYER_ENTERING_WORLD" then
		if not ready then
			-- Bags report late on login: wait before the first check.
			C_Timer.After(5, function()
				ready = true
				Check()
			end)
		end
	else
		Check()
	end
end)

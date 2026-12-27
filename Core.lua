-- Bagsy: core state, saved variables, combat queue and event plumbing.
--
-- Taint rules for the whole addon:
--   * Never write fields onto Blizzard frames, buttons or tables. Addon state lives in `ns`.
--   * Touch Blizzard code only through hooksecurefunc / HookScript post-hooks.
--   * Call SmartNavigation only through its public wrapped setters, and only while the
--     combat addon restriction is inactive. Anything else is queued until it lifts.

local ADDON, ns = ...

ns.MEDIA = "Interface\\AddOns\\" .. ADDON .. "\\Media\\"

-- Settings, per character (BagsyCharDB.settings). A character's first login with per-character
-- settings copies the account-wide settings from earlier versions (BagsyDB), so nobody starts
-- over; from then on each character keeps its own (an ammo counter on the hunter, none on the
-- mage). Account-wide (BagsyDB): seenWelcome (Welcome.lua) and debug (/bagsy debug).
ns.DEFAULTS = {
	capacityMode = "free",        -- "free" | "usedtotal" | "hidden"
	layout = "separate",          -- "separate" (by bag) | "type" (by type) | "unified"
	unifyStacks = true,            -- several stacks of one item show as one
	showHeaderNames = true,
	showHeaderCapacity = true,
	showBagCapacity = true,
	animateDrawer = true,
	animSpeed = 2,                -- 1 slow, 2 normal, 3 fast
	shoulderSections = true,
	triggerDock = true,            -- LT: open or close the bag dock
	triggerTop = true,             -- RT: jump to the settings cog and back
	bankTrigger = true,            -- RT at the bank: send items to the other side (Bank.lua)
	markUnneededQuestItems = true, -- quest item badges: gold "collecting", green "enough", red "no longer needed"
	showQuestProgress = true,      -- "8/15" in a quest item's stack corner
	showAmmoCounter = true,        -- on-screen ammo counter (characters that use ammo)
	ammoTheme = "slot",            -- the ammo counter's look: "slot" | "plate" | "number"
	ammoWarn = 200,                -- warn once below this much ammo (0 = never)
	showReagents = true,           -- the class reagent bar, soul shards included (Reagents.lua)
	reagentWarn = true,            -- warn when a reagent runs low
	reagentRestock = false,        -- buy reagents up to a set amount at vendors
	autoSellJunk = false,          -- sell grey items when a vendor opens (Vendor.lua)
	autoRepair = false,            -- repair everything when a vendor opens (Vendor.lua)
	keepAuctionJunk = true,        -- don't sell greys an auction addon prices higher (Vendor.lua)
	auctionMargin = 50,            -- ...by at least this much more, in percent (0 = any amount)
	showInvMap = false,            -- on-screen inventory map (InvMap.lua)
	invMapIcons = true,            -- its bag icons, "spaces free" and gold (Edit Mode settings)
	invMapFree = true,
	invMapGold = true,
	invMapDot = 7,                 -- its dot size and text size (Edit Mode); big by default, as
	invMapText = 14,               -- it's easier to shrink than to grow
	invMapScale = 1,               -- Edit Mode scale of each on-screen element (EditMode.lua)
	ammoScale = 1,
	reagentsScale = 1,
	bagsFullWarn = 0,              -- warn when general bag space drops to this (0 = never; BagsFull.lua)
	showAltCounts = true,          -- item tooltips list your other characters' counts (Alts.lua)
	priceBBB = true,               -- ask BootyBayBroker, Auctionator, TSM, Auctioneer (when installed)
	priceAuctionator = true,
	priceTSM = true,
	priceAuctioneer = true,
	showDock = true,               -- false: no bag dock or tab (the dock key binding still brings it out for a while)
}

ns.CHAR_DEFAULTS = {
	names = {},       -- [bagID] = "Fishing Stuff"  (display label for a bag *position*)
}

ns.COLORS = {
	title     = CreateColorFromHexString("FFFFD700"),
	section   = CreateColorFromHexString("FFFFE9A6"),
	primary   = CreateColorFromHexString("FFF8F5E6"),
	subtle    = CreateColorFromHexString("FFC8C3B8"),
	disabled  = CreateColorFromHexString("FF8B8578"),
	positive  = CreateColorFromHexString("FF7FE07A"),
	warning   = CreateColorFromHexString("FFFFC857"),
	critical  = CreateColorFromHexString("FFFF6B6B"),
	accent    = CreateColorFromHexString("FFFFE680"),
}

-- Strings the client may not provide as globals. Blizzard globals are preferred where they exist.
ns.L = {
	INVENTORY = "Inventory",
	RENAME_BAG = "Rename Bag...",
	RENAME_PROMPT = "Name shown for this bag position. Leave empty to use its assignment.",
	AFTER_COMBAT = "Controller navigation for this change will update after combat.",
	PANEL_COMBAT = "Can't open settings in combat.",
	REORDER_COMBAT = "Can't reorder bags during combat.",
	ACCEPT = ACCEPT or "Accept",
	CANCEL = CANCEL or "Cancel",
	USED_TOTAL = "%d / %d",
	PANEL_TITLE = "Bagsy",
	OPEN_PANEL = "Bagsy Settings & Bag Names...",
	SHOW_DOCK = "Show Bag Dock",
	HIDE_DOCK = "Hide Bag Dock",
	EMPTY_SLOT = "Empty bag slot",
	USED_TOTAL_LABEL = "Used / Total",
	UNIFIED = "Unified",
	SLOW = "Slow",
	NORMAL = "Normal",
	FAST = "Fast",
}

ns.db, ns.cdb, ns.adb = nil, nil, nil -- settings (this character), this character's data, account

local function ApplyDefaults(target, defaults)
	for k, v in pairs(defaults) do
		if target[k] == nil then
			target[k] = (type(v) == "table") and CopyTable(v) or v
		end
	end
end

--------------------------------------------------------------------------------
-- Combat / restriction handling
--------------------------------------------------------------------------------

local CombatRestriction = Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Combat

function ns:IsRestricted()
	if InCombatLockdown() then
		return true
	end
	if CombatRestriction and C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive then
		local ok, active = pcall(C_RestrictedActions.IsAddOnRestrictionActive, CombatRestriction)
		if ok and active then
			return true
		end
	end
	return false
end

ns.pending = {}

-- Runs fn now if allowed, otherwise once the restriction lifts. Keys collapse duplicates.
function ns:WhenUnrestricted(key, fn)
	if not self:IsRestricted() then
		fn()
		return true
	end
	self.pending[key] = fn
	return false
end

function ns:FlushPending()
	if self:IsRestricted() or not next(self.pending) then
		return
	end
	local queue = self.pending
	self.pending = {}
	for _, fn in pairs(queue) do
		fn()
	end
end

local lastNotice = 0
function ns:NotifyAfterCombat()
	local now = GetTime()
	if now - lastNotice > 4 then
		lastNotice = now
		UIErrorsFrame:AddMessage(ns.L.AFTER_COMBAT, ns.COLORS.warning:GetRGB())
	end
end

--------------------------------------------------------------------------------
-- Tiny callback hub so modules stay decoupled
--------------------------------------------------------------------------------

local listeners = {}
function ns:On(message, fn)
	listeners[message] = listeners[message] or {}
	table.insert(listeners[message], fn)
end
function ns:Fire(message, ...)
	local list = listeners[message]
	if list then
		for _, fn in ipairs(list) do
			fn(...)
		end
	end
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

local events = CreateFrame("Frame")

events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_DISABLED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("BAG_SLOT_FLAGS_UPDATED")
events:RegisterEvent("BAG_CONTAINER_UPDATE")
events:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
pcall(events.RegisterEvent, events, "ADDON_RESTRICTION_STATE_CHANGED")
-- Diagnostics: if the game ever blocks something Bagsy did, remember where (for /bagsy debug);
-- with debug mode on (/bagsy debug on), also say so in chat.
events:RegisterEvent("ADDON_ACTION_FORBIDDEN")
events:RegisterEvent("ADDON_ACTION_BLOCKED")

events:SetScript("OnEvent", function(_, event, arg1, ...)
	if event == "ADDON_LOADED" and arg1 == ADDON then
		BagsyDB = BagsyDB or {}
		BagsyCharDB = BagsyCharDB or {}
		if type(BagsyCharDB.settings) ~= "table" then
			-- First login with per-character settings: start from the account's.
			local settings = {}
			for key in pairs(ns.DEFAULTS) do
				if BagsyDB[key] ~= nil then
					settings[key] = BagsyDB[key]
				end
			end
			BagsyCharDB.settings = settings
		end
		ApplyDefaults(BagsyCharDB.settings, ns.DEFAULTS)
		ApplyDefaults(BagsyCharDB, ns.CHAR_DEFAULTS)
		ns.db, ns.cdb, ns.adb = BagsyCharDB.settings, BagsyCharDB, BagsyDB
		-- Settings from test builds that no longer exist.
		BagsyDB.rememberDrawer, BagsyDB.drawerOpen, BagsyDB.alwaysKeyring = nil, nil, nil
		ns.cdb.reagentMode = nil
		events:UnregisterEvent("ADDON_LOADED")
	elseif event == "PLAYER_LOGIN" then
		-- The game's showKeyring setting is account-wide: once any character finds a key, it is on
		-- for characters whose keyring is still locked, and Blizzard's bag then shows a keyring with
		-- no slots. A locked keyring reports more free slots than it has (or none at all); turn the
		-- setting off for it. The game turns it back on by itself with this character's first key.
		if KEYRING_CONTAINER and GetCVarBool("showKeyring") then
			local ok, total, free = pcall(ns.GetBagCounts, KEYRING_CONTAINER)
			if not ok or total == 0 or free > total then
				SetCVar("showKeyring", 0)
			end
		end
		ns:Fire("Init")
	elseif event == "PLAYER_REGEN_DISABLED" then
		ns:Fire("CombatStart")
	elseif event == "PLAYER_REGEN_ENABLED" then
		ns:FlushPending()
		ns:Fire("CombatEnd")
	elseif event == "ADDON_RESTRICTION_STATE_CHANGED" then
		-- IsAddOnRestrictionActive always reports false while this event dispatches; look next frame.
		RunNextFrame(function()
			ns:FlushPending()
			ns:Fire(ns:IsRestricted() and "CombatStart" or "CombatEnd")
		end)
	elseif event == "ADDON_ACTION_FORBIDDEN" or event == "ADDON_ACTION_BLOCKED" then
		local addon, func = arg1, (...)
		if addon == ADDON then
			local what = tostring(func)
			-- Synchronous event: the stack still shows the path that reached the protected call.
			-- Full stack (the start of the path matters most), one frame per line.
			local stack = debugstack and debugstack(2, 40, 0) or ""
			stack = stack:gsub("Interface/AddOns/", ""):gsub("Interface\\AddOns\\", "")
			ns.debug = ns.debug or {}
			ns.debug.lastBlocked = event .. ": " .. what
			ns.debug.lastBlockedStack = stack
			if ns.adb and ns.adb.debug then
				ns.Print(("the game blocked |cffff6b6b%s|r (%s). Please report this line and /bagsy debug."):format(what,
					event == "ADDON_ACTION_FORBIDDEN" and "forbidden" or "blocked"))
			end
		end
	elseif event == "BAG_UPDATE_DELAYED" or event == "PLAYER_EQUIPMENT_CHANGED" then
		ns:Fire("BagsChanged")
	elseif event == "BAG_SLOT_FLAGS_UPDATED" or event == "BAG_CONTAINER_UPDATE" then
		ns:Fire("BagsChanged")
	end
end)

-- Money as the game shows it: each coin's amount with its icon, empty coins left out
-- ("1g 25s 40c" with icons). WoW: Forever's client has no GetCoinTextureString.
local COIN_ICONS = {
	gold = "|TInterface\\MoneyFrame\\UI-GoldIcon:0:0:2:0|t",
	silver = "|TInterface\\MoneyFrame\\UI-SilverIcon:0:0:2:0|t",
	copper = "|TInterface\\MoneyFrame\\UI-CopperIcon:0:0:2:0|t",
}
function ns.MoneyString(copper)
	copper = math.max(0, math.floor(copper or 0))
	local gold, silver, rest = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local parts = {}
	if gold > 0 then
		parts[#parts + 1] = (BreakUpLargeNumbers and BreakUpLargeNumbers(gold) or gold) .. COIN_ICONS.gold
	end
	if silver > 0 then
		parts[#parts + 1] = silver .. COIN_ICONS.silver
	end
	if rest > 0 or #parts == 0 then
		parts[#parts + 1] = rest .. COIN_ICONS.copper
	end
	return table.concat(parts, " ")
end

-- Key bindings (Bindings.xml): Options > Keybindings > AddOns > Bagsy.
BINDING_HEADER_BAGSY = "Bagsy"
BINDING_NAME_BAGSY_SETTINGS = "Open Bagsy settings & bag names"
BINDING_NAME_BAGSY_DOCK = "Show / hide the bag dock"
BINDING_NAME_BAGSY_FINDAMMO = "Find the nearest ammo vendor"
function Bagsy_OpenSettings()
	ns:OpenPanel()
end
function Bagsy_FindAmmo()
	ns:FindAmmo() -- Ammo.lua
end

function Bagsy_ToggleDock()
	if ns.frame and ns.frame:IsShown() then
		ns:ToggleDrawer()
	end
end

SLASH_BAGSY1 = "/bagsy"
SlashCmdList.BAGSY = function(msg)
	msg = msg and strtrim(msg):lower() or ""
	if msg == "mouse" then
		-- Which frames are under the mouse (hover a docked bag, then type this).
		local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
		print("|cffffd100Bagsy mouse:|r " .. (#foci == 0 and "nothing" or ""))
		for _, f in ipairs(foci) do
			local name = f.GetDebugName and f:GetDebugName() or tostring(f)
			print(("   %s  mouse=%s"):format(name, tostring(f.IsMouseEnabled and f:IsMouseEnabled())))
		end
		return
	end
	if msg == "locks" then
		-- What makes Clean Up say "Item is locked.": any locked item or locked bag slot.
		local found = 0
		local function report(text)
			found = found + 1
			print("   " .. text)
		end
		print("|cffffd100Bagsy locks:|r cursor holds " .. tostring(GetCursorInfo() or "nothing"))
		local last = NUM_TOTAL_BAG_FRAMES or 5
		local bags = {}
		for bag = 0, last do
			bags[#bags + 1] = bag
		end
		if KEYRING_CONTAINER then
			bags[#bags + 1] = KEYRING_CONTAINER
		end
		for _, bag in ipairs(bags) do
			local ok, n = pcall(C_Container.GetContainerNumSlots, bag)
			for slot = 1, (ok and n or 0) do
				local info = C_Container.GetContainerItemInfo(bag, slot)
				if info and info.isLocked then
					report(("bag %d slot %d: %s"):format(bag, slot, info.hyperlink or tostring(info.itemID)))
				end
			end
			local inv = bag > 0 and bag <= last and C_Container.ContainerIDToInventoryID(bag)
			if inv and IsInventoryItemLocked(inv) then
				report(("equipped bag %d (%s) is locked"):format(bag, GetInventoryItemLink("player", inv) or "?"))
			end
		end
		if found == 0 then
			print("   nothing locked")
		end
		return
	end
	if msg == "help" then
		print("|cffffd100Bagsy|r commands:")
		print("   /bagsy  - open settings & bag names")
		print("   /bagsy debug  - diagnostics; /bagsy debug on|off  - report blocked actions in chat")
		print("   /bagsy locks  - list locked items (when Clean Up says \"Item is locked.\")")
		print("   /bagsy welcome  - show the welcome screen again")
		print("   /bagsy ammo reset  - move the counters and the inventory map back to their default spots")
		print("   /bagsy mouse  - list what's under the mouse")
		return
	end
	if msg == "welcome" then
		ns:ShowWelcome()
		return
	end
	if msg == "ammo reset" then
		ns:ResetAmmoCounter()
		return
	end
	if msg == "debug on" or msg == "debug off" then
		ns.adb.debug = (msg == "debug on")
		ns.Print("debug mode " .. (ns.adb.debug and "on" or "off"))
		return
	end
	if msg == "debug" then
		local d = ns.debug or {}
		local hooks = {}
		for name, count in pairs(d.hooks or {}) do
			hooks[#hooks + 1] = name .. "=" .. count
		end
		table.sort(hooks)
		print(("|cffffd100Bagsy debug:|r layouts=%d deferred=%d hooks: %s"):format(d.layouts or 0, d.deferred or 0,
			#hooks > 0 and table.concat(hooks, ", ") or "none"))
		print("|cffffd100Bagsy debug:|r last error: " .. tostring(d.lastError or "none"))
		print("|cffffd100Bagsy debug:|r last blocked action: " .. tostring(d.lastBlocked or "none"))
		if d.lastBlockedStack then
			-- Print only the file:line frames, bottom (where it started) first.
			local frames = {}
			for line in d.lastBlockedStack:gmatch("[^\n]+") do
				local file, num = line:match("%[(.-)%]:(%d+)")
				if file then
					local short = file:gsub("^.*/", ""):gsub("^.*\\", "")
					frames[#frames + 1] = short .. ":" .. num .. " " .. (line:match("in function [`'<]?([^'>]+)") or "")
				end
			end
			for i = #frames, 1, -1 do
				print("   " .. frames[i])
			end
		end
		return
	end
	ns:OpenPanel()
end

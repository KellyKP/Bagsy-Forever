-- Bagsy: bag jobs. The game won't put a bag that holds items into another bag (unequip), so
-- Bagsy empties it first; swapping two equipped bags the game does itself, full or not.
--
--   Empty & Unequip  move a bag's items into your other bags, then put the empty bag itself
--                    into a free slot.
--   Swap / Move      the game's own swap of two equipped bags (contents travel with the bags;
--                    full bags are fine). Bagsy adds that the bag's Bagsy name and its
--                    assignment / Ignore settings, which the game keeps per slot, go with it.
--
-- Before anything moves Bagsy plans a free slot for every item (specialty bags only take items
-- of their kind; the bag itself needs an ordinary slot). If anything doesn't fit, nothing moves
-- and Bagsy says how many slots are missing. Steps run one at a time, each after the game has
-- finished the previous one (locks cleared), so nothing races the server.
--
-- Only plain container calls are used (PickupContainerItem, PickupBagFromSlot, PutItemInBag),
-- the same ones a player's own drags make. Refused in combat and on a flight path.

local _, ns = ...
local L = ns.L

L.EMPTY_UNEQUIP = "Empty & Unequip"
L.MOVE_UP = "Move Up"
L.MOVE_DOWN = "Move Down"
L.UNEQUIP_NO_ROOM = "Not enough room to unequip %s: free %d more slot(s) (its items plus one for the bag)."
L.UNEQUIP_DONE = "%s emptied and moved into your bags."
L.SWAP_DONE = "%s moved."
L.UNEQUIP_BUSY = "Bagsy is already moving a bag."
L.UNEQUIP_COMBAT = "Can't unequip bags in combat."
L.UNEQUIP_TAXI = "Can't move bags during a flight."
L.UNEQUIP_CURSOR = "Put down what you're holding first."
L.UNEQUIP_CHANGED = "Your bags changed while moving %s; stopped. Your items are safe in your bags. Try again."
L.UNEQUIP_STUCK = "Moving %s took too long; stopped. Your items are safe in your bags. Try again."

local KEY_FAMILY = 256
local STEP_TIMEOUT = 5

local function Say(text, color)
	UIErrorsFrame:AddMessage(text, (color or ns.COLORS.warning):GetRGB())
end

local function SlotInfo(bag, slot)
	return C_Container.GetContainerItemInfo(bag, slot)
end

local function Locked(bag, slot)
	local info = SlotInfo(bag, slot)
	return info and info.isLocked
end

local function NumSlots(bag)
	return (ns.GetBagCounts(bag))
end

local function ItemFamily(itemID)
	local family = itemID and C_Item and C_Item.GetItemFamily and C_Item.GetItemFamily(itemID)
	if family == KEY_FAMILY then
		return 0 -- keys go anywhere ordinary; Bagsy doesn't fill the keyring
	end
	return family or 0
end

local function BagLabel(bag)
	local name = ns.GetBagDisplayName(bag)
	if name == "" then
		name = C_Container.GetBagName(bag) or ("Bag " .. bag)
	end
	return name
end

--------------------------------------------------------------------------------
-- Planning
--------------------------------------------------------------------------------

-- Bags that may receive items: equipped bags except `exclude`, and never the keyring (keys only,
-- can't hold a bag) or the reagent bag (its rules aren't exposed; Bagsy keeps out).
local function Destinations(exclude)
	local list = {}
	for bag = Enum.BagIndex.Backpack, NUM_TOTAL_BAG_FRAMES or 5 do
		if not exclude[bag] and not ns.IsReagentBag(bag) then
			local total, free, family = ns.GetBagCounts(bag)
			if total > 0 and free > 0 and free <= total then
				local slots = {}
				for slot = 1, total do
					if not SlotInfo(bag, slot) then
						slots[#slots + 1] = slot
					end
				end
				list[#list + 1] = { bag = bag, family = family or 0, slots = slots }
			end
		end
	end
	-- Specialty bags first, so ordinary space is saved for what can only go there.
	table.sort(list, function(a, b)
		if (a.family ~= 0) ~= (b.family ~= 0) then
			return a.family ~= 0
		end
		return a.bag < b.bag
	end)
	return list
end

local function TakeSlot(dests, itemFamily, generalOnly)
	for _, d in ipairs(dests) do
		local fits = d.family == 0 or (not generalOnly and bit.band(d.family, itemFamily) ~= 0)
		if fits and #d.slots > 0 then
			return d.bag, table.remove(d.slots, 1)
		end
	end
end

-- Moves emptying `bag` into `dests`; returns moves, missing.
local function PlanEmpty(bag, dests, moves)
	local missing = 0
	for slot = 1, NumSlots(bag) do
		local info = SlotInfo(bag, slot)
		if info then
			local toBag, toSlot = TakeSlot(dests, ItemFamily(info.itemID), false)
			if toBag then
				moves[#moves + 1] = { kind = "move", fromBag = bag, fromSlot = slot, toBag = toBag, toSlot = toSlot }
			else
				missing = missing + 1
			end
		end
	end
	return missing
end

--------------------------------------------------------------------------------
-- Runner: steps run one at a time
--   move    { fromBag, fromSlot, toBag, toSlot }  an item into an empty slot
--   unequip { bag, inv, toBag, toSlot }           the empty bag itself into an empty slot
--   swap    { invA, invB, bagA, bagB }            bag A into slot B (swapping, or moving into
--                                                 an empty bag slot); contents travel along
--   call    { fn }                                Bagsy bookkeeping, runs at once
--------------------------------------------------------------------------------

local runner = CreateFrame("Frame")
runner:Hide()
local job

local function Finish(message, color)
	job = nil
	runner:Hide()
	if CursorHasItem() then
		ClearCursor()
	end
	if message then
		Say(message, color)
	end
	ns:Fire("BagsChanged")
end

local function Fail(text)
	Finish(text:format(job.label))
end

local function InvLocked(inv)
	local ok, locked = pcall(IsInventoryItemLocked, inv)
	return ok and locked
end

-- Each returns true when the step is complete.
local Run = {}

function Run.move(step)
	if not step.issued then
		if CursorHasItem() or Locked(step.fromBag, step.fromSlot) or Locked(step.toBag, step.toSlot) then
			return false -- wait for the game
		end
		if NumSlots(step.toBag) < step.toSlot then
			return false -- a bag that just moved hasn't reported its size yet
		end
		if not SlotInfo(step.fromBag, step.fromSlot) then
			return true -- already gone (moved by the player)
		end
		if SlotInfo(step.toBag, step.toSlot) then
			Fail(L.UNEQUIP_CHANGED) -- something landed in the planned slot
			return nil
		end
		C_Container.PickupContainerItem(step.fromBag, step.fromSlot)
		C_Container.PickupContainerItem(step.toBag, step.toSlot)
		step.issued = true
		return false
	end
	return not SlotInfo(step.fromBag, step.fromSlot) and not Locked(step.toBag, step.toSlot) and not CursorHasItem()
end

function Run.unequip(step)
	if not step.issued then
		for slot = 1, NumSlots(step.bag) do
			if SlotInfo(step.bag, slot) then
				if not Locked(step.bag, slot) then
					Fail(L.UNEQUIP_CHANGED)
					return nil
				end
				return false
			end
		end
		if SlotInfo(step.toBag, step.toSlot) or CursorHasItem() then
			Fail(L.UNEQUIP_CHANGED)
			return nil
		end
		ns.ownBagMove = true
		PickupBagFromSlot(step.inv)
		ns.ownBagMove = false
		if not CursorHasItem() then
			Fail(L.UNEQUIP_CHANGED)
			return nil
		end
		C_Container.PickupContainerItem(step.toBag, step.toSlot)
		step.issued = true
		return false
	end
	return not CursorHasItem() and not Locked(step.toBag, step.toSlot)
end

function Run.swap(step)
	if not step.issued then
		if CursorHasItem() or InvLocked(step.invA) or InvLocked(step.invB) then
			return false
		end
		step.idA = GetInventoryItemID("player", step.invA)
		ns.ownBagMove = true
		PickupBagFromSlot(step.invA)
		ns.ownBagMove = false
		if not CursorHasItem() then
			Fail(L.UNEQUIP_CHANGED)
			return nil
		end
		PutItemInBag(step.invB)
		step.issued = true
		return false
	end
	if CursorHasItem() or InvLocked(step.invA) or InvLocked(step.invB) then
		return false
	end
	if GetInventoryItemID("player", step.invB) ~= step.idA then
		Fail(L.UNEQUIP_CHANGED)
		return nil
	end
	return true
end

function Run.call(step)
	step.fn()
	return true
end

runner:SetScript("OnUpdate", function(self, elapsed)
	if not job then
		self:Hide()
		return
	end
	job.wait = job.wait + elapsed
	if job.wait > STEP_TIMEOUT then
		Fail(L.UNEQUIP_STUCK)
		return
	end
	local step = job.steps[job.index]
	if not step then
		Finish(job.done, ns.COLORS.positive)
		return
	end
	local complete = Run[step.kind](step)
	if complete and job then
		job.index, job.wait = job.index + 1, 0
	end
end)

local function Start(label, steps, done)
	job = { label = label, steps = steps, done = done, index = 1, wait = 0 }
	runner:Show()
end

local function Preflight()
	if job then
		Say(L.UNEQUIP_BUSY)
	elseif InCombatLockdown() then
		Say(L.UNEQUIP_COMBAT)
	elseif UnitOnTaxi("player") then
		Say(L.UNEQUIP_TAXI)
	elseif CursorHasItem() then
		Say(L.UNEQUIP_CURSOR)
	else
		return true
	end
	return false
end

--------------------------------------------------------------------------------
-- Public
--------------------------------------------------------------------------------

-- True if `bag` is an equipped bag Bagsy can empty and unequip.
function ns.CanUnequip(bag)
	local inv = ns.InventorySlotForBag(bag)
	return inv ~= nil and GetInventoryItemID("player", inv) ~= nil
end

function ns:EmptyAndUnequip(bag)
	if not ns.CanUnequip(bag) or not Preflight() then
		return
	end
	local label = BagLabel(bag)
	local dests = Destinations({ [bag] = true })
	local steps = {}
	local missing = PlanEmpty(bag, dests, steps)
	local reserveBag, reserveSlot = TakeSlot(dests, 0, true) -- the bag itself: ordinary bags only
	if not reserveBag then
		missing = missing + 1
	end
	if missing > 0 then
		Say(L.UNEQUIP_NO_ROOM:format(label, missing), ns.COLORS.critical)
		return
	end
	steps[#steps + 1] = { kind = "unequip", bag = bag, inv = ns.InventorySlotForBag(bag), toBag = reserveBag, toSlot = reserveSlot }
	Start(label, steps, L.UNEQUIP_DONE:format(label))
end

-- Standard bag slots: Move Up / Move Down and header swaps stay among these (not the backpack,
-- the reagent bag, the keyring or any other special slot).
local function IsStandardSlot(bag)
	return type(bag) == "number" and bag >= 1 and bag <= (NUM_BAG_SLOTS or 4) and not ns.IsReagentBag(bag)
		and ns.InventorySlotForBag(bag) ~= nil
end
ns.IsStandardBagSlot = IsStandardSlot

-- Settings the game keeps per bag slot; a moved bag takes them along.
local function SlotSettings(bag)
	local flags = {}
	if ContainerFrameUtil_EnumerateBagGearFilters then
		for _, flag in ContainerFrameUtil_EnumerateBagGearFilters() do
			flags[#flags + 1] = flag
		end
	end
	flags[#flags + 1] = Enum.BagSlotFlags.DisableAutoSort
	flags[#flags + 1] = Enum.BagSlotFlags.ExcludeJunkSell
	local values = {}
	for _, flag in ipairs(flags) do
		values[flag] = C_Container.GetBagSlotFlag(bag, flag) and true or false
	end
	return { flags = values, name = ns.GetCustomName(bag) }
end

local function ApplySlotSettings(bag, settings)
	for flag, value in pairs(settings.flags) do
		if (C_Container.GetBagSlotFlag(bag, flag) and true or false) ~= value then
			C_Container.SetBagSlotFlag(bag, flag, value)
		end
	end
	ns.SetCustomName(bag, settings.name or "")
end

-- Swap the bags in two standard slots (either may be an empty slot), contents and all: the
-- game's own swap. Bagsy carries each bag's per-slot settings (name, assignment, Ignore) along.
function ns:SwapBags(bagA, bagB)
	if not (IsStandardSlot(bagA) and IsStandardSlot(bagB)) or bagA == bagB then
		return
	end
	local invA, invB = ns.InventorySlotForBag(bagA), ns.InventorySlotForBag(bagB)
	local hasA = GetInventoryItemID("player", invA) ~= nil
	local hasB = GetInventoryItemID("player", invB) ~= nil
	if not hasA and not hasB then
		return
	end
	if not hasA then -- always pick up a real bag
		bagA, bagB, invA, invB = bagB, bagA, invB, invA
	end
	if not Preflight() then
		return
	end
	local label = BagLabel(bagA)
	local settingsA, settingsB = SlotSettings(bagA), SlotSettings(bagB)
	Start(label, {
		{ kind = "swap", invA = invA, invB = invB, bagA = bagA, bagB = bagB },
		{ kind = "call", fn = function()
			ApplySlotSettings(bagB, settingsA)
			ApplySlotSettings(bagA, settingsB)
		end },
	}, L.SWAP_DONE:format(label))
end

-- The standard slot next to `bag` in direction `dir` (-1 up, +1 down), or nil.
function ns.BagMoveTarget(bag, dir)
	if not IsStandardSlot(bag) or GetInventoryItemID("player", ns.InventorySlotForBag(bag)) == nil then
		return nil
	end
	local target = bag + dir
	return IsStandardSlot(target) and target or nil
end

function ns:MoveBag(bag, dir)
	local target = ns.BagMoveTarget(bag, dir)
	if target then
		ns:SwapBags(bag, target)
	end
end

--------------------------------------------------------------------------------
-- Unequipping a bag that still holds items, the usual ways
--   Blizzard's Unequip in the bag's menu, dragging the bag out, or A on a docked bag all start
--   with PickupBagFromSlot. On this client the pick-up works even for a full bag; the game refuses
--   only when the bag is put down (a red "non-empty bag" error), leaving the bag on the cursor,
--   where it counts as a locked item (Clean Up then fails with "Item is locked."). Bagsy
--   remembers the player's last bag pick-up (a post-hook: Blizzard's call runs untouched); when
--   the game reports that refusal, Bagsy returns the bag to its slot and empties and unequips it,
--   after the same room check. Bagsy's own bag moves set ns.ownBagMove so they don't count.
--------------------------------------------------------------------------------

local function BagForInventorySlot(inv)
	for bag = 1, NUM_TOTAL_BAG_FRAMES or 5 do
		if ns.InventorySlotForBag(bag) == inv then
			return bag
		end
	end
end

local function HasItems(bag)
	local total, free = ns.GetBagCounts(bag)
	return total > 0 and free < total
end

-- The game's "bag isn't empty" errors (GlobalStrings), with an English fallback.
local NONEMPTY_ERRORS = { "ERR_BAG_IN_BAG", "ERR_DESTROY_NONEMPTY_BAG", "ERR_NONEMPTY_BAG_OVER_OTHER_BAG",
	"ERR_CANT_SWAP_NONEMPTY_BAG", "ERR_BAG_NOT_EMPTY" }
local function IsNonEmptyBagError(message)
	if type(message) ~= "string" then
		return false
	end
	for _, key in ipairs(NONEMPTY_ERRORS) do
		if _G[key] and _G[key] == message then
			return true
		end
	end
	local lower = message:lower()
	return (lower:find("empty") ~= nil and lower:find("bag") ~= nil)
end

local lastPickup -- { inv = , time = } of the player's own last bag pick-up

local function StartFor(bag)
	RunNextFrame(function()
		if job then
			return
		end
		if CursorHasItem() then
			ClearCursor() -- the refused bag goes back to its slot
		end
		RunNextFrame(function()
			if not job and HasItems(bag) then
				ns:EmptyAndUnequip(bag)
			end
		end)
	end)
end

hooksecurefunc("PickupBagFromSlot", function(inv)
	if ns.ownBagMove or job then
		lastPickup = nil
		return
	end
	lastPickup = { inv = inv, time = GetTime() }
	local bag = BagForInventorySlot(inv)
	if not (bag and HasItems(bag)) then
		return -- an empty bag: the game moves it normally
	end
	lastPickup = nil
	-- A full bag on the cursor will be refused when it's put down, and a refused bag can stay
	-- locked (Clean Up then fails with "Item is locked."). The pick-up hasn't reached the server
	-- yet, so put it straight back, before Blizzard's code (e.g. its Unequip, which tries to
	-- place the bag right after this) or the player can put it down, and empty it instead.
	if CursorHasItem() then
		ClearCursor()
	end
	-- A mouse drag: let the player choose where it goes (swap onto another bag, or off to
	-- unequip). A click, Blizzard's Unequip or A on the controller: unequip now.
	if IsMouseButtonDown("LeftButton") and ns.BeginBagDrag and ns.IsStandardBagSlot(bag) then
		ns.BeginBagDrag(bag)
		return
	end
	StartFor(bag)
end)

local errors = CreateFrame("Frame")
errors:RegisterEvent("UI_ERROR_MESSAGE")
errors:SetScript("OnEvent", function(_, _, _, message)
	if not lastPickup or GetTime() - lastPickup.time > 60 or job then
		return
	end
	if not IsNonEmptyBagError(message) then
		return
	end
	local bag = BagForInventorySlot(lastPickup.inv)
	lastPickup = nil
	if bag and HasItems(bag) then
		-- Fallback only (normally the full bag is put back before it can be refused). Bagsy is
		-- handling it, so take the game's red line off the screen (no per-line removal exists).
		if UIErrorsFrame and UIErrorsFrame.Clear then
			UIErrorsFrame:Clear()
		end
		StartFor(bag)
	end
end)

ns:On("CombatStart", function()
	if job then
		Finish(L.UNEQUIP_COMBAT)
	end
end)

local _, ns = ...
local L = ns.L

--------------------------------------------------------------------------------
-- The bank, with a controller. WoW: Forever's bank window has no controller actions of its
-- own: moving an item means picking it up with A and dropping it in an empty slot on the other
-- side. While the bank is open Bagsy adds:
--   * X, the game's own "deposit" on bag items (it right-clicks), now on both sides: on a bank
--     item, X sends its stack to your bags. Hold X: every stack of that item, either way.
--     (Navigation.lua reads X. The triggers stay the game's: they switch windows.)
--   * X on a bag's header: deposit its contents; hold: put the bag itself in one of the bank's
--     bag slots. On one of the bank's bag slots: take out its contents; hold: the bag itself,
--     into an empty bag slot of yours. On a By type category header: deposit the category.
--   * Menus: "Deposit this bag" in a bag's options; Y on a category header (Fold, Deposit this
--     category); the cog menu's Bank section (take quest items, deposit all Trade Goods).
--
-- Bank items also get Bagsy's quest badges, progress and padlocks. The bank's Clean Up
-- confirmation can be skipped from the Controller tab (it needs a mouse).
--
-- Moves use the game's own call, the one a right-click makes (C_Container.UseContainerItem),
-- one stack at a time, each waiting for the last to land. Anything whose refund a deposit
-- into the account bank would end is kept back, and said so.
--------------------------------------------------------------------------------

L.BANK_DEPOSIT_BAG = "Deposit this bag"
L.BANK_DEPOSIT_CATEGORY = "Deposit this category"
L.BANK_DEPOSIT_TRADE = "Deposit all Trade Goods"
L.CATEGORY_FOLD = "Fold"
L.CATEGORY_UNFOLD = "Unfold"
L.BANK_TITLE = "Bank"
L.BANK_TAKE_QUEST = "Take quest items from the bank"
L.BANK_TO_BANK = "Moved %d to the bank."
L.BANK_TO_BAGS = "Moved %d to your bags."
L.BANK_NOTHING = "Nothing to move."
L.BANK_NO_QUEST = "No quest items in the bank."
L.BANK_FULL_BANK = "The bank is full."
L.BANK_FULL_BAGS = "Your bags are full."
L.BANK_STOPPED = "Stopped moving items."
L.BANK_STOWED = "Put %s in the bank's bag slots."
L.BANK_EQUIPPED = "Took %s out of the bank and put it in your bag slots."
L.BANK_NO_PLAYER_SLOT = "No empty bag slot to put it in."
L.BANK_EQUIP_FAILED = "Couldn't take %s out of the bank."
L.BANK_NO_BAG_SLOT = "No free bag slot in the bank."
L.BANK_STOW_FAILED = "The bank didn't take %s."
L.BANK_REFUND = "Kept %s in your bags: putting it in the account bank would end its refund."

local WAIT_LOCK = 1.5 -- seconds a stack may stay locked before the move is given up
local WAIT_LAND = 1.0 -- seconds for a move to land before the other side counts as full

local Say = ns.Print

function ns.BankOpen()
	return BankFrame ~= nil and BankFrame:IsShown()
end

local function ActiveBankType()
	return BankFrame and BankFrame.GetActiveBankType and BankFrame:GetActiveBankType() or Enum.BankType.Character
end

-- The containers of one bank type that you've bought (its "tabs").
local function BankContainers(bankType)
	local list = {}
	if not (C_Bank and C_Bank.CanViewBank and C_Bank.CanViewBank(bankType)) then
		return list
	end
	for _, tab in ipairs(C_Bank.FetchPurchasedBankTabData(bankType) or {}) do
		list[#list + 1] = tab.ID
	end
	return list
end

ns.BankContainersOf = BankContainers -- Alts.lua counts what's in your bank

local function IsBankContainer(bag)
	for _, bankType in ipairs({ Enum.BankType.Character, Enum.BankType.Account }) do
		for _, id in ipairs(BankContainers(bankType)) do
			if id == bag then
				return true
			end
		end
	end
	return false
end

-- Your bags that moves come from: the backpack and bags 1-4, plus the reagent bag.

local function EachSlot(bags, fn)
	for _, bag in ipairs(bags) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.itemID then
				fn(bag, slot, info)
			end
		end
	end
end

--------------------------------------------------------------------------------
-- The mover: one stack at a time
--------------------------------------------------------------------------------

local queue, toBankCount, toBagsCount, keptBack = {}, 0, 0, {}
local onDone -- called when a run finishes without stopping early
local current -- { bag, slot, itemID, toBank, started, used }
local mover = CreateFrame("Frame")
mover:Hide()

local function Finish(message)
	wipe(queue)
	current = nil
	mover:Hide()
	local done = onDone
	onDone = nil
	-- What moved, what was kept back, then why it stopped (if it stopped early).
	if toBankCount > 0 then
		Say(L.BANK_TO_BANK:format(toBankCount))
	end
	if toBagsCount > 0 then
		Say(L.BANK_TO_BAGS:format(toBagsCount))
	end
	for _, link in ipairs(keptBack) do
		Say(L.BANK_REFUND:format(link))
	end
	if message then
		Say(message)
	end
	wipe(keptBack)
	toBankCount, toBagsCount = 0, 0
	if done and not message then
		done()
	end
end

local function Refundable(bag, slot)
	if not (BankUtil_IsAccountBankDepositRefundable and ActiveBankType() == Enum.BankType.Account) then
		return false
	end
	return BankUtil_IsAccountBankDepositRefundable(ItemLocation:CreateFromBagAndSlot(bag, slot))
end

mover:SetScript("OnUpdate", function()
	if not ns.BankOpen() or InCombatLockdown() then
		Finish(L.BANK_STOPPED)
		return
	end
	local now = GetTime()
	if current then
		local info = C_Container.GetContainerItemInfo(current.bag, current.slot)
		local gone = not info or info.itemID ~= current.itemID or (info.stackCount or 0) < current.count
		if not current.used then
			if gone then
				current = nil -- changed under us: skip it
			elseif not info.isLocked then
				if current.toBank and Refundable(current.bag, current.slot) then
					keptBack[#keptBack + 1] = info.hyperlink or "?"
					current = nil
				else
					if current.toBank then
						C_Container.UseContainerItem(current.bag, current.slot, nil, ActiveBankType(), false)
					else
						C_Container.UseContainerItem(current.bag, current.slot)
					end
					current.used, current.started = true, now
				end
			elseif now - current.started > WAIT_LOCK then
				current = nil -- stuck: leave it
			end
		elseif gone then
			if current.toBank then
				toBankCount = toBankCount + 1
			else
				toBagsCount = toBagsCount + 1
			end
			current = nil
		elseif not info.isLocked and now - current.started > WAIT_LAND then
			-- Still here and not moving: nowhere to put it.
			Finish(current.toBank and L.BANK_FULL_BANK or L.BANK_FULL_BAGS)
			return
		end
		return
	end
	local job = table.remove(queue, 1)
	if not job then
		Finish()
		return
	end
	current = { bag = job[1], slot = job[2], itemID = job[3], count = job[4], toBank = job[5], started = now }
end)

-- Moves: list of { bag, slot, itemID, stackCount, toBank }.
local function Run(moves, emptyMessage, done)
	if #moves == 0 then
		if done then
			done()
		else
			Say(emptyMessage or L.BANK_NOTHING)
		end
		return
	end
	onDone = done
	if InCombatLockdown() then
		UIErrorsFrame:AddMessage(L.AFTER_COMBAT or ERR_NOT_IN_COMBAT, ns.COLORS.warning:GetRGB())
		return
	end
	for _, move in ipairs(moves) do
		queue[#queue + 1] = move
	end
	mover:Show()
end

--------------------------------------------------------------------------------
-- What to move
--------------------------------------------------------------------------------

-- One stack, to the other side.
function ns:BankMoveSlot(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) then
		return
	end
	Run({ { bag, slot, info.itemID, info.stackCount or 1, not IsBankContainer(bag) } })
end

-- Every stack of an item on one side, to the other.
function ns:BankMoveAllOf(itemID, fromBank)
	local moves = {}
	EachSlot(fromBank and BankContainers(ActiveBankType()) or ns.PLAYER_BAGS, function(b, s, i)
		if i.itemID == itemID then
			moves[#moves + 1] = { b, s, i.itemID, i.stackCount or 1, not fromBank }
		end
	end)
	Run(moves)
end

-- Every stack of an item, from the side this slot is on to the other.
function ns:BankMoveAll(bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	if not (info and info.itemID) then
		return
	end
	ns:BankMoveAllOf(info.itemID, IsBankContainer(bag))
end

-- done: called once everything is in (Stow moves the empty bag next).
function ns:BankDepositBag(bag, done)
	local moves = {}
	EachSlot({ bag }, function(b, s, i)
		moves[#moves + 1] = { b, s, i.itemID, i.stackCount or 1, true }
	end)
	Run(moves, nil, done)
end

-- Every item of a By type category in your bags (Categories.lua).
function ns:BankDepositCategory(catID)
	local moves = {}
	EachSlot(ns.PLAYER_BAGS, function(b, s, i)
		if ns.SlotCategory and ns.SlotCategory(b, s) == catID then
			moves[#moves + 1] = { b, s, i.itemID, i.stackCount or 1, true }
		end
	end)
	Run(moves)
end

-- Every bank item your quests need (QuestBadges.lua): quest items they still mention and
-- ordinary items an objective counts.
function ns:BankTakeQuestItems()
	local bags = {}
	for _, bankType in ipairs({ Enum.BankType.Character, Enum.BankType.Account }) do
		for _, id in ipairs(BankContainers(bankType)) do
			bags[#bags + 1] = id
		end
	end
	local moves = {}
	EachSlot(bags, function(b, s, i)
		local state = ns.QuestItemState and ns.QuestItemState(b, s)
		if state and state ~= "unneeded" then
			moves[#moves + 1] = { b, s, i.itemID, i.stackCount or 1, false }
		end
	end)
	Run(moves, L.BANK_NO_QUEST)
end

--------------------------------------------------------------------------------
-- Bank items get Bagsy's marks: quest badges and progress (QuestBadges.lua) and padlocks
-- (Locks.lua). The bank's buttons are handed out page by page, so each is marked right after
-- the game refreshes it, and all of them again when quests or item locks change.
--------------------------------------------------------------------------------

local function MarkBankButton(button)
	if not (button and button.GetBankTabID and button.GetContainerSlotID) then
		return
	end
	local bag, slot = button:GetBankTabID(), button:GetContainerSlotID()
	if not (bag and slot) then
		return
	end
	if ns.MarkQuestItem then
		ns.MarkQuestItem(button, bag, slot)
	end
	if ns.MarkLocked then
		ns.MarkLocked(button, bag, slot)
	end
end

function ns:UpdateBankMarks()
	local panel = ns.BankOpen() and BankFrame.BankPanel
	local pool = panel and panel.itemButtonPool
	if not pool then
		return
	end
	for button in pool:EnumerateActive() do
		MarkBankButton(button)
	end
end

if BankPanelItemButtonMixin and BankPanelItemButtonMixin.Refresh then
	hooksecurefunc(BankPanelItemButtonMixin, "Refresh", MarkBankButton)
end

--------------------------------------------------------------------------------
-- The bank's Clean Up asks first, in a window with no controller support. With a controller,
-- a line in chat points to the switch that skips it (Panel.lua, Controller tab), once a session.
--------------------------------------------------------------------------------

L.BANK_SORT_HINT = "This window needs a mouse. To clean up the bank without it, turn on \"Clean up the bank without asking\" on Bagsy's Controller tab (/bagsy)."

local sortHinted = false
if BankCleanUpConfirmationPopup then
	BankCleanUpConfirmationPopup:HookScript("OnShow", function()
		if not sortHinted and ns.IsGamepadUI and ns.IsGamepadUI() then
			sortHinted = true
			Say(L.BANK_SORT_HINT)
		end
	end)
end

--------------------------------------------------------------------------------
-- A whole bag into one of the bank's bag slots (hold RT on its header)
--------------------------------------------------------------------------------

local BANK_BAG_INDEX = {
	[Enum.BankType.Character] = Enum.BagIndex.Characterbanktab,
	[Enum.BankType.Account] = Enum.BagIndex.Accountbanktab,
}

-- A bag slot in the bank you've bought and left empty: its container index and slot, or nil.
-- Slot 1 is the bank itself (as in Blizzard's BankFrame).
local function FreeBankBagSlot()
	local bankType = ActiveBankType()
	local index = BANK_BAG_INDEX[bankType]
	local bought = C_Bank.FetchPurchasedBankTabData(bankType)
	if not (index and bought) then
		return nil
	end
	for slot = 2, C_Bank.FetchMaxNumBankTabs(bankType) or 0 do
		if bought[slot] and not C_Container.GetContainerItemID(index, slot) then
			return index, slot
		end
	end
	return nil
end

local function BagIsEmpty(bag)
	for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
		if C_Container.GetContainerItemID(bag, slot) then
			return false
		end
	end
	return true
end

local CHECK_AFTER = 0.4 -- seconds before looking whether the bank took the bag

-- Lift the bag out of its slot and drop it in the bank's free bag slot. retry: once the bank
-- refused it with items inside, deposit those first, then try the empty bag again.
local function Stow(bag, retry)
	if InCombatLockdown() or CursorHasItem() or not ns.BankOpen() then
		return
	end
	local index, slot = FreeBankBagSlot()
	if not index then
		Say(L.BANK_NO_BAG_SLOT)
		return
	end
	local inv = C_Container.ContainerIDToInventoryID(bag)
	local name = C_Container.GetBagName(bag) or "?"
	local empty = BagIsEmpty(bag)
	ns.ownBagMove = true -- Unequip.lua: not a bag change of the player's
	PickupBagFromSlot(inv)
	ns.ownBagMove = false
	if not CursorHasItem() then
		return
	end
	C_Container.PickupContainerItem(index, slot)
	C_Timer.After(CHECK_AFTER, function()
		if not CursorHasItem() and C_Container.GetContainerItemID(index, slot) then
			Say(L.BANK_STOWED:format(name))
			return
		end
		if CursorHasItem() then
			ClearCursor() -- the bank refused it: the bag goes back to its slot
		end
		if retry and not empty then
			ns:BankDepositBag(bag, function()
				Stow(bag, false)
			end)
		else
			Say(L.BANK_STOW_FAILED:format(name))
		end
	end)
end

-- The other way: a bag in one of the bank's bag slots (index, slot) into an empty bag slot of
-- yours. Like Stow: tried as it is first; refused with items inside, they come out first.
local function EmptyPlayerBagSlot()
	for bag = 1, NUM_BAG_SLOTS or 4 do
		local inv = C_Container.ContainerIDToInventoryID(bag)
		if inv and not GetInventoryItemID("player", inv) then
			return inv
		end
	end
	return nil
end

local function Equip(index, slot, container, retry)
	if InCombatLockdown() or CursorHasItem() or not ns.BankOpen() then
		return
	end
	local inv = EmptyPlayerBagSlot()
	if not inv then
		Say(L.BANK_NO_PLAYER_SLOT)
		return
	end
	if not C_Container.GetContainerItemID(index, slot) then
		return
	end
	local link = C_Container.GetContainerItemLink(index, slot) or "?"
	local empty = BagIsEmpty(container)
	C_Container.PickupContainerItem(index, slot)
	if not CursorHasItem() then
		return
	end
	ns.ownBagMove = true -- Unequip.lua: not a bag change of the player's
	PutItemInBag(inv)
	ns.ownBagMove = false
	C_Timer.After(CHECK_AFTER, function()
		if not CursorHasItem() and GetInventoryItemID("player", inv) then
			Say(L.BANK_EQUIPPED:format(link))
			return
		end
		if CursorHasItem() then
			ClearCursor() -- refused: the bag goes back to the bank
		end
		if retry and not empty then
			ns:BankWithdrawContainer(container, function()
				Equip(index, slot, container, false)
			end)
		else
			Say(L.BANK_EQUIP_FAILED:format(link))
		end
	end)
end

-- Everything in one of the bank's bags into your bags. done: called once it's all out.
function ns:BankWithdrawContainer(container, done)
	local moves = {}
	EachSlot({ container }, function(b, s, i)
		moves[#moves + 1] = { b, s, i.itemID, i.stackCount or 1, false }
	end)
	Run(moves, nil, done)
end

-- A bank bag-slot button (BankFrame's own): its bag-slot location and the container it is.
local function BankBagOf(button)
	if not (button.GetBagAndSlot and button.GetExactBankTabSlot) then
		return nil
	end
	local index, slot = button:GetBagAndSlot()
	if not (index and slot and C_Container.GetContainerItemID(index, slot)) then
		return nil
	end
	return index, slot, button:GetExactBankTabSlot()
end

function ns:BankStowBag(bag)
	if not (bag and bag >= 1 and bag <= (NUM_BAG_SLOTS or 4)) and bag ~= Enum.BagIndex.ReagentBag then
		return -- the backpack has no slot to leave
	end
	Stow(bag, true)
end

--------------------------------------------------------------------------------
-- RT under the cursor (Navigation.lua)
--------------------------------------------------------------------------------

-- What X would act on for this button while the bank is open:
--   "slot", bag, slot            a bank item (tap: its stack to your bags, hold: every stack)
--   "bagslot", bag, slot         a bag item (the game's own X deposits the stack; hold: the rest)
--   "bankbag", index, slot, bag  one of the bank's bag slots (tap: contents, hold: the bag)
--   "bag", bag                   a bag's header (tap: contents to the bank, hold: the bag)
--   "category", id               a By type header (its items to the bank)
-- nil for anything else.
function ns.BankTarget(button)
	if not (button and ns.BankOpen()) then
		return nil
	end
	if button.GetBankTabID and button.GetContainerSlotID then
		local bag, slot = button:GetBankTabID(), button:GetContainerSlotID()
		if bag and slot and C_Container.GetContainerItemID(bag, slot) then
			return "slot", bag, slot
		end
		return nil
	end
	if button.GetExactBankTabSlot then
		local index, slot, container = BankBagOf(button)
		if index then
			return "bankbag", index, slot, container
		end
		return nil
	end
	local category = ns.HeaderCategory and ns.HeaderCategory(button) -- its id: "trade"
	if category then
		return "category", category
	end
	local headerBag = ns.HeaderBag and ns.HeaderBag(button)
	if headerBag then
		for _, bag in ipairs(ns.PLAYER_BAGS) do
			if bag == headerBag then
				return "bag", bag
			end
		end
		return nil
	end
	if button.GetBagID and button.GetID then
		local bag, slot = button:GetBagID(), button:GetID()
		local itemID = bag and slot and bag >= 0 and C_Container.GetContainerItemID(bag, slot)
		if itemID then
			return "bagslot", bag, slot, itemID
		end
	end
	return nil
end

-- Y on a category header with the bank open (Navigation.lua): fold it, or deposit it.
-- catID: the header's category id ("trade").
function ns:ShowCategoryMenu(catID, anchor)
	local title = catID
	for _, cat in ipairs(ns.CATEGORIES or {}) do
		if cat.id == catID then
			title = cat.label
		end
	end
	ns:ShowMenu(title, function(add)
		add("button", ns.IsCategoryCollapsed(catID) and L.CATEGORY_UNFOLD or L.CATEGORY_FOLD, function()
			ns:ToggleCategory(catID)
		end)
		add("button", L.BANK_DEPOSIT_CATEGORY, function()
			ns:BankDepositCategory(catID)
		end)
	end, anchor, "left")
end

-- Whether a tap of X on this target is Bagsy's to act on (a bag item's tap is the game's own).
function ns.BankTapIsOurs(kind)
	return kind ~= "bagslot"
end

-- X tapped (hold = false) or held (hold = true) on a button. A target taken when X went down
-- ({ kind, a, b, c }) is used as it was: the game's own X has emptied a bag item's slot by then.
function ns:BankAction(button, hold, target)
	local kind, a, b, c
	if target then
		kind, a, b, c = target[1], target[2], target[3], target[4]
	else
		kind, a, b, c = ns.BankTarget(button)
	end
	if kind == "bankbag" then
		if hold then
			Equip(a, b, c, true)
		else
			ns:BankWithdrawContainer(c)
		end
	elseif kind == "slot" then
		if hold then
			ns:BankMoveAll(a, b)
		else
			ns:BankMoveSlot(a, b)
		end
	elseif kind == "bagslot" then
		if hold and c then
			ns:BankMoveAllOf(c, false) -- c: the item id; the game's tap already sent the first stack
		end
	elseif kind == "bag" then
		if hold then
			ns:BankStowBag(a)
		else
			ns:BankDepositBag(a)
		end
	elseif kind == "category" then
		ns:BankDepositCategory(a)
	end
end


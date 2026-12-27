-- Bagsy: selling junk and repairing at vendors.
--
-- Both are off by default (so many addons already do this): "Sell junk at vendors" and "Repair at
-- vendors" on the Vendors tab. With either on, opening a vendor sells your grey items first, then
-- repairs (so the sale helps pay). Either way, while a vendor is open the cog menu has "Sell junk"
-- and "Repair all", for doing it by hand from the controller.
--
-- Selling uses the game's own right-click sale (C_Container.UseContainerItem), one item at a time,
-- stopping if the vendor closes. Repairing is the game's own "Repair all" (RepairAllItems).
--
-- Worth more at auction: with "Keep junk worth more at auction" (on by default), a grey stays when
-- an auction addon says it sells for more there, after the auction house's 5% cut, than the
-- vendor pays. Sources, the highest value wins: BootyBayBroker (its public BootyBayBrokerAPI),
-- Auctionator (Auctionator.API.v1), TradeSkillMaster (TSM_API) and Auctioneer (AucAdvanced.API).
-- While BootyBayBroker hasn't read its prices yet every grey is kept: no guessing. Items the
-- player locked in BootyBayBroker are never sold, whatever the setting (its API asks sellers to).

local _, ns = ...
local L = ns.L

L.VENDOR_TITLE = "Vendor"
L.VENDOR_SELL = "Sell junk"
L.VENDOR_REPAIR = "Repair all"
L.VENDOR_SOLD = "Sold %d junk |4item:items; for %s."
L.VENDOR_NO_JUNK = "No junk to sell."
L.VENDOR_REPAIRED = "Repaired everything for %s."
L.VENDOR_NO_REPAIR = "Nothing needs repairing."
L.VENDOR_CANT_REPAIR = "This vendor can't repair."
L.VENDOR_POOR = "Not enough money to repair (%s)."
L.VENDOR_KEPT = "Kept, worth more at auction: %s."
L.VENDOR_KEPT_MORE = "%s and %d more"
L.VENDOR_NOT_READY = "Kept your junk: auction prices aren't loaded yet. Try again in a moment."
L.VENDOR_LOCKED = "Kept %d |4item:items; you locked in BootyBayBroker."
L.VENDOR_OLD_BBB = "Kept your junk: this BootyBayBroker can't say which items you locked. Updating it fixes this."

local STEP = 0.15 -- seconds between sales

local Say = ns.Print

local function Money(copper)
	return ns.MoneyString(copper) -- Core.lua
end

-- Open from MERCHANT_SHOW to MERCHANT_CLOSED: the game's own word. (MerchantFrame can still be
-- hidden when MERCHANT_SHOW reaches Bagsy, if Bagsy hears it first.)
local merchantOpen = false
function ns.MerchantOpen()
	return merchantOpen or (MerchantFrame ~= nil and MerchantFrame:IsShown())
end


-- Auction value of one of an item, in copper: the highest any installed auction addon gives,
-- or nil. notReady: true while BootyBayBroker is installed but hasn't read its prices yet.
local AUCTION_CUT = 0.95

-- Worth keeping: its auction value, after the cut, beats the vendor price by at least the
-- chosen margin (ns.db.auctionMargin, a percentage; 0 = by anything at all).
local function WorthMore(auction, sellPrice)
	local margin = (ns.db and ns.db.auctionMargin or 0) / 100
	return auction * AUCTION_CUT > sellPrice * (1 + margin)
end
ns.AuctionWorthMore = WorthMore

-- The auction addons Bagsy can ask, each with its own switch on the Vendors tab (shown only when
-- it's installed). name: its folder, as the game knows it.
ns.PRICE_SOURCES = {
	{ key = "priceBBB", name = "BootyBayBroker", label = "BootyBayBroker" },
	{ key = "priceAuctionator", name = "Auctionator", label = "Auctionator" },
	{ key = "priceTSM", name = "TradeSkillMaster", label = "TradeSkillMaster" },
	{ key = "priceAuctioneer", name = "Auc-Advanced", label = "Auctioneer" },
}

function ns.PriceSourceInstalled(source)
	local isLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	return isLoaded and isLoaded(source.name) and true or false
end

local function Use(key)
	return not (ns.db and ns.db[key] == false)
end

local function AuctionValue(itemID, link)
	local best
	local function take(v)
		if type(v) == "number" and v > 0 and (not best or v > best) then
			best = v
		end
	end
	local bbb = Use("priceBBB") and BootyBayBrokerAPI
	if bbb and bbb.GetItemPrice then
		if bbb.PricesReady and not bbb.PricesReady() then
			return nil, true
		end
		local ok, copper = pcall(bbb.GetItemPrice, itemID)
		take(ok and copper)
	end
	local atr = Use("priceAuctionator") and Auctionator and Auctionator.API and Auctionator.API.v1
	if atr and atr.GetAuctionPriceByItemID then
		local ok, copper = pcall(atr.GetAuctionPriceByItemID, "Bagsy", itemID)
		take(ok and copper)
	end
	if Use("priceTSM") and TSM_API and TSM_API.GetCustomPriceValue then
		local ok, copper = pcall(TSM_API.GetCustomPriceValue, "dbmarket", "i:" .. itemID)
		take(ok and copper)
	end
	if link and Use("priceAuctioneer") and AucAdvanced and AucAdvanced.API and AucAdvanced.API.GetMarketValue then
		local ok, copper = pcall(AucAdvanced.API.GetMarketValue, link)
		take(ok and copper)
	end
	return best, false
end

-- Locked in BootyBayBroker: never sold, even with its price switch off (a safety promise, not a
-- price). A BootyBayBroker too old to say may hold locks it can't
-- name, so then nothing is sold (as its API asks).
local function LockedByPlayer(bag, slot)
	local bbb = BootyBayBrokerAPI
	if not bbb then
		return false
	end
	if not bbb.IsPlayerLocked then
		return true, true -- can't tell
	end
	local ok, locked = pcall(bbb.IsPlayerLocked, bag, slot)
	return not ok or locked == true
end

-- Every grey item to sell: { bag, slot, itemID, value }; and what was kept back (links), how
-- many were locked, and whether prices weren't ready.
local function Junk()
	local list, kept, locked, notReady, unknownLocks = {}, {}, 0, false, false
	local checkValue = not (ns.db and ns.db.keepAuctionJunk == false)
	for _, bag in ipairs(ns.PLAYER_BAGS) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
			local info = C_Container.GetContainerItemInfo(bag, slot)
			if info and info.quality == Enum.ItemQuality.Poor and not info.hasNoValue then
				local sellPrice = select(11, C_Item.GetItemInfo(info.itemID)) or 0
				local keep = false
				local isLocked, cantTell = LockedByPlayer(bag, slot)
				if cantTell then
					keep, unknownLocks = true, true
				elseif isLocked then
					keep, locked = true, locked + 1
				elseif checkValue then
					local auction, waiting = AuctionValue(info.itemID, info.hyperlink)
					if waiting then
						keep, notReady = true, true
					elseif auction and WorthMore(auction, sellPrice) then
						keep = true
						kept[#kept + 1] = info.hyperlink or tostring(info.itemID)
					end
				end
				if not keep then
					list[#list + 1] = { bag, slot, info.itemID, sellPrice * (info.stackCount or 1) }
				end
			end
		end
	end
	return list, kept, locked, notReady, unknownLocks
end

local function SayKept(kept, locked, notReady, unknownLocks)
	if unknownLocks then
		Say(L.VENDOR_OLD_BBB)
		return
	end
	if notReady then
		Say(L.VENDOR_NOT_READY)
	end
	if #kept > 0 then
		local shown = table.concat(kept, ", ", 1, math.min(3, #kept))
		Say(L.VENDOR_KEPT:format(#kept > 3 and L.VENDOR_KEPT_MORE:format(shown, #kept - 3) or shown))
	end
	if locked > 0 then
		Say(L.VENDOR_LOCKED:format(locked))
	end
end

local selling -- the sale in progress: { queue, sold, value, done }

local function Repair()
	if not (CanMerchantRepair and CanMerchantRepair()) then
		return L.VENDOR_CANT_REPAIR
	end
	local cost, canRepair = GetRepairAllCost()
	if not canRepair or (cost or 0) <= 0 then
		return L.VENDOR_NO_REPAIR
	end
	if GetMoney() < cost then
		return L.VENDOR_POOR:format(Money(cost))
	end
	RepairAllItems(false)
	return L.VENDOR_REPAIRED:format(Money(cost))
end

local function SellStep()
	if not (selling and ns.MerchantOpen()) then
		selling = nil
		return
	end
	local job = table.remove(selling.queue, 1)
	if not job then
		local done = selling.done
		if selling.sold > 0 then
			Say(L.VENDOR_SOLD:format(selling.sold, Money(selling.value)))
		end
		selling = nil
		if done then
			done()
		end
		return
	end
	local info = C_Container.GetContainerItemInfo(job[1], job[2])
	if info and info.itemID == job[3] and not info.isLocked then
		C_Container.UseContainerItem(job[1], job[2])
		selling.sold = selling.sold + 1
		selling.value = selling.value + job[4]
	end
	C_Timer.After(STEP, SellStep)
end

-- Sell every grey item; done: called after (also when there's none). quiet: no "No junk".
function ns:SellJunk(done, quiet)
	if selling or not ns.MerchantOpen() or InCombatLockdown() then
		return
	end
	local queue, kept, locked, notReady, unknownLocks = Junk()
	SayKept(kept, locked, notReady, unknownLocks)
	if #queue == 0 then
		if not quiet and #kept == 0 and locked == 0 and not notReady and not unknownLocks then
			Say(L.VENDOR_NO_JUNK)
		end
		if done then
			done()
		end
		return
	end
	selling = { queue = queue, sold = 0, value = 0, done = done }
	SellStep()
end

function ns:RepairAll(quiet)
	if not ns.MerchantOpen() then
		return
	end
	local message = Repair()
	-- Opening a vendor quietly skips "nothing to repair" and "can't repair".
	if not quiet or (message ~= L.VENDOR_NO_REPAIR and message ~= L.VENDOR_CANT_REPAIR) then
		Say(message)
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("MERCHANT_SHOW")
events:RegisterEvent("MERCHANT_CLOSED")
events:SetScript("OnEvent", function(_, event)
	if event == "MERCHANT_CLOSED" then
		merchantOpen = false
		selling = nil
		return
	end
	merchantOpen = true
	local db = ns.db or {}
	local function repair()
		if db.autoRepair then
			ns:RepairAll(true)
		end
	end
	if db.autoSellJunk then
		ns:SellJunk(repair, true)
	else
		repair()
	end
end)

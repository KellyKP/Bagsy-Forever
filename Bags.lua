-- Bagsy: read-only model over the player's real bags.
-- Everything here is derived from live game state on demand; nothing is cached across events
-- except what the combined frame itself already holds.

local _, ns = ...
local L = ns.L

local BACKPACK = Enum.BagIndex.Backpack
local REAGENT_BAG = Enum.BagIndex.ReagentBag

function ns.IsKeyring(bag)
	return KEYRING_CONTAINER ~= nil and bag == KEYRING_CONTAINER
end

function ns.IsBackpack(bag)
	return bag == BACKPACK
end

function ns.IsReagentBag(bag)
	return bag == REAGENT_BAG
end

-- Physical order: Backpack, Bag 1-4, Reagent Bag, Keyring.
function ns.BagSortKey(bag)
	if ns.IsKeyring(bag) then
		return 100
	end
	return bag
end

function ns.InventorySlotForBag(bag)
	if ns.IsBackpack(bag) or ns.IsKeyring(bag) then
		return nil
	end
	return C_Container.ContainerIDToInventoryID(bag)
end

-- The physical bag's real icon (never baked art).
function ns.GetBagIcon(bag)
	if ns.IsBackpack(bag) then
		return [[Interface\Icons\ui-hud-actionbar-bag]]
	elseif ns.IsKeyring(bag) then
		return [[Interface\ICONS\ui-hud-actionbar-keyring]]
	end
	local invSlot = ns.InventorySlotForBag(bag)
	return invSlot and GetInventoryItemTexture("player", invSlot) or nil
end

-- total = usable slots right now (ignores locked authenticator slots), free, bagFamily
function ns.GetBagCounts(bag)
	local total
	if ContainerFrame_GetContainerNumSlots then
		local _, current = ContainerFrame_GetContainerNumSlots(bag)
		total = current
	end
	total = total or C_Container.GetContainerNumSlots(bag) or 0
	local free, family = 0, 0
	local ok, f, fam = pcall(C_Container.GetContainerNumFreeSlots, bag)
	if ok then
		free, family = f or 0, fam or 0
	end
	return total, free, family
end

-- General storage only: backpack + Bag 1-4 with bagFamily 0. Reagent bags, profession
-- bags, quivers and the keyring are specialized and are not counted as general space.
function ns.GetGeneralCapacity()
	local total, free = 0, 0
	for bag = BACKPACK, NUM_BAG_SLOTS or 4 do
		local t, f, family = ns.GetBagCounts(bag)
		if family == 0 then
			total = total + t
			free = free + f
		end
	end
	return total - free, total, free
end

-- The bag's content type: the vanilla assignment, or what a specialized bag inherently holds.
-- Returns label, icon, iconIsAtlas  (or nil when the bag has no content type).
function ns.GetAssignment(bag)
	if ns.IsKeyring(bag) then
		return KEYRING or "Keyring", [[Interface\ICONS\ui-hud-actionbar-keyring]], false
	end
	if ns.IsReagentBag(bag) then
		local flag = Enum.BagSlotFlags.ClassReagents
		return (BAG_FILTER_LABELS and BAG_FILTER_LABELS[flag]) or BAG_FILTER_REAGENTS or "Reagents",
			(BAG_FILTER_ICONS and BAG_FILTER_ICONS[flag]) or "bags-icon-reagents", true
	end
	if not (ContainerFrame_CanContainerUseFilterMenu and ContainerFrame_CanContainerUseFilterMenu(bag)) then
		return nil
	end
	if not ContainerFrameUtil_EnumerateBagGearFilters then
		return nil
	end

	local labels, icon = {}, nil
	for _, flag in ContainerFrameUtil_EnumerateBagGearFilters() do
		if C_Container.GetBagSlotFlag(bag, flag) then
			labels[#labels + 1] = BAG_FILTER_LABELS and BAG_FILTER_LABELS[flag]
			icon = BAG_FILTER_ICONS and BAG_FILTER_ICONS[flag]
		end
	end
	if #labels == 0 then
		return nil
	elseif #labels > 1 then
		icon = "bags-icon-multiple"
	end
	return table.concat(labels, LIST_DELIMITER or ", "), icon, true
end

-- Names describe bags; assignments control them.
function ns.GetCustomName(bag)
	local name = ns.cdb and ns.cdb.names[bag]
	if name and name ~= "" then
		return name
	end
	return nil
end

function ns.SetCustomName(bag, name)
	name = name and strtrim(name) or nil
	if name == "" then
		name = nil
	end
	ns.cdb.names[bag] = name
	ns:Fire("NamesChanged")
end

-- The physical bag's own name: "Backpack", "Netherweave Bag", ... (nil for an empty bag slot).
function ns.GetBagItemName(bag)
	local name = C_Container.GetBagName and C_Container.GetBagName(bag)
	if name and name ~= "" then
		return name
	end
	if ns.IsBackpack(bag) then
		return BAG_NAME_BACKPACK or L.INVENTORY
	end
	return nil
end

-- Custom name -> assignment/content type -> the bag's own item name.
function ns.GetBagDisplayName(bag)
	return ns.GetCustomName(bag) or ns.GetAssignment(bag) or ns.GetBagItemName(bag) or ""
end

-- Header icon: assignment icon when there is one, otherwise the real bag icon.
--------------------------------------------------------------------------------
-- Collapse: only Blizzard's own gamepad collapse (X on a docked bag), honoured read-only.
--------------------------------------------------------------------------------

function ns.IsVanillaCollapsed(bag)
	local button = GamepadBagBar and GamepadBagBar.GetBagButton and GamepadBagBar:GetBagButton(bag)
	return button ~= nil and button.isCollapsed == true
end

ns.IsCollapsed = ns.IsVanillaCollapsed

-- Bagsy: a padlock on locked items.
--
-- The game locks an item while it's on the cursor or mid-move (Clean Up refuses to run while
-- anything is locked: "Item is locked."). Vanilla only greys such an item out; Bagsy adds
-- Blizzard's own padlock art in the corner, on bag items and on docked bags.
--
-- The padlock is a texture Bagsy adds to the button; nothing of Blizzard's is changed, and the
-- buttons are Blizzard's own, so every vanilla overlay (new-item glow, junk coin, quest marks,
-- search dimming) and any overlay another addon puts on bag buttons keep working as usual.

local _, ns = ...

local padlocks = setmetatable({}, { __mode = "k" }) -- button -> texture (Bagsy's, kept off the button)

local function Padlock(button)
	local t = padlocks[button]
	if not t then
		t = button:CreateTexture(nil, "OVERLAY", nil, 7)
		if not t:SetAtlas("QuestSharing-Padlock") then
			t:SetTexture([[Interface\PetBattles\PetBattle-LockIcon]])
		end
		t:SetSize(14, 16)
		t:SetPoint("TOPRIGHT", button, "TOPRIGHT", -1, -1)
		t:Hide()
		padlocks[button] = t
	end
	return t
end

local function SetLocked(button, locked)
	if locked then
		Padlock(button):Show()
	elseif padlocks[button] then
		padlocks[button]:Hide()
	end
end

-- The padlock on one button showing bag, slot (bank items: Bank.lua).
function ns.MarkLocked(button, bag, slot)
	local info = C_Container.GetContainerItemInfo(bag, slot)
	SetLocked(button, info ~= nil and info.isLocked == true)
end

function ns:UpdateLocks()
	local F = ns.frame
	if not (F and F:IsShown()) then
		return
	end
	for _, button in F:EnumerateValidItems() do
		local info = C_Container.GetContainerItemInfo(button:GetBagID(), button:GetID())
		SetLocked(button, info ~= nil and info.isLocked == true)
	end
	if GamepadBagBar and GamepadBagBar.BagButtonArray then
		for _, button in ipairs(GamepadBagBar.BagButtonArray) do
			local inv = button:GetID()
			local ok, locked = pcall(IsInventoryItemLocked, inv)
			SetLocked(button, inv ~= nil and inv > 0 and ok and locked == true)
		end
	end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ITEM_LOCK_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:SetScript("OnEvent", function()
	ns:UpdateLocks()
	if ns.UpdateBankMarks then
		ns:UpdateBankMarks() -- Bank.lua
	end
end)

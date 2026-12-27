-- Bagsy: small helpers shared by every module (loaded right after Core.lua).

local _, ns = ...

local PREFIX = "|cffffd100Bagsy:|r "

-- A line in chat, with Bagsy's name in front.
function ns.Print(text)
	DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. text)
end

-- A warning: mid-screen in gold, where the game shows its own, and in chat. `more` is added to
-- the chat line only (a hint that needs more room than the middle of the screen has).
function ns.Alert(text, more)
	UIErrorsFrame:AddMessage(text, 1, 0.82, 0.2)
	ns.Print(more and (text .. " " .. more) or text)
end

-- The player's own bags: the backpack, Bag 1-4, and the reagent bag where the game has one.
-- One shared list: read it, don't change it.
ns.PLAYER_BAGS = {}
for bag = BACKPACK_CONTAINER or 0, NUM_BAG_SLOTS or 4 do
	ns.PLAYER_BAGS[#ns.PLAYER_BAGS + 1] = bag
end
do
	local reagent = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
	if reagent and reagent > (NUM_BAG_SLOTS or 4) then
		ns.PLAYER_BAGS[#ns.PLAYER_BAGS + 1] = reagent
	end
end

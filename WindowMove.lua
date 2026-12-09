-- Bagsy: move the bag window by dragging its title bar, until it closes.
--
-- Blizzard's Combined Backpack can't be moved, and its title bar carries a button that passes
-- clicks on to the portrait's menu (ContainerFramePortraitButtonRouterTemplate). Bagsy turns off
-- mouse clicks on that pass-through button (EnableMouse on an unprotected button; nothing else
-- of it changes), so the menu opens from the portrait circle only, and puts its own drag handle
-- on the title bar. The controller never used that button (it is marked ignored by Blizzard).
--
-- A move is temporary: the window opens in Blizzard's default spot every time. While it stays
-- open, Blizzard's UpdateContainerFrameAnchors (run when bags change) would snap it back, so
-- Bagsy re-applies the dragged spot after it (a post-hook: Blizzard's code runs untouched; the
-- window is not a protected frame). Closing the window forgets the spot.

local _, ns = ...

local F, handle
local moved -- { right, bottom } in UIParent units while the window stays open after a drag

local function Remember()
	local scale = F:GetScale()
	local right, bottom = F:GetRight(), F:GetBottom()
	if right and bottom then
		moved = { right = right * scale, bottom = bottom * scale }
	end
end

local function Reapply()
	if not (F and moved and F:IsShown()) then
		return
	end
	local scale = F:GetScale()
	F:ClearAllPoints()
	F:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMLEFT", moved.right / scale, moved.bottom / scale)
end

local function CreateHandle()
	handle = CreateFrame("Frame", nil, F)
	handle:SetFrameLevel(F:GetFrameLevel() + 505) -- above the border (500), below the cog (510)
	if F.TitleContainer then
		handle:SetPoint("TOPLEFT", F.TitleContainer, "TOPLEFT")
		handle:SetPoint("BOTTOMRIGHT", F.TitleContainer, "BOTTOMRIGHT")
	else
		handle:SetPoint("TOPLEFT", F, "TOPLEFT", 60, 0)
		handle:SetPoint("TOPRIGHT", F, "TOPRIGHT", -30, 0)
		handle:SetHeight(22)
	end
	handle:EnableMouse(true)
	handle:RegisterForDrag("LeftButton")
	handle:SetScript("OnDragStart", function()
		if F:IsMovable() and not (ns:IsRestricted() and F:IsProtected()) then
			F:StartMoving()
			handle.moving = true
		end
	end)
	handle:SetScript("OnDragStop", function()
		if handle.moving then
			handle.moving = false
			F:StopMovingOrSizing()
			F:SetUserPlaced(false) -- not saved by the game either
			Remember()
			Reapply()
		end
	end)
	-- The handle hides with the window: forget the spot, so it opens in the default place.
	handle:SetScript("OnHide", function()
		if handle.moving then
			handle.moving = false
			F:StopMovingOrSizing()
			F:SetUserPlaced(false)
		end
		moved = nil
	end)
end

-- The title bar's pass-through button (no name or key of its own): the child of the window that
-- routes to the PortraitButton.
local function DisableTitleMenuButton()
	for _, child in ipairs({ F:GetChildren() }) do
		if child.routeToSibling == "PortraitButton" and child.EnableMouse then
			child:EnableMouse(false)
		end
	end
end

ns:On("Init", function()
	F = ContainerFrameCombinedBags
	if not F then
		return
	end
	ns.db.windowPos = nil -- a saved position from a test build
	pcall(DisableTitleMenuButton)
	pcall(CreateHandle)
	if UpdateContainerFrameAnchors then
		hooksecurefunc("UpdateContainerFrameAnchors", Reapply)
	end
end)

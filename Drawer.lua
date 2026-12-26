-- Bagsy: the bag dock.
--
-- Art from the supplied dock design (Media/Dock*.tga): a gold-trimmed column with see-through
-- bag wells, built from a head (top ornament + first well), a repeatable well unit and a tail
-- (keyring plate + bottom ornament), so it fits any number of bags without stretching anything.
-- Blizzard's own bag buttons sit *under* the art and show through the wells, so their real icons
-- and empty-slot backdrops are what you see; the backpack has the first well. The keyring button
-- sits under the keyring plate.
-- The tab sits on the window's left edge; the column slides out from under the window.
-- When the window is too short for the column (a backpack and little else), the dock lies along
-- the window's top instead and slides up from behind it: the same art turned sideways (Dock*H,
-- see art_src/slice_dock.py). Positions stay in the column's source pixels and are swapped
-- (x <-> y) when drawn, so the layout code is the same either way.
--
-- Gamepad UI: the dock holds Blizzard's own GamepadBagBar buttons (A = pick up / swap / equip,
-- X = vanilla collapse, Y = vanilla Manage Bag menu, free-slot count). Controller reactions
-- (A on the tab opens/closes, returning to items closes, LB/RB) live in Navigation.lua's focus watcher.
-- Mouse/keyboard UI: GamepadBagBar is inactive, so Bagsy provides plain bag buttons that call the
-- same unprotected bag APIs vanilla uses.

local _, ns = ...
local M = ns.M

local F, drawer, strip, artFrame, tab
local kbmButtons = {}
local isKBMButton = {}
local backings = {}
local artPieces = {}
local keyGlow
local horizontal = false -- along the window's top (the window is too short for the column)
local dockLength = 100   -- the dock's length along the window edge, UI units
ns.dockWidth = 0
ns.dockOpen = false -- not remembered: the dock is a quick, transient drawer
-- "Show the bag dock" off (ns.db.showDock): no dock and no tab. LT, the dock key binding and (with
-- a mouse) the portrait menu bring it out for a while: once it closes again, the tab fades away
-- after a moment and the dock is hidden again.
local peek = false
local PEEK_LINGER, PEEK_FADE = 1.2, 0.3
local peekGeneration = 0

local function DockAllowed()
	return ns.db.showDock or peek
end

local DURATIONS = { 0.28, 0.18, 0.11 }

-- Dock geometry, in source pixels of the dock art, and the scale it is drawn at.
local S = 0.65
local HEAD_H, UNIT_H, HOLE_END, TAIL_H = 143, 80, 128, 98 -- HOLE_END: rows of a unit down to its well's bottom
local WELL_CX, WELL_CY, WELL_W, WELL_H = 57, 95, 66, 65    -- first well's centre and size (head coords)
local BUTTON_SRC = 72                                     -- bag buttons fill the well and tuck under its rim
local PLATE_CX, PLATE_CY, PLATE_X0, PLATE_Y0, PLATE_X1, PLATE_Y1 = 57, 24, 14, 4, 99, 44 -- tail coords
M.DOCK_W = ns.ART.DockHead.w * S
local COLUMN_TOP = 58     -- the column's top, below the window's top edge
local COLUMN_SLACK = 12   -- how far the column may hang below the window before it goes sideways

local function TailTop(wells)
	return HOLE_END + UNIT_H * (math.max(wells, 1) - 1)
end

--------------------------------------------------------------------------------
-- Which bags appear in the dock
--------------------------------------------------------------------------------

-- Every bag Bagsy knows (also used by the settings panel's name list).
function ns.DrawerBagList()
	local list = {}
	for bag = Enum.BagIndex.Backpack, NUM_TOTAL_BAG_FRAMES or 5 do
		list[#list + 1] = bag
	end
	if ns.KeyringShown() then
		list[#list + 1] = KEYRING_CONTAINER
	end
	return list
end

-- Vanilla shows the keyring whenever the showKeyring setting is on (GamepadBagBarMixin:GetBagButton),
-- even on a character that hasn't unlocked it. A locked keyring reports more free slots than it
-- has (e.g. 32 free of 4), so Bagsy shows it only when its counts make sense.
function ns.KeyringShown()
	if KEYRING_CONTAINER == nil or not GetCVarBool("showKeyring") then
		return false
	end
	local total, free = ns.GetBagCounts(KEYRING_CONTAINER)
	return total > 0 and free <= total
end

-- Bags that get a well: all but the keyring (it has the plate).
local function WellBags()
	local list = {}
	for bag = Enum.BagIndex.Backpack, NUM_TOTAL_BAG_FRAMES or 5 do
		list[#list + 1] = bag
	end
	return list
end

--------------------------------------------------------------------------------
-- Mouse/keyboard bag buttons (only used when the gamepad UI is off)
--------------------------------------------------------------------------------

local function KBM_PutOrPickup(self)
	local bag = self.bag
	if ns.IsBackpack(bag) then
		if CursorHasItem() then
			PutItemInBackpack()
		end
	elseif ns.IsKeyring(bag) then
		if CursorHasItem() and PutKeyInKeyRing then
			PutKeyInKeyRing()
		end
	else
		local invSlot = ns.InventorySlotForBag(bag)
		if CursorHasItem() then
			PutItemInBag(invSlot)
		else
			PickupBagFromSlot(invSlot)
		end
	end
end

local function KBM_OnEnter(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	local invSlot = ns.InventorySlotForBag(self.bag)
	if not (invSlot and GameTooltip:SetInventoryItem("player", invSlot)) then
		GameTooltip_SetTitle(GameTooltip, ns.GetBagDisplayName(self.bag))
	end
	GameTooltip:Show()
	F:SetItemsMatchingBagHighlighted(self.bag, true)
	if ns.IsKeyring(self.bag) then
		ns:SetKeyringGlow(true)
	end
end

local function KBM_OnLeave(self)
	GameTooltip_Hide()
	F:SetItemsMatchingBagHighlighted(self.bag, false)
	ns:SetKeyringGlow(false)
end

local function GetKBMButton(index)
	local b = kbmButtons[index]
	if b then
		return b
	end
	b = CreateFrame("Button", nil, strip)
	b:SetSize(M.SLOT, M.SLOT)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetNormalAtlas("ui-hud-actionbar-iconframe-bags")
	b:SetHighlightAtlas("ItemSlotFrame_Hover")
	b.Icon = b:CreateTexture(nil, "BACKGROUND")
	b.Icon:SetPoint("TOPLEFT", 3, -3)
	b.Icon:SetPoint("BOTTOMRIGHT", -3, 3)
	b.Count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
	b.Count:SetPoint("BOTTOMRIGHT", -3, 3)
	b:SetScript("OnClick", function(self, mouseButton)
		if mouseButton == "RightButton" then
			if not ns:ShowBagMenu(self, self.bag) then
				ns:ShowRenameDialog(self.bag)
			end
		else
			KBM_PutOrPickup(self)
		end
	end)
	b:SetScript("OnReceiveDrag", KBM_PutOrPickup)
	b:SetScript("OnDragStart", function(self)
		local invSlot = ns.InventorySlotForBag(self.bag)
		if invSlot then
			PickupBagFromSlot(invSlot)
		end
	end)
	b:SetScript("OnEnter", KBM_OnEnter)
	b:SetScript("OnLeave", KBM_OnLeave)
	kbmButtons[index] = b
	isKBMButton[b] = true
	return b
end

local function UpdateKBMButton(b)
	local bag = b.bag
	local icon = ns.GetBagIcon(bag)
	b.Icon:SetTexture(icon or [[Interface\PaperDoll\UI-PaperDoll-Slot-Bag]])
	b.Icon:SetDesaturated(icon == nil)
	local total, free = ns.GetBagCounts(bag)
	if ns.db.showBagCapacity and total > 0 and not ns.IsKeyring(bag) then
		b.Count:SetText(("(%d)"):format(free))
		b.Count:Show()
	else
		b.Count:Hide()
	end
end

-- Part of a dock texture: rows y0..y1 (source px) of `name`, at full width. Sideways, the same
-- part of the sideways texture: columns y0..y1.
local function SetArtRows(texture, name, y0, y1)
	if horizontal then
		local art = ns.ART[name .. "H"]
		texture:SetTexture(ns.MEDIA .. name .. "H")
		texture:SetTexCoord(y0 / art.pw, y1 / art.pw, 0, art.h / art.ph)
		texture:SetSize((y1 - y0) * S, art.h * S)
		return
	end
	local art = ns.ART[name]
	texture:SetTexture(ns.MEDIA .. name)
	texture:SetTexCoord(0, art.w / art.pw, y0 / art.ph, y1 / art.ph)
	texture:SetSize(art.w * S, (y1 - y0) * S)
end

local function ArtPiece(index)
	local t = artPieces[index]
	if not t then
		t = artFrame:CreateTexture(nil, "ARTWORK")
		artPieces[index] = t
	end
	t:ClearAllPoints()
	t:Show()
	return t
end

-- Dark fill behind a well, in case a bag button is missing or still loading.
local function Backing(index)
	local t = backings[index]
	if not t then
		t = strip:CreateTexture(nil, "BACKGROUND")
		t:SetColorTexture(0.04, 0.03, 0.02, 0.9)
		backings[index] = t
	end
	if horizontal then
		t:SetSize(WELL_H * S, WELL_W * S)
	else
		t:SetSize(WELL_W * S, WELL_H * S)
	end
	t:Show()
	return t
end

-- A point in the column's source pixels, in strip coordinates (swapped when sideways).
local function StripOffset(x, y)
	if horizontal then
		return y * S, -x * S
	end
	return x * S, -y * S
end

local function AtSrc(region, point, x, y)
	region:SetPoint(point, strip, "TOPLEFT", StripOffset(x, y))
end

-- Head, one unit per further well (the last cut at its well's bottom), then the tail.
local function BuildArt(wells, keyring)
	wells = math.max(wells, 1)
	local n = 0
	local function piece(name, y0, y1, top)
		n = n + 1
		local t = ArtPiece(n)
		SetArtRows(t, name, y0, y1)
		AtSrc(t, "TOPLEFT", 0, top)
		return t
	end
	piece("DockHead", 0, wells == 1 and HOLE_END or HEAD_H, 0)
	for i = 1, wells - 1 do
		local top = HEAD_H + UNIT_H * (i - 1)
		piece("DockUnit", 0, i == wells - 1 and (HOLE_END - (HEAD_H - UNIT_H)) or UNIT_H, top)
	end
	local tailTop = TailTop(wells)
	piece(keyring and "DockTail" or "DockTailEmpty", 0, TAIL_H, tailTop)
	for i = n + 1, #artPieces do
		artPieces[i]:Hide()
	end

	keyGlow:ClearAllPoints()
	AtSrc(keyGlow, "TOPLEFT", PLATE_X0, tailTop + PLATE_Y0)
	if horizontal then
		local art = ns.ART.DockTailH
		keyGlow:SetTexture(ns.MEDIA .. "DockTailH")
		keyGlow:SetSize((PLATE_Y1 - PLATE_Y0) * S, (PLATE_X1 - PLATE_X0) * S)
		keyGlow:SetTexCoord(PLATE_Y0 / art.pw, PLATE_Y1 / art.pw, PLATE_X0 / art.ph, PLATE_X1 / art.ph)
	else
		local art = ns.ART.DockTail
		keyGlow:SetTexture(ns.MEDIA .. "DockTail")
		keyGlow:SetSize((PLATE_X1 - PLATE_X0) * S, (PLATE_Y1 - PLATE_Y0) * S)
		keyGlow:SetTexCoord(PLATE_X0 / art.pw, PLATE_X1 / art.pw, PLATE_Y0 / art.ph, PLATE_Y1 / art.ph)
	end

	for i = wells + 1, #backings do
		backings[i]:Hide()
	end
	return (tailTop + TAIL_H) * S
end

-- Fit a bag button (any size, Blizzard's or ours) to `size` UI units of the strip, centred on a
-- source-pixel point of the dock art.
local function PlaceButton(button, size, x, y)
	local parent = button:GetParent()
	local w = button:GetWidth()
	if parent and w and w > 0 then
		button:SetScale(size * strip:GetEffectiveScale() / (w * parent:GetEffectiveScale()))
	end
	-- Point offsets are in the button's own (effective) scale.
	local k = strip:GetEffectiveScale() / button:GetEffectiveScale()
	local ox, oy = StripOffset(x, y)
	button:ClearAllPoints()
	button:SetPoint("CENTER", strip, "TOPLEFT", ox * k, oy * k)
	if isKBMButton[button] then
		button:Show()
	end
end

-- Controller-ignore marks, through SmartNavigation's sanctioned setters (out of combat only).
-- Bagsy never shows or hides Blizzard's bag buttons (or any frame above them): a Show/Hide from
-- addon code runs their OnShow/OnHide scripts as addon code, which tainted Blizzard's controller
-- binding stack and later blocked SetPreferredGamepadInteractTarget (e.g. on opening chat).
-- Clearing a mark needs SmartNavigation_ClearIgnoreStatus, or SecureHelper's setter it uses;
-- some clients lack the former. Without a way to clear, nothing is marked (a closed dock's bags
-- then stay reachable by D-pad, which is harmless), so no button can get stuck ignored.
local function ClearIgnore(frame)
	if SmartNavigation_ClearIgnoreStatus then
		SmartNavigation_ClearIgnoreStatus(frame)
		return true
	end
	local helper = SmartNavigationSecureHelper
	if helper and helper.SetSecureValue then
		helper:SetSecureValue(frame, "smartNavigationIgnored", nil)
		helper:SetSecureValue(frame, "smartNavigationIgnoredDontPropagate", nil)
		return true
	end
	return false
end

local function CanIgnore()
	return SmartNavigation_MarkFrameIgnored ~= nil
		and (SmartNavigation_ClearIgnoreStatus ~= nil or (SmartNavigationSecureHelper and SmartNavigationSecureHelper.SetSecureValue) ~= nil)
end

local wanted, applied = {}, {}
local function ApplyIgnore(frame)
	local want = wanted[frame] or false
	if (applied[frame] or false) == want or not CanIgnore() then
		return
	end
	local ok, err = pcall(function()
		if want then
			SmartNavigation_MarkFrameIgnored(frame)
		else
			ClearIgnore(frame)
		end
	end)
	if ok then
		applied[frame] = want
	else
		ns.debug.lastError = "ignore: " .. tostring(err)
	end
end

local function SetNavIgnored(frame, ignore)
	wanted[frame] = ignore and true or false
	if (applied[frame] or false) == wanted[frame] then
		return
	end
	ns:WhenUnrestricted(frame, function()
		ApplyIgnore(frame)
	end)
end
ns.SetNavIgnored = SetNavIgnored

--------------------------------------------------------------------------------
-- Layout of the strip (combat-safe)
--------------------------------------------------------------------------------

local placed = {}  -- index -> { button = , bag = }
local keyringButton
local SafeApplyDockWidth -- below
local EndPeek -- below

-- Column beside the window, or row along its top. Re-anchors the clip region and swaps the tab's
-- art; positions inside the strip follow `horizontal` on their own (StripOffset, SetArtRows).
local function SetOrientation(sideways)
	sideways = sideways and true or false
	if sideways == horizontal then
		return
	end
	horizontal = sideways
	drawer:ClearAllPoints()
	if horizontal then
		-- Grows up from behind the window's top edge, centred over it.
		drawer:SetPoint("BOTTOM", F, "TOP", 0, 0)
	else
		drawer:SetPoint("TOPRIGHT", F, "TOPLEFT", 0, -COLUMN_TOP)
	end
	if tab then
		local name = horizontal and "DockTabH" or "DockTab"
		local art = ns.ART[name]
		tab:SetSize(art.w * S, art.h * S)
		for _, t in ipairs(tab.arts) do
			ns.SetArt(t, name)
		end
	end
end

function ns:LayoutDrawer()
	if not drawer then
		return
	end
	wipe(placed)
	keyringButton = nil
	local gamepad = ns.IsGamepadUI() and GamepadBagBar and GamepadBagBar.GetBagButton
	local placedSet = {}
	local kbmIndex = 0

	local function ButtonFor(bag)
		if gamepad then
			return GamepadBagBar:GetBagButton(bag)
		end
		kbmIndex = kbmIndex + 1
		local b = GetKBMButton(kbmIndex)
		b.bag = bag
		ns.buttonBag[b] = bag
		UpdateKBMButton(b)
		return b
	end

	-- Column or row: the column when it fits beside the window, else along the top.
	local found = {}
	for _, bag in ipairs(WellBags()) do
		local button = ButtonFor(bag)
		if button then
			found[#found + 1] = { button = button, bag = bag }
		end
	end
	dockLength = (TailTop(#found) + TAIL_H) * S
	SetOrientation(dockLength > F:GetHeight() - COLUMN_TOP + COLUMN_SLACK)

	-- Wells.
	local wells = 0
	for _, entry in ipairs(found) do
		local button, bag = entry.button, entry.bag
		do
			wells = wells + 1
			local cy = WELL_CY + UNIT_H * (wells - 1)
			local backing = Backing(wells)
			backing:ClearAllPoints()
			AtSrc(backing, "CENTER", WELL_CX, cy)
			PlaceButton(button, BUTTON_SRC * S, WELL_CX, cy)
			placedSet[button] = true
			placed[#placed + 1] = { button = button, bag = bag }
		end
	end

	-- Keyring, under its plate (the plate art is the button's face).
	if ns.KeyringShown() then
		local button = ButtonFor(KEYRING_CONTAINER)
		if button then
			local cy = TailTop(wells) + PLATE_CY
			PlaceButton(button, (PLATE_Y1 - PLATE_Y0) * S, PLATE_CX, cy)
			placedSet[button] = true
			placed[#placed + 1] = { button = button, bag = KEYRING_CONTAINER }
			keyringButton = button
		end
	end

	dockLength = BuildArt(wells, keyringButton ~= nil)
	SafeApplyDockWidth()
	ns:SetKeyringGlow(false)

	-- Blizzard buttons we did not place (the keyring button while the keyring is locked) are
	-- parked just left of the column, outside the dock's clip region (not drawn, not clickable),
	-- and kept out of controller navigation. They are never hidden: see SetNavIgnored.
	if GamepadBagBar and GamepadBagBar.BagButtonArray then
		local all = {}
		for _, b in ipairs(GamepadBagBar.BagButtonArray) do
			all[#all + 1] = b
		end
		if GamepadBagBar.KeyRingButton then
			all[#all + 1] = GamepadBagBar.KeyRingButton
		end
		for _, b in ipairs(all) do
			if placedSet[b] then
				SetNavIgnored(b, false)
			else
				b:ClearAllPoints()
				b:SetPoint("TOPRIGHT", strip, "TOPLEFT", -40, 0)
				SetNavIgnored(b, true)
			end
		end
	end
	for _, b in ipairs(kbmButtons) do
		if not placedSet[b] then
			b:Hide()
		end
	end
	ns:ApplyBagCountVisibility()
end

-- Light the keyring plate while the keyring button has focus or the mouse.
function ns:SetKeyringGlow(on)
	if keyGlow then
		keyGlow:SetShown(on and keyringButton ~= nil)
	end
end

function ns.IsDockKeyring(button)
	return button ~= nil and button == keyringButton
end

-- The bag ID of a docked bag button, or nil.
function ns.DockBagForButton(button)
	for _, entry in ipairs(placed) do
		if entry.button == button then
			return entry.bag
		end
	end
	return nil
end

function ns:RefreshDrawerText()
	for _, entry in ipairs(placed) do
		if isKBMButton[entry.button] then
			UpdateKBMButton(entry.button)
		end
	end
	ns:ApplyBagCountVisibility()
end

-- "Show capacity on individual bags": vanilla shows the free count on gamepad bag buttons
-- and re-shows it in UpdateItemCount, which is post-hooked below.
function ns:ApplyBagCountVisibility()
	if ns.db.showBagCapacity then
		return
	end
	if GamepadBagBar and GamepadBagBar.BagButtonArray then
		for _, b in ipairs(GamepadBagBar.BagButtonArray) do
			if b.Count then
				b.Count:Hide()
			end
		end
	end
end

--------------------------------------------------------------------------------
-- Open / close with animation
--------------------------------------------------------------------------------

local anim = CreateFrame("Frame")
anim:Hide()
local animFrom, animTo, animElapsed, animDuration, animOpening = 0, 0, 0, 0.18, true

local TAB_X, TAB_Y = -31, 39 -- tab's top-left relative to the column's, source px
local TAB_CLOSED_SHIFT = 8    -- UI units further left while the dock is closed (rests on the border)

local function ApplyDockWidth()
	local w = ns.dockWidth
	local open = w > 0.5
	-- Closed is a zero-width clip region, not a hidden frame (hiding would run Blizzard's
	-- OnHide scripts as addon code). The docked bags leave controller navigation instead.
	if GamepadBagBar then
		SetNavIgnored(GamepadBagBar, not open)
	end
	local frac = math.min(1, w / M.DOCK_W)
	if horizontal then
		strip:SetSize(dockLength, M.DOCK_W)
		drawer:SetSize(dockLength, math.max(w, 0.01))
	else
		strip:SetSize(M.DOCK_W, dockLength)
		drawer:SetSize(math.max(w, 0.01), dockLength)
	end
	strip:SetAlpha(frac ^ 0.5)
	if tab then
		tab:SetShown(DockAllowed()) -- Bagsy's own button
		tab:SetChecked(ns.dockOpen)
		-- Closed: tucked under the window's border. Open: over the column, where the design has it.
		-- Sideways: above the row, as far in from its right end (the left end is by the portrait).
		tab:ClearAllPoints()
		local shift = TAB_CLOSED_SHIFT * (1 - frac)
		if horizontal then
			tab:SetPoint("TOPRIGHT", drawer, "TOPRIGHT", -TAB_Y * S, -TAB_X * S + shift)
		else
			tab:SetPoint("TOPLEFT", drawer, "TOPLEFT", TAB_X * S - shift, -TAB_Y * S)
		end
		-- Beside the window: above the window border (500) and Blizzard's controller focus glow
		-- (505). Along the top: on the dock's own layer, so it tucks behind the title bar the way
		-- the dock does.
		if horizontal and artFrame then
			tab:SetFrameLevel(artFrame:GetFrameLevel() + 1)
		else
			tab:SetFrameLevel(F:GetFrameLevel() + 510)
		end
	end
end

local focusFirstBagWhenSettled = false

local function Settled()
	anim:Hide()
	ns:RefreshNavigation()
	if focusFirstBagWhenSettled then
		focusFirstBagWhenSettled = false
		local first = placed[1] and placed[1].button
		if ns.dockOpen and first then
			ns:FocusButton(first)
		end
	end
end

local reportedDockError = false
function SafeApplyDockWidth()
	local ok, err = pcall(ApplyDockWidth)
	if not ok then
		anim:Hide()
		ns.debug.lastError = "dock: " .. tostring(err)
		if not reportedDockError then
			reportedDockError = true
			DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bagsy:|r dock error: " .. tostring(err))
		end
	end
	return ok
end

anim:SetScript("OnUpdate", function(self, elapsed)
	animElapsed = animElapsed + elapsed
	local t = math.min(animElapsed / animDuration, 1)
	-- Quick and mechanical: ease-out when opening, ease-in when closing, no overshoot.
	local eased = animOpening and (1 - (1 - t) ^ 3) or (t ^ 3)
	ns.dockWidth = animFrom + (animTo - animFrom) * eased
	SafeApplyDockWidth()
	if t >= 1 then
		ns.dockWidth = animTo
		SafeApplyDockWidth()
		Settled()
	end
end)

local function FocusIsInDrawer()
	local current = SmartNavigation and SmartNavigation.GetCurrentButton and SmartNavigation:GetCurrentButton()
	if not current then
		return false
	end
	for _, entry in ipairs(placed) do
		if entry.button == current then
			return true
		end
	end
	return false
end

-- focusFirstBag: once open, move controller focus onto the first docked bag.
function ns:SetDrawerOpen(open, instant, focusFirstBag)
	if not drawer or (open and not DockAllowed()) then
		return
	end
	ns.dockOpen = open and true or false
	focusFirstBagWhenSettled = (open and focusFirstBag) and true or false
	if peek then
		peekGeneration = peekGeneration + 1
		if not open then
			local generation = peekGeneration
			C_Timer.After(PEEK_LINGER, function()
				EndPeek(generation)
			end)
		end
	end
	local target = open and M.DOCK_W or 0

	if not open and ns.IsGamepadUI() and FocusIsInDrawer() then
		ns:FocusButton(ns.firstItemByBag[ns.sectionOrder[1]]) -- never leave focus on a hidden bag
	end

	if instant or not ns.db.animateDrawer or not F:IsVisible() then
		ns.dockWidth = target
		SafeApplyDockWidth()
		Settled()
		return
	end
	animFrom, animTo = ns.dockWidth, target
	animElapsed = 0
	animOpening = open
	animDuration = DURATIONS[ns.db.animSpeed] or DURATIONS[2]
	anim:Show()
end

-- Called when the window opens: the dock is transient and always starts closed.
function ns:ResetDock()
	if not drawer then
		return
	end
	anim:Hide()
	peek = false
	ns.dockOpen = false
	ns.dockWidth = 0
	SafeApplyDockWidth()
end

-- A temporary dock that has closed: fade its tab out, then hide it again. Bagsy's own frames only.
function EndPeek(generation)
	if generation ~= peekGeneration or not peek or ns.dockOpen or not tab then
		return
	end
	local elapsed = 0
	local fader = tab.fader or CreateFrame("Frame", nil, tab)
	tab.fader = fader
	fader:SetScript("OnUpdate", function(self, dt)
		if generation ~= peekGeneration or ns.dockOpen then
			tab:SetAlpha(1) -- opened again meanwhile
			self:SetScript("OnUpdate", nil)
			return
		end
		elapsed = elapsed + dt
		tab:SetAlpha(math.max(0, 1 - elapsed / PEEK_FADE))
		if elapsed >= PEEK_FADE then
			self:SetScript("OnUpdate", nil)
			peek = false
			local onTab = SmartNavigation and SmartNavigation.GetCurrentButton and SmartNavigation:GetCurrentButton() == tab
			SafeApplyDockWidth() -- hides the tab
			tab:SetAlpha(1)
			if onTab then
				ns:FocusButton(ns.firstItemByBag[ns.sectionOrder[1]])
			end
			ns:RefreshNavigation()
		end
	end)
end

-- With the dock hidden: bring it (and its tab) out for a while, and open it.
function ns:PeekDock()
	if not drawer then
		return
	end
	peekGeneration = peekGeneration + 1
	if tab then
		tab:SetAlpha(1)
	end
	peek = true
	SafeApplyDockWidth() -- shows the tab
	ns:RefreshNavigation()
	ns:SetDrawerOpen(true, false, true)
end

function ns.DockHidden()
	return not DockAllowed()
end

function ns:ToggleDrawer()
	if not DockAllowed() then
		ns:PeekDock()
		return
	end
	ns:SetDrawerOpen(not ns.dockOpen)
end

ns:On("SettingsChanged", function(key)
	if key == "showDock" and drawer then
		if not DockAllowed() then
			ns:SetDrawerOpen(false, true)
		end
		SafeApplyDockWidth()
		ns:RefreshNavigation()
	end
end)

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

-- The tab: the backpack tab from the dock design. Drawn at the dock's scale and anchored to the
-- column's left edge, so it sits exactly where the design puts it when the dock is open; closed,
-- it tucks under the window's left border. No OnEnter/OnLeave scripts: controller focus on the tab is
-- handled by the focus watcher in Navigation.lua, never inside Blizzard's selection code.

local function CreateHandle()
	local art = ns.ART.DockTab
	local h = CreateFrame("Button", nil, F)
	h:SetSize(art.w * S, art.h * S)
	h:RegisterForClicks("LeftButtonUp")
	-- Position and frame level follow the dock (ApplyDockWidth).

	local bg = h:CreateTexture(nil, "ARTWORK")
	bg:SetAllPoints()
	ns.SetArt(bg, "DockTab")
	h.arts = { bg } -- swapped for the sideways tab (SetOrientation)

	local hl = h:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	ns.SetArt(hl, "DockTab")
	hl:SetBlendMode("ADD")
	hl:SetAlpha(0.3)
	h.arts[2] = hl

	h.Open = h:CreateTexture(nil, "OVERLAY")
	h.Open:SetAllPoints()
	ns.SetArt(h.Open, "DockTab")
	h.Open:SetBlendMode("ADD")
	h.Open:SetAlpha(0.15)
	h.arts[3] = h.Open

	h.SetChecked = function(self, open)
		self.Open:SetShown(open)
	end

	h:SetScript("OnClick", function()
		PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
		ns:ToggleDrawer()
	end)
	return h
end

function ns:CreateDrawer()
	F = ns.frame

	-- Clip region growing out of the window's left edge.
	drawer = CreateFrame("Frame", nil, F)
	drawer:SetPoint("TOPRIGHT", F, "TOPLEFT", 0, -COLUMN_TOP)
	drawer:SetSize(0.01, 100)
	drawer:SetClipsChildren(true)
	drawer:SetFrameLevel(math.max(F:GetFrameLevel() - 1, 0))

	-- The column, pinned to the clip's left edge so it slides out from under the window.
	strip = CreateFrame("Frame", nil, drawer)
	strip:SetPoint("TOPLEFT", drawer, "TOPLEFT", 0, 0)
	strip:SetWidth(M.DOCK_W)

	-- Blizzard's gamepad bag bar moves into the dock. Reparenting a non-protected Blizzard frame
	-- writes no fields on it; vanilla code finds it through the GamepadBagBar global.
	if GamepadBagBar then
		GamepadBagBar:SetParent(strip)
		GamepadBagBar:ClearAllPoints()
		GamepadBagBar:SetAllPoints(strip)
		GamepadBagBar:SetFrameLevel(strip:GetFrameLevel() + 2)
		if GamepadBagBar.BagButtonArray then
			for _, b in ipairs(GamepadBagBar.BagButtonArray) do
				if b.UpdateItemCount then
					hooksecurefunc(b, "UpdateItemCount", function(button)
						if not ns.db.showBagCapacity and button.Count then
							button.Count:Hide()
						end
					end)
				end
			end
		end
	end

	-- The dock art goes over the bag buttons: they show through the wells, tucked under the rims.
	artFrame = CreateFrame("Frame", nil, strip)
	artFrame:SetAllPoints(strip)
	artFrame:SetFrameLevel(strip:GetFrameLevel() + 20)
	keyGlow = artFrame:CreateTexture(nil, "OVERLAY")
	keyGlow:SetTexture(ns.MEDIA .. "DockTail")
	keyGlow:SetBlendMode("ADD")
	keyGlow:SetAlpha(0.35)
	keyGlow:Hide()

	-- The dock is complete and sized before the tab exists, so a tab problem can't break it.
	ns.dockWidth = ns.dockOpen and M.DOCK_W or 0
	SafeApplyDockWidth()

	local ok, result = pcall(CreateHandle)
	if ok then
		tab = result
		SafeApplyDockWidth() -- positions the tab
		ns.dockTab = tab -- a controller target: A on it opens/closes the dock (focus watcher)
	else
		DEFAULT_CHAT_FRAME:AddMessage("|cffffd100Bagsy:|r bag tab failed: " .. tostring(result))
		ns.debug.lastError = "tab: " .. tostring(result)
	end
end

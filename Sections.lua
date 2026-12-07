-- Bagsy: places the vanilla item buttons into physical-bag sections (or one unified grid)
-- and owns the section headers.
--
-- Between sections is a plain text separator (bag name, used / total, vanilla divider). It is
-- not interactive, so it is never a controller target.

local _, ns = ...
local M = ns.M
local L = ns.L

local headers = {}          -- [bagID] = header frame (addon-owned)
ns.headers = headers
ns.sectionOrder = {}        -- bag IDs that have slots, in physical order
ns.firstItemByBag = {}      -- [bagID] = first visible vanilla item button
ns.buttonBag = setmetatable({}, { __mode = "k" }) -- addon button -> bagID (for LB/RB)

--------------------------------------------------------------------------------
-- Separators: plain text, not interactive (so never a controller target)
--   [icon] Bag Name ......................... 14 / 20
--   ─────────────────────────────────────────────────
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- Header drag: swap two physical bags (mouse)
--   Runs Bagsy's swap (Unequip.lua): the game's own swap of two equipped bags, contents and all;
--   names and assignments move with the bags. Standard bag slots only: the backpack, reagent bag
--   and keyring are neither source nor target.
--------------------------------------------------------------------------------

local dragFrom
local ghost

-- Standard bag slots only (not the backpack, reagent bag or keyring).
local function Movable(bag)
	return ns.IsStandardBagSlot(bag)
end

-- The drop target under the mouse: a section header (returned for its glow) or a docked bag.
-- Returns bag, header.
local function TargetUnderMouse()
	for bag, header in pairs(headers) do
		if bag ~= dragFrom and header:IsShown() and Movable(bag) and header:IsMouseOver() then
			return bag, header
		end
	end
	local foci = GetMouseFoci and GetMouseFoci() or { GetMouseFocus and GetMouseFocus() }
	for _, f in ipairs(foci) do
		local bag = ns.DockBagForButton(f)
		if bag ~= nil and bag ~= dragFrom and Movable(bag) then
			return bag, nil
		end
	end
end

local dragExternal -- a drag Bagsy took over from Blizzard's bag button (ns.BeginBagDrag)

local function GetGhost()
	if ghost then
		return ghost
	end
	ghost = CreateFrame("Frame", nil, UIParent)
	ghost:SetFrameStrata("TOOLTIP")
	ghost:SetSize(200, 20)
	ghost.Icon = ghost:CreateTexture(nil, "ARTWORK")
	ghost.Icon:SetSize(18, 18)
	ghost.Icon:SetPoint("LEFT")
	ghost.Text = ghost:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	ghost.Text:SetPoint("LEFT", ghost.Icon, "RIGHT", 4, 0)
	ghost:SetScript("OnUpdate", function(self)
		local x, y = GetCursorPosition()
		local scale = UIParent:GetEffectiveScale()
		self:ClearAllPoints()
		self:SetPoint("LEFT", UIParent, "BOTTOMLEFT", x / scale + 14, y / scale)
		local _, target = TargetUnderMouse()
		for _, header in pairs(headers) do
			header.DropGlow:SetShown(header == target)
		end
		-- A taken-over drag ends when the button comes up (no OnDragStop: it isn't our drag).
		if dragExternal and not IsMouseButtonDown("LeftButton") then
			ns.HeaderDragStop()
		end
	end)
	ghost:Hide()
	return ghost
end

local function InCombat()
	if InCombatLockdown() or ns:IsRestricted() then
		-- The game blocks addon bag moves (PutItemInBag) in combat.
		UIErrorsFrame:AddMessage(L.REORDER_COMBAT, ns.COLORS.warning:GetRGB())
		return true
	end
	return false
end

local function ShowGhost(bag)
	local g = GetGhost()
	g.Icon:SetTexture(ns.GetBagIcon(bag) or [[Interface\PaperDoll\UI-PaperDoll-Slot-Bag]])
	local name = ns.GetBagDisplayName(bag)
	g.Text:SetText(name ~= "" and name or (C_Container.GetBagName(bag) or ""))
	g:Show()
end

function ns.HeaderDragStart(header)
	if not Movable(header.bag) or CursorHasItem() or InCombat() then
		return
	end
	dragFrom, dragExternal = header.bag, false
	ShowGhost(header.bag)
end

-- A full bag picked up by dragging Blizzard's (or Bagsy's mouse-UI) bag button: the game would
-- refuse to put it anywhere, so Unequip.lua puts it straight back and hands the drag over here.
-- Dropped on another standard bag: swap. Dropped anywhere else: Empty & Unequip.
function ns.BeginBagDrag(bag)
	dragFrom, dragExternal = bag, true
	ShowGhost(bag)
end

function ns.HeaderDragStop()
	if dragFrom == nil then
		return
	end
	local targetBag = TargetUnderMouse()
	local from, external = dragFrom, dragExternal
	dragFrom, dragExternal = nil, nil
	if ghost then
		ghost:Hide()
	end
	for _, header in pairs(headers) do
		header.DropGlow:Hide()
	end
	if targetBag == nil then
		if external and not InCombat() then
			ns:EmptyAndUnequip(from) -- dragged off: unequip, as with an empty bag
		end
		return
	end
	if InCombat() then
		return
	end
	-- The game swaps equipped bags itself, full or not (Unequip.lua carries names/settings).
	ns:SwapBags(from, targetBag)
end

-- Drop marker: a gold bar along the top of the header a dragged bag will swap with. Two halves,
-- each a horizontal gradient, so it fades out at both ends; a soft additive glow behind it, and a
-- gentle pulse. Same frame-level as the header, drawn on its OVERLAY layer.
local GOLD = CreateColor(1, 0.82, 0.3, 1)
local GOLD_CLEAR = CreateColor(1, 0.82, 0.3, 0)
local GLOW = CreateColor(1, 0.7, 0.2, 0.45)
local GLOW_CLEAR = CreateColor(1, 0.7, 0.2, 0)

local function GradientHalf(parent, layer, height, leftColor, rightColor)
	local t = parent:CreateTexture(nil, layer)
	t:SetColorTexture(1, 1, 1, 1)
	t:SetHeight(height)
	t:SetGradient("HORIZONTAL", leftColor, rightColor)
	return t
end

local function CreateDropBar(header)
	local bar = CreateFrame("Frame", nil, header)
	bar:SetPoint("LEFT", header, "TOPLEFT", 0, 1)
	bar:SetPoint("RIGHT", header, "TOPRIGHT", 0, 1)
	bar:SetHeight(10)

	local glowL = GradientHalf(bar, "ARTWORK", 10, GLOW_CLEAR, GLOW)
	glowL:SetPoint("LEFT")
	glowL:SetPoint("RIGHT", bar, "CENTER")
	glowL:SetBlendMode("ADD")
	local glowR = GradientHalf(bar, "ARTWORK", 10, GLOW, GLOW_CLEAR)
	glowR:SetPoint("LEFT", bar, "CENTER")
	glowR:SetPoint("RIGHT")
	glowR:SetBlendMode("ADD")

	local lineL = GradientHalf(bar, "OVERLAY", 2, GOLD_CLEAR, GOLD)
	lineL:SetPoint("LEFT")
	lineL:SetPoint("RIGHT", bar, "CENTER")
	local lineR = GradientHalf(bar, "OVERLAY", 2, GOLD, GOLD_CLEAR)
	lineR:SetPoint("LEFT", bar, "CENTER")
	lineR:SetPoint("RIGHT")

	local pulse = bar:CreateAnimationGroup()
	pulse:SetLooping("BOUNCE")
	local fade = pulse:CreateAnimation("Alpha")
	fade:SetFromAlpha(1)
	fade:SetToAlpha(0.55)
	fade:SetDuration(0.6)
	fade:SetSmoothing("IN_OUT")
	bar:SetScript("OnShow", function()
		pulse:Play()
	end)
	bar:SetScript("OnHide", function()
		pulse:Stop()
	end)
	bar:Hide()
	return bar
end

local headerOf = setmetatable({}, { __mode = "k" })

-- The bag of a section header, or nil for anything else (used by the focus watcher).
function ns.HeaderBag(button)
	return button and headerOf[button]
end

local function CreateHeader(bag)
	local header = CreateFrame("Button", nil, ns.content) -- a controller stop: A or Y opens its bag options
	header:SetSize(M.GRID_W, M.HEADER_H)
	header.bag = bag

	-- Controller: the bag uses Blizzard's grid navigation, which sorts buttons into columns by
	-- their exact centre. A full-width header would sit between columns 5 and 6, out of reach of
	-- up/down. So the header reports its position (a custom cursor anchor, one of SmartNavigation's
	-- own settings) as a slot-sized spot over the first column: it joins column 1, right above its
	-- bag's first row, and the cursor sits on the header's bag icon. Headers are anchored 2 px left
	-- of the grid (see LayoutSections), hence x = 2 here, which lines it up with the items.
	header.NavAnchor = header:CreateTexture(nil, "BACKGROUND")
	header.NavAnchor:SetSize(M.SLOT, M.HEADER_H)
	header.NavAnchor:SetPoint("TOPLEFT", header, "TOPLEFT", 2, 0)
	ns:WhenUnrestricted(header, function()
		if SmartNavigation_SetCustomCursorAnchorPointForFrame and CreateAnchor then
			SmartNavigation_SetCustomCursorAnchorPointForFrame(header, CreateAnchor("CENTER", header.NavAnchor, "CENTER", 0, 0))
		end
	end)

	-- The physical bag's real icon (never baked art).
	header.Icon = header:CreateTexture(nil, "ARTWORK")
	header.Icon:SetSize(16, 16)
	header.Icon:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 2, 4)

	header.Name = header:CreateFontString(nil, "OVERLAY", "GameFontNormal")
	header.Name:SetPoint("LEFT", header.Icon, "RIGHT", 5, 0)
	header.Name:SetJustifyH("LEFT")
	header.Name:SetWordWrap(false)

	header.Count = header:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	header.Count:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", -2, 6)
	header.Name:SetPoint("RIGHT", header.Count, "LEFT", -8, 0)

	header.Divider = header:CreateTexture(nil, "ARTWORK")
	header.Divider:SetAtlas("Options_HorizontalDivider", true)
	header.Divider:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", -2, 0)
	header.Divider:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 2, 0)

	-- Mouse: drag a header onto another to swap the two physical bags (see HeaderDrag below).
	-- Headers stay out of controller navigation.
	header.DropGlow = CreateDropBar(header)
	header:EnableMouse(true)
	header:RegisterForDrag("LeftButton")
	header:SetScript("OnDragStart", ns.HeaderDragStart)
	header:SetScript("OnDragStop", ns.HeaderDragStop)
	-- Right-click (mouse UI): Rename / Empty & Unequip. Not with the controller UI, where a menu
	-- opened from addon code is blocked; the Bagsy panel has both actions there.
	header:SetScript("OnMouseUp", function(self, button)
		if button == "RightButton" and not ns:ShowBagMenu(self, self.bag) then
			ns:ShowBagOptions(self.bag, self) -- controller UI: Bagsy's options window
		end
	end)

	headers[bag] = header
	headerOf[header] = bag
	return header
end

local function UpdateHeaderText(header)
	local bag = header.bag
	local collapsed = ns.IsCollapsed(bag) -- only Blizzard's own X-collapse on a docked bag
	local icon = ns.GetBagIcon(bag)
	header.Icon:SetTexture(icon or [[Interface\PaperDoll\UI-PaperDoll-Slot-Bag]])
	header.Icon:SetDesaturated(collapsed)
	header.Icon:SetShown(ns.db.showHeaderNames)
	header.Name:SetText(ns.db.showHeaderNames and ns.GetBagDisplayName(bag) or "")
	local nameColor = collapsed and ns.COLORS.disabled or ns.COLORS.section
	header.Name:SetTextColor(nameColor:GetRGB())

	if ns.db.showHeaderCapacity then
		local total, free = ns.GetBagCounts(bag)
		header.Count:SetText(L.USED_TOTAL:format(total - free, total))
		local color = collapsed and ns.COLORS.disabled
			or ((free == 0 and total > 0) and ns.COLORS.critical or ns.COLORS.subtle)
		header.Count:SetTextColor(color:GetRGB())
		header.Count:Show()
	else
		header.Count:Hide()
	end
end

function ns:RefreshSectionText()
	for _, header in pairs(headers) do
		if header:IsShown() then
			UpdateHeaderText(header)
		end
	end
end

--------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------

local function CollectButtons()
	local byBag, bags = {}, {}
	for _, button in ns.frame:EnumerateValidItems() do
		local bag = button:GetBagID()
		if not byBag[bag] then
			byBag[bag] = {}
			bags[#bags + 1] = bag
		end
		table.insert(byBag[bag], button)
	end
	table.sort(bags, function(a, b)
		return ns.BagSortKey(a) < ns.BagSortKey(b)
	end)
	for _, list in pairs(byBag) do
		table.sort(list, function(a, b)
			return a:GetID() < b:GetID()
		end)
	end
	return bags, byBag
end

-- Slots of a vanilla-collapsed bag are made invisible, unclickable and skipped by the controller,
-- never hidden: a Hide/Show from addon code runs Blizzard's OnHide/OnShow as addon code, which
-- spreads taint into the controller bindings.
local parked = setmetatable({}, { __mode = "k" })
local function SetParked(button, park)
	park = park and true or false
	if (parked[button] or false) == park then
		return
	end
	parked[button] = park or nil
	button:SetAlpha(park and 0 or 1)
	button:EnableMouse(not park)
	ns.SetNavIgnored(button, park)
end

local function PlaceGrid(buttons, content, startIndex, top)
	local col, row
	for i, button in ipairs(buttons) do
		local index = startIndex + i - 1
		col = (index - 1) % M.COLS
		row = math.floor((index - 1) / M.COLS)
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", content, "TOPLEFT", col * M.STEP, -(top + row * M.STEP))
		SetParked(button, false)
	end
end

local function ParkAll(buttons, content)
	for _, button in ipairs(buttons) do
		button:ClearAllPoints()
		button:SetPoint("TOPLEFT", content, "TOPLEFT", 0, 0)
		SetParked(button, true)
	end
end

-- Returns content height. Combat-safe: only anchors and shows/hides non-protected regions.
function ns:LayoutSections(content)
	local bags, byBag = CollectButtons()
	local separate = ns.db.layout == "separate"
	wipe(ns.sectionOrder)
	wipe(ns.firstItemByBag)

	local used = {}
	local y = 0
	local unifiedIndex = 1

	for _, bag in ipairs(bags) do
		local buttons = byBag[bag]
		local lockedKeyring = ns.IsKeyring(bag) and not ns.KeyringShown()
		if lockedKeyring then
			-- Slots vanilla made for a keyring this character hasn't unlocked: no section at all.
			ParkAll(buttons, content)
		else
			local collapsed = ns.IsCollapsed(bag)
			ns.sectionOrder[#ns.sectionOrder + 1] = bag

			if separate then
				local header = headers[bag] or CreateHeader(bag)
				used[bag] = true
				header:ClearAllPoints()
				header:SetPoint("TOPLEFT", content, "TOPLEFT", -2, -y)
				header:Show()
				UpdateHeaderText(header)
				y = y + M.HEADER_H + M.HEADER_GAP

				if collapsed then
					ParkAll(buttons, content)
					y = y + M.COLLAPSED_GAP - M.HEADER_GAP
				else
					PlaceGrid(buttons, content, 1, y)
					ns.firstItemByBag[bag] = buttons[1]
					local rows = math.ceil(#buttons / M.COLS)
					y = y + rows * M.STEP - M.GAP + M.SECTION_GAP
				end
			else
				if collapsed then -- vanilla gamepad collapse only
					ParkAll(buttons, content)
				else
					PlaceGrid(buttons, content, unifiedIndex, 0)
					ns.firstItemByBag[bag] = buttons[1]
					unifiedIndex = unifiedIndex + #buttons
				end
			end
		end
	end

	for bag, header in pairs(headers) do
		if not used[bag] then
			header:Hide()
		end
	end

	if separate then
		return math.max(y - M.SECTION_GAP, 0)
	end
	local rows = math.ceil((unifiedIndex - 1) / M.COLS)
	return math.max(rows * M.STEP - M.GAP, 0)
end


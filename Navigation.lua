-- Bagsy: controller navigation on top of Blizzard's SmartNavigation.
--
-- Bagsy never adds bindings to the game's controller binding stack. Doing that (v0.1.0)
-- put an addon-owned set into the shared stack. Blizzard later rebinds every key by walking that
-- stack, so the D-pad bindings were re-registered from tainted code, and SmartNavigation's
-- Navigate() refuses tainted input. Result: the D-pad stopped moving the selection.
--
-- All input therefore stays Blizzard's: D-pad, A, B, the footer item actions, View for search,
-- and the vanilla LB/RB, which jumps to the previous/next physical bag's drawer button.
-- Bagsy only reacts afterwards, from a focus watcher (an OnUpdate that runs while the bag is
-- open) and SmartNavigation's public setters:
--   * when vanilla LB/RB lands on a docked bag, focus moves on to that bag's first slot, so
--     LB/RB walks bag sections (a D-pad move into the open dock still stops on the bag)
--   * focusing a drawer bag or a section lights its slots with the vanilla BagIndicator
--   * the frame uses directional navigation because the sectioned layout is not a strict grid

local _, ns = ...

local F
ns.focused = false
local highlightedBag = nil
local lastBag = nil
local lastCategory = nil -- By type: the category the cursor was last in

local function CanUseSmartNav()
	return SmartNavigation ~= nil and ns.IsGamepadUI()
end

-- Move controller focus to a button inside the bag frame (wrapped Blizzard setter, out of combat).
function ns:FocusButton(button)
	if not (button and CanUseSmartNav()) then
		return
	end
	ns:WhenUnrestricted("focus", function()
		if F:IsShown() and button:IsVisible() then
			SmartNavigation:SetTargetButtonForFrame(F, button)
		end
	end)
end

local function ClearSectionHighlight()
	if highlightedBag ~= nil then
		F:SetItemsMatchingBagHighlighted(highlightedBag, false)
		highlightedBag = nil
	end
end

local function FirstSlot(bag)
	local first = ns.firstItemByBag[bag]
	if first and first:IsVisible() then
		return first
	end
	return nil
end

--------------------------------------------------------------------------------
-- LB / RB: follow vanilla's bag jump into the matching section
--------------------------------------------------------------------------------

-- Vanilla LB/RB (or vanilla's opening target) focused `bag`'s docked button. Send focus to that
-- bag's first slot instead, skipping empty or collapsed sections in the direction of travel.
-- `shoulder` is -1 (LB), 1 (RB) or nil (direction inferred from the previous bag).
local function RedirectToSection(bag, shoulder)
	if not F:IsShown() then
		return
	end
	if not ns.db.shoulderSections or ns:IsRestricted() then
		-- Can't move focus now (or the user prefers vanilla): make sure the focused bag is visible.
		if not ns.dockOpen then
			ns:SetDrawerOpen(true, true)
		end
		return
	end

	local order = ns.sectionOrder
	local count = #order
	if count == 0 then
		return
	end

	-- By type: sections are categories. Step to the next (or previous) one that has slots showing.
	if ns.db.layout == "type" then
		local direction = shoulder or 1
		local index = tIndexOf(order, lastCategory) or ((direction > 0) and 0 or (count + 1))
		for _ = 1, count do
			index = index + direction
			if index > count then
				index = 1
			elseif index < 1 then
				index = count
			end
			local target = FirstSlot(order[index])
			if target then
				SmartNavigation:SetTargetButtonForFrame(F, target)
				ClearSectionHighlight()
				lastCategory = order[index]
				return
			end
		end
		return
	end

	local direction = shoulder or 1
	if shoulder == nil and lastBag ~= nil then
		local delta = bag - lastBag -- vanilla steps in raw bag-ID order
		direction = (delta < 0) and -1 or 1
		if math.abs(delta) > 1 and lastBag ~= bag then
			direction = -direction -- vanilla wrapped around the ends
		end
	end

	-- Start at this bag's section, or just before where it would be.
	local index = tIndexOf(order, bag)
	if not index then
		index = (direction > 0) and 0 or (count + 1)
		for i, b in ipairs(order) do
			if ns.BagSortKey(b) > ns.BagSortKey(bag) then
				index = (direction > 0) and (i - 1) or i
				break
			end
		end
		index = index + direction
	end

	for _ = 1, count do
		if index > count then
			index = 1
		elseif index < 1 then
			index = count
		end
		local target = FirstSlot(order[index])
		if target then
			SmartNavigation:SetTargetButtonForFrame(F, target)
			ClearSectionHighlight()
			F:SetItemsMatchingBagHighlighted(order[index], true)
			highlightedBag = order[index]
			lastBag = order[index]
			return
		end
		index = index + direction
	end
end

--------------------------------------------------------------------------------
-- Window shown
--------------------------------------------------------------------------------

function ns:OnWindowShown()
	if not CanUseSmartNav() then
		return
	end
	lastBag = nil
	-- Vanilla turns on strict grid navigation when the panel registers. Headers and the drawer
	-- strip are not a strict grid, so switch this frame to SmartNavigation's directional mode.
	-- Runs a frame later, after vanilla's own deferred RefreshButtonGroups.
	RunNextFrame(function()
		ns:WhenUnrestricted("directionalNav", function()
			if not F:IsShown() then
				return
			end
			SmartNavigation:SetUseGridNavigation(F, false)
			SmartNavigation:RefreshButtonGroups(F)
			-- Vanilla targets the backpack's bag button; with the dock closed, start on the first
			-- slot instead.
			local current = SmartNavigation:GetCurrentButton()
			if not ns.dockOpen and (current == nil or not current:IsVisible() or ns.DockBagForButton(current) ~= nil) then
				local first = ns.sectionOrder[1] and FirstSlot(ns.sectionOrder[1])
				if first then
					SmartNavigation:SetTargetButtonForFrame(F, first)
				end
			end
		end)
	end)
end

--------------------------------------------------------------------------------
-- Init
--------------------------------------------------------------------------------

function ns:InitNavigation()
	F = ns.frame

	if F.FocusGamepad then
		hooksecurefunc(F, "FocusGamepad", function()
			ns.focused = true
		end)
	end
	if F.UnfocusGamepad then
		hooksecurefunc(F, "UnfocusGamepad", function()
			ns.focused = false
			ClearSectionHighlight()
		end)
	end

	-- Focus watcher. Runs only while the bag window is visible (it is a child of it) and only
	-- looks at where SmartNavigation's cursor is. Reacting here, instead of in OnEnter hooks,
	-- keeps every Bagsy reaction outside Blizzard's own selection code.
	local watcher = CreateFrame("Frame", nil, F)
	local lastCurrent, lastSeen = nil, nil

	-- A on Bagsy's own buttons (the settings cog and the dock tab). Blizzard's footer owns the A
	-- binding inside the bag and does nothing on these buttons, so Bagsy reads the button state
	-- itself: an A press that starts while the cursor is on the button. Holding A while the
	-- cursor arrives does nothing until it is released and pressed again.
	-- Section headers take A or Y: they open that bag's options (BagOptions.lua).
	local A_KEY = GAMEPAD_FACE_BOTTOM or "PAD1"
	local Y_KEY = GAMEPAD_FACE_TOP or "PAD4"
	local aWasDown, aArmed = false, false
	local function CheckAPress(current)
		local category = current ~= nil and ns.HeaderCategory(current)
		local header = current ~= nil and (ns.HeaderBag(current) ~= nil or category ~= nil)
		local aDown = (IsKeyDown(A_KEY) or (header and IsKeyDown(Y_KEY))) and true or false
		local own = current ~= nil and (current == ns.settingsButton or current == ns.dockTab or header)
		if not own or not aDown then
			aArmed = own -- armed once A is up while on the button
		elseif aArmed and not aWasDown then
			aArmed = false
			if category and IsKeyDown(Y_KEY) and ns.BankOpen and ns.BankOpen() then
				PlaySound(SOUNDKIT.IG_MAINMENU_OPTION)
				ns:ShowCategoryMenu(category, current) -- Fold, Deposit this category (Bank.lua)
			elseif category then
				PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
				ns:ToggleCategory(category) -- a category folds away; it has no bag menu
			elseif header then
				PlaySound(SOUNDKIT.IG_MAINMENU_OPTION)
				ns:ShowBagOptions(ns.HeaderBag(current), current)
			elseif current == ns.settingsButton then
				PlaySound(SOUNDKIT.IG_MAINMENU_OPTION)
				ns:ShowQuickMenu(current)
			else
				PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
				ns:SetDrawerOpen(not ns.dockOpen, false, true) -- opening moves focus to the first bag
			end
		end
		aWasDown = aDown
	end
	local ltWasDown, rtWasDown, rtReturn = false, false, nil
	-- X at the bank (Bank.lua). On a bag item the game's own X deposits the stack (it right-clicks);
	-- Bagsy adds the rest: X on bank items, headers and the bank's bag slots, and holds (HOLD
	-- seconds) for all of it. The target is taken when X goes down.
	local X_KEY = GAMEPAD_FACE_LEFT or "PAD3"
	local HOLD = 0.5
	-- The game's X on a bag item fires as X goes down, often before Bagsy looks, and empties the
	-- slot; so what is under the cursor is remembered every frame, and X uses the last frame's.
	local xWasDown, xTarget, xStart, xHeld = false, nil, 0, false
	local seen = { button = nil } -- the cursor's button and what BankTarget said for it, last frame
	local function CheckX(current)
		local down = IsKeyDown(X_KEY) and true or false
		if down and not xWasDown then
			xTarget = nil
			if ns.db.bankTrigger and ns.BankTarget then
				local t = { ns.BankTarget(current) }
				if not t[1] and seen.button == current then
					t = seen.target -- emptied by the game's X this very frame
				end
				if t and t[1] then
					xTarget, xStart, xHeld = { button = current, target = t }, GetTime(), false
				end
			end
		elseif xTarget then
			if down and not xHeld and GetTime() - xStart >= HOLD then
				xHeld = true
				PlaySound(SOUNDKIT.IG_BACKPACK_COIN_SELECT or SOUNDKIT.U_CHAT_SCROLL_BUTTON)
				ns:BankAction(xTarget.button, true, xTarget.target)
			elseif not down then
				if not xHeld and ns.BankTapIsOurs(xTarget.target[1]) then
					PlaySound(SOUNDKIT.IG_BACKPACK_COIN_SELECT or SOUNDKIT.U_CHAT_SCROLL_BUTTON)
					ns:BankAction(xTarget.button, false, xTarget.target)
				end
				xTarget = nil
			end
		end
		xWasDown = down
		if not down then
			seen.button = current
			seen.target = ns.BankTarget and current and { ns.BankTarget(current) } or nil
		end
	end
	-- The triggers are Bagsy's only while the bags are the one window open: with another (the
	-- bank, the character sheet) the game uses them to switch between windows.
	local function TriggersFree()
		local manager = GamepadMode and GamepadMode.FrameControlsManager
		local count = manager and manager.GetShownFrameCount and manager:GetShownFrameCount()
		return not count or count <= 1
	end
	local function Watch()
		local now = GetTime()
		if not lastSeen or now - lastSeen > 0.25 then
			-- The window was just (re)opened: fresh state, dock closed, directional navigation.
			lastCurrent, lastBag, highlightedBag = nil, nil, nil
			rtReturn = nil
			ns:ResetDock()        -- Drawer.lua
			ns:OnWindowShown()    -- returns early without the gamepad UI
		end
		lastSeen = now
		if not CanUseSmartNav() then
			return
		end

		local current = SmartNavigation:GetCurrentButton()
		if current ~= lastCurrent then
			aArmed = false -- a new button must see A released first
		end
		CheckAPress(current)
		-- LT: open or close the bag dock (Blizzard leaves the triggers free in the bag window);
		-- opening puts the cursor on the first docked bag. With the dock switched off, it brings
		-- it out for a while (Drawer.lua).
		CheckX(current)
		local lt = IsKeyDown("PADLTRIGGER") and true or false
		local triggersFree = TriggersFree()
		if lt and not ltWasDown and ns.db.triggerDock and triggersFree then
			PlaySound(SOUNDKIT.IG_CHARACTER_INFO_TAB)
			if ns.DockHidden() then
				ns:PeekDock()
			else
				ns:SetDrawerOpen(not ns.dockOpen, false, true)
			end
		end
		ltWasDown = lt
		-- RT: with the bank open and the cursor on an item, a bag header or a category header,
		-- send it to the other side (Bank.lua). Otherwise jump to the settings cog in the title
		-- bar; RT again goes back to where you were.
		local rt = IsKeyDown("PADRTRIGGER") and true or false
		if rt and not rtWasDown and ns.db.triggerTop and ns.settingsButton and triggersFree then
			PlaySound(SOUNDKIT.U_CHAT_SCROLL_BUTTON)
			if current == ns.settingsButton then
				if rtReturn and rtReturn ~= ns.settingsButton and rtReturn:IsVisible() then
					ns:FocusButton(rtReturn)
				end
				rtReturn = nil
			else
				rtReturn = current
				ns:FocusButton(ns.settingsButton)
			end
		end
		rtWasDown = rt
		if current == lastCurrent then
			return
		end
		lastCurrent = current
		-- A stack tucked under a unified slot (Sections.lua): move on to the slot itself.
		local under = ns.TuckedUnder(current)
		if under then
			ns:FocusButton(under)
			return
		end
		ns:SetKeyringGlow(ns.IsDockKeyring(current)) -- the keyring button sits under its plate
		-- A bag's items glow only while the cursor is on its header or docked bag (set again below).
		ClearSectionHighlight()
		if not current then
			return
		end

		-- Bagsy's own buttons act on A (CheckAPress), never on arrival.
		if current == ns.dockTab or current == ns.settingsButton then
			return
		end

		-- A category header (By type): remember it for LB / RB, close the dock.
		local headerCategory = ns.HeaderCategory(current)
		if headerCategory then
			ClearSectionHighlight()
			lastCategory = headerCategory
			if ns.dockOpen then
				ns:SetDrawerOpen(false)
			end
			return
		end

		-- A section header: light up that bag's items (vanilla BagIndicator glow), close the dock.
		local headerBag = ns.HeaderBag(current)
		if headerBag ~= nil then
			ClearSectionHighlight()
			F:SetItemsMatchingBagHighlighted(headerBag, true)
			highlightedBag = headerBag
			lastBag = headerBag
			if ns.dockOpen then
				ns:SetDrawerOpen(false)
			end
			return
		end

		-- A docked bag. LB/RB (vanilla's bag jump) or vanilla's opening target land here; send
		-- those on to the bag's first slot. A D-pad move into the open dock stays on the bag.
		local dockBag = ns.DockBagForButton(current)
		if dockBag ~= nil then
			local shoulder = nil
			if IsKeyDown(GAMEPAD_SHOULDER_LEFT) then
				shoulder = -1
			elseif IsKeyDown(GAMEPAD_SHOULDER_RIGHT) then
				shoulder = 1
			end
			-- Closed dock: the bag isn't really on screen.
			if shoulder or not ns.dockOpen or not current:IsVisible() then
				RedirectToSection(dockBag, shoulder)
				return
			end
			ClearSectionHighlight()
			F:SetItemsMatchingBagHighlighted(dockBag, true) -- vanilla BagIndicator glow
			highlightedBag = dockBag
			lastBag = dockBag
			return
		end

		-- Headers' cursor spot follows the item's column (Sections.lua).
		local col = ns.ButtonColumn(current) -- nil off the grid (the bank's items): leave them be
		if col then
			ns.AlignHeadersToColumn(col)
		end
		-- An item: remember its bag (and category), and let the transient dock slide shut.
		lastCategory = ns.buttonCategory[current] or lastCategory
		if current.GetBagID then
			local ok, bag = pcall(current.GetBagID, current)
			if ok then
				lastBag = bag
			end
			if ns.dockOpen then
				ns:SetDrawerOpen(false)
			end
		end
	end

	-- One error must not repeat every frame: report it once and keep going.
	local reported = false
	watcher:SetScript("OnUpdate", function()
		local ok, err = pcall(Watch)
		if not ok then
			ns.debug.lastError = "watcher: " .. tostring(err)
			if not reported then
				reported = true
				ns.Print("controller watcher error: " .. tostring(err))
			end
		end
	end)

	ns:On("CombatEnd", function()
		if F:IsShown() then
			ns:OnWindowShown()
		end
	end)
end

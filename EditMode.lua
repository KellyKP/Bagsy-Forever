-- Bagsy: its on-screen elements in the game's Edit Mode.
--
-- Every element Bagsy puts on screen (the ammo counter, the class reagent bar, the inventory
-- map, and any added later) registers here with ns.Editable. In Edit Mode it shows up like the
-- game's own elements: drag it to move it, click it for its settings. Each one gets:
--   Show   the same switch as in /bagsy (kept in step both ways)
--   Scale  50% to 200%
-- plus the element's own appearance settings. While Edit Mode is open, an element that's
-- switched off still shows, faded, so it can be placed and switched back on. (One that can't
-- apply to this character, like the reagent bar for a Warrior, stays hidden.)
--
-- Positions are kept per Edit Mode layout, for each character (ns.cdb.layoutPos[layout][key]);
-- a layout with no spot of its own uses the spot from before Edit Mode support (ns.cdb[key ..
-- "Pos"]), then the element's default. Shift-drag outside Edit Mode still works and saves to the
-- active layout. Scale and appearance are settings like any other (ns.db), the same on every
-- layout.
--
-- The Edit Mode side is LibEditMode (Libs\LibEditMode, by p3lim, embedded unmodified in its
-- namespaced form). It only post-hooks the game's Edit Mode, and does nothing in combat.

local _, ns = ...
local L = ns.L

L.EDIT_SHOW = "Show"
L.EDIT_SCALE = "Scale"

local LEM = ns.LibEditMode
local elements = {} -- frame -> spec
local editing = false

local function Layout()
	return LEM and LEM.GetActiveLayoutName and LEM:GetActiveLayoutName() or "_"
end

function ns.IsEditing()
	return editing
end

-- The saved spot for this layout: { point, relativePoint, x, y }.
local function Spot(spec)
	local per = ns.cdb and ns.cdb.layoutPos and ns.cdb.layoutPos[Layout()]
	local p = per and per[spec.key]
	if p then
		return p
	end
	p = ns.cdb and ns.cdb[spec.key .. "Pos"]
	if p then
		return p
	end
	local d = spec.default
	return { d.point, d.point, d.x, d.y }
end

local function SaveSpot(spec, point, relativePoint, x, y)
	ns.cdb.layoutPos = ns.cdb.layoutPos or {}
	local layout = Layout()
	ns.cdb.layoutPos[layout] = ns.cdb.layoutPos[layout] or {}
	ns.cdb.layoutPos[layout][spec.key] = { point, relativePoint or point, x, y }
end

local function Scale(spec)
	return ns.db and ns.db[spec.key .. "Scale"] or 1
end

-- Scale and place an element.
function ns.EditApply(frame)
	local spec = elements[frame]
	if not spec then
		return
	end
	frame:SetScale(Scale(spec))
	local p = Spot(spec)
	frame:ClearAllPoints()
	frame:SetPoint(p[1], UIParent, p[2], p[3], p[4])
end

-- Shift-drag outside Edit Mode (the elements' own drag scripts call these).
function ns.EditDragStart(frame)
	if IsShiftKeyDown() and not InCombatLockdown() then
		frame:SetMovable(true)
		frame:StartMoving()
		frame.bagsyMoving = true
	end
end

function ns.EditDragStop(frame)
	if not frame.bagsyMoving then
		return
	end
	frame.bagsyMoving = nil
	frame:StopMovingOrSizing()
	frame:SetUserPlaced(false) -- Bagsy keeps the spot itself
	local spec = elements[frame]
	if spec then
		local point, _, relativePoint, x, y = frame:GetPoint(1)
		SaveSpot(spec, point, relativePoint, x, y)
	end
end

-- Move an element back to its default spot (this layout, and the old saved spot).
function ns.EditReset(frame)
	local spec = elements[frame]
	if not spec then
		return
	end
	if ns.cdb.layoutPos and ns.cdb.layoutPos[Layout()] then
		ns.cdb.layoutPos[Layout()][spec.key] = nil
	end
	ns.cdb[spec.key .. "Pos"] = nil
	ns.EditApply(frame)
end

-- Whether an element shows: switched on and wanted, or in Edit Mode (faded when switched off).
-- spec.applies(): can it be shown for this character at all.
function ns.EditShown(frame, wanted)
	local spec = elements[frame]
	if wanted then
		frame:SetAlpha(1)
		return true
	end
	if editing and spec and (not spec.applies or spec.applies()) then
		frame:SetAlpha(0.45)
		return true
	end
	frame:SetAlpha(1)
	return false
end

local function Refresh(spec)
	if spec.refresh then
		spec.refresh()
	end
end

local function SetSetting(key, value)
	ns.db[key] = value
	ns:Fire("SettingsChanged", key)
end

-- Register an element.
-- spec: key (saved-variable prefix: key.."Pos", key.."Scale"), name (shown in Edit Mode),
--   default { point, x, y }, showKey (the /bagsy switch), applies (optional function),
--   refresh (re-draw the element), settings (optional extra LibEditMode settings).
function ns.Editable(frame, spec)
	elements[frame] = spec
	frame.editModeName = spec.name
	ns.EditApply(frame)
	if not LEM then
		return
	end
	LEM:AddFrame(frame, function(_, _, point, x, y)
		SaveSpot(spec, point, point, x, y)
	end, { point = spec.default.point, x = spec.default.x, y = spec.default.y }, spec.name)
	local settings = {
		{
			kind = LEM.SettingType.Checkbox,
			name = L.EDIT_SHOW,
			default = true,
			get = function()
				return ns.db[spec.showKey] and true or false
			end,
			set = function(_, value)
				SetSetting(spec.showKey, value and true or false)
			end,
		},
		{
			kind = LEM.SettingType.Slider,
			name = L.EDIT_SCALE,
			default = 100,
			minValue = 50,
			maxValue = 200,
			valueStep = 5,
			formatter = function(v)
				return math.floor(v + 0.5) .. "%"
			end,
			get = function()
				return math.floor(Scale(spec) * 100 + 0.5)
			end,
			set = function(_, value)
				-- Keep the element where it is on screen: offsets are in its own (scaled) units.
				local old, new = Scale(spec), value / 100
				if old ~= new then
					local p = Spot(spec)
					SaveSpot(spec, p[1], p[2], p[3] * old / new, p[4] * old / new)
					ns.db[spec.key .. "Scale"] = new
					ns.EditApply(frame)
					Refresh(spec)
				end
			end,
		},
	}
	for _, s in ipairs(spec.settings or {}) do
		settings[#settings + 1] = s
	end
	LEM:AddFrameSettings(frame, settings)
	-- Changes made in /bagsy show in an open Edit Mode panel.
	ns:On("SettingsChanged", function()
		if editing then
			LEM:RefreshFrameSettings(frame)
		end
	end)
end

-- A dropdown or checkbox setting bound to ns.db[key], for an element's own settings.
function ns.EditSetting(kind, key, name, extra)
	local s = {
		kind = LEM and LEM.SettingType[kind],
		name = name,
		default = ns.DEFAULTS and ns.DEFAULTS[key],
		get = function()
			return ns.db[key]
		end,
		set = function(_, value)
			SetSetting(key, value)
		end,
	}
	for k, v in pairs(extra or {}) do
		s[k] = v
	end
	return s
end

local function RefreshAll()
	for frame, spec in pairs(elements) do
		ns.EditApply(frame)
		Refresh(spec)
	end
end

if LEM then
	LEM:RegisterCallback("enter", function()
		editing = true
		RefreshAll()
	end)
	LEM:RegisterCallback("exit", function()
		editing = false
		RefreshAll()
	end)
	LEM:RegisterCallback("layout", function()
		RefreshAll()
	end)
end

local ADDON, ns = ...

-- Edit Mode glue: registers every enabled module's frame with LibEditMode
-- (frame, settings panel, buttons), stores positions per Edit Mode layout
-- in db.positions[layoutName][moduleId] = { point, x, y } (moved on a layout
-- rename, dropped on delete) and snaps our own frames in our own move
-- callback. Without LibEditMode the frames are placed
-- at their saved (last layout seen) or default positions and nothing else
-- happens. Every reposition goes through Combat.after("pos:" .. id).
-- A module may have onPosition(spec): called (errors to the error handler)
-- after onMove saved its position and after a layout change placed the
-- frames; Glue.isMoved tells whether the active layout has a saved spot for
-- it. Its Reset Position deletes the saved spot instead of saving the default.
-- Frames that are not modules (the on-screen ring buttons) come in through
-- addFrame / removeFrame with their own id; they share the positions,
-- layouts and snapping, but have no settings panel.
ns.EditMode = ns.EditMode or {}
local Glue = {}

local L = ns.L

-- An arrow-key step: at most this far on one axis and not at all on the
-- other (the library nudges by 1 px, 10 px with Shift, 0.1 px with Alt).
-- Below NUDGE_NOISE counts as "not at all": the library re-reads the
-- position from the frame, which leaves float noise.
local NUDGE_MAX = 10
local NUDGE_NOISE = 0.01
-- Positions saved while the library knows no layout name yet.
local FALLBACK_LAYOUT = "Default"
local CENTER = { point = "CENTER", x = 0, y = 0 }

local registered = {} -- id -> spec
local order = {}      -- specs in registration order
local byFrame = {}    -- frame -> spec
local known = {}      -- frames already given to the library (it has no remove)
local pending = {}    -- addFrame specs waiting for registerAll
local ready = false   -- registerAll has run
local lem           -- the library once registerAll found it
local layoutHooked = false
local editing = false     -- Edit Mode open, from the library's enter / exit

-- LibEditMode or nil (no LibStub, or the library is missing). The real LibStub
-- is a table made callable by a metatable, not a function: look it up through
-- GetLibrary.
function Glue.lib()
  local stub = LibStub
  if type(stub) ~= "table" or type(stub.GetLibrary) ~= "function" then return nil end
  return (stub:GetLibrary("LibEditMode", true))
end

local function activeLayout()
  local name = lem and lem:GetActiveLayoutName()
  if type(name) == "string" and name ~= "" then return name end
  if not lem and type(ns.db.lastLayout) == "string" then return ns.db.lastLayout end
  return FALLBACK_LAYOUT
end

local function defaultOf(spec)
  local d = spec.defaultPosition
  if type(d) == "table" and type(d.point) == "string" then return d end
  return CENTER
end

-- The saved position of `spec` in `layoutName`, else its default.
function Glue.position(spec, layoutName)
  local layout = ns.db.positions[layoutName]
  local saved = type(layout) == "table" and layout[spec.id]
  if type(saved) == "table" and type(saved.point) == "string"
      and ns.Util.isNumber(saved.x) and ns.Util.isNumber(saved.y) then
    return saved
  end
  return defaultOf(spec)
end

local function place(spec, pos)
  local frame = spec.frame
  ns.Combat.after("pos:" .. spec.id, function()
    -- relative to the parent, as the library anchors it
    local parent = frame:GetParent() or UIParent
    frame:ClearAllPoints()
    frame:SetPoint(pos.point, parent, pos.point, pos.x, pos.y)
  end)
end

local function placeForLayout(spec, layoutName)
  place(spec, Glue.position(spec, layoutName))
end

-- Bottom-left rect of a frame in UIParent units, or nil when it has no
-- position yet.
local function rectOf(frame)
  local left, bottom, w, hgt = frame:GetLeft(), frame:GetBottom(), frame:GetWidth(), frame:GetHeight()
  if not (left and bottom and w and hgt) then return nil end
  local s = frame:GetScale() or 1
  return { x = left * s, y = bottom * s, w = w * s, h = hgt * s }
end

-- Blizzard's "Snap" checkbox in the Edit Mode window; on when unknown.
-- Checked in the client: EditModeManagerFrame:IsSnapEnabled on Forever.
local function snapEnabled()
  local manager = EditModeManagerFrame
  if not (manager and manager.IsSnapEnabled) then return true end
  local ok, on = pcall(manager.IsSnapEnabled, manager)
  return not ok or on ~= false
end

-- The x, y shift (UIParent units) that snaps `spec`'s frame.
local function snapShift(spec)
  local rect = rectOf(spec.frame)
  if not rect or not snapEnabled() then return 0, 0 end
  local targets = { { x = 0, y = 0, w = UIParent:GetWidth() or 0, h = UIParent:GetHeight() or 0 } }
  for _, other in ipairs(order) do
    if other ~= spec and other.frame and other.frame:IsShown() then
      local r = rectOf(other.frame)
      if r then targets[#targets + 1] = r end
    end
  end
  -- Checked in the client: no readable API for Blizzard's Edit Mode
  -- grid spacing is known, so there is no grid snap (opts.grid = nil).
  local threshold = ns.Theme.sizes.snapDistance
  local x, y = ns.EditMode.Snap.snap(rect, targets, { grid = nil, threshold = threshold })
  return x - rect.x, y - rect.y
end

local function isDefault(spec, point, x, y)
  local d = defaultOf(spec)
  return point == d.point and x == d.x and y == d.y
end

-- True when the active layout has a saved position for spec.id. Meant for
-- specs with onPosition: their Reset Position deletes the saved spot, so a
-- default that shifts between sessions never counts as moved.
function Glue.isMoved(spec)
  local layout = ns.db.positions[activeLayout()]
  local saved = type(layout) == "table" and layout[spec.id]
  return type(saved) == "table" and type(saved.point) == "string"
      and ns.Util.isNumber(saved.x) and ns.Util.isNumber(saved.y)
end

-- Tells one module its position changed; a bad module must not stop the
-- others, so errors go to the error handler.
local function positioned(spec)
  if type(spec.onPosition) ~= "function" then return end
  local ok, err = pcall(spec.onPosition, spec)
  if not ok and geterrorhandler then geterrorhandler()(err) end
end

-- Whether (point, x, y) is an arrow-key step away from the saved position.
local function isNudge(spec, layoutName, point, x, y)
  local saved = Glue.position(spec, layoutName)
  if saved.point ~= point then return false end
  local dx, dy = math.abs(x - saved.x), math.abs(y - saved.y)
  return (dx < NUDGE_NOISE and dy >= NUDGE_NOISE and dy <= NUDGE_MAX)
      or (dy < NUDGE_NOISE and dx >= NUDGE_NOISE and dx <= NUDGE_MAX)
end

-- LibEditMode's move callback: the library has already placed the frame at
-- (point, x, y). Snap it (unless it is the default position, as the
-- library's own Reset Position passes, or an arrow-key nudge, which must be
-- able to leave a snap line), then save under the layout. For a spec with
-- onPosition the default (Reset Position) deletes the saved spot instead.
local function onMove(frame, layoutName, point, x, y)
  local spec = byFrame[frame]
  if not spec or type(point) ~= "string" or not ns.Util.isNumber(x) or not ns.Util.isNumber(y) then return end
  if type(layoutName) ~= "string" or layoutName == "" then layoutName = activeLayout() end
  local pos = { point = point, x = x, y = y }
  local reset = isDefault(spec, point, x, y)
  if not reset and not isNudge(spec, layoutName, point, x, y) then
    local dx, dy = snapShift(spec)
    if dx ~= 0 or dy ~= 0 then
      local s = frame:GetScale() or 1
      pos.x, pos.y = x + dx / s, y + dy / s
      place(spec, pos)
    end
  end
  local positions = ns.db.positions
  if reset and type(spec.onPosition) == "function" then
    if type(positions[layoutName]) == "table" then positions[layoutName][spec.id] = nil end
  else
    if type(positions[layoutName]) ~= "table" then positions[layoutName] = {} end
    positions[layoutName][spec.id] = pos
  end
  ns.db.lastLayout = layoutName
  positioned(spec)
end

-- Saves `pos` ({ point, x, y }) as spec's spot in the active layout, places
-- its frame there (Combat.after "pos:" .. id; no frame yet: only saved) and
-- calls its onPosition. For a move made outside Edit Mode (a QoL window
-- dragged by its title bar, QoL/Windows.lua): no snap.
function Glue.setPosition(spec, pos)
  local layoutName = activeLayout()
  local positions = ns.db.positions
  if type(positions[layoutName]) ~= "table" then positions[layoutName] = {} end
  local saved = { point = pos.point, x = pos.x, y = pos.y }
  positions[layoutName][spec.id] = saved
  if spec.frame then place(spec, saved) end
  positioned(spec)
end

-- Deletes spec's saved spot in the active layout (other layouts keep
-- theirs), places its frame at its default and calls its onPosition.
function Glue.forget(spec)
  local layout = ns.db.positions[activeLayout()]
  if type(layout) == "table" then layout[spec.id] = nil end
  if spec.frame then place(spec, defaultOf(spec)) end
  positioned(spec)
end

local function onLayout(layoutName)
  if type(layoutName) ~= "string" or layoutName == "" then return end
  ns.db.lastLayout = layoutName
  for _, spec in ipairs(order) do placeForLayout(spec, layoutName) end
  for _, spec in ipairs(order) do positioned(spec) end
end

-- A renamed Edit Mode layout keeps its positions under the new name. (For
-- the active layout the library fires "layout" with the new name after.)
local function onRename(oldName, newName)
  if type(oldName) ~= "string" or type(newName) ~= "string" or oldName == newName then return end
  local positions = ns.db.positions
  if positions[oldName] ~= nil then
    positions[newName] = positions[oldName]
    positions[oldName] = nil
  end
  if ns.db.lastLayout == oldName then ns.db.lastLayout = newName end
end

-- A deleted Edit Mode layout's positions go with it.
local function onDelete(name)
  if type(name) ~= "string" then return end
  ns.db.positions[name] = nil
end

-- True while Edit Mode is open (false before any "enter" and without the library).
function Glue.inEditMode()
  return editing
end

-- Tells one module Edit Mode opened / closed; a bad module must not stop the
-- others, so errors go to the error handler.
local function notify(spec, active)
  if type(spec.onEditMode) ~= "function" then return end
  local ok, err = pcall(spec.onEditMode, spec, active)
  if not ok and geterrorhandler then geterrorhandler()(err) end
end

local function setEditing(active)
  editing = active
  for _, spec in ipairs(order) do notify(spec, active) end
end

local function onEnter() setEditing(true) end
local function onExit() setEditing(false) end

local function openSettings(spec)
  local ui = ns.UI and ns.UI.Settings
  if ui and type(ui.open) == "function" then
    ui.open(spec.id)
    return
  end
  local say = ns.Util and ns.Util.say or print
  say(L["Settings window comes later"])
end

-- Only Settings: the library's dialog has its own Reset Settings (calls each
-- row's set with its default -> Options.set) and Reset Position (calls
-- onMove with the default position, saved unsnapped).
-- A module may add its own after Settings: spec.buttons, a list of
-- { text, click } (text already translated).
local function buttons(spec)
  local out = {
    { text = L["Settings"], click = function() openSettings(spec) end },
  }
  if type(spec.buttons) == "table" then
    for _, b in ipairs(spec.buttons) do
      if type(b) == "table" and type(b.text) == "string" and type(b.click) == "function" then
        out[#out + 1] = { text = b.text, click = b.click }
      end
    end
  end
  return out
end

local function register(spec)
  if registered[spec.id] or not spec.frame then return end
  registered[spec.id] = spec
  order[#order + 1] = spec
  byFrame[spec.frame] = spec
  if lem and not known[spec.frame] then
    known[spec.frame] = true
    if spec.extra then
      -- not a module: no settings panel, the label is already translated
      lem:AddFrame(spec.frame, onMove, defaultOf(spec), spec.label)
    else
      lem:AddFrame(spec.frame, onMove, defaultOf(spec), L[spec.label])
      lem:AddFrameSettings(spec.frame, ns.EditMode.Panel.build(spec, lem.SettingType))
      lem:AddFrameSettingsButtons(spec.frame, buttons(spec))
    end
  end
  placeForLayout(spec, activeLayout())
  -- Checked in the client: lem:IsInEditMode exists on Forever's copy.
  if lem and lem.IsInEditMode and lem:IsInEditMode() then
    editing = true
    notify(spec, true)
  end
end

-- Registers every enabled module; creates missing frames first (out of
-- combat: Combat.after("create:" .. id)). Safe to call again: registered
-- modules are skipped. `lib` (optional, tests) replaces the LibStub lookup.
function Glue.registerAll(lib)
  lem = lib or lem or Glue.lib()
  for _, spec in ipairs(ns.Modules.list()) do
    -- a module on one of Blizzard's panels (spec.system): its panel owns the
    -- frame and the Edit Mode position; Core.init creates it
    if not spec.system and not registered[spec.id] and ns.Modules.isEnabled(spec.id) then
      if spec.frame then
        register(spec)
      elseif type(spec.create) == "function" then
        ns.Combat.after("create:" .. spec.id, function()
          if not spec.frame then spec.create(spec) end
          register(spec)
        end)
      end
    end
  end
  ready = true
  local waiting = pending
  pending = {}
  for _, spec in ipairs(waiting) do register(spec) end
  if lem and not layoutHooked then
    layoutHooked = true
    lem:RegisterCallback("layout", onLayout)
    lem:RegisterCallback("rename", onRename)
    lem:RegisterCallback("delete", onDelete)
    lem:RegisterCallback("enter", onEnter)
    lem:RegisterCallback("exit", onExit)
  end
end

-- Adds a frame that is not a module (id e.g. "ring:<character>:<uid>", label
-- already translated, defaultPosition { point, x, y }): placed from the saved
-- or default position, moved and snapped in Edit Mode like the modules.
-- Before registerAll it waits; without the library it is only placed. Again
-- for a known id: nothing.
function Glue.addFrame(id, frame, label, defaultPosition)
  if registered[id] or not frame then return end
  local spec = { id = id, frame = frame, label = label, defaultPosition = defaultPosition, extra = true }
  if ready then
    register(spec)
    return
  end
  for i, other in ipairs(pending) do
    if other.id == id then pending[i] = spec; return end
  end
  pending[#pending + 1] = spec
end

-- Takes an addFrame frame out: its moves are no longer saved, layouts no
-- longer place it and others no longer snap to it. The library has no
-- remove, so the caller hides the frame (its Edit Mode selection is a child
-- and hides with it); addFrame brings it back.
function Glue.removeFrame(id)
  for i, spec in ipairs(pending) do
    if spec.id == id then table.remove(pending, i); break end
  end
  local spec = registered[id]
  if not spec or not spec.extra then return end
  registered[id] = nil
  byFrame[spec.frame] = nil
  for i, other in ipairs(order) do
    if other == spec then table.remove(order, i); break end
  end
end

ns.EditMode.Glue = Glue

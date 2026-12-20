local ADDON, ns = ...

-- Module registry. Each module file calls ns.Modules.define(spec) at load:
--   spec = { id, label, kind = "unit"|"bar"|"misc", defaults, settings,
--            blizzard = { frame names to hide }, create, apply,
--            defaultPosition = { point, x, y },
--            parent = "<id>", onEditMode = function(spec, active) }
-- `parent`: a child module (e.g. a detached cast bar's holder): it is off
-- when its parent is off, and the Edit Mode checklist does not list it.
-- `defaultEnabled = false`: the module is off until the profile turns it on
-- (a saved flag, true or false, always wins; absent means on).
-- `needsReload(spec) -> boolean`: when present it alone decides what
-- setEnabled returns (instead of the blizzard / frame rule).
-- `onToggle(spec, on)`: when present, Checklist.toggle calls it instead of
-- applying / showing the frame or registering it, then still prints the
-- reload line when needed.
-- `onEditMode(spec, active)`: called by EditMode/Glue for every registered
-- module when Edit Mode opens (true) / closes (false), and once right after
-- a module registers while Edit Mode is already open.
-- `system = { name = ... }`: the module sits on one of Blizzard's Edit Mode
-- panels (an action bar): Glue.registerAll skips it (no AddFrame, no Hide),
-- Core.init creates it (spec.create) when enabled.
-- `group = "<name>"`: a family of modules; "actionbars" and the groups in
-- Modules.QOL_GROUPS are left out of the Edit Mode checklist (the Action bars
-- and Quality of life pages switch them).
-- `spec.frame` is set by the module's create path once its frame exists;
-- setEnabled uses it to tell whether a /reload is needed.
local Modules = {}

-- The Quality of life switches without a frame in Edit Mode: listed on the
-- Quality of life page only (Core/OptionsPages.lua, EditMode/Checklist.lua).
-- A new group of such switches goes here.
Modules.QOL_GROUPS = { npc = true, loot = true, quests = true, mail = true, items = true, requests = true,
  errors = true, camera = true, screenshots = true, graphics = true }

-- True for a module the Edit Mode checklist leaves out: a child (it follows
-- its parent), an action bar or a Quality of life switch.
function Modules.optionsOnly(spec)
  return spec.parent ~= nil or spec.group == "actionbars" or Modules.QOL_GROUPS[spec.group] == true
end

local KINDS = { unit = true, bar = true, misc = true }

local list = {}
local byId = {}

function Modules.define(spec)
  if type(spec) ~= "table" then error("Modules.define: spec must be a table", 2) end
  if type(spec.id) ~= "string" or spec.id == "" then error("Modules.define: missing id", 2) end
  if byId[spec.id] then error("Modules.define: duplicate id '" .. spec.id .. "'", 2) end
  if type(spec.label) ~= "string" or spec.label == "" then
    error("Modules.define: module '" .. spec.id .. "' has no label", 2)
  end
  if not KINDS[spec.kind] then
    error("Modules.define: module '" .. spec.id .. "' has unknown kind '" .. tostring(spec.kind) .. "'", 2)
  end
  list[#list + 1] = spec
  byId[spec.id] = spec
  return spec
end

-- The specs in define order.
function Modules.list()
  return list
end

function Modules.get(id)
  return byId[id]
end

-- Off when its parent is off; else the profile's saved flag; else on,
-- unless the spec has defaultEnabled = false.
function Modules.isEnabled(id)
  local spec = byId[id]
  -- A child follows its parent. An unknown parent id counts as enabled: only
  -- the child's own flag applies.
  local parent = spec and spec.parent and byId[spec.parent]
  if parent and not Modules.isEnabled(parent.id) then return false end
  local saved = ns.DB.profile().modules[id]
  if saved and saved.enabled ~= nil then return saved.enabled and true or false end
  return not (spec and spec.defaultEnabled == false)
end

-- The QoL switch ("Hide in Edit Mode", QoL/QoL.lua) that turns Hide on.
local QOL_SWITCH = "qolsystems"

-- Whether a module's own frame shows: enabled, and not hidden by its QoL
-- Hide (the switch on and Hide ticked) outside Edit Mode. In Edit Mode a
-- hidden frame shows, so it can be selected and Hide unticked. Only for
-- visibility: ownership (hooks, Blizzard frames, events that keep them
-- hidden) stays with isEnabled.
function Modules.isShown(id)
  if not Modules.isEnabled(id) then return false end
  local options = ns.Options
  local switch = byId[QOL_SWITCH] ~= nil and Modules.isEnabled(QOL_SWITCH)
  if not (switch and options and options.get(id, "hide") == true) then return true end
  local glue = ns.EditMode and ns.EditMode.Glue
  return glue ~= nil and type(glue.inEditMode) == "function" and glue.inEditMode() == true
end

-- A module whose own Edit Mode frame can take the QoL Hide: it has a frame,
-- and is neither the tooltip (it shows on hover only), a QoL child nor an
-- action bars module (the totem bar fades instead; the bars turn off on
-- the Action bars page).
function Modules.canHide(spec)
  return type(spec) == "table" and spec.frame ~= nil and spec.id ~= "tooltip" and not spec.system
    and string.sub(spec.id, 1, 4) ~= "qol:" and not spec.qol and spec.group ~= "actionbars"
end

-- Stores the flag. Returns true when the change needs /reload: the module
-- hides Blizzard frames and its own frame already exists this session.
function Modules.setEnabled(id, on)
  local modules = ns.DB.profile().modules
  if type(modules[id]) ~= "table" then modules[id] = {} end
  modules[id].enabled = on and true or false
  local spec = byId[id]
  if spec and type(spec.needsReload) == "function" then
    return spec.needsReload(spec) and true or false
  end
  return spec ~= nil and spec.blizzard ~= nil and spec.frame ~= nil
end

ns.Modules = Modules

local ADDON, ns = ...

-- Quality of life modules. Group A (`qolsystems`, "Hide in Edit Mode", off
-- by default): one child module `qol:<id>` per Edit Mode frame, each with a
-- Hide checkbox on Blizzard's own Edit Mode panel (EditMode/System.lua) and
-- run by QoL/Systems.lua. At load the children come from the catalog's
-- "systems" entries; QoL.discover adds one per frame in Blizzard's Edit Mode
-- list (Core/QoLDiscover.lua) while the group is on. Children follow the
-- group and are not listed in the Edit Mode toggle box. `qol = true` marks
-- a group module for the options page. No client calls at load.
local Systems = ns.QoL.Systems
local QoL = ns.QoL

local GROUP = "qolsystems"

-- Settings put on Blizzard's panels cannot be taken off again: while the
-- group is off their rows hide instead, so turning it off needs no reload.
-- UNVERIFIED (check in client): `hidden` works on Blizzard system panels
-- as it does on our own.
local function groupOff()
  return not ns.Modules.isEnabled(GROUP)
end

ns.Modules.define({
  id = GROUP, label = "Hide in Edit Mode", kind = "misc", qol = true, defaultEnabled = false,
  tooltip = "Adds a Hide checkbox to the frames in Edit Mode",
  onToggle = function(_, on)
    if on then QoL.discover() else Systems.refreshAll() end
    QoL.refreshOwn()
  end,
})

-- Re-applies AnotherHUD's own frames whose Hide is ticked, so they hide or
-- show with the switch (Modules.isShown); out of combat.
function QoL.refreshOwn()
  for _, spec in ipairs(ns.Modules.list()) do
    if ns.Modules.canHide(spec) and type(spec.apply) == "function"
      and ns.Options.get(spec.id, "hide") == true then
      ns.Combat.after("qolown:" .. spec.id, function() spec.apply(spec) end)
    end
  end
end

-- Defines the child module of one entry unless it exists; true when it was
-- defined.
local function defineChild(entry)
  local id = "qol:" .. entry.id
  if ns.Modules.get(id) then return false end
  ns.Modules.define({
    id = id, parent = GROUP, kind = "misc", label = entry.label,
    system = { name = entry.system, index = entry.index, indexEnum = entry.indexEnum },
    entry = entry,
    defaults = { hide = false },
    settings = {
      { section = "AnotherHUD", controls = {
        { key = "hide", type = "checkbox", label = "Hide", tooltip = entry.tip, hidden = groupOff },
      } },
    },
    apply = function(spec) Systems.refresh(spec.entry) end,
    onEditMode = function(_, active) Systems.setEditMode(active) end,
  })
  return true
end

for _, entry in ipairs(ns.QoLCatalog.byGroup("systems")) do
  defineChild(entry)
end

-- A frame AnotherHUD (or its sibling addons) already replaces or manages:
-- built from QoLDiscover.EXCLUDE. A rule without an index matches every
-- index of its system. A rule naming a module counts only when that module
-- exists and is enabled.
local function isExcluded(systemKey, indexKey)
  for _, rule in ipairs(ns.QoLDiscover.EXCLUDE) do
    if rule.system == systemKey and (rule.index == nil or rule.index == indexKey) then
      local when = rule.when
      if when == "always" then return true end
      if when == "castbar" then
        if ns.Modules.get("player") and ns.Modules.isEnabled("player")
          and ns.Options.get("player", "castBar") == true then
          return true
        end
      elseif ns.Modules.get(when) and ns.Modules.isEnabled(when) then
        return true
      end
    end
  end
  return false
end

-- Defines a child for every Edit Mode frame without one, then attaches the
-- settings and refreshes. Returns how many children it defined. Without
-- Blizzard's list the catalog entries are used (as at load).
-- Taint: the manager's list is only read.
-- UNVERIFIED (check in client): EditModeManagerFrame.registeredSystemFrames
-- is a readable list of the registered system frames on Forever.
function QoL.discover()
  local mgr = _G.EditModeManagerFrame
  local frames = type(mgr) == "table" and mgr.registeredSystemFrames or nil
  local entries
  if type(frames) == "table" then
    entries = ns.QoLDiscover.entries(frames, _G.Enum, ns.QoLCatalog.byGroup("systems"), isExcluded)
  else
    entries = ns.QoLCatalog.byGroup("systems")
  end
  local count = 0
  for _, entry in ipairs(entries) do
    if defineChild(entry) then count = count + 1 end
  end
  ns.EditMode.System.attachAll()
  Systems.refreshAll()
  return count
end

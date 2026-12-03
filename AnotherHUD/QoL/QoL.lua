local ADDON, ns = ...

-- Quality of life modules. Group A (`qolsystems`, off by default): one
-- child module `qol:<id>` per catalog entry of the "systems" group, each
-- with a Hide checkbox on Blizzard's own Edit Mode panel
-- (EditMode/System.lua) and run by QoL/Systems.lua. Children follow the
-- group and are not listed in the Edit Mode toggle box. `qol = true` marks
-- a group module for the options page. Plain module definitions at load;
-- no client calls here.
local Systems = ns.QoL.Systems

local GROUP = "qolsystems"

ns.Modules.define({
  id = GROUP, label = "Edit Mode frames", kind = "misc", qol = true, defaultEnabled = false,
  tooltip = "Adds a Hide checkbox to Blizzard's own Edit Mode panels",
  -- Settings put on Blizzard's panels cannot be taken off again: only
  -- turning the group off after they were attached needs a reload.
  needsReload = function()
    if ns.Modules.isEnabled(GROUP) then return false end
    for _, entry in ipairs(ns.QoLCatalog.byGroup("systems")) do
      if ns.EditMode.System.attached("qol:" .. entry.id) then return true end
    end
    return false
  end,
  onToggle = function(_, on)
    if on then ns.EditMode.System.attachAll() end
    Systems.refreshAll()
  end,
})

for _, entry in ipairs(ns.QoLCatalog.byGroup("systems")) do
  ns.Modules.define({
    id = "qol:" .. entry.id, parent = GROUP, kind = "misc", label = entry.label,
    system = { name = entry.system, index = entry.index, indexEnum = entry.indexEnum },
    entry = entry,
    defaults = { hide = false },
    settings = {
      { section = "AnotherHUD", controls = {
        { key = "hide", type = "checkbox", label = "Hide", tooltip = entry.tip },
      } },
    },
    apply = function(spec) Systems.refresh(spec.entry) end,
    onEditMode = function(_, active) Systems.setEditMode(active) end,
  })
end

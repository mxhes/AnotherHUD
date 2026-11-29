local ADDON, ns = ...

-- Start-up, called by Boot.lua on ADDON_LOADED: saved state first, then the
-- modules' frames and their Edit Mode registration, then (with LibEditMode
-- only) the checklist toggles.
local Core = {}

function Core.init()
  AnotherHUDDB, AnotherHUDCharDB = ns.DB.init(AnotherHUDDB, AnotherHUDCharDB)
  ns.db, ns.chardb = AnotherHUDDB, AnotherHUDCharDB
  -- modules with a Skin setting keep Classic in profiles saved before Modern
  local skinned = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.defaults and spec.defaults.skin ~= nil then skinned[#skinned + 1] = spec.id end
  end
  ns.DB.keepClassic(ns.db, skinned, ns.Theme.skinChoices)
  -- the options page (Blizzard's Settings panel) and /ahud
  if ns.UI and ns.UI.Settings then
    ns.UI.Settings.register()
    ns.UI.Settings.registerSlash()
  end
  local em = ns.EditMode
  em.Glue.registerAll()
  if em.Glue.lib() then
    if em.Checklist then em.Checklist.attach() end
  end
end

ns.Core = Core

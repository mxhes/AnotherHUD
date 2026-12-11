local ADDON, ns = ...

-- Start-up, called by Boot.lua on ADDON_LOADED: saved state first, then the
-- modules' frames and their Edit Mode registration, then (with LibEditMode
-- only) the checklist toggles.
local Core = {}

-- Addons loaded after us may register fonts (LibSharedMedia) until login:
-- the list is read again then, and the frames with text options re-apply
-- when it changed (a saved font that was missing reads right now); the
-- action bars (General font options, no own fontFace) restyle too.
function Core.watchFonts()
  local f = CreateFrame("Frame")
  f:RegisterEvent("PLAYER_LOGIN")
  f:SetScript("OnEvent", function()
    if not ns.Fonts.refresh() then return end
    for _, spec in ipairs(ns.Modules.list()) do
      if spec.defaults and spec.defaults.fontFace ~= nil and spec.apply then spec.apply(spec) end
    end
    if ns.ActionBars and ns.ActionBars.Style then ns.ActionBars.Style.changed("fontFace") end
  end)
end

function Core.init()
  AnotherHUDDB, AnotherHUDCharDB = ns.DB.init(AnotherHUDDB, AnotherHUDCharDB)
  ns.db, ns.chardb = AnotherHUDDB, AnotherHUDCharDB
  -- modules with a Skin setting keep Classic in profiles saved before Modern
  local skinned = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.defaults and spec.defaults.skin ~= nil then skinned[#skinned + 1] = spec.id end
  end
  ns.DB.keepClassic(ns.db, skinned, ns.Theme.skinChoices)
  -- ... and Modern in profiles saved before Graphite (version 3)
  ns.DB.keepModern(ns.db, skinned)
  -- AnotherBars is part of AnotherHUD now: its saved settings are copied in
  -- once, before any module creates a frame (a copied enabled = false keeps
  -- that bar off from the start)
  if ns.BarsCopy.run(ns.db, ns.chardb, rawget(_G, "AnotherBarsDB"), rawget(_G, "AnotherBarsCharDB")) then
    ns.Util.say(ns.L["AnotherBars settings copied: disable AnotherBars and /reload"])
  end
  -- the Font list: game fonts now, other addons' fonts again at login
  ns.Fonts.refresh()
  Core.watchFonts()
  -- the options page (Blizzard's Settings panel) and /ahud
  if ns.UI and ns.UI.Settings then
    -- an options page failure must never stop init: reported, init goes on
    local ok, err = pcall(ns.UI.Settings.register)
    if not ok and geterrorhandler then geterrorhandler()(err) end
    ns.UI.Settings.registerSlash()
  end
  -- the minimap button (the `minimapButton` option)
  if ns.UI and ns.UI.MinimapButton then ns.UI.MinimapButton.refresh() end
  local em = ns.EditMode
  em.Glue.registerAll()
  if em.System then em.System.attachAll() end
  -- modules on Blizzard's panels (spec.system) are created here; Glue
  -- skips them
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.system and type(spec.create) == "function" and ns.Modules.isEnabled(spec.id) then
      ns.Combat.after("create:" .. spec.id, function() spec.create(spec) end)
    end
  end
  if ns.Skin and ns.Skin.Procs then ns.Combat.after("procs", ns.Skin.Procs.start) end
  -- Quality of life: park the frames whose Hide is on (nothing when off);
  -- while the group is on, first give every Edit Mode frame its Hide
  -- (discover attaches and refreshes itself)
  if ns.QoL and ns.QoL.discover and ns.Modules.isEnabled("qolsystems") then
    ns.QoL.discover()
  elseif ns.QoL and ns.QoL.Systems then
    ns.QoL.Systems.refreshAll()
  end
  -- the windows' boxes follow the switch; its watcher starts while it is on
  if ns.QoL and ns.QoL.Windows then ns.QoL.Windows.refreshAll() end
  -- NPC shortcuts: listen while a switch is on
  if ns.QoL and ns.QoL.Gossip then ns.QoL.Gossip.refresh() end
  if ns.QoL and ns.QoL.Merchant then ns.QoL.Merchant.refresh() end
  -- Fast loot: listens while its switch is on
  if ns.QoL and ns.QoL.Loot then ns.QoL.Loot.refresh() end
  -- Quick quests: listen while a switch is on
  if ns.QoL and ns.QoL.Quests then ns.QoL.Quests.refresh() end
  -- Auto-type DELETE: hooks the popup once the switch is on
  if ns.QoL and ns.QoL.Items then ns.QoL.Items.refresh() end
  -- Open all mail: listens and shows its button while the switch is on
  if ns.QoL and ns.QoL.Mail then ns.QoL.Mail.refresh() end
  -- Decline duels / guild invites: listen while a switch is on
  if ns.QoL and ns.QoL.Requests then ns.QoL.Requests.refresh() end
  -- Quieter error text: takes UI_ERROR_MESSAGE over while on
  if ns.QoL and ns.QoL.Errors then ns.QoL.Errors.refresh() end
  -- Camera: applies the rows at PLAYER_ENTERING_WORLD
  if ns.QoL and ns.QoL.Camera then ns.QoL.Camera.listen() end
  -- Clean screenshots: listens while on
  if ns.QoL and ns.QoL.Screenshot then ns.QoL.Screenshot.refresh() end
  -- Graphics: applies the rows at PLAYER_ENTERING_WORLD
  if ns.QoL and ns.QoL.Graphics then ns.QoL.Graphics.listen() end
  -- Accept summons: listens while on
  if ns.QoL and ns.QoL.Summons then ns.QoL.Summons.refresh() end
  -- Thank buffs: listens while on
  if ns.QoL and ns.QoL.Thanks then ns.QoL.Thanks.refresh() end
  -- Tooltip unit info (class colors, target): hooks even with the Tooltip off
  if ns.Tooltip then ns.Tooltip.hook() end
  if em.Glue.lib() then
    if em.Checklist then em.Checklist.attach() end
  end
  -- the first-run setup: opens by itself on a fresh install; a failure here
  -- is reported and init is done anyway
  if ns.UI and ns.UI.SetupWizard then
    local ok, err = pcall(ns.UI.SetupWizard.maybeOpen)
    if not ok and geterrorhandler then geterrorhandler()(err) end
  end
end

ns.Core = Core

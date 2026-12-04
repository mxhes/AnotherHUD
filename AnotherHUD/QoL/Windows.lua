local ADDON, ns = ...

-- Quality of life, group C (`qolwindows`, "Windows", off by default):
-- Blizzard windows (Character, Bags, ...) moved through an Edit Mode box of
-- ours. Each window is a child module `qol:<id>` of the switch (QoL/QoL.lua)
-- that is off until its checkbox is ticked (`defaultEnabled = false`): only
-- a ticked window gets a box, is anchored once its box is moved and is
-- scaled. Box, move and scale are the screen element engine's
-- (QoL/Screen.lua); the box starts at the window's cascade spot
-- (Core/QoLWindowRules.lua), not where Blizzard draws the window. Windows
-- have no Hide and are not in Systems.GROUPS: they are never parked.
-- Watcher: while the switch is on, our own event frame refreshes every
-- window on each Blizzard_* ADDON_LOADED, so a window whose addon loads
-- late (or that does not exist yet) is anchored to its moved box when it
-- appears. With the switch off nothing is registered.
-- Client calls only inside functions.
ns.QoL = ns.QoL or {}
local Windows = {}

local GROUP = "qolwindows"

local watcher -- our event frame, created the first time the switch is on

local function report(err)
  if geterrorhandler then geterrorhandler()(err) end
end

local function childId(id)
  if type(id) == "string" and id:sub(1, 4) == "qol:" then return id end
  return "qol:" .. tostring(id)
end

local function onEvent(_, event, name)
  if event ~= "ADDON_LOADED" or type(name) ~= "string" or name:sub(1, 9) ~= "Blizzard_" then return end
  if ns.Modules.isEnabled(GROUP) then Windows.refreshAll() end
end

-- The watcher's event: registered while the switch is on, gone when off.
-- UNVERIFIED (check in client): the load-on-demand windows exist at their
-- Blizzard_* ADDON_LOADED.
local function watch(on)
  if on then
    if not watcher then
      watcher = CreateFrame("Frame")
      watcher:SetScript("OnEvent", onEvent)
    end
    watcher:RegisterEvent("ADDON_LOADED")
  elseif watcher then
    watcher:UnregisterAllEvents()
  end
end

-- Every window child that has a box: its box, move and scale follow the
-- switch and its own tick. One that fails is reported and does not stop the
-- others. Also starts or stops the watcher with the switch.
function Windows.refreshAll()
  watch(ns.Modules.get(GROUP) ~= nil and ns.Modules.isEnabled(GROUP))
  local screen = ns.QoL.Screen
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.parent == GROUP and spec.frame and type(spec.entry) == "table" then
      local ok, err = pcall(screen.apply, spec)
      if not ok then report(err) end
    end
  end
end

-- Ticks or unticks one window (`id`: the catalog id, "character", or the
-- child's id, "qol:character"): stores the child's own flag; ticked, its box
-- is created and registered (Glue skips one that exists); then the child is
-- applied (unticked: the window is given back, its saved spot kept). An
-- id that is not a window is reported to the error handler.
function Windows.setChecked(id, on)
  local spec = ns.Modules.get(childId(id))
  if not spec or spec.parent ~= GROUP then
    report("AnotherHUD: no window " .. tostring(id))
    return
  end
  ns.Modules.setEnabled(spec.id, on)
  if on then ns.EditMode.Glue.registerAll() end
  if spec.frame then ns.QoL.Screen.apply(spec) end
end

ns.QoL.Windows = Windows

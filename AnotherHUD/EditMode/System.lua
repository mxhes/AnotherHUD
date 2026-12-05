local ADDON, ns = ...

-- Our settings on Blizzard's own panels in Edit Mode (Buffs, Chat, ...): one
-- LibEditMode:AddSystemSettings call per enabled module that carries
-- spec.system = { name = <Enum.EditModeSystem key>, index = <key>|<number>|nil,
-- indexEnum = <Enum table name>|nil } (a number index without indexEnum is
-- passed as is), plus a Settings button that opens our
-- Settings window. Settings are per profile, so the layout name LibEditMode
-- passes is ignored (EditMode/Panel.lua). Client calls only inside functions.
ns.EditMode = ns.EditMode or {}
local System = {}

local attachedIds = {}
local callbacksSet = false

-- LibEditMode or nil. The real LibStub is a callable table: look the library
-- up through GetLibrary (as EditMode/Glue.lua does).
function System.lib()
  local stub = LibStub
  if type(stub) ~= "table" or type(stub.GetLibrary) ~= "function" then return nil end
  return (stub:GetLibrary("LibEditMode", true))
end

-- True once the module's settings were put on its Blizzard panel.
function System.attached(id)
  return attachedIds[id] == true
end

-- Every module on a Blizzard panel (spec.system) gets onEditMode(spec,
-- active); own frames get theirs from EditMode/Glue.lua. A bad module must
-- not stop the others. This also reaches disabled system modules: the QoL
-- engine (QoL/Systems.lua) checks the enabled state itself.
-- Checked in the client (2026-12-03): LibEditMode's enter / exit callbacks fire on Forever.
local function watchEditMode(lem)
  if callbacksSet or type(lem.RegisterCallback) ~= "function" then return end
  callbacksSet = true
  local function set(on)
    for _, spec in ipairs(ns.Modules.list()) do
      if spec.system and type(spec.onEditMode) == "function" then
        local ok, err = pcall(spec.onEditMode, spec, on)
        if not ok and geterrorhandler then geterrorhandler()(err) end
      end
    end
  end
  lem:RegisterCallback("enter", function() set(true) end)
  lem:RegisterCallback("exit", function() set(false) end)
end

-- Puts one module's settings (and the Settings button) on its panel. It
-- counts as attached once AddSystemSettings went through.
local function attachOne(lem, spec, system, index)
  lem:AddSystemSettings(system, ns.EditMode.Panel.build(spec, lem.SettingType), index)
  attachedIds[spec.id] = true
  if type(lem.AddSystemSettingsButtons) == "function" then
    lem:AddSystemSettingsButtons(system, { { text = ns.L["Settings"], click = function()
      if ns.UI and ns.UI.Settings then ns.UI.Settings.open(spec.id) end
    end } }, index)
  end
end

-- Attaches every enabled, not yet attached module; returns how many it did.
-- A module that fails is reported and does not stop the others.
-- Checked in the client (2026-12-03): the Enum.EditModeSystem keys and the
-- index Enum tables named by the catalog exist on Forever.
function System.attachAll()
  local lem = System.lib()
  if not lem then return 0 end
  watchEditMode(lem)
  local systems = Enum and Enum.EditModeSystem
  if type(systems) ~= "table" then return 0 end
  local count = 0
  for _, spec in ipairs(ns.Modules.list()) do
    local s = spec.system
    if type(s) == "table" and s.name and not attachedIds[spec.id] and ns.Modules.isEnabled(spec.id) then
      local system = systems[s.name]
      local index, ok = nil, system ~= nil
      if ok and s.index and s.indexEnum then
        local tbl = Enum[s.indexEnum]
        index = type(tbl) == "table" and tbl[s.index] or nil
        ok = index ~= nil
      elseif ok and type(s.index) == "number" then
        -- A discovered system without an index Enum: its raw systemIndex is
        -- LibEditMode's numeric subSystemID.
        -- UNVERIFIED (check in client): such raw indices match the panel.
        index = s.index
      end
      if ok then
        local done, err = pcall(attachOne, lem, spec, system, index)
        if not done and geterrorhandler then geterrorhandler()(err) end
        if attachedIds[spec.id] then count = count + 1 end
      end
    end
  end
  return count
end

ns.EditMode.System = System

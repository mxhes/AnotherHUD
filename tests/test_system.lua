local h = ...
local fakes = dofile("tests/fakes.lua")

local TYPES = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" }

-- A fake LibEditMode that records AddSystemSettings calls and callbacks.
local function fakeLem()
  local lem = { SettingType = TYPES, calls = {}, buttons = {}, cbs = {} }
  function lem:AddSystemSettings(system, settings, index)
    self.calls[#self.calls + 1] = { system = system, settings = settings, index = index }
  end
  function lem:AddSystemSettingsButtons(system, buttons, index)
    self.buttons[#self.buttons + 1] = { system = system, buttons = buttons, index = index }
  end
  function lem:RegisterCallback(name, fn) self.cbs[name] = fn end
  return lem
end

local ENUM = {
  EditModeSystem = { AuraFrame = 3, ChatFrame = 7 },
  EditModeAuraFrameSystemIndices = { BuffFrame = 1 },
}

local function load(lem)
  local globals = { Enum = ENUM }
  globals.LibStub = lem and fakes.libstub({ LibEditMode = lem }) or fakes.NIL
  local ns
  fakes.withGlobals(globals, function()
    ns = h.load({ "Core/Util.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua",
      "EditMode/Panel.lua", "EditMode/System.lua" })
  end)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  return ns, globals
end

local function mod(ns, id, system, extra)
  local spec = { id = id, label = id, kind = "misc", system = system,
    defaults = { hide = false },
    settings = { { section = "Look", controls = { { key = "hide", type = "checkbox", label = "Hide" } } } } }
  for k, v in pairs(extra or {}) do spec[k] = v end
  return ns.Modules.define(spec)
end

local function attach(ns, globals)
  local n
  fakes.withGlobals(globals, function() n = ns.EditMode.System.attachAll() end)
  return n
end

h.test("attachAll attaches enabled system modules with their index", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "buffs", { name = "AuraFrame", index = "BuffFrame", indexEnum = "EditModeAuraFrameSystemIndices" })
  h.eq(attach(ns, g), 1)
  h.eq(#lem.calls, 1)
  h.eq(lem.calls[1].system, 3)
  h.eq(lem.calls[1].index, 1)
  h.eq(lem.calls[1].settings[2].name, "Hide")
  h.eq(ns.EditMode.System.attached("buffs"), true)
  h.eq(ns.EditMode.System.attached("other"), false)
end)

h.test("a named system without an index", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "chat", { name = "ChatFrame" })
  h.eq(attach(ns, g), 1)
  h.eq(lem.calls[1].system, 7)
  h.eq(lem.calls[1].index, nil)
end)

h.test("the Settings button opens our window, guarded", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "chat", { name = "ChatFrame" })
  attach(ns, g)
  local btn = lem.buttons[1].buttons[1]
  btn.click()
  local opened = 0
  ns.UI = { Settings = { open = function() opened = opened + 1 end } }
  btn.click()
  h.eq(opened, 1)
end)

h.test("a missing Enum key is skipped without error", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "nope", { name = "Nope" })
  mod(ns, "badidx", { name = "AuraFrame", index = "Nope", indexEnum = "EditModeAuraFrameSystemIndices" })
  mod(ns, "badenum", { name = "AuraFrame", index = "BuffFrame", indexEnum = "NoSuchEnum" })
  mod(ns, "chat", { name = "ChatFrame" })
  h.eq(attach(ns, g), 1)
  h.eq(#lem.calls, 1)
  h.eq(ns.EditMode.System.attached("nope"), false)
end)

h.test("attachAll twice attaches once", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "chat", { name = "ChatFrame" })
  h.eq(attach(ns, g), 1)
  h.eq(attach(ns, g), 0)
  h.eq(#lem.calls, 1)
end)

h.test("disabled modules are not attached", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "chat", { name = "ChatFrame" })
  ns.Modules.setEnabled("chat", false)
  h.eq(attach(ns, g), 0)
  h.eq(#lem.calls, 0)
  h.eq(ns.EditMode.System.attached("chat"), false)
end)

h.test("modules without spec.system are ignored", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  mod(ns, "plain", nil)
  h.eq(attach(ns, g), 0)
end)

h.test("enter / exit call onEditMode of system modules", function()
  local lem = fakeLem()
  local ns, g = load(lem)
  local seen = {}
  mod(ns, "chat", { name = "ChatFrame" }, { onEditMode = function(_, active) seen[#seen + 1] = active end })
  ns.Modules.define{ id = "own", label = "own", kind = "bar", defaultPosition = { point = "CENTER", x = 0, y = 0 },
    onEditMode = function() error("own frames are Glue's") end }
  attach(ns, g)
  attach(ns, g)
  lem.cbs.enter()
  lem.cbs.exit()
  h.eq(seen, { true, false })
end)

h.test("without LibEditMode attachAll returns 0", function()
  local ns, g = load(nil)
  mod(ns, "chat", { name = "ChatFrame" })
  h.eq(attach(ns, g), 0)
  h.eq(ns.EditMode.System.lib(), nil)
  h.eq(ns.EditMode.System.attached("chat"), false)
end)

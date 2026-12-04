local h = ...
local fakes = dofile("tests/fakes.lua")

-- QoL windows (`qolwindows` in QoL/QoL.lua, QoL/Windows.lua): Blizzard
-- windows get an Edit Mode box of ours through the screen element engine
-- (QoL/Screen.lua); a window takes part only while its child module is
-- ticked (off by default).

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/DB.lua", "Core/Modules.lua",
  "Core/Combat.lua", "Core/Options.lua", "Core/QoLCatalog.lua", "Core/QoLDiscover.lua", "Core/QoLScreenRules.lua",
  "Core/QoLWindowRules.lua",
  "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua", "EditMode/Checklist.lua", "EditMode/System.lua",
  "QoL/Systems.lua", "QoL/Screen.lua", "QoL/Windows.lua", "QoL/QoL.lua" }

local TYPES = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" }

-- The windows that exist in this fake client; every screen element frame is
-- missing.
local NAMES = { "CharacterFrame", "ContainerFrameCombinedBags", "ContainerFrame1", "WorldMapFrame" }
local MISSING = { "CompactRaidFrameManager", "ZoneTextFrame", "SubZoneTextFrame", "UIErrorsFrame",
  "VehicleSeatIndicator", "UIWidgetTopCenterContainerFrame", "AlertFrame", "ReadyCheckFrame",
  "RolePollPopup", "BNToastFrame", "TicketStatusFrame" }

local unpack = unpack or rawget(table, "unpack")

local function fakeLem()
  local lem = { SettingType = TYPES, frames = {}, events = {} }
  lem.callbacks, lem.active = {}, "Modern"
  function lem:AddFrame(frame, callback, default, name)
    self.frames[#self.frames + 1] = { frame = frame, default = default, name = name }
    self.callbacks[frame] = callback
  end
  function lem:AddFrameSettings() end
  function lem:AddFrameSettingsButtons() end
  function lem:AddSystemSettings() end
  function lem:AddSystemSettingsButtons() end
  function lem:RegisterCallback(event, fn)
    self.events[event] = self.events[event] or {}
    table.insert(self.events[event], fn)
  end
  function lem:GetActiveLayoutName() return self.active end
  function lem:fire(event, ...)
    for _, fn in ipairs(self.events[event] or {}) do fn(...) end
  end
  function lem:has(frame)
    for _, f in ipairs(self.frames) do
      if f.frame == frame then return true end
    end
    return false
  end
  return lem
end

-- Gives a fake frame real anchors and scale (as in test_qol_screen.lua).
local function geometry(f, points)
  f._points = {}
  local record = f.SetPoint
  f.SetPoint = function(self, point, ...)
    record(self, point, ...)
    for i, p in ipairs(self._points) do
      if p[1] == point then table.remove(self._points, i); break end
    end
    self._points[#self._points + 1] = { point, ... }
  end
  f.ClearAllPoints = function(self) self._points = {} end
  f.GetNumPoints = function(self) return #self._points end
  f.GetPoint = function(self, i) return unpack(self._points[i]) end
  f.SetScale = function(self, v) self._scale = v end
  for _, p in ipairs(points or {}) do f._points[#f._points + 1] = p end
  return f
end

local OWN = {
  CharacterFrame = { "TOPLEFT", "UIParent", "TOPLEFT", 16, -116 },
  ContainerFrameCombinedBags = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -100, 100 },
  ContainerFrame1 = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -60, 90 },
  WorldMapFrame = { "CENTER", "UIParent", "CENTER", 0, 0 },
}

-- Blizzard's own points of a window (UIParent resolved now).
local function own(name)
  local p = OWN[name]
  return { { p[1], UIParent, p[3], p[4], p[5] } }
end

-- Counts the hooksecurefunc hooks per frame and method.
local function countHooks()
  local hooks = {}
  local orig = hooksecurefunc
  _G.hooksecurefunc = function(a, b, c)
    if type(a) == "table" then
      hooks[a] = hooks[a] or {}
      hooks[a][b] = (hooks[a][b] or 0) + 1
    end
    return orig(a, b, c)
  end
  return hooks
end

-- Runs fn(ns, client, frames, lem) with the fake windows (with anchors,
-- shown, on UIParent); `extra` adds globals. The library is the fake one.
local function with(extra, fn)
  local client = fakes.client{}
  local lem = fakeLem()
  local frames = {}
  local globals = { LibStub = fakes.libstub({ LibEditMode = lem }) }
  for _, name in ipairs(NAMES) do
    local f = geometry(fakes.frame(name), own(name))
    f._parent = UIParent
    if name == "WorldMapFrame" then
      f.IsMaximized = function() return f._maximized == true end
    end
    frames[name] = f
    globals[name] = f
  end
  for _, name in ipairs(MISSING) do globals[name] = fakes.NIL end
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    ns.Util.say = function() end
    ns.EditMode.Glue.registerAll(lem)
    fn(ns, client, frames, lem)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function switchOn(ns)
  ns.EditMode.Checklist.toggle("qolwindows", true)
end

local function tick(ns, id, on)
  ns.QoL.Windows.setChecked(id, on)
end

local function move(ns, lem, id, x, y)
  local spec = ns.Modules.get("qol:" .. id)
  lem.callbacks[spec.frame](spec.frame, "Modern", "CENTER", x, y)
  return spec
end

local function onBox(box)
  return { { "CENTER", box, "CENTER", 0, 0 } }
end

local function countSetPoint(f)
  local n = 0
  for _, c in ipairs(f.calls) do
    if c[1] == "SetPoint" then n = n + 1 end
  end
  return n
end

h.test("the switch and its children are defined as specified", function()
  with(nil, function(ns)
    local group = ns.Modules.get("qolwindows")
    h.eq(group.label, "Windows")
    h.eq(group.kind, "misc")
    h.eq(group.qol, true)
    h.eq(group.defaultEnabled, false)
    h.eq(group.tooltip, "Lets you move Blizzard's windows in Edit Mode and by dragging their title bar")
    local character, bags = ns.Modules.get("qol:character"), ns.Modules.get("qol:bags")
    h.eq(character.parent, "qolwindows")
    h.eq(character.defaultEnabled, false)
    h.eq(character.entry.id, "character")
    h.eq(character.cascade, { point = "CENTER", x = 0, y = 0 })
    h.eq(bags.cascade, { point = "CENTER", x = 24, y = -24 })
    h.eq(character.defaults, { scale = 100 })
    for _, key in ipairs({ "create", "apply", "onEditMode", "onPosition" }) do
      h.eq(type(character[key]), "function", key)
    end
    h.eq(ns.Modules.canHide(character), false)
    -- not parked by the group A / B engine
    for _, g in ipairs(ns.QoL.Systems.GROUPS) do h.eq(g ~= "qolwindows", true) end
  end)
end)

h.test("switch off: no box, no hook, nothing on the windows", function()
  with(nil, function(ns, client, frames, lem)
    local hooks = countHooks()
    h.eq(ns.Modules.isEnabled("qolwindows"), false)
    tick(ns, "character", true)
    ns.EditMode.Glue.registerAll(lem)
    ns.QoL.Windows.refreshAll()
    client.fire("ADDON_LOADED", "Blizzard_Something")
    h.eq(rawget(_G, "AnotherHUDQoLCharacter"), nil)
    h.eq(rawget(_G, "AnotherHUDQoLBags"), nil)
    h.eq(#lem.frames, 0)
    for _, name in ipairs(NAMES) do
      h.eq(frames[name]._points, own(name), name)
      h.eq(countSetPoint(frames[name]), 0, name)
      h.eq(hooks[frames[name]], nil, name)
    end
  end)
end)

h.test("switch on, nothing ticked: no box; the windows keep Blizzard's placement", function()
  with(nil, function(ns, _, frames, lem)
    local hooks = countHooks()
    switchOn(ns)
    h.eq(rawget(_G, "AnotherHUDQoLCharacter"), nil)
    h.eq(rawget(_G, "AnotherHUDQoLBags"), nil)
    h.eq(#lem.frames, 0)
    for _, name in ipairs(NAMES) do
      h.eq(frames[name]._points, own(name), name)
      h.eq(hooks[frames[name]], nil, name)
    end
  end)
end)

h.test("ticking Character makes its box (AnotherHUDQoLCharacter) at the window's size, at cascade(1), shown only in Edit Mode",
  function()
    with(nil, function(ns, _, frames, lem)
      local char = frames.CharacterFrame
      char._left, char._bottom, char._width, char._height = 16, 500, 338, 424
      switchOn(ns)
      tick(ns, "character", true)
      local box = _G.AnotherHUDQoLCharacter
      h.eq(box ~= nil, true)
      h.eq(box:GetParent(), UIParent)
      h.eq(lem:has(box), true)
      h.eq({ box._width, box._height }, { 338, 424 })
      local spec = ns.Modules.get("qol:character")
      h.eq(spec.defaultPosition, ns.QoLWindowRules.cascade(1))
      h.eq(box:IsShown(), false)
      lem:fire("enter")
      h.eq(box:IsShown(), true)
      lem:fire("exit")
      h.eq(box:IsShown(), false)
      -- the bags were not ticked: no box
      h.eq(rawget(_G, "AnotherHUDQoLBags"), nil)
      h.eq(ns.DB.profile().modules["qol:character"].enabled, true)
    end)
  end)

h.test("a window without a size of its own gets the catalog size", function()
  with(nil, function(ns)
    switchOn(ns)
    tick(ns, "qol:bags", true)
    local box = _G.AnotherHUDQoLBags
    h.eq({ box._width, box._height }, { 380, 420 })
    h.eq(ns.Modules.get("qol:bags").defaultPosition, { point = "CENTER", x = 24, y = -24 })
  end)
end)

h.test("ticked and never moved: CharacterFrame keeps its own points (Review Focus 2)", function()
  with(nil, function(ns, _, frames)
    local hooks = countHooks()
    switchOn(ns)
    tick(ns, "character", true)
    ns.QoL.Windows.refreshAll()
    h.eq(frames.CharacterFrame._points, own("CharacterFrame"))
    h.eq(countSetPoint(frames.CharacterFrame), 0)
    h.eq(hooks[frames.CharacterFrame], nil)
  end)
end)

h.test("moved box: CharacterFrame is anchored CENTER to its box; Blizzard's own SetPoint puts it back on the box",
  function()
    with(nil, function(ns, _, frames, lem)
      local char = frames.CharacterFrame
      switchOn(ns)
      tick(ns, "character", true)
      move(ns, lem, "character", -300, 100)
      local box = _G.AnotherHUDQoLCharacter
      h.eq(char._points, onBox(box))
      char:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
      h.eq(char._points, onBox(box))
      h.eq(rawget(char, "ahudOrigPoints"), nil, "nothing written on Blizzard's frame")
    end)
  end)

h.test("a window that doesn't exist yet when moved is anchored once it appears (ADDON_LOADED) (Review Focus 1)",
  function()
    with(nil, function(ns, client, frames, lem)
      _G.CharacterFrame = nil
      switchOn(ns)
      tick(ns, "character", true)
      move(ns, lem, "character", -300, 100)
      _G.CharacterFrame = frames.CharacterFrame
      client.fire("ADDON_LOADED", "SomeoneElse")
      h.eq(frames.CharacterFrame._points, own("CharacterFrame"))
      client.fire("ADDON_LOADED", "Blizzard_CharacterUI")
      h.eq(frames.CharacterFrame._points, onBox(_G.AnotherHUDQoLCharacter))
    end)
  end)

h.test("the ADDON_LOADED watcher runs only while the switch is on", function()
  with(nil, function(ns, client, frames, lem)
    switchOn(ns)
    tick(ns, "character", true)
    move(ns, lem, "character", -300, 100)
    ns.EditMode.Checklist.toggle("qolwindows", false)
    h.eq(frames.CharacterFrame._points, own("CharacterFrame"))
    local calls = 0
    local orig = ns.QoL.Windows.refreshAll
    ns.QoL.Windows.refreshAll = function() calls = calls + 1; orig() end
    client.fire("ADDON_LOADED", "Blizzard_CharacterUI")
    h.eq(calls, 0)
    ns.QoL.Windows.refreshAll = orig
    switchOn(ns)
    h.eq(frames.CharacterFrame._points, onBox(_G.AnotherHUDQoLCharacter))
  end)
end)

h.test("unticking gives the window back and keeps its saved spot; ticking again anchors it there (Review Focus 4)",
  function()
    with(nil, function(ns, _, frames, lem)
      local char = frames.CharacterFrame
      switchOn(ns)
      tick(ns, "character", true)
      move(ns, lem, "character", -300, 100)
      tick(ns, "character", false)
      h.eq(char._points, own("CharacterFrame"))
      h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = -300, y = 100 })
      local box = _G.AnotherHUDQoLCharacter
      lem:fire("enter")
      h.eq(box:IsShown(), false, "an unticked window has no box in Edit Mode")
      lem:fire("exit")
      -- Blizzard moves it while unticked: left alone
      char:SetPoint("TOP", UIParent, "TOP", 20, -100)
      h.eq(char._points, { own("CharacterFrame")[1], { "TOP", UIParent, "TOP", 20, -100 } })
      tick(ns, "character", true)
      h.eq(char._points, onBox(box))
      h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = -300, y = 100 })
    end)
  end)

h.test("bags: pickShown picks the shown frame (combined first), which gives the box its size; both are moved",
  function()
    with(nil, function(ns, _, frames, lem)
      local combined, one = frames.ContainerFrameCombinedBags, frames.ContainerFrame1
      local entry = ns.Modules.get("qol:bags").entry
      combined._shown, one._shown = true, true
      h.eq(ns.QoL.Screen.frameOf(entry), combined)
      combined._shown, one._shown = false, true
      h.eq(ns.QoL.Screen.frameOf(entry), one)
      combined._shown, one._shown = false, false
      h.eq(ns.QoL.Screen.frameOf(entry), combined, "none shown: the first that exists")
      -- the box takes the shown frame's size
      combined._width, combined._height = 400, 500
      one._left, one._bottom, one._width, one._height = 1500, 100, 200, 300
      combined._shown, one._shown = false, true
      switchOn(ns)
      tick(ns, "bags", true)
      local box = _G.AnotherHUDQoLBags
      h.eq({ box._width, box._height }, { 200, 300 })
      move(ns, lem, "bags", 500, -200)
      h.eq(one._points, onBox(box))
      h.eq(combined._points, onBox(box))
    end)
  end)

h.test("bags: moved while ContainerFrame1 is shown, applied with neither shown, unticked: both get their own points back",
  function()
    with(nil, function(ns, _, frames, lem)
      local combined, one = frames.ContainerFrameCombinedBags, frames.ContainerFrame1
      combined._shown, one._shown = false, true
      switchOn(ns)
      tick(ns, "bags", true)
      move(ns, lem, "bags", 500, -200)
      local box = _G.AnotherHUDQoLBags
      h.eq(one._points, onBox(box))
      combined._shown, one._shown = false, false
      ns.QoL.Windows.refreshAll()
      h.eq(one._points, onBox(box))
      h.eq(combined._points, onBox(box))
      tick(ns, "bags", false)
      h.eq(one._points, own("ContainerFrame1"))
      h.eq(combined._points, own("ContainerFrameCombinedBags"))
    end)
  end)

h.test("bags: moved while the combined bag is shown, ContainerFrame1 sits on the box too (and is scaled)", function()
  with(nil, function(ns, _, frames, lem)
    local hooks = countHooks()
    local combined, one = frames.ContainerFrameCombinedBags, frames.ContainerFrame1
    combined._shown, one._shown = true, false
    switchOn(ns)
    tick(ns, "bags", true)
    move(ns, lem, "bags", 500, -200)
    local box = _G.AnotherHUDQoLBags
    h.eq(combined._points, onBox(box))
    h.eq(one._points, onBox(box))
    h.eq(hooks[combined], { SetPoint = 1 })
    h.eq(hooks[one], { SetPoint = 1 })
    -- opening separate bags: Blizzard places ContainerFrame1, it goes back on the box
    one._shown = true
    one:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -60, 90)
    h.eq(one._points, onBox(box))
    ns.Options.set("qol:bags", "scale", 80)
    h.eq(combined._scale, 0.8)
    h.eq(one._scale, 0.8)
    ns.EditMode.Checklist.toggle("qolwindows", false)
    h.eq(one._points, own("ContainerFrame1"))
    h.eq(combined._points, own("ContainerFrameCombinedBags"))
  end)
end)

h.test("the box's default spot is a copy of the cascade spot", function()
  with(nil, function(ns)
    switchOn(ns)
    tick(ns, "character", true)
    local spec = ns.Modules.get("qol:character")
    h.eq(spec.defaultPosition, spec.cascade)
    h.eq(spec.defaultPosition ~= spec.cascade, true, "not the same table")
  end)
end)

h.test("setChecked with an unknown id reports it and changes nothing", function()
  local errors = {}
  with({ geterrorhandler = function() return function(e) errors[#errors + 1] = e end end }, function(ns)
    switchOn(ns)
    tick(ns, "nope", true)
    tick(ns, "qol:zonetext", true)
    h.eq(#errors, 2)
    h.eq(tostring(errors[1]):find("nope", 1, true) ~= nil, true)
    h.eq(ns.DB.profile().modules["qol:nope"], nil)
    h.eq(ns.DB.profile().modules["qol:zonetext"], nil)
  end)
end)

h.test("frameOf without pickShown still answers the first frame that exists, shown or not", function()
  with(nil, function(ns, _, frames)
    frames.CharacterFrame._shown = false
    h.eq(ns.QoL.Screen.frameOf({ frames = { "Nope", "CharacterFrame", "ContainerFrame1" } }), frames.CharacterFrame)
  end)
end)

h.test("the child panel has Scale and no Hide", function()
  with(nil, function(ns, _, frames)
    local spec = ns.Modules.get("qol:character")
    h.eq(#spec.settings, 1)
    local section = spec.settings[1]
    h.eq(section.section, "Frame")
    h.eq(#section.controls, 1)
    h.eq(section.controls[1], { key = "scale", type = "slider", label = "Scale",
      tooltip = "Size of the frame, in percent.", min = 50, max = 150, step = 5 })
    switchOn(ns)
    tick(ns, "character", true)
    ns.Options.set("qol:character", "scale", 120)
    h.eq(frames.CharacterFrame._scale, 1.2)
    h.eq(frames.CharacterFrame:GetParent(), UIParent, "never parked")
    ns.Options.set("qol:character", "scale", 100)
    h.eq(frames.CharacterFrame._scale, 1)
  end)
end)

h.test("Character's box and its window wait for combat's end when CharacterFrame is protected", function()
  with(nil, function(ns, client, frames, lem)
    local char = frames.CharacterFrame
    char.IsProtected = function() return true end
    switchOn(ns)
    tick(ns, "character", true)
    local box = _G.AnotherHUDQoLCharacter
    client.setCombat(true)
    move(ns, lem, "character", -300, 100)
    h.eq(char._points, own("CharacterFrame"))
    lem:fire("enter")
    h.eq(box:IsShown(), false)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(char._points, onBox(box))
    h.eq(box:IsShown(), true)
  end)
end)

h.test("turned on while Edit Mode is open, the switch says to reopen Edit Mode", function()
  with(nil, function(ns, _, _, lem)
    local said = {}
    ns.Util.say = function(msg) said[#said + 1] = msg end
    switchOn(ns)
    h.eq(said, {})
    ns.EditMode.Checklist.toggle("qolwindows", false)
    lem:fire("enter")
    switchOn(ns)
    h.eq(said, { "Reopen Edit Mode to move it" })
    ns.EditMode.Checklist.toggle("qolwindows", false)
    h.eq(#said, 1, "not when turned off")
  end)
end)

h.test("one failing child does not stop Windows.refreshAll", function()
  local errors = {}
  with({ geterrorhandler = function() return function(e) errors[#errors + 1] = e end end },
    function(ns, _, frames, lem)
      switchOn(ns)
      tick(ns, "character", true)
      tick(ns, "bags", true)
      move(ns, lem, "bags", 500, -200)
      move(ns, lem, "character", -300, 100)
      frames.CharacterFrame.ClearAllPoints = function() error("ClearAllPoints failed") end
      frames.ContainerFrameCombinedBags:ClearAllPoints()
      ns.QoL.Windows.refreshAll()
      h.eq(frames.ContainerFrameCombinedBags._points, onBox(_G.AnotherHUDQoLBags))
      h.eq(#errors >= 1, true)
    end)
end)

h.test("group B's Screen.refreshAll leaves the windows alone", function()
  with(nil, function(ns, _, frames, lem)
    switchOn(ns)
    tick(ns, "character", true)
    move(ns, lem, "character", -300, 100)
    ns.Modules.setEnabled("qolwindows", false)
    ns.QoL.Screen.refreshAll()
    h.eq(frames.CharacterFrame._points, onBox(_G.AnotherHUDQoLCharacter))
  end)
end)

h.test("German window texts are translated", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  for _, text in ipairs({ "Windows", "Lets you move Blizzard's windows in Edit Mode and by dragging their title bar",
    "Character", "Bags", "Moves the character window", "Moves your bags" }) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
  end
  h.eq(ns.L["Windows"], "Fenster")
  for _, e in ipairs(ns.QoLCatalog.byGroup("windows")) do
    h.eq(ns.L[e.label] ~= e.label or e.id == "bank" or e.id == "quest", true, e.id .. " label translated") -- "Bank" and "Quest" are the same words in German
    h.eq(ns.L[e.tip] ~= e.tip, true, e.id .. " tip translated")
  end
end)

-- Records the moving calls on a Blizzard window (the only methods we may call
-- on it besides reading its rect).
local function recordMoves(f)
  f.moves = {}
  for _, m in ipairs({ "SetMovable", "StartMoving", "StopMovingOrSizing", "SetUserPlaced" }) do
    f[m] = function(_, ...) f.moves[#f.moves + 1] = { m, ... } end
  end
end

-- The window's own fields (not the fake's bookkeeping), to see none is added.
local function fieldsOf(f)
  local out = {}
  for k in pairs(f) do
    if type(k) == "string" and k:sub(1, 1) ~= "_" and k ~= "calls" then out[#out + 1] = k end
  end
  table.sort(out)
  return out
end

local function hasPoint(f, ...)
  local want = { "SetPoint", ... }
  for _, c in ipairs(f.calls) do
    local same = #c == #want
    for i = 1, #want do
      if c[i] ~= want[i] then same = false end
    end
    if same then return true end
  end
  return false
end

local function lastPoint(f)
  for i = #f.calls, 1, -1 do
    if f.calls[i][1] == "SetPoint" then return f.calls[i] end
  end
end

local function drag(handle)
  handle._scripts.OnMouseDown(handle, "LeftButton")
  handle._scripts.OnMouseUp(handle, "LeftButton")
end

h.test("switch on: each existing window gets a drag handle (ours, a child of the window) over its title bar",
  function()
    with(nil, function(ns, _, frames)
      local W = ns.QoL.Windows
      for _, name in ipairs(NAMES) do h.eq(W.handleOf(frames[name]), nil, name) end
      local before = {}
      for _, name in ipairs(NAMES) do before[name] = fieldsOf(frames[name]) end
      switchOn(ns)
      for _, name in ipairs(NAMES) do
        local win = frames[name]
        local handle = W.handleOf(win)
        h.eq(handle ~= nil, true, name)
        h.eq(handle ~= win, true)
        h.eq(handle:GetParent(), win, name)
        h.eq(hasPoint(handle, "TOPLEFT", win, "TOPLEFT", 0, 0), true, name)
        h.eq(hasPoint(handle, "TOPRIGHT", win, "TOPRIGHT", -30, 0), true, name)
        h.eq(handle._height, 24)
        h.eq(handle._mouse, true)
        h.eq(handle:IsShown(), true)
        h.eq(fieldsOf(win), before[name], "nothing set on Blizzard's window")
      end
      -- a refresh does not make a second handle
      local first = W.handleOf(frames.CharacterFrame)
      W.refreshAll()
      h.eq(W.handleOf(frames.CharacterFrame), first)
    end)
  end)

h.test("a window that appears later gets its handle on ADDON_LOADED", function()
  with(nil, function(ns, client, frames)
    _G.CharacterFrame = nil
    switchOn(ns)
    h.eq(ns.QoL.Windows.handleOf(frames.CharacterFrame), nil)
    _G.CharacterFrame = frames.CharacterFrame
    client.fire("ADDON_LOADED", "Blizzard_CharacterUI")
    h.eq(ns.QoL.Windows.handleOf(frames.CharacterFrame):GetParent(), frames.CharacterFrame)
  end)
end)

h.test("dragging the title bar moves the window (SetMovable, StartMoving, StopMovingOrSizing, SetUserPlaced(false))",
  function()
    with(nil, function(ns, _, frames)
      local char = frames.CharacterFrame
      recordMoves(char)
      char._left, char._bottom, char._width, char._height = 860, 440, 400, 400
      switchOn(ns)
      local handle = ns.QoL.Windows.handleOf(char)
      handle._scripts.OnMouseDown(handle, "RightButton")
      h.eq(char.moves, {}, "only the left button drags")
      handle._scripts.OnMouseDown(handle, "LeftButton")
      h.eq(char.moves, { { "SetMovable", true }, { "StartMoving" } })
      handle._scripts.OnMouseUp(handle, "LeftButton")
      h.eq(char.moves, { { "SetMovable", true }, { "StartMoving" }, { "StopMovingOrSizing" },
        { "SetUserPlaced", false } })
    end)
  end)

h.test("the drop saves the window's spot for the active layout, ticks its checkbox and anchors it to its box",
  function()
    with(nil, function(ns, _, frames, lem)
      local char = frames.CharacterFrame
      recordMoves(char)
      -- dropped with its centre at 1060, 640 on the 1920x1080 UIParent
      char._left, char._bottom, char._width, char._height = 860, 440, 400, 400
      switchOn(ns)
      h.eq(ns.Modules.isEnabled("qol:character"), false)
      drag(ns.QoL.Windows.handleOf(char))
      h.eq(ns.Modules.isEnabled("qol:character"), true)
      h.eq(ns.DB.profile().modules["qol:character"].enabled, true)
      h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = 100, y = 100 })
      local box = _G.AnotherHUDQoLCharacter
      h.eq(lem:has(box), true)
      h.eq(lastPoint(box), { "SetPoint", "CENTER", UIParent, "CENTER", 100, 100 })
      h.eq(char._points, onBox(box))
      -- a second drag moves the spot, the box stays the same
      char._left = 760
      drag(ns.QoL.Windows.handleOf(char))
      h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = 0, y = 100 })
      h.eq(_G.AnotherHUDQoLCharacter, box)
      h.eq(lastPoint(box), { "SetPoint", "CENTER", UIParent, "CENTER", 0, 100 })
    end)
  end)

h.test("bags: every bag frame gets a handle; a drop from any of them saves the one Bags spot", function()
  with(nil, function(ns, _, frames)
    local combined, one = frames.ContainerFrameCombinedBags, frames.ContainerFrame1
    recordMoves(combined)
    recordMoves(one)
    combined._shown, one._shown = false, true
    one._left, one._bottom, one._width, one._height = 1500, 100, 200, 300
    switchOn(ns)
    local W = ns.QoL.Windows
    h.eq(W.handleOf(combined) ~= nil and W.handleOf(one) ~= nil, true)
    h.eq(W.handleOf(combined) ~= W.handleOf(one), true)
    drag(W.handleOf(one))
    h.eq(one.moves[2], { "StartMoving" })
    h.eq(combined.moves, {})
    h.eq(ns.db.positions.Modern["qol:bags"], { point = "CENTER", x = 640, y = -290 })
    local box = _G.AnotherHUDQoLBags
    h.eq(one._points, onBox(box))
    h.eq(combined._points, onBox(box))
  end)
end)

h.test("in combat a drag does not start (no StartMoving) (Review Focus 3)", function()
  with(nil, function(ns, client, frames)
    local char = frames.CharacterFrame
    recordMoves(char)
    char._left, char._bottom, char._width, char._height = 860, 440, 400, 400
    switchOn(ns)
    client.setCombat(true)
    drag(ns.QoL.Windows.handleOf(char))
    h.eq(char.moves, {})
    h.eq(ns.db.positions.Modern, nil)
    h.eq(ns.Modules.isEnabled("qol:character"), false)
  end)
end)

h.test("switch off: the handles are hidden and ignore the mouse", function()
  with(nil, function(ns, _, frames)
    local char = frames.CharacterFrame
    recordMoves(char)
    switchOn(ns)
    local handle = ns.QoL.Windows.handleOf(char)
    ns.EditMode.Checklist.toggle("qolwindows", false)
    h.eq(handle:IsShown(), false)
    h.eq(handle._mouse, false)
    switchOn(ns)
    h.eq(handle:IsShown(), true)
    h.eq(handle._mouse, true)
  end)
end)

h.test("Reset all windows clears every window's spot in the active layout only; windows go back to Blizzard (Review Focus 5)",
  function()
    with(nil, function(ns, _, frames, lem)
      switchOn(ns)
      tick(ns, "character", true)
      tick(ns, "bags", true)
      move(ns, lem, "character", -300, 100)
      move(ns, lem, "bags", 500, -200)
      ns.db.positions["Layout 2"] = { ["qol:character"] = { point = "CENTER", x = 1, y = 2 } }
      ns.QoL.Windows.resetAll()
      h.eq(ns.db.positions.Modern["qol:character"], nil)
      h.eq(ns.db.positions.Modern["qol:bags"], nil)
      h.eq(ns.db.positions["Layout 2"]["qol:character"], { point = "CENTER", x = 1, y = 2 })
      for _, name in ipairs(NAMES) do h.eq(frames[name]._points, own(name), name) end
      -- the boxes are back at their cascade spots, the windows stay ticked
      h.eq(lastPoint(_G.AnotherHUDQoLCharacter), { "SetPoint", "CENTER", UIParent, "CENTER", 0, 0 })
      h.eq(lastPoint(_G.AnotherHUDQoLBags), { "SetPoint", "CENTER", UIParent, "CENTER", 24, -24 })
      h.eq(ns.Modules.isEnabled("qol:character"), true)
    end)
  end)

h.test("German drag and reset texts are translated", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  for _, text in ipairs({ "Move in Edit Mode", "Reset all windows" }) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
  end
  h.eq(ns.L["Move in Edit Mode"], "Im Bearbeitungsmodus bewegen")
  h.eq(ns.L["Reset all windows"], "Fenster zurücksetzen")
end)

h.test("German window labels fit 24 glyphs", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  for _, text in ipairs({ "Windows", "Character", "Bags", "Reset all windows" }) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
    h.eq(ns.Options.glyphs(ns.L[text]) <= 24, true, ns.L[text])
  end
end)

local function countMoves(f, name)
  local n = 0
  for _, m in ipairs(f.moves) do
    if m[1] == name then n = n + 1 end
  end
  return n
end

h.test("a drop that ends in combat leaves the window where it was dropped; it is anchored there after combat",
  function()
    with(nil, function(ns, client, frames, lem)
      local char = frames.CharacterFrame
      recordMoves(char)
      switchOn(ns)
      tick(ns, "character", true)
      move(ns, lem, "character", -300, 100)
      local box = _G.AnotherHUDQoLCharacter
      h.eq(char._points, onBox(box))
      local handle = ns.QoL.Windows.handleOf(char)
      handle._scripts.OnMouseDown(handle, "LeftButton")
      -- the client moved it: Blizzard-free points where it was dropped
      char._points = { { "TOPLEFT", UIParent, "BOTTOMLEFT", 860, 840 } }
      char._left, char._bottom, char._width, char._height = 860, 440, 400, 400
      client.setCombat(true)
      local before = countSetPoint(char)
      handle._scripts.OnMouseUp(handle, "LeftButton")
      h.eq(countMoves(char, "StopMovingOrSizing"), 1, "an unprotected window stops at once")
      h.eq(countSetPoint(char), before, "not pinned to the box's old spot")
      h.eq(char._points, { { "TOPLEFT", UIParent, "BOTTOMLEFT", 860, 840 } })
      h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = -300, y = 100 })
      client.setCombat(false)
      client.fire("PLAYER_REGEN_ENABLED")
      h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = 100, y = 100 })
      h.eq(lastPoint(box), { "SetPoint", "CENTER", UIParent, "CENTER", 100, 100 })
      h.eq(char._points, onBox(box))
    end)
  end)

h.test("a protected window dropped in combat is stopped and saved after combat", function()
  with(nil, function(ns, client, frames)
    local char = frames.CharacterFrame
    recordMoves(char)
    char._left, char._bottom, char._width, char._height = 860, 440, 400, 400
    switchOn(ns)
    local handle = ns.QoL.Windows.handleOf(char)
    handle._scripts.OnMouseDown(handle, "LeftButton")
    char.IsProtected = function() return true end
    client.setCombat(true)
    handle._scripts.OnMouseUp(handle, "LeftButton")
    h.eq(countMoves(char, "StopMovingOrSizing"), 0)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(countMoves(char, "StopMovingOrSizing"), 1)
    h.eq(ns.db.positions.Modern["qol:character"], { point = "CENTER", x = 100, y = 100 })
  end)
end)

h.test("the handle hidden mid-drag stops the move and saves nothing", function()
  with(nil, function(ns, _, frames)
    local char = frames.CharacterFrame
    recordMoves(char)
    switchOn(ns)
    local handle = ns.QoL.Windows.handleOf(char)
    handle._scripts.OnMouseDown(handle, "LeftButton")
    h.eq(ns.QoL.Windows.isDragging(char), true)
    handle._scripts.OnHide(handle)
    h.eq(countMoves(char, "StopMovingOrSizing"), 1)
    h.eq(ns.QoL.Windows.isDragging(char), false)
    h.eq(ns.db.positions.Modern, nil)
    -- a late mouse up does nothing more
    handle._scripts.OnMouseUp(handle, "LeftButton")
    h.eq(countMoves(char, "StopMovingOrSizing"), 1)
    -- hidden while not dragging: nothing
    handle._scripts.OnHide(handle)
    h.eq(countMoves(char, "StopMovingOrSizing"), 1)
  end)
end)

h.test("the switch turned off mid-drag stops the move", function()
  with(nil, function(ns, _, frames)
    local char = frames.CharacterFrame
    recordMoves(char)
    switchOn(ns)
    local handle = ns.QoL.Windows.handleOf(char)
    handle._scripts.OnMouseDown(handle, "LeftButton")
    ns.EditMode.Checklist.toggle("qolwindows", false)
    h.eq(countMoves(char, "StopMovingOrSizing"), 1)
    h.eq(ns.QoL.Windows.isDragging(char), false)
    h.eq(ns.db.positions.Modern, nil)
  end)
end)

h.test("Blizzard's SetPoint mid-drag does not pull the window back to its box; the drop anchors it", function()
  with(nil, function(ns, _, frames, lem)
    local one = frames.ContainerFrame1
    recordMoves(one)
    frames.ContainerFrameCombinedBags._shown, one._shown = false, true
    switchOn(ns)
    tick(ns, "bags", true)
    move(ns, lem, "bags", 500, -200)
    local box = _G.AnotherHUDQoLBags
    local handle = ns.QoL.Windows.handleOf(one)
    handle._scripts.OnMouseDown(handle, "LeftButton")
    -- UpdateContainerFrameAnchors while dragging
    one:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -60, 90)
    -- the hook left it alone (it would have cleared it back to the box alone)
    h.eq(one._points, { onBox(box)[1], { "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -60, 90 } })
    one._left, one._bottom, one._width, one._height = 1500, 100, 200, 300
    handle._scripts.OnMouseUp(handle, "LeftButton")
    h.eq(one._points, onBox(box))
    -- not dragging: the hook puts it back on the box as before
    one:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -60, 90)
    h.eq(one._points, onBox(box))
  end)
end)

h.test("SetMovable is given back on switch off", function()
  with(nil, function(ns, _, frames)
    local char = frames.CharacterFrame
    recordMoves(char)
    char.IsMovable = function() return false end
    switchOn(ns)
    local handle = ns.QoL.Windows.handleOf(char)
    drag(handle)
    drag(handle)
    h.eq(char.moves[1], { "SetMovable", true })
    char.moves = {}
    ns.EditMode.Checklist.toggle("qolwindows", false)
    h.eq(char.moves, { { "SetMovable", false } })
    -- a second off changes nothing more
    ns.QoL.Windows.refreshAll()
    h.eq(char.moves, { { "SetMovable", false } })
  end)
end)

h.test("each window box's Edit Mode panel has Reset all windows after Settings, wired to resetAll", function()
  local buttons = {}
  with(nil, function(ns)
    local lem = fakeLem()
    function lem:AddFrameSettingsButtons(frame, list) buttons[frame] = list end
    switchOn(ns)
    ns.EditMode.Glue.registerAll(lem)
    tick(ns, "character", true)
    tick(ns, "bags", true)
    local resets = 0
    local orig = ns.QoL.Windows.resetAll
    ns.QoL.Windows.resetAll = function() resets = resets + 1 end
    for _, name in ipairs({ "AnotherHUDQoLCharacter", "AnotherHUDQoLBags" }) do
      local list = buttons[_G[name]]
      h.eq(#list, 2, name)
      h.eq(list[1].text, "Settings")
      h.eq(list[2].text, "Reset all windows")
      list[2].click()
    end
    ns.QoL.Windows.resetAll = orig
    h.eq(resets, 2)
  end)
end)

h.test("world map: while maximized it is neither anchored to its box nor dragged; windowed it is both",
  function()
    with(nil, function(ns, _, frames, lem)
      local map = frames.WorldMapFrame
      recordMoves(map)
      map._left, map._bottom, map._width, map._height = 860, 440, 400, 400
      switchOn(ns)
      tick(ns, "worldmap", true)
      move(ns, lem, "worldmap", -300, 100)
      local box = _G.AnotherHUDQoLWorldmap
      h.eq(map._points, onBox(box), "windowed: anchored")
      -- maximized: Blizzard places it; our hook leaves it there
      map._maximized = true
      map:ClearAllPoints()
      map:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 0, 0)
      h.eq(map._points, { { "TOPLEFT", UIParent, "TOPLEFT", 0, 0 } }, "maximized: not re-anchored")
      ns.QoL.Windows.refreshAll()
      h.eq(map._points, { { "TOPLEFT", UIParent, "TOPLEFT", 0, 0 } }, "maximized: apply leaves it")
      local handle = ns.QoL.Windows.handleOf(map)
      drag(handle)
      h.eq(map.moves, {}, "maximized: no drag")
      -- windowed again: Blizzard's SetPoint brings it back to the box
      map._maximized = false
      map:ClearAllPoints()
      map:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
      h.eq(map._points, onBox(box), "windowed again: anchored")
      drag(handle)
      h.eq(map.moves, { { "SetMovable", true }, { "StartMoving" }, { "StopMovingOrSizing" },
        { "SetUserPlaced", false } }, "windowed: drag")
    end)
  end)

h.test("world map ticked while maximized moves to its box when it is windowed again", function()
  with(nil, function(ns, _, frames, lem)
    local map = frames.WorldMapFrame
    map._maximized = true
    switchOn(ns)
    tick(ns, "worldmap", true)
    move(ns, lem, "worldmap", -300, 100)
    h.eq(map._points, own("WorldMapFrame"), "maximized: left alone")
    map._maximized = false
    map:ClearAllPoints()
    map:SetPoint("CENTER", UIParent, "CENTER", 5, 5)
    h.eq(map._points, onBox(_G.AnotherHUDQoLWorldmap), "windowed again: anchored")
  end)
end)

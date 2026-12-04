local h = ...
local fakes = dofile("tests/fakes.lua")

-- QoL screen elements (QoL/Screen.lua, `qolscreen` in QoL/QoL.lua): our
-- Edit Mode boxes (placeholders) for Blizzard frames Edit Mode leaves out,
-- and their Hide through the parking engine (QoL/Systems.lua).

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/DB.lua", "Core/Modules.lua",
  "Core/Combat.lua", "Core/Options.lua", "Core/QoLCatalog.lua", "Core/QoLDiscover.lua", "Core/QoLScreenRules.lua",
  "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua", "EditMode/Checklist.lua", "EditMode/System.lua",
  "QoL/Systems.lua", "QoL/Screen.lua", "QoL/QoL.lua" }

local TYPES = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" }

-- Blizzard frames of the screen catalog that exist in this fake client;
-- every other one is missing.
local NAMES = { "CompactRaidFrameManager", "ZoneTextFrame", "SubZoneTextFrame", "UIErrorsFrame" }
local MISSING = { "VehicleSeatIndicator", "UIWidgetTopCenterContainerFrame", "AlertFrame", "ReadyCheckFrame",
  "RolePollPopup", "BNToastFrame", "TicketStatusFrame" }

-- A fake LibEditMode that records the frames added and fires callbacks.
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

-- Runs fn(ns, client, frames, lem) with a fake client, LibEditMode and the
-- frames above (parented to UIParent); `extra` adds globals.
local function with(extra, fn)
  local client = fakes.client{}
  local lem = fakeLem()
  local frames = {}
  local globals = { LibStub = fakes.libstub({ LibEditMode = lem }) }
  for _, name in ipairs(NAMES) do
    local f = fakes.frame(name)
    f._parent = UIParent
    frames[name] = f
    globals[name] = f
  end
  for _, name in ipairs(MISSING) do globals[name] = fakes.NIL end
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    ns.Util.say = function() end
    fn(ns, client, frames, lem)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function switchOn(ns)
  ns.EditMode.Checklist.toggle("qolscreen", true)
end

local function children(ns)
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.parent == "qolscreen" then out[#out + 1] = spec end
  end
  return out
end

h.test("the switch and its children are defined as specified", function()
  with(nil, function(ns)
    local group = ns.Modules.get("qolscreen")
    h.eq(group.label, "Screen elements")
    h.eq(group.kind, "misc")
    h.eq(group.qol, true)
    h.eq(group.defaultEnabled, false)
    h.eq(group.tooltip, "Adds Edit Mode boxes to move and hide frames Edit Mode leaves out")
    h.eq(group.needsReload, nil)
    h.eq(#children(ns), #ns.QoLCatalog.byGroup("screen"))
    local child = ns.Modules.get("qol:zonetext")
    h.eq(child.parent, "qolscreen")
    h.eq(child.entry.id, "zonetext")
    h.eq(child.defaults, { hide = false, scale = 100 })
    h.eq(type(child.create), "function")
    h.eq(type(child.apply), "function")
    h.eq(type(child.onEditMode), "function")
    local section = child.settings[1]
    h.eq(section.section, "Frame")
    h.eq(section.controls[1], { key = "hide", type = "checkbox", label = "Hide",
      tooltip = "Moves or hides the zone and subzone text" })
    h.eq(section.controls[2], { key = "scale", type = "slider", label = "Scale",
      tooltip = "Size of the frame, in percent.", min = 50, max = 150, step = 5 })
    h.eq(ns.Modules.canHide(child), false)
  end)
end)

h.test("the switch is off by default; no placeholder, no hook", function()
  with(nil, function(ns, _, _, lem)
    h.eq(ns.Modules.isEnabled("qolscreen"), false)
    ns.EditMode.Glue.registerAll(lem)
    h.eq(rawget(_G, "AnotherHUDQoLRaidmanager"), nil)
    h.eq(#lem.frames, 0)
    ns.Options.set("qol:zonetext", "hide", true)
    ns.QoL.Systems.refreshAll()
    h.eq(ns.QoL.Systems.hooked(), false)
  end)
end)

h.test("switch on: each child gets a placeholder on UIParent, registered with the library, hidden outside Edit Mode",
  function()
    with(nil, function(ns, _, frames, lem)
      local zone = frames.ZoneTextFrame
      zone._left, zone._bottom, zone._width, zone._height = 710, 800, 400, 80
      h.eq(ns.EditMode.Checklist.toggle("qolscreen", true), false)
      local box = _G.AnotherHUDQoLZonetext
      h.eq(box ~= nil, true)
      h.eq(box:GetParent(), UIParent)
      h.eq(box._mouse, false)
      h.eq(lem:has(box), true)
      h.eq(box:IsShown(), false)
      local spec = ns.Modules.get("qol:zonetext")
      h.eq(spec.frame, box)
      h.eq({ box._width, box._height }, { 400, 80 }, "the live frame's size")
      h.eq(spec.defaultPosition, ns.QoLScreenRules.defaultPosition(
        { left = 710, bottom = 800, width = 400, height = 80 }, 1920, 1080))
      h.eq(spec.defaultPosition, { point = "CENTER", x = -50, y = 300 })
      -- without a size of its own: the catalog size
      local raid = _G.AnotherHUDQoLRaidmanager
      h.eq({ raid._width, raid._height }, { 200, 140 })
      for _, child in ipairs(children(ns)) do
        h.eq(child.frame ~= nil, true, child.id)
        h.eq(lem:has(child.frame), true, child.id)
      end
      h.eq(rawget(zone, "ahudPlaceholder"), nil, "nothing written on Blizzard's frame")
    end)
  end)

h.test("the placeholder spot is read in UIParent units", function()
  with(nil, function(ns, _, frames)
    local errors = frames.UIErrorsFrame
    errors._left, errors._bottom, errors._width, errors._height = 100, 200, 300, 50
    errors.GetEffectiveScale = function() return 1.5 end
    local parent = rawget(_G, "UIParent")
    parent.GetEffectiveScale = function() return 0.75 end
    switchOn(ns)
    local box = _G.AnotherHUDQoLErrors
    h.eq({ box._width, box._height }, { 600, 100 })
    h.eq(ns.Modules.get("qol:errors").defaultPosition, { point = "CENTER", x = 200 + 300 - 960, y = 400 + 50 - 540 })
  end)
end)

h.test("a child whose Blizzard frame is missing still gets a placeholder (catalog size, CENTER) and no error",
  function()
    local errors = {}
    with({ geterrorhandler = function() return function(e) errors[#errors + 1] = e end end }, function(ns)
      switchOn(ns)
      local box = _G.AnotherHUDQoLVehicleseat
      h.eq(box ~= nil, true)
      h.eq({ box._width, box._height }, { 128, 128 })
      h.eq(ns.Modules.get("qol:vehicleseat").defaultPosition, { point = "CENTER", x = 0, y = 0 })
      ns.Options.set("qol:vehicleseat", "hide", true)
      ns.QoL.Screen.refreshAll()
      h.eq(errors, {})
      h.eq(ns.QoL.Screen.frameOf(ns.Modules.get("qol:vehicleseat").entry), nil)
    end)
  end)

h.test("frameOf answers the first of the entry's frames that exists", function()
  with(nil, function(ns, _, frames)
    h.eq(ns.QoL.Screen.frameOf({ frames = { "Nope", "ZoneTextFrame" } }), frames.ZoneTextFrame)
    h.eq(ns.QoL.Screen.frameOf({ frames = { "Nope" } }), nil)
  end)
end)

h.test("in Edit Mode the placeholder shows its label; with Hide on, the label ends in (hidden)", function()
  with(nil, function(ns, _, _, lem)
    switchOn(ns)
    local box = _G.AnotherHUDQoLZonetext
    local label = ns.QoL.Screen.labelOf(ns.Modules.get("qol:zonetext"))
    lem:fire("enter")
    h.eq(box:IsShown(), true)
    h.eq(label:GetText(), ns.L["Zone text"])
    ns.Options.set("qol:zonetext", "hide", true)
    h.eq(label:GetText(), ns.L["Zone text"] .. " " .. ns.L["(hidden)"])
    lem:fire("exit")
    h.eq(box:IsShown(), false)
  end)
end)

h.test("Hide parks the frame and its also-frames outside Edit Mode and gives them back in Edit Mode", function()
  with(nil, function(ns, _, frames, lem)
    switchOn(ns)
    ns.Options.set("qol:zonetext", "hide", true)
    local hidden = _G.AnotherHUDQoLHidden
    h.eq(frames.ZoneTextFrame:GetParent(), hidden)
    h.eq(frames.SubZoneTextFrame:GetParent(), hidden)
    lem:fire("enter")
    h.eq(frames.ZoneTextFrame:GetParent(), UIParent)
    h.eq(frames.SubZoneTextFrame:GetParent(), UIParent)
    lem:fire("exit")
    h.eq(frames.ZoneTextFrame:GetParent(), hidden)
    ns.Options.set("qol:zonetext", "hide", false)
    h.eq(frames.ZoneTextFrame:GetParent(), UIParent)
    h.eq(frames.SubZoneTextFrame:GetParent(), UIParent)
  end)
end)

h.test("Hide works with Hide in Edit Mode (qolsystems) off", function()
  with(nil, function(ns, _, frames)
    h.eq(ns.Modules.isEnabled("qolsystems"), false)
    switchOn(ns)
    ns.Options.set("qol:errors", "hide", true)
    h.eq(frames.UIErrorsFrame:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("Hide on the raid manager waits for combat's end", function()
  with(nil, function(ns, client, frames)
    switchOn(ns)
    client.setCombat(true)
    ns.DB.profile().modules["qol:raidmanager"] = { hide = true }
    ns.QoL.Screen.apply(ns.Modules.get("qol:raidmanager"))
    h.eq(frames.CompactRaidFrameManager:GetParent(), UIParent)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(frames.CompactRaidFrameManager:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("switch off gives hidden frames back and hides the placeholders", function()
  with(nil, function(ns, _, frames, lem)
    switchOn(ns)
    ns.Options.set("qol:zonetext", "hide", true)
    ns.Options.set("qol:errors", "hide", true)
    lem:fire("enter")
    h.eq(_G.AnotherHUDQoLZonetext:IsShown(), true)
    lem:fire("exit")
    h.eq(frames.ZoneTextFrame:GetParent(), _G.AnotherHUDQoLHidden)
    lem:fire("enter")
    h.eq(ns.EditMode.Checklist.toggle("qolscreen", false), false)
    h.eq(_G.AnotherHUDQoLZonetext:IsShown(), false)
    lem:fire("exit")
    h.eq(frames.ZoneTextFrame:GetParent(), UIParent)
    h.eq(frames.SubZoneTextFrame:GetParent(), UIParent)
    h.eq(frames.UIErrorsFrame:GetParent(), UIParent)
    for _, child in ipairs(children(ns)) do
      h.eq(child.frame:IsShown(), false, child.id)
    end
    -- on again: no reload, the same placeholders, Hide back
    h.eq(ns.EditMode.Checklist.toggle("qolscreen", true), false)
    h.eq(frames.ZoneTextFrame:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("a Blizzard_* ADDON_LOADED while only qolscreen is on refreshes screen entries and does not discover",
  function()
    with(nil, function(ns, client)
      switchOn(ns)
      local calls = 0
      ns.QoL.discover = function() calls = calls + 1 end
      ns.DB.profile().modules["qol:vehicleseat"] = { hide = true }
      local seat = fakes.frame("VehicleSeatIndicator")
      seat._parent = UIParent
      _G.VehicleSeatIndicator = seat
      client.fire("ADDON_LOADED", "SomeoneElse")
      h.eq(seat:GetParent(), UIParent)
      client.fire("ADDON_LOADED", "Blizzard_VehicleUI")
      h.eq(seat:GetParent(), _G.AnotherHUDQoLHidden)
      h.eq(calls, 0)
      ns.EditMode.Checklist.toggle("qolscreen", false)
      h.eq(seat:GetParent(), UIParent)
    end)
  end)

h.test("one failing child does not stop Screen.refreshAll", function()
  local errors = {}
  with({ geterrorhandler = function() return function(e) errors[#errors + 1] = e end end }, function(ns, _, frames)
    switchOn(ns)
    local orig = frames.CompactRaidFrameManager.SetParent
    frames.CompactRaidFrameManager.SetParent = function() error("SetParent failed") end
    ns.DB.profile().modules["qol:raidmanager"] = { hide = true }
    ns.DB.profile().modules["qol:errors"] = { hide = true }
    ns.QoL.Screen.refreshAll()
    h.eq(frames.UIErrorsFrame:GetParent(), _G.AnotherHUDQoLHidden)
    h.eq(#errors >= 1, true)
    frames.CompactRaidFrameManager.SetParent = orig
  end)
end)

-- Move and scale (Task 3).

local unpack = unpack or rawget(table, "unpack")

-- Gives a fake frame real anchors and scale: SetPoint keeps one point per
-- anchor point (and is still recorded in calls), ClearAllPoints drops them,
-- GetNumPoints / GetPoint(i) read them, SetScale keeps _scale. `points` are
-- the frame's own points to start with.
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

-- Counts the hooksecurefunc hooks per frame and method: hooks[frame][name].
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

-- Moves the child's placeholder as the library does (no snap: the
-- placeholder has no rect in the fake).
local function move(ns, lem, id, x, y)
  local spec = ns.Modules.get("qol:" .. id)
  lem.callbacks[spec.frame](spec.frame, "Modern", "CENTER", x, y)
  return spec
end

-- The library's Reset Position: our move callback with the default.
local function reset(ns, lem, id)
  local spec = ns.Modules.get("qol:" .. id)
  local d = spec.defaultPosition
  lem.callbacks[spec.frame](spec.frame, "Modern", d.point, d.x, d.y)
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

h.test("not moved: Blizzard's frame keeps its own points and no SetPoint hook goes in", function()
  with(nil, function(ns, _, frames, lem)
    local hooks = countHooks()
    local errors = geometry(frames.UIErrorsFrame, { { "TOP", UIParent, "TOP", 0, -122 } })
    switchOn(ns)
    ns.EditMode.Glue.registerAll(lem)
    ns.QoL.Screen.refreshAll()
    h.eq(errors._points, { { "TOP", UIParent, "TOP", 0, -122 } })
    h.eq(countSetPoint(errors), 0)
    h.eq(hooks[errors], nil)
  end)
end)

h.test("moved: the frame is anchored CENTER to CENTER on its placeholder", function()
  with(nil, function(ns, _, frames, lem)
    local hooks = countHooks()
    local errors = geometry(frames.UIErrorsFrame, { { "TOP", UIParent, "TOP", 0, -122 } })
    switchOn(ns)
    move(ns, lem, "errors", 300, 200)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
    h.eq(hooks[errors], { SetPoint = 1 })
    -- a second move: no second hook
    move(ns, lem, "errors", 310, 200)
    h.eq(hooks[errors], { SetPoint = 1 })
    h.eq(rawget(errors, "ahudOrigPoints"), nil, "nothing written on Blizzard's frame")
  end)
end)

h.test("Blizzard's own SetPoint on a moved frame puts it back on the placeholder (once, no recursion)", function()
  with(nil, function(ns, _, frames, lem)
    local errors = geometry(frames.UIErrorsFrame, { { "TOP", UIParent, "TOP", 0, -122 } })
    switchOn(ns)
    move(ns, lem, "errors", 300, 200)
    local before = countSetPoint(errors)
    errors:SetPoint("TOP", UIParent, "TOP", 0, -50)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
    h.eq(countSetPoint(errors) - before, 2, "Blizzard's call and ours")
  end)
end)

h.test("Reset Position gives back exactly the points the frame had before the first move", function()
  with(nil, function(ns, _, frames, lem)
    local own = { { "TOPLEFT", UIParent, "TOPLEFT", 10, -20 }, { "BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -30, 40 } }
    local errors = geometry(frames.UIErrorsFrame, { own[1], own[2] })
    switchOn(ns)
    move(ns, lem, "errors", 300, 200)
    move(ns, lem, "errors", 320, 210)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
    reset(ns, lem, "errors")
    h.eq(errors._points, own)
    -- the hook stays but does nothing now
    errors:SetPoint("TOP", UIParent, "TOP", 0, -50)
    h.eq(errors._points[#errors._points], { "TOP", UIParent, "TOP", 0, -50 })
    -- moved again: the points recorded anew, and given back on the next reset
    local now = { own[1], own[2], { "TOP", UIParent, "TOP", 0, -50 } }
    move(ns, lem, "errors", 300, 200)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
    reset(ns, lem, "errors")
    h.eq(errors._points, now)
  end)
end)

h.test("Reset Position deletes the saved spot; a changed default next session keeps Blizzard's frame; a move anchors it", function()
  with(nil, function(ns, _, frames, lem)
    local own = { { "TOP", UIParent, "TOP", 0, -122 } }
    local errors = geometry(frames.UIErrorsFrame, { own[1] })
    switchOn(ns)
    move(ns, lem, "errors", 300, 200)
    reset(ns, lem, "errors")
    local spec = ns.Modules.get("qol:errors")
    h.eq(ns.db.positions.Modern["qol:errors"], nil)
    h.eq(ns.EditMode.Glue.isMoved(spec), false)
    h.eq(errors._points, own)
    -- next session: Blizzard's spot (the default) shifted a little
    spec.defaultPosition = { point = "CENTER", x = spec.defaultPosition.x + 1, y = spec.defaultPosition.y - 2 }
    lem:fire("layout", "Modern", 1)
    h.eq(ns.EditMode.Glue.isMoved(spec), false)
    h.eq(errors._points, own)
    move(ns, lem, "errors", 300, 200)
    h.eq(ns.EditMode.Glue.isMoved(spec), true)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
  end)
end)

h.test("a layout without a saved spot gives the frame back; switching back anchors it again", function()
  with(nil, function(ns, _, frames, lem)
    local own = { { "TOP", UIParent, "TOP", 0, -122 } }
    local errors = geometry(frames.UIErrorsFrame, { own[1] })
    switchOn(ns)
    move(ns, lem, "errors", 300, 200)
    lem.active = "Layout 2"
    lem:fire("layout", "Layout 2", 3)
    h.eq(errors._points, own)
    lem.active = "Modern"
    lem:fire("layout", "Modern", 1)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
  end)
end)

h.test("scale 150 sets the frame's scale to 1.5; back to 100 restores the scale it had", function()
  with(nil, function(ns, _, frames)
    local errors = geometry(frames.UIErrorsFrame)
    errors._left, errors._bottom, errors._width, errors._height = 100, 200, 300, 50
    errors._scale = 0.9
    switchOn(ns)
    local box = _G.AnotherHUDQoLErrors
    h.eq({ box._width, box._height }, { 300, 50 })
    ns.Options.set("qol:errors", "scale", 150)
    h.eq(errors._scale, 1.5)
    h.eq(box._scale, nil, "the placeholder's own scale stays 1")
    h.eq({ box._width, box._height }, { 450, 75 })
    ns.Options.set("qol:errors", "scale", 50)
    h.eq(errors._scale, 0.5)
    h.eq({ box._width, box._height }, { 150, 25 })
    ns.Options.set("qol:errors", "scale", 100)
    h.eq(errors._scale, 0.9)
    h.eq({ box._width, box._height }, { 300, 50 })
  end)
end)

h.test("the raid manager (protected) moves and scales only after combat; UIErrorsFrame moves at once in combat",
  function()
    with(nil, function(ns, client, frames, lem)
      local raid = geometry(frames.CompactRaidFrameManager, { { "TOPLEFT", UIParent, "TOPLEFT", -7, -140 } })
      local errors = geometry(frames.UIErrorsFrame, { { "TOP", UIParent, "TOP", 0, -122 } })
      switchOn(ns)
      client.setCombat(true)
      move(ns, lem, "raidmanager", 300, 200)
      ns.DB.profile().modules["qol:raidmanager"] = { scale = 120 }
      ns.QoL.Screen.apply(ns.Modules.get("qol:raidmanager"))
      h.eq(raid._points, { { "TOPLEFT", UIParent, "TOPLEFT", -7, -140 } })
      h.eq(raid._scale, nil)
      move(ns, lem, "errors", 300, 200)
      h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
      client.setCombat(false)
      client.fire("PLAYER_REGEN_ENABLED")
      h.eq(raid._points, onBox(_G.AnotherHUDQoLRaidmanager))
      h.eq(raid._scale, 1.2)
    end)
  end)

h.test("a frame that appears later (ADDON_LOADED) is anchored to its moved placeholder", function()
  with(nil, function(ns, client, _, lem)
    switchOn(ns)
    move(ns, lem, "vehicleseat", 300, 200)
    local seat = geometry(fakes.frame("VehicleSeatIndicator"), { { "TOPRIGHT", UIParent, "TOPRIGHT", -100, -200 } })
    seat._parent = UIParent
    _G.VehicleSeatIndicator = seat
    client.fire("ADDON_LOADED", "Blizzard_VehicleUI")
    h.eq(seat._points, onBox(_G.AnotherHUDQoLVehicleseat))
    reset(ns, lem, "vehicleseat")
    h.eq(seat._points, { { "TOPRIGHT", UIParent, "TOPRIGHT", -100, -200 } })
  end)
end)

h.test("switch off: moved and scaled frames get their points and scale back; hooks stay but do nothing", function()
  with(nil, function(ns, _, frames, lem)
    local hooks = countHooks()
    local own = { { "TOP", UIParent, "TOP", 0, -122 } }
    local errors = geometry(frames.UIErrorsFrame, { own[1] })
    local zone = geometry(frames.ZoneTextFrame, { { "CENTER", UIParent, "CENTER", 0, 300 } })
    switchOn(ns)
    move(ns, lem, "errors", 300, 200)
    ns.Options.set("qol:zonetext", "scale", 80)
    h.eq(zone._scale, 0.8)
    h.eq(ns.EditMode.Checklist.toggle("qolscreen", false), false)
    h.eq(errors._points, own)
    h.eq(zone._scale, 1)
    h.eq(zone._points, { { "CENTER", UIParent, "CENTER", 0, 300 } }, "never moved, never touched")
    errors:SetPoint("BOTTOM", UIParent, "BOTTOM", 0, 50)
    h.eq(errors._points, { own[1], { "BOTTOM", UIParent, "BOTTOM", 0, 50 } })
    h.eq(hooks[errors], { SetPoint = 1 })
    h.eq(hooks[zone], nil)
    -- on again: anchored and scaled again, no second hook
    ns.EditMode.Checklist.toggle("qolscreen", true)
    h.eq(errors._points, onBox(_G.AnotherHUDQoLErrors))
    h.eq(zone._scale, 0.8)
    h.eq(hooks[errors], { SetPoint = 1 })
  end)
end)

h.test("turned on while Edit Mode is open, the switch says to reopen Edit Mode", function()
  with(nil, function(ns, _, _, lem)
    local said = {}
    ns.Util.say = function(msg) said[#said + 1] = msg end
    switchOn(ns)
    h.eq(said, {})
    ns.EditMode.Checklist.toggle("qolscreen", false)
    lem:fire("enter")
    switchOn(ns)
    h.eq(said, { "Reopen Edit Mode to move it" })
    ns.EditMode.Checklist.toggle("qolscreen", false)
    h.eq(#said, 1, "not when turned off")
  end)
end)

-- Counts the placeholder's SetSize / Show / Hide calls (SetSize still sizes).
local function watchBox(box)
  local seen = { SetSize = 0, Show = 0, Hide = 0 }
  for name in pairs(seen) do
    local orig = box[name]
    box[name] = function(self, ...)
      seen[name] = seen[name] + 1
      return orig(self, ...)
    end
  end
  return seen
end

h.test("in combat the moved raid manager's placeholder is not touched until combat ends; zone text's is", function()
  with(nil, function(ns, client, frames, lem)
    geometry(frames.CompactRaidFrameManager, { { "TOPLEFT", UIParent, "TOPLEFT", -7, -140 } })
    geometry(frames.ZoneTextFrame)
    switchOn(ns)
    move(ns, lem, "raidmanager", 300, 200)
    local raidBox, zoneBox = _G.AnotherHUDQoLRaidmanager, _G.AnotherHUDQoLZonetext
    h.eq(frames.CompactRaidFrameManager._points, onBox(raidBox))
    local raidSeen, zoneSeen = watchBox(raidBox), watchBox(zoneBox)
    client.setCombat(true)
    -- a Blizzard_* addon loads: every placeholder is refreshed
    client.fire("ADDON_LOADED", "Blizzard_SomethingUI")
    h.eq(raidSeen, { SetSize = 0, Show = 0, Hide = 0 })
    h.eq(zoneSeen.Hide >= 1, true, "zone text's placeholder at once")
    -- a scale change in combat
    ns.DB.profile().modules["qol:raidmanager"] = { scale = 150 }
    ns.DB.profile().modules["qol:zonetext"] = { scale = 150 }
    ns.QoL.Screen.apply(ns.Modules.get("qol:raidmanager"))
    ns.QoL.Screen.apply(ns.Modules.get("qol:zonetext"))
    h.eq(raidSeen, { SetSize = 0, Show = 0, Hide = 0 })
    h.eq({ raidBox._width, raidBox._height }, { 200, 140 })
    h.eq({ zoneBox._width, zoneBox._height }, { 750, 150 }, "zone text grows at once")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq({ raidBox._width, raidBox._height }, { 300, 210 })
    h.eq(raidSeen.Hide >= 1, true)
    h.eq(raidBox:IsShown(), false)
    h.eq(frames.CompactRaidFrameManager._scale, 1.5)
  end)
end)

h.test("scale also applies to the entry's also-frames (restored to their own); they are not moved", function()
  with(nil, function(ns, _, frames, lem)
    local zone = geometry(frames.ZoneTextFrame, { { "CENTER", UIParent, "CENTER", 0, 300 } })
    local sub = geometry(frames.SubZoneTextFrame, { { "TOP", zone, "BOTTOM", 0, 0 } })
    sub._scale = 0.95
    switchOn(ns)
    ns.Options.set("qol:zonetext", "scale", 120)
    h.eq(zone._scale, 1.2)
    h.eq(sub._scale, 1.2)
    move(ns, lem, "zonetext", 100, 100)
    h.eq(zone._points, onBox(_G.AnotherHUDQoLZonetext))
    h.eq(sub._points, { { "TOP", zone, "BOTTOM", 0, 0 } }, "not moved")
    ns.Options.set("qol:zonetext", "scale", 100)
    h.eq(zone._scale, 1)
    h.eq(sub._scale, 0.95)
    ns.Options.set("qol:zonetext", "scale", 70)
    ns.EditMode.Checklist.toggle("qolscreen", false)
    h.eq(sub._scale, 0.95)
  end)
end)

h.test("German screen element texts are translated", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  for _, text in ipairs({ "Screen elements", "Adds Edit Mode boxes to move and hide frames Edit Mode leaves out",
    "(hidden)", "Frame", "Scale", "Size of the frame, in percent." }) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
  end
  h.eq(ns.L["Screen elements"], "Bildschirmelemente")
  h.eq(ns.L["(hidden)"], "(ausgeblendet)")
end)

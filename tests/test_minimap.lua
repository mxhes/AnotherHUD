local h = ...
local fakes = dofile("tests/fakes.lua")

-- The minimap module (Map/Minimap.lua) loaded from the .toc and started
-- through Core.init with a fake client, a fake LibEditMode, a fake Blizzard
-- Minimap (mask, zoom, anchors) and a fake MinimapCluster.

local BLIZZARD = { "PlayerFrame", "PlayerCastingBarFrame", "TargetFrame", "FocusFrame", "PetFrame",
  "PartyFrame", "CompactPartyFrame", "BossTargetFrameContainer",
  "StatusTrackingBarManager", "MainStatusTrackingBarContainer", "SecondaryStatusTrackingBarContainer" }

local function fakeLem()
  local lem = { SettingType = { Checkbox = 1, Slider = 2, Dropdown = 3, Divider = 4 }, callbacks = {}, frames = {} }
  function lem:AddFrame(frame) self.frames[#self.frames + 1] = frame end
  function lem:AddFrameSettings() end
  function lem:AddFrameSettingsButtons() end
  -- as the real library: every registered callback runs, in order
  function lem:RegisterCallback(name, fn)
    local prev = self.callbacks[name]
    self.callbacks[name] = prev and function(...) prev(...); fn(...) end or fn
  end
  function lem:GetActiveLayoutName() return "Modern" end
  return lem
end

-- Blizzard's map: inside the cluster, CENTER on the cluster's TOP, 140 px.
local function fakeMinimap(cluster)
  local m = fakes.frame("Minimap")
  m._parent, m._width, m._height, m._zoom = cluster, 140, 140, 0
  m.GetNumPoints = function() return 1 end
  m.GetPoint = function() return "CENTER", cluster, "TOP", 9, -92 end
  m.SetMaskTexture = function(self, p) self._mask = p end
  m.GetZoom = function(self) return self._zoom end
  m.SetZoom = function(self, z) self._zoom = z end
  m.GetZoomLevels = function() return 6 end
  -- Blizzard's children of the map (Minimap.xml): zoom buttons and their
  -- hover area; EnableMouse is recorded.
  for _, key in ipairs({ "ZoomIn", "ZoomOut", "ZoomHitArea" }) do
    local c = fakes.frame()
    c.EnableMouse = function(self, on) self._mouse = on end
    m[key] = c
  end
  return m
end

-- Blizzard's art and buttons on MinimapBackdrop (a child of the map).
local function fakeBackdrop()
  local backdrop = fakes.frame("MinimapBackdrop")
  backdrop.ExternalEventURLButton = fakes.frame()
  return {
    MinimapBackdrop = backdrop,
    MinimapCompassTexture = fakes.frame("MinimapCompassTexture"),
    MinimapCompassTextureUnderlay = fakes.frame("MinimapCompassTextureUnderlay"),
    ExpansionLandingPageMinimapButton = fakes.frame("ExpansionLandingPageMinimapButton"),
  }
end

-- Runs fn(ns, client, map, cluster) after Core.init. opts.shape: a
-- GetMinimapShape another addon defined first; opts.off: the module is
-- turned off in the saved profile before start.
local function withMap(opts, fn)
  opts = opts or {}
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 42,
    health = 100, healthMax = 100, isPlayer = true } })
  local cluster = fakes.frame("MinimapCluster")
  local map = fakeMinimap(cluster)
  if opts.wheel then map._scripts.OnMouseWheel = opts.wheel end
  local globals = {
    LibStub = fakes.libstub({ LibEditMode = fakeLem(), ["LibDBIcon-1.0"] = opts.libdbicon }),
    AddonCompartmentFrame = opts.compartment or fakes.NIL,
    AnotherHUDDB = opts.saved or fakes.NIL, AnotherHUDCharDB = fakes.NIL, EditModeManagerFrame = fakes.NIL,
    Minimap = map, MinimapCluster = cluster,
    GetMinimapShape = opts.shape or fakes.NIL,
  }
  local backdrop = fakeBackdrop()
  for k, v in pairs(backdrop) do globals[k] = v end
  -- The elements' client: zone, PvP type, realm time, clock CVars, map
  -- position, pending invites; panel openers record into r.calls.
  local r = { zone = "Elwynn Forest", pvp = "friendly", hour = 14, minute = 5, cvars = {}, mapID = 1429,
    x = 0.421, y = 0.658, invites = 0, calls = {} }
  for k, v in pairs(opts.state or {}) do r[k] = v end
  local function record(name) return function(...) r.calls[#r.calls + 1] = name .. table.concat({ ... }, ",") end end
  -- WoW's global date() (plain Lua only has os.date)
  globals.date = os.date
  globals.GetMinimapZoneText = function() return r.zone end
  globals.GetZonePVPInfo = function() return r.pvp end
  globals.C_PvP = fakes.NIL
  globals.GetGameTime = function() return r.hour, r.minute end
  globals.GetCVarBool = function(name) return r.cvars[name] end
  globals.C_Map = {
    GetBestMapForUnit = function() return r.mapID end,
    GetPlayerMapPosition = function()
      if r.x == nil then return nil end
      return { GetXY = function() return r.x, r.y end }
    end,
  }
  globals.C_Calendar = { GetNumPendingInvites = function() return r.invites end }
  globals.ToggleCalendar = record("calendar")
  globals.ToggleWorldMap = record("worldmap")
  globals.TimeManager_Toggle = record("clock")
  globals.C_AddOns = { LoadAddOn = record("load:") }
  -- Blizzard's corner buttons (camelot Minimap.xml / QueueStatusFrame.xml):
  -- each with two anchors, its own size and its art regions; r.mail,
  -- r.tracking, r.queue. opts.noQueue / opts.noTracking leave one out.
  local function button(home, w, hgt, keys)
    local f = fakes.frame()
    f._parent, f._width, f._height = home, w, hgt
    f.points = { { "TOPLEFT", home, "TOPLEFT", 1, -1 }, { "BOTTOMRIGHT", home, "BOTTOMRIGHT", -1, 1 } }
    f.GetNumPoints = function(self) return #self.points end
    f.GetPoint = function(self, i) return table.unpack and table.unpack(self.points[i]) or unpack(self.points[i]) end
    for _, k in ipairs(keys) do
      f[k] = fakes.frame()
      f[k]._parent = f
    end
    return f
  end
  cluster.IndicatorFrame = fakes.frame()
  r.mail = button(cluster.IndicatorFrame, 32, 24, { "MailIcon" })
  cluster.IndicatorFrame.MailFrame = r.mail
  if not opts.noTracking then
    r.tracking = button(cluster, 17, 17, { "Background", "Button" })
    r.tracking.Button.StateTexture, r.tracking.Button.AddTexture = fakes.frame(), fakes.frame()
    r.tracking.Button.StateTexture._parent = r.tracking.Button
    r.tracking.Button.AddTexture._parent = r.tracking.Button
    cluster.Tracking = r.tracking
  end
  if opts.noQueue then
    globals.QueueStatusButton = fakes.NIL
  else
    r.queue = button(fakes.frame("UIParent"), 45, 45, { "Eye", "Highlight" })
    globals.QueueStatusButton = r.queue
  end
  opts.r = r
  if opts.off then
    globals.AnotherHUDDB = { profileKeys = {}, profiles = { Default = { modules = { minimap = { enabled = false } } } } }
  end
  for _, name in ipairs(BLIZZARD) do globals[name] = fakes.frame(name) end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    fn(ns, client, map, cluster, backdrop, r)
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end

local function lastPoint(f)
  local p
  for _, c in ipairs(f.calls) do if c[1] == "SetPoint" then p = c end end
  return p
end

-- The edge of the default skin (Modern).
local function edge(ns)
  return ns.UnitLayout.edgeWidth(ns.Theme.skins.modern.border)
end

h.test("the minimap module registers with Edit Mode and the checklist", function()
  withMap({}, function(ns)
    local spec = ns.Modules.get("minimap")
    h.eq(spec.kind, "misc")
    h.eq(spec.label, "Minimap")
    h.eq(spec.defaultPosition, { point = "TOPRIGHT", x = -16, y = -40 })
    h.eq(spec.frame:GetName(), "AnotherHUDMinimap")
    h.eq({ spec.frame._width, spec.frame._height }, { 180, 180 })
    local listed = false
    for _, e in ipairs(ns.EditMode.Checklist.entries()) do if e.id == "minimap" then listed = true end end
    h.eq(listed, true, "listed in the checklist")
    h.eq(ns.Options.get("minimap", "shape"), "Square")
    h.eq(ns.Options.get("minimap", "wheelZoom"), true)
  end)
end)

h.test("Blizzard's map moves into our frame", function()
  withMap({}, function(ns, _, map)
    local frame, e = ns.Modules.get("minimap").frame, edge(ns)
    h.eq(map:GetParent(), frame)
    h.eq(lastPoint(map), { "SetPoint", "TOPLEFT", frame, "TOPLEFT", e, -e })
    h.eq({ map._width, map._height }, { 180 - 2 * e, 180 - 2 * e })
    ns.Options.set("minimap", "size", 240)
    h.eq({ frame._width, frame._height }, { 240, 240 })
    h.eq({ map._width, map._height }, { 240 - 2 * e, 240 - 2 * e })
  end)
end)

h.test("Blizzard's cluster is hidden", function()
  withMap({}, function(_, _, map, cluster)
    h.eq(cluster:IsShown(), false)
    h.eq(cluster:GetParent() ~= nil and cluster:GetParent() ~= UIParent, true, "parked")
    h.eq(map:GetParent() ~= cluster, true, "map moved out first")
  end)
end)

h.test("the shape sets the mask", function()
  withMap({}, function(ns, _, map)
    local spec = ns.Modules.get("minimap")
    h.eq(map._mask, "Interface\\Buttons\\WHITE8x8")
    h.eq(spec.panel.frame:IsShown(), true, "square panel")
    ns.Options.set("minimap", "shape", "Round")
    h.eq(map._mask, ns.Theme.textures.disc)
    h.eq(spec.panel.frame:IsShown(), false, "no square panel when round")
  end)
end)

h.test("round shows the skin ring, square the panel", function()
  withMap({}, function(ns)
    local spec = ns.Modules.get("minimap")
    h.eq(spec.panel.frame:IsShown(), true, "square: panel")
    h.eq(spec.ring.frame:IsShown(), false, "square: no ring")
    ns.Options.set("minimap", "shape", "Round")
    h.eq(spec.panel.frame:IsShown(), false, "round: no panel")
    h.eq(spec.ring.frame:IsShown(), true, "round: ring")
    local outer = spec.ring.lines[1]
    h.eq(lastPoint(outer), { "SetPoint", "CENTER", spec.ring.frame, "TOPLEFT", 90, -90 })
    h.eq(outer._width, 180)
    ns.Options.set("minimap", "size", 240)
    h.eq(lastPoint(outer), { "SetPoint", "CENTER", spec.ring.frame, "TOPLEFT", 120, -120 })
    h.eq(outer._width, 240)
  end)
end)

h.test("Modern map: ring inset on Round, Inter texts", function()
  withMap({}, function(ns)
    local spec = ns.Modules.get("minimap")
    ns.Options.set("minimap", "skin", "Modern")
    h.eq(spec.edge, 1, "square: the 1 px rounded edge")
    h.eq(spec.zone._font[1], ns.Theme.fontFiles.inter)
    h.eq(spec.clock._font[1], ns.Theme.fontFiles.inter)
    ns.Options.set("minimap", "shape", "Round")
    h.eq(spec.edge, 2, "round: the 2 px ring")
    h.eq(ns.Theme.colorToHex(spec.ring.lines[1]._color), "3a4566")
    ns.Options.set("minimap", "skin", "Classic")
    h.eq(spec.edge, 4)
    h.eq(spec.zone._font[1], ns.Theme.fonts.file)
  end)
end)

h.test("Graphite is the default; a profile saved before keeps Classic", function()
  withMap({}, function(ns)
    h.eq(ns.Options.get("minimap", "skin"), "Graphite")
    h.eq(ns.Options.get("player", "skin"), "Graphite")
    h.eq(ns.Options.get("tracking", "skin"), "Graphite")
    h.eq(ns.Modules.get("minimap").defaults.skin, "Graphite")
    h.eq(ns.Modules.get("tracking").defaults.skin, "Graphite")
  end)
  withMap({ saved = { version = 1, profiles = { Default = { modules = { target = { skin = "Slate" } } } } } },
    function(ns)
      h.eq(ns.Options.get("minimap", "skin"), "Classic")
      h.eq(ns.Options.get("player", "skin"), "Classic")
      h.eq(ns.Options.get("target", "skin"), "Slate")
      h.eq(ns.db.version, 3)
    end)
end)

h.test("the ring sits below the map", function()
  withMap({}, function(ns)
    local spec = ns.Modules.get("minimap")
    h.eq(spec.ring.frame:GetFrameLevel(), spec.frame:GetFrameLevel() or 0)
    h.eq(spec.ring.portrait:IsShown(), false, "no portrait in the ring")
  end)
end)

h.test("Blizzard setting its own mask is undone", function()
  withMap({}, function(ns, client, map)
    map:SetMaskTexture("ui-hud-minimap-frame-generic-mask")
    h.eq(map._mask, "Interface\\Buttons\\WHITE8x8", "ours again at once")
    client.setCombat(true)
    map:SetMaskTexture("ui-hud-minimap-frame-generic-mask")
    h.eq(map._mask, "ui-hud-minimap-frame-generic-mask", "nothing in combat")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(map._mask, "Interface\\Buttons\\WHITE8x8", "ours after combat")
    ns.EditMode.Checklist.toggle("minimap", false)
    map:SetMaskTexture("ui-hud-minimap-frame-generic-mask")
    h.eq(map._mask, "ui-hud-minimap-frame-generic-mask", "off: Blizzard's stays")
  end)
end)

-- Seen on Forever 2026-11-28: after login the map had Blizzard's mask again
-- without our SetMaskTexture hook firing; closing Edit Mode fixed it.
h.test("entering the world puts our mask back", function()
  withMap({}, function(ns, client, map)
    ns.Options.set("minimap", "shape", "Round")
    map._mask = "ui-hud-minimap-frame-generic-mask" -- set by the client, no hook
    client.fire("PLAYER_ENTERING_WORLD")
    h.eq(map._mask, ns.Theme.textures.disc)
  end)
end)

h.test("Blizzard's ring and buttons on the map are hidden", function()
  withMap({}, function(_, _, map, _, b)
    h.eq(b.MinimapCompassTexture._alpha, 0, "ring art")
    h.eq(b.MinimapCompassTextureUnderlay._alpha, 0, "ring underlay")
    -- the zoom buttons stay shown (Blizzard's wheel clicks them) but unseen
    -- and not clickable
    for _, key in ipairs({ "ZoomIn", "ZoomOut", "ZoomHitArea" }) do
      h.eq(map[key]._alpha, 0, key .. " unseen")
      h.eq(map[key]._mouse, false, key .. " no mouse")
    end
    for _, f in ipairs({ b.ExpansionLandingPageMinimapButton, b.MinimapBackdrop.ExternalEventURLButton }) do
      h.eq(f:IsShown(), false, "button hidden")
      f:Show()
      h.eq(f:IsShown(), false, "stays hidden")
      f:SetShown(true)
      h.eq(f:IsShown(), false, "stays hidden after SetShown")
    end
  end)
end)

h.test("a shape change in combat waits", function()
  withMap({}, function(ns, client, map)
    client.setCombat(true)
    ns.Options.set("minimap", "shape", "Round")
    h.eq(map._mask, "Interface\\Buttons\\WHITE8x8")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(map._mask, ns.Theme.textures.disc)
  end)
end)

h.test("Blizzard re-parenting the map is undone", function()
  withMap({}, function(ns, client, map)
    local frame, e = ns.Modules.get("minimap").frame, edge(ns)
    map:SetParent(UIParent)
    h.eq(map:GetParent(), frame, "back at once out of combat")
    map:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
    h.eq(lastPoint(map), { "SetPoint", "TOPLEFT", frame, "TOPLEFT", e, -e })
    client.setCombat(true)
    map:SetParent(UIParent)
    h.eq(map:GetParent(), UIParent, "nothing in combat")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(map:GetParent(), frame, "back after combat")
  end)
end)

h.test("the wheel zooms within range", function()
  withMap({}, function(ns, _, map)
    local wheel = map._scripts.OnMouseWheel
    h.eq(type(wheel), "function", "wheel script")
    wheel(map, 1)
    h.eq(map._zoom, 1)
    wheel(map, -1)
    h.eq(map._zoom, 0)
    wheel(map, -1)
    h.eq(map._zoom, 0, "not below 0")
    map._zoom = 5
    wheel(map, 1)
    h.eq(map._zoom, 5, "not past the last level")
    ns.Options.set("minimap", "wheelZoom", false)
    map._zoom = 2
    wheel(map, 1)
    h.eq(map._zoom, 2, "off: nothing")
  end)
end)

h.test("Blizzard's own wheel handler zooms instead of ours", function()
  local calls = 0
  withMap({ wheel = function() calls = calls + 1 end }, function(ns, _, map)
    local wheel = map._scripts.OnMouseWheel
    wheel(map, 1)
    h.eq(calls, 1, "Blizzard's handler ran")
    h.eq(map._zoom, 0, "no second step of ours")
    ns.Options.set("minimap", "wheelZoom", false)
    wheel(map, 1)
    h.eq(calls, 1, "off: nothing")
    ns.Options.set("minimap", "wheelZoom", true)
    ns.EditMode.Checklist.toggle("minimap", false)
    wheel(map, 1)
    h.eq(calls, 2, "module off: Blizzard's wheel as before")
  end)
end)

h.test("GetMinimapShape answers the shape and is not overwritten", function()
  withMap({}, function(ns, client)
    client.fire("PLAYER_LOGIN")
    h.eq(GetMinimapShape(), "SQUARE")
    ns.Options.set("minimap", "shape", "Round")
    h.eq(GetMinimapShape(), "ROUND")
  end)
  local theirs = function() return "CORNER-TOPLEFT" end
  withMap({ shape = theirs }, function(_, client)
    client.fire("PLAYER_LOGIN")
    h.eq(GetMinimapShape, theirs)
  end)
end)

h.test("turned off, the map goes back to Blizzard", function()
  withMap({}, function(ns, _, map, cluster)
    local spec = ns.Modules.get("minimap")
    ns.EditMode.Checklist.toggle("minimap", false)
    h.eq(spec.frame:IsShown(), false)
    h.eq(map:GetParent(), cluster)
    h.eq(lastPoint(map), { "SetPoint", "CENTER", cluster, "TOP", 9, -92 })
    h.eq({ map._width, map._height }, { 140, 140 })
    h.eq(map._mask, "ui-hud-minimap-frame-generic-mask")
    map:SetParent(UIParent)
    h.eq(map:GetParent(), UIParent, "no re-parenting while off")
  end)
  withMap({ off = true }, function(ns, _, map, cluster)
    h.eq(ns.Modules.get("minimap").frame, nil, "not built when off at login")
    h.eq(cluster:IsShown(), true, "cluster stays")
    h.eq(map:GetParent(), cluster, "map stays")
  end)
end)

local function elements(ns)
  return ns.Modules.get("minimap")
end

h.test("the zone name shows above the map in its PvP color", function()
  withMap({}, function(ns, client, _, _, _, r)
    local spec = elements(ns)
    h.eq(spec.zone:GetText(), "Elwynn Forest")
    local c = ns.MinimapRules.zoneColor("friendly")
    h.eq(spec.zone._textColor, { c[1], c[2], c[3], nil })
    h.eq(lastPoint(spec.zone), { "SetPoint", "BOTTOM", spec.frame, "TOP", 0, 4 })
    r.zone, r.pvp = "Stormwind City", "sanctuary"
    client.fire("ZONE_CHANGED_NEW_AREA")
    h.eq(spec.zone:GetText(), "Stormwind City")
    c = ns.MinimapRules.zoneColor("sanctuary")
    h.eq(spec.zone._textColor, { c[1], c[2], c[3], nil })
  end)
  withMap({ state = { zone = fakes.secret("Hidden"), pvp = 7 } }, function(ns)
    local spec = elements(ns)
    h.eq(spec.zone:GetText(), "")
    local c = ns.MinimapRules.zoneColor(nil)
    h.eq(spec.zone._textColor, { c[1], c[2], c[3], nil })
  end)
end)

h.test("the clock follows Blizzard's clock settings", function()
  withMap({ state = { cvars = { timeMgrUseMilitaryTime = true } } }, function(ns, _, _, _, _, r)
    local spec = elements(ns)
    h.eq(spec.clock:GetText(), "14:05")
    h.eq(lastPoint(spec.clock), { "SetPoint", "TOP", spec.frame, "BOTTOM", -14, -4 })
    r.cvars.timeMgrUseMilitaryTime = false
    r.minute = 6
    local tick = spec.elements._scripts.OnUpdate
    tick(spec.elements, 0.5)
    h.eq(spec.clock:GetText(), "14:05", "not before a second")
    tick(spec.elements, 0.5)
    h.eq(spec.clock:GetText(), "2:06 PM")
    r.cvars.timeMgrUseLocalTime = true
    tick(spec.elements, 1)
    local t = date("*t")
    h.eq(spec.clock:GetText(), ns.MinimapRules.clockText(t.hour, t.min, false))
  end)
end)

h.test("coordinates are off by default and empty without a position", function()
  withMap({}, function(ns, _, _, _, _, r)
    local spec = elements(ns)
    h.eq(spec.coords:IsShown(), false)
    ns.Options.set("minimap", "showCoords", true)
    h.eq(spec.coords:IsShown(), true)
    h.eq(spec.coords:GetText(), "42.1, 65.8")
    h.eq(lastPoint(spec.coords), { "SetPoint", "TOP", spec.frame, "BOTTOM", 0, -22 })
    local tick = spec.elements._scripts.OnUpdate
    r.mapID = nil
    tick(spec.elements, 0.2)
    h.eq(spec.coords:GetText(), "")
    r.mapID, r.x = 1429, nil
    tick(spec.elements, 0.2)
    h.eq(spec.coords:GetText(), "")
  end)
end)

h.test("the calendar badge glows with pending invites", function()
  withMap({}, function(ns, client, _, _, _, r)
    local spec = elements(ns)
    local cal = spec.calendar
    h.eq(cal.glow:IsShown(), false)
    h.eq(cal.icon._texture, ns.Theme.textures.calendar)
    h.eq(lastPoint(cal.button), { "SetPoint", "CENTER", spec.frame, "BOTTOM", 20, -11 })
    h.eq(cal.button._width, 18)
    r.invites = 2
    client.fire("CALENDAR_UPDATE_PENDING_INVITES")
    h.eq(cal.glow:IsShown(), true)
    r.invites = 0
    client.fire("CALENDAR_UPDATE_PENDING_INVITES")
    h.eq(cal.glow:IsShown(), false)
    cal.button._scripts.OnClick(cal.button, "LeftButton")
    h.eq(r.calls, { "calendar" })
    client.setCombat(true)
    cal.button._scripts.OnClick(cal.button, "LeftButton")
    h.eq(r.calls, { "calendar" }, "nothing in combat")
  end)
end)

h.test("clicks open Blizzard's panels out of combat", function()
  withMap({}, function(ns, client, _, _, _, r)
    local spec = elements(ns)
    spec.zoneButton._scripts.OnClick(spec.zoneButton, "LeftButton")
    spec.clockButton._scripts.OnClick(spec.clockButton, "LeftButton")
    h.eq(r.calls, { "worldmap", "load:Blizzard_TimeManager", "clock" })
    client.setCombat(true)
    spec.zoneButton._scripts.OnClick(spec.zoneButton, "LeftButton")
    spec.clockButton._scripts.OnClick(spec.clockButton, "LeftButton")
    h.eq(#r.calls, 3, "nothing in combat")
  end)
end)

h.test("each element turns off on its own", function()
  withMap({}, function(ns)
    local spec = elements(ns)
    for _, pair in ipairs({ { "showZone", spec.zone }, { "showClock", spec.clock },
      { "showCalendar", spec.calendar.button } }) do
      h.eq(pair[2]:IsShown(), true, pair[1] .. " on")
      ns.Options.set("minimap", pair[1], false)
      h.eq(pair[2]:IsShown(), false, pair[1] .. " off")
    end
    h.eq(spec.zoneButton:IsShown(), false, "zone click area off with it")
    h.eq(spec.elements._scripts.OnUpdate, nil, "no clock, no coordinates: no OnUpdate")
    ns.Options.set("minimap", "showCoords", true)
    h.eq(type(spec.elements._scripts.OnUpdate), "function", "coordinates on: OnUpdate back")
    ns.EditMode.Checklist.toggle("minimap", false)
    h.eq(spec.elements._scripts.OnUpdate, nil, "module off: no OnUpdate")
  end)
end)

h.test("texts and badge follow the frame at any size", function()
  withMap({}, function(ns)
    local spec = elements(ns)
    ns.Options.set("minimap", "size", 240)
    h.eq(lastPoint(spec.zone), { "SetPoint", "BOTTOM", spec.frame, "TOP", 0, 4 })
    h.eq(lastPoint(spec.clock), { "SetPoint", "TOP", spec.frame, "BOTTOM", -14, -4 })
    h.eq(lastPoint(spec.calendar.button), { "SetPoint", "CENTER", spec.frame, "BOTTOM", 20, -11 })
    h.eq(spec.zone._font[2], 12)
    h.eq(spec.clock._font[2], 11)
    h.eq(spec.calendar.button._width, 18)
  end)
end)


-- Minimap Plan 3: Blizzard's mail, group finder eye and tracking on the
-- map's corners.

local function centre(f)
  local p = lastPoint(f)
  return { p[2], p[4], math.floor(p[5] * 1000 + 0.5) / 1000, math.floor(p[6] * 1000 + 0.5) / 1000 }
end

h.test("mail, queue and tracking sit on the corners", function()
  withMap({}, function(ns, _, _, _, _, r)
    local spec = ns.Modules.get("minimap")
    local hidden = ns.Map.Corner.hidden
    h.eq(centre(r.mail), { "CENTER", "TOPLEFT", 16, -16 })
    h.eq(centre(r.queue), { "CENTER", "TOPLEFT", 164, -16 })
    h.eq(centre(r.tracking), { "CENTER", "TOPLEFT", 164, -164 })
    h.eq(lastPoint(r.mail)[3], spec.frame)
    for _, f in ipairs({ r.mail, r.queue, r.tracking }) do
      h.eq(f:GetParent():GetParent(), spec.elements)
      h.eq({ f._width, f._height }, { 20, 20 })
    end
    h.eq(r.mail.MailIcon:GetParent(), hidden)
    h.eq(r.queue.Eye:GetParent(), hidden)
    h.eq(r.queue.Highlight:GetParent(), hidden)
    h.eq(r.tracking.Background:GetParent(), hidden)
    h.eq(r.tracking.Button.StateTexture:GetParent(), hidden)
    h.eq(r.tracking.Button.AddTexture:GetParent(), hidden)
    h.eq(r.tracking:IsShown(), true, "tracking shown while taken")
    h.eq(spec.corners.queue.badge.icon._color, { 0.45, 0.85, 1, 1 })
  end)
end)

h.test("round corners sit on the rim and follow the size", function()
  withMap({}, function(ns, _, _, _, _, r)
    ns.Options.set("minimap", "shape", "Round")
    ns.Options.set("minimap", "size", 240)
    h.eq(centre(r.mail), { "CENTER", "TOPLEFT", 29.333, -29.333 })
    h.eq(centre(r.tracking), { "CENTER", "TOPLEFT", 210.667, -210.667 })
    h.eq(r.mail._width, 20)
  end)
end)

h.test("Blizzard moving the eye puts it back", function()
  withMap({}, function(ns, client, map, _, _, r)
    r.queue:SetPoint("CENTER", map, "TOPRIGHT", 0, 0)
    h.eq(centre(r.queue), { "CENTER", "TOPLEFT", 164, -16 })
    client.setCombat(true)
    r.queue:SetPoint("CENTER", map, "TOPRIGHT", 0, 0)
    h.eq(lastPoint(r.queue)[3], map, "nothing in combat")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(centre(r.queue), { "CENTER", "TOPLEFT", 164, -16 })
  end)
end)

h.test("each corner can be turned off", function()
  withMap({}, function(ns, _, _, cluster, _, r)
    local hidden = ns.Map.Corner.hidden
    ns.Options.set("minimap", "showMail", false)
    h.eq(r.mail:GetParent(), hidden)
    ns.Options.set("minimap", "showTracking", false)
    h.eq(r.tracking:GetParent(), hidden)
    ns.Options.set("minimap", "showQueue", false)
    h.eq(r.queue:GetParent(), r.queue.points[1][2], "the eye goes back to Blizzard")
    h.eq(r.queue.Eye:GetParent(), r.queue)
    ns.Options.set("minimap", "showMail", true)
    h.eq(r.mail:GetParent():GetParent(), ns.Modules.get("minimap").elements)
    h.eq(cluster.IndicatorFrame ~= nil, true)
  end)
end)

h.test("module off gives Blizzard its buttons back, on again takes them once", function()
  withMap({}, function(ns, _, _, cluster, _, r)
    local spec = ns.Modules.get("minimap")
    local badge = spec.corners.mail.badge
    ns.EditMode.Checklist.toggle("minimap", false)
    h.eq(r.mail:GetParent(), cluster.IndicatorFrame)
    h.eq(r.mail.MailIcon:GetParent(), r.mail)
    h.eq(r.tracking:GetParent(), cluster)
    h.eq(r.queue.Eye:GetParent(), r.queue)
    h.eq({ r.mail._width, r.mail._height }, { 32, 24 })
    h.eq(badge.button:IsShown(), false)
    ns.EditMode.Checklist.toggle("minimap", true)
    h.eq(r.mail:GetParent():GetParent(), spec.elements)
    h.eq(spec.corners.mail.badge, badge, "no second badge")
  end)
end)

h.test("a missing Blizzard button leaves its corner empty", function()
  withMap({ noQueue = true, noTracking = true }, function(ns, _, _, _, _, r)
    local spec = ns.Modules.get("minimap")
    h.eq(r.mail:GetParent():GetParent(), spec.elements)
    h.eq(spec.corners.queue.badge, nil)
    h.eq(spec.corners.tracking.badge, nil)
  end)
end)


-- Minimap Plan 4: the addon container in the bottom left corner.

local function addonButton(name, rel)
  local b = fakes.frame(name)
  b._type = "Button"
  b._width, b._height = 31, 31
  b.points = { { "CENTER", rel, "CENTER", -50, 60 } }
  b.GetNumPoints = function(self) return #self.points end
  b.GetPoint = function(self, i) return (table.unpack or unpack)(self.points[i]) end
  -- the usual minimap button border (an addon button, not a map pin)
  b.border = fakes.frame()
  b.border._texture, b.border._parent = 136430, b
  return b
end

-- An addon button on the map (a child of it), collected at the next scan
-- (PLAYER_ENTERING_WORLD).
local function onMap(map, name)
  local b = addonButton(name, map)
  b._parent = map
  return b
end

h.test("the container badge sits bottom left and collects the map's addon buttons", function()
  withMap({}, function(ns, client, map)
    local a, zoom = onMap(map, "LibDBIcon10_A"), onMap(map, "MinimapZoomIn")
    map._children = { a, zoom }
    -- an addon button on UIParent anchored to the map, and one not
    local u, other = addonButton("SomeAddonButton", map), addonButton("OtherButton", UIParent)
    u._parent, other._parent = UIParent, UIParent
    UIParent._children = { u, other }
    client.fire("PLAYER_ENTERING_WORLD")
    local spec = ns.Modules.get("minimap")
    local c = spec.container
    h.eq(lastPoint(c.badge.button), { "SetPoint", "CENTER", spec.frame, "TOPLEFT", 16, -164 })
    h.eq(c.badge.button:IsShown(), true)
    h.eq(a:GetParent(), c.panel)
    h.eq(u:GetParent(), c.panel)
    h.eq(zoom:GetParent(), map, "Blizzard's button stays")
    h.eq(other:GetParent(), UIParent, "not anchored to the map")
  end)
end)

h.test("Addon buttons off gives the buttons back", function()
  withMap({}, function(ns, client, map)
    local a = onMap(map, "LibDBIcon10_A")
    map._children = { a }
    client.fire("PLAYER_ENTERING_WORLD")
    local c = ns.Modules.get("minimap").container
    h.eq(a:GetParent(), c.panel)
    ns.Options.set("minimap", "showContainer", false)
    h.eq(a:GetParent(), map)
    h.eq(c.badge.button:IsShown(), false)
    ns.Options.set("minimap", "showContainer", true)
    h.eq(a:GetParent(), c.panel)
  end)
end)

h.test("module off gives the addon buttons back", function()
  withMap({}, function(ns, client, map)
    local a = onMap(map, "LibDBIcon10_A")
    map._children = { a }
    client.fire("PLAYER_ENTERING_WORLD")
    local c = ns.Modules.get("minimap").container
    h.eq(a:GetParent(), c.panel)
    ns.EditMode.Checklist.toggle("minimap", false)
    h.eq(a:GetParent(), map)
    h.eq(c.badge.button:IsShown(), false)
  end)
end)

h.test("a new LibDBIcon button is collected", function()
  local lib = { objects = {} }
  function lib.RegisterCallback(owner, event, fn)
    lib.owner, lib.event, lib.fn = owner, event, fn
  end
  withMap({ libdbicon = lib }, function(ns, client, map)
    local c = ns.Modules.get("minimap").container
    client.fire("PLAYER_ENTERING_WORLD")
    h.eq(lib.event, "LibDBIcon_IconCreated")
    h.eq(lib.owner, c)
    local b = addonButton("LibDBIcon10_New", map)
    b._parent = UIParent
    lib.objects.New = b
    lib.fn("LibDBIcon_IconCreated", b, "New")
    h.eq(b:GetParent(), c.panel)
    -- PLAYER_ENTERING_WORLD again registers no second callback
    lib.event = nil
    client.fire("PLAYER_ENTERING_WORLD")
    h.eq(lib.event, nil)
  end)
end)

h.test("the compartment button stays hidden", function()
  local comp = fakes.frame("AddonCompartmentFrame")
  withMap({ compartment = comp }, function()
    comp:Show()
    h.eq(comp:IsShown(), false)
  end)
end)

h.test("map texts follow the text options", function()
  withMap({}, function(ns)
    local spec = ns.Modules.get("minimap")
    ns.Options.set("minimap", "fontFace", "Morpheus")
    ns.Options.set("minimap", "fontOutline", "Thick")
    for name, fs in pairs({ zone = spec.zone, clock = spec.clock, coords = spec.coords,
      empty = spec.container.empty }) do
      h.eq(fs._font[1], "Fonts\\MORPHEUS.ttf", name)
      h.eq(fs._font[3], "THICKOUTLINE", name)
    end
  end)
end)

h.test("the minimap hides and shows its frame; GetMinimapShape is unchanged while hidden", function()
  withMap({}, function(ns, client, map, cluster, _, r)
    client.fire("PLAYER_LOGIN")
    local spec = ns.Modules.get("minimap")
    ns.Modules.setEnabled("qolsystems", true)
    ns.Options.set("minimap", "hide", true)
    h.eq(spec.frame:IsShown(), false, "hidden")
    h.eq(map:GetParent(), spec.frame, "the map stays ours")
    h.eq(GetMinimapShape(), "SQUARE")
    h.eq(cluster:IsShown(), false, "Blizzard's cluster stays hidden")
    h.eq(r.mail:GetParent() ~= cluster.IndicatorFrame, true, "the mail corner stays ours")
    map:SetParent(UIParent)
    h.eq(map:GetParent(), spec.frame, "re-parenting still undone")
    ns.EditMode.Glue.inEditMode = function() return true end
    spec.onEditMode(spec, true)
    h.eq(spec.frame:IsShown(), true, "shown in Edit Mode")
    ns.EditMode.Glue.inEditMode = function() return false end
    spec.onEditMode(spec, false)
    h.eq(spec.frame:IsShown(), false, "hidden again on exit")
    ns.Modules.setEnabled("qolsystems", false)
    spec.apply(spec)
    h.eq(spec.frame:IsShown(), true, "switch off: shown")
  end)
end)

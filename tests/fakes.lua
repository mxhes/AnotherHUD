-- Test fakes for the client (helper module, not a test file; load it with
-- dofile("tests/fakes.lua")). Lua 5.1-compatible.
local fakes = {}

local unpack = unpack or table.unpack
local function noop() end

-- Secret values: stand-ins for the client's restricted health / power / cast
-- numbers. Anything but storing or passing them on throws.
local secrets = setmetatable({}, { __mode = "k" })
local secretMeta = {}
for _, op in ipairs({ "add", "sub", "mul", "div", "mod", "pow", "unm", "lt", "le", "eq", "concat", "len" }) do
  secretMeta["__" .. op] = function() error("secret value: " .. op, 2) end
end
secretMeta.__tostring = function() return "secret" end

-- `n` is kept only so a test can tell secrets apart in a failure message.
function fakes.secret(n)
  local s = setmetatable({}, secretMeta)
  secrets[s] = n or true
  return s
end

function fakes.isSecret(v)
  return type(v) == "table" and secrets[v] ~= nil
end

-- Fake frames: any unset field answers with a no-op function (fields starting
-- with "_" and "calls" answer nil). Create* returns another fake frame.
-- SetPoint / Show / Hide / SetParent are recorded in frame.calls as
-- { "Name", args... }. SetValue / SetText store the value as given.
local methods = {}
local function record(name, after)
  methods[name] = function(self, ...)
    self.calls[#self.calls + 1] = { name, ... }
    if after then after(self, ...) end
  end
end
-- SetPoint also keeps the anchor list (the same point is replaced,
-- ClearAllPoints empties it), so GetNumPoints / GetPoint(i) answer what was
-- set. Geometry (GetLeft, ...) does not follow the anchors: tests set _left /
-- _bottom themselves.
record("SetPoint", function(self, point, rel, relPoint, x, y)
  self._points = self._points or {}
  for i, p in ipairs(self._points) do
    if p[1] == point then table.remove(self._points, i); break end
  end
  self._points[#self._points + 1] = { point, rel, relPoint, x, y }
end)
record("ClearAllPoints", function(self) self._points = {} end)
function methods.GetNumPoints(self) return self._points and #self._points or 0 end
record("Show", function(self) self._shown = true end)
record("Hide", function(self) self._shown = false end)
record("SetParent", function(self, p) self._parent = p end)
-- Blizzard skin: atlases, font objects and mask textures are kept.
record("SetAtlas", function(self, a) self._atlas = a end)
record("SetFontObject", function(self, f) self._fontObject = f end)
record("AddMaskTexture", function(self, m)
  self._masks = self._masks or {}
  self._masks[#self._masks + 1] = m
end)
record("RemoveMaskTexture", function(self, m)
  for i, v in ipairs(self._masks or {}) do
    if v == m then table.remove(self._masks, i); break end
  end
end)
-- GetPoint(i) answers the i-th anchor; without an index it answers the last
-- SetPoint's arguments (nil before any).
function methods.GetPoint(self, i)
  if i then
    local p = self._points and self._points[i]
    if p then return p[1], p[2], p[3], p[4], p[5] end
    return nil
  end
  for i = #self.calls, 1, -1 do
    local c = self.calls[i]
    if c[1] == "SetPoint" then return unpack(c, 2) end
  end
  return nil
end
function methods.IsShown(self) return self._shown end
function methods.GetParent(self) return self._parent end
function methods.GetName(self) return self._name end
function methods.SetValue(self, v) self._value = v end
function methods.GetValue(self) return self._value end
-- SetMinMaxValues keeps _min / _max; SetStatusBarColor keeps { r, g, b, a }.
function methods.SetMinMaxValues(self, lo, hi) self._min, self._max = lo, hi end
function methods.SetStatusBarColor(self, r, g, b, a) self._barColor = { r, g, b, a } end
-- A font string (from CreateFontString without a template) throws on
-- SetText / SetFormattedText until SetFont was called, as the client does.
local function needsFont(self)
  if self._fontString and not self._font then error("FontString:SetText(): Font not set", 3) end
end
function methods.SetText(self, t) needsFont(self); self._text = t end
function methods.GetText(self) return self._text end
function methods.SetScript(self, ev, fn) self._scripts[ev] = fn end
-- HookScript chains: the earlier handler (if any) runs first, then fn.
function methods.HookScript(self, ev, fn)
  local prev = self._scripts[ev]
  if not prev then self._scripts[ev] = fn; return end
  self._scripts[ev] = function(...) prev(...); fn(...) end
end
function methods.GetScript(self, ev) return self._scripts[ev] end
function methods.RegisterEvent(self, ev) self._events[ev] = true end
function methods.RegisterUnitEvent(self, ev) self._events[ev] = true end
-- SetFormattedText keeps the format and the arguments as given (they may be
-- secret values) and clears _text.
function methods.SetFormattedText(self, fmt, ...)
  needsFont(self)
  self._fmt, self._args, self._text = fmt, { ... }, nil
end
function methods.SetAttribute(self, k, v) self._attrs[k] = v end
function methods.GetAttribute(self, k) return self._attrs[k] end
function methods.SetAlpha(self, a) self._alpha = a end
function methods.GetAlpha(self) return self._alpha or 1 end
function methods.SetAlphaFromBoolean(self, b, yes, no) self._alphaFrom = { b, yes, no } end
function methods.SetTimerDuration(self, d, interp, dir) self._timer = { d, interp, dir } end
function methods.SetTexture(self, file) self._texture = file end
function methods.SetFrameStrata(self, s) self._strata = s end
function methods.SetRotation(self, r) self._rotation = r end
function methods.SetDesaturated(self, d) self._desaturated = d end
function methods.SetTextureSliceMargins(self, l, t, r, b) self._slice = { l, t, r, b } end
function methods.SetSize(self, w, h) self._width, self._height = w, h end
-- SetVertexColor / SetTextColor keep { r, g, b, a } (a as given, may be nil).
function methods.SetVertexColor(self, r, g, b, a) self._color = { r, g, b, a } end
function methods.SetTextColor(self, r, g, b, a) self._textColor = { r, g, b, a } end
-- SetFont returns false for a file in _refuse (a test sets it), as the
-- client does for a font it cannot load; else true.
function methods.SetFont(self, file, size, flags)
  if self._refuse and self._refuse[file] then return false end
  self._font = { file, size, flags }
  return true
end
-- The shadow: _shadow = { x, y, r, g, b, a } (nil until set).
function methods.SetShadowOffset(self, x, y)
  self._shadow = self._shadow or { 0, 0, 0, 0, 0, 0 }
  self._shadow[1], self._shadow[2] = x, y
end
function methods.SetShadowColor(self, r, g, b, a)
  self._shadow = self._shadow or { 0, 0, 0, 0, 0, 0 }
  self._shadow[3], self._shadow[4], self._shadow[5], self._shadow[6] = r, g, b, a
end
-- The getters answer what the setters stored: 0, 0 and 0, 0, 0, 0 unset.
function methods.GetShadowOffset(self)
  local s = self._shadow or { 0, 0, 0, 0, 0, 0 }
  return s[1], s[2]
end
function methods.GetShadowColor(self)
  local s = self._shadow or { 0, 0, 0, 0, 0, 0 }
  return s[3], s[4], s[5], s[6]
end
-- SetBackdrop keeps the table; the backdrop colors keep { r, g, b, a }.
function methods.SetBackdrop(self, b) self._backdrop = b end
function methods.SetBackdropColor(self, r, g, b, a) self._bgColor = { r, g, b, a } end
function methods.SetBackdropBorderColor(self, r, g, b, a) self._borderColor = { r, g, b, a } end
function methods.SetWidth(self, w) self._width = w end
function methods.SetHeight(self, h) self._height = h end
function methods.UnregisterEvent(self, ev) self._events[ev] = nil end
function methods.UnregisterAllEvents(self) self._events = {} end
-- Geometry: a test places a frame by setting _left / _bottom / _width /
-- _height (UIParent units; SetPoint does not move it). _scale defaults to 1.
function methods.GetLeft(self) return self._left end
function methods.GetBottom(self) return self._bottom end
function methods.GetTop(self)
  if self._bottom == nil or self._height == nil then return nil end
  return self._bottom + self._height
end
function methods.GetWidth(self) return self._width end
function methods.GetHeight(self) return self._height end
function methods.GetScale(self) return self._scale or 1 end
function methods.GetEffectiveScale(self) return self._effectiveScale or 1 end
-- GetCenter from _left / _bottom / _width / _height (nil until all are set).
function methods.GetCenter(self)
  if not (self._left and self._bottom and self._width and self._height) then return nil end
  return self._left + self._width / 2, self._bottom + self._height / 2
end
-- IsMouseOver answers _mouseOver (a test sets it).
function methods.IsMouseOver(self) return self._mouseOver == true end
-- RegisterForClicks keeps the list in _clicks, RegisterForDrag in _drag.
function methods.RegisterForClicks(self, ...) self._clicks = { ... } end
function methods.RegisterForDrag(self, ...) self._drag = { ... } end
-- Frame level: kept as set (nil until set, as before).
function methods.SetFrameLevel(self, l) self._level = l end
-- EnableMouse keeps _mouse (nil until set).
function methods.EnableMouse(self, on) self._mouse = on end
function methods.GetFrameLevel(self) return self._level end
-- Object type, children, regions and texture as a test sets them (_type,
-- default "Frame"; _children / _regions lists; _texture from SetTexture).
function methods.GetObjectType(self) return self._type or "Frame" end
function methods.GetChildren(self) return unpack(self._children or {}) end
function methods.GetRegions(self) return unpack(self._regions or {}) end
function methods.GetTexture(self) return self._texture end
function methods.SetClampedToScreen(self, on) self._clamped = on end

function fakes.frame(name)
  local f = { calls = {}, _scripts = {}, _events = {}, _attrs = {}, _shown = true, _name = name }
  setmetatable(f, { __index = function(_, k)
    local m = methods[k]
    if m then return m end
    if type(k) ~= "string" or k:sub(1, 1) == "_" then return nil end
    if k == "CreateFontString" then
      return function(_, _, _, template)
        local fs = fakes.frame()
        -- a template (font object) brings its font
        if template == nil then fs._fontString = true end
        return fs
      end
    end
    if k:match("^Create") then return function() return fakes.frame() end end
    return noop
  end })
  return f
end

-- Sentinel for withGlobals: set this global to nil.
fakes.NIL = {}

-- Sets every _G[k] = v from tbl (fakes.NIL clears one), runs fn(), restores
-- all of them even when fn throws, then rethrows.
function fakes.withGlobals(tbl, fn)
  local previous = {}
  for k, v in pairs(tbl) do
    previous[k] = rawget(_G, k)
    if v == fakes.NIL then _G[k] = nil else _G[k] = v end
  end
  local ok, err = pcall(fn)
  for k in pairs(tbl) do _G[k] = previous[k] end
  if not ok then error(err, 0) end
end

local GLOBALS = { "CreateFrame", "UIParent", "InCombatLockdown", "hooksecurefunc",
  "C_Timer", "issecretvalue", "RegisterStateDriver", "UnregisterStateDriver", "GetTotemInfo" }

-- Installs the client globals into _G (UIParent is opts.width x opts.height,
-- 1920 x 1080 by default). C_Timer.After runs its callback
-- immediately (no queue: tests assert right after the call). Returns a handle:
--   fire(event, ...)  calls OnEvent of every frame that registered `event`
--   setCombat(bool)   changes what InCombatLockdown answers
--   restore()         puts every installed global back (call it at the end of
--                     each test that uses client, so tests do not leak)
function fakes.client(opts)
  opts = opts or {}
  local inCombat = opts.inCombat and true or false
  local created = {}
  local previous = {}
  for _, k in ipairs(GLOBALS) do previous[k] = rawget(_G, k) end

  _G.CreateFrame = function(_, name, parent)
    local f = fakes.frame(name)
    -- the parent is kept (GetParent), not recorded as a SetParent call
    f._parent = parent
    created[#created + 1] = f
    if name then _G[name] = f end
    return f
  end
  _G.UIParent = fakes.frame("UIParent")
  _G.UIParent._left, _G.UIParent._bottom = 0, 0
  _G.UIParent._width, _G.UIParent._height = opts.width or 1920, opts.height or 1080
  _G.InCombatLockdown = function() return inCombat end
  _G.issecretvalue = fakes.isSecret
  _G.C_Timer = { After = function(_, fn) fn() end }
  -- no totem down (the totem bar reads it on create; tests/test_totembar.lua sets its own)
  _G.GetTotemInfo = function() return false, "", 0, 0, nil end
  -- handle.drivers[frame] = { attr, cond } while a state driver is registered.
  local drivers = {}
  _G.RegisterStateDriver = function(frame, attr, cond) drivers[frame] = { attr = attr, cond = cond } end
  _G.UnregisterStateDriver = function(frame) drivers[frame] = nil end
  -- hooksecurefunc([tbl,] name, hook): wraps the original, runs the hook after.
  _G.hooksecurefunc = function(a, b, c)
    local tbl, name, hook = _G, a, b
    if type(a) == "table" then tbl, name, hook = a, b, c end
    local orig = tbl[name]
    tbl[name] = function(...)
      local r = { orig and orig(...) }
      hook(...)
      return unpack(r)
    end
  end

  local handle = { drivers = drivers }
  function handle.fire(event, ...)
    for _, f in ipairs(created) do
      local fn = f._scripts.OnEvent
      if f._events[event] and fn then fn(f, event, ...) end
    end
  end
  function handle.setCombat(v) inCombat = v and true or false end
  function handle.restore()
    for _, f in ipairs(created) do
      if f._name and rawget(_G, f._name) == f then _G[f._name] = nil end
    end
    for _, k in ipairs(GLOBALS) do _G[k] = previous[k] end
  end
  return handle
end

local INPUT_GLOBALS = { "GetCursorPosition", "GetTime", "SetOverrideBindingClick", "ClearOverrideBindings",
  "ClearCursor" }

-- Installs the cursor, the clock and override bindings. Handle:
--   setCursor(x, y)   what GetCursorPosition answers (screen pixels)
--   setTime(t)        what GetTime answers (starts at 100)
--   bindings[key] = { owner, priority, name, button } (SetOverrideBindingClick;
--                     ClearOverrideBindings(owner) drops that owner's keys)
--   cleared           how often ClearCursor ran
--   restore()
function fakes.input()
  local handle = { bindings = {}, cleared = 0 }
  local previous = {}
  for _, k in ipairs(INPUT_GLOBALS) do previous[k] = rawget(_G, k) end
  local cx, cy, now = 0, 0, 100
  _G.GetCursorPosition = function() return cx, cy end
  _G.GetTime = function() return now end
  _G.SetOverrideBindingClick = function(owner, priority, key, name, button)
    handle.bindings[key] = { owner = owner, priority = priority, name = name, button = button }
  end
  _G.ClearOverrideBindings = function(owner)
    for key, b in pairs(handle.bindings) do
      if b.owner == owner then handle.bindings[key] = nil end
    end
  end
  _G.ClearCursor = function() handle.cleared = handle.cleared + 1 end
  function handle.setCursor(x, y) cx, cy = x, y end
  function handle.setTime(t) now = t end
  function handle.restore()
    for _, k in ipairs(INPUT_GLOBALS) do _G[k] = previous[k] end
  end
  return handle
end

local UNIT_GLOBALS = { "UnitExists", "UnitName", "UnitClass", "UnitLevel", "UnitEffectiveLevel",
  "UnitClassification", "UnitReaction", "UnitIsPlayer", "UnitIsDeadOrGhost", "UnitIsConnected",
  "UnitHealth", "UnitHealthMax", "UnitHealthPercent", "UnitPower", "UnitPowerMax", "UnitPowerPercent",
  "UnitPowerType", "UnitCastingInfo", "UnitChannelInfo", "UnitCastingDuration", "UnitChannelDuration",
  "SetPortraitTexture", "RegisterStateDriver", "UnregisterStateDriver", "AbbreviateNumbers",
  "CurveConstants", "C_ClassColor", "PowerBarColor", "Enum", "GameTooltip",
  "UnitGroupRolesAssigned", "UnitIsGroupLeader", "UnitInRange" }

-- Installs the client's unit API globals reading from
-- map[unit] = { exists, name, class, level, classification, reaction, isPlayer,
--   dead, connected, health, healthMax, healthPct, power, powerMax, powerPct,
--   powerToken, casting = { name, texture, notInterruptible, duration,
--   startMs, endMs, castID, spellID, isTradeskill }, channel = { same } }.
-- Values are returned as given (secrets are never wrapped or unwrapped).
-- Retail return orders: UnitCastingInfo = name, text, texture, startTimeMs,
-- endTimeMs, isTradeSkill, castID, notInterruptible, spellId; UnitChannelInfo
-- = name, text, texture, startTimeMs, endTimeMs, isTradeSkill,
-- notInterruptible, spellId. Unknown units / missing fields answer nil
-- (UnitExists answers false). Handle: set(unit, field, value), calls[global]
-- (call counts), restore(). RegisterStateDriver / UnregisterStateDriver are
-- plain no-ops here (fakes.client records them).
function fakes.units(map)
  local handle = { calls = {}, map = map }
  local previous = {}
  for _, k in ipairs(UNIT_GLOBALS) do previous[k] = rawget(_G, k) end

  local function unit(u) return map[u] or {} end
  local function count(name) handle.calls[name] = (handle.calls[name] or 0) + 1 end
  local function field(name, key)
    _G[name] = function(u)
      count(name)
      return unit(u)[key]
    end
  end
  _G.UnitExists = function(u)
    count("UnitExists")
    return unit(u).exists and true or false
  end
  field("UnitName", "name")
  _G.UnitClass = function(u)
    count("UnitClass")
    local c = unit(u).class
    return c, c
  end
  field("UnitLevel", "level")
  field("UnitEffectiveLevel", "level")
  field("UnitClassification", "classification")
  field("UnitReaction", "reaction")
  field("UnitIsPlayer", "isPlayer")
  field("UnitIsDeadOrGhost", "dead")
  field("UnitIsConnected", "connected")
  field("UnitGroupRolesAssigned", "role")
  field("UnitIsGroupLeader", "leader")
  -- inRange, checked (checked = rangeChecked; false when the client cannot say).
  _G.UnitInRange = function(u)
    count("UnitInRange")
    local m = unit(u)
    return m.inRange, m.rangeChecked
  end
  field("UnitHealth", "health")
  field("UnitHealthMax", "healthMax")
  field("UnitHealthPercent", "healthPct")
  field("UnitPower", "power")
  field("UnitPowerMax", "powerMax")
  field("UnitPowerPercent", "powerPct")
  _G.UnitPowerType = function(u)
    count("UnitPowerType")
    return nil, unit(u).powerToken
  end
  _G.UnitCastingInfo = function(u)
    count("UnitCastingInfo")
    local c = unit(u).casting
    if not c then return end
    return c.name, c.name, c.texture, c.startMs, c.endMs, c.isTradeskill, c.castID,
      c.notInterruptible, c.spellID
  end
  _G.UnitChannelInfo = function(u)
    count("UnitChannelInfo")
    local c = unit(u).channel
    if not c then return end
    return c.name, c.name, c.texture, c.startMs, c.endMs, c.isTradeskill,
      c.notInterruptible, c.spellID
  end
  _G.UnitCastingDuration = function(u)
    count("UnitCastingDuration")
    local c = unit(u).casting
    return c and c.duration
  end
  _G.UnitChannelDuration = function(u)
    count("UnitChannelDuration")
    local c = unit(u).channel
    return c and c.duration
  end
  _G.SetPortraitTexture = function(tex, u) tex._portraitUnit = u end
  _G.RegisterStateDriver = previous.RegisterStateDriver or function() end
  _G.UnregisterStateDriver = previous.UnregisterStateDriver or function() end
  _G.AbbreviateNumbers = function(n) return n end
  _G.CurveConstants = { ScaleTo100 = "ScaleTo100", ZeroToOne = "ZeroToOne" }
  _G.C_ClassColor = { GetClassColor = function()
    return { r = 1, g = 1, b = 1, GetRGB = function() return 1, 1, 1 end }
  end }
  _G.PowerBarColor = {}
  -- Keep whatever Enum the test already installed and add the status bar enums.
  local enum = {}
  for k, v in pairs(previous.Enum or {}) do enum[k] = v end
  enum.StatusBarInterpolation = { Immediate = 0, ExponentialEaseOut = 1 }
  enum.StatusBarTimerDirection = { ElapsedTime = 0, RemainingTime = 1 }
  _G.Enum = enum
  _G.GameTooltip = fakes.frame("GameTooltip")

  function handle.set(u, key, value)
    map[u] = map[u] or {}
    map[u][key] = value
  end
  function handle.restore()
    for _, k in ipairs(UNIT_GLOBALS) do _G[k] = previous[k] end
  end
  return handle
end

-- A LibStub shaped like the real one: a table (not a function) made callable
-- through __call, with GetLibrary(name, silent). `libs` maps name -> library.
function fakes.libstub(libs)
  local stub = { libs = libs or {}, minors = {} }
  function stub:GetLibrary(name, silent)
    local lib = self.libs[name]
    if not lib and not silent then error("Cannot find a library instance of " .. tostring(name), 2) end
    return lib, self.minors[name]
  end
  return setmetatable(stub, { __call = stub.GetLibrary })
end

return fakes

local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/Modules.lua",
  "Core/Combat.lua", "Core/Options.lua", "Core/Look.lua", "Core/Rings.lua", "Core/RingStore.lua",
  "Core/RingSlot.lua", "Skin/Blizzard.lua", "Skin/Draw.lua", "Skin/Glow.lua", "Skin/Base.lua",
  "Skin/RingView.lua", "ActionBars/Rings.lua", "UI/RingButtons.lua", "EditMode/Panel.lua", "EditMode/Snap.lua",
  "EditMode/Glue.lua" }

-- A fake LibEditMode that records the frames it is given.
local function fakeLem()
  local lem = { frames = {}, callbacks = {}, events = {}, SettingType = {} }
  function lem:AddFrame(frame, callback, default, name)
    self.frames[#self.frames + 1] = { frame = frame, default = default, name = name }
    self.callbacks[frame] = callback
  end
  function lem:AddFrameSettings() end
  function lem:AddFrameSettingsButtons() end
  function lem:RegisterCallback(event, fn)
    self.events[event] = self.events[event] or {}
    table.insert(self.events[event], fn)
  end
  function lem:GetActiveLayoutName() return "Modern" end
  return lem
end

-- Rings saved for this character (rings[i] = { name, key, n, button }: n
-- spell slots with ids 1..n), Glue registered with a fake library, then the
-- module created (the order of Core.init).
local function setup(rings)
  local client = fakes.client()
  local input = fakes.input()
  input.setCursor(900, 900)
  local saved = { UnitName = rawget(_G, "UnitName"), GetRealmName = rawget(_G, "GetRealmName"),
    GetCursorInfo = rawget(_G, "GetCursorInfo") }
  _G.UnitName = function() return "Me" end
  _G.GetCursorInfo = function() return nil end
  _G.GetRealmName = function() return "Realm" end
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.DB.profile().skin = "classic"; ns.Look.refresh() -- these tests check the leather look
  local t = { ns = ns, client = client, input = input, said = {}, lem = fakeLem() }
  ns.Util.say = function(msg) t.said[#t.said + 1] = msg end
  ns.RingSlot.info = function(slot) return { icon = "icon" .. slot.id, name = "Slot " .. slot.id, usable = true } end
  ns.RingSlot.attributes = function(slot) return { type = "spell", spell = slot.id } end
  ns.RingSlot.fromCursor = function() return nil end
  for _, r in ipairs(rings or {}) do
    local ring = ns.RingStore.new(r.name)
    for i = 1, r.n or 0 do ring.slots[i] = { kind = "spell", id = i } end
    ring.button = r.button == true
    if r.key then ns.RingStore.setKey(ring.uid, r.key) end
  end
  ns.EditMode.Glue.registerAll(t.lem)
  local spec = ns.Modules.get("rings")
  spec.create(spec)
  t.view = ns.RingsModule.state().view
  function t.button(uid) return rawget(_G, "AnotherHUDRingButton" .. uid) end
  function t.launcher(uid) return rawget(_G, "AnotherHUDRingLauncher" .. uid) end
  function t.state(uid) return ns.UI.RingButtons.state()[uid] end
  function t.cleanup()
    for i = 1, 12 do _G["AnotherHUDRingSlot" .. i] = nil end
    for uid = 1, 5 do
      _G["AnotherHUDRingLauncher" .. uid] = nil
      _G["AnotherHUDRingButton" .. uid] = nil
    end
    _G.UnitName, _G.GetRealmName = saved.UnitName, saved.GetRealmName
    _G.GetCursorInfo = saved.GetCursorInfo
    input.restore()
    client.restore()
  end
  return t
end

local function lastPoint(frame)
  for i = #frame.calls, 1, -1 do
    local c = frame.calls[i]
    if c[1] == "SetPoint" then return c end
  end
end

h.test("a ring with button on gets a button in Edit Mode", function()
  local t = setup({ { name = "Travel", key = "SHIFT-F", n = 2, button = true }, { name = "Toys" } })
  local ok, err = pcall(function()
    local b = t.button(1)
    h.eq(b ~= nil, true)
    h.eq(b:IsShown(), true)
    h.eq({ b._width, b._height }, { 36, 36 })
    h.eq(t.button(2), nil)
    h.eq(#t.lem.frames, 1)
    h.eq(t.lem.frames[1].frame, b)
    h.eq(t.lem.frames[1].name, "Ring: Travel")
    h.eq(t.lem.frames[1].default, { point = "CENTER", x = -200, y = -150 })
    h.eq(lastPoint(b), { "SetPoint", "CENTER", UIParent, "CENTER", -200, -150 })
    local st = t.state(1)
    h.eq(st.icon._texture, "icon1")
    h.eq(st.hotkey:GetText(), "S-F")
    h.eq(st.name:GetText(), "Travel")
    h.eq(st.name._font[2], 9)
    -- turned on for the second, empty ring: its own place, the empty slot look
    t.ns.RingStore.get(2).button = true
    t.ns.RingStore.rename(2, "Toys")
    local b2 = t.button(2)
    h.eq(b2:IsShown(), true)
    h.eq(#t.lem.frames, 2)
    h.eq(t.lem.frames[2].default, { point = "CENTER", x = -150, y = -150 })
    local e2 = t.state(2)
    h.eq(e2.icon:IsShown(), false)
    h.eq(e2.icon._texture, nil)
    h.eq(e2.empty:IsShown(), true)
    local pt = t.ns.Theme.colors.panelTint
    h.eq(e2.empty._color, { pt[1], pt[2], pt[3], t.ns.Theme.button.emptyAlpha })
    h.eq(e2.emptyShadow[1]:IsShown(), true)
    -- the ring with a slot shows its icon, not the empty look
    h.eq(st.icon:IsShown(), true)
    h.eq(st.empty:IsShown(), false)
    h.eq(st.emptyShadow[1]:IsShown(), false)
    h.eq(t.state(2).hotkey:GetText(), "")
    -- a moved button saves under its ring
    b._left, b._bottom, b._width, b._height = 500, 300, 36, 36
    t.lem.callbacks[b](b, "Modern", "CENTER", -410, -15)
    h.eq(t.ns.db.positions.Modern["ring:Me:1"], { point = "CENTER", x = -410, y = -15 })
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

h.test("deleting the ring removes its button, launcher and binding", function()
  local t = setup({ { name = "Travel", key = "F", n = 2, button = true },
    { name = "Toys", key = "G", n = 1, button = true } })
  local ok, err = pcall(function()
    local b, b2 = t.button(1), t.button(2)
    h.eq(t.input.bindings.F ~= nil, true)
    t.ns.RingStore.delete(1)
    h.eq(b:IsShown(), false)
    -- gone from Edit Mode: a move is no longer saved
    b._left, b._bottom, b._width, b._height = 500, 300, 36, 36
    t.lem.callbacks[b](b, "Modern", "CENTER", -410, -15)
    h.eq(t.ns.db.positions.Modern, nil)
    -- no binding, the launcher does nothing
    h.eq(t.input.bindings.F, nil)
    h.eq(t.launcher(1):GetAttribute("type"), nil)
    -- the other ring keeps its button and key
    h.eq(b2:IsShown(), true)
    h.eq(t.input.bindings.G ~= nil, true)
    -- turned off: hidden and out of Edit Mode as well
    t.ns.RingStore.get(2).button = false
    t.ns.RingStore.rename(2, "Toys")
    h.eq(b2:IsShown(), false)
    b2._left, b2._bottom, b2._width, b2._height = 500, 300, 36, 36
    t.lem.callbacks[b2](b2, "Modern", "CENTER", -410, -15)
    h.eq(t.ns.db.positions.Modern, nil)
    -- turned on again: shown and back in Edit Mode (the library knows it already)
    t.ns.RingStore.get(2).button = true
    t.ns.RingStore.rename(2, "Toys")
    h.eq(b2:IsShown(), true)
    h.eq(#t.lem.frames, 2)
    t.lem.callbacks[b2](b2, "Modern", "CENTER", -410, -15)
    h.eq(t.ns.db.positions.Modern["ring:Me:2"], { point = "CENTER", x = -410, y = -15 })
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

h.test("a click opens the ring in tap mode", function()
  local t = setup({ { name = "Travel", key = "F", n = 4, button = true } })
  local ok, err = pcall(function()
    local b = t.button(1)
    b._left, b._bottom, b._width, b._height = 300, 200, 36, 36
    b._scripts.OnClick(b, "LeftButton")
    h.eq(t.ns.RingsModule.openUid(), 1)
    -- around the button, not at the cursor
    h.eq({ t.view.x, t.view.y }, { 318, 218 })
    -- tap mode: the slot under the mouse is aimed, a click outside closes
    local slot = t.ns.Skin.RingView.slotAt(t.view, 3)
    slot._mouseOver = true
    local d = t.ns.RingsModule.state().driver
    d._scripts.OnUpdate(d, 0.016)
    h.eq(t.view.aim, 3)
    t.client.fire("GLOBAL_MOUSE_UP")
    h.eq(t.ns.RingsModule.openUid(), nil)
    -- in combat a click only says why
    t.client.setCombat(true)
    b._scripts.OnClick(b, "LeftButton")
    h.eq(t.ns.RingsModule.openUid(), nil)
    h.eq(#t.said, 1)
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

h.test("a button made in combat waits for combat to end", function()
  local t = setup({ { name = "Travel", n = 1 } })
  local ok, err = pcall(function()
    t.client.setCombat(true)
    t.ns.RingStore.get(1).button = true
    t.ns.RingStore.rename(1, "Travel")
    h.eq(t.button(1), nil)
    t.client.setCombat(false)
    t.client.fire("PLAYER_REGEN_ENABLED")
    h.eq(t.button(1):IsShown(), true)
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

h.test("a skin change relayouts the buttons", function()
  local t = setup({ { name = "Travel", n = 1, button = true } })
  local ok, err = pcall(function()
    local before = t.state(1).border
    t.ns.DB.profile().skin = "slate"; t.ns.Look.refresh()
    t.ns.UI.RingButtons.relayoutAll()
    h.eq(t.state(1).border, t.ns.Look.skin().border)
    h.eq(t.state(1).border ~= before, true)
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

-- The options page's values (Look reads UI.Settings.current), then the cache.
local function page(ns, vals)
  ns.UI.Settings = { current = function(key) return vals[key] end }
  ns.Look.refresh()
end

h.test("ring button texts follow the page's Outline and Text shadow", function()
  local t = setup({ { name = "Travel", n = 1, button = true } })
  local ok, err = pcall(function()
    page(t.ns, { skin = "classic", fontFace = "Inter", fontOutline = "None", fontShadow = true })
    t.ns.UI.RingButtons.relayoutAll()
    local st = t.state(1)
    for _, fs in ipairs({ st.hotkey, st.name }) do
      h.eq(fs._font[1], t.ns.Theme.fontFiles.inter)
      h.eq(fs._font[3], "")
      h.eq(fs._shadow, { 1, -1, 0, 0, 0, 1 })
    end
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

h.test("a refused font file on a ring button falls back to the skin font", function()
  local t = setup({ { name = "Travel", n = 1, button = true } })
  local ok, err = pcall(function()
    page(t.ns, { skin = "classic", fontFace = "Inter" })
    local st = t.state(1)
    st.hotkey._refuse = { [t.ns.Theme.fontFiles.inter] = true }
    st.name._refuse = { [t.ns.Theme.fontFiles.inter] = true }
    st.hotkey._font, st.name._font = nil, nil -- a refused file sets nothing
    t.ns.UI.RingButtons.relayoutAll()
    h.eq(st.hotkey._font[1], t.ns.Theme.fontFiles.game)
    h.eq(st.hotkey._font[3], "OUTLINE")
    h.eq(st.name._font[1], t.ns.Theme.fontFiles.game)
  end)
  t.cleanup()
  if not ok then error(err, 0) end
end)

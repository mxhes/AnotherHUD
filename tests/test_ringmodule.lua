local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/Look.lua", "Core/Rings.lua", "Core/RingStore.lua", "Core/RingSlot.lua",
  "Skin/Blizzard.lua", "Skin/Draw.lua", "Skin/Glow.lua", "Skin/Base.lua", "Skin/RingView.lua",
  "ActionBars/Rings.lua" }

-- A client with the cursor, clock and bindings, rings saved for this
-- character (rings[i] = { name, key, n }: n spell slots with ids 1..n) and
-- the module created. Slot attributes are { type = "spell", spell = id };
-- the cursor carries t.cursor (a slot or nil); pickups land in t.picked.
local function setup(rings)
  local client = fakes.client()
  local input = fakes.input()
  input.setCursor(500, 400) -- well inside the screen: the ring centre stays on the cursor
  local plain = _G.CreateFrame
  _G.CreateFrame = function(kind, name, parent, template)
    local f = plain(kind, name, parent, template)
    f._template = template
    return f
  end
  local saved = { UnitName = rawget(_G, "UnitName"), GetRealmName = rawget(_G, "GetRealmName"),
    GetCursorInfo = rawget(_G, "GetCursorInfo") }
  _G.UnitName = function() return "Me" end
  _G.GetRealmName = function() return "Realm" end
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  local t = { ns = ns, client = client, input = input, said = {}, picked = {} }
  _G.GetCursorInfo = function() return t.cursor and t.cursor.kind end
  ns.Util.say = function(msg) t.said[#t.said + 1] = msg end
  ns.RingSlot.info = function(slot) return { icon = "icon" .. slot.id, name = "Slot " .. slot.id, usable = true } end
  ns.RingSlot.attributes = function(slot) return { type = "spell", spell = slot.id } end
  ns.RingSlot.fromCursor = function() return t.cursor end
  ns.RingSlot.pickup = function(slot) t.picked[#t.picked + 1] = slot end
  for _, r in ipairs(rings or {}) do
    local ring = ns.RingStore.new(r.name)
    for i = 1, r.n or 0 do ring.slots[i] = { kind = "spell", id = i } end
    if r.key then ns.RingStore.setKey(ring.uid, r.key) end
  end
  local spec = ns.Modules.get("rings")
  spec.create(spec)
  t.view = ns.RingsModule.state().view
  function t.launcher(uid) return _G["AnotherHUDRingLauncher" .. uid] end
  -- A binding click: PreClick, (the secure action), PostClick.
  function t.press(uid, down)
    local b = t.launcher(uid)
    b._scripts.PreClick(b, "LeftButton", down)
    b._scripts.PostClick(b, "LeftButton", down)
  end
  function t.tick()
    local d = ns.RingsModule.state().driver
    d._scripts.OnUpdate(d, 0.016)
  end
  function t.cleanup()
    for i = 1, 12 do _G["AnotherHUDRingSlot" .. i] = nil end
    for uid = 1, 5 do _G["AnotherHUDRingLauncher" .. uid] = nil end
    _G.UnitName, _G.GetRealmName = saved.UnitName, saved.GetRealmName
    _G.GetCursorInfo = saved.GetCursorInfo
    input.restore()
    client.restore()
  end
  return t
end

h.test("the module: a misc module with no settings", function()
  local t = setup()
  local spec = t.ns.Modules.get("rings")
  h.eq(spec.kind, "misc")
  h.eq(spec.label, "Rings")
  h.eq(spec.defaults, {})
  h.eq(spec.settings, {})
  t.cleanup()
end)

h.test("a key down opens the ring, an up uses the aimed slot", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  local b = t.launcher(1)
  h.eq(b._template, "SecureActionButtonTemplate")
  h.eq(b._clicks, { "AnyDown", "AnyUp" })
  -- acts on the release whatever "cast on key down" says (failed in the client)
  h.eq(b:GetAttribute("useOnKeyDown"), false)
  h.eq(t.input.bindings.F, { owner = b, priority = true, name = "AnotherHUDRingLauncher1", button = "LeftButton" })
  t.input.setCursor(500, 400)
  t.press(1, true)
  h.eq(t.ns.RingsModule.openUid(), 1)
  h.eq(t.view.holder:IsShown(), true)
  h.eq(b:GetAttribute("type"), nil)
  t.input.setCursor(560, 400) -- right of the centre: slot 2 of 4
  t.tick()
  h.eq(t.view.aim, 2)
  t.input.setTime(100.5)
  local pre = b._scripts.PreClick
  pre(b, "LeftButton", false)
  h.eq(b:GetAttribute("type"), "spell")
  h.eq(b:GetAttribute("spell"), 2)
  b._scripts.PostClick(b, "LeftButton", false)
  h.eq(t.ns.RingsModule.openUid(), nil)
  h.eq(t.view.holder:IsShown(), false)
  h.eq(b:GetAttribute("type"), nil)
  h.eq(b:GetAttribute("spell"), nil)
  t.cleanup()
end)

h.test("the aim follows the UI scale", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  UIParent._effectiveScale = 2
  t.input.setCursor(1000, 800) -- centre (500, 400) in UI units
  t.press(1, true)
  t.input.setCursor(1000, 870) -- 35 units up: slot 1
  t.tick()
  h.eq(t.view.aim, 1)
  t.cleanup()
end)

h.test("letting go in the dead zone uses nothing and closes", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  local b = t.launcher(1)
  t.input.setCursor(500, 400)
  t.press(1, true)
  t.input.setCursor(560, 400)
  t.tick() -- out of the dead zone once
  t.input.setCursor(505, 400)
  t.tick()
  t.input.setTime(100.1)
  b._scripts.PreClick(b, "LeftButton", false)
  h.eq(b:GetAttribute("type"), nil)
  b._scripts.PostClick(b, "LeftButton", false)
  h.eq(t.ns.RingsModule.openUid(), nil)
  t.cleanup()
end)

h.test("a tap leaves the ring open", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  local b = t.launcher(1)
  t.input.setCursor(500, 400)
  t.press(1, true)
  t.input.setTime(100.1)
  t.press(1, false)
  h.eq(t.ns.RingsModule.openUid(), 1)
  h.eq(t.view.holder:IsShown(), true)
  h.eq(b:GetAttribute("type"), nil)
  -- a slot click uses the slot's own attributes, then the ring closes
  local slot = t.ns.Skin.RingView.slotAt(t.view, 3)
  h.eq(slot:GetAttribute("spell"), 3)
  slot._scripts.PostClick(slot, "LeftButton", false)
  h.eq(t.ns.RingsModule.openUid(), nil)
  -- Escape closes
  t.press(1, true); t.press(1, false)
  h.eq(t.ns.RingsModule.openUid(), 1)
  local d = t.ns.RingsModule.state().driver
  d._scripts.OnKeyDown(d, "ESCAPE")
  h.eq(t.ns.RingsModule.openUid(), nil)
  -- a click outside closes, one inside does not
  t.press(1, true); t.press(1, false)
  t.view.holder._mouseOver = true
  t.client.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  t.client.fire("GLOBAL_MOUSE_UP", "LeftButton")
  h.eq(t.ns.RingsModule.openUid(), 1)
  t.view.holder._mouseOver = false
  t.client.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  t.client.fire("GLOBAL_MOUSE_UP", "LeftButton")
  h.eq(t.ns.RingsModule.openUid(), nil)
  t.cleanup()
end)

h.test("opening a second ring closes the first", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 }, { name = "Toys", key = "G", n = 2 } })
  local view = t.view
  t.press(1, true); t.press(1, false) -- tap: ring 1 stays open
  h.eq(t.ns.RingsModule.openUid(), 1)
  t.press(2, true)
  h.eq(t.ns.RingsModule.openUid(), 2)
  h.eq(t.ns.RingsModule.state().view, view) -- one view, reused
  h.eq(view.hub.label:GetText(), "Toys")
  h.eq(view.n, 2)
  h.eq(t.launcher(1):GetAttribute("type"), nil)
  t.cleanup()
end)

h.test("combat closes the ring and a key in combat only shows the message, once per 5 s", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  local msg = "Rings don't open in combat."
  t.press(1, true); t.press(1, false)
  h.eq(t.ns.RingsModule.openUid(), 1)
  t.client.fire("PLAYER_REGEN_DISABLED") -- fires before the lockdown starts
  h.eq(t.ns.RingsModule.openUid(), nil)
  h.eq(t.view.holder:IsShown(), false)
  h.eq(t.launcher(1):GetAttribute("type"), nil)
  t.client.setCombat(true)
  t.press(1, true); t.press(1, false)
  h.eq(t.ns.RingsModule.openUid(), nil)
  h.eq(t.view.holder:IsShown(), false)
  h.eq(t.ns.Combat.pending(), 0) -- nothing queued to pop open after combat
  h.eq(t.said, { msg })
  t.input.setTime(102)
  t.press(1, true); t.press(1, false)
  h.eq(t.said, { msg })
  t.input.setTime(105.5)
  t.press(1, true)
  h.eq(t.said, { msg, msg })
  t.cleanup()
end)

h.test("combat already locked: the ring goes invisible, cleanup after combat", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  t.press(1, true); t.press(1, false)
  t.client.setCombat(true)
  t.client.fire("PLAYER_REGEN_DISABLED")
  h.eq(t.ns.RingsModule.openUid(), nil)
  h.eq(t.view.holder:GetAlpha(), 0)
  h.eq(t.view.holder:IsShown(), true) -- secure children: not hidden in combat
  t.client.setCombat(false)
  t.client.fire("PLAYER_REGEN_ENABLED")
  h.eq(t.view.holder:IsShown(), false)
  -- the next open shows it again at full alpha
  t.press(1, true)
  h.eq(t.view.holder:GetAlpha(), 1)
  t.cleanup()
end)

h.test("a drop on a slot swaps, a drop on plus adds", function()
  local t = setup({ { name = "Travel", key = "F", n = 2 } })
  local ring = t.ns.RingStore.get(1)
  local V = t.ns.Skin.RingView
  t.press(1, true); t.press(1, false)
  t.cursor = { kind = "item", id = 50 }
  t.client.fire("CURSOR_CHANGED")
  h.eq(t.view.plus.button:IsShown(), true)
  local s1 = V.slotAt(t.view, 1)
  s1._scripts.OnReceiveDrag(s1)
  h.eq(ring.slots[1], { kind = "item", id = 50 })
  h.eq(t.picked, { { kind = "spell", id = 1 } }) -- the old slot goes on the cursor
  h.eq(s1:GetAttribute("spell"), 50)
  t.cursor = { kind = "toy", id = 60 }
  t.view.plus.button._scripts.OnReceiveDrag(t.view.plus.button)
  h.eq(#ring.slots, 3)
  h.eq(ring.slots[3], { kind = "toy", id = 60 })
  h.eq(t.input.cleared > 0, true)
  t.cursor = nil
  t.client.fire("CURSOR_CHANGED")
  h.eq(t.view.plus.button:IsShown(), false)
  -- dragging a slot off picks it up and removes it
  local s2 = V.slotAt(t.view, 2)
  h.eq(s2._drag, { "LeftButton" })
  s2._scripts.OnDragStart(s2)
  h.eq(t.picked[2], { kind = "spell", id = 2 })
  h.eq(#ring.slots, 2)
  h.eq(t.view.n, 2)
  t.cleanup()
end)

h.test("no plus slot on a full ring", function()
  local t = setup({ { name = "Travel", key = "F", n = 12 } })
  t.press(1, true); t.press(1, false)
  t.cursor = { kind = "item", id = 50 }
  t.client.fire("CURSOR_CHANGED")
  h.eq(t.view.plus.button:IsShown(), false)
  t.cleanup()
end)

h.test("bindings follow store changes out of combat", function()
  local t = setup({ { name = "Travel", key = "F", n = 1 } })
  local S = t.ns.RingStore
  local b1 = t.launcher(1)
  S.setKey(1, "G")
  h.eq(t.input.bindings.F, nil)
  h.eq(t.input.bindings.G.owner, b1)
  t.client.setCombat(true)
  S.setKey(1, "H")
  h.eq(t.input.bindings.G.owner, b1) -- unchanged in combat
  h.eq(t.input.bindings.H, nil)
  t.client.setCombat(false)
  t.client.fire("PLAYER_REGEN_ENABLED")
  h.eq(t.input.bindings.G, nil)
  h.eq(t.input.bindings.H.owner, b1)
  -- deleting the open ring closes it and frees its key
  t.press(1, true); t.press(1, false)
  S.delete(1)
  h.eq(t.ns.RingsModule.openUid(), nil)
  h.eq(t.input.bindings.H, nil)
  h.eq(b1:GetAttribute("type"), nil)
  -- the next ring with uid 1 reuses the launcher
  local ring = S.new("Again")
  S.setKey(ring.uid, "J")
  h.eq(t.launcher(1), b1)
  h.eq(t.input.bindings.J.owner, b1)
  t.cleanup()
end)

h.test("drag edits fire the store change", function()
  local t = setup({ { name = "Travel", key = "F", n = 2 } })
  local n = 0
  t.ns.RingStore.onChange(function() n = n + 1 end)
  local V = t.ns.Skin.RingView
  t.press(1, true); t.press(1, false)
  t.cursor = { kind = "item", id = 50 }
  local s1 = V.slotAt(t.view, 1)
  s1._scripts.OnReceiveDrag(s1)
  h.eq(n, 1)
  t.view.plus.button._scripts.OnReceiveDrag(t.view.plus.button)
  h.eq(n, 2)
  t.cursor = nil
  local s2 = V.slotAt(t.view, 2)
  s2._scripts.OnDragStart(s2)
  h.eq(n, 3)
  h.eq(t.view.n, 2)
  t.cleanup()
end)

h.test("a drag can start outside an open tap ring", function()
  local t = setup({ { name = "Travel", key = "F", n = 2 } })
  t.press(1, true); t.press(1, false)
  t.view.holder._mouseOver = false
  -- the press that starts a drag from the bags does not close the ring
  t.client.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  h.eq(t.ns.RingsModule.openUid(), 1)
  t.cursor = { kind = "item", id = 50 }
  t.client.fire("CURSOR_CHANGED")
  -- let go outside with the item still on the cursor: still open
  t.client.fire("GLOBAL_MOUSE_UP", "LeftButton")
  h.eq(t.ns.RingsModule.openUid(), 1)
  -- dropped on the "+" slot
  t.view.plus.button._scripts.OnReceiveDrag(t.view.plus.button)
  h.eq(#t.ns.RingStore.get(1).slots, 3)
  t.cursor = nil
  t.view.holder._mouseOver = true
  t.client.fire("GLOBAL_MOUSE_UP", "LeftButton")
  h.eq(t.ns.RingsModule.openUid(), 1) -- over the ring
  -- an empty-handed click outside closes it
  t.view.holder._mouseOver = false
  t.client.fire("GLOBAL_MOUSE_DOWN", "LeftButton")
  t.client.fire("GLOBAL_MOUSE_UP", "LeftButton")
  h.eq(t.ns.RingsModule.openUid(), nil)
  t.cleanup()
end)

h.test("a slot edit while the key is held: the key up uses nothing", function()
  local t = setup({ { name = "Travel", key = "F", n = 2 } })
  local b = t.launcher(1)
  local binds, clears = 0, 0
  local set, clear = _G.SetOverrideBindingClick, _G.ClearOverrideBindings
  _G.SetOverrideBindingClick = function(...) binds = binds + 1; return set(...) end
  _G.ClearOverrideBindings = function(...) clears = clears + 1; return clear(...) end
  local ok, err = pcall(function()
    t.input.setCursor(500, 400)
    t.press(1, true)
    t.cursor = { kind = "item", id = 50 }
    t.client.fire("CURSOR_CHANGED")
    t.view.plus.button._scripts.OnReceiveDrag(t.view.plus.button)
    t.cursor = nil
    h.eq(#t.ns.RingStore.get(1).slots, 3)
    h.eq(t.view.n, 3) -- laid out again
    h.eq(binds, 0) -- the held key's binding is left alone
    h.eq(clears, 0)
    h.eq(t.input.bindings.F.owner, b)
    -- the cursor still sits on a slot when the key comes up
    t.input.setCursor(560, 400)
    t.tick()
    t.input.setTime(101)
    b._scripts.PreClick(b, "LeftButton", false)
    h.eq(b:GetAttribute("type"), nil)
    h.eq(b:GetAttribute("spell"), nil)
    b._scripts.PostClick(b, "LeftButton", false)
    -- the ring stays open as after a tap
    h.eq(t.ns.RingsModule.openUid(), 1)
    -- a drag off while held does the same
    t.press(1, true)
    local V = t.ns.Skin.RingView
    local s1 = V.slotAt(t.view, 1)
    s1._scripts.OnDragStart(s1)
    t.input.setCursor(560, 400)
    t.tick()
    t.input.setTime(102)
    b._scripts.PreClick(b, "LeftButton", false)
    h.eq(b:GetAttribute("type"), nil)
    b._scripts.PostClick(b, "LeftButton", false)
    h.eq(binds, 0)
    -- a key change still moves the binding
    t.ns.RingStore.setKey(1, "G")
    h.eq(t.input.bindings.F, nil)
    h.eq(t.input.bindings.G.owner, b)
  end)
  _G.SetOverrideBindingClick, _G.ClearOverrideBindings = set, clear
  t.cleanup()
  if not ok then error(err, 0) end
end)

h.test("a slot click while the key is held closes the ring, the key up uses nothing", function()
  local t = setup({ { name = "Travel", key = "F", n = 4 } })
  local b = t.launcher(1)
  t.input.setCursor(500, 400)
  t.press(1, true)
  t.input.setCursor(560, 400)
  t.tick()
  local slot = t.ns.Skin.RingView.slotAt(t.view, 2)
  slot._scripts.PostClick(slot, "LeftButton", false)
  h.eq(t.ns.RingsModule.openUid(), nil)
  t.input.setTime(101)
  b._scripts.PreClick(b, "LeftButton", false)
  h.eq(b:GetAttribute("type"), nil)
  b._scripts.PostClick(b, "LeftButton", false)
  h.eq(t.ns.RingsModule.openUid(), nil)
  t.cleanup()
end)

h.test("the rings are read again at login when the name was not known yet", function()
  local t = setup({ { name = "Travel", key = "F", n = 1 } })
  _G.UnitName = function() return nil end
  t.ns.RingStore.changed()
  h.eq(t.input.bindings.F, nil) -- no character yet: no rings
  _G.UnitName = function() return "Me" end
  t.client.fire("PLAYER_LOGIN")
  h.eq(t.input.bindings.F.owner, t.launcher(1))
  t.cleanup()
end)

local h = ...
local fakes = dofile("tests/fakes.lua")

-- A fake LibEditMode that records what the glue registers.
local function fakeLem(active)
  local lem = {
    active = active, frames = {}, settings = {}, buttons = {}, callbacks = {}, events = {},
    SettingType = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" },
  }
  function lem:AddFrame(frame, callback, default, name)
    self.frames[#self.frames + 1] = { frame = frame, default = default, name = name }
    self.callbacks[frame] = callback
  end
  function lem:AddFrameSettings(frame, settings) self.settings[frame] = settings end
  function lem:AddFrameSettingsButtons(frame, buttons) self.buttons[frame] = buttons end
  function lem:RegisterCallback(event, fn)
    self.events[event] = self.events[event] or {}
    table.insert(self.events[event], fn)
  end
  function lem:GetActiveLayoutName() return self.active end
  function lem:fire(event, ...)
    for _, fn in ipairs(self.events[event] or {}) do fn(...) end
  end
  return lem
end

-- Runs fn(ns, lem, client) with a fake client and a fake LibStub (no
-- LibEditMode when opts.noLem), then restores the globals even on failure.
local function with(opts, fn)
  local client = fakes.client{}
  local lem = not opts.noLem and fakeLem(opts.active or "Modern") or nil
  local ok, err = pcall(fakes.withGlobals, { LibStub = fakes.libstub({ LibEditMode = lem }) }, function()
    local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/BarsCopy.lua", "Core/Modules.lua", "Core/Combat.lua",
      "Core/Options.lua", "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua" })
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, lem, client)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function define(ns, id, extra)
  local spec = {
    id = id, label = "Label " .. id, kind = "unit",
    defaults = { width = 200 },
    settings = { { section = "Size", controls = {
      { key = "width", type = "slider", label = "Width", min = 80, max = 400, step = 1 },
    } } },
    defaultPosition = { point = "CENTER", x = 0, y = -100 },
    create = function(spec)
      spec.created = (spec.created or 0) + 1
      spec.frame = CreateFrame("Frame", "AnotherHUDTest_" .. spec.id, UIParent)
    end,
  }
  for k, v in pairs(extra or {}) do spec[k] = v end
  return ns.Modules.define(spec)
end

local function lastPoint(frame)
  for i = #frame.calls, 1, -1 do
    local c = frame.calls[i]
    if c[1] == "SetPoint" then return c end
  end
end

h.test("registers every enabled module", function()
  with({}, function(ns, lem)
    local a, b = define(ns, "a"), define(ns, "b")
    ns.EditMode.Glue.registerAll()
    h.eq(#lem.frames, 2)
    h.eq(lem.frames[1].frame, a.frame)
    h.eq(lem.frames[1].name, "Label a")
    h.eq(lem.frames[1].default, { point = "CENTER", x = 0, y = -100 })
    h.eq(lem.frames[2].frame, b.frame)
    h.eq(#lem.settings[a.frame], 4) -- header + width, Quality of life header + Hide
    local texts = {}
    for _, button in ipairs(lem.buttons[a.frame]) do texts[#texts + 1] = button.text end
    -- only Settings: the library adds its own Reset Settings / Reset Position
    h.eq(texts, { "Settings" })
    h.eq(#lem.events.layout, 1)
    -- a second call registers nothing twice and creates nothing again
    ns.EditMode.Glue.registerAll()
    h.eq(#lem.frames, 2)
    h.eq(a.created, 1)
  end)
end)

h.test("skips disabled modules", function()
  with({}, function(ns, lem)
    define(ns, "a")
    local b = define(ns, "b")
    ns.Modules.setEnabled("b", false)
    ns.EditMode.Glue.registerAll()
    h.eq(#lem.frames, 1)
    h.eq(lem.frames[1].name, "Label a")
    h.eq(b.created, nil)
    h.eq(b.frame, nil)
  end)
end)

h.test("create waits for combat to end", function()
  with({}, function(ns, lem, client)
    local a = define(ns, "a")
    client.setCombat(true)
    ns.EditMode.Glue.registerAll()
    h.eq(a.frame, nil)
    h.eq(#lem.frames, 0)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(a.created, 1)
    h.eq(#lem.frames, 1)
  end)
end)

h.test("onMove saves per layout", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    -- far from the screen edges and centre lines (1920 x 1080): no snap
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 500, 500, 100, 50
    lem.callbacks[a.frame](a.frame, "Layout 2", "CENTER", -410, -15)
    h.eq(ns.db.positions["Layout 2"].a, { point = "CENTER", x = -410, y = -15 })
    h.eq(ns.db.positions.Modern, nil)
    -- no layout name from the library: the active one
    lem.callbacks[a.frame](a.frame, nil, "CENTER", -400, -15)
    h.eq(ns.db.positions.Modern.a, { point = "CENTER", x = -400, y = -15 })
  end)
end)

h.test("onMove snaps to the screen edge and other frames", function()
  with({}, function(ns, lem)
    local a, b = define(ns, "a"), define(ns, "b")
    ns.EditMode.Glue.registerAll()
    -- a: left edge 4 px from the screen's left edge
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 4, 300, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "LEFT", 4, -215)
    h.eq(ns.db.positions.Modern.a, { point = "LEFT", x = 0, y = -215 })
    h.eq(lastPoint(a.frame), { "SetPoint", "LEFT", UIParent, "LEFT", 0, -215 })
    -- b: bottom edge 5 px above a's top edge (350)
    b.frame._left, b.frame._bottom, b.frame._width, b.frame._height = 300, 355, 100, 50
    lem.callbacks[b.frame](b.frame, "Modern", "BOTTOMLEFT", 300, 355)
    h.eq(ns.db.positions.Modern.b, { point = "BOTTOMLEFT", x = 300, y = 350 })
    -- the library's own Reset Position passes the default: kept as it is
    a.frame._left = 3
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", 0, -100)
    h.eq(ns.db.positions.Modern.a, { point = "CENTER", x = 0, y = -100 })
  end)
end)

h.test("arrow-key nudge leaves a snap line, a drag still snaps", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 4, 300, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "LEFT", 4, -215)
    h.eq(ns.db.positions.Modern.a, { point = "LEFT", x = 0, y = -215 })
    -- one arrow-key step (1 px on one axis) off the snapped edge: kept
    a.frame._left = 1
    lem.callbacks[a.frame](a.frame, "Modern", "LEFT", 1, -215)
    h.eq(ns.db.positions.Modern.a, { point = "LEFT", x = 1, y = -215 })
    -- the library re-reads the position from the frame: float noise on the
    -- other axis is still a nudge
    a.frame._left = 2
    lem.callbacks[a.frame](a.frame, "Modern", "LEFT", 2, -215.000001)
    h.eq(ns.db.positions.Modern.a, { point = "LEFT", x = 2, y = -215.000001 })
    -- a drag (both axes) within the threshold snaps again
    a.frame._left, a.frame._bottom = 5, 310
    lem.callbacks[a.frame](a.frame, "Modern", "LEFT", 5, -205)
    h.eq(ns.db.positions.Modern.a, { point = "LEFT", x = 0, y = -205 })
  end)
end)

h.test("snap distance comes from Theme.sizes", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    ns.Theme.sizes.snapDistance = 2
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 4, 300, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "LEFT", 4, -215)
    h.eq(ns.db.positions.Modern.a, { point = "LEFT", x = 4, y = -215 })
  end)
end)

h.test("layout rename moves its positions, delete drops them", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    h.eq(#lem.events.rename, 1)
    h.eq(#lem.events.delete, 1)
    ns.db.positions["Layout 2"] = { a = { point = "LEFT", x = 20, y = 30 } }
    ns.db.positions.Other = { a = { point = "TOP", x = 1, y = 2 } }
    ns.db.lastLayout = "Layout 2"
    lem:fire("rename", "Layout 2", "Raid", 3)
    h.eq(ns.db.positions["Layout 2"], nil)
    h.eq(ns.db.positions.Raid, { a = { point = "LEFT", x = 20, y = 30 } })
    h.eq(ns.db.lastLayout, "Raid")
    -- renaming a layout that is not the last one seen keeps lastLayout
    lem:fire("rename", "Other", "Solo", 4)
    h.eq(ns.db.positions.Solo, { a = { point = "TOP", x = 1, y = 2 } })
    h.eq(ns.db.lastLayout, "Raid")
    -- a rename of a layout with nothing saved changes nothing
    lem:fire("rename", "Empty", "Still empty", 5)
    h.eq(ns.db.positions["Still empty"], nil)
    lem:fire("delete", "Solo")
    h.eq(ns.db.positions.Solo, nil)
    h.eq(ns.db.positions.Raid.a.x, 20)
    h.eq(a.frame ~= nil, true)
  end)
end)

h.test("Edit Mode name is translated", function()
  with({}, function(ns, lem)
    rawset(ns.L, "Label a", "Beschriftung a")
    define(ns, "a")
    ns.EditMode.Glue.registerAll()
    h.eq(lem.frames[1].name, "Beschriftung a")
  end)
end)

h.test("new layout uses default position", function()
  with({}, function(ns, lem)
    local a = define(ns, "a", { defaultPosition = { point = "TOP", x = 0, y = -100 } })
    ns.db.positions.Modern = { a = { point = "LEFT", x = 20, y = 30 } }
    ns.EditMode.Glue.registerAll()
    h.eq(lastPoint(a.frame), { "SetPoint", "LEFT", UIParent, "LEFT", 20, 30 })
    lem:fire("layout", "Layout 2", 3)
    h.eq(lastPoint(a.frame), { "SetPoint", "TOP", UIParent, "TOP", 0, -100 })
    lem:fire("layout", "Modern", 1)
    h.eq(lastPoint(a.frame), { "SetPoint", "LEFT", UIParent, "LEFT", 20, 30 })
    -- no defaultPosition at all: the screen centre
    local b = define(ns, "b", { defaultPosition = false })
    ns.EditMode.Glue.registerAll()
    lem:fire("layout", "Layout 3", 4)
    h.eq(lastPoint(b.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 0, 0 })
  end)
end)

h.test("positions queue in combat", function()
  with({}, function(ns, lem, client)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    ns.db.positions["Layout 2"] = { a = { point = "LEFT", x = 5, y = 6 } }
    client.setCombat(true)
    lem:fire("layout", "Layout 2", 3)
    h.eq(lastPoint(a.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 0, -100 })
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(lastPoint(a.frame), { "SetPoint", "LEFT", UIParent, "LEFT", 5, 6 })
  end)
end)

h.test("settings button opens the settings window", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    local buttons = lem.buttons[a.frame]
    -- Settings: no Settings window yet, a chat line instead
    local said
    ns.Util.say = function(msg) said = msg end
    buttons[1].click()
    h.eq(said, "Settings window comes later")
    local opened
    ns.UI = { Settings = { open = function(id) opened = id end } }
    buttons[1].click()
    h.eq(opened, "a")
  end)
end)

h.test("library reset rows go through Options.set and onMove", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    -- the library's Reset Settings calls set(layout, default, true) per row
    ns.Options.set("a", "width", 300)
    for _, row in ipairs(lem.settings[a.frame]) do
      if row.set and row.default ~= nil then row.set("Modern", row.default, true) end
    end
    h.eq(ns.Options.get("a", "width"), 200)
    -- its Reset Position calls our move callback with the default
    ns.db.positions.Modern = { a = { point = "LEFT", x = 20, y = 30 } }
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 2, 2, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", 0, -100)
    h.eq(ns.db.positions.Modern.a, { point = "CENTER", x = 0, y = -100 })
  end)
end)

h.test("frames anchor to their parent", function()
  with({}, function(ns, lem)
    local holder = fakes.frame("Holder")
    local a = define(ns, "a", { create = function(spec)
      spec.frame = CreateFrame("Frame", "AnotherHUDTest_a", holder)
      spec.frame._parent = holder -- the fake CreateFrame ignores the parent
    end })
    ns.EditMode.Glue.registerAll()
    h.eq(lastPoint(a.frame), { "SetPoint", "CENTER", holder, "CENTER", 0, -100 })
  end)
end)

h.test("works without LibEditMode", function()
  with({ noLem = true }, function(ns)
    local a = define(ns, "a")
    local b = define(ns, "b")
    ns.db.lastLayout = "Modern"
    ns.db.positions.Modern = { b = { point = "LEFT", x = 20, y = 30 } }
    ns.EditMode.Glue.registerAll()
    h.eq(lastPoint(a.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 0, -100 })
    h.eq(lastPoint(b.frame), { "SetPoint", "LEFT", UIParent, "LEFT", 20, 30 })
  end)
  -- and without LibStub at all
  local client = fakes.client{}
  local ok, err = pcall(fakes.withGlobals, { LibStub = fakes.NIL }, function()
    local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/BarsCopy.lua", "Core/Modules.lua", "Core/Combat.lua",
      "Core/Options.lua", "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua" })
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    h.eq(lastPoint(a.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 0, -100 })
  end)
  client.restore()
  if not ok then error(err, 0) end
end)

h.test("Core.init loads saved state and registers", function()
  with({}, function(ns, lem)
    local core = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/BarsCopy.lua", "Core/Modules.lua", "Core/Combat.lua",
      "Core/Options.lua", "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua", "Core/Core.lua" })
    define(core, "a")
    local db, chardb
    fakes.withGlobals({ AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL }, function()
      core.Core.init()
      db, chardb = _G.AnotherHUDDB, _G.AnotherHUDCharDB
    end)
    h.eq(type(db.positions), "table")
    h.eq(chardb.profile, "Default")
    h.eq(core.db, db)
    h.eq(#lem.frames, 1)
  end)
end)

h.test("Boot starts the addon on its ADDON_LOADED", function()
  local client = fakes.client{}
  local units = fakes.units({})
  local ok, err = pcall(fakes.withGlobals, { LibStub = fakes.NIL, AnotherHUDDB = fakes.NIL,
    AnotherHUDCharDB = fakes.NIL }, function()
    local ns = h.load(h.toc())
    client.fire("ADDON_LOADED", "SomeOtherAddon")
    h.eq(ns.db, nil)
    client.fire("ADDON_LOADED", "AnotherHUD")
    h.eq(type(ns.db), "table")
    h.eq(ns.db, _G.AnotherHUDDB)
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end)

h.test("German button label fits 24 glyphs", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  for _, text in ipairs({ "Settings" }) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
    h.eq(ns.Options.glyphs(ns.L[text]) <= 24, true, ns.L[text])
  end
end)

h.test("enter and exit reach onEditMode", function()
  with({}, function(ns, lem)
    local got = {}
    local a = define(ns, "a", { onEditMode = function(_, active) got[#got + 1] = active end })
    local b = define(ns, "b", { onEditMode = function() error("boom") end })
    local c = define(ns, "c", { onEditMode = function(_, active) got[#got + 1] = "c" .. tostring(active) end })
    h.eq(ns.EditMode.Glue.inEditMode(), false)
    ns.EditMode.Glue.registerAll()
    h.eq(#lem.events.enter, 1)
    h.eq(#lem.events.exit, 1)
    local errors = {}
    local old = geterrorhandler
    geterrorhandler = function() return function(e) errors[#errors + 1] = e end end
    local ok, err = pcall(function()
      lem:fire("enter")
      h.eq(ns.EditMode.Glue.inEditMode(), true)
      lem:fire("exit")
    end)
    geterrorhandler = old
    if not ok then error(err, 0) end
    h.eq(ns.EditMode.Glue.inEditMode(), false)
    h.eq(got, { true, "ctrue", false, "cfalse" })
    h.eq(#errors, 2)
    h.eq(a.frame ~= nil and b.frame ~= nil and c.frame ~= nil, true)
  end)
end)

h.test("a module registered during Edit Mode is told at once", function()
  with({}, function(ns, lem)
    lem.IsInEditMode = function() return true end
    local got = {}
    define(ns, "a", { onEditMode = function(_, active) got[#got + 1] = active end })
    ns.EditMode.Glue.registerAll()
    h.eq(got, { true })
  end)
end)

h.test("inEditMode is false without the library", function()
  with({ noLem = true }, function(ns)
    ns.EditMode.Glue.registerAll()
    h.eq(ns.EditMode.Glue.inEditMode(), false)
  end)
end)

h.test("isMoved (onPosition spec): false with no saved spot, true after a move, false after Reset Position", function()
  with({}, function(ns, lem)
    local a = define(ns, "a", { onPosition = function() end })
    ns.EditMode.Glue.registerAll()
    h.eq(ns.EditMode.Glue.isMoved(a), false)
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 500, 500, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", -410, -15)
    h.eq(ns.EditMode.Glue.isMoved(a), true)
    -- another layout without a saved spot
    lem.active = "Layout 2"
    h.eq(ns.EditMode.Glue.isMoved(a), false)
    lem.active = "Modern"
    -- the library's Reset Position passes the default: the saved spot goes
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", 0, -100)
    h.eq(ns.db.positions.Modern.a, nil)
    h.eq(ns.EditMode.Glue.isMoved(a), false)
  end)
end)

h.test("isMoved (onPosition spec): after Reset, a changed default next session is not moved; a move is", function()
  with({}, function(ns, lem)
    local a = define(ns, "a", { onPosition = function() end })
    ns.EditMode.Glue.registerAll()
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 500, 500, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", -410, -15)
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", 0, -100)
    -- next session: Blizzard's spot (the default) shifted a little
    a.defaultPosition = { point = "CENTER", x = 1, y = -98 }
    h.eq(ns.EditMode.Glue.isMoved(a), false)
    h.eq(ns.EditMode.Glue.position(a, "Modern"), { point = "CENTER", x = 1, y = -98 })
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", -300, 40)
    h.eq(ns.EditMode.Glue.isMoved(a), true)
  end)
end)

h.test("isMoved (onPosition spec): a saved spot that equals the default still counts as moved", function()
  with({}, function(ns, lem)
    local a = define(ns, "a", { onPosition = function() end })
    ns.EditMode.Glue.registerAll()
    -- saved by an older version, or a default that changed since
    ns.db.positions.Modern = { a = { point = "CENTER", x = 0, y = -100 } }
    h.eq(ns.EditMode.Glue.isMoved(a), true)
  end)
end)

h.test("Reset Position for a spec without onPosition still saves the default", function()
  with({}, function(ns, lem)
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 500, 500, 100, 50
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", -410, -15)
    lem.callbacks[a.frame](a.frame, "Modern", "CENTER", 0, -100)
    h.eq(ns.db.positions.Modern.a, { point = "CENTER", x = 0, y = -100 })
  end)
end)

h.test("onPosition is called after a move and after a layout change; an error in it does not stop the others",
  function()
    with({}, function(ns, lem)
      local got = {}
      local a = define(ns, "a", { onPosition = function(spec)
        got[#got + 1] = spec.id .. ":" .. ns.db.positions.Modern.a.x
      end })
      define(ns, "b", { onPosition = function() error("boom") end })
      local c = define(ns, "c", { onPosition = function(spec)
        got[#got + 1] = spec.id .. ":" .. tostring(ns.db.lastLayout)
      end })
      ns.EditMode.Glue.registerAll()
      h.eq(got, {})
      a.frame._left, a.frame._bottom, a.frame._width, a.frame._height = 500, 500, 100, 50
      lem.callbacks[a.frame](a.frame, "Modern", "CENTER", -410, -15)
      h.eq(got, { "a:-410" }, "only the moved module, after the save")
      local errors = {}
      local old = geterrorhandler
      _G.geterrorhandler = function() return function(e) errors[#errors + 1] = e end end
      local ok, err = pcall(function()
        got = {}
        lem:fire("layout", "Layout 2", 3)
      end)
      _G.geterrorhandler = old
      if not ok then error(err, 0) end
      h.eq(got, { "a:-410", "c:Layout 2" })
      h.eq(#errors, 1)
      h.eq(lastPoint(c.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 0, -100 }, "placed before")
    end)
  end)

h.test("setPosition saves for the active layout, places the frame and calls onPosition", function()
  with({}, function(ns, lem)
    local got = {}
    local a = define(ns, "a", { onPosition = function(spec)
      got[#got + 1] = spec.id .. ":" .. ns.db.positions["Layout 2"].a.x
    end })
    ns.EditMode.Glue.registerAll()
    lem.active = "Layout 2"
    ns.EditMode.Glue.setPosition(a, { point = "CENTER", x = 120, y = -40 })
    h.eq(ns.db.positions["Layout 2"].a, { point = "CENTER", x = 120, y = -40 })
    h.eq(ns.db.positions.Modern, nil, "other layouts untouched")
    h.eq(lastPoint(a.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 120, -40 })
    h.eq(got, { "a:120" })
    h.eq(ns.EditMode.Glue.isMoved(a), true)
  end)
end)

h.test("forget deletes only the active layout's spot and calls onPosition", function()
  with({}, function(ns, lem)
    local calls = 0
    local a = define(ns, "a", { onPosition = function() calls = calls + 1 end })
    ns.EditMode.Glue.registerAll()
    ns.db.positions.Modern = { a = { point = "CENTER", x = 5, y = 6 } }
    ns.db.positions["Layout 2"] = { a = { point = "CENTER", x = 7, y = 8 } }
    ns.EditMode.Glue.forget(a)
    h.eq(ns.db.positions.Modern.a, nil)
    h.eq(ns.db.positions["Layout 2"].a, { point = "CENTER", x = 7, y = 8 })
    h.eq(lastPoint(a.frame), { "SetPoint", "CENTER", UIParent, "CENTER", 0, -100 }, "back at its default")
    h.eq(calls, 1)
    h.eq(ns.EditMode.Glue.isMoved(a), false)
    -- nothing saved: still fine
    ns.EditMode.Glue.forget(a)
    h.eq(calls, 2)
  end)
end)

h.test("a module's own buttons (spec.buttons) come after Settings; other modules keep only Settings", function()
  with({}, function(ns, lem)
    local clicked = 0
    local a = define(ns, "a", { buttons = {
      { text = "Reset all windows", click = function() clicked = clicked + 1 end },
      { text = "no click" },
    } })
    local b = define(ns, "b")
    ns.EditMode.Glue.registerAll()
    local list = lem.buttons[a.frame]
    h.eq(#list, 2)
    h.eq(list[1].text, "Settings")
    h.eq(list[2].text, "Reset all windows")
    list[2].click()
    h.eq(clicked, 1)
    h.eq(#lem.buttons[b.frame], 1)
  end)
end)

h.test("Core.init goes on when the options page throws (reported)", function()
  with({}, function(ns, lem)
    local core = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/BarsCopy.lua", "Core/Modules.lua",
      "Core/Combat.lua", "Core/Options.lua", "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua",
      "Core/Core.lua" })
    define(core, "a")
    local slash = false
    core.UI = { Settings = {
      register = function() error("assertion failed!") end,
      registerSlash = function() slash = true end,
    } }
    local errors = {}
    fakes.withGlobals({ AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL,
      geterrorhandler = function() return function(e) errors[#errors + 1] = e end end }, function()
      core.Core.init()
    end)
    h.eq(#errors, 1)
    h.eq(tostring(errors[1]):find("assertion failed!", 1, true) ~= nil, true)
    h.eq(slash, true)
    h.eq(#lem.frames, 1, "Edit Mode registration still ran")
  end)
end)

h.test("registerAll skips modules on Blizzard's panels (spec.system)", function()
  with({}, function(ns, lem)
    local bar = define(ns, "bar1", { system = { name = "ActionBar" } })
    local a = define(ns, "a")
    ns.EditMode.Glue.registerAll()
    h.eq(bar.created, nil, "create did not run")
    h.eq(#lem.frames, 1)
    h.eq(lem.frames[1].frame, a.frame)
  end)
end)

h.test("Core.init creates enabled system modules once and skips disabled ones", function()
  with({}, function(_, lem)
    local core = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/BarsCopy.lua", "Core/Modules.lua", "Core/Combat.lua",
      "Core/Options.lua", "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua", "Core/Core.lua" })
    local made = { bar1 = 0, bar2 = 0 }
    for id in pairs(made) do
      core.Modules.define({ id = id, label = id, kind = "bar", system = { name = "ActionBar" },
        create = function(spec) made[id] = made[id] + 1; spec.frame = CreateFrame("Frame", nil, UIParent) end })
    end
    local saved = { profiles = { Default = { modules = { bar2 = { enabled = false } } } } }
    fakes.withGlobals({ AnotherHUDDB = saved, AnotherHUDCharDB = fakes.NIL }, function()
      core.Core.init()
    end)
    h.eq(made, { bar1 = 1, bar2 = 0 })
    h.eq(#lem.frames, 0, "Blizzard's panel owns them")
  end)
end)

-- Frames that are not modules (the on-screen ring buttons, UI/RingButtons.lua).
h.test("addFrame before registerAll waits for the library, then saves per layout", function()
  with({}, function(ns, lem)
    local f = CreateFrame("Frame", "AnotherHUDTest_ring", UIParent)
    local G = ns.EditMode.Glue
    G.addFrame("ring:1", f, "Ring: Travel", { point = "CENTER", x = -200, y = -150 })
    h.eq(#lem.frames, 0)
    G.registerAll()
    h.eq(#lem.frames, 1)
    h.eq(lem.frames[1].frame, f)
    h.eq(lem.frames[1].name, "Ring: Travel")
    h.eq(lem.frames[1].default, { point = "CENTER", x = -200, y = -150 })
    -- no settings panel and no Settings button for a frame that is not a module
    h.eq(lem.settings[f], nil)
    h.eq(lem.buttons[f], nil)
    h.eq(lastPoint(f), { "SetPoint", "CENTER", UIParent, "CENTER", -200, -150 })
    f._left, f._bottom, f._width, f._height = 500, 300, 36, 36
    lem.callbacks[f](f, "Modern", "CENTER", -410, -15)
    h.eq(ns.db.positions.Modern["ring:1"], { point = "CENTER", x = -410, y = -15 })
    lem:fire("layout", "Layout 2", 3)
    h.eq(lastPoint(f), { "SetPoint", "CENTER", UIParent, "CENTER", -200, -150 })
  end)
end)

h.test("addFrame after registerAll registers at once", function()
  with({}, function(ns, lem)
    local G = ns.EditMode.Glue
    G.registerAll()
    ns.db.positions.Modern = { ["ring:2"] = { point = "LEFT", x = 20, y = 30 } }
    local f = CreateFrame("Frame", "AnotherHUDTest_ring", UIParent)
    G.addFrame("ring:2", f, "Ring: Toys", { point = "CENTER", x = 0, y = 0 })
    h.eq(#lem.frames, 1)
    h.eq(lastPoint(f), { "SetPoint", "LEFT", UIParent, "LEFT", 20, 30 })
    -- a second add of the same id registers nothing twice
    G.addFrame("ring:2", f, "Ring: Toys", { point = "CENTER", x = 0, y = 0 })
    h.eq(#lem.frames, 1)
  end)
end)

h.test("removeFrame stops saving; adding it again does not register it twice", function()
  with({}, function(ns, lem)
    local G = ns.EditMode.Glue
    G.registerAll()
    local f = CreateFrame("Frame", "AnotherHUDTest_ring", UIParent)
    G.addFrame("ring:1", f, "Ring: Travel", { point = "CENTER", x = 0, y = 0 })
    G.removeFrame("ring:1")
    f._left, f._bottom, f._width, f._height = 500, 300, 36, 36
    lem.callbacks[f](f, "Modern", "CENTER", -410, -15)
    h.eq(ns.db.positions.Modern, nil)
    -- a layout change no longer moves it
    local n = #f.calls
    lem:fire("layout", "Layout 2", 3)
    h.eq(#f.calls, n)
    -- back again: the library already knows the frame
    G.addFrame("ring:1", f, "Ring: Travel", { point = "CENTER", x = 0, y = 0 })
    h.eq(#lem.frames, 1)
    lem.callbacks[f](f, "Modern", "CENTER", -410, -15)
    h.eq(ns.db.positions.Modern["ring:1"], { point = "CENTER", x = -410, y = -15 })
    G.removeFrame("nothing") -- an unknown id is fine
  end)
end)

h.test("addFrame without LibEditMode places the frame", function()
  with({ noLem = true }, function(ns)
    local G = ns.EditMode.Glue
    ns.db.lastLayout = "Modern"
    ns.db.positions.Modern = { ["ring:1"] = { point = "LEFT", x = 20, y = 30 } }
    local f = CreateFrame("Frame", "AnotherHUDTest_ring", UIParent)
    G.addFrame("ring:1", f, "Ring: Travel", { point = "CENTER", x = 0, y = 0 })
    G.registerAll()
    h.eq(lastPoint(f), { "SetPoint", "LEFT", UIParent, "LEFT", 20, 30 })
    local g = CreateFrame("Frame", "AnotherHUDTest_ring2", UIParent)
  end)
end)

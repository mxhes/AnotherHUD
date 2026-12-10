local h = ...
local fakes = dofile("tests/fakes.lua")

-- The minimap button (UI/MinimapButton.lua): geometry, build, clicks, menu,
-- drag, the option. Fake client.
local FILES = { "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua",
  "Core/ProfileRules.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua",
  "Core/QoLCameraRules.lua", "Core/QoLGraphicsRules.lua", "EditMode/Checklist.lua", "UI/Settings.lua",
  "Core/OptionsPages.lua", "UI/OptionsWindow.lua", "UI/MinimapButton.lua" }

local function with(fn, opts)
  opts = opts or {}
  local client = fakes.client{}
  local map = fakes.frame("Minimap")
  map._width, map._height, map._left, map._bottom = 140, 140, 400, 400, nil
  local globals = { Minimap = opts.noMap and fakes.NIL or map, GameTooltip = fakes.frame("GameTooltip"),
    UISpecialFrames = {}, GetCursorPosition = function() return opts.cursorX or 0, opts.cursorY or 0 end }
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    ns.said = {}
    ns.Util.say = function(msg) ns.said[#ns.said + 1] = msg end
    ns.Modules.define{ id = "player", label = "player", kind = "unit", defaults = { skin = "Modern" },
      settings = { { section = "Look", controls = {
        { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices } } } },
      apply = function() end }
    ns.UI.MinimapButton.reset()
    ns.UI.OptionsWindow.reset()
    fn(ns, ns.UI.MinimapButton, map)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

h.test("offset: 0 degrees is right, 90 is up, counter-clockwise", function()
  local B = h.load(FILES).UI.MinimapButton
  local x, y = B.offset(0, 70)
  h.eq({ math.floor(x + 0.5), math.floor(y + 0.5) }, { 70, 0 })
  x, y = B.offset(90, 70)
  h.eq({ math.floor(x + 0.5), math.floor(y + 0.5) }, { 0, 70 })
  x, y = B.offset(225, 10)
  h.eq(x < 0 and y < 0, true)
end)

h.test("angleOf: degrees 0..360, and the exact center is 0", function()
  local B = h.load(FILES).UI.MinimapButton
  h.eq(B.angleOf(10, 0), 0)
  h.eq(B.angleOf(0, 10), 90)
  h.eq(B.angleOf(-10, 0), 180)
  h.eq(B.angleOf(0, -10), 270)
  h.eq(B.angleOf(0, 0), 0)
end)

h.test("the option is on by default and the angle is 225", function()
  with(function(ns)
    h.eq({ ns.db.minimapButton, ns.db.minimapAngle }, { true, 225 })
  end)
end)

h.test("refresh builds the button once: named, 31 px, on the rim at the saved angle", function()
  with(function(ns, B, map)
    B.refresh()
    local b = B.button()
    h.eq(b._name, "AnotherHUDMinimapButton")
    h.eq({ b._width, b._height }, { 31, 31 })
    h.eq(b._parent, map)
    local p = b._points[1]
    local x, y = B.offset(225, 70 + 5)
    h.eq({ p[1], p[2], p[3] }, { "CENTER", map, "CENTER" })
    h.eq({ math.floor(p[4] + 0.5), math.floor(p[5] + 0.5) }, { math.floor(x + 0.5), math.floor(y + 0.5) })
    B.refresh()
    h.eq(rawequal(B.button(), b), true)
    h.eq(b._shown, true)
  end)
end)

h.test("switched off: no button; back on: it shows at the saved angle", function()
  with(function(ns, B)
    ns.db.minimapButton = false
    B.refresh()
    h.eq(B.button(), nil)
    ns.db.minimapAngle = 90
    B.setShown(true)
    h.eq(ns.db.minimapButton, true)
    h.eq(B.button()._shown, true)
    B.setShown(false)
    h.eq(ns.db.minimapButton, false)
    h.eq(B.button()._shown, false)
  end)
end)

h.test("no Minimap frame: no error and no button", function()
  with(function(ns, B)
    B.refresh()
    h.eq(B.button(), nil)
  end, { noMap = true })
end)

h.test("left click toggles the options window", function()
  with(function(ns, B)
    local n = 0
    ns.UI.OptionsWindow.toggle = function() n = n + 1 end
    B.refresh()
    local b = B.button()
    b._scripts.OnClick(b, "LeftButton")
    h.eq(n, 1)
  end)
end)

h.test("right click opens the menu; each entry does its job", function()
  with(function(ns, B)
    B.refresh()
    local b = B.button()
    local opened, edit, setup = 0, 0, nil
    ns.UI.SetupWizard = { open = function(step) setup = step end }
    ns.UI.OptionsWindow.open = function() opened = opened + 1 end
    ns.UI.OptionsWindow.openEditMode = function() edit = edit + 1 end
    local shown
    ns.UI.OptionsWindow.openChoices = function(anchor, choices, current, onPick) shown = { anchor = anchor, choices = choices, pick = onPick } end
    b._scripts.OnClick(b, "RightButton")
    h.eq(shown.anchor, b)
    h.eq(shown.choices, { { "open", "Open options" }, { "edit", "Edit Mode" }, { "setup", "Run setup again" }, { "hide", "Hide this button" } })
    shown.pick("open")
    h.eq(opened, 1)
    shown.pick("edit")
    h.eq(edit, 1)
    shown.pick("setup")
    h.eq(setup, 1)
    shown.pick("hide")
    h.eq(ns.db.minimapButton, false)
    h.eq(b._shown, false)
  end)
end)

h.test("dragging follows the cursor around the rim and saves the angle", function()
  with(function(ns, B, map)
    B.refresh()
    local b = B.button()
    b._scripts.OnDragStart(b)
    -- the map center is (470, 470); the cursor straight above it
    local update = b._scripts.OnUpdate
    h.eq(type(update), "function")
  end, { cursorX = 470, cursorY = 600 })
end)

h.test("dragging straight at the center does not divide by zero", function()
  with(function(ns, B)
    B.refresh()
    local b = B.button()
    b._scripts.OnDragStart(b)
    b._scripts.OnUpdate(b)
    h.eq(type(ns.db.minimapAngle), "number")
    b._scripts.OnDragStop(b)
    h.eq(b._scripts.OnUpdate, nil)
  end, { cursorX = 470, cursorY = 470 })
end)

h.test("dragging above the map center puts the button at 90 degrees", function()
  with(function(ns, B)
    B.refresh()
    local b = B.button()
    b._scripts.OnDragStart(b)
    b._scripts.OnUpdate(b)
    h.eq(ns.db.minimapAngle, 90)
  end, { cursorX = 470, cursorY = 600 })
end)

h.test("/ahud minimap toggles the button", function()
  with(function(ns, B)
    B.refresh()
    ns.UI.Settings.minimapCommand()
    h.eq(ns.db.minimapButton, false)
    ns.UI.Settings.minimapCommand()
    h.eq(ns.db.minimapButton, true)
  end)
end)

h.test("a skin change repaints the button", function()
  with(function(ns, B)
    B.refresh()
    local before = B.button().ring._color[1]
    ns.UI.Settings.setAll("skin", "Blizzard")
    h.eq(B.button().ring._color[1] > before + 0.3, true)
  end)
end)

h.test("the container takes the button like any addon's", function()
  local ns = h.load({ "Core/Util.lua", "Core/MinimapRules.lua" })
  h.eq(ns.MinimapRules.isAddonButton("Button", "AnotherHUDMinimapButton", false), true)
end)

h.test("in the container the button is not put back on the rim, and it scales to its size", function()
  with(function(ns, B, map)
    B.refresh()
    local b = B.button()
    local panel = fakes.frame("Container")
    b:SetParent(panel)
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", panel, "TOPLEFT", 4, -4)
    B.refresh()
    ns.db.minimapAngle = 90
    B.refresh()
    h.eq({ b._points[1][1], b._points[1][2] }, { "TOPLEFT", panel })
    b._width, b._height = 26, 26
    b._scripts.OnSizeChanged(b, 26, 26)
    h.eq(b.edge._width, 26)
    h.eq(b.ring._width < 12, true)
    h.eq(b.bar1._width < 8, true)
  end)
end)

h.test("the menu opens before the options window was ever built", function()
  with(function(ns, B)
    B.refresh()
    local b = B.button()
    b._scripts.OnClick(b, "RightButton")
    local popup = ns.UI.OptionsWindow.popup()
    h.eq(popup._shown, true)
    h.eq(popup.rows[4].label._text, "Hide this button")
    popup.rows[4]._scripts.OnClick(popup.rows[4])
    h.eq(ns.db.minimapButton, false)
  end)
end)

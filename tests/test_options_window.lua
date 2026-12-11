local h = ...
local fakes = dofile("tests/fakes.lua")

-- The options window (UI/OptionsWindow.lua): frame, nav, pages, fold-outs,
-- rows. Fake client; clicks are the widgets' OnClick scripts.
local FILES = { "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/LookRules.lua",
  "Core/ProfileRules.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua",
  "Core/QoLCameraRules.lua", "Core/QoLGraphicsRules.lua", "EditMode/Checklist.lua", "UI/Settings.lua",
  "Core/OptionsPages.lua", "UI/OptionsWindow.lua" }

local function with(fn, extra)
  local client = fakes.client{}
  local special = {}
  local globals = { UISpecialFrames = special, GameTooltip = fakes.frame("GameTooltip") }
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    ns.said = {}
    ns.Util.say = function(msg) ns.said[#ns.said + 1] = msg end
    local defaults = { skin = "Graphite" }
    ns.Modules.define{ id = "player", label = "player", kind = "unit", defaults = defaults,
      settings = { { section = "Look", controls = {
        { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices } } },
        { section = "Text", controls = ns.Fonts.controls(defaults) } },
      apply = function() end }
    ns.Modules.define{ id = "bar1", label = "Action Bar 1", kind = "bar", group = "actionbars" }
    ns.Modules.define{ id = "qolsystems", label = "Edit Mode frames", kind = "misc", qol = true,
      defaultEnabled = false, tooltip = "Adds a Hide checkbox", onToggle = function() end }
    ns.Modules.define{ id = "qolsummon", label = "Accept summons", kind = "misc", group = "requests",
      defaultEnabled = false, tooltip = "Accepts a summon", onToggle = function() end }
    ns.Modules.define{ id = "qolduel", label = "Decline duels", kind = "misc", group = "requests",
      defaultEnabled = false, tooltip = "Declines duels", onToggle = function() end }
    ns.Modules.define{ id = "qolbank", label = "Instant bank", kind = "misc", group = "npc",
      defaultEnabled = false, tooltip = "Opens the bank", onToggle = function() end }
    ns.UI.OptionsWindow.reset()
    fn(ns, ns.UI.OptionsWindow, client, special)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function click(widgetOrFrame)
  local f = type(rawget(widgetOrFrame, "frame")) == "table" and widgetOrFrame.frame or widgetOrFrame
  f._scripts.OnClick(f)
end

h.test("open builds the window once, shows General and is in UISpecialFrames", function()
  with(function(ns, W, _, special)
    h.eq(W.isShown(), false)
    W.open()
    h.eq(W.isShown(), true)
    h.eq(W.selected(), "general")
    local f = W.frame()
    W.close()
    W.open()
    h.eq(rawequal(W.frame(), f), true)
    h.eq(special, { "AnotherHUDOptions" })
    h.eq(rawget(_G, "AnotherHUDOptions"), f)
  end)
end)

h.test("a page name, a module id and an unknown id pick the page", function()
  with(function(ns, W)
    W.open("qol")
    h.eq(W.selected(), "qol")
    W.open("bar1")
    h.eq(W.selected(), "bars")
    W.open("nonsense")
    h.eq(W.selected(), "general")
    W.open()
    h.eq(W.selected(), "general")
    W.open("profiles")
    W.open()
    h.eq(W.selected(), "profiles")
  end)
end)

h.test("the nav selects the page", function()
  with(function(ns, W)
    W.open()
    h.eq(W.select("about"), true)
    h.eq(W.selected(), "about")
    h.eq(W.select("nonsense"), false)
    h.eq(W.selected(), "about")
    h.eq(W.page("about").frame._shown, true)
    W.select("general")
    h.eq(W.page("about").frame._shown, false)
  end)
end)

h.test("toggle opens and closes", function()
  with(function(ns, W)
    W.toggle()
    h.eq(W.isShown(), true)
    W.toggle()
    h.eq(W.isShown(), false)
  end)
end)

h.test("fold-outs start closed, a click opens one, the plain switches always show", function()
  with(function(ns, W)
    W.open("qol")
    local pg = W.page("qol")
    h.eq(W.widget("mod:qolsystems").frame._shown, true)
    h.eq(W.widget("mod:qolsummon").frame._shown, false)
    local header
    for _, sec in ipairs(pg.sections) do if sec.data.id == "requests" then header = sec.header end end
    click(header.frame)
    h.eq(W.widget("mod:qolsummon").frame._shown, true)
    h.eq(W.widget("mod:qolbank").frame._shown, false)
    click(header.frame)
    h.eq(W.widget("mod:qolsummon").frame._shown, false)
  end)
end)

h.test("opening for a module id opens the section that holds its switch", function()
  with(function(ns, W)
    W.open("qolsummon")
    h.eq(W.selected(), "qol")
    h.eq(W.widget("mod:qolsummon").frame._shown, true)
    h.eq(W.widget("mod:qolbank").frame._shown, false)
  end)
end)

h.test("a checkbox shows get() and a click calls set(not value)", function()
  with(function(ns, W)
    W.open("qolsummon")
    local w = W.widget("mod:qolsummon")
    h.eq(w.value, false)
    click(w)
    h.eq(ns.Modules.isEnabled("qolsummon"), true)
    h.eq(w.value, true)
    click(w)
    h.eq(ns.Modules.isEnabled("qolsummon"), false)
  end)
end)

h.test("two checkboxes of a section share a line", function()
  with(function(ns, W)
    W.open("qolsummon")
    local a, b = W.widget("mod:qolsummon").frame, W.widget("mod:qolduel").frame
    local pa, pb = a._points[1], b._points[1]
    h.eq(pa[5], pb[5])
    h.eq(pa[4] < pb[4], true)
  end)
end)

h.test("refresh re-reads every row", function()
  with(function(ns, W)
    W.open("qolsummon")
    local w = W.widget("mod:qolsummon")
    ns.Modules.setEnabled("qolsummon", true)
    h.eq(w.value, false)
    W.refresh()
    h.eq(w.value, true)
  end)
end)

h.test("the text rows show the version", function()
  with(function(ns, W)
    W.open("about")
    local fs = W.widget("version")
    h.eq(fs ~= nil, true)
  end)
end)

h.test("it opens in combat: nothing secure is touched", function()
  local client = fakes.client{ inCombat = true }
  local ok = pcall(function()
    with(function(ns, W)
      W.open("qol")
      h.eq(W.isShown(), true)
    end)
  end)
  client.restore()
  h.eq(ok, true)
end)

h.test("dragging saves the position and reopening restores it", function()
  with(function(ns, W)
    W.open()
    local f = W.frame()
    _G.UIParent._left, _G.UIParent._bottom, _G.UIParent._width, _G.UIParent._height = 0, 0, 1920, 1080
    f._left, f._bottom, f._width, f._height = 100, 200, 660, 420
    f._scripts.OnDragStop(f)
    h.eq(ns.db.optionsPosition, { x = 100 + 330 - 960, y = 200 + 210 - 540 })
    W.close()
    W.open()
    local p = f._points[1]
    h.eq({ p[1], p[4], p[5] }, { "CENTER", -530, -130 })
  end)
end)

h.test("the Blizzard skin gives the window the Blizzard look", function()
  with(function(ns, W)
    W.open()
    h.eq(ns.Theme.colorToHex(W.frame()._bgColor), "17181b")
    ns.UI.Settings.setAll("skin", "Blizzard")
    h.eq(ns.Theme.colorToHex(W.frame()._bgColor), "1b1510")
    ns.UI.Settings.setAll("skin", "Slate")
    h.eq(ns.Theme.colorToHex(W.frame()._bgColor), "1c2234")
  end)
end)

h.test("a dropdown shows the label of get(), opens the list and a pick calls set", function()
  with(function(ns, W)
    W.open("general")
    local w = W.widget("all:skin")
    h.eq(w.value, "Graphite")
    local picked
    local orig = W.openChoices
    W.openChoices = function(anchor, choices, current, onPick)
      picked = { choices = choices, current = current }
      onPick("Slate")
    end
    w.control._scripts.OnMouseUp(w.control, "LeftButton")
    W.openChoices = orig
    h.eq(picked.current, "Graphite")
    h.eq(picked.choices[1], { "Graphite", "Graphite" })
    h.eq(w.value, "Slate")
    h.eq(ns.Options.get("player", "skin"), "Slate")
  end)
end)

h.test("the choice popup lists the choices; a click picks one and closes it", function()
  with(function(ns, W)
    W.open("general")
    local anchor = W.widget("all:fontOutline").control
    local got
    W.openChoices(anchor, { { "None", "None" }, { "Thin", "Thin" }, { "Thick", "Thick" } }, "Thin", function(v) got = v end)
    local popup = W.popup()
    h.eq(popup._shown, true)
    h.eq({ popup.rows[1]._shown, popup.rows[3]._shown, popup.rows[4] }, { true, true, nil })
    h.eq(popup.rows[2].label._text, "Thin")
    popup.rows[3]._scripts.OnClick(popup.rows[3])
    h.eq(got, "Thick")
    h.eq(popup._shown, false)
  end)
end)

h.test("the Profile dropdown lists the profiles and picking one switches", function()
  with(function(ns, W)
    ns.db.profiles.Alpha = { modules = {} }
    W.open("profiles")
    local w = W.widget("profile")
    h.eq(w.value, "Default")
    h.eq(w.row.choices(), { { "Default", "Default" }, { "Alpha", "Alpha" } })
    w.row.set("Alpha")
    h.eq(w.value, "Alpha")
  end)
end)

h.test("a button row calls click", function()
  with(function(ns, W)
    local clicked
    ns.UI.RingSetup = { open = function() clicked = true end }
    W.open("bars")
    local w = W.widget("rings")
    w.button._scripts.OnMouseUp(w.button, "LeftButton")
    h.eq(clicked, true)
  end)
end)

h.test("closing the window closes the choice popup", function()
  with(function(ns, W)
    W.open("general")
    W.openChoices(W.widget("all:fontOutline").control, { { "None", "None" } }, "None", function() end)
    h.eq(W.popup()._shown, true)
    W.close()
    h.eq(W.isShown(), false)
    h.eq(W.popup()._shown, false)
  end)
end)

h.test("kit: pieces build before the window exists, and refresh repaints them", function()
  with(function(ns, W)
    local parent = fakes.frame("Parent")
    local fs = W.kit.text(parent, 12, "text")
    local box = W.kit.flat(parent, "panel", "edge")
    local line = W.kit.line(parent, "divider")
    local btn = W.kit.makeButton(parent, "Next", 80, function() end)
    h.eq(type(fs), "table")
    h.eq(type(box), "table")
    h.eq(type(line), "table")
    h.eq(type(btn), "table")
    h.eq(type(W.kit.look().colors.panel), "table")
    h.eq(#{ W.kit.color("accent") } >= 3, true)
    local painted = 0
    W.kit.paint(function() painted = painted + 1 end)
    h.eq(painted, 1)
    W.refresh()
    h.eq(painted, 2)
  end)
end)

h.test("the footer has Run setup again, which opens the wizard", function()
  with(function(ns, W)
    local step
    ns.UI.SetupWizard = { open = function(s) step = s end }
    W.open()
    h.eq(type(W.footerSetup()), "table")
    W.footerSetup()._scripts.OnMouseUp(W.footerSetup(), "LeftButton")
    h.eq(step, 1)
  end)
end)

h.test("slider: drag fraction and wheel steps set the value, shown as a percent", function()
  with(function(ns, W)
    W.open()
    local w = W.widget("look:opacity")
    h.eq(w.value, 100)
    h.eq(w.valueText._text, "100%")
    w.setFraction(0)
    h.eq(ns.UI.Settings.look("opacity"), 10)
    h.eq(w.valueText._text, "10%")
    w.setFraction(1)
    h.eq(ns.UI.Settings.look("opacity"), 100)
    w.setFraction(0.5)
    h.eq(ns.UI.Settings.look("opacity"), 55)
    w.track._scripts.OnMouseWheel(w.track, 1)
    h.eq(ns.UI.Settings.look("opacity"), 60)
    w.track._scripts.OnMouseWheel(w.track, -1)
    w.track._scripts.OnMouseWheel(w.track, -1)
    h.eq(ns.UI.Settings.look("opacity"), 50)
    w.setFraction(5)
    h.eq(ns.UI.Settings.look("opacity"), 100)
  end)
end)

h.test("the Frame look dropdowns and Reset to skin work in the window", function()
  with(function(ns, W)
    W.open()
    local b = W.widget("look:border")
    b.control._scripts.OnMouseUp(b.control, "LeftButton")
    local popup = W.popup()
    h.eq(popup._shown, true)
    h.eq(#popup.rows, 6)
    popup.rows[4]._scripts.OnClick(popup.rows[4])
    h.eq(ns.UI.Settings.look("border"), "Bevel")
    W.widget("look:opacity").setFraction(0)
    local reset = W.widget("look-reset").button
    reset._scripts.OnMouseUp(reset, "LeftButton")
    h.eq({ ns.UI.Settings.look("border"), ns.UI.Settings.look("opacity") }, { "Follow skin", 100 })
    h.eq(W.widget("look:opacity").value, 100)
  end)
end)

local h = ...
local fakes = dofile("tests/fakes.lua")

-- The first-run setup wizard (UI/SetupWizard.lua). Fake client.
local FILES = { "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua",
  "Core/ProfileRules.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua",
  "Core/QoLCameraRules.lua", "Core/QoLGraphicsRules.lua", "EditMode/Checklist.lua", "UI/Settings.lua",
  "Core/OptionsPages.lua", "Core/SetupRules.lua", "UI/OptionsWindow.lua", "UI/SetupWizard.lua" }

local function with(fn, opts)
  opts = opts or {}
  local client = fakes.client{ inCombat = opts.combat == true }
  local special = {}
  local globals = { UISpecialFrames = special, GameTooltip = fakes.frame("GameTooltip") }
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    ns.said = {}
    ns.Util.say = function(msg) ns.said[#ns.said + 1] = msg end
    local defaults = { skin = "Modern" }
    ns.Modules.define{ id = "player", label = "Player", kind = "unit", defaults = defaults,
      settings = { { section = "Look", controls = {
        { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices } } } },
      apply = function() end }
    ns.Modules.define{ id = "target", label = "Target", kind = "unit", apply = function() end }
    ns.Modules.define{ id = "minimap", label = "Minimap", kind = "misc", tooltip = "Round or square map", onToggle = function() end }
    ns.Modules.define{ id = "bar1", label = "Action Bar 1", kind = "bar", group = "actionbars" }
    ns.Modules.define{ id = "qolfastloot", label = "Fast loot", kind = "misc", group = "loot",
      defaultEnabled = false, tooltip = "Takes all loot", onToggle = function() end }
    ns.EditMode.Glue = { registerAll = function() end }
    ns.UI.OptionsWindow.reset()
    ns.UI.SetupWizard.reset()
    fn(ns, ns.UI.SetupWizard, special, client)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function click(rec) rec.row._scripts.OnMouseUp(rec.row, "LeftButton") end

h.test("open shows step 1, stores the step and is in UISpecialFrames", function()
  with(function(ns, W, special)
    W.open()
    h.eq(W.isShown(), true)
    h.eq(W.step(), 1)
    h.eq(ns.db.setup.step, 1)
    h.eq(special, { "AnotherHUDSetup" })
    h.eq(rawget(_G, "AnotherHUDSetup"), W.frame())
  end)
end)

h.test("next and back move one step and clamp", function()
  with(function(ns, W)
    W.open()
    W.back()
    h.eq(W.step(), 1)
    W.next()
    h.eq(W.step(), 2)
    h.eq(ns.db.setup.step, 2)
    W.next(); W.next()
    h.eq(W.step(), 4)
    W.next()
    h.eq(W.step(), 4)
    W.back()
    h.eq(W.step(), 3)
  end)
end)

h.test("a saved step is resumed; Run setup again starts at 1", function()
  with(function(ns, W)
    ns.db.setup.step = 3
    W.open()
    h.eq(W.step(), 3)
    W.close()
    W.open(1)
    h.eq(W.step(), 1)
  end)
end)

h.test("a skin card applies the skin and marks itself", function()
  with(function(ns, W)
    W.open()
    h.eq(W.card("Modern").selected, true)
    W.card("Blizzard").frame._scripts.OnMouseUp(W.card("Blizzard").frame, "LeftButton")
    h.eq(ns.UI.Settings.current("skin"), "Blizzard")
    h.eq(W.card("Blizzard").selected, true)
    h.eq(W.card("Modern").selected, false)
  end)
end)

h.test("parts: checked when any module is on; a click switches every one off and on", function()
  with(function(ns, W)
    W.open()
    local frames = W.box("frames")
    h.eq(frames.on, true)
    click(frames)
    h.eq(ns.Modules.isEnabled("player"), false)
    h.eq(ns.Modules.isEnabled("target"), false)
    h.eq(frames.on, false)
    click(frames)
    h.eq(ns.Modules.isEnabled("player"), true)
    h.eq(frames.on, true)
    click(W.box("actionbars"))
    h.eq(ns.Modules.isEnabled("bar1"), false)
  end)
end)

h.test("a part without any module is left out; a missing helper too", function()
  with(function(ns, W)
    W.open()
    h.eq(W.box("bars"), nil)
    h.eq(W.box("qolthanks"), nil)
    h.eq(type(W.box("qolfastloot")), "table")
  end)
end)

h.test("helpers switch their module", function()
  with(function(ns, W)
    W.open()
    local box = W.box("qolfastloot")
    h.eq(box.on, false)
    click(box)
    h.eq(ns.Modules.isEnabled("qolfastloot"), true)
    h.eq(box.on, true)
  end)
end)

h.test("boxes re-read the real state on every step", function()
  with(function(ns, W)
    W.open(2)
    local mm = W.box("minimap")
    h.eq(mm.on, true)
    ns.EditMode.Checklist.toggle("minimap", false)
    W.next(); W.back()
    h.eq(mm.on, false)
  end)
end)

h.test("the last step names /reload only after a part that needs one was switched off", function()
  with(function(ns, W)
    W.open(2)
    h.eq(W.reloadNote().shown, false)
    ns.Modules.get("minimap").needsReload = function() return true end
    click(W.box("minimap"))
    W.next(); W.next()
    h.eq(W.reloadNote().shown, true)
  end)
end)

h.test("Finish and Skip set done, close, and the wizard can open again", function()
  with(function(ns, W)
    W.open(4)
    W.finish()
    h.eq(ns.db.setup.done, true)
    h.eq(W.isShown(), false)
    ns.db.setup.done = false
    W.open()
    W.skip()
    h.eq(ns.db.setup.done, true)
    h.eq(W.isShown(), false)
    W.open(1)
    h.eq(W.isShown(), true)
  end)
end)

h.test("closing it any other way (Esc) counts as Skip", function()
  with(function(ns, W)
    W.open()
    h.eq(ns.db.setup.done, false)
    W.frame()._scripts.OnHide(W.frame())
    h.eq(ns.db.setup.done, true)
  end)
end)

h.test("a skin change repaints the wizard in the Blizzard look", function()
  with(function(ns, W)
    W.open()
    local modern = W.frame()._bgColor[1]
    ns.UI.Settings.setAll("skin", "Blizzard")
    h.eq(W.frame()._bgColor[1] ~= modern, true)
  end)
end)

h.test("the Edit Mode button shows on the last step only", function()
  with(function(ns, W)
    W.open()
    h.eq(W.editButton()._shown, false)
    W.next(); W.next(); W.next()
    h.eq(W.editButton()._shown, true)
  end)
end)

h.test("maybeOpen: a fresh setup opens on step 1; a saved step resumes; done does nothing", function()
  with(function(ns, W)
    W.maybeOpen()
    h.eq(W.isShown(), true)
    h.eq(W.step(), 1)
    W.close()
    ns.db.setup.done = false
    ns.db.setup.step = 3
    W.maybeOpen()
    h.eq(W.step(), 3)
    W.finish()
    W.maybeOpen()
    h.eq(W.isShown(), false)
  end)
end)

h.test("maybeOpen in combat waits for the end of combat and opens once", function()
  with(function(ns, W, _, client)
    W.maybeOpen()
    W.maybeOpen()
    h.eq(W.isShown(), false)
    h.eq(ns.Combat.pending(), 1)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(W.isShown(), true)
    W.close()
    ns.db.setup.done = true
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(W.isShown(), false)
  end, { combat = true })
end)

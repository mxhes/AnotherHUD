local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/DB.lua", "Core/BarsCopy.lua" })
end

local function hud()
  return { profiles = { Default = { modules = {} } }, positions = {}, rings = {} }, { profile = "Default" }
end

h.test("barscopy: copies every profile's bars, creates missing profiles, sets the flag", function()
  local ns = load()
  local db, chardb = hud()
  local bars = { profiles = {
    Default = { modules = { bar1 = { padding = 4 }, bar2 = { enabled = false } } },
    Raid = { modules = { bar1 = { padding = 1 } } },
  } }
  h.eq(ns.BarsCopy.run(db, chardb, bars, nil), true)
  h.eq(db.profiles.Default.modules.bar1, { padding = 4 })
  h.eq(db.profiles.Default.modules.bar2, { enabled = false })
  h.eq(db.profiles.Raid.modules.bar1, { padding = 1 })
  h.eq(db.barsCopied, true)
end)

h.test("barscopy: the Pet Bar lands as petbar, never as pet", function()
  local ns = load()
  local db, chardb = hud()
  db.profiles.Default.modules.pet = { width = 99 }
  db.positions.Modern = { pet = { "CENTER", 0, 0 } }
  local bars = {
    profiles = { Default = { modules = { pet = { padding = 2 } } } },
    positions = { Modern = { pet = { "TOP", 1, 2 } }, Other = { pet = { "TOP", 3, 4 } } },
  }
  h.eq(ns.BarsCopy.run(db, chardb, bars, nil), true)
  h.eq(db.profiles.Default.modules.petbar, { padding = 2 })
  h.eq(db.profiles.Default.modules.pet, { width = 99 })
  h.eq(db.positions.Modern.petbar, { "TOP", 1, 2 })
  h.eq(db.positions.Other.petbar, { "TOP", 3, 4 })
  h.eq(db.positions.Modern.pet, { "CENTER", 0, 0 })
  h.eq(db.positions.Other.pet, nil)
end)

h.test("barscopy: the HUD's own values win, missing ones are filled", function()
  local ns = load()
  local db, chardb = hud()
  db.profiles.Default.modules.bar1 = { padding = 8 }
  db.positions.Modern = { totem = { "BOTTOM", 5, 5 } }
  db.rings.Wren = { list = { "mine" } }
  local bars = {
    profiles = { Default = { modules = { bar1 = { padding = 4, hotkey = true } } } },
    positions = { Modern = { totem = { "TOP", 1, 2 }, bar1 = { "TOP", 7, 7 } } },
    rings = { Wren = { list = { "theirs" } }, Ash = { list = { "other" } } },
  }
  h.eq(ns.BarsCopy.run(db, chardb, bars, nil), true)
  h.eq(db.profiles.Default.modules.bar1, { padding = 8, hotkey = true })
  h.eq(db.positions.Modern.totem, { "BOTTOM", 5, 5 })
  h.eq(db.positions.Modern.bar1, { "TOP", 7, 7 })
  h.eq(db.rings.Wren.list, { "mine" })
  h.eq(db.rings.Ash.list, { "other" })
end)

h.test("barscopy: skin, lastLayout and version are not copied", function()
  local ns = load()
  local db, chardb = hud()
  db.profiles.Default.skin = "modern"
  local bars = { version = 3, lastLayout = "Modern",
    profiles = { Default = { skin = "classic", modules = { bar1 = { padding = 4 } } },
      Raid = { skin = "classic", modules = { bar1 = { padding = 1 } } } } }
  ns.BarsCopy.run(db, chardb, bars, nil)
  h.eq(db.profiles.Default.skin, "modern")
  h.eq(db.profiles.Raid.skin, nil)
  h.eq(db.profiles.Raid.modules.bar1, { padding = 1 })
  h.eq(db.lastLayout, nil)
  h.eq(db.version, nil)
end)

h.test("barscopy: the active profile also gets the settings of its AnotherBars profile", function()
  local ns = load()
  local db, chardb = hud()
  db.profiles.Default.modules.bar1 = { padding = 8 }
  local bars = { profiles = { Raid = { modules = { bar1 = { padding = 1, hotkey = true }, bar2 = { enabled = false } } } } }
  h.eq(ns.BarsCopy.run(db, chardb, bars, { profile = "Raid" }), true)
  h.eq(db.profiles.Default.modules.bar1, { padding = 8, hotkey = true })
  h.eq(db.profiles.Default.modules.bar2, { enabled = false })
  h.eq(db.profiles.Raid.modules.bar1, { padding = 1, hotkey = true })
end)

h.test("barscopy: a second run copies nothing", function()
  local ns = load()
  local db, chardb = hud()
  local bars = { profiles = { Default = { modules = { bar1 = { padding = 4 } } } } }
  h.eq(ns.BarsCopy.run(db, chardb, bars, nil), true)
  local before = ns.Util.copy(db)
  bars.profiles.Default.modules.bar3 = { padding = 9 }
  db.profiles.Default.modules.bar1 = nil
  before.profiles.Default.modules.bar1 = nil
  h.eq(ns.BarsCopy.run(db, chardb, bars, nil), false)
  h.eq(db, before)
end)

h.test("barscopy: no AnotherBars data leaves the flag unset, bad shapes never raise", function()
  local ns = load()
  local db, chardb = hud()
  h.eq(ns.BarsCopy.run(db, chardb, nil, nil), false)
  h.eq(db.barsCopied, nil)
  h.eq(ns.BarsCopy.run(db, chardb, "x", nil), false)
  h.eq(db.barsCopied, nil)
  local shapes = {
    { profiles = 5 },
    { profiles = { Default = 5 } },
    { profiles = { Default = { modules = { bar1 = 7 } } } },
    { profiles = { Default = { modules = 3 } } },
    { positions = { Modern = 3 } },
    { positions = 4 },
    { rings = { Wren = "x" } },
    { rings = 1 },
  }
  for i, shape in ipairs(shapes) do
    local d, c = hud()
    local ok, err = pcall(ns.BarsCopy.run, d, c, shape, { profile = 5 })
    h.eq(ok, true, "shape " .. i .. ": " .. tostring(err))
    h.eq(type(d.profiles.Default.modules), "table")
    h.eq(d.barsCopied, true)
  end
  local ok = pcall(ns.BarsCopy.run, hud(), { profile = "Default" }, { profiles = {} }, "x")
  h.eq(ok, true)
  local d, c = hud()
  h.eq(ns.BarsCopy.run(d, c, {}, nil), false)
  h.eq(d.barsCopied, true)
end)

h.test("barscopy: copied tables are copies, not shared", function()
  local ns = load()
  local db, chardb = hud()
  local bars = {
    profiles = { Default = { modules = { bar1 = { fade = { alpha = 0.5 } } } },
      Raid = { modules = { bar1 = { fade = { alpha = 0.25 } } } } },
    positions = { Modern = { totem = { "TOP", 1, 2 } } },
    rings = { Ash = { list = { { name = "r" } } } },
  }
  ns.BarsCopy.run(db, chardb, bars, nil)
  db.profiles.Default.modules.bar1.fade.alpha = 1
  db.profiles.Raid.modules.bar1.fade.alpha = 1
  db.positions.Modern.totem[2] = 99
  db.rings.Ash.list[1].name = "changed"
  h.eq(bars.profiles.Default.modules.bar1.fade.alpha, 0.5)
  h.eq(bars.profiles.Raid.modules.bar1.fade.alpha, 0.25)
  h.eq(bars.positions.Modern.totem[2], 1)
  h.eq(bars.rings.Ash.list[1].name, "r")
end)

h.test("barscopy: a ring list in the HUD is never mixed with the copied one", function()
  local ns = load()
  local db, chardb = hud()
  db.rings.Wren = { list = { { name = "A" } } }
  db.rings.Ash = { list = {} }
  db.rings.Elm = {}
  local bars = { rings = {
    Wren = { list = { { name = "X", icon = 1 }, { name = "Y" } } },
    Ash = { list = { { name = "P" } } },
    Elm = { list = { { name = "Q" } } },
    Oak = { list = { { name = "R" } } },
  } }
  h.eq(ns.BarsCopy.run(db, chardb, bars, nil), true)
  h.eq(db.rings.Wren, { list = { { name = "A" } } })
  h.eq(db.rings.Ash.list, { { name = "P" } })
  h.eq(db.rings.Elm.list, { { name = "Q" } })
  h.eq(db.rings.Oak.list, { { name = "R" } })
end)

local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/DB.lua" })
end

h.test("setup: a fresh install has not done the setup, saved data from before has", function()
  local ns = load()
  local db = ns.DB.init(nil, nil)
  h.eq(db.setup, { done = false, step = 1 })
  local old = ns.DB.init({ profiles = { Default = { modules = {} } } }, nil)
  h.eq(old.setup.done, true)
  local kept = ns.DB.init({ profiles = {}, setup = { done = false, step = 3 } }, nil)
  h.eq(kept.setup, { done = false, step = 3 })
  local bad = ns.DB.init({ profiles = {}, setup = { done = false, step = 9 } }, nil)
  h.eq(bad.setup.step, 1)
end)

h.test("init creates Default profile", function()
  local ns = load()
  local db, chardb = ns.DB.init(nil, nil)
  h.eq(chardb.profile, "Default")
  h.eq(type(db.profiles.Default.modules), "table")
  h.eq(type(db.positions), "table")
end)

h.test("init keeps existing values", function()
  local ns = load()
  local saved = { profiles = { Default = { modules = { player = { width = 250 } } } } }
  local db = ns.DB.init(saved, { profile = "Default" })
  h.eq(db.profiles.Default.modules.player.width, 250)
end)

h.test("init does not overwrite a chosen profile", function()
  local ns = load()
  local saved = { profiles = { Raid = { modules = {} } } }
  local _, chardb = ns.DB.init(saved, { profile = "Raid" })
  h.eq(chardb.profile, "Raid")
end)

h.test("a profile that no longer exists falls back to Default", function()
  local ns = load()
  local db, chardb = ns.DB.init(nil, { profile = "Gone" })
  ns.db, ns.chardb = db, chardb
  h.eq(chardb.profile, "Default")
  local p = ns.DB.profile()
  h.eq(type(p.modules), "table")
  h.eq(db.profiles.Default, p)
  h.eq(db.profiles.Gone, nil)
end)

h.test("merge fills missing keys deeply and never overwrites", function()
  local ns = load()
  local dst = { a = 1, t = { x = 1 } }
  ns.Util.merge(dst, { a = 2, b = 3, t = { x = 9, y = 8 } })
  h.eq(dst, { a = 1, b = 3, t = { x = 1, y = 8 } })
end)

h.test("copy is deep", function()
  local ns = load()
  local src = { t = { x = 1 } }
  local c = ns.Util.copy(src)
  c.t.x = 2
  h.eq(src.t.x, 1)
end)

h.test("keepClassic: old profiles keep Classic, chosen skins stay", function()
  local DB = load().DB
  local db = DB.init({ version = 1, profiles = {
    Default = { modules = { target = { skin = "Forge" } } }, Alt = {} } }, nil)
  DB.keepClassic(db, { "player", "target", "minimap" })
  h.eq(db.profiles.Default.modules.player.skin, "Classic")
  h.eq(db.profiles.Default.modules.target.skin, "Forge")
  h.eq(db.profiles.Default.modules.minimap.skin, "Classic")
  h.eq(db.profiles.Alt.modules.player.skin, "Classic")
  h.eq(db.version, 2)
end)

h.test("keepClassic: a new install and a second run change nothing", function()
  local DB = load().DB
  local db = DB.init(nil, nil)
  h.eq(db.version, 3)
  DB.keepClassic(db, { "player" })
  h.eq(db.profiles.Default.modules.player, nil)
  local old = DB.init({ version = 1, profiles = { Default = { modules = {} } } }, nil)
  DB.keepClassic(old, { "player" })
  old.profiles.Default.modules.player.skin = "Modern"
  DB.keepClassic(old, { "player" })
  h.eq(old.profiles.Default.modules.player.skin, "Modern")
end)

h.test("keepClassic: saved data without a version counts as old", function()
  local DB = load().DB
  local db = DB.init({ profiles = { Default = { modules = {} } } }, nil)
  DB.keepClassic(db, { "player" })
  h.eq(db.profiles.Default.modules.player.skin, "Classic")
end)

h.test("keepClassic: a removed skin in old data becomes Classic", function()
  local DB = load().DB
  local db = DB.init({ version = 1, profiles = { Default = { modules = { player = { skin = "Gilded" },
    target = { skin = "Forge" } } } } }, nil)
  DB.keepClassic(db, { "player", "target" }, { "Modern", "Classic", "Forge", "Slate" })
  h.eq(db.profiles.Default.modules.player.skin, "Classic")
  h.eq(db.profiles.Default.modules.target.skin, "Forge")
end)

h.test("init keeps rings: empty by default, a non-table replaced, saved kept", function()
  local ns = load()
  h.eq((ns.DB.init(nil, nil)).rings, {})
  h.eq((ns.DB.init({ rings = 5 }, nil)).rings, {})
  local saved = { Me = { list = { { id = 1 } } } }
  h.eq((ns.DB.init({ rings = saved }, nil)).rings, saved)
end)

local function withProfiles()
  local ns = h.load({ "Core/Util.lua", "Core/ProfileRules.lua", "Core/DB.lua" })
  local saved = { profiles = {
    Default = { modules = { player = { width = 250 } } },
    Zeta = { modules = {} }, Alpha = { modules = {} } } }
  ns.db, ns.chardb = ns.DB.init(saved, { profile = "Default" })
  return ns
end

h.test("profileNames: Default first, the rest sorted", function()
  h.eq(withProfiles().DB.profileNames(), { "Default", "Alpha", "Zeta" })
end)

h.test("setProfile picks an existing profile for the next load only", function()
  local ns = withProfiles()
  h.eq(ns.DB.setProfile("Alpha"), true)
  h.eq(ns.chardb.profile, "Default") -- the running one does not change
  h.eq(ns.DB.chosenProfile(), "Alpha")
  h.eq(ns.DB.profile(), ns.db.profiles.Default)
  h.eq(ns.DB.setProfile("Nope"), false)
  h.eq(ns.DB.chosenProfile(), "Alpha")
  h.eq(ns.DB.setProfile("Default"), true)
  h.eq(ns.DB.chosenProfile(), "Default")
end)

h.test("init applies the picked profile and clears the pick", function()
  local ns = withProfiles()
  ns.DB.setProfile("Alpha")
  local db, chardb = ns.DB.init(ns.db, ns.chardb)
  h.eq(chardb.profile, "Alpha")
  h.eq(chardb.pending, nil)
  h.eq(db.profiles.Alpha ~= nil, true)
end)

h.test("a picked profile that was deleted meanwhile is ignored at init", function()
  local ns = withProfiles()
  ns.chardb.pending = "Gone"
  local _, chardb = ns.DB.init(ns.db, ns.chardb)
  h.eq(chardb.profile, "Default")
  h.eq(chardb.pending, nil)
end)

h.test("findProfile matches ignoring case", function()
  local ns = withProfiles()
  h.eq(ns.DB.findProfile("alpha"), "Alpha")
  h.eq(ns.DB.findProfile("ZETA"), "Zeta")
  h.eq(ns.DB.findProfile("nope"), nil)
  h.eq(ns.DB.findProfile(5), nil)
end)

h.test("copyProfile makes an independent copy and picks it for the next load", function()
  local ns = withProfiles()
  h.eq(ns.DB.copyProfile("Raid"), true)
  h.eq(ns.chardb.profile, "Default")
  h.eq(ns.DB.chosenProfile(), "Raid")
  h.eq(ns.db.profiles.Raid.modules.player.width, 250)
  ns.db.profiles.Raid.modules.player.width = 300
  h.eq(ns.db.profiles.Default.modules.player.width, 250)
end)

h.test("copyProfile refuses a taken or invalid name", function()
  local ns = withProfiles()
  h.eq(ns.DB.copyProfile("alpha"), false)
  h.eq(ns.DB.copyProfile("  "), false)
  h.eq(ns.chardb.profile, "Default")
end)

h.test("deleteProfile removes others, never Default or the active one", function()
  local ns = withProfiles()
  h.eq(ns.DB.deleteProfile("Zeta"), true)
  h.eq(ns.db.profiles.Zeta, nil)
  h.eq(ns.DB.deleteProfile("Default"), false)
  ns.DB.setProfile("Alpha") -- picked for the next load: not deletable either
  h.eq(ns.DB.deleteProfile("Alpha"), false)
  ns.DB.setProfile("Default")
  ns.chardb.profile = "Alpha" -- running
  h.eq(ns.DB.deleteProfile("Alpha"), false)
  h.eq(ns.DB.deleteProfile("Missing"), false)
end)

h.test("a character whose profile was deleted falls back at init", function()
  local ns = withProfiles()
  local db, chardb = ns.DB.init({ profiles = { Default = { modules = {} } } }, { profile = "Gone" })
  h.eq(chardb.profile, "Default")
  h.eq(db.profiles.Gone, nil)
end)

h.test("keepModern: saved data from before Graphite keeps Modern where no skin is stored", function()
  local DB = load().DB
  local db = DB.init({ version = 2, profiles = {
    Default = { modules = { target = { skin = "Forge" } } }, Alt = { skin = "Slate" } } }, nil)
  DB.keepModern(db, { "player", "target" })
  h.eq(db.profiles.Default.skin, "Modern")
  h.eq(db.profiles.Default.modules.player.skin, "Modern")
  h.eq(db.profiles.Default.modules.target.skin, "Forge")
  h.eq(db.profiles.Alt.skin, "Slate")
  h.eq(db.version, 3)
end)

h.test("keepModern: a new install and a second run change nothing", function()
  local DB = load().DB
  local db = DB.init(nil, nil)
  DB.keepModern(db, { "player" })
  h.eq(db.profiles.Default.skin, nil)
  h.eq(db.profiles.Default.modules.player, nil)
  local old = DB.init({ version = 2, profiles = { Default = { modules = {} } } }, nil)
  DB.keepModern(old, { "player" })
  old.profiles.Default.skin = "Graphite"
  DB.keepModern(old, { "player" })
  h.eq(old.profiles.Default.skin, "Graphite")
end)

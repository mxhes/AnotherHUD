local h = ...
local fakes = dofile("tests/fakes.lua")

-- Runs fn(ns) after h.load(h.toc()) with a fake client and the saved
-- variables given (AnotherBarsDB / AnotherBarsCharDB as the client would
-- have loaded them), globals restored afterwards.
local function with(globals, fn)
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 10,
    health = 100, healthMax = 100, isPlayer = true } })
  local g = { AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL, EditModeManagerFrame = fakes.NIL,
    AnotherBarsDB = fakes.NIL, AnotherBarsCharDB = fakes.NIL }
  for k, v in pairs(globals) do g[k] = v end
  local ok, err = pcall(fakes.withGlobals, g, function()
    local ns = h.load(h.toc())
    fn(ns)
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end

local function fakeBar(ns, id, log)
  ns.Modules.define({ id = id, label = id, kind = "unit", system = true,
    create = function() log[#log + 1] = { id = id, copied = ns.db.barsCopied, padding = ns.DB.profile().modules[id] and ns.DB.profile().modules[id].padding } end })
end

h.test("core: the AnotherBars copy runs before any module is created, and says its line once", function()
  local bars = { profiles = { Default = { modules = {
    zzbarA = { padding = 6 }, zzbarB = { enabled = false } } } } }
  with({ AnotherBarsDB = bars }, function(ns)
    local log, said = {}, {}
    ns.Util.say = function(msg) said[#said + 1] = msg end
    fakeBar(ns, "zzbarA", log)
    fakeBar(ns, "zzbarB", log)
    ns.Core.init()
    h.eq(#log, 1, "the copied enabled = false keeps that bar off at once")
    h.eq(log[1].id, "zzbarA")
    h.eq(log[1].copied, true)
    h.eq(log[1].padding, 6)
    h.eq(said, { ns.L["AnotherBars settings copied: disable AnotherBars and /reload"] })
    h.eq(AnotherHUDDB.barsCopied, true)
  end)
end)

h.test("core: a second login with the flag set copies and says nothing", function()
  local bars = { profiles = { Default = { modules = { zzbarA = { padding = 6 } } } } }
  local saved = { barsCopied = true, profiles = { Default = { modules = {} } } }
  with({ AnotherBarsDB = bars, AnotherHUDDB = saved }, function(ns)
    local log, said = {}, {}
    ns.Util.say = function(msg) said[#said + 1] = msg end
    fakeBar(ns, "zzbarA", log)
    ns.Core.init()
    h.eq(said, {})
    h.eq(log[1].padding, nil)
  end)
end)

h.test("core: AnotherBars disabled, no line and no error", function()
  with({}, function(ns)
    local said = {}
    ns.Util.say = function(msg) said[#said + 1] = msg end
    ns.Core.init()
    h.eq(said, {})
    h.eq(AnotherHUDDB.barsCopied, nil)
  end)
end)

h.test("core: a fresh install opens the setup, an install with saved data does not", function()
  with({}, function(ns)
    ns.Core.init()
    h.eq(ns.UI.SetupWizard.isShown(), true)
    h.eq(ns.db.setup.done, false)
  end)
  with({ AnotherHUDDB = { profiles = { Default = { modules = {} } } } }, function(ns)
    ns.Core.init()
    h.eq(ns.UI.SetupWizard.isShown(), false)
  end)
end)

h.test("core: a failing setup does not stop init", function()
  with({}, function(ns)
    ns.UI.SetupWizard.maybeOpen = function() error("boom") end
    local seen
    fakes.withGlobals({ geterrorhandler = function() return function(e) seen = e end end }, function()
      ns.Core.init()
    end)
    h.eq(type(seen), "string")
  end)
end)

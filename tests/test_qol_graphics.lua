local h = ...
local fakes = dofile("tests/fakes.lua")

-- Graphics (QoL/Graphics.lua): game settings (CVars) set from five rows, the
-- game's own value saved first and restored when a row goes back to default.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/CVarApply.lua", "Core/QoLGraphicsRules.lua", "EditMode/Checklist.lua",
  "QoL/Graphics.lua" }

-- s.frames (created frames), s.combat; cvars: { name = text }; s.sets: "name=value"
local function with(cvars, fn, extra)
  local s = { sets = {}, frames = {} }
  local client = fakes.client{}
  local globals = {
    GetCVar = function(name) return cvars[name] end,
    SetCVar = function(name, value) s.sets[#s.sets + 1] = name .. "=" .. value; cvars[name] = value end,
    InCombatLockdown = function() return s.combat == true end,
    CreateFrame = function()
      local f = { events = {} }
      function f:RegisterEvent(e) self.events[e] = true end
      function f:SetScript(_, handler) self.onEvent = handler end
      s.frames[#s.frames + 1] = f
      return f
    end,
  }
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, s, cvars)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function game()
  return { HDROutput = "0", HDRFactor = "2.000000", groundEffectDensity = "16", graphicsViewDistance = "7",
    bloomEnable = "1", bloomUserMult = "1.000000" }
end

h.test("graphics module: defined without a frame, all rows at default, not an Edit Mode box", function()
  with(game(), function(ns)
    local o = function(k) return ns.Options.get("graphics", k) end
    h.eq({ o("hdr"), o("hdrFactor"), o("grass"), o("distance"), o("bloom") },
      { false, "default", "default", "default", "default" })
    h.eq(ns.Modules.get("graphics").group, "graphics")
    for _, e in ipairs(ns.EditMode.Checklist.entries()) do h.eq(e.id ~= "graphics", true) end
  end)
end)

h.test("graphics: every row at default sets nothing and saves nothing", function()
  with(game(), function(ns, s)
    ns.QoL.Graphics.refresh()
    h.eq(s.sets, {})
    h.eq(ns.db.graphicsSaved, nil)
  end)
end)

h.test("graphics: a changed row sets its game setting and saves the game's value first", function()
  with(game(), function(ns, s, cvars)
    ns.Options.set("graphics", "grass", "128")
    h.eq(s.sets, { "groundEffectDensity=128" })
    h.eq(ns.db.graphicsSaved, { groundEffectDensity = "16" })
    h.eq(cvars.HDRFactor, "2.000000")
  end)
end)

h.test("graphics: back to default restores the game's value once", function()
  with(game(), function(ns, s, cvars)
    ns.Options.set("graphics", "grass", "256")
    ns.Options.set("graphics", "grass", "default")
    h.eq(cvars.groundEffectDensity, "16")
    h.eq(ns.db.graphicsSaved, {})
    local n = #s.sets
    ns.QoL.Graphics.refresh()
    h.eq(#s.sets, n)
  end)
end)

h.test("graphics: changing a row twice keeps the game's own value saved", function()
  with(game(), function(ns, _, cvars)
    ns.Options.set("graphics", "distance", "9")
    ns.Options.set("graphics", "distance", "5")
    h.eq(ns.db.graphicsSaved.graphicsViewDistance, "7")
    ns.Options.set("graphics", "distance", "default")
    h.eq(cvars.graphicsViewDistance, "7")
  end)
end)

h.test("graphics: HDR output ticked then unticked restores the old value", function()
  with(game(), function(ns, _, cvars)
    ns.Options.set("graphics", "hdr", true)
    h.eq(cvars.HDROutput, "1")
    ns.Options.set("graphics", "hdr", false)
    h.eq(cvars.HDROutput, "0")
    h.eq(ns.db.graphicsSaved, {})
  end)
end)

h.test("graphics: HDR strength sets and restores HDRFactor", function()
  with(game(), function(ns, _, cvars)
    ns.Options.set("graphics", "hdrFactor", "1.3")
    h.eq(cvars.HDRFactor, "1.3")
    ns.Options.set("graphics", "hdrFactor", "default")
    h.eq(cvars.HDRFactor, "2.000000")
  end)
end)

h.test("graphics: bloom sets both settings and restores both", function()
  with(game(), function(ns, _, cvars)
    ns.Options.set("graphics", "bloom", "soft")
    h.eq({ cvars.bloomEnable, cvars.bloomUserMult }, { "1", "0.5" })
    ns.Options.set("graphics", "bloom", "off")
    h.eq({ cvars.bloomEnable, cvars.bloomUserMult }, { "0", "1.000000" })
    ns.Options.set("graphics", "bloom", "default")
    h.eq({ cvars.bloomEnable, cvars.bloomUserMult }, { "1", "1.000000" })
    h.eq(ns.db.graphicsSaved, {})
  end)
end)

h.test("graphics: a setting the game does not know is skipped without an error", function()
  local cv = game()
  cv.groundEffectDensity = nil
  with(cv, function(ns, s)
    ns.Options.set("graphics", "grass", "128")
    ns.Options.set("graphics", "distance", "9")
    h.eq(s.sets, { "graphicsViewDistance=9" })
  end)
end)

h.test("graphics: missing or throwing client calls raise nothing", function()
  with(game(), function(ns)
    ns.Options.set("graphics", "grass", "128")
    ns.QoL.Graphics.refresh()
    h.eq(ns.db.graphicsSaved, { groundEffectDensity = "16" })
  end, { SetCVar = function() error("protected") end })
  with(game(), function(ns)
    ns.Options.set("graphics", "grass", "128")
    h.eq(ns.db.graphicsSaved, nil)
  end, { GetCVar = fakes.NIL, SetCVar = fakes.NIL })
end)

h.test("graphics: saved data with unknown values reads as default", function()
  with(game(), function(ns, s)
    ns.DB.profile().modules.graphics = { hdr = "x", hdrFactor = 9, grass = "999", distance = {}, bloom = "huge" }
    ns.QoL.Graphics.refresh()
    h.eq(s.sets, {})
  end)
end)

h.test("graphics: Blizzard resetting a setting is corrected at PLAYER_ENTERING_WORLD", function()
  with(game(), function(ns, s, cvars)
    ns.Options.set("graphics", "grass", "128")
    ns.QoL.Graphics.listen()
    h.eq(s.frames[1].events.PLAYER_ENTERING_WORLD, true)
    cvars.groundEffectDensity = "16" -- the game resets it
    s.frames[1].onEvent(s.frames[1], "PLAYER_ENTERING_WORLD")
    h.eq(cvars.groundEffectDensity, "128")
    h.eq(ns.db.graphicsSaved, { groundEffectDensity = "16" })
  end)
end)

h.test("graphics: PLAYER_ENTERING_WORLD in combat applies when combat ends", function()
  with(game(), function(ns, s, cvars)
    ns.Options.set("graphics", "grass", "128")
    ns.QoL.Graphics.listen()
    cvars.groundEffectDensity = "16" -- the game resets it
    s.combat = true
    s.frames[1].onEvent(s.frames[1], "PLAYER_ENTERING_WORLD")
    h.eq(cvars.groundEffectDensity, "16")
    s.combat = false
    s.frames[#s.frames].onEvent() -- PLAYER_REGEN_ENABLED
    h.eq(cvars.groundEffectDensity, "128")
  end)
end)

h.test("graphics: in combat the change waits for the end of combat", function()
  with(game(), function(ns, s, cvars)
    s.combat = true
    ns.Options.set("graphics", "grass", "128")
    h.eq(cvars.groundEffectDensity, "16")
    s.combat = false
    s.frames[#s.frames].onEvent() -- PLAYER_REGEN_ENABLED
    h.eq(cvars.groundEffectDensity, "128")
  end)
end)

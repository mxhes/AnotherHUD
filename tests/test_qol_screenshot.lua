local h = ...
local fakes = dofile("tests/fakes.lua")

-- Clean screenshots (QoL/Screenshot.lua): one switch, off by default, that
-- hides UIParent while a screenshot is taken.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLShotRules.lua", "EditMode/Checklist.lua", "QoL/Screenshot.lua" }

-- s.shown, s.combat, s.timers (callbacks), s.calls (Hide / Show), s.frames
local function with(s, fn, extra)
  s.shown, s.timers, s.calls, s.frames = true, {}, {}, {}
  local client = fakes.client{}
  local globals = {
    UIParent = {
      IsShown = function() return s.shown end,
      Hide = function() s.calls[#s.calls + 1] = "hide"; if s.hideError then error("protected") end; s.shown = false end,
      Show = function() s.calls[#s.calls + 1] = "show"; if s.showError then error("protected") end; s.shown = true end,
    },
    InCombatLockdown = function() return s.combat == true end,
    C_Timer = { After = function(_, f) s.timers[#s.timers + 1] = f end },
    CreateFrame = function()
      local f = { events = {} }
      function f:RegisterEvent(e) self.events[e] = true end
      function f:UnregisterEvent(e) self.events[e] = nil end
      function f:SetScript(_, fn) s.regen = fn end
      s.frames[#s.frames + 1] = f
      return f
    end,
  }
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function on(ns) ns.EditMode.Checklist.toggle("qolshot", true) end

h.test("clean screenshots: off by default, in group screenshots, not in the Edit Mode checklist", function()
  with({}, function(ns)
    local spec = ns.Modules.get("qolshot")
    h.eq({ spec.group, ns.Modules.isEnabled("qolshot") }, { "screenshots", false })
    for _, e in ipairs(ns.EditMode.Checklist.entries()) do h.eq(e.id ~= "qolshot", true) end
  end)
end)

h.test("clean screenshots: events are registered only while on", function()
  local s = {}
  with(s, function(ns)
    ns.QoL.Screenshot.refresh()
    h.eq(#s.frames, 0)
    on(ns)
    h.eq(s.frames[1].events.SCREENSHOT_STARTED, true)
    h.eq(s.frames[1].events.SCREENSHOT_SUCCEEDED, true)
    h.eq(s.frames[1].events.SCREENSHOT_FAILED, true)
    ns.EditMode.Checklist.toggle("qolshot", false)
    h.eq(next(s.frames[1].events), nil)
  end)
end)

h.test("clean screenshots: hidden at the start, shown at success", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    h.eq(s.shown, false)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(s.shown, true)
    h.eq(s.calls, { "hide", "show" })
  end)
end)

h.test("clean screenshots: a failed shot shows the UI too, two starts hide once", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    h.eq(s.calls, { "hide" })
    ns.QoL.Screenshot.onEvent("SCREENSHOT_FAILED")
    h.eq(s.shown, true)
  end)
end)

h.test("clean screenshots: a UI already hidden (Alt+Z) is left alone", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    s.shown = false
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(s.calls, {})
    h.eq(s.shown, false)
  end)
end)

h.test("clean screenshots: in combat nothing is hidden and nothing breaks", function()
  local s = { combat = true }
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(s.calls, {})
  end)
end)

h.test("clean screenshots: the fallback timer shows the UI when no success event comes", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    h.eq(#s.timers, 1)
    s.timers[1]()
    h.eq(s.shown, true)
  end)
end)

h.test("clean screenshots: an old fallback timer does not show the UI of a newer shot", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    s.timers[1]() -- the first shot's timer
    h.eq(s.shown, false)
    s.timers[2]()
    h.eq(s.shown, true)
  end)
end)

h.test("clean screenshots: switching off while hidden brings the UI back", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.EditMode.Checklist.toggle("qolshot", false)
    h.eq(s.shown, true)
  end)
end)

h.test("clean screenshots: switched off, events do nothing; a throwing Hide raises nothing", function()
  local s = {}
  with(s, function(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    h.eq(s.calls, {})
    on(ns)
    s.hideError = true
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(true, true)
  end)
end)

h.test("clean screenshots: missing client calls raise nothing", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(true, true)
  end, { UIParent = fakes.NIL, C_Timer = fakes.NIL, InCombatLockdown = fakes.NIL })
end)

h.test("clean screenshots: combat between hide and restore: the Show waits for combat to end", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    s.combat = true
    s.timers[1]() -- the fallback fires in combat
    h.eq(s.calls, { "hide" })
    h.eq(s.shown, false)
    h.eq(ns.Combat.pending(), 1)
    s.combat = false
    s.regen() -- PLAYER_REGEN_ENABLED
    h.eq(s.calls, { "hide", "show" })
    h.eq(s.shown, true)
  end)
end)

h.test("clean screenshots: a Show that fails keeps the UI ours for the next try", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    s.showError = true
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(s.shown, false)
    s.showError = false
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(s.shown, true)
  end)
end)

h.test("clean screenshots: Edit Mode open: nothing is hidden", function()
  local s = {}
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    h.eq(s.calls, { "hide" })
  end, {})
  local t = {}
  with(t, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    h.eq(t.calls, {})
    h.eq(t.shown, true)
  end, { EditModeManagerFrame = { IsShown = function() return true end } })
end)

h.test("clean screenshots: a throwing Hide starts no timer and nothing is shown afterwards", function()
  local s = { hideError = true }
  with(s, function(ns)
    on(ns)
    ns.QoL.Screenshot.onEvent("SCREENSHOT_STARTED")
    ns.QoL.Screenshot.onEvent("SCREENSHOT_SUCCEEDED")
    h.eq(s.calls, { "hide" })
    h.eq(#s.timers, 0)
  end)
end)

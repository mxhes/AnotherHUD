local h = ...
local fakes = dofile("tests/fakes.lua")

-- Accept summons (QoL/Summons.lua): a switch, off by default, that accepts a
-- group member's summon after 5 seconds, not in combat.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLSummonRules.lua", "EditMode/Checklist.lua", "QoL/Summons.lua" }

local function with(globals, fn)
  local client = fakes.client{}
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, client)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

-- Fake client: `s.summoner`, `s.party` (names in the group), `s.combat`,
-- `s.timeLeft`; calls in `s.calls`, chat lines in `s.said`, timers in `s.timers`.
local function summons(s)
  s.calls, s.said, s.timers = {}, {}, {}
  s.party = s.party or {}
  local function inList(name) for _, n in ipairs(s.party) do if n == name then return true end end return false end
  return {
    C_SummonInfo = {
      GetSummonConfirmSummoner = function() return s.summoner end,
      GetSummonConfirmTimeLeft = function() return s.timeLeft end,
      ConfirmSummon = function() s.calls[#s.calls + 1] = "confirm" end,
    },
    C_Timer = { After = function(sec, f) s.timers[#s.timers + 1] = { sec = sec, f = f } end },
    UnitInParty = function(name) return inList(name) end,
    UnitInRaid = function() return false end,
    InCombatLockdown = function() return s.combat == true end,
    StaticPopup_Hide = function(which) s.calls[#s.calls + 1] = "hide:" .. tostring(which) end,
    print = function(msg) s.said[#s.said + 1] = (msg:gsub("^.-: ", "")) end,
  }
end

local function on(ns) ns.EditMode.Checklist.toggle("qolsummon", true) end

h.test("accept summons is defined off by default in group requests", function()
  with(summons({}), function(ns)
    local spec = ns.Modules.get("qolsummon")
    h.eq({ ns.Modules.isEnabled("qolsummon"), spec.label, spec.group, spec.kind }, { false, "Accept summons", "requests", "misc" })
  end)
end)

h.test("switched off: nothing happens", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(_, client)
    client.fire("CONFIRM_SUMMON")
    h.eq(#s.timers, 0)
    h.eq(s.said, {})
  end)
end)

h.test("a group member's summon is announced, accepted after 5 seconds and said", function()
  local s = { summoner = "Gina", party = { "Gina" }, timeLeft = 120 }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    h.eq(#s.timers, 1)
    h.eq(s.timers[1].sec, 5)
    h.eq(s.said, { "Accepting summon from Gina in 5 seconds" })
    h.eq(s.calls, {})
    s.timers[1].f()
    h.eq(s.calls, { "confirm", "hide:CONFIRM_SUMMON" })
    h.eq(s.said, { "Accepting summon from Gina in 5 seconds", "Accepted summon from Gina" })
  end)
end)

h.test("a stranger's summon starts no timer and says nothing", function()
  local s = { summoner = "Xyz", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    h.eq(#s.timers, 0)
    h.eq(s.said, {})
  end)
end)

h.test("in combat when the delay ends: not accepted", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    s.combat = true
    s.timers[1].f()
    h.eq(s.calls, {})
    h.eq(#s.said, 1)
  end)
end)

h.test("a cancelled summon is not accepted", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    -- no cancel event on Forever: the summon is simply no longer pending
    s.summoner = nil
    s.timers[1].f()
    h.eq(s.calls, {})
  end)
end)

h.test("with two summons only the latest timer accepts", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    client.fire("CONFIRM_SUMMON")
    s.timers[1].f()
    h.eq(s.calls, {})
    s.timers[2].f()
    h.eq(s.calls, { "confirm", "hide:CONFIRM_SUMMON" })
  end)
end)

h.test("switched off during the delay: not accepted", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    ns.EditMode.Checklist.toggle("qolsummon", false)
    s.timers[1].f()
    h.eq(s.calls, {})
  end)
end)

h.test("a summon that is over at the end of the delay is not accepted", function()
  local s = { summoner = "Gina", party = { "Gina" }, timeLeft = 30 }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    s.timeLeft = 0
    s.timers[1].f()
    h.eq(s.calls, {})
  end)
end)

h.test("missing C_Timer or C_SummonInfo: no error", function()
  with({}, function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    h.eq(ns.Modules.isEnabled("qolsummon"), true)
  end)
  local s = { summoner = "Gina", party = { "Gina" } }
  local g = summons(s)
  g.C_Timer = fakes.NIL
  with(g, function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    h.eq(s.calls, {})
  end)
end)

h.test("a summon answered by hand before the timer ends is not accepted again", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    s.summoner = nil -- clicked Accept / Decline: nothing is pending any more
    s.timers[1].f()
    h.eq(s.calls, {})
    h.eq(#s.said, 1)
  end)
end)

h.test("a different summoner at the end of the delay is not accepted", function()
  local s = { summoner = "Gina", party = { "Gina", "Bob" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    s.summoner = "Bob"
    s.timers[1].f()
    h.eq(s.calls, {})
  end)
end)

h.test("a summoner name with a realm tag still matches a bare group name", function()
  local s = { summoner = "Gina-Realm", party = { "Gina" } }
  with(summons(s), function(ns, client)
    on(ns)
    client.fire("CONFIRM_SUMMON")
    h.eq(#s.timers, 1)
    s.timers[1].f()
    h.eq(s.calls, { "confirm", "hide:CONFIRM_SUMMON" })
  end)
end)

h.test("an event the client does not know (CONFIRM_SUMMON_CANCELLED on Forever) does not break switching on", function()
  local s = { summoner = "Gina", party = { "Gina" } }
  with(summons(s), function(ns, client)
    local make = _G.CreateFrame
    _G.CreateFrame = function(...)
      local f = make(...)
      local reg = f.RegisterEvent
      f.RegisterEvent = function(self, e)
        if e == "CONFIRM_SUMMON_CANCELLED" then error("Attempt to register unknown event", 0) end
        return reg(self, e)
      end
      return f
    end
    on(ns)
    client.fire("CONFIRM_SUMMON")
    h.eq(#s.timers, 1)
    s.timers[1].f()
    h.eq(s.calls, { "confirm", "hide:CONFIRM_SUMMON" })
  end)
end)

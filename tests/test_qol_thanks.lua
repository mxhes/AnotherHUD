local h = ...
local fakes = dofile("tests/fakes.lua")

-- Thank buffs (QoL/Thanks.lua): a switch, on by default, that does /thanks
-- for a friendly player's new buff in the open world.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLThanksRules.lua", "EditMode/Checklist.lua", "QoL/Thanks.lua" }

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

-- Fake client. `s.instance` ("none" by default), `s.combat`, `s.now`;
-- `s.units[token] = { name, player, friend, me, party, raid }`; emotes land in `s.calls`.
local function thanks(s)
  s.calls, s.units, s.now = {}, s.units or {}, s.now or 1000
  s.instance = s.instance or "none"
  return {
    IsInInstance = function() return s.instance ~= "none", s.instance end,
    InCombatLockdown = function() return s.combat == true end,
    GetTime = function() return s.now end,
    UnitName = function(u) return s.units[u] and s.units[u].name end,
    UnitIsPlayer = function(u) return s.units[u] ~= nil and s.units[u].player == true end,
    UnitIsFriend = function(_, u) return s.units[u] ~= nil and s.units[u].friend == true end,
    UnitIsUnit = function(a, b)
      return (a == b) or (b == "player" and s.units[a] ~= nil and s.units[a].me == true)
    end,
    UnitInParty = function(u) return s.units[u] ~= nil and s.units[u].party == true end,
    UnitInRaid = function(u) return s.units[u] ~= nil and s.units[u].raid or nil end,
    DoEmote = function(token, target) s.calls[#s.calls + 1] = token .. ":" .. tostring(target) end,
  }
end

local function gina(s)
  s.units = s.units or {}
  s.units.party1 = { name = "Gina", player = true, friend = true }
end

local function buff(source, extra)
  local a = { isHelpful = true, sourceUnit = source }
  for k, v in pairs(extra or {}) do a[k] = v end
  return a
end

local function update(...) return { addedAuras = { ... } } end

h.test("thank buffs is defined on by default in group requests", function()
  with(thanks({}), function(ns)
    local spec = ns.Modules.get("qolthanks")
    h.eq({ ns.Modules.isEnabled("qolthanks"), spec.label, spec.group, spec.kind }, { true, "Thank buffs", "requests", "misc" })
  end)
end)

h.test("a friendly player's buff in the open world is thanked", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    h.eq(s.calls, { "THANK:Gina" })
  end)
end)

h.test("party and raid members are not thanked (group auras come back on every range change)", function()
  local s = { units = {
    party1 = { name = "Gina", player = true, friend = true, party = true },
    raid3 = { name = "Rolf", player = true, friend = true, raid = 3 },
  } }
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", update(buff("party1"), buff("raid3")))
    h.eq(s.calls, {})
  end)
end)

h.test("the same player is thanked again only after 60 seconds", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    s.now = 1010
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    h.eq(#s.calls, 1)
    s.now = 1061
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    h.eq(#s.calls, 2)
  end)
end)

h.test("two buffs from one player in one update: one emote", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", update(buff("party1"), buff("party1")))
    h.eq(#s.calls, 1)
  end)
end)

h.test("a full update (login, zoning) thanks nobody", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", { isFullUpdate = true, addedAuras = { buff("party1") } })
    client.fire("UNIT_AURA", "player", nil)
    h.eq(s.calls, {})
  end)
end)

h.test("no thanks in an instance, in combat, or for a harmful aura", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    s.instance = "party"
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    s.instance, s.combat = "none", true
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    s.combat = false
    client.fire("UNIT_AURA", "player", update(buff("party1", { isHelpful = false })))
    h.eq(s.calls, {})
  end)
end)

h.test("own buffs, pets and NPCs are not thanked", function()
  local s = {}
  s.units = {
    player = { name = "Me", player = true, friend = true, me = true },
    pet = { name = "Rex", player = false, friend = true },
    npc = { name = "Guard", player = false, friend = true },
  }
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", update(buff("player"), buff("pet"), buff("npc")))
    h.eq(s.calls, {})
  end)
end)

h.test("an unreadable or missing source does nothing and raises no error", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    local nasty = setmetatable({ isHelpful = true }, { __index = function() error("secret") end })
    client.fire("UNIT_AURA", "player", update(buff(nil), nasty))
    h.eq(s.calls, {})
  end)
end)

h.test("switched off: nothing is heard; on again: works", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    ns.EditMode.Checklist.toggle("qolthanks", false)
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    h.eq(s.calls, {})
    ns.EditMode.Checklist.toggle("qolthanks", true)
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    h.eq(s.calls, { "THANK:Gina" })
  end)
end)

h.test("missing client calls: no error", function()
  local s = {}; gina(s)
  local g = thanks(s)
  g.DoEmote, g.IsInInstance = nil, nil
  with(g, function(ns, client)
    ns.QoL.Thanks.refresh()
    client.fire("UNIT_AURA", "player", update(buff("party1")))
    h.eq(s.calls, {})
  end)
end)

-- A table cannot make `if x then` raise, so the client's secret flags are
-- stood in for by issecretvalue answering true for chosen values.
local function secretly(values, fn)
  fakes.withGlobals({ issecretvalue = function(v) return values[v] == true end }, fn)
end

h.test("secret update fields (tainted aura event) are skipped without an error", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    local flag, list = {}, { buff("party1") }
    secretly({ [flag] = true, [list] = true }, function()
      client.fire("UNIT_AURA", "player", { isFullUpdate = flag, addedAuras = { buff("party1") } })
      client.fire("UNIT_AURA", "player", { isFullUpdate = false, addedAuras = list })
    end)
    h.eq(s.calls, {})
  end)
end)

h.test("a secret field inside an aura is skipped without an error", function()
  local s = {}; gina(s)
  with(thanks(s), function(ns, client)
    ns.QoL.Thanks.refresh()
    local flag = {}
    local aura = buff("party1")
    aura.isHelpful = flag
    secretly({ [flag] = true }, function()
      client.fire("UNIT_AURA", "player", update(aura))
    end)
    h.eq(s.calls, {})
  end)
end)

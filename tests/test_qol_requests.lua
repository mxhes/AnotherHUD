local h = ...
local fakes = dofile("tests/fakes.lua")

-- Decline duels and Decline guild invites (QoL/Requests.lua): two switches,
-- off by default, that decline a request from a stranger and say so.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLRequestRules.lua", "EditMode/Checklist.lua", "QoL/Requests.lua" }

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

-- Fake client: `s.friends` and `s.roster` list names; `s.inGuild`; calls land
-- in `s.calls`, chat lines in `s.said`, roster reads in `s.rosterReads`.
local function requests(s)
  s.calls, s.said, s.rosterReads = {}, {}, 0
  s.friends, s.roster = s.friends or {}, s.roster or {}
  local function rec(name) return function(arg) s.calls[#s.calls + 1] = name .. ":" .. tostring(arg) end end
  return {
    CancelDuel = rec("cancelDuel"),
    DeclineGuild = rec("declineGuild"),
    StaticPopup_Hide = rec("hide"),
    C_GuildInfo = { GuildRoster = rec("guildRoster") },
    C_FriendList = { GetFriendInfo = function(name)
      for _, f in ipairs(s.friends) do if f == name then return { name = name } end end
    end },
    IsInGuild = function() return s.inGuild == true end,
    GetNumGuildMembers = function() s.rosterReads = s.rosterReads + 1; return #s.roster end,
    GetGuildRosterInfo = function(i) return s.roster[i] end,
    print = function(msg) s.said[#s.said + 1] = (msg:gsub("^.-: ", "")) end,
  }
end

local function on(ns, ...)
  for _, id in ipairs({ ... }) do ns.EditMode.Checklist.toggle(id, true) end
end

h.test("decline duels and guild invites are defined off by default in group requests", function()
  with(requests({}), function(ns)
    for id, label in pairs({ qolduel = "Decline duels", qolguild = "Decline guild invites" }) do
      local spec = ns.Modules.get(id)
      h.eq({ ns.Modules.isEnabled(id), spec.label, spec.group, spec.kind }, { false, label, "requests", "misc" }, id)
    end
  end)
end)

h.test("switched off: nothing is declined", function()
  local s = {}
  with(requests(s), function(_, client)
    client.fire("DUEL_REQUESTED", "Xyz")
    client.fire("GUILD_INVITE_REQUEST", "Xyz", "Guild")
    h.eq(s.calls, {})
    h.eq(s.said, {})
  end)
end)

h.test("a duel from a stranger is declined and said", function()
  local s = {}
  with(requests(s), function(ns, client)
    on(ns, "qolduel")
    client.fire("DUEL_REQUESTED", "Xyz")
    h.eq(s.calls, { "cancelDuel:nil", "hide:DUEL_REQUESTED" })
    h.eq(s.said, { "Declined a duel from Xyz" })
  end)
end)

h.test("a duel from a friend, a guild member or nobody is not declined", function()
  local s = { friends = { "Fred" }, inGuild = true, roster = { "Gina" } }
  with(requests(s), function(ns, client)
    on(ns, "qolduel")
    s.calls = {}
    client.fire("DUEL_REQUESTED", "Fred")
    client.fire("DUEL_REQUESTED", "Gina")
    client.fire("DUEL_REQUESTED")
    h.eq(s.calls, {})
    h.eq(s.said, {})
  end)
end)

h.test("a guild invite from a stranger is declined, the popup hidden and said", function()
  local s = {}
  with(requests(s), function(ns, client)
    on(ns, "qolguild")
    client.fire("GUILD_INVITE_REQUEST", "Xyz", "Night Owls")
    h.eq(s.calls, { "declineGuild:nil", "hide:GUILD_INVITE" })
    h.eq(s.said, { "Declined a guild invite from Xyz (Night Owls)" })
  end)
end)

h.test("a guild invite from a friend or a guild member is not declined", function()
  local s = { friends = { "Fred" }, inGuild = true, roster = { "Gina" } }
  with(requests(s), function(ns, client)
    on(ns, "qolguild")
    s.calls = {}
    client.fire("GUILD_INVITE_REQUEST", "Fred", "G")
    client.fire("GUILD_INVITE_REQUEST", "Gina", "G")
    h.eq(s.calls, {})
  end)
end)

h.test("each switch handles only its own request", function()
  local s = {}
  with(requests(s), function(ns, client)
    on(ns, "qolduel")
    client.fire("GUILD_INVITE_REQUEST", "Xyz", "G")
    h.eq(s.calls, {})
    ns.EditMode.Checklist.toggle("qolduel", false)
    on(ns, "qolguild")
    client.fire("DUEL_REQUESTED", "Xyz")
    h.eq(s.calls, {})
  end)
end)

h.test("not in a guild: the roster is not read and a stranger is declined", function()
  local s = { inGuild = false, roster = { "Xyz" } }
  with(requests(s), function(ns, client)
    on(ns, "qolduel")
    client.fire("DUEL_REQUESTED", "Xyz")
    h.eq(s.rosterReads, 0)
    h.eq(s.calls, { "cancelDuel:nil", "hide:DUEL_REQUESTED" })
  end)
end)

h.test("switched off again: nothing is declined", function()
  local s = {}
  with(requests(s), function(ns, client)
    on(ns, "qolduel")
    ns.EditMode.Checklist.toggle("qolduel", false)
    client.fire("DUEL_REQUESTED", "Xyz")
    h.eq(s.calls, {})
  end)
end)

h.test("missing client calls: no error, nothing said", function()
  local s = {}
  local g = requests(s)
  g.CancelDuel, g.DeclineGuild, g.C_FriendList, g.IsInGuild = fakes.NIL, fakes.NIL, fakes.NIL, fakes.NIL
  with(g, function(ns, client)
    on(ns, "qolduel", "qolguild")
    client.fire("DUEL_REQUESTED", "Xyz")
    client.fire("GUILD_INVITE_REQUEST", "Xyz", "G")
    h.eq(s.said, {})
  end)
end)

h.test("roster names with a realm tag still match a bare sender, and the other way round", function()
  local s = { inGuild = true, roster = { "Gina-Realm" } }
  with(requests(s), function(ns, client)
    on(ns, "qolduel")
    s.calls = {}
    client.fire("DUEL_REQUESTED", "Gina")
    h.eq(s.calls, {})
  end)
  local t = { inGuild = true, roster = { "Gina", "Other" } }
  with(requests(t), function(ns, client)
    on(ns, "qolduel")
    t.calls = {}
    client.fire("DUEL_REQUESTED", "Gina-Realm")
    h.eq(t.calls, {})
  end)
end)

h.test("in a guild but the roster is empty: nobody is declined", function()
  local s = { inGuild = true, roster = {} }
  with(requests(s), function(ns, client)
    on(ns, "qolduel", "qolguild")
    s.calls = {}
    client.fire("DUEL_REQUESTED", "Xyz")
    client.fire("GUILD_INVITE_REQUEST", "Xyz", "G")
    h.eq(s.calls, {})
  end)
end)

h.test("switching on asks the game for the guild roster", function()
  local s = { inGuild = true }
  with(requests(s), function(ns)
    on(ns, "qolduel")
    h.eq(s.calls, { "guildRoster:nil" })
  end)
end)

h.test("a guild invite without a guild name says so without empty parentheses", function()
  local s = {}
  with(requests(s), function(ns, client)
    on(ns, "qolguild")
    client.fire("GUILD_INVITE_REQUEST", "Xyz")
    h.eq(s.said, { "Declined a guild invite from Xyz" })
  end)
end)

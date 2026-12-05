local h = ...
local fakes = dofile("tests/fakes.lua")

local function store(char, realm, db)
  local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Rings.lua", "Core/RingStore.lua" })
  ns.db = db or { rings = {} }
  local function who(fn)
    fakes.withGlobals({ UnitName = function() return char end, GetRealmName = function() return realm end }, fn)
  end
  return ns.RingStore, ns, who
end

h.test("rings are kept per character", function()
  local S, ns, who = store("Ann", "Realm")
  local a
  who(function() a = S.new("Ann ring") end)
  who(function() h.eq(S.get(a.uid).name, "Ann ring") end)
  fakes.withGlobals({ UnitName = function() return "Bob" end, GetRealmName = function() return "Realm" end }, function()
    h.eq(S.get(a.uid), nil)
    h.eq(#S.mine().list, 0)
    local b = S.new("Bob ring")
    h.eq(b.uid, 1)
  end)
  h.eq(#ns.db.rings["Ann"].list, 1)
  h.eq(#ns.db.rings["Bob"].list, 1)
end)

h.test("new rings get the next uid and defaults", function()
  local S, _, who = store("Ann", "Realm")
  who(function()
    local a = S.new("A")
    local b = S.new("B")
    h.eq(b.uid, a.uid + 1)
    h.eq(b.button, false)
    h.eq(#b.slots, 0)
    S.delete(a.uid)
    h.eq(S.new("C").uid, b.uid + 1)
    S.rename(b.uid, "B2")
    h.eq(S.get(b.uid).name, "B2")
  end)
end)

h.test("a key on two rings is refused", function()
  local S, _, who = store("Ann", "Realm")
  who(function()
    local a, b = S.new("A"), S.new("B")
    h.eq(S.setKey(a.uid, "SHIFT-F"), true)
    local ok, by = S.setKey(b.uid, "SHIFT-F")
    h.eq(ok, false)
    h.eq(by, a)
    h.eq(a.key, "SHIFT-F")
    h.eq(b.key, nil)
    h.eq(S.setKey(a.uid, "SHIFT-F"), true)
    h.eq(S.setKey(a.uid, nil), true)
    h.eq(a.key, nil)
  end)
end)

h.test("copy replaces this character's rings and drops the keys", function()
  local S, ns, who = store("Ann", "Realm")
  who(function()
    local a = S.new("A")
    S.setKey(a.uid, "F1")
    a.slots[1] = { id = 5 }
  end)
  fakes.withGlobals({ UnitName = function() return "Bob" end, GetRealmName = function() return "Realm" end }, function()
    S.new("old")
    S.copyFrom("Ann")
    local list = S.mine().list
    h.eq(#list, 1)
    h.eq(list[1].name, "A")
    h.eq(list[1].key, nil)
    h.eq(list[1].slots[1].id, 5)
    list[1].slots[1].id = 9
  end)
  h.eq(ns.db.rings["Ann"].list[1].slots[1].id, 5)
  h.eq(ns.db.rings["Ann"].list[1].key, "F1")
end)

h.test("others lists only characters with rings, sorted, without me", function()
  local S, _, who = store("Ann", "Realm", { rings = {
    ["Zed"] = { list = { { uid = 1 } } },
    ["Cy"] = { list = { { uid = 1 } } },
    ["Empty"] = { list = {} },
    ["Ann"] = { list = { { uid = 1 } } },
  } })
  who(function()
    local o = S.others()
    h.eq(#o, 2)
    h.eq(o[1], "Cy")
    h.eq(o[2], "Zed")
  end)
end)

h.test("delete fires onChange", function()
  local S, _, who = store("Ann", "Realm")
  who(function()
    local n = 0
    S.onChange(function() n = n + 1 end)
    local a = S.new("A")
    h.eq(n, 1)
    S.rename(a.uid, "B")
    h.eq(n, 2)
    S.setKey(a.uid, "F2")
    h.eq(n, 3)
    S.delete(a.uid)
    h.eq(n, 4)
    h.eq(S.get(a.uid), nil)
    S.copyFrom("Nobody")
    h.eq(n, 5)
  end)
end)

h.test("changed fires onChange for edits made on a ring's slots", function()
  local S, _, who = store("Ann", "Realm")
  who(function()
    local a = S.new("A")
    local n = 0
    S.onChange(function() n = n + 1 end)
    a.slots[1] = { kind = "spell", id = 1 }
    S.changed(a.uid)
    h.eq(n, 1)
  end)
end)

h.test("a listener that throws does not stop the next one", function()
  local S, _, who = store("Ann", "Realm")
  local errs, n = {}, 0
  fakes.withGlobals({ geterrorhandler = function() return function(e) errs[#errs + 1] = e end end }, function()
    who(function()
      S.onChange(function() error("boom") end)
      S.onChange(function() n = n + 1 end)
      S.new("A")
    end)
  end)
  h.eq(n, 1)
  h.eq(#errs, 1)
  h.eq(tostring(errs[1]):find("boom", 1, true) ~= nil, true)
end)

h.test("no character name yet: nothing is saved", function()
  for _, case in ipairs({ { nil, "Realm" }, { "Unknown", "Realm" }, { "", "Realm" } }) do
    local S, ns = store(case[1], case[2])
    fakes.withGlobals({ UnitName = function() return case[1] end, GetRealmName = function() return case[2] end },
      function()
        h.eq(S.charKey(), nil)
        h.eq(#S.mine().list, 0)
        S.new("A")
        h.eq(S.get(1), nil)
      end)
    h.eq(next(ns.db.rings), nil)
  end
end)

-- Forever has no realms; the full character name is the key (2026-11-29).
h.test("the key is the full character name; rings under an old key move over", function()
  local function full(a, b) return function() return a, b end end
  local S, ns = store("Wren", nil)
  fakes.withGlobals({ UnitName = function() return "Wren" end, UnitFullName = full("Wren", "Bashford") }, function()
    h.eq(S.charKey(), "Wren Bashford")
  end)
  fakes.withGlobals({ UnitName = function() return "Wren" end, UnitFullName = full("Wren Bashford", nil) }, function()
    h.eq(S.charKey(), "Wren Bashford")
  end)
  fakes.withGlobals({ UnitName = function() return "Wren" end, UnitFullName = full("Wren", "") }, function()
    h.eq(S.charKey(), "Wren")
  end)
  fakes.withGlobals({ UnitName = function() return "Wren" end, UnitFullName = full(nil, nil) }, function()
    h.eq(S.charKey(), "Wren")
  end)
  for _, old in ipairs({ "Wren-Bashford", "Wren" }) do
    ns.db.rings = { [old] = { list = { { uid = 1, name = "Mounts", slots = {} } } }, ["Ann Other"] = { list = {} } }
    fakes.withGlobals({ UnitName = function() return "Wren" end, UnitFullName = full("Wren", "Bashford") }, function()
      h.eq(S.get(1).name, "Mounts", old)
    end)
    h.eq(ns.db.rings[old], nil)
    h.eq(ns.db.rings["Wren Bashford"].list[1].name, "Mounts")
    h.eq(type(ns.db.rings["Ann Other"]), "table")
  end
end)

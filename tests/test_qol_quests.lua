local h = ...
local fakes = dofile("tests/fakes.lua")

-- Quick quests (QoL/Quests.lua): Accept quests and Hand in quests, off by
-- default, acting on the NPC and quest windows' events.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLQuestRules.lua", "EditMode/Checklist.lua", "QoL/Quests.lua" }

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

-- Fake client: `state` drives the answers, every call lands in `state.calls`
-- as "Name:arg".
local function quests(state)
  state.calls = {}
  local function rec(name) return function(arg) state.calls[#state.calls + 1] = name .. ":" .. tostring(arg) end end
  return {
    C_GossipInfo = {
      GetActiveQuests = function() return state.active or {} end,
      GetAvailableQuests = function() return state.available or {} end,
      SelectActiveQuest = rec("gossipActive"),
      SelectAvailableQuest = rec("gossipAvailable"),
    },
    GetNumActiveQuests = function() return #(state.oldActive or {}) end,
    GetActiveTitle = function(i) return "Quest " .. i, state.oldActive[i] end,
    GetNumAvailableQuests = function() return #(state.oldAvailable or {}) end,
    GetAvailableQuestInfo = function(i) return state.oldAvailable[i] end,
    SelectActiveQuest = rec("active"),
    SelectAvailableQuest = rec("available"),
    AcceptQuest = rec("accept"),
    IsQuestCompletable = function() return state.completable end,
    GetQuestMoneyToGet = function() return state.money or 0 end,
    CompleteQuest = rec("complete"),
    GetNumQuestChoices = function() return state.choices or 0 end,
    GetQuestReward = rec("reward"),
    IsShiftKeyDown = function() return state.shift and true or false end,
    GetQuestID = function() return 42 end,
    C_QuestLog = { IsQuestTrivial = function(id) return id == 42 and state.trivial == true end },
    UnitIsPlayer = function(unit) return unit == "npc" and state.shared == true end,
    QuestGetAutoAccept = function() return state.autoAccept == true end,
  }
end

local function on(ns, ...)
  for _, id in ipairs({ ... }) do ns.EditMode.Checklist.toggle(id, true) end
end

h.test("accept and hand in are defined off by default in group quests", function()
  with(quests({}), function(ns)
    for id, label in pairs({ qolaccept = "Accept quests", qolturnin = "Hand in quests" }) do
      local spec = ns.Modules.get(id)
      h.eq({ ns.Modules.isEnabled(id), spec.label, spec.group, spec.kind }, { false, label, "quests", "misc" }, id)
    end
  end)
end)

h.test("switched off: no quest event does anything", function()
  local state = { available = { { questID = 9 } }, completable = true, choices = 1 }
  with(quests(state), function(_, client)
    for _, e in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do
      client.fire(e)
    end
    h.eq(state.calls, {})
  end)
end)

h.test("GOSSIP_SHOW with accept on: the non-grey quest is selected", function()
  local state = { available = { { questID = 8, isTrivial = true }, { questID = 9, isTrivial = false } } }
  with(quests(state), function(ns, client)
    on(ns, "qolaccept")
    client.fire("GOSSIP_SHOW")
    h.eq(state.calls, { "gossipAvailable:9" })
  end)
end)

h.test("GOSSIP_SHOW with hand in on: the finished quest is selected", function()
  local state = { active = { { questID = 5, isComplete = false }, { questID = 6, isComplete = true } },
    available = { { questID = 9 } } }
  with(quests(state), function(ns, client)
    on(ns, "qolturnin")
    client.fire("GOSSIP_SHOW")
    h.eq(state.calls, { "gossipActive:6" })
  end)
end)

h.test("QUEST_GREETING: the older list is picked by index", function()
  local state = { oldActive = { false, true }, oldAvailable = { true, false } }
  with(quests(state), function(ns, client)
    on(ns, "qolturnin")
    client.fire("QUEST_GREETING")
    h.eq(state.calls, { "active:2" })
    state.calls = {}
    ns.EditMode.Checklist.toggle("qolturnin", false)
    on(ns, "qolaccept")
    client.fire("QUEST_GREETING")
    h.eq(state.calls, { "available:2" })
  end)
end)

h.test("QUEST_DETAIL accepts only with accept on", function()
  local state = {}
  with(quests(state), function(ns, client)
    on(ns, "qolturnin")
    client.fire("QUEST_DETAIL")
    h.eq(state.calls, {})
    on(ns, "qolaccept")
    client.fire("QUEST_DETAIL")
    h.eq(state.calls, { "accept:nil" })
  end)
end)

h.test("QUEST_PROGRESS completes only when completable and no gold asked", function()
  local state = { completable = false }
  with(quests(state), function(ns, client)
    on(ns, "qolturnin")
    client.fire("QUEST_PROGRESS")
    state.completable, state.money = true, 100
    client.fire("QUEST_PROGRESS")
    h.eq(state.calls, {})
    state.money = 0
    client.fire("QUEST_PROGRESS")
    h.eq(state.calls, { "complete:nil" })
  end)
end)

h.test("QUEST_COMPLETE: one reward taken, none taken as 0, two left alone", function()
  local state = { choices = 1 }
  with(quests(state), function(ns, client)
    on(ns, "qolturnin")
    client.fire("QUEST_COMPLETE")
    state.choices = 0
    client.fire("QUEST_COMPLETE")
    state.choices = 2
    client.fire("QUEST_COMPLETE")
    h.eq(state.calls, { "reward:1", "reward:0" })
  end)
end)

h.test("Shift held: no quest event does anything", function()
  local state = { shift = true, available = { { questID = 9 } }, active = { { questID = 6, isComplete = true } },
    completable = true, choices = 1 }
  with(quests(state), function(ns, client)
    on(ns, "qolaccept", "qolturnin")
    for _, e in ipairs({ "GOSSIP_SHOW", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do client.fire(e) end
    h.eq(state.calls, {})
  end)
end)

h.test("missing client calls: no error", function()
  with({ C_GossipInfo = fakes.NIL, AcceptQuest = fakes.NIL, CompleteQuest = fakes.NIL,
    GetQuestReward = fakes.NIL, GetNumActiveQuests = fakes.NIL }, function(ns, client)
    on(ns, "qolaccept", "qolturnin")
    for _, e in ipairs({ "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }) do
      client.fire(e)
    end
  end)
end)

h.test("QUEST_DETAIL leaves grey, shared and auto-accept quests to the player", function()
  local state = {}
  with(quests(state), function(ns, client)
    on(ns, "qolaccept")
    for _, k in ipairs({ "trivial", "shared", "autoAccept" }) do
      state[k] = true
      client.fire("QUEST_DETAIL")
      state[k] = nil
    end
    h.eq(state.calls, {})
  end)
end)

local h = ...

-- Pure rules of Quick quests (Core/QoLQuestRules.lua).
local function rules()
  return h.load({ "Core/QoLQuestRules.lua" }).QoLQuestRules
end

local BOTH = { accept = true, turnin = true }

h.test("pick: a finished quest comes before a new one", function()
  local R = rules()
  local active = { { id = 5, isComplete = false }, { id = 6, isComplete = true } }
  local available = { { id = 9, isTrivial = false } }
  h.eq(R.pick(active, available, BOTH), { kind = "active", id = 6 })
end)

h.test("pick: an unfinished quest is never picked", function()
  local R = rules()
  h.eq(R.pick({ { id = 5, isComplete = false } }, {}, BOTH), nil)
  h.eq(R.pick({ { id = 5, isComplete = false } }, { { id = 9 } }, BOTH), { kind = "available", id = 9 })
end)

h.test("pick: hand in off ignores finished quests", function()
  local R = rules()
  h.eq(R.pick({ { id = 6, isComplete = true } }, { { id = 9 } }, { accept = true }), { kind = "available", id = 9 })
  h.eq(R.pick({ { id = 6, isComplete = true } }, {}, { accept = true }), nil)
end)

h.test("pick: accept off ignores new quests", function()
  h.eq(rules().pick({}, { { id = 9 } }, { turnin = true }), nil)
end)

h.test("pick: grey quests are skipped, the next one picked", function()
  local R = rules()
  h.eq(R.pick({}, { { id = 8, isTrivial = true }, { id = 9, isTrivial = false } }, BOTH),
    { kind = "available", id = 9 })
  h.eq(R.pick({}, { { id = 8, isTrivial = true } }, BOTH), nil)
end)

h.test("pick: nothing with Shift, with both off, or without lists", function()
  local R = rules()
  local active, available = { { id = 6, isComplete = true } }, { { id = 9 } }
  h.eq(R.pick(active, available, { accept = true, turnin = true, shift = true }), nil)
  h.eq(R.pick(active, available, {}), nil)
  h.eq(R.pick(nil, nil, BOTH), nil)
end)

h.test("reward: none or one is taken, two or more left to the player", function()
  local R = rules()
  h.eq({ R.reward(nil), R.reward(0), R.reward(1), R.reward(2), R.reward(3) }, { 0, 0, 1, nil, nil })
end)

h.test("canComplete: completable and no gold asked", function()
  local R = rules()
  h.eq({ R.canComplete(true, 0), R.canComplete(true, nil), R.canComplete(true, 50), R.canComplete(false, 0) },
    { true, true, false, false })
end)

h.test("acceptDetail: grey, shared and auto-accept quests are left alone", function()
  local R = rules()
  h.eq(R.acceptDetail({}), true)
  h.eq(R.acceptDetail({ trivial = true }), false)
  h.eq(R.acceptDetail({ shared = true }), false)
  h.eq(R.acceptDetail({ autoAccept = true }), false)
end)

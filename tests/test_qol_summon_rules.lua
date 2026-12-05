local h = ...

-- Pure rule of Accept summons (Core/QoLSummonRules.lua).
local function rules()
  return h.load({ "Core/QoLSummonRules.lua" }).QoLSummonRules
end

h.test("the delay is 5 seconds", function()
  h.eq(rules().DELAY, 5)
end)

h.test("a group member's summon is accepted outside combat", function()
  local R = rules()
  h.eq(R.shouldAccept("Gina", true, false, 30), true)
  h.eq(R.shouldAccept("Gina", true, false, nil), true)
end)

h.test("not accepted: outside the group, in combat, no time left", function()
  local R = rules()
  h.eq(R.shouldAccept("Gina", false, false, 30), false)
  h.eq(R.shouldAccept("Gina", nil, false, 30), false)
  h.eq(R.shouldAccept("Gina", true, true, 30), false)
  h.eq(R.shouldAccept("Gina", true, false, 0), false)
  h.eq(R.shouldAccept("Gina", true, false, -3), false)
end)

h.test("not accepted: unknown summoner", function()
  local R = rules()
  h.eq(R.shouldAccept(nil, true, false, 30), false)
  h.eq(R.shouldAccept("", true, false, 30), false)
  h.eq(R.shouldAccept(5, true, false, 30), false)
end)

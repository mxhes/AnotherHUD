local h = ...

-- Pure rule of Fast loot (Core/QoLLootRules.lua): is the game's auto-loot
-- in effect for this loot?
local function rules()
  return h.load({ "Core/QoLLootRules.lua" }).QoLLootRules
end

h.test("autoLootOn: a boolean event argument wins", function()
  local R = rules()
  h.eq(R.autoLootOn(true, false, false), true)
  h.eq(R.autoLootOn(false, true, false), false)
end)

h.test("autoLootOn: without the event argument, setting XOR modifier", function()
  local R = rules()
  h.eq(R.autoLootOn(nil, true, false), true)
  h.eq(R.autoLootOn(nil, true, true), false)
  h.eq(R.autoLootOn(nil, false, true), true)
  h.eq(R.autoLootOn(nil, false, false), false)
end)

h.test("autoLootOn: nothing known is off", function()
  h.eq(rules().autoLootOn(nil, nil, nil), false)
end)

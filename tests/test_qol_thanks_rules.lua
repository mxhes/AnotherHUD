local h = ...

-- Pure rule of Thank buffs (Core/QoLThanksRules.lua).
local function rules()
  return h.load({ "Core/QoLThanksRules.lua" }).QoLThanksRules
end

h.test("the cooldown is 60 seconds", function()
  h.eq(rules().COOLDOWN, 60)
end)

h.test("a friendly other player's buff in the open world is thanked", function()
  h.eq(rules().shouldThank("Gina", true, true, "none", false, nil, 1000), true)
end)

h.test("not thanked: no usable name", function()
  local R = rules()
  h.eq(R.shouldThank(nil, true, true, "none", false, nil, 1000), false)
  h.eq(R.shouldThank("", true, true, "none", false, nil, 1000), false)
  h.eq(R.shouldThank(5, true, true, "none", false, nil, 1000), false)
end)

h.test("not thanked: not another player, not friendly, in combat", function()
  local R = rules()
  h.eq(R.shouldThank("Gina", false, true, "none", false, nil, 1000), false)
  h.eq(R.shouldThank("Gina", true, false, "none", false, nil, 1000), false)
  h.eq(R.shouldThank("Gina", true, true, "none", true, nil, 1000), false)
end)

h.test("not thanked in an instance or when the place is unknown", function()
  local R = rules()
  for _, kind in ipairs({ "party", "raid", "pvp", "arena", "scenario" }) do
    h.eq(R.shouldThank("Gina", true, true, kind, false, nil, 1000), false, kind)
  end
  h.eq(R.shouldThank("Gina", true, true, nil, false, nil, 1000), false)
end)

h.test("cooldown: thanked again only after 60 seconds", function()
  local R = rules()
  h.eq(R.shouldThank("Gina", true, true, "none", false, 950, 1000), false)
  h.eq(R.shouldThank("Gina", true, true, "none", false, 941, 1000), false)
  h.eq(R.shouldThank("Gina", true, true, "none", false, 940, 1000), true)
end)

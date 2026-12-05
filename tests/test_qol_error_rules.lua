local h = ...

-- Pure rule of Quieter error text (Core/QoLErrorRules.lua).
local function rules()
  return h.load({ "Core/QoLErrorRules.lua" }).QoLErrorRules
end

h.test("spamList keeps only the named globals that are strings", function()
  local R = rules()
  local list = R.spamList({ ERR_OUT_OF_RAGE = "Not enough rage", ERR_OUT_OF_MANA = 5, OTHER = "Inventory is full" })
  h.eq(list, { ["Not enough rage"] = true })
end)

h.test("spamList with nothing defined is empty and without a table too", function()
  local R = rules()
  h.eq(R.spamList({}), {})
  h.eq(R.spamList(nil), {})
end)

h.test("isSpam matches the exact text only", function()
  local R = rules()
  local list = { ["Not enough rage"] = true }
  h.eq(R.isSpam("Not enough rage", list), true)
  h.eq(R.isSpam("Inventory is full", list), false)
  h.eq(R.isSpam("Not enough rage!", list), false)
end)

h.test("isSpam is false for a missing or non-string message or list", function()
  local R = rules()
  h.eq(R.isSpam(nil, { a = true }), false)
  h.eq(R.isSpam(5, { a = true }), false)
  h.eq(R.isSpam("a", nil), false)
end)

h.test("every listed name is a distinct string", function()
  local R = rules()
  local seen = {}
  for _, name in ipairs(R.NAMES) do
    h.eq(type(name), "string", "name")
    h.eq(seen[name], nil, name)
    seen[name] = true
  end
end)

h.test("spamList knows the cooldown messages (ability, spell, item not ready yet)", function()
  local R = rules()
  local list = R.spamList({ ERR_ABILITY_COOLDOWN = "Ability is not ready yet.",
    ERR_SPELL_COOLDOWN = "Spell is not ready yet.", ERR_ITEM_COOLDOWN = "Item is not ready yet." })
  h.eq(R.isSpam("Ability is not ready yet.", list), true)
  h.eq(R.isSpam("Spell is not ready yet.", list), true)
  h.eq(R.isSpam("Item is not ready yet.", list), true)
end)

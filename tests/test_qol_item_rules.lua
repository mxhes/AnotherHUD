local h = ...

-- Pure rule of Auto-type DELETE (Core/QoLItemRules.lua).
local function rules()
  return h.load({ "Core/QoLItemRules.lua" }).QoLItemRules
end

h.test("isTypedDelete: the two popups that ask for the word", function()
  local R = rules()
  h.eq(R.isTypedDelete("DELETE_GOOD_ITEM"), true)
  h.eq(R.isTypedDelete("DELETE_GOOD_QUEST_ITEM"), true)
end)

h.test("isTypedDelete: every other popup is left alone", function()
  local R = rules()
  for _, which in ipairs({ "DELETE_ITEM", "DELETE_QUEST_ITEM", "ANOTHERHUD_RINGS_KEY", "" }) do
    h.eq(R.isTypedDelete(which), false, which)
  end
  h.eq(R.isTypedDelete(nil), false)
  h.eq(R.isTypedDelete(7), false)
end)

local h = ...

-- Pure rule of Decline duels / Decline guild invites
-- (Core/QoLRequestRules.lua).
local function rules()
  return h.load({ "Core/QoLRequestRules.lua" }).QoLRequestRules
end

h.test("declineRequest: a stranger is declined", function()
  h.eq(rules().declineRequest("Xyz", false, false), true)
end)

h.test("declineRequest: friends and guild members get through", function()
  local R = rules()
  h.eq(R.declineRequest("Xyz", true, false), false)
  h.eq(R.declineRequest("Xyz", false, true), false)
  h.eq(R.declineRequest("Xyz", true, true), false)
end)

h.test("declineRequest: an unknown sender is left to the player", function()
  local R = rules()
  h.eq(R.declineRequest(nil, false, false), false)
  h.eq(R.declineRequest("", false, false), false)
  h.eq(R.declineRequest(7, false, false), false)
end)

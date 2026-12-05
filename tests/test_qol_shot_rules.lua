local h = ...

-- Pure rule of Clean screenshots (Core/QoLShotRules.lua).
local function rules()
  return h.load({ "Core/QoLShotRules.lua" }).QoLShotRules
end

h.test("shot rules: a visible UI out of combat is hidden at the start", function()
  local R = rules()
  h.eq(R.onStarted({ visible = true, inCombat = false, hidByUs = false }), "hide")
end)

h.test("shot rules: nothing is hidden in combat, when already hidden or when we hid it", function()
  local R = rules()
  h.eq(R.onStarted({ visible = true, inCombat = true, hidByUs = false }), nil)
  h.eq(R.onStarted({ visible = false, inCombat = false, hidByUs = false }), nil)
  h.eq(R.onStarted({ visible = false, inCombat = false, hidByUs = true }), nil)
  h.eq(R.onStarted({ visible = true, inCombat = false, hidByUs = true }), nil)
end)

h.test("shot rules: only a UI we hid is shown again", function()
  local R = rules()
  h.eq(R.onDone({ hidByUs = true }), "show")
  h.eq(R.onDone({ hidByUs = false }), nil)
  h.eq(R.onDone({}), nil)
end)

h.test("shot rules: a missing or non-table state does nothing", function()
  local R = rules()
  h.eq(R.onStarted(nil), nil)
  h.eq(R.onStarted("x"), nil)
  h.eq(R.onDone(nil), nil)
  h.eq(R.onDone(5), nil)
end)

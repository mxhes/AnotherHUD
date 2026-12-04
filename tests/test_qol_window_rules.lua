local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/QoLWindowRules.lua" }).QoLWindowRules
end

h.test("cascade(1) is CENTER 0, 0", function()
  h.eq(load().cascade(1), { point = "CENTER", x = 0, y = 0 })
end)

h.test("cascade(3) is CENTER 48, -48", function()
  h.eq(load().cascade(3), { point = "CENTER", x = 48, y = -48 })
end)

h.test("cascade gives a new table each call", function()
  local R = load()
  h.eq(R.cascade(2) ~= R.cascade(2), true)
end)

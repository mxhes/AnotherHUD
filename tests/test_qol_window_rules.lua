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

h.test("dropPosition of a 200x100 rect at left 700, bottom 400 on 1600x900 is CENTER 0, 0", function()
  h.eq(load().dropPosition({ left = 700, bottom = 400, width = 200, height = 100 }, 1600, 900),
    { point = "CENTER", x = 0, y = 0 })
end)

h.test("dropPosition is the centre's offset from the parent's centre in whole pixels; nil without a rect", function()
  local R = load()
  h.eq(R.dropPosition({ left = 100.4, bottom = 600.6, width = 200, height = 100 }, 1600, 900),
    { point = "CENTER", x = -600, y = 201 })
  h.eq(R.dropPosition(nil, 1600, 900), nil)
end)

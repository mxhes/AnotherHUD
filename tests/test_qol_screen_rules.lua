local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/QoLScreenRules.lua" }).QoLScreenRules
end

h.test("defaultPosition centres the rect relative to the parent centre", function()
  local R = load()
  local p = R.defaultPosition({ left = 600, bottom = 350, width = 200, height = 100 }, 1600, 900)
  h.eq(p.point, "CENTER")
  h.eq(p.x, -100)
  h.eq(p.y, -50)
end)

h.test("defaultPosition falls back without a usable rect", function()
  local R = load()
  local fb = { point = "TOP", x = 1, y = 2 }
  h.eq(R.defaultPosition(nil, 1600, 900, fb), fb)
  h.eq(R.defaultPosition({ left = 0, bottom = 0, width = 0, height = 10 }, 1600, 900, fb), fb)
  local d = R.defaultPosition(nil, 1600, 900)
  h.eq(d.point, "CENTER")
  h.eq(d.x, 0)
  h.eq(d.y, 0)
end)

h.test("size uses the frame size or the entry size", function()
  local R = load()
  local w, hh = R.size(300, 40, { w = 10, h = 20 })
  h.eq(w, 300)
  h.eq(hh, 40)
  w, hh = R.size(0, 0, { w = 10, h = 20 })
  h.eq(w, 10)
  h.eq(hh, 20)
  w, hh = R.size(nil, nil, { w = 10, h = 20 })
  h.eq(w, 10)
  h.eq(hh, 20)
end)

h.test("scale clamps to 50..150 percent", function()
  local R = load()
  h.eq(R.scale(100), 1)
  h.eq(R.scale(40), 0.5)
  h.eq(R.scale(200), 1.5)
  h.eq(R.scale("x"), 1)
end)

local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/TooltipRules.lua" })
end

h.test("tooltip anchor: cursor when pinned, else the anchor's point", function()
  local R = load().TooltipRules
  h.eq(R.anchor({ pin = true, x = 16, y = 4 }), { mode = "cursor", x = 16, y = 4 })
  h.eq(R.anchor({ pin = true, x = "a" }), { mode = "cursor", x = 0, y = 0 })
  h.eq(R.anchor({ pin = false, point = "TOPLEFT" }), { mode = "point", point = "TOPLEFT" })
  h.eq(R.anchor({}), { mode = "point", point = "BOTTOMRIGHT" })
  h.eq(R.anchor(nil), { mode = "point", point = "BOTTOMRIGHT" })
end)

h.test("tooltip scale: percent to factor, clamped", function()
  local R = load().TooltipRules
  h.eq(R.scale(100), 1)
  h.eq(R.scale(150), 1.5)
  h.eq(R.scale(300), 1.5)
  h.eq(R.scale(10), 0.5)
  h.eq(R.scale(nil), 1)
  h.eq(R.scale("x"), 1)
end)

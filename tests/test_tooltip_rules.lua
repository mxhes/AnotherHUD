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

h.test("classColor: r, g, b of a known class, nil otherwise", function()
  local R = load().TooltipRules
  local colors = { MAGE = { r = 0.25, g = 0.78, b = 0.92 }, BAD = { r = "x", g = 1, b = 1 } }
  h.eq({ R.classColor("MAGE", colors) }, { 0.25, 0.78, 0.92 })
  h.eq(R.classColor("WARRIOR", colors), nil)
  h.eq(R.classColor(nil, colors), nil)
  h.eq(R.classColor(5, colors), nil)
  h.eq(R.classColor("BAD", colors), nil)
  h.eq(R.classColor("MAGE", nil), nil)
end)

h.test("targetLine: nothing without a name, you for the player, else the name", function()
  local R = load().TooltipRules
  local L = { ["Targeting: you"] = "Targeting: you", ["Targeting: %s"] = "Targeting: %s" }
  h.eq(R.targetLine(nil, false, L), nil)
  h.eq(R.targetLine("", false, L), nil)
  h.eq(R.targetLine(5, false, L), nil)
  h.eq({ R.targetLine("Bob", false, L) }, { "Targeting: Bob", "other" })
  h.eq({ R.targetLine("Me", true, L) }, { "Targeting: you", "you" })
  h.eq({ R.targetLine(nil, true, L) }, { "Targeting: you", "you" })
end)

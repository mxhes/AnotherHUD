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

h.test("targetKind: nothing without a target, you for the player, else other", function()
  local R = load().TooltipRules
  h.eq(R.targetKind(false, false), nil)
  h.eq(R.targetKind(nil, true), nil)
  h.eq(R.targetKind(true, false), "other")
  h.eq(R.targetKind(true, true), "you")
  h.eq(R.targetKind(true, nil), "other")
  h.eq(R.targetKind("yes", false), nil)
end)

h.test("guildLine: guild and rank as one line, nil without both", function()
  local R = load().TooltipRules
  h.eq(R.guildLine("Nova", "Officer"), "<Nova> - Officer")
  h.eq(R.guildLine(nil, "Officer"), nil)
  h.eq(R.guildLine("Nova", nil), nil)
  h.eq(R.guildLine("", "Officer"), nil)
  h.eq(R.guildLine("Nova", ""), nil)
  h.eq(R.guildLine(123, "Officer"), nil)
  h.eq(R.guildLine("Nova", 456), nil)
end)

h.test("idLine: ID text for a positive whole number, nil otherwise", function()
  local R = load().TooltipRules
  h.eq(R.idLine(12345), "ID 12345")
  h.eq(R.idLine(0), nil)
  h.eq(R.idLine(-1), nil)
  h.eq(R.idLine(1.5), nil)
  h.eq(R.idLine("7"), nil)
  h.eq(R.idLine(nil), nil)
end)

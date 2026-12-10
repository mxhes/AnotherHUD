local h = ...

local function load()
  return h.load({ "Core/SetupRules.lua" }).SetupRules
end

h.test("steps in order and neighbours", function()
  local R = load()
  h.eq(R.STEPS, { "skin", "parts", "helpers", "done" })
  h.eq(R.stepAfter(1), 2)
  h.eq(R.stepAfter(4), nil)
  h.eq(R.stepBefore(1), nil)
  h.eq(R.stepBefore(2), 1)
end)

h.test("shouldOpen: only a fresh setup out of combat", function()
  local R = load()
  h.eq(R.shouldOpen({ done = false }, false), true)
  h.eq(R.shouldOpen({ done = true }, false), false)
  h.eq(R.shouldOpen({ done = false }, true), false)
  h.eq(R.shouldOpen(nil, false), false)
end)

h.test("parts and helpers", function()
  local R = load()
  local ids = {}
  for _, p in ipairs(R.PARTS) do ids[#ids + 1] = p.id end
  h.eq(ids, { "frames", "bars", "actionbars", "minimap" })
  h.eq(R.PARTS[3].modules, "bars")
  h.eq(R.PARTS[1].modules[1], "player")
  h.eq(R.HELPERS, { "qolthanks", "qolfastloot", "qoljunk", "qolrepair", "qolaccept", "qolerrors" })
end)

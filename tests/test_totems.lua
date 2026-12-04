local h = ...
local fakes = dofile("tests/fakes.lua")

local function Totems()
  return h.load({ "Core/Util.lua", "Core/Totems.lua" }).Totems
end

h.test("offsets are 36 px apart", function()
  local T = Totems()
  h.eq(T.offset(1), 0)
  h.eq(T.offset(2), 36)
  h.eq(T.offset(4), 108)
end)

h.test("holder fits four slots and the drain bar", function()
  local w, hgt = Totems().holderSize()
  h.eq(w, 140)
  h.eq(hgt, 37)
end)

h.test("isUp: plain flags as they are, a secret counts as up", function()
  local client = fakes.client()
  local T = Totems()
  h.eq(T.isUp(true), true)
  h.eq(T.isUp(false), false)
  h.eq(T.isUp(nil), false)
  h.eq(T.isUp(fakes.secret()), true)
  client.restore()
end)

h.test("visible when any totem is up or in Edit Mode", function()
  local T = Totems()
  h.eq(T.visible({ false, false }, false), false)
  h.eq(T.visible({ false, true }, false), true)
  h.eq(T.visible({}, true), true)
end)

h.test("four samples, the last one empty", function()
  local T = Totems()
  h.eq(#T.SAMPLES, 4)
  h.eq(T.SAMPLES[1].text, "1:42")
  h.eq(T.SAMPLES[1].fill, 0.85)
  h.eq(type(T.SAMPLES[3].icon), "string")
  h.eq(T.SAMPLES[4].icon, nil)
end)

h.test("holder height in Blizzard: the time under the slots", function()
  local T = Totems()
  h.eq(select(2, T.holderSize(true)), 45)
  h.eq(select(2, T.holderSize(false)), 37)
  h.eq((T.holderSize(true)), 140)
end)

local h = ...
local fakes = dofile("tests/fakes.lua")

h.test("Util.plain passes plain values, drops secrets", function()
  fakes.withGlobals({ issecretvalue = fakes.isSecret }, function()
    local ns = h.load({ "Core/Util.lua" })
    h.eq(ns.Util.plain(true), true)
    h.eq(ns.Util.plain(false), false)
    h.eq(ns.Util.plain(nil), nil)
    h.eq(ns.Util.plain(fakes.secret(1)), nil) -- the fake throws on any compare
  end)
end)

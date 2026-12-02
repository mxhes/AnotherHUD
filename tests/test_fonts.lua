local h = ...
local fakes = dofile("tests/fakes.lua")

-- The font list, the text style and Fonts.apply (Core/Fonts.lua).
local INTER = "Interface\\AddOns\\AnotherHUD\\Media\\Fonts\\Inter-Regular.ttf"

local function load()
  return h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua" })
end

h.test("fonts: style defaults are today's look", function()
  local ns = load()
  local T, F = ns.Theme, ns.Fonts
  h.eq(F.style(T.skins.modern), { file = INTER, fallback = INTER, flags = "OUTLINE", shadow = false })
  h.eq(F.style(T.skins.forge).file, "Fonts\\FRIZQT__.TTF")
  h.eq(F.style(nil).file, "Fonts\\FRIZQT__.TTF")
  h.eq(F.style(T.skins.modern, "Skin font", "Thin", false).file, INTER)
end)

h.test("fonts: style picks font, outline and shadow", function()
  local ns = load()
  local T, F = ns.Theme, ns.Fonts
  local s = F.style(T.skins.modern, "Arial Narrow", "Thick", true)
  h.eq(s.file, "Fonts\\ARIALN.TTF")
  h.eq(s.fallback, INTER)
  h.eq(s.flags, "THICKOUTLINE")
  h.eq(s.shadow, true)
  h.eq(F.style(T.skins.modern, nil, "None").flags, "")
  h.eq(F.style(T.skins.modern, "Gone Font").file, INTER)
  h.eq(F.style(T.skins.modern, nil, "Bold").flags, "OUTLINE")
end)

h.test("fonts: the starting list", function()
  local ns = load()
  h.eq(ns.Fonts.names, { "Skin font", "Inter", "Inter SemiBold", "Friz Quadrata", "Arial Narrow", "Skurri", "Morpheus" })
  h.eq(ns.Fonts.outlineChoices, { "None", "Thin", "Thick" })
end)

h.test("fonts: build orders and dedupes", function()
  local ns = load()
  local names, files = ns.Fonts.build({ "Fonts\\FRIZQT__.TTF", "Fonts\\2002.TTF", "Fonts\\odd.ttf" },
    { Zed = "a.ttf", Alpha = "fonts\\arialn.ttf", Beta = "b.ttf", Morpheus = "c.ttf" })
  h.eq(names, { "Skin font", "Inter", "Inter SemiBold", "Friz Quadrata", "Arial Narrow", "Skurri", "Morpheus",
    "2002", "odd", "Beta", "Zed" })
  h.eq(files["2002"], "Fonts\\2002.TTF")
  h.eq(files.Zed, "a.ttf")
  h.eq(files.Morpheus, "Fonts\\MORPHEUS.ttf")
  h.eq(files["Skin font"], nil)
end)

h.test("fonts: refresh fills the shared list in place", function()
  local ns = load()
  local list = ns.Fonts.names
  local obj = { GetFont = function() return "Fonts\\2002.TTF", 12, "" end }
  local lsm = { HashTable = function(_, kind) return kind == "font" and { Extra = "x.ttf" } or {} end }
  local changed
  fakes.withGlobals({ GameFontNormal = obj, LibStub = fakes.libstub({ ["LibSharedMedia-3.0"] = lsm }) },
    function() changed = ns.Fonts.refresh() end)
  h.eq(changed, true)
  h.eq(ns.Fonts.names == list, true, "same table")
  h.eq(list[#list - 1], "2002")
  h.eq(list[#list], "Extra")
  h.eq(ns.Fonts.files.Extra, "x.ttf")
  fakes.withGlobals({ GameFontNormal = obj, LibStub = fakes.libstub({ ["LibSharedMedia-3.0"] = lsm }) },
    function() changed = ns.Fonts.refresh() end)
  h.eq(changed, false)
end)

h.test("fonts: apply sets font and shadow", function()
  local ns = load()
  local T, F = ns.Theme, ns.Fonts
  local fs = fakes.frame()
  F.apply(fs, F.style(T.skins.modern, nil, "None", true), 12)
  h.eq(fs._font, { INTER, 12, "" })
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 1 })
  F.apply(fs, F.style(T.skins.modern), 10)
  h.eq(fs._font, { INTER, 10, "OUTLINE" })
  h.eq(fs._shadow, { 0, 0, 0, 0, 0, 0 })
  F.apply(fs, nil, 9)
  h.eq(fs._font, { "Fonts\\FRIZQT__.TTF", 9, "OUTLINE" })
end)

h.test("fonts: apply falls back when the client refuses the file", function()
  local ns = load()
  local T, F = ns.Theme, ns.Fonts
  local fs = fakes.frame()
  fs._refuse = { ["b.ttf"] = true }
  local style = F.style(T.skins.modern)
  style.file = "b.ttf"
  F.apply(fs, style, 11)
  h.eq(fs._font, { INTER, 11, "OUTLINE" })
end)

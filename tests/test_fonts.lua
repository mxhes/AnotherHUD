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
  h.eq(F.style(T.skins.modern), { file = INTER, fallback = INTER, numberFile = INTER, flags = "OUTLINE", shadow = false })
  h.eq(F.style(T.skins.forge).file, "Fonts\\FRIZQT__.TTF")
  h.eq(F.style(nil).file, "Fonts\\FRIZQT__.TTF")
  h.eq(F.style(T.skins.modern, "Skin font", "Thin", false).file, INTER)
end)

h.test("fonts: numbers in the skin's number font, else the picked font", function()
  local ns = load()
  local T, F = ns.Theme, ns.Fonts
  local b = F.style(T.skins.blizzard)
  h.eq(b.file, "Fonts\\FRIZQT__.TTF")
  h.eq(F.number(b).file, "Fonts\\ARIALN.TTF")
  h.eq(F.number(b).flags, b.flags)
  h.eq(b.file, "Fonts\\FRIZQT__.TTF") -- the style itself is not changed
  h.eq(F.number(F.style(T.skins.modern)).file, INTER)
  h.eq(F.number(F.style(T.skins.blizzard, "Inter")).file, INTER)
  h.eq(F.number(nil).file, "Fonts\\FRIZQT__.TTF")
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

-- Task 2: the three controls in every module with text.
local function controlKeys(spec, section)
  for _, s in ipairs(spec.settings) do
    if s.section == section then
      local out = {}
      for _, c in ipairs(s.controls) do out[#out + 1] = c.key end
      return out, s.controls
    end
  end
end

h.test("fonts: controls write the defaults and share the list", function()
  local ns = load()
  local d = {}
  local controls = ns.Fonts.controls(d)
  h.eq(d, { fontFace = "Skin font", fontOutline = "Thin", fontShadow = false })
  h.eq(controls[1].key, "fontFace")
  h.eq(controls[1].type, "dropdown")
  h.eq(controls[1].values == ns.Fonts.names, true, "the shared list")
  h.eq(controls[1].live, true)
  h.eq(controls[2].key, "fontOutline")
  h.eq(controls[2].values, { "None", "Thin", "Thick" })
  h.eq(controls[3].key, "fontShadow")
  h.eq(controls[3].type, "checkbox")
  for _, c in ipairs(controls) do h.eq(type(c.label) == "string" and type(c.tooltip) == "string", true) end
end)

h.test("fonts: unit frames, XP / Reputation and the minimap have the controls", function()
  local ns = h.load(h.toc())
  local keys = controlKeys(ns.Modules.get("target"), "Text")
  h.eq({ keys[#keys - 3], keys[#keys - 2], keys[#keys - 1], keys[#keys] },
    { "fontSize", "fontFace", "fontOutline", "fontShadow" })
  keys = controlKeys(ns.Modules.get("tracking"), "Text")
  h.eq({ keys[#keys - 2], keys[#keys - 1], keys[#keys] }, { "fontFace", "fontOutline", "fontShadow" })
  keys = controlKeys(ns.Modules.get("minimap"), "Look")
  h.eq({ keys[#keys - 2], keys[#keys - 1], keys[#keys] }, { "fontFace", "fontOutline", "fontShadow" })
  for _, id in ipairs({ "player", "target", "targettarget", "focus", "pet", "party", "boss", "tracking", "minimap" }) do
    local spec = ns.Modules.get(id)
    h.eq(spec.defaults.fontFace, "Skin font", id)
    h.eq(spec.defaults.fontOutline, "Thin", id)
    h.eq(spec.defaults.fontShadow, false, id)
  end
end)

h.test("fonts: a gone font reads as Skin font; a font found later is accepted", function()
  local ns = h.load(h.toc())
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.DB.profile().modules.target = { fontFace = "Gone Font" }
  h.eq(ns.Options.get("target", "fontFace"), "Skin font")
  h.eq(ns.Options.set("target", "fontFace", "Arial Narrow"), true)
  h.eq(ns.Options.get("target", "fontFace"), "Arial Narrow")
  h.eq(ns.Options.set("target", "fontFace", "Later Font"), false)
  ns.Fonts.names[#ns.Fonts.names + 1] = "Later Font"
  h.eq(ns.Options.set("target", "fontFace", "Later Font"), true)
end)

h.test("fonts: the Edit Mode Font list is live and scrolls", function()
  local ns = h.load(h.toc())
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  local types = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10 }
  local font, outline
  for _, s in ipairs(ns.EditMode.Panel.build(ns.Modules.get("target"), types)) do
    if s.name == "Font" then font = s end
    if s.name == "Outline" then outline = s end
  end
  h.eq(type(font.values), "function")
  h.eq(font.height, 300)
  h.eq(font.values()[1], { text = "Skin font", value = "Skin font" })
  ns.Fonts.names[#ns.Fonts.names + 1] = "Later Font"
  local list = font.values()
  h.eq(list[#list], { text = "Later Font", value = "Later Font" })
  h.eq(type(outline.values), "table")
end)

h.test("fonts: German texts fit 24 glyphs", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  for _, text in ipairs({ "Font", "Outline", "Text shadow", "Skin font", "None", "Thin", "Thick" }) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
    h.eq(ns.Options.glyphs(ns.L[text]) <= 24, true, ns.L[text])
  end
end)

h.test("fonts: fonts found at login re-apply the frames with text options and the bars", function()
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 10,
    health = 100, healthMax = 100, isPlayer = true } })
  local fontTable = {}
  local lsm = { HashTable = function() return fontTable end }
  local ok, err = pcall(fakes.withGlobals, { LibStub = fakes.libstub({ ["LibSharedMedia-3.0"] = lsm }),
    AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL, EditModeManagerFrame = fakes.NIL }, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    local applied = {}
    for _, spec in ipairs(ns.Modules.list()) do
      local orig = spec.apply
      spec.apply = function(sp, ...) applied[sp.id] = true; if orig then return orig(sp, ...) end end
    end
    local barKeys = {}
    local changed = ns.ActionBars.Style.changed
    ns.ActionBars.Style.changed = function(key) barKeys[#barKeys + 1] = key; return changed(key) end
    client.fire("PLAYER_LOGIN")
    h.eq(next(applied), nil, "nothing new, nothing re-applied")
    h.eq(barKeys, {}, "nothing new, bars untouched")
    fontTable.Later = "later.ttf"
    client.fire("PLAYER_LOGIN")
    h.eq(ns.Fonts.files.Later, "later.ttf")
    h.eq(applied.target, true)
    h.eq(applied.minimap, true)
    h.eq(applied.tooltip, nil, "no text options")
    h.eq(barKeys, { "fontFace" }, "the bars restyle with the new font list")
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end)

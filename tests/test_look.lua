local h = ...
local fakes = dofile("tests/fakes.lua")

local function load(skin)
  local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/LookRules.lua", "Core/Look.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.DB.profile().skin = skin or "classic" -- these tests check the leather look
  return ns
end

-- Options page values for Look (ns.UI.Settings.current), from `vals`.
local function page(ns, vals)
  ns.UI = { Settings = { current = function(key) return vals[key] end } }
end

h.test("edge width per border", function()
  local Look = load().Look
  h.eq(Look.edgeWidth("round"), 3)
  h.eq(Look.edgeWidth("bevel"), 5)
  h.eq(Look.edgeWidth("thin"), 2)
end)

h.test("edges shade panelBorder, goldLine on hover", function()
  local ns = load()
  local T, Look = ns.Theme, ns.Look
  local rects = T.edgeRects("bevel")
  local edges = Look.edges("bevel", false)
  h.eq(#edges, 5)
  for i, e in ipairs(edges) do
    h.eq(e.inset, rects[i].inset)
    h.eq(e.color, T.scaleColor(T.colors.panelBorder, rects[i].shade))
  end
  local hover = Look.edges("bevel", true)
  h.eq(hover[2].color, T.scaleColor(T.colors.goldLine, rects[2].shade))
  local round = Look.edges("round", false)
  h.eq(#round, 3)
  h.eq(round[1].color, T.scaleColor(T.colors.panelBorder, 0.35))
end)

h.test("shading follows the skin unless the bar picks one", function()
  local ns = load()
  h.eq(ns.Look.shading("Skin", ns.Theme.skins.forge), "raised")
  h.eq(ns.Look.shading("Flat", ns.Theme.skins.forge), "flat")
  h.eq(ns.Look.shading(nil, ns.Theme.skins.classic), "bronze")
end)

h.test("icon tint: range, then mana, then unusable", function()
  local Look = load().Look
  h.eq(Look.iconTint(false, true, false), { 0.8, 0.1, 0.1 })
  h.eq(Look.iconTint(true, false, true), { 0.5, 0.5, 1 })
  h.eq(Look.iconTint(true, false, false), { 0.55, 0.55, 0.55, desaturate = true })
  h.eq(Look.iconTint(true, true, false), { 1, 1, 1 })
  h.eq(Look.iconTint(nil, true, false), nil)
  h.eq(Look.iconTint(true, nil, false), nil)
end)

h.test("font sizes scale from the hotkey size", function()
  local Look = load().Look
  h.eq(Look.fontSizes(10), { hotkey = 10, count = 12, macro = 9, cooldown = 15 })
  h.eq(Look.fontSizes(nil).hotkey, 10)
end)

h.test("skin comes from the profile by label or id, Graphite when unknown", function()
  h.eq(load("Classic").Look.skin().id, "classic")
  h.eq(load("classic").Look.skin().id, "classic")
  h.eq(load("Slate").Look.wantedId(), "slate")
  h.eq(load("gilded").Look.skin().id, "graphite") -- removed skin
  h.eq(load("nope").Look.skin().id, "graphite")
  local ns = load()
  ns.DB.profile().skin = nil
  h.eq(ns.Look.skin().id, "graphite")
  local b = load("Blizzard").Look.skin()
  h.eq(b.native, true)
  h.eq(b.border, "native")
end)

h.test("skin comes from the options page when it is loaded", function()
  local ns = load("classic")
  page(ns, { skin = "Forge" })
  h.eq(ns.Look.wantedId(), "forge")
  h.eq(ns.Look.skin().id, "forge")
end)

h.test("skin is cached until refresh", function()
  local ns = load("classic")
  h.eq(ns.Look.skin().id, "classic")
  ns.DB.profile().skin = "modern" -- e.g. a unit frame's own Skin setting
  h.eq(ns.Look.skin().id, "classic")
  ns.Look.refresh()
  h.eq(ns.Look.skin().id, "modern")
end)

h.test("pin wins over the cached skin", function()
  local ns = load("modern")
  h.eq(ns.Look.skin().id, "modern")
  ns.Look.pin("classic")
  h.eq(ns.Look.skin().id, "classic")
  ns.Look.pin(nil)
  h.eq(ns.Look.skin().id, "modern")
end)

h.test("setFont: skin font, thin outline, Blizzard's shadow left alone", function()
  local ns = load("modern")
  local fs = fakes.frame()
  ns.Look.setFont(fs, 12)
  h.eq(fs._font, { ns.Theme.fontFiles.inter, 12, "OUTLINE" })
  h.eq(fs._shadow, nil)
end)

h.test("setFont: page font options", function()
  local ns = load("classic")
  page(ns, { skin = "Classic", fontFace = "Inter", fontOutline = "Thick", fontShadow = true })
  local fs = fakes.frame()
  ns.Look.setFont(fs, 10)
  h.eq(fs._font, { ns.Theme.fontFiles.inter, 10, "THICKOUTLINE" })
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 1 })
  h.eq(ns.Look.font(), ns.Theme.fontFiles.inter)
end)

h.test("setFont: Text shadow off again takes our shadow away", function()
  local ns = load("classic")
  local vals = { skin = "classic", fontFace = "Inter", fontShadow = true }
  page(ns, vals)
  ns.Look.refresh()
  local fs = fakes.frame()
  ns.Look.setFont(fs, 10)
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 1 })
  vals.fontShadow = false
  ns.Look.refreshFonts()
  ns.Look.setFont(fs, 10)
  h.eq({ fs:GetShadowOffset() }, { 0, 0 })
  h.eq({ fs:GetShadowColor() }, { 0, 0, 0, 0 })
end)

h.test("setFont: Text shadow off again gives back Blizzard's own shadow", function()
  local ns = load("classic")
  local vals = { skin = "classic", fontFace = "Inter", fontShadow = false }
  page(ns, vals)
  ns.Look.refresh()
  local fs = fakes.frame()
  fs._shadow = { 1, -1, 0, 0, 0, 0.5 } -- the hotkey's own
  ns.Look.setFont(fs, 10)
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 0.5 }, "off: left alone")
  vals.fontShadow = true
  ns.Look.refreshFonts()
  ns.Look.setFont(fs, 10)
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 1 })
  vals.fontShadow = false
  ns.Look.refreshFonts()
  ns.Look.setFont(fs, 10)
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 0.5 }, "off again: Blizzard's back")
end)

h.test("setFont: a refused file falls back to the skin font", function()
  local ns = load("classic")
  page(ns, { skin = "classic", fontFace = "Inter" })
  local fs = fakes.frame()
  fs._refuse = { [ns.Theme.fontFiles.inter] = true }
  ns.Look.setFont(fs, 10)
  h.eq(fs._font, { ns.Theme.fontFiles.game, 10, "OUTLINE" })
end)

h.test("setFont: a flags override, also through the fallback", function()
  local ns = load("classic")
  page(ns, { skin = "classic", fontFace = "Inter", fontShadow = true })
  local fs = fakes.frame()
  ns.Look.setFont(fs, 9, "")
  h.eq(fs._font, { ns.Theme.fontFiles.inter, 9, "" })
  h.eq(fs._shadow, { 1, -1, 0, 0, 0, 1 })
  local refused = fakes.frame()
  refused._refuse = { [ns.Theme.fontFiles.inter] = true }
  ns.Look.setFont(refused, 9, "")
  h.eq(refused._font, { ns.Theme.fontFiles.game, 9, "" })
end)

h.test("fontKey: Text shadow makes a new key", function()
  local ns = load("classic")
  page(ns, { skin = "classic", fontFace = "Inter", fontShadow = false })
  ns.Look.refresh()
  local off = ns.Look.fontKey()
  page(ns, { skin = "classic", fontFace = "Inter", fontShadow = true })
  ns.Look.refresh()
  h.eq(ns.Look.fontKey() ~= off, true)
end)

h.test("fontKey: one per skin, file and flags", function()
  local ns = load("classic")
  local a = ns.Look.fontKey()
  h.eq(type(a), "string")
  h.eq(ns.Look.fontKey(), a)
  page(ns, { skin = "classic", fontOutline = "Thick" })
  ns.Look.refresh()
  h.eq(ns.Look.fontKey() ~= a, true)
  page(ns, { skin = "modern", fontOutline = "Thin" })
  ns.Look.refresh()
  h.eq(ns.Look.fontKey() ~= a, true)
end)

h.test("plain drops secret values", function()
  local ns = load()
  local s = fakes.secret(1)
  fakes.withGlobals({ issecretvalue = fakes.isSecret }, function()
    h.eq(ns.Util.plain(s), nil)
    h.eq(ns.Util.plain(false), false)
  end)
  fakes.withGlobals({ issecretvalue = fakes.NIL }, function()
    h.eq(ns.Util.plain(true), true)
  end)
end)

h.test("framed only at own padding and padding 0", function()
  local Look = load().Look
  h.eq(Look.framed(true, 0), true)
  h.eq(Look.framed(true, 2), false)
  h.eq(Look.framed(false, 0), false)
end)

h.test("Modern: edge width 1, backdrop edge, palette and font of the profile", function()
  local ns = load()
  local T, Look = ns.Theme, ns.Look
  h.eq(Look.edgeWidth("rounded"), 1)
  h.eq(Look.edges("rounded", false), {})
  h.eq(Look.colors(), T.colors)
  h.eq(Look.font(), T.fontFiles.game)
  ns.DB.profile().skin = "modern"
  Look.refresh()
  h.eq(Look.colors(), T.palettes.polaris)
  h.eq(Look.font(), T.fontFiles.inter)
end)

h.test("hover edges light in buttonEdgeHover of the skin", function()
  local ns = load()
  local T, Look = ns.Theme, ns.Look
  ns.DB.profile().skin = "slate"
  h.eq(Look.edges("thin", true)[2].color, T.scaleColor(T.colors.buttonEdgeHover, 1))
end)

h.test("native skin: no frame, no edge", function()
  local ns = load()
  ns.DB.profile().skin = "blizzard"
  h.eq(ns.Look.native(), true)
  h.eq(ns.Look.edgeWidth("native"), 0)
  h.eq(ns.Look.framed(true, 0), false)
  ns.DB.profile().skin = "classic"
  ns.Look.refresh()
  h.eq(ns.Look.native(), false)
  h.eq(ns.Look.framed(true, 0), true)
end)

h.test("the bars' skin follows the global look rows", function()
  local ns = load("modern")
  h.eq(ns.Look.skin().border, "rounded")
  ns.DB.profile().look = { border = "Thin", background = "Flat dark", opacity = 50 }
  local s = ns.Look.skin()
  h.eq(s.border, "thin")
  h.eq(s.fillAlpha, 0.5)
  h.eq(ns.Look.colors().panelTint[1], 0.063)
  h.eq(ns.Look.edgeWidth(s.border), #ns.Theme.edgeRects("thin"))
  ns.DB.profile().look = { border = "None" }
  h.eq(ns.Look.edgeWidth(ns.Look.skin().border), 0)
  ns.DB.profile().look = nil
  h.eq(ns.Look.skin().border, "rounded")
end)

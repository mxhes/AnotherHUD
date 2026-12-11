local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/Theme.lua" })
end

h.test("theme has six skins, Graphite first, no Gilded", function()
  local Theme = load().Theme
  for _, id in ipairs({ "modern", "classic", "forge", "slate", "blizzard" }) do
    h.eq(type(Theme.skins[id]), "table", id)
    h.eq(Theme.skins[id].id, id)
  end
  h.eq(Theme.skins.gilded, nil)
  h.eq(Theme.skinOrder, { "graphite", "modern", "classic", "forge", "slate", "blizzard" })
  h.eq(Theme.skinChoices, { "Graphite", "Modern", "Classic", "Forge", "Slate", "Blizzard" })
  for i, id in ipairs(Theme.skinOrder) do h.eq(Theme.skins[id].label, Theme.skinChoices[i]) end
  h.eq(Theme.skins.modern.border, "rounded")
  h.eq(Theme.skins.modern.lines, "plain")
  h.eq(Theme.skins.modern.buttons, "flat")
  h.eq(Theme.edgeStuds, nil)
  h.eq(#Theme.edgeRects("gilded"), 0)
end)

h.test("colorsOf: Polaris for Modern, leather otherwise", function()
  local Theme = load().Theme
  local p = Theme.colorsOf(Theme.skins.modern)
  h.eq(Theme.colorToHex(p.panelTint), "1c2234")
  h.eq(Theme.colorToHex(p.panelBorder), "3a4566")
  h.eq(Theme.colorToHex(p.gold), "e6ba66")
  h.eq(Theme.colorToHex(p.goldLine), "5f6f99")
  h.eq(Theme.colorToHex(p.buttonEdgeHover), "80d1ff")
  h.eq(Theme.colorToHex(p.tipLabel), "ccbd9e")
  h.eq(rawequal(Theme.colorsOf(Theme.skins.classic), Theme.colors), true)
  h.eq(rawequal(Theme.colorsOf(nil), Theme.colors), true)
  h.eq(rawequal(Theme.colorsOf({ palette = "nope" }), Theme.colors), true)
  for k in pairs(Theme.colors) do h.eq(type(p[k]), "table", k) end
end)

h.test("Blizzard skin: approved palette, game art, number font, bar texture", function()
  local Theme = load().Theme
  local s = Theme.skins.blizzard
  local p = Theme.colorsOf(s)
  h.eq(Theme.colorToHex(p.panelTint), "1a1612")
  h.eq(Theme.colorToHex(p.panelBorder), "8c6b3e")
  h.eq(Theme.colorToHex(p.goldLine), "c9a24a")
  h.eq(Theme.colorToHex(p.gold), "e6c35c")
  h.eq(Theme.colorToHex(p.buttonEdgeHover), "ffd100")
  h.eq(type(p.panelArtTint), "table")
  for k in pairs(Theme.colors) do h.eq(type(p[k]), "table", k) end
  h.eq(Theme.fontOf(s), "Fonts\\FRIZQT__.TTF")
  h.eq(Theme.numberFontOf(s), "Fonts\\ARIALN.TTF")
  h.eq(Theme.numberFontOf(Theme.skins.modern), Theme.fontOf(Theme.skins.modern))
  h.eq(Theme.ringArtOf(s), Theme.ringArts.button)
  h.eq(Theme.ringArtOf(s, "map"), Theme.ringArts.map)
  h.eq(Theme.ringArtOf(Theme.skins.modern), nil)
  h.eq(Theme.ringArtOf(nil, "map"), nil)
  h.eq(Theme.barTextures[s.barTexture].file, "Interface\\TargetingFrame\\UI-StatusBar")
  h.eq(Theme.barTextureChoices, { "Smooth", "Flat", "Gloss", "Blizzard" })
  for _, name in ipairs(Theme.barTextureChoices) do h.eq(type(Theme.barTextures[name]), "table", name) end
  h.eq(Theme.backdropSpec("round", s).bgFile, Theme.textures.rock)
  h.eq(Theme.backdropSpec("round", Theme.skins.classic).bgFile, Theme.textures.parchment)
  for _, k in ipairs({ "mail", "queue", "tracking", "container", "calendar" }) do
    h.eq(type(Theme.gameIcons[k]), "string", k)
  end
  for _, r in ipairs({ "TANK", "HEALER", "DAMAGER" }) do h.eq(#Theme.roleCoords[r], 4, r) end
end)

h.test("Blizzard texts read on the Blizzard panel", function()
  local Theme = load().Theme
  local c = Theme.colorsOf(Theme.skins.blizzard)
  local p = c.panelTint
  for _, k in ipairs({ "ink", "gold", "hint" }) do
    h.eq(Theme.contrast(c[k][1], c[k][2], c[k][3], p[1], p[2], p[3]) >= 4.5, true, k)
  end
end)

h.test("setColor changes leather only", function()
  local Theme = load().Theme
  Theme.setColor("panelTint", "ff0000")
  h.eq(Theme.colorToHex(Theme.colors.panelTint), "ff0000")
  h.eq(Theme.colorToHex(Theme.colorsOf(Theme.skins.modern).panelTint), "1c2234")
end)

h.test("fontOf and ringShades", function()
  local Theme = load().Theme
  h.eq(Theme.fontOf(Theme.skins.modern), "Interface\\AddOns\\AnotherHUD\\Media\\Fonts\\Inter-Regular.ttf")
  h.eq(Theme.fontOf(Theme.skins.forge), "Fonts\\FRIZQT__.TTF")
  h.eq(Theme.fontOf(nil), "Fonts\\FRIZQT__.TTF")
  h.eq(Theme.ringShades(Theme.skins.modern), { 1, 1 })
  h.eq(Theme.ringShades(Theme.skins.classic), Theme.ringRoundShades)
  h.eq(Theme.ringShades(Theme.skins.slate), { 0.2, 1 })
  h.eq(Theme.ringShades(nil), Theme.ringRoundShades)
end)

h.test("rounded border: Ledger's strip, one line wide", function()
  local Theme = load().Theme
  local b = Theme.backdropSpec("rounded")
  h.eq(b.edgeFile, Theme.textures.skinRounded)
  h.eq(b.edgeSize, 8)
  h.eq(b.insets.left, 1)
  h.eq(#Theme.edgeRects("rounded"), 0)
end)

h.test("Polaris texts read on the Polaris panel", function()
  local Theme = load().Theme
  local c = Theme.colorsOf(Theme.skins.modern)
  local p = c.panelTint
  for _, k in ipairs({ "ink", "gold", "hint" }) do
    h.eq(Theme.contrast(c[k][1], c[k][2], c[k][3], p[1], p[2], p[3]) >= 4.5, true, k)
  end
end)

h.test("Modern media files exist", function()
  for _, path in ipairs({ "Media/Skins/Rounded.tga", "Media/Fonts/Inter-Regular.ttf",
    "Media/Fonts/Inter-SemiBold.ttf", "Media/Fonts/Inter-LICENSE.txt" }) do
    local f = io.open("AnotherHUD/" .. path, "rb")
    h.eq(f ~= nil, true, path)
    if f then f:close() end
  end
end)

h.test("every skin picks valid parts", function()
  local Theme = load().Theme
  for id, skin in pairs(Theme.skins) do
    for part, list in pairs(Theme.skinParts) do
      local found = false
      for _, v in ipairs(list) do if v == skin[part] then found = true end end
      h.eq(found, true, id .. "." .. part)
    end
  end
end)

h.test("no Gilded textures", function()
  local Theme = load().Theme
  h.eq(Theme.textures.skinStud, nil)
  h.eq(Theme.textures.skinDotted, nil)
end)

h.test("setStyle accepts known values only", function()
  local Theme = load().Theme
  h.eq(Theme.setStyle("border", "bevel"), true)
  h.eq(Theme.style.border, "bevel")
  h.eq(Theme.setStyle("border", "nope"), false)
  h.eq(Theme.setStyle("unknown", "x"), false)
  h.eq(Theme.style.border, "bevel")
end)

h.test("color helpers round-trip", function()
  local Theme = load().Theme
  local r, g, b = Theme.hexToRGB("#ff8000")
  h.near(r, 1)
  h.near(b, 0)
  h.eq(Theme.colorToHex({ r, g, b }), "ff8000")
  h.eq(Theme.hexToRGB("zz"), nil)
  h.eq(Theme.scaleColor({ 0.5, 0.5, 0.5, 0.3 }, 3)[1], 1)
end)

h.test("body text is readable on the panel", function()
  local Theme = load().Theme
  local c, p = Theme.colors.ink, Theme.colors.panelTint
  h.eq(Theme.contrast(c[1], c[2], c[3], p[1], p[2], p[3]) >= 7, true)
end)

h.test("snap distance lives in Theme.sizes", function()
  local Theme = load().Theme
  h.eq(Theme.sizes.snapDistance, 8)
  h.eq(Theme.sizes.gridSnapDistance, nil)
end)

h.test("bar color tint", function()
  local Theme = load().Theme
  local r, g, b = Theme.barColor({ 0.4, 0.8, 0.2 }, "Smooth")
  h.near(r, 0.5)
  h.near(g, 1)
  h.near(b, 0.25)
  r, g, b = Theme.barColor({ 0.4, 0.8, 0.2 }, "Flat")
  h.near(r, 0.4)
  h.near(g, 0.8)
  h.near(b, 0.2)
  r, g, b = Theme.barColor({ 0.4, 0.8, 0.2 }, "Nope")
  h.near(r, 0.5)
  h.near(g, 1)
  h.near(b, 0.25)
end)

h.test("every bar texture has a file and a tint", function()
  local Theme = load().Theme
  for _, name in ipairs({ "Smooth", "Flat", "Gloss" }) do
    local t = Theme.barTextures[name]
    h.eq(type(t), "table", name)
    h.eq(type(t.file), "string", name)
    h.eq(type(t.tint), "number", name)
  end
  h.eq(Theme.barTextures.Flat.file, "Interface\\Buttons\\WHITE8X8")
  h.near(Theme.barTextures.Smooth.tint, 1.25)
  h.near(Theme.barTextures.Gloss.tint, 1.45)
  for _, name in ipairs({ "disc", "spark", "shield" }) do
    h.eq(type(Theme.textures[name]), "string", name)
  end
  h.eq(Theme.sizes.unit.badge, 18)
  h.eq(Theme.sizes.unit.interruptHold, 0.6)
end)

h.test("unit art files exist on disk", function()
  for _, name in ipairs({ "Disc", "BarSmooth", "BarGloss", "Spark", "Shield" }) do
    local f = io.open("AnotherHUD/Media/Units/" .. name .. ".tga", "rb")
    h.eq(f ~= nil, true, name)
    if f then f:close() end
  end
end)

h.test("group textures exist", function()
  local T = load().Theme
  local paths = { T.textures.role.TANK, T.textures.role.HEALER, T.textures.role.DAMAGER,
    T.textures.crown, T.textures.glow }
  h.eq(#paths, 5)
  for _, p in ipairs(paths) do
    local name = p:match("Media\\Units\\([%w_]+)$")
    h.eq(name ~= nil, true, p)
    local f = name and io.open("AnotherHUD/Media/Units/" .. name .. ".tga", "rb")
    h.eq(f ~= nil, true, p)
    if f then f:close() end
  end
  h.eq(T.sizes.unit.glowSlice, 12)
end)

h.test("unit art headers are 32-bit uncompressed TGA of the right size", function()
  local sizes = { Disc = { 256, 256 }, BarSmooth = { 4, 64 }, BarGloss = { 4, 64 },
    Spark = { 16, 64 }, Shield = { 32, 32 } }
  for name, wh in pairs(sizes) do
    local f = io.open("AnotherHUD/Media/Units/" .. name .. ".tga", "rb")
    h.eq(f ~= nil, true, name)
    if f then
      local hd = f:read(18)
      f:close()
      local b = { hd:byte(1, 18) }
      h.eq(b[3], 2, name .. " type")
      h.eq(b[17], 32, name .. " bpp")
      h.eq(b[13] + b[14] * 256, wh[1], name .. " width")
      h.eq(b[15] + b[16] * 256, wh[2], name .. " height")
    end
  end
end)

h.test("pipOffsets splits a width into equal parts", function()
  local Theme = load().Theme
  h.eq(Theme.pipOffsets(100, 4), { 25, 50, 75 })
  h.eq(#Theme.pipOffsets(492, 20), 19)
  h.eq(Theme.pipOffsets(100, nil), {})
  h.eq(Theme.pipOffsets(100, 1), {})
end)

h.test("bar parts: textures, wedge, atlas, button, rings", function()
  local Theme = load().Theme
  h.eq(Theme.textures.halo, "Interface\\AddOns\\AnotherHUD\\Media\\Glow\\Halo")
  h.eq(Theme.textures.ringBand, "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Band")
  h.eq(Theme.textures.ringLine, "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Line")
  h.eq(Theme.textures.unknownIcon, 134400)
  h.eq(Theme.textures.glow, "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Glow") -- unit frames' own, unchanged
  h.eq(Theme.ringWedge(5), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge5")
  h.eq(Theme.ringWedge(nil), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge1")
  h.eq(Theme.ringWedge(0), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge1")
  h.eq(Theme.ringWedge(13), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge12")
  h.eq(Theme.ringWedge(2.7), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge2")
  h.eq(Theme.atlas.procLoop, "UI-HUD-ActionBar-Proc-Loop-Flipbook")
  h.eq(Theme.button.glow.slice, 24)
  h.eq(Theme.button.procFlipbook.frames, 30)
  h.eq(Theme.rings.maxSlots, 12)
  h.eq(Theme.rings.tapTime, 0.25)
end)

h.test("bar media files exist", function()
  local files = { "Media/Glow/Halo.tga", "Media/Rings/Band.tga", "Media/Rings/Line.tga" }
  for i = 1, 12 do files[#files + 1] = "Media/Rings/Wedge" .. i .. ".tga" end
  for _, path in ipairs(files) do
    local f = io.open("AnotherHUD/" .. path, "rb")
    h.eq(f ~= nil, true, path)
    if f then f:close() end
  end
end)

h.test("every palette has glow and hoverFill", function()
  local Theme = load().Theme
  for name, p in pairs(Theme.palettes) do
    h.eq(type(p.glow), "table", name .. ".glow")
    h.eq(type(p.hoverFill), "table", name .. ".hoverFill")
  end
  h.eq(Theme.colors.glow, { 1.00, 0.82, 0.20, 1 })
  h.eq(Theme.colors.hoverFill, { 1, 0.90, 0.59, 0.16 })
  h.eq(Theme.palettes.polaris.hoverFill[4], 0.16)
end)

h.test("blizzardBars: bronze button edge, 0.92 panel; unit Blizzard palette unchanged", function()
  local Theme = load().Theme
  local r, g, b = Theme.hexToRGB("8c6b3e")
  local bars, units = Theme.palettes.blizzardBars, Theme.palettes.blizzard
  h.eq({ bars.buttonEdge[1], bars.buttonEdge[2], bars.buttonEdge[3] }, { r, g, b })
  h.eq(bars.panelTint[4], 0.92)
  r, g, b = Theme.hexToRGB("c9a24a")
  h.eq({ units.buttonEdge[1], units.buttonEdge[2], units.buttonEdge[3] }, { r, g, b })
  h.eq(units.panelTint[4], 1)
  h.eq(bars.gold, units.gold)
  h.eq(bars ~= units, true)
end)

h.test("barSkin: Blizzard native for the bars, others as the unit skins", function()
  local Theme = load().Theme
  local bz = Theme.barSkin("blizzard")
  h.eq(bz.native, true)
  h.eq(bz.border, "native")
  h.eq(bz.buttons, "flat")
  h.eq(bz.lines, "plain")
  h.eq(bz.ringShades, { 0.35, 1, 1 })
  h.eq(bz.palette, "blizzardBars")
  h.eq(bz.label, "Blizzard")
  h.eq(Theme.skins.blizzard.border, "round")
  h.eq(Theme.skins.blizzard.native, nil)
  bz.border = "changed"
  h.eq(Theme.skins.blizzard.border, "round")
  h.eq(Theme.barSkin("blizzard").border, "native")
  for _, id in ipairs({ "modern", "classic", "forge", "slate" }) do
    local s = Theme.barSkin(id)
    for k, v in pairs(Theme.skins[id]) do h.eq(s[k], v, id .. "." .. k) end
  end
  h.eq(Theme.barSkin("gilded"), nil)
  h.eq(Theme.barSkin(nil), nil)
end)

h.test("barSkin: the bars' Blizzard skin has none of the unit frames' game art", function()
  local Theme = load().Theme
  local bz = Theme.barSkin("blizzard")
  for _, k in ipairs({ "panelArt", "ringArt", "numberFont", "gameIcons", "castSpark", "barTexture", "xpPips" }) do
    h.eq(bz[k], nil, k)
    h.eq(Theme.skins.blizzard[k] ~= nil, true, "unit skin keeps " .. k)
  end
  h.eq(Theme.numberFontOf(bz), Theme.fontFiles.game)
  h.eq(Theme.ringArtOf(bz), nil)
end)

h.test("optionsLook: Blizzard skin gets the Blizzard window, every other skin the Modern one", function()
  local Theme = load().Theme
  local b = Theme.optionsLook("Blizzard")
  h.eq({ b.id, Theme.colorToHex(b.colors.panel), Theme.colorToHex(b.colors.accent), b.border }, { "blizzard", "1b1510", "ffd100", "round" })
  for _, skin in ipairs({ "Modern", "Slate", "Classic", "Forge", "nonsense" }) do
    local m = Theme.optionsLook(skin)
    h.eq({ m.id, Theme.colorToHex(m.colors.panel), Theme.colorToHex(m.colors.accent), m.border }, { "modern", "1c2234", "80d1ff", "rounded" }, skin)
  end
  h.eq(Theme.optionsLook(nil).id, "modern")
  h.eq({ Theme.options.width, Theme.options.height, Theme.options.nav }, { 660, 420, 128 })
end)

h.test("colorsOf: a fill colour or alpha gives a derived palette, cached; plain skins keep theirs", function()
  local Theme = load().Theme
  local modern = Theme.skins.modern
  h.eq(rawequal(Theme.colorsOf(modern), Theme.palettes.polaris), true)
  local flat = { palette = "polaris", fillColor = { 0.1, 0.2, 0.3 } }
  local p = Theme.colorsOf(flat)
  h.eq({ p.panelTint[1], p.panelTint[2], p.panelTint[3] }, { 0.1, 0.2, 0.3 })
  h.eq(p.panelTint[4], Theme.palettes.polaris.panelTint[4])
  h.eq(p.goldLine, Theme.palettes.polaris.goldLine)
  h.eq(rawequal(Theme.colorsOf(flat), p), true)
  h.eq(Theme.palettes.polaris.panelTint[1] ~= 0.1, true)
  local half = Theme.colorsOf({ palette = "blizzard", fillAlpha = 0.5 })
  h.eq(half.panelTint[4], Theme.palettes.blizzard.panelTint[4] * 0.5)
  h.eq(half.panelArtTint[4], Theme.palettes.blizzard.panelArtTint[4] * 0.5)
  h.eq(Theme.palettes.blizzard.panelTint[4] ~= half.panelTint[4], true)
end)

h.test("ringShades: a skin whose border has no lines (None) keeps a 1 px ring", function()
  local Theme = load().Theme
  h.eq(Theme.ringShades({ border = "none" }), { 1 })
  h.eq(#Theme.ringShades({ border = "bevel" }) > 1, true)
end)

h.test("skinPreview: the real skin, palette and bar texture; unknown falls back to Modern", function()
  local Theme = load().Theme
  local b = Theme.skinPreview("Blizzard")
  h.eq(b.skin.id, "blizzard")
  h.eq(b.texture.file, Theme.barTextures.Blizzard.file)
  h.eq(b.round, true)
  h.eq(Theme.skinPreview("Modern").round, false)
  h.eq(Theme.skinPreview("Slate").texture, Theme.barTextures.Smooth)
  h.eq(Theme.skinPreview(nil).skin.id, "graphite")
  h.eq(Theme.skinPreview("Foo").skin.id, "graphite")
  for _, label in ipairs(Theme.skinChoices) do
    local c = Theme.skinPreview(label).colors
    h.eq(#c.panelTint >= 3, true, label)
    h.eq(type(c.panelBorder), "table", label)
  end
  h.eq(Theme.setup.preview.height > 0, true)
end)

h.test("Graphite: Ledger's charcoal and gold, Modern's shape, its own options look", function()
  local Theme = load().Theme
  local g = Theme.skins.graphite
  h.eq(g.border, "rounded")
  h.eq(g.palette, "graphite")
  h.eq(Theme.colorToHex(Theme.colorsOf(g).panelTint), "17181b")
  h.eq(Theme.colorToHex(Theme.colorsOf(g).gold), "f2b632")
  h.eq(Theme.optionsLook("Graphite").id, "graphite")
  h.eq(Theme.optionsLook("Modern").id, "modern")
end)

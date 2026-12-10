local h = ...

-- Look overrides (Core/LookRules.lua): frame pick > global row > skin.
local function load(look)
  local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/DB.lua", "Core/LookRules.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.db.setup.done = true
  if look then ns.DB.profile().look = look end
  return ns
end

h.test("choice lists and defaults", function()
  local R = load().LookRules
  h.eq(R.textures, { "Follow skin", "Smooth", "Flat", "Gloss", "Blizzard" })
  h.eq(R.borders, { "Follow skin", "Rounded", "Round", "Bevel", "Thin", "None" })
  h.eq(R.backgrounds, { "Follow skin", "Flat dark", "Stone", "None" })
  h.eq(R.OPACITY, { min = 10, max = 100, step = 5 })
  h.eq(R.defaults(), { barTexture = "Follow skin", border = "Follow skin", background = "Follow skin", opacity = 100 })
end)

h.test("nothing overridden: the skin itself comes back", function()
  local ns = load()
  local skin = ns.Theme.skins.modern
  h.eq(rawequal(ns.LookRules.resolve(skin, nil), skin), true)
  h.eq(rawequal(ns.LookRules.resolve(skin, { border = "Follow look", opacity = 100 }), skin), true)
  h.eq(ns.LookRules.resolve(nil, nil), nil)
end)

h.test("a global border overrides the skin's and leaves the original alone", function()
  local ns = load({ border = "Bevel" })
  local skin = ns.Theme.skins.modern
  local r = ns.LookRules.resolve(skin, nil)
  h.eq(r.border, "bevel")
  h.eq(r.palette, skin.palette)
  h.eq(r.font, skin.font)
  h.eq(skin.border, "rounded")
end)

h.test("a frame's pick beats the global row; Follow look falls to it", function()
  local ns = load({ border = "Bevel" })
  local skin = ns.Theme.skins.modern
  h.eq(ns.LookRules.resolve(skin, { border = "Thin" }).border, "thin")
  h.eq(ns.LookRules.resolve(skin, { border = "Follow look" }).border, "bevel")
  h.eq(ns.LookRules.resolve(skin, { border = "None" }).border, "none")
end)

h.test("backgrounds: Flat dark, Stone, None", function()
  local ns = load({ background = "Flat dark" })
  local skin = ns.Theme.skins.modern
  local r = ns.LookRules.resolve(skin, nil)
  h.eq(r.fillColor, { 0.063, 0.071, 0.086 })
  h.eq(r.panelArt, false)
  r = ns.LookRules.resolve(skin, { background = "Stone" })
  h.eq(r.panelArt, ns.Theme.textures.rock)
  h.eq(r.fillColor, nil)
  h.eq(ns.Theme.colorsOf(r).panelArtTint[4], 0.94)
  r = ns.LookRules.resolve(skin, { background = "None" })
  h.eq({ r.fillAlpha, r.panelArt }, { 0, false })
end)

h.test("opacity: global scales the fill, a frame's 100 follows, its 70 wins", function()
  local ns = load({ opacity = 50 })
  local skin = ns.Theme.skins.modern
  h.eq(ns.LookRules.resolve(skin, nil).fillAlpha, 0.5)
  h.eq(ns.LookRules.resolve(skin, { opacity = 100 }).fillAlpha, 0.5)
  h.eq(ns.LookRules.resolve(skin, { opacity = 70 }).fillAlpha, 0.7)
  local none = load({ background = "None", opacity = 50 })
  h.eq(none.LookRules.resolve(none.Theme.skins.modern, nil).fillAlpha, 0)
end)

h.test("the same inputs give the same table", function()
  local ns = load({ border = "Thin", opacity = 60 })
  local skin = ns.Theme.skins.classic
  local a = ns.LookRules.resolve(skin, { background = "Stone" })
  local b = ns.LookRules.resolve(skin, { background = "Stone" })
  h.eq(rawequal(a, b), true)
  h.eq(rawequal(a, ns.LookRules.resolve(skin, nil)), false)
end)

h.test("textureOf: frame, global, skin, Smooth", function()
  local ns = load({ barTexture = "Flat" })
  local R, skins = ns.LookRules, ns.Theme.skins
  h.eq(R.textureOf({ barTexture = "Gloss" }, skins.modern), "Gloss")
  h.eq(R.textureOf({ barTexture = "Follow look" }, skins.modern), "Flat")
  local plain = load()
  h.eq(plain.LookRules.textureOf({ barTexture = "Follow look" }, plain.Theme.skins.blizzard), "Blizzard")
  h.eq(plain.LookRules.textureOf(nil, plain.Theme.skins.modern), "Smooth")
  h.eq(plain.LookRules.textureOf({ barTexture = "Nonsense" }, plain.Theme.skins.modern), "Smooth")
end)

h.test("controls: four, with their defaults written into d", function()
  local R = load().LookRules
  local d = {}
  local c = R.controls(d)
  h.eq(d, { barTexture = "Follow look", border = "Follow look", background = "Follow look", opacity = 100 })
  h.eq({ c[1].key, c[2].key, c[3].key, c[4].key }, { "barTexture", "border", "background", "opacity" })
  h.eq(c[1].values[1], "Follow look")
  h.eq(c[2].values, { "Follow look", "Rounded", "Round", "Bevel", "Thin", "None" })
  h.eq({ c[4].type, c[4].min, c[4].max, c[4].step }, { "slider", 10, 100, 5 })
  for _, ctl in ipairs(c) do h.eq(#ctl.label <= 24, true, ctl.label) end
end)

h.test("no profile (before login): defaults, no error", function()
  local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/DB.lua", "Core/LookRules.lua" })
  h.eq(ns.LookRules.global(), ns.LookRules.defaults())
  local skin = ns.Theme.skins.modern
  h.eq(rawequal(ns.LookRules.resolve(skin, nil), skin), true)
end)

h.test("every frame with a Skin control has the look controls (the map without a bar texture)", function()
  local fakes = dofile("tests/fakes.lua")
  local client = fakes.client({})
  local ok, err = pcall(fakes.withGlobals, { AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL,
    EditModeManagerFrame = fakes.NIL }, function()
    local ns = h.load(h.toc())
    local function keysOf(id)
      local set = {}
      for _, section in ipairs(ns.Modules.get(id).settings or {}) do
        for _, c in ipairs(section.controls or {}) do set[c.key] = (set[c.key] or 0) + 1 end
      end
      return set
    end
    local n = 0
    for _, spec in ipairs(ns.Modules.list()) do
      local keys = keysOf(spec.id)
      if keys.skin and spec.group ~= "actionbars" then
        n = n + 1
        for _, k in ipairs({ "border", "background", "opacity" }) do h.eq(keys[k], 1, spec.id .. " " .. k) end
        if spec.id ~= "minimap" then h.eq(keys.barTexture, 1, spec.id .. " barTexture") end
        h.eq(spec.defaults.border, "Follow look", spec.id)
      end
    end
    h.eq(n >= 8, true)
  end)
  client.restore()
  if not ok then error(err, 0) end
end)

h.test("a native skin (Blizzard's action bars) keeps its own border", function()
  local ns = load({ border = "Bevel", barTexture = "Flat" })
  local native = ns.Theme.barSkin("blizzard")
  local r = ns.LookRules.resolve(native, nil)
  h.eq(r.border, "native")
  h.eq(r.barTexture, "Flat")
end)

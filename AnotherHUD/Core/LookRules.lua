local ADDON, ns = ...

-- Look overrides: Bar texture, Border, Background and Background opacity.
-- Precedence: a frame's own pick (Edit Mode) > the profile's global rows
-- (options window, `profile.look`) > the skin. `resolve` lays them over a
-- skin table; the two skin lookups every frame uses (Units.Base.skinOf and
-- Look.skin) call it, so the drawing code reads the result as any skin.
-- Pure but for global(), which reads the active profile.
local Rules = {}

Rules.FOLLOW_SKIN = "Follow skin" -- the global rows' first value
Rules.FOLLOW = "Follow look"      -- a frame's first value

Rules.textures = { "Follow skin", "Smooth", "Flat", "Gloss", "Blizzard" }
Rules.borders = { "Follow skin", "Rounded", "Round", "Bevel", "Thin", "None" }
Rules.backgrounds = { "Follow skin", "Flat dark", "Stone", "None" }
Rules.OPACITY = { min = 10, max = 100, step = 5 }

local BORDER_IDS = { Rounded = "rounded", Round = "round", Bevel = "bevel", Thin = "thin", None = "none" }
local FLAT_DARK = { 0.063, 0.071, 0.086 }

function Rules.defaults()
  return { barTexture = Rules.FOLLOW_SKIN, border = Rules.FOLLOW_SKIN, background = Rules.FOLLOW_SKIN, opacity = 100 }
end

-- The global rows of the active profile, defaults for what is not set (or
-- before a profile exists). Always a new table.
function Rules.global()
  local out = Rules.defaults()
  local profile
  if ns.db and ns.chardb and ns.DB and ns.DB.profile then profile = ns.DB.profile() end
  local look = type(profile) == "table" and profile.look
  if type(look) == "table" then
    for k in pairs(out) do
      if look[k] ~= nil then out[k] = look[k] end
    end
  end
  return out
end

local function followed(v)
  return v == nil or v == Rules.FOLLOW or v == Rules.FOLLOW_SKIN
end

-- The first of the frame's and the global value that is a pick, else nil.
local function pick(frameValue, globalValue)
  if not followed(frameValue) then return frameValue end
  if not followed(globalValue) then return globalValue end
  return nil
end

local function opacityOf(frameValue, globalValue)
  if ns.Util.isNumber(frameValue) and frameValue ~= 100 then return frameValue end
  if ns.Util.isNumber(globalValue) and globalValue ~= 100 then return globalValue end
  return nil
end

local cache = setmetatable({}, { __mode = "k" }) -- skin -> { key -> resolved skin }

-- The skin with the frame's and the global rows laid over it; the skin
-- itself when nothing overrides, else one cached table per combination.
-- `frame`: nil or { barTexture, border, background, opacity }.
function Rules.resolve(skin, frame)
  if type(skin) ~= "table" then return skin end
  local f, g = frame or {}, Rules.global()
  local border = BORDER_IDS[pick(f.border, g.border)]
  -- a native skin (Blizzard's action bar art) keeps its own edge
  if skin.border == "native" then border = nil end
  local texture = pick(f.barTexture, g.barTexture)
  if texture ~= nil and not ns.Theme.barTextures[texture] then texture = nil end
  local background = pick(f.background, g.background)
  if background ~= "Flat dark" and background ~= "Stone" and background ~= "None" then background = nil end
  local opacity = opacityOf(f.opacity, g.opacity)
  if not (border or texture or background or opacity) then return skin end
  local key = table.concat({ border or "", texture or "", background or "", opacity or "" }, "|")
  cache[skin] = cache[skin] or {}
  local hit = cache[skin][key]
  if hit then return hit end
  local out = {}
  for k, v in pairs(skin) do out[k] = v end
  if border then out.border = border end
  if texture then out.barTexture = texture end
  if background == "Flat dark" then
    out.fillColor, out.panelArt = { FLAT_DARK[1], FLAT_DARK[2], FLAT_DARK[3] }, false
  elseif background == "Stone" then
    -- fillAlpha 1 makes Theme.colorsOf derive a palette with a stone tint
    out.fillColor, out.panelArt, out.fillAlpha = nil, ns.Theme.textures.rock, 1
  elseif background == "None" then
    out.fillAlpha, out.panelArt = 0, false
  end
  if opacity then out.fillAlpha = (out.fillAlpha or 1) * opacity / 100 end
  cache[skin][key] = out
  return out
end

-- The bar texture name of a frame: its pick, the global row, the skin's own,
-- Smooth.
function Rules.textureOf(frame, skin)
  local f, g = frame or {}, Rules.global()
  local texture = pick(f.barTexture, g.barTexture)
  if texture ~= nil and ns.Theme.barTextures[texture] then return texture end
  if skin and skin.barTexture then return skin.barTexture end
  return "Smooth"
end

-- The four Edit Mode controls of a frame, with their defaults written into
-- `d` (Follow look; opacity 100 follows).
function Rules.controls(d)
  d.barTexture, d.border, d.background, d.opacity = Rules.FOLLOW, Rules.FOLLOW, Rules.FOLLOW, 100
  local function values(list)
    local out = { Rules.FOLLOW }
    for i = 2, #list do out[i] = list[i] end
    return out
  end
  return {
    { key = "barTexture", type = "dropdown", label = "Bar texture", values = values(Rules.textures),
      tooltip = "Look of the bar fill; Follow look takes the options window's Frame look." },
    { key = "border", type = "dropdown", label = "Border", values = values(Rules.borders),
      tooltip = "Edge of the frame; Follow look takes the options window's Frame look." },
    { key = "background", type = "dropdown", label = "Background", values = values(Rules.backgrounds),
      tooltip = "Fill behind the frame; Follow look takes the options window's Frame look." },
    { key = "opacity", type = "slider", label = "Background opacity", min = Rules.OPACITY.min,
      max = Rules.OPACITY.max, step = Rules.OPACITY.step,
      tooltip = "How solid the fill is; 100 follows the options window's Frame look." },
  }
end

ns.LookRules = Rules

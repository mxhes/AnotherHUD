local ADDON, ns = ...

-- Pure rules of the approved button look (docs/mockups/APPROVED.md §4, §7):
-- which skin, edge lines, shading, icon tints and text sizes. No WoW globals;
-- Skin/Button.lua turns the answers into textures.
local Look = {}

-- The round (Classic) edge as three lines, outside in (mockup buttons.js).
local ROUND_SHADES = { 0.35, 1, 1 }

local SHADING = { Bronze = "bronze", Raised = "raised", Flat = "flat" }

-- The skin the bars stay drawn in until a /reload (a switch into or out of
-- a native skin: UI/Settings.lua); nil = the cached one.
local pinned

-- The skin id and font options the bars are drawn in: read on the first
-- call and again only by Look.refresh(), so a unit frame's own Skin setting
-- (Edit Mode) never restyles half the bars on a Blizzard relayout.
local cache

-- The options page's value of option `key`; nil when the page is not loaded.
local function pageValue(key)
  local S = ns.UI and ns.UI.Settings
  if S and S.current then return S.current(key) end
  return nil
end

-- The skin id the options page shows (its value, else the profile's), as an
-- id; a label ("Modern") maps to its id. Graphite (Theme.skinOrder[1]) when
-- missing or unknown: the bars never fall back to Classic.
function Look.wantedId()
  local T = ns.Theme
  local value
  if ns.UI and ns.UI.Settings then
    value = pageValue("skin")
  else
    local profile = ns.DB and ns.db and ns.DB.profile()
    value = profile and profile.skin
  end
  local id = type(value) == "string" and value:lower()
  if id and T.skins[id] then return id end
  return T.skinOrder[1]
end

-- Reads the skin id and the font options into the cache.
function Look.refresh()
  cache = { id = Look.wantedId() }
  Look.refreshFonts()
end

-- Reads only the font options (Font, Outline, Text shadow) into the cache;
-- the cached skin id stays (a font change never switches the bars' skin:
-- the page's skin value may be a unit frame's own Edit Mode skin).
function Look.refreshFonts()
  if not cache then return Look.refresh() end
  cache.face = pageValue("fontFace")
  cache.outline = pageValue("fontOutline")
  cache.shadow = pageValue("fontShadow")
end

local function cached()
  if not cache then Look.refresh() end
  return cache
end

-- The skin entry the bars draw in (Theme.barSkin): the pinned one, else
-- the cached one.
local built = {} -- id -> Theme.barSkin(id), built once
local function barSkin(id)
  built[id] = built[id] or ns.Theme.barSkin(id)
  return built[id]
end

-- (with the global Frame look rows laid over it, Core/LookRules.lua)
local function withLook(skin)
  local rules = ns.LookRules
  return rules and rules.resolve(skin, nil) or skin
end

function Look.skin()
  if pinned and ns.Theme.skins[pinned] then return withLook(barSkin(pinned)) end
  return withLook(barSkin(cached().id))
end

-- Keeps Look.skin() on skin `id` for this session (nil: the cached skin).
function Look.pin(id)
  pinned = id
end

-- Whether the active skin keeps Blizzard's own button art (Blizzard).
function Look.native()
  return Look.skin().native == true
end

-- The palette of the active skin (Theme.colorsOf).
function Look.colors()
  return ns.Theme.colorsOf(Look.skin())
end

-- The text style of the bars (Fonts.style): the active skin with the
-- options page's Font, Outline and Text shadow (cached; nil when the page
-- is not loaded: the skin font, Thin, no shadow).
function Look.style()
  local c = cached()
  return ns.Fonts.style(Look.skin(), c.face, c.outline, c.shadow)
end

-- The font file of the bars' texts.
function Look.font()
  return Look.style().file
end

-- A font string's own shadow { x, y, r, g, b, a } from before our Text
-- shadow first touched it, and the font strings wearing ours (weak keys).
local ownShadow = setmetatable({}, { __mode = "k" })
local wearsOurs = setmetatable({}, { __mode = "k" })

-- Remembers `fs`'s own shadow once. UNVERIFIED (check in client):
-- FontString:GetShadowOffset / GetShadowColor exist and answer on Forever;
-- without them nothing is remembered (Text shadow off then keeps ours until
-- a /reload).
local function rememberShadow(fs)
  if ownShadow[fs] then return end
  if type(fs.GetShadowOffset) ~= "function" or type(fs.GetShadowColor) ~= "function" then return end
  local x, y = fs:GetShadowOffset()
  local r, g, b, a = fs:GetShadowColor()
  ownShadow[fs] = { x or 0, y or 0, r or 0, g or 0, b or 0, a or 0 }
end

-- Sets font string `fs` to the bars' style at `size`: the fallback (skin)
-- font when the client refuses the file (as Fonts.apply). The shadow only
-- when Text shadow is on; otherwise the font string keeps its own
-- (Blizzard's hotkey has one), given back when ours was on before.
-- `flags` overrides the outline ("" for none); nil: the style's.
function Look.setFont(fs, size, flags)
  local style = Look.style()
  flags = flags or style.flags
  if fs:SetFont(style.file, size, flags) == false and style.fallback ~= style.file then
    fs:SetFont(style.fallback, size, flags)
  end
  if style.shadow then
    rememberShadow(fs)
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
    wearsOurs[fs] = true
  elseif wearsOurs[fs] then
    local own = ownShadow[fs]
    if own then
      fs:SetShadowOffset(own[1], own[2])
      fs:SetShadowColor(own[3], own[4], own[5], own[6])
    end
    wearsOurs[fs] = nil
  end
end

-- One name part per (skin id, font file, flags, shadow), for naming created font
-- objects (letters, digits and _ only).
function Look.fontKey()
  local style = Look.style()
  local key = Look.skin().id .. "_" .. style.file .. "_" .. style.flags .. (style.shadow and "_shadow" or "")
  return (key:gsub("[^%w]", "_"))
end

-- Whether a bar uses the padding-0 look (one bar frame, APPROVED.md §6).
-- Never in a native skin: its buttons touch, each in Blizzard's own frame.
function Look.framed(ownPadding, padding)
  return ownPadding == true and padding == 0 and not Look.native()
end

-- A button edge's base color: buttonEdgeHover while hovered, else the
-- equipped green (APPROVED.md §12) on an equipped item, else panelBorder.
function Look.edgeColor(hover, equipped)
  if hover then return Look.colors().buttonEdgeHover end
  if equipped then return ns.Theme.button.equipped end
  return Look.colors().panelBorder
end

-- The edge lines of a button: { inset, color } outside in, on
-- Look.edgeColor. Rounded has none (the backdrop edge draws it).
function Look.edges(border, hover, equipped)
  local T = ns.Theme
  local base = Look.edgeColor(hover, equipped)
  local out = {}
  if border == "round" then
    for i, k in ipairs(ROUND_SHADES) do out[i] = { inset = i - 1, color = T.scaleColor(base, k) } end
    return out
  end
  for i, r in ipairs(T.edgeRects(border)) do
    out[i] = { inset = r.inset, color = T.scaleColor(base, r.shade) }
  end
  return out
end

-- How far the icon sits inside the button edge.
function Look.edgeWidth(border)
  if border == "round" then return #ROUND_SHADES end
  if border == "rounded" then return 1 end
  return #ns.Theme.edgeRects(border)
end

-- A bar's shading pick ("Skin", "Bronze", "Raised", "Flat") as the skin's
-- Buttons part name.
function Look.shading(pick, skin)
  return SHADING[pick] or (skin and skin.buttons) or "bronze"
end

-- The icon's color from plain range / usable / mana flags; nil when a flag
-- it needs is unknown (a secret value): the caller then leaves Blizzard's
-- own tint.
function Look.iconTint(inRange, usable, noMana)
  if inRange == nil then return nil end
  if inRange == false then return { 0.8, 0.1, 0.1 } end
  if usable == nil then return nil end
  if usable then return { 1, 1, 1 } end
  if noMana == nil then return nil end
  if noMana then return { 0.5, 0.5, 1 } end
  return { 0.55, 0.55, 0.55, desaturate = true }
end

-- Text sizes from the hotkey size (approved at 40 px: hotkey 10, count 12,
-- macro name 9, cooldown time 15).
function Look.fontSizes(size)
  if not ns.Util.isNumber(size) then size = 10 end
  local function r(v) return math.floor(v + 0.5) end
  return { hotkey = size, count = r(size * 1.2), macro = r(size * 0.9), cooldown = r(size * 1.5) }
end

ns.Look = Look

local ADDON, ns = ...

-- All look-and-feel values live here so the art can be swapped in one place.
-- Ported from AnotherLedger; the ledger-only parts (coins, rows, tabs, window
-- sizes, color presets) are left out. Each skin names its palette and font
-- (Theme.colorsOf / Theme.fontOf): Graphite brings Ledger's charcoal and gold
-- colors and Inter, Modern Ledger's Polaris colors and Inter, the other skins the leather colors and the game font.
local Theme = {}

Theme.textures = {
  -- No certain retail leather path; a flat tile tinted with colors.panelTint.
  parchment = "Interface\\Buttons\\WHITE8X8",
  -- Rounded window edge (tinted with colors.panelBorder); the fill sits inside
  -- its curve (sizes.backdropInset), so the corners read round.
  frameBorder = "Interface\\Tooltips\\UI-Tooltip-Border",
  -- Backdrop edge strip of the Rounded border (Modern): one 1 unit line with
  -- 4 unit round corners, white, tinted with the border color (AnotherLedger
  -- tools/render_skins.py rounded()).
  skinRounded = "Interface\\AddOns\\AnotherHUD\\Media\\Skins\\Rounded",
  -- Modern: the icon's rounded corners under the edge (tools/render_masks.py)
  iconMaskRounded = "Interface\\AddOns\\AnotherHUD\\Media\\Skins\\RoundedMask",
  resizeGrip = "Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up",
  -- Bronze buttons: a thin 1 px edge (tinted per state) and the icon glyphs.
  buttonEdge = "Interface\\Buttons\\WHITE8X8",
  iconGear = "Interface\\Icons\\Trade_Engineering",
  iconClose = "Interface\\Buttons\\UI-StopButton",
  buttonHighlight = "Interface\\Buttons\\ButtonHilight-Square",
  -- A plain white triangle pointing right (turned by the widgets, tinted).
  arrow = "Interface\\ChatFrame\\ChatFrameExpandArrow",
  -- Unit frames (tools/render_units.py): a white anti-aliased disc (ring
  -- lines, portrait and badge masks), a soft vertical glow and a shield.
  disc = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Disc",
  spark = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Spark",
  shield = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Shield",
  -- Group frames: role glyphs (colored, 32 x 32), the leader crown (32 x 24)
  -- and a white 9-slice glow frame (slice margin Theme.sizes.unit.glowSlice).
  role = {
    TANK = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\RoleTank",
    HEALER = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\RoleHealer",
    DAMAGER = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\RoleDamage",
  },
  crown = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Crown",
  -- Minimap calendar badge: a white calendar page (tinted gold in code).
  calendar = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Calendar",
  -- Minimap corner badges (mockup 7 symbols, white, tinted in code):
  -- envelope, group finder eye, tracking crosshair, addon container grid.
  container = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Container",
  mail = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Mail",
  queue = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Queue",
  tracking = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Tracking",
  glow = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Glow",
  -- A plain white tile for 1 px lines (unit frame edges and dividers).
  line = "Interface\\Buttons\\WHITE8X8",
  -- The placeholder icon of Edit Mode samples (cast bar, auras).
  sampleIcon = "Interface\\Icons\\INV_Misc_QuestionMark",
  -- Blizzard skin (approved mockup 10): the game's own art (checked in the
  -- client 2026-12-03).
  -- The dark stone of the game's windows (tiled under the panel fill).
  rock = "Interface\\FrameGeneral\\UI-Background-Rock",
  -- The cast bar spark (blend mode ADD).
  castSpark = "Interface\\CastingBar\\UI-CastingBar-Spark",
  -- Role icons (Theme.roleCoords) and the leader crown.
  roleIcons = "Interface\\LFGFrame\\UI-LFG-ICON-PORTRAITROLES",
  leaderIcon = "Interface\\GroupFrame\\UI-Group-LeaderIcon",
  -- Action bars (from AnotherBars). The proc glow (tools/render_glow.py),
  -- tinted colors.glow, in nine parts; AnotherBars called it textures.glow.
  halo = "Interface\\AddOns\\AnotherHUD\\Media\\Glow\\Halo",
  -- Radial menu (tools/render_rings.py): the soft band under the ring line
  -- (tinted panelTint) and a thin white circle outline (the ring lines).
  ringBand = "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Band",
  ringLine = "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Line",
  -- The question mark icon (file id) of an empty or unknown slot.
  unknownIcon = 134400,
}

-- The radial menu's aim wedge for n slots (360/n degrees pointing up,
-- tools/render_rings.py), tinted colors.glow and turned with SetRotation.
function Theme.ringWedge(n)
  n = math.floor(tonumber(n) or 1)
  if n < 1 then n = 1 end
  if n > 12 then n = 12 end
  return "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge" .. n
end

-- Blizzard's action button art (AnotherBars APPROVED.md §10): the Blizzard
-- skin draws the bars' own slots (totem bar, radial menu) and the proc glow
-- with these.
Theme.atlas = {
  frame = "UI-HUD-ActionBar-IconFrame",
  mask = "UI-HUD-ActionBar-IconFrame-Mask",
  slot = "UI-HUD-ActionBar-IconFrame-Slot",
  hover = "UI-HUD-ActionBar-IconFrame-Mouseover",
  down = "UI-HUD-ActionBar-IconFrame-Down",
  procLoop = "UI-HUD-ActionBar-Proc-Loop-Flipbook",
}

-- The game's round art rings (Blizzard skin): `file`, the part of it the
-- ring takes (`coords`: left, right, top, bottom), the share of the ring's
-- diameter left inside it (`inner`: portrait, map, icon) and an optional
-- disc `fill` under that inside. Coords and inner shares checked in the
-- client (2026-12-03); tune them here.
Theme.ringArts = {
  -- The gold ring of the game's round minimap buttons (portrait, level /
  -- role / corner badges, container buttons).
  button = { file = "Interface\\Minimap\\MiniMap-TrackingBorder", coords = { 0, 0.59, 0, 0.59 }, inner = 0.64,
    fill = "Interface\\Minimap\\UI-Minimap-Background" },
  -- The thick bronze ring of the game's round minimap.
  map = { file = "Interface\\Minimap\\UI-Minimap-Border", coords = { 0.359, 0.957, 0.117, 0.715 }, inner = 0.88 },
}

-- UI-LFG-ICON-PORTRAITROLES cells (left, right, top, bottom) per role.
Theme.roleCoords = {
  TANK = { 0, 19 / 64, 22 / 64, 41 / 64 },
  HEALER = { 20 / 64, 39 / 64, 1 / 64, 20 / 64 },
  DAMAGER = { 20 / 64, 39 / 64, 22 / 64, 41 / 64 },
}

-- Game icons of the minimap badges on skins with `gameIcons` (Blizzard),
-- by the badge's Theme.textures key. In the Forever icon list (build
-- 1.60.1.70425).
Theme.gameIcons = {
  mail = "Interface\\Icons\\INV_Letter_15",
  queue = "Interface\\Icons\\INV_Misc_Eye_01",
  tracking = "Interface\\Icons\\Ability_Tracking",
  container = "Interface\\Icons\\INV_Misc_Bag_08",
  calendar = "Interface\\Icons\\INV_Misc_PocketWatch_01",
}

-- Bar fill textures. The files are grey-scale vertical gradients normalized to
-- their brightest stop; the bar color is multiplied by `tint` (Theme.barColor)
-- so the middle of the bar reads as the color.
Theme.barTextures = {
  Smooth = { file = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\BarSmooth", tint = 1.25 },
  Flat = { file = "Interface\\Buttons\\WHITE8X8", tint = 1 },
  Gloss = { file = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\BarGloss", tint = 1.45 },
  -- The game's own bar (approved mockup 10).
  Blizzard = { file = "Interface\\TargetingFrame\\UI-StatusBar", tint = 1 },
}
-- The Bar texture dropdown values, in order.
Theme.barTextureChoices = { "Smooth", "Flat", "Gloss", "Blizzard" }

-- Font files a skin can pick (Media/Fonts; Inter is the Modern skin's font,
-- copied from AnotherLedger with its license).
Theme.fontFiles = {
  game = "Fonts\\FRIZQT__.TTF",
  -- The game's number font (Blizzard skin numbers).
  number = "Fonts\\ARIALN.TTF",
  inter = "Interface\\AddOns\\AnotherHUD\\Media\\Fonts\\Inter-Regular.ttf",
  interSemiBold = "Interface\\AddOns\\AnotherHUD\\Media\\Fonts\\Inter-SemiBold.ttf",
}

Theme.fonts = {
  title = "GameFontNormal",
  body = "GameFontHighlight",
  number = "GameFontHighlight",
  small = "GameFontHighlightSmall",
  button = "GameFontHighlightSmall", -- white; the disabled state stays gray
  buttonHighlight = "GameFontHighlightSmall",
  buttonDisabled = "GameFontDisableSmall",
  file = Theme.fontFiles.game,
}

-- Dark leather look: a dark warm brown panel with light text and bronze
-- buttons. tests/test_theme.lua pins the contrast.
Theme.colors = {
  ink = { 1, 1, 1, 1 },
  gold = { 1.00, 0.82, 0.00, 1 },
  -- Bright gold for lines (divider, edge); not for text.
  goldLine = { 1.00, 0.82, 0.20, 1 },
  divider = { 1.00, 0.82, 0.20, 0.85 },
  -- Dark warm leather brown, fully opaque (an opacity option scales the alpha).
  panelTint = { 0.15, 0.10, 0.06, 1 },
  -- A shade lighter and warmer than the panel so the frame reads.
  panelBorder = { 0.55, 0.42, 0.24, 1 },
  hint = { 0.68, 0.63, 0.55, 1 },
  -- Bronze dark buttons and input boxes.
  buttonFill = { 0.10, 0.07, 0.04, 0.95 },
  buttonEdge = { 0.55, 0.42, 0.24, 1 },
  buttonEdgeHover = { 1.00, 0.82, 0.20, 1 },
  buttonText = { 1, 1, 1, 1 },
  buttonTextDisabled = { 0.50, 0.46, 0.38, 1 },
  buttonWarnEdge = { 0.62, 0.24, 0.17, 1 },
  buttonWarnEdgeHover = { 0.90, 0.36, 0.26, 1 },
  buttonWarnText = { 1.00, 0.70, 0.62, 1 },
  inputFill = { 0.06, 0.04, 0.02, 0.95 },
  -- Tooltips: gold title, tan labels, white values, quiet notes, red
  -- warnings and green click hints, like the game's own tooltips.
  tipTitle = { 1.00, 0.82, 0.00, 1 },
  tipLabel = { 0.80, 0.74, 0.62, 1 },
  tipValue = { 1, 1, 1, 1 },
  tipNote = { 0.68, 0.63, 0.55, 1 },
  tipWarn = { 0.95, 0.38, 0.32, 1 },
  tipHint = { 0.25, 0.90, 0.25, 1 },
  -- Minimap coordinates (quiet grey, mockup 7).
  coords = { 0.85, 0.85, 0.85, 1 },
  -- the group finder eye's symbol on the minimap (mockup 7)
  queue = { 0.45, 0.85, 1, 1 },
  -- Action buttons: the proc glow and radial aim wedge, and the hovered
  -- button's fill.
  glow = { 1.00, 0.82, 0.20, 1 },
  hoverFill = { 1, 0.90, 0.59, 0.16 },
}

-- The approved action button (AnotherBars APPROVED.md §4, §7): overlays,
-- the proc glow and the pet autocast badge. Sizes in px.
Theme.button = {
  swipeAlpha = 0.72,
  pressed = { 0, 0, 0, 0.3 },
  emptyAlpha = 0.75,
  emptyShadow = { 0, 0, 0, 0.8 },
  emptyShadowSize = 6,
  macroColor = { 0.93, 0.87, 0.72, 1 },
  activeEdge = 2,
  activeGlow = 6,
  activeGlowAlpha = 0.6,
  -- an equipped item on the bar (APPROVED.md §12): green edge, a glow fading
  -- `equippedGlow` px inward from `equippedGlowAlpha` at the edge
  equipped = { 0.31, 0.85, 0.42, 1 },
  equippedGlow = 4,
  equippedGlowAlpha = 0.55,
  roundEdgeSize = 8,
  -- the padding-0 bar frame's round edge: 5 px corners (APPROVED.md §6)
  barRoundEdgeSize = 10,
  iconCrop = 0.08,
  -- the proc glow (APPROVED.md §9): its frame is the button plus out + outer
  -- px per side; the picture's corners (texMargin of it) are `slice` px
  glow = { out = 5, outer = 10, slice = 24, texMargin = 0.375,
    alphaLow = 0.55, alphaHigh = 1, period = 1.1 },
  badge = { size = 11, dot = 4, alphaLow = 0.7, alphaHigh = 1, period = 1.4 },
  -- Blizzard skin: Blizzard's proc loop flipbook, its frame grid, one cycle
  -- in s, and its size as a factor of the button (centered on it).
  procFlipbook = { rows = 6, columns = 5, frames = 30, duration = 1, scale = 1.4 },
}

-- The radial menu (AnotherBars APPROVED.md §8). Sizes in px, tapTime in s.
Theme.rings = {
  slot = 32, gap = 20, minRadius = 66, hub = 34, deadZone = 20, tapTime = 0.25,
  maxSlots = 12, buttonSize = 36, hubFont = 8, nameFont = 10, buttonFont = 9,
  -- Where the ring line sits in the band texture (a share of its radius,
  -- tools/render_rings.py BAND_LINE).
  bandLine = 0.78,
}

-- Unit frame colors (approved art). Elite uses colors.gold and normal uses
-- colors.panelBorder for the ring (see Core/UnitColor.lua).
Theme.unitColors = {
  healthDefault = { 0.16, 0.62, 0.22, 1 },
  hostile = { 0.85, 0.20, 0.15, 1 },
  neutral = { 0.95, 0.82, 0.20, 1 },
  friendly = { 0.25, 0.75, 0.25, 1 },
  rare = { 0.78, 0.78, 0.81, 1 },
  cast = { 1.00, 0.74, 0.12, 1 },
  channel = { 0.35, 0.75, 0.35, 1 },
  interrupted = { 0.85, 0.20, 0.15, 1 },
  uninterruptible = { 0.60, 0.60, 0.62, 1 },
  -- The dark 1 px halo behind the portrait ring.
  ringShadow = { 0, 0, 0, 0.6 },
  -- Group frames: bar colors of a dead / offline member and the grey of the
  -- "Dead" / "Offline" text (the mockup's #bbb).
  dead = { 0.35, 0.35, 0.35, 1 },
  offline = { 0.3, 0.3, 0.3, 1 },
  deadText = { 0.733, 0.733, 0.733, 1 },
  debuff = {
    Magic = { 0.20, 0.60, 1.00, 1 },
    Curse = { 0.60, 0.00, 1.00, 1 },
    Poison = { 0.00, 0.60, 0.00, 1 },
    Disease = { 0.60, 0.40, 0.00, 1 },
    none = { 0.80, 0.00, 0.00, 1 },
  },
}

Theme.sizes = {
  padding = 8,
  -- Bronze buttons: edge thickness, fill inset, glyph padding of icon buttons.
  buttonEdge = 1,
  buttonInset = 1,
  iconButtonPad = 3,
  buttonHeight = 20,
  gripSize = 16,
  gripInset = 4,
  -- Window edge: the game tooltip's proportions (16 px edge, fill inset 5 px),
  -- so the square fill stays hidden behind the rounded corners.
  backdropTile = 16,
  backdropEdge = 16,
  backdropInset = 5,
  -- Rounded border (Modern): edge size of the strip (4 unit corner radius)
  -- and the fill inset (the fill starts under the 1 unit line).
  roundedEdge = 8,
  roundedInset = 1,
  -- Skins: how far a sunken list box reaches past its list.
  listBoxPad = 3,
  -- How close (px) an edge or the center of a dragged AnotherHUD frame has
  -- to be to a screen line or another AnotherHUD frame to snap onto it.
  snapDistance = 8,
  -- Unit frames.
  unit = { badge = 18, focusBadge = 14, auraGap = 2, auraBelowCast = 6, castIcon = 18,
    castIconEdge = 2, auraTextShare = 0.42, barBgAlpha = 0.18,
    interruptHold = 0.6, badgeFont = 10, glowSlice = 12,
    -- Bar texts: the font size before a layout sets one, and the share of
    -- the health bar width the name may take (the value text keeps the rest).
    textFont = 11, nameShare = 0.6,
    -- The share of the cast bar width the spell name may take (the time
    -- keeps the rest).
    castNameShare = 0.8,
    -- Cast bar (docs/mockups/units.js cast): the spark's width and how far
    -- it reaches past the bar top and bottom, the texts' inset in the bar,
    -- the shield over the icon (offset and size as shares of the bar
    -- height).
    castSparkWidth = 4, castSparkOverhang = 2, castTextInset = 3,
    castShield = { x = 0.15, y = 0.1, w = 0.7, h = 0.8 },
    -- Spell and aura icons: the share cut off each side of the icon art (its
    -- baked-in frame).
    iconCrop = 0.08,
    -- Group frames: role badge and leader crown, how far the crown sits above
    -- the ring, out-of-range alpha and the range check interval, the gaps of
    -- the aura rows and the boss cast bar, the dispel glow and its edge.
    roleBadge = 15, crown = 12, crownLift = 7, rangeAlpha = 0.55, rangeTick = 0.5,
    partyAuraGap = 6, bossAuraGap = 4, bossCastGap = 4, glow = 8, glowEdge = 2 },
  -- Class resource bar: the attached bar's height and its gap to the Player
  -- frame, the detached size, the shade of a partial point, the seconds font,
  -- the most segments and the update interval (s).
  resource = { attachedHeight = 18, gap = 4, detachedWidth = 200, detachedHeight = 20,
    partialShade = 0.55, timerFont = 9, maxSegments = 10, tick = 0.1 },
  -- XP / Reputation bar: width and height of one bar, the gap between the two,
  -- the alpha of the rested XP band and the text font size.
  -- pipAlpha: the dark pips of the Blizzard skin (Theme.pipOffsets).
  tracking = { width = 500, height = 10, gap = 1, restedAlpha = 0.4, textFont = 10, pipAlpha = 0.55 },
  -- Minimap (approved mockup 7): the default map size; the zone, clock and
  -- coordinate fonts; the gap of the zone / clock to the map; the clock's
  -- shift left of the middle; the calendar badge, its shift right and its
  -- drop below the map; the coordinates' drop; the icon share of a badge;
  -- the badge glow; the clock and coordinate update intervals (s).
  minimap = { size = 180, zoneFont = 12, clockFont = 11, coordFont = 10, textGap = 4, clockShift = 14,
    calendarBadge = 18, calendarShift = 20, calendarDrop = 11, coordDrop = 22, badgeIcon = 0.6, glow = 8,
    clockTick = 1, coordTick = 0.2,
    -- the corner badges (mail, queue, container, tracking): diameter, inset
    -- from the frame corner on Square, inset per map pixel on Round (22 px
    -- on the 180 px mockup map, on the rim)
    cornerBadge = 20, cornerInset = 16, roundCorner = 22 / 180,
    -- the addon container panel: button diameter, gap, per row, padding in
    -- the skin edge, gap to the map, the re-scan after login (seconds), the
    -- empty text font
    containerButton = 26, containerGap = 4, containerCols = 4, containerPad = 4, containerSide = 8,
    containerRescan = 2, containerFont = 10 },
}

-- Minimap zone name colors by PvP type, {r, g, b} (the game's zone text
-- colors); `normal` for any other zone.
Theme.minimapZoneColors = {
  sanctuary = { 0.41, 0.80, 0.94 },
  friendly = { 0.10, 1.00, 0.10 },
  hostile = { 1.00, 0.10, 0.10 },
  arena = { 1.00, 0.10, 0.10 },
  combat = { 1.00, 0.10, 0.10 },
  contested = { 1.00, 0.70, 0.00 },
  normal = { 1.00, 0.82, 0.00 },
}

-- XP / Reputation bar colors, {r, g, b}: the game's usual XP purple and
-- rested blue, and the standard reputation colors by reaction (1 Hated .. 8
-- Exalted), the fallback when the client's FACTION_BAR_COLORS is missing.
Theme.trackingColors = {
  xp = { 0.58, 0, 0.55 },
  rested = { 0, 0.39, 0.88 },
  -- the approved honor row color (mockup 6)
  honor = { 1, 0.24, 0 },
  reaction = {
    [1] = { 0.8, 0.3, 0.22 }, [2] = { 0.8, 0.3, 0.22 }, [3] = { 0.75, 0.27, 0 },
    [4] = { 0.9, 0.7, 0 }, [5] = { 0, 0.6, 0.1 }, [6] = { 0, 0.6, 0.1 },
    [7] = { 0, 0.6, 0.1 }, [8] = { 0, 0.6, 0.1 },
  },
}

-- Class resource bar colors (approved art): one per resource, {r, g, b}.
Theme.resourceColors = {
  combo = { 0.95, 0.35, 0.2 },
  holy = { 1, 0.82, 0.25 },
  runes = { 0.85, 0.2, 0.25 },
  runesFrost = { 0.3, 0.7, 1 },
  runesUnholy = { 0.4, 0.85, 0.3 },
  shards = { 0.62, 0.35, 0.95 },
  chi = { 0.45, 0.95, 0.75 },
  arcane = { 0.45, 0.55, 1 },
  essence = { 0.35, 0.85, 0.8 },
}

-- The portrait ring's line shades (outside in) for the Round border, which
-- has no edge lines: the mockup's soft tooltip-like edge. The other borders
-- use the shades of Theme.edgeRects.
Theme.ringRoundShades = { 0.35, 1, 1, 0.45 }

-- Pure. The color to give a status bar with texture `textureName`: the color
-- times the texture's tint, each channel clamped to 1. An unknown name is
-- Smooth.
function Theme.barColor(color, textureName)
  local t = Theme.barTextures[textureName] or Theme.barTextures.Smooth
  local k = t.tint
  return math.min(1, color[1] * k), math.min(1, color[2] * k), math.min(1, color[3] * k)
end

-- Pure. A color with r, g, b multiplied by `k` (clamped to 0..1); alpha kept.
function Theme.scaleColor(c, k)
  if type(k) ~= "number" or k ~= k then k = 1 end
  local function ch(v) return math.min(1, math.max(0, (v or 0) * k)) end
  return { ch(c[1]), ch(c[2]), ch(c[3]), c[4] or 1 }
end

-- Pure. "rrggbb" (a leading "#" allowed, any case) -> r, g, b in 0..1; nil
-- for anything else.
function Theme.hexToRGB(hex)
  if type(hex) ~= "string" then return nil end
  local r, g, b = hex:match("^#?(%x%x)(%x%x)(%x%x)$")
  if not r then return nil end
  return tonumber(r, 16) / 255, tonumber(g, 16) / 255, tonumber(b, 16) / 255
end

-- Pure. A color {r, g, b[, a]} -> "rrggbb" (lower case; alpha left out).
function Theme.colorToHex(c)
  local function byte(v) return math.min(255, math.max(0, math.floor((v or 0) * 255 + 0.5))) end
  return string.format("%02x%02x%02x", byte(c[1]), byte(c[2]), byte(c[3]))
end

-- Sets the r, g, b of Theme.colors[key] from "rrggbb", in place (every UI part
-- holding the table sees the new color; alpha kept). Returns the table, or
-- nil for an unknown key or bad hex.
function Theme.setColor(key, hex)
  local c = Theme.colors[key]
  local r, g, b = Theme.hexToRGB(hex)
  if type(c) ~= "table" or not r then return nil end
  c[1], c[2], c[3] = r, g, b
  return c
end

-- ---------------------------------------------------------------------------
-- Skins: the shape of the window border, the buttons and the lines, and the
-- sunken list box. They never change colors: every style is tinted with
-- Theme.colors.

-- The choices of each part, in option order.
Theme.skinParts = {
  border = { "rounded", "round", "bevel", "thin" },
  buttons = { "bronze", "raised", "flat" },
  lines = { "gold", "groove", "plain" },
}

-- Palettes: the colors a skin paints with. Leather is Theme.colors itself
-- (Theme.setColor changes it); Polaris is AnotherLedger's preset of the same
-- name (its own table: leather plus these overrides).
local POLARIS = {
  panelTint = "1c2234", panelBorder = "3a4566", gold = "e6ba66", goldLine = "5f6f99",
  divider = "2e3650", hint = "9aa8bd", buttonFill = "232a40", buttonEdge = "2e3650",
  buttonEdgeHover = "80d1ff", inputFill = "161b2a", tipTitle = "e6ba66", tipLabel = "ccbd9e",
  glow = "e6ba66", hoverFill = "80d1ff",
}
-- Graphite (approved mockup 17): AnotherLedger's base colors, charcoal panel
-- and gold accents.
local GRAPHITE = {
  panelTint = "17181b", panelBorder = "3a3d44", gold = "f2b632", goldLine = "f2b632",
  divider = "2e3036", hint = "9aa0aa", buttonFill = "202227", buttonEdge = "3a3d44",
  buttonEdgeHover = "f2b632", inputFill = "111214", tipTitle = "f2b632", tipLabel = "b8bdc6",
  glow = "f2b632", hoverFill = "f2b632",
}
local function palette(overrides, extra)
  local out = {}
  for k, c in pairs(Theme.colors) do
    local copy = { c[1], c[2], c[3], c[4] }
    local hex = overrides[k]
    if hex then copy[1], copy[2], copy[3] = Theme.hexToRGB(hex) end
    out[k] = copy
  end
  for k, c in pairs(extra or {}) do out[k] = c end
  return out
end
local function polaris() return palette(POLARIS) end
-- Blizzard (approved mockup 10, shared with AnotherBars and AnotherLedger):
-- the game windows' dark body, bronze edge, gold trim and labels.
-- panelArtTint: the tint of the stone texture under a Blizzard panel.
local BLIZZARD = {
  panelTint = "1a1612", panelBorder = "8c6b3e", gold = "e6c35c", goldLine = "c9a24a",
  divider = "c9a24a", hint = "9a948a", buttonFill = "8a2b12", buttonEdge = "c9a24a",
  buttonEdgeHover = "ffd100", inputFill = "0e0c0a", tipTitle = "ffd100", tipLabel = "ccbd9e",
  glow = "ffd100", hoverFill = "ffd100",
}
Theme.palettes = { leather = Theme.colors, polaris = polaris(), graphite = palette(GRAPHITE),
  blizzard = palette(BLIZZARD, { panelArtTint = { 0.42, 0.38, 0.34, 0.94 } }) }

-- The action bars' Blizzard palette (AnotherBars v0.1.0, APPROVED.md §10):
-- the unit frames' one with a bronze button edge and a 0.92 panel.
local BLIZZARD_BARS = { buttonEdge = "8c6b3e" }
for k, v in pairs(BLIZZARD) do
  if BLIZZARD_BARS[k] == nil then BLIZZARD_BARS[k] = v end
end
Theme.palettes.blizzardBars = palette(BLIZZARD_BARS, { panelArtTint = { 0.42, 0.38, 0.34, 0.94 } })
Theme.palettes.blizzardBars.panelTint[4] = 0.92

-- Skins by id; Theme.skinOrder is the order of the choice list and
-- Theme.skinChoices the Skin dropdown values (in the same order). Graphite is
-- the default of new profiles. ringShades: the ring line shades (outside
-- in) when they differ from the border's (Modern: a 2 px ring).
Theme.skins = {
  graphite = { id = "graphite", label = "Graphite", border = "rounded", ringShades = { 1, 1 }, buttons = "flat",
    lines = "plain", listBox = false, palette = "graphite", font = Theme.fontFiles.inter },
  modern = { id = "modern", label = "Modern", border = "rounded", ringShades = { 1, 1 }, buttons = "flat",
    lines = "plain", listBox = false, palette = "polaris", font = Theme.fontFiles.inter },
  classic = { id = "classic", label = "Classic", border = "round", buttons = "bronze",
    lines = "gold", listBox = false, palette = "leather", font = Theme.fontFiles.game },
  forge = { id = "forge", label = "Forge", border = "bevel", buttons = "raised",
    lines = "groove", listBox = true, palette = "leather", font = Theme.fontFiles.game },
  slate = { id = "slate", label = "Slate", border = "thin", buttons = "flat",
    lines = "plain", listBox = false, palette = "leather", font = Theme.fontFiles.game },
  -- Blizzard (approved mockup 10): the game's art. panelArt: the stone
  -- under the panel fill; ringArt: the game's button ring (Theme.ringArts)
  -- for rings and badges; numberFont: the font of numbers; gameIcons: game
  -- icons on the minimap badges; barTexture: set on every frame when the
  -- options page picks the skin; castSpark: the game's cast spark.
  blizzard = { id = "blizzard", label = "Blizzard", border = "round", buttons = "bronze", lines = "gold",
    listBox = false, palette = "blizzard", font = Theme.fontFiles.game, numberFont = Theme.fontFiles.number,
    panelArt = Theme.textures.rock, ringArt = "button", gameIcons = true, barTexture = "Blizzard",
    castSpark = Theme.textures.castSpark, xpPips = 20 },
}
Theme.skinOrder = { "graphite", "modern", "classic", "forge", "slate", "blizzard" }
Theme.skinChoices = { "Graphite", "Modern", "Classic", "Forge", "Slate", "Blizzard" }

-- The options window (APPROVED.md §13, mockup 13). Sizes in px. Three looks:
-- Blizzard skin -> "blizzard", Graphite -> "graphite", every other skin -> "modern" (Polaris).
Theme.options = {
  width = 660, height = 420, title = 26, nav = 128, navItem = 24, navGap = 2, navBar = 2,
  footer = 34, pad = 10, pagePad = 14, row = 22, box = 14, fold = 22, control = 150,
  colGap = 16, scrollBar = 4, menuWidth = 170, menuRow = 22,
}

-- The first-run setup window (APPROVED.md §14, mockup 14). Sizes in px; the
-- preview sizes are for the skin cards and the larger preview (Theme.skinPreview).
Theme.setup = {
  width = 560, height = 380, title = 26, footer = 40, pad = 18, gap = 8,
  cardHeight = 62, rowHeight = 40, rowHeightTall = 66, rowGap = 6,
}
Theme.setup.preview = { height = 104, frameW = 170, frameH = 44, cardFrameH = 30 }

-- The pieces the setup draws for a skin label: the real skin table, its
-- palette, its bar texture and whether its border is the round one (ring and
-- map shape). An unknown label gives Graphite.
function Theme.skinPreview(label)
  local id = type(label) == "string" and string.lower(label) or "graphite"
  local skin = Theme.skins[id] or Theme.skins.graphite
  return { skin = skin, colors = Theme.colorsOf(skin), texture = Theme.barTextures[skin.barTexture or "Smooth"],
    round = skin.border == "round" }
end

local OPTIONS_LOOKS = {
  graphite = {
    panel = "17181b", edge = "3a3d44", inset = "111214", button = "202227", buttonEdge = "3a3d44",
    accent = "f2b632", gold = "f2b632", hint = "9aa0aa", divider = "2e3036", text = "ececec",
    font = Theme.fontFiles.inter, fontBold = Theme.fontFiles.interSemiBold, border = "rounded",
  },
  modern = {
    panel = "1c2234", edge = "3a4566", inset = "161b2a", button = "232a40", buttonEdge = "2e3650",
    accent = "80d1ff", gold = "e6ba66", hint = "9aa8bd", divider = "2e3650", text = "ffffff",
    font = Theme.fontFiles.inter, fontBold = Theme.fontFiles.interSemiBold, border = "rounded",
  },
  blizzard = {
    panel = "1b1510", edge = "6b5a33", inset = "0b0907", button = "3a2a14", buttonEdge = "8a6d2f",
    accent = "ffd100", gold = "ffd100", hint = "b9a97f", divider = "4a3b1f", text = "ffffff",
    font = Theme.fontFiles.game, fontBold = Theme.fontFiles.game, border = "round",
  },
}

-- The window look for a skin (a label such as "Blizzard", an id, or nil):
-- { id, colors = { name = {r, g, b, 1} }, font, fontBold, border }.
function Theme.optionsLook(skin)
  local id = type(skin) == "string" and string.lower(skin) or nil
  local key = (id == "blizzard" or id == "graphite") and id or "modern"
  local def = OPTIONS_LOOKS[key]
  local colors = {}
  for name, hex in pairs(def) do
    if name ~= "font" and name ~= "fontBold" and name ~= "border" then
      local r, g, b = Theme.hexToRGB(hex)
      colors[name] = { r, g, b, 1 }
    end
  end
  return { id = key, colors = colors, font = def.font, fontBold = def.fontBold, border = def.border }
end

-- What the action bars draw differently from Theme.skins (AnotherBars
-- v0.1.0): the Blizzard skin keeps Blizzard's own button art (native, the
-- bars' Look.native) and its own palette. Read with Theme.barSkin. A false
-- value takes the key away: the unit frames' game art (stone panel, art
-- rings, number font, ...) is not part of the bars' look.
Theme.barSkins = {
  blizzard = { native = true, border = "native", buttons = "flat", lines = "plain",
    ringShades = { 0.35, 1, 1 }, palette = "blizzardBars", panelArt = false, ringArt = false,
    numberFont = false, gameIcons = false, castSpark = false, barTexture = false, xpPips = false },
}

-- The skin entry the action bars draw in for skin `id`: a new table, the
-- unit skin with Theme.barSkins[id] laid over it (false clears a key); nil
-- for an unknown id.
function Theme.barSkin(id)
  local base = id ~= nil and Theme.skins[id]
  if not base then return nil end
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  for k, v in pairs(Theme.barSkins[id] or {}) do
    if v == false then out[k] = nil else out[k] = v end
  end
  return out
end

-- The art ring of a skin (a Theme.ringArts entry), nil for line rings.
-- kind: "map" for the round minimap, else the button ring.
function Theme.ringArtOf(skin, kind)
  if not (skin and skin.ringArt) then return nil end
  return Theme.ringArts[kind or skin.ringArt] or Theme.ringArts.button
end

-- Pure. The x offsets (px from the row's left) of the pips that split a
-- bar of width `w` into `count` equal parts (the game's XP bar look): count
-- - 1 offsets, rounded; none for a count below 2 or nil.
function Theme.pipOffsets(w, count)
  local out = {}
  if type(count) ~= "number" or count < 2 then return out end
  for i = 1, count - 1 do out[i] = math.floor(w * i / count + 0.5) end
  return out
end

-- The font of numbers of a skin: its numberFont, else its font.
function Theme.numberFontOf(skin)
  return (skin and skin.numberFont) or Theme.fontOf(skin)
end

-- The palette of a skin (a Theme.skins entry); leather for nil or unknown.
-- A skin with a fillColor / fillAlpha (Core/LookRules.lua: Background and
-- opacity overrides) gets the palette with panelTint recoloured / scaled
-- (and the stone's tint scaled), built once per palette and values.
local derived = setmetatable({}, { __mode = "k" })
function Theme.colorsOf(skin)
  local base = (skin and Theme.palettes[skin.palette]) or Theme.colors
  if not (skin and (skin.fillColor or skin.fillAlpha)) then return base end
  local fc, fa = skin.fillColor, skin.fillAlpha
  local key = table.concat({ fc and fc[1] or "", fc and fc[2] or "", fc and fc[3] or "", fa or "" }, "|")
  derived[base] = derived[base] or {}
  local hit = derived[base][key]
  if hit then return hit end
  local out = {}
  for k, v in pairs(base) do out[k] = v end
  local tint = base.panelTint
  out.panelTint = { fc and fc[1] or tint[1], fc and fc[2] or tint[2], fc and fc[3] or tint[3], (tint[4] or 1) * (fa or 1) }
  -- stone art on a palette without a stone tint (Modern's): the game's dark tint
  local art = base.panelArtTint or (skin.panelArt and { 0.42, 0.38, 0.34, 0.94 })
  if art then out.panelArtTint = { art[1], art[2], art[3], (art[4] or 1) * (fa or 1) } end
  derived[base][key] = out
  return out
end

-- The font file of a skin; the game font for nil or none.
function Theme.fontOf(skin)
  return (skin and skin.font) or Theme.fontFiles.game
end

-- How the styles shade the theme colors: the dark edge lines, the groove's
-- dark / light line, the raised buttons' light / dark edge, how far Plain
-- moves a line color toward grey and the panel, the sunken list fill.
Theme.skinScales = {
  edgeDark = 0.2, edgeLight = 1.7, grooveDark = 0.3, grooveLight = 2.0, grooveLightAlpha = 0.55,
  raisedLight = 3.5, raisedDark = 0.3, plainMix = 0.5, listBox = 0.5,
}

-- The active picks; the options write them with Theme.setStyle.
Theme.style = { border = "round", buttons = "bronze", lines = "gold", listBox = false }

function Theme.skin(id)
  return Theme.skins[id]
end

-- Stores one pick; false (nothing stored) for an unknown part or value.
function Theme.setStyle(part, value)
  if part == "listBox" then
    if type(value) ~= "boolean" then return false end
    Theme.style.listBox = value
    return true
  end
  local list = Theme.skinParts[part]
  if not list then return false end
  for _, v in ipairs(list) do
    if v == value then
      Theme.style[part] = value
      return true
    end
  end
  return false
end

-- The SetBackdrop table of a window (the fill: skin.panelArt when the skin
-- has one, else a flat tile): Round keeps the tooltip edge; the
-- other borders are drawn as lines (Theme.edgeRects), so the fill reaches
-- the frame's edge.
function Theme.backdropSpec(border, skin)
  local S = Theme.sizes
  local bg, tileSize = (skin and skin.panelArt) or Theme.textures.parchment, S.backdropTile
  if border == "round" then
    local inset = S.backdropInset
    return { bgFile = bg, edgeFile = Theme.textures.frameBorder, tile = true, tileSize = tileSize,
      edgeSize = S.backdropEdge, insets = { left = inset, right = inset, top = inset, bottom = inset } }
  end
  if border == "rounded" then
    local inset = S.roundedInset
    return { bgFile = bg, edgeFile = Theme.textures.skinRounded, tile = true, tileSize = tileSize,
      edgeSize = S.roundedEdge, insets = { left = inset, right = inset, top = inset, bottom = inset } }
  end
  return { bgFile = bg, tile = true, tileSize = tileSize,
    insets = { left = 0, right = 0, top = 0, bottom = 0 } }
end

-- The line rectangles of a border: inset (px from the frame edge) and shade
-- (a factor on the border color). Round has none (the backdrop edge).
function Theme.edgeRects(border)
  local d, l = Theme.skinScales.edgeDark, Theme.skinScales.edgeLight
  if border == "thin" then return { { inset = 0, shade = d }, { inset = 1, shade = 1 } } end
  if border == "bevel" then
    return { { inset = 0, shade = d }, { inset = 1, shade = l }, { inset = 2, shade = 1 },
      { inset = 3, shade = 1 }, { inset = 4, shade = d } }
  end
  return {}
end

-- The ring line shades (outside in) of a skin: its own ringShades, the soft
-- round edge for Round, else the shades of its border lines. Classic for nil.
function Theme.ringShades(skin)
  skin = skin or Theme.skins.classic
  if skin.ringShades then return skin.ringShades end
  if skin.border == "round" then return Theme.ringRoundShades end
  local list = {}
  for i, r in ipairs(Theme.edgeRects(skin.border)) do list[i] = r.shade end
  -- a border without lines (None) still keeps a 1 px portrait ring
  if #list == 0 then list[1] = 1 end
  return list
end

-- Pure. `a` moved toward `b` by t (0..1); alpha of `a`.
function Theme.mix(a, b, t)
  local function m(i) return a[i] + (b[i] - a[i]) * t end
  return { m(1), m(2), m(3), a[4] or 1 }
end

-- The colors of a styled line in `lines` style: the main line and, for
-- Groove, the light line under it. Plain takes the line color halfway to grey
-- (losing the gold) and then halfway to the panel. Alpha kept.
local GREY = { 0.5, 0.5, 0.5 }
function Theme.lineColors(lines, color, panel)
  local k = Theme.skinScales
  if lines == "groove" then
    return Theme.scaleColor(color, k.grooveDark), Theme.scaleColor(color, k.grooveLight)
  elseif lines == "plain" then
    return Theme.mix(Theme.mix(color, GREY, k.plainMix), panel, k.plainMix), nil
  end
  return color, nil
end

-- WCAG 2 contrast ratio (1..21) between two sRGB colors (components 0..1).
local function linear(c)
  if c <= 0.03928 then return c / 12.92 end
  return ((c + 0.055) / 1.055) ^ 2.4
end
local function luminance(r, g, b)
  return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
end
function Theme.contrast(r1, g1, b1, r2, g2, b2)
  local x, y = luminance(r1, g1, b1), luminance(r2, g2, b2)
  if x < y then x, y = y, x end
  return (x + 0.05) / (y + 0.05)
end

-- Text on a colored fill: `color` when it stands out enough
-- (Theme.MIN_TEXT_CONTRAST), else a near-black or white text, whichever
-- reads better on `fill`. `dim`: the dimmed variant (a disabled button).
Theme.MIN_TEXT_CONTRAST = 3
local DARK, LIGHT = { 0.08, 0.06, 0.04, 1 }, { 1, 1, 1, 1 }
local DARK_DIM, LIGHT_DIM = { 0.08, 0.06, 0.04, 0.55 }, { 1, 1, 1, 0.55 }
function Theme.readableOn(color, fill, dim)
  local r, g, b = fill[1], fill[2], fill[3]
  if Theme.contrast(color[1], color[2], color[3], r, g, b) >= Theme.MIN_TEXT_CONTRAST then return color end
  local dark = Theme.contrast(DARK[1], DARK[2], DARK[3], r, g, b) >= Theme.contrast(1, 1, 1, r, g, b)
  if dim then return dark and DARK_DIM or LIGHT_DIM end
  return dark and DARK or LIGHT
end

ns.Theme = Theme

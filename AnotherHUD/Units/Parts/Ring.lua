local ADDON, ns = ...

-- The portrait ring: the skin's border lines bent into a circle as a stack of
-- tinted discs (disc i, 0-based, has diameter dia - 2*i; each smaller disc
-- leaves a 1 px line of the one under it), the round portrait on top,
-- and the level badge (a small disc stack with the panel fill and a
-- gold number). Plain frames and textures, nothing secure.
ns.Units = ns.Units or {}
ns.Units.Parts = ns.Units.Parts or {}

local unpack = unpack or rawget(table, "unpack")

local Ring = {}
Ring.__index = Ring

local function tint(tex, c)
  tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
end

-- The ring line shades (outside in) of a skin (Theme.ringShades).
local function shades(skin)
  return ns.Theme.ringShades(skin)
end

local function disc(frame, layer, sub)
  local t = frame:CreateTexture(nil, layer, nil, sub)
  t:SetTexture(ns.Theme.textures.disc)
  return t
end

-- Centers `tex` (size dia) on (x, y) frame pixels of `frame`.
local function place(tex, frame, x, y, dia)
  tex:ClearAllPoints()
  tex:SetPoint("CENTER", frame, "TOPLEFT", x, -y)
  tex:SetSize(dia, dia)
end

function Ring.create(parent)
  local T = ns.Theme
  local frame = CreateFrame("Frame", nil, parent)
  frame:SetAllPoints(parent)
  frame:SetFrameLevel((parent:GetFrameLevel() or 0) + 5)
  local self = setmetatable({ frame = frame, parent = parent, lines = {}, badgeLines = {},
    shades = {} }, Ring)

  self.shadow = disc(frame, "BACKGROUND", 0)
  self.portrait = frame:CreateTexture(nil, "ARTWORK")
  -- UNVERIFIED (check in client): a MaskTexture with the disc file clips the
  -- square portrait to a circle.
  self.mask = frame:CreateMaskTexture()
  self.mask:SetTexture(T.textures.disc, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
  self.mask:SetAllPoints(self.portrait)
  self.portrait:AddMaskTexture(self.mask)

  local badge = CreateFrame("Frame", nil, frame)
  badge:SetAllPoints(frame)
  badge:SetFrameLevel((frame:GetFrameLevel() or 0) + 1)
  self.badge = badge
  self.badgeFill = disc(badge, "ARTWORK", 0)
  self.level = badge:CreateFontString(nil, "OVERLAY")
  ns.Fonts.apply(self.level, nil, T.sizes.unit.badgeFont)
  self.level:SetJustifyH("CENTER")
  return self
end

-- The game's art ring (skins with ringArt): one texture `art` on `frame`
-- (made on demand) centered on (x, y) at `dia`, the part of the file the
-- ring takes; returns the diameter left inside it. Hidden (and dia
-- returned) for a skin without art.
local function artRing(holder, key, frame, layer, x, y, dia, skin, kind)
  local art = ns.Theme.ringArtOf(skin, kind)
  local tex = holder[key]
  if not art then
    if tex then tex:Hide() end
    return nil
  end
  if not tex then
    tex = frame:CreateTexture(nil, layer, nil, 7)
    holder[key] = tex
  end
  tex:SetTexture(art.file)
  local c = art.coords
  tex:SetTexCoord(c[1], c[2], c[3], c[4])
  place(tex, frame, x, y, dia)
  tex:Show()
  return dia * art.inner, art
end

-- The tint of an art ring for a ring color: the art's own gold (white) for
-- the palette's gold (elite), desaturated silver for the rare silver, else
-- a slightly dimmed gold.
local function artTint(tex, color, colors)
  local T = ns.Theme
  local rare = T.unitColors.rare
  local same = function(a, b) return a and b and a[1] == b[1] and a[2] == b[2] and a[3] == b[3] end
  if same(color, rare) then
    tex:SetDesaturated(true)
    tex:SetVertexColor(1, 1, 1, 1)
  elseif same(color, colors.gold) then
    tex:SetDesaturated(false)
    tex:SetVertexColor(1, 1, 1, 1)
  else
    tex:SetDesaturated(false)
    tex:SetVertexColor(0.82, 0.74, 0.62, 1)
  end
end

-- Shows `n` discs of `list` (made on demand on `frame`), hides the rest.
local function stack(list, frame, n)
  for i = 1, n do
    list[i] = list[i] or disc(frame, "BORDER", math.min(7, i - 1))
    list[i]:Show()
  end
  for i = n + 1, #list do list[i]:Hide() end
end

-- Paints with the skin's palette; ring / badge colors from setColors, else
-- the palette's border.
function Ring:paint()
  local T = ns.Theme
  local colors = T.colorsOf(self.skin)
  local ringColor = self.ringColor or colors.panelBorder
  local badgeColor = self.badgeColor or ringColor
  for i, k in ipairs(self.shades) do
    tint(self.lines[i], T.scaleColor(ringColor, k))
    tint(self.badgeLines[i], T.scaleColor(badgeColor, k))
  end
  if self.art then artTint(self.art, ringColor, colors) end
  if self.badgeArt then artTint(self.badgeArt, badgeColor, colors) end
  tint(self.shadow, T.unitColors.ringShadow)
  -- the art's own fill disc is drawn untinted
  if self.badgeArtFill then self.badgeFill:SetVertexColor(1, 1, 1, 1) else tint(self.badgeFill, colors.panelTint) end
  local g = colors.gold
  self.level:SetTextColor(g[1], g[2], g[3], g[4] or 1)
end

-- opts = { skin } (a Theme.skins entry; Classic when missing).
function Ring:layout(L, opts)
  local T = ns.Theme
  local frame, r = self.frame, L.ring
  -- No portrait (UnitLayout `portrait = false`): ring and badge go.
  if not r then
    frame:Hide()
    return
  end
  frame:Show()
  local skin = (opts and opts.skin) or T.skins.classic
  -- opts.art: the art ring kind ("map" for the round minimap)
  local inner, art = artRing(self, "art", frame, "BORDER", r.cx, r.cy, r.dia, skin, opts and opts.art)
  -- an art ring replaces the line discs
  local list = art and {} or shades(skin)
  local n = #list
  self.skin, self.shades = skin, list
  ns.Fonts.apply(self.level, opts and opts.text or ns.Fonts.style(skin), T.sizes.unit.badgeFont)

  place(self.shadow, frame, r.cx, r.cy, (inner or r.dia) + 2)
  stack(self.lines, frame, n)
  for i = 1, n do place(self.lines[i], frame, r.cx, r.cy, r.dia - 2 * (i - 1)) end
  -- The portrait fills the innermost disc's inside (or the art ring's);
  -- its soft edge blends into the innermost line.
  place(self.portrait, frame, r.cx, r.cy, inner or (r.dia - 2 * n))

  stack(self.badgeLines, self.badge, n)
  local b = L.badge
  if b then
    for i = 1, n do place(self.badgeLines[i], self.badge, b.cx, b.cy, b.size - 2 * (i - 1)) end
    local bInner, bArt = artRing(self, "badgeArt", self.badge, "BORDER", b.cx, b.cy, b.size, skin)
    place(self.badgeFill, self.badge, b.cx, b.cy, bInner or (b.size - 2 * n))
    self.badgeFill:SetTexture((bArt and bArt.fill) or T.textures.disc)
    self.badgeArtFill = bArt and bArt.fill and true or nil
    self.level:ClearAllPoints()
    self.level:SetPoint("CENTER", self.badge, "TOPLEFT", b.cx, -b.cy)
    self.badge:Show()
  else
    self.badge:Hide()
  end
  self:paint()
end

-- ringColor, badgeColor: color tables (Core/UnitColor.lua UnitColor.ring);
-- nil: the skin palette's border.
function Ring:setColors(ringColor, badgeColor)
  self.ringColor = ringColor
  self.badgeColor = badgeColor or ringColor
  self:paint()
end

-- UNVERIFIED (check in client): SetPortraitTexture(tex, unit, true) for a
-- unit whose identity is secret (instances) draws without a Lua error.
function Ring:setUnit(unit)
  self.unit = unit
  if unit then SetPortraitTexture(self.portrait, unit, true) end
end

-- fmt, args from UnitText.level; the level may be secret and only travels on.
-- UNVERIFIED (check in client): SetFormattedText with a secret "%d" argument.
function Ring:setLevel(fmt, args)
  if not fmt or fmt == "" then
    self.level:SetText("")
  else
    self.level:SetFormattedText(fmt, unpack(args or {}))
  end
end

-- The line shades of a skin, shared with Role, Badge (its badge uses the same lines).
Ring.shadesOf = shades
-- The art ring helpers, shared with Role and Badge.
Ring.artRing = artRing
Ring.artTint = artTint
Ring.disc = disc
Ring.place = place

ns.Units.Parts.Ring = Ring

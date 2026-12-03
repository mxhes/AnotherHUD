local ADDON, ns = ...

-- A small round minimap button in the level badge look (approved mockup 7):
-- the skin's border lines as a stack of tinted discs, the panel fill inside
-- them and a gold icon in the middle; an optional gold glow behind it (the
-- calendar's pending invites). Plain frames and textures, nothing secure.
ns.Map = ns.Map or {}

local Badge = {}
Badge.__index = Badge

local function tint(tex, c, alpha)
  tex:SetVertexColor(c[1], c[2], c[3], alpha or c[4] or 1)
end

function Badge.create(parent)
  local T = ns.Theme
  local Ring = ns.Units.Parts.Ring
  local button = CreateFrame("Button", nil, parent)
  local self = setmetatable({ button = button, lines = {} }, Badge)
  self.glow = button:CreateTexture(nil, "BACKGROUND")
  self.glow:SetTexture(T.textures.glow)
  -- UNVERIFIED (check in client): SetTextureSliceMargins on a texture.
  local s = T.sizes.unit.glowSlice
  pcall(self.glow.SetTextureSliceMargins, self.glow, s, s, s, s)
  self.glow:Hide()
  self.fill = Ring.disc(button, "ARTWORK", 0)
  self.icon = button:CreateTexture(nil, "OVERLAY")
  return self
end

-- size: the badge diameter; skin: a Theme.skins entry.
function Badge:layout(size, skin)
  local T = ns.Theme
  local Ring = ns.Units.Parts.Ring
  local button = self.button
  local c = size / 2
  button:SetSize(size, size)
  skin = skin or T.skins.classic
  local colors = T.colorsOf(skin)
  -- the game's button ring (Blizzard) replaces the line discs
  local inner, art = Ring.artRing(self, "art", button, "BORDER", c, c, size, skin)
  local shades = art and {} or Ring.shadesOf(skin)
  local n = #shades
  for i = 1, n do
    self.lines[i] = self.lines[i] or Ring.disc(button, "BORDER", math.min(7, i - 1))
    Ring.place(self.lines[i], button, c, c, size - 2 * (i - 1))
    tint(self.lines[i], T.scaleColor(colors.panelBorder, shades[i]))
    self.lines[i]:Show()
  end
  for i = n + 1, #self.lines do self.lines[i]:Hide() end
  Ring.place(self.fill, button, c, c, inner or (size - 2 * n))
  if art then
    Ring.artTint(self.art, colors.gold, colors)
    self.fill:SetTexture(art.fill or T.textures.disc)
    if art.fill then self.fill:SetVertexColor(1, 1, 1, 1) else tint(self.fill, colors.panelTint) end
  else
    self.fill:SetTexture(T.textures.disc)
    tint(self.fill, colors.panelTint)
  end
  -- skins with gameIcons (Blizzard): the game icon in full color, round,
  -- filling the ring's inside; else our symbol in gold
  local game = skin.gameIcons and self.gameIcon
  local icon = game and (inner or size) or size * T.sizes.minimap.badgeIcon
  self.icon:ClearAllPoints()
  self.icon:SetPoint("CENTER", button, "CENTER", 0, 0)
  self.icon:SetSize(icon, icon)
  if game then
    self.icon:SetTexture(self.gameIcon)
    self.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    self.icon:SetVertexColor(1, 1, 1, 1)
    self.iconMask = self.iconMask or button:CreateMaskTexture()
    self.iconMask:SetTexture(T.textures.disc, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    self.iconMask:SetAllPoints(self.icon)
    if not self.masked then
      self.icon:AddMaskTexture(self.iconMask)
      self.masked = true
    end
  else
    self.icon:SetTexture(self.iconFile)
    self.icon:SetTexCoord(0, 1, 0, 1)
    if self.masked then
      self.icon:RemoveMaskTexture(self.iconMask)
      self.masked = false
    end
    tint(self.icon, self.iconColor or colors.gold)
  end
  local g = size + 2 * T.sizes.minimap.glow
  self.glow:ClearAllPoints()
  self.glow:SetPoint("CENTER", button, "CENTER", 0, 0)
  self.glow:SetSize(g, g)
  tint(self.glow, colors.gold)
end

-- file: our symbol; gameIcon: the game icon shown instead on skins with
-- gameIcons (Theme.gameIcons), optional.
function Badge:setIcon(file, gameIcon)
  self.iconFile, self.gameIcon = file, gameIcon
  self.icon:SetTexture(file)
end

-- The icon tint used by layout (gold when not set).
function Badge:setIconColor(color)
  self.iconColor = color
end

function Badge:setGlow(on)
  if on then self.glow:Show() else self.glow:Hide() end
end

ns.Map.Badge = Badge

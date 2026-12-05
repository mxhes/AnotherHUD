local ADDON, ns = ...

-- The approved proc glow (APPROVED.md §9, the gold pulse of §4 drawn
-- smooth): one pre-drawn picture (Theme.textures.halo, tools/render_glow.py)
-- with a rounded 2 px line (tinted the skin's glow color) 3-5 px outside the button, a soft glow
-- outside and inside it. Cut into nine parts so it fits any button size: the
-- four corners stay as drawn, the edges stretch, the middle is left out. It
-- breathes in brightness only (55% to 100%, 1.1 s per cycle); no size change,
-- so the edges stay sharp. Also the aimed slot of a radial menu ring. Our own
-- frame on top of the button; Blizzard's spell alert is set to alpha 0 while
-- ours shows.
ns.Skin = ns.Skin or {}
local Glow = {}
Glow.__index = Glow

-- Checked in the client: SetTexCoord on our textures; a TGA with
-- alpha tinted by SetVertexColor; an Alpha animation with BOUNCE.
function Glow.attach(button, level)
  local T, D = ns.Theme, ns.Skin.Draw
  local g = T.button.glow
  local frame = CreateFrame("Frame", nil, button)
  frame:SetFrameLevel(level or 1)
  local m, n = g.texMargin, 1 - g.texMargin
  local parts = {}
  -- one part: texture coordinates left, right, top, bottom
  local function part(l, r, t, b)
    local tex = frame:CreateTexture(nil, "ARTWORK")
    tex:SetTexture(T.textures.halo)
    D.tint(tex, ns.Look.colors().glow, 1)
    tex:SetTexCoord(l, r, t, b)
    parts[#parts + 1] = tex
    return tex
  end
  local function corner(point, l, r, t, b)
    local tex = part(l, r, t, b)
    tex:SetSize(g.slice, g.slice)
    tex:SetPoint(point, frame, point, 0, 0)
    return tex
  end
  local tl = corner("TOPLEFT", 0, m, 0, m)
  local tr = corner("TOPRIGHT", n, 1, 0, m)
  local bl = corner("BOTTOMLEFT", 0, m, n, 1)
  local br = corner("BOTTOMRIGHT", n, 1, n, 1)
  -- the edges between the corners (the middle stays empty)
  local function edge(a, b, l, r, t, bt)
    local tex = part(l, r, t, bt)
    tex:SetPoint("TOPLEFT", a[1], a[2], 0, 0)
    tex:SetPoint("BOTTOMRIGHT", b[1], b[2], 0, 0)
  end
  edge({ tl, "TOPRIGHT" }, { tr, "BOTTOMLEFT" }, m, n, 0, m)
  edge({ bl, "TOPRIGHT" }, { br, "BOTTOMLEFT" }, m, n, n, 1)
  edge({ tl, "BOTTOMLEFT" }, { bl, "TOPRIGHT" }, 0, m, m, n)
  edge({ tr, "BOTTOMLEFT" }, { br, "TOPRIGHT" }, n, 1, m, n)

  local group = frame:CreateAnimationGroup()
  group:SetLooping("BOUNCE")
  local alpha = group:CreateAnimation("Alpha")
  alpha:SetFromAlpha(g.alphaLow)
  alpha:SetToAlpha(g.alphaHigh)
  alpha:SetDuration(g.period / 2)
  frame:Hide()
  local glow = setmetatable({ frame = frame, group = group, button = button, parts = parts }, Glow)
  Glow.place(glow, 0)
  return glow
end

-- The proc glow for the active skin: in a native skin (Blizzard) Blizzard's
-- proc flipbook when the client has it (Skin/ProcFlipbook.lua), else the
-- smooth pulse in the skin's glow color.
function Glow.attachFor(button, level)
  local F = ns.Skin.ProcFlipbook
  if ns.Look.native() and F and F.available() then
    -- a client without the FlipBook animation: the pulse instead
    local ok, glow = pcall(F.attach, button, level)
    if ok and glow then return glow end
  end
  return Glow.attach(button, level)
end

-- Tints the glow in the active skin's glow color (after a skin switch).
-- A flipbook keeps Blizzard's colors.
function Glow.paint(glow)
  if glow.kind == "flipbook" then return end
  local D = ns.Skin.Draw
  for _, tex in ipairs(glow.parts) do D.tint(tex, ns.Look.colors().glow, 1) end
end

-- Places the glow around the button shrunk by `inset` px on every side (at
-- padding 0 the icon's edge, so the line sits 3-5 px out from the icon).
function Glow.place(glow, inset)
  if glow.kind == "flipbook" then return end
  local g = ns.Theme.button.glow
  local pad = g.out + g.outer - (inset or 0)
  local frame, button = glow.frame, glow.button
  frame:ClearAllPoints()
  frame:SetPoint("TOPLEFT", button, "TOPLEFT", -pad, pad)
  frame:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", pad, -pad)
end

function Glow:show()
  local alert = ns.Skin.Blizzard.spellAlert(self.button)
  if alert then alert:SetAlpha(0) end
  if self.on then return end
  self.on = true
  self.frame:Show()
  self.group:Play()
end

function Glow:hide()
  if not self.on then return end
  self.on = false
  self.group:Stop()
  self.frame:Hide()
end

ns.Skin.Glow = Glow

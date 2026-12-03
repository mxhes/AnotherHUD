local ADDON, ns = ...

-- Pure geometry of a unit frame, from the approved mockups (layout "overhang").
-- All values are frame pixels from the TOPLEFT, y growing down.
local UnitLayout = {}

local function round(x) return math.floor(x + 0.5) end

-- Width of a skin's border: its line count; Round has a soft 4 px edge,
-- Rounded (Modern) a 1 px line drawn by its backdrop strip.
function UnitLayout.edgeWidth(border)
  if border == "round" then return 4 end
  if border == "rounded" then return 1 end
  return #ns.Theme.edgeRects(border)
end

-- o = { w, h, powerH, portraitScale (percent), mirror, edge, badge (px or nil),
--   fontSize, role (role badge / glyph), crown (leader crown), portrait (false:
--   no ring; the bars fill the frame and the level / role move before the name) }
-- L.w, L.h repeat the frame size (parts anchor right-side points to it).
-- The bars sit flush against the border (no fill strip between them).
-- Without the portrait: no L.ring / L.badge / L.role; L.inlineLevel and
-- L.roleGlyph say the name carries the level / role glyph; the crown sits on
-- the top edge above the start of the name.
function UnitLayout.frame(o)
  local w, h, edge = o.w, o.h, o.edge
  local powerH = o.powerH or 0
  local portrait = o.portrait ~= false
  local S = ns.Theme.sizes.unit
  local L = { w = w, h = h }
  local dia = 0

  local bottom = h - edge
  if portrait then
    local ps = (o.portraitScale or 100) / 100
    dia = round(h * 1.25 * ps)
    local cx = round(dia * 0.32)
    if o.mirror then
      L.bars = { left = edge, right = w - cx - dia / 2 - 2 }
      L.ring = { dia = dia, cx = w - cx, cy = h / 2 }
    else
      L.bars = { left = cx + dia / 2 + 2, right = w - edge }
      L.ring = { dia = dia, cx = cx, cy = h / 2 }
    end
  else
    L.bars = { left = edge, right = w - edge }
  end

  if powerH > 0 then
    L.power = { top = bottom - powerH, bottom = bottom }
    L.health = { top = edge, bottom = L.power.top - 1 }
  else
    L.health = { top = edge, bottom = bottom }
  end

  if portrait then
    if o.badge then
      local dx = 0.33 * dia
      L.badge = { size = o.badge, cx = L.ring.cx + (o.mirror and -dx or dx), cy = L.ring.cy + 0.36 * dia }
    end
    if o.role then
      local dx = 0.33 * dia
      L.role = { size = S.roleBadge, cx = L.ring.cx + (o.mirror and dx or -dx), cy = L.ring.cy + 0.33 * dia }
    end
    if o.crown then
      L.crown = { size = S.crown, cx = L.ring.cx, top = L.ring.cy - dia / 2 - S.crownLift }
    end
  else
    if o.badge then L.inlineLevel = true end
    if o.role then L.roleGlyph = true end
    if o.crown then
      local from = edge + 5 + S.crown / 2
      L.crown = { size = S.crown, cx = o.mirror and w - from or from, top = -round(S.crown / 2) }
    end
  end

  if powerH >= 9 then L.powerText = { size = math.min(10, powerH - 3) } end
  L.below = round(math.max(8, h / 2 + dia / 2 - h + 6))
  return L
end

-- Icons per row and how many of `count` show.
function UnitLayout.auras(width, size, gap, rows, count)
  local perRow = math.max(1, math.floor((width + gap) / (size + gap)))
  return perRow, math.min(count, perRow * rows)
end

ns.UnitLayout = UnitLayout

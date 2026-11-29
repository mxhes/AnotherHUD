local ADDON, ns = ...

-- Pure tooltip rules (Misc/Tooltip.lua): where the default-anchored game
-- tooltip goes and its scale. Plain Lua, no client calls.
local TooltipRules = {}

local MIN_SCALE, MAX_SCALE = 0.5, 1.5
local DEFAULT_POINT = "BOTTOMRIGHT"

local function num(v)
  return ns.Util.isNumber(v) and v or 0
end

-- o = { pin, x, y, point }. Pinned: { mode = "cursor", x, y } (non-numbers
-- count as 0). Else: { mode = "point", point } with the anchor frame's
-- point (BOTTOMRIGHT when unknown), so the tooltip grows away from the
-- nearest screen edge.
function TooltipRules.anchor(o)
  o = o or {}
  if o.pin == true then return { mode = "cursor", x = num(o.x), y = num(o.y) } end
  local point = type(o.point) == "string" and o.point ~= "" and o.point or DEFAULT_POINT
  return { mode = "point", point = point }
end

-- A Scale option (percent) as a SetScale factor, clamped to 0.5..1.5;
-- 1 for anything but a number.
function TooltipRules.scale(pct)
  if not ns.Util.isNumber(pct) then return 1 end
  local s = pct / 100
  if s < MIN_SCALE then return MIN_SCALE end
  if s > MAX_SCALE then return MAX_SCALE end
  return s
end

ns.TooltipRules = TooltipRules

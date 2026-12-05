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

-- r, g, b of class `classFile` in `colors` (RAID_CLASS_COLORS), or nil for
-- a missing class or a color that is not three numbers.
function TooltipRules.classColor(classFile, colors)
  if type(classFile) ~= "string" or type(colors) ~= "table" then return nil end
  local c = colors[classFile]
  if type(c) ~= "table" or not (ns.Util.isNumber(c.r) and ns.Util.isNumber(c.g) and ns.Util.isNumber(c.b)) then
    return nil
  end
  return c.r, c.g, c.b
end

-- What a unit tooltip shows for the unit's target: nil without a target
-- (`hasTarget` must be exactly true), "you" when the target is the player,
-- else "other". Booleans only: the target's name is a client value that may
-- be secret, so it is never compared or formatted here, only handed to the
-- tooltip (Misc/Tooltip.lua).
function TooltipRules.targetKind(hasTarget, isPlayer)
  if hasTarget ~= true then return nil end
  if isPlayer == true then return "you" end
  return "other"
end

-- Returns "<" .. guild .. "> - " .. rank when both are non-empty strings, else nil.
function TooltipRules.guildLine(guild, rank)
  if type(guild) ~= "string" or guild == "" then return nil end
  if type(rank) ~= "string" or rank == "" then return nil end
  return "<" .. guild .. "> - " .. rank
end

-- Returns string.format("ID %d", id) for a positive whole number, formatted without decimals, else nil.
function TooltipRules.idLine(id)
  if not ns.Util.isNumber(id) then return nil end
  if id <= 0 or id ~= math.floor(id) then return nil end
  return string.format("ID %d", id)
end

ns.TooltipRules = TooltipRules

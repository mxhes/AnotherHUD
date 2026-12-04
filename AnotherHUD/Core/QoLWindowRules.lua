local ADDON, ns = ...

-- Pure rules for the QoL windows (Blizzard windows moved through an Edit
-- Mode box of ours): where a window's box starts. Plain Lua, no client
-- calls.
local QoLWindowRules = {}

-- Offset between the start spots of two windows in a row.
local STEP = 24

-- The start spot of the i-th window (1-based, its place in the catalog's
-- "windows" group): down and right from the screen centre in steps, so the
-- boxes don't sit on top of each other.
function QoLWindowRules.cascade(i)
  local n = i - 1
  return { point = "CENTER", x = n * STEP, y = -n * STEP }
end

local function round(v)
  return math.floor(v + 0.5)
end

-- Where a window dropped by its title bar puts its box: the window's centre
-- relative to the parent's centre, in whole pixels. `rect` is
-- { left, bottom, width, height } in the parent's units; nil gives nil.
function QoLWindowRules.dropPosition(rect, parentW, parentH)
  if type(rect) ~= "table" then return nil end
  local cx = rect.left + rect.width / 2
  local cy = rect.bottom + rect.height / 2
  return { point = "CENTER", x = round(cx - parentW / 2), y = round(cy - parentH / 2) }
end

ns.QoLWindowRules = QoLWindowRules

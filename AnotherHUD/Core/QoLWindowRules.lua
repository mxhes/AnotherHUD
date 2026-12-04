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

ns.QoLWindowRules = QoLWindowRules

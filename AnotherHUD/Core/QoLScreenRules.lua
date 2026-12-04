local ADDON, ns = ...

-- Pure rules for the QoL screen elements (Blizzard frames Edit Mode leaves
-- out): where our Edit Mode box starts, how big it is, what scale it gets.
-- Plain Lua, no client calls.
local QoLScreenRules = {}

local MIN_PERCENT, MAX_PERCENT = 50, 150

local function positive(v)
  return type(v) == "number" and v > 0
end

local function round(v)
  return math.floor(v + 0.5)
end

-- rect = { left, bottom, width, height } in screen units, or nil. Returns an
-- offset from the parent's centre in whole pixels (so the library's Reset
-- Position in the same session matches it exactly), or the
-- fallback (CENTER 0, 0 by default).
function QoLScreenRules.defaultPosition(rect, parentW, parentH, fallback)
  if type(rect) ~= "table" or not positive(rect.width) or not positive(rect.height)
    or type(rect.left) ~= "number" or type(rect.bottom) ~= "number"
    or type(parentW) ~= "number" or type(parentH) ~= "number" then
    return fallback or { point = "CENTER", x = 0, y = 0 }
  end
  return {
    point = "CENTER",
    x = round(rect.left + rect.width / 2 - parentW / 2),
    y = round(rect.bottom + rect.height / 2 - parentH / 2),
  }
end

function QoLScreenRules.size(frameW, frameH, entrySize)
  if positive(frameW) and positive(frameH) then return frameW, frameH end
  return entrySize.w, entrySize.h
end

function QoLScreenRules.scale(percent)
  if type(percent) ~= "number" or percent ~= percent then percent = 100 end
  if percent < MIN_PERCENT then percent = MIN_PERCENT end
  if percent > MAX_PERCENT then percent = MAX_PERCENT end
  return percent / 100
end

ns.QoLScreenRules = QoLScreenRules

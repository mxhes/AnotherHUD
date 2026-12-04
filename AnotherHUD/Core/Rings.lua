local ADDON, ns = ...

-- Pure. The radial menu's ring rules (docs/superpowers/specs/2026-11-29-radial-menu-design.md):
-- slot geometry around a centre, aiming with the cursor, keeping the ring
-- on screen and editing a ring's slot list. Offsets have y up, as in WoW.
local Rings = {}

local function T() return ns.Theme.rings end

-- The ring's radius for n slots: slots plus a gap fit on the circle, never
-- below the minimum radius.
function Rings.radius(n)
  local t = T()
  local r = math.floor(n * (t.slot + t.gap) / (2 * math.pi) + 0.5)
  if r < t.minRadius then r = t.minRadius end
  return r
end

-- The clockwise angle (radians) from the top to slot k of n.
function Rings.wedgeAngle(n, k)
  return (k - 1) * 2 * math.pi / n
end

-- Slot k's offset from the centre: slot 1 at the top, then clockwise.
function Rings.slotPos(n, k, r)
  local a = Rings.wedgeAngle(n, k)
  return r * math.sin(a), r * math.cos(a)
end

-- The slot the cursor points at (dx, dy: cursor minus centre, y up), or nil
-- inside the dead zone or for an empty ring.
function Rings.aim(n, dx, dy)
  if n == 0 then return nil end
  if math.sqrt(dx * dx + dy * dy) < T().deadZone then return nil end
  local best, bestDot = nil, nil
  for k = 1, n do
    local a = Rings.wedgeAngle(n, k)
    local dot = dx * math.sin(a) + dy * math.cos(a)
    if not bestDot or dot > bestDot then best, bestDot = k, dot end
  end
  return best
end

-- Moves the centre inside the screen so the whole ring (radius, half a slot
-- and a 4 px margin) stays visible.
function Rings.clampCentre(x, y, r, screenW, screenH)
  local m = r + T().slot / 2 + 4
  local function clamp(v, size)
    if v > size - m then v = size - m end
    if v < m then v = m end
    return v
  end
  return clamp(x, screenW), clamp(y, screenH)
end

-- Inserts `slot` at `at` (default: the end). False when the ring is full.
function Rings.addSlot(ring, slot, at)
  local slots = ring.slots
  if #slots >= T().maxSlots then return false end
  table.insert(slots, at or (#slots + 1), slot)
  return true
end

function Rings.removeSlot(ring, k)
  return table.remove(ring.slots, k)
end

-- Moves slot k one place earlier (dir -1) or later (dir 1); nothing at the ends.
function Rings.moveSlot(ring, k, dir)
  local slots = ring.slots
  local j = k + dir
  if not slots[k] or j < 1 or j > #slots then return end
  slots[k], slots[j] = slots[j], slots[k]
end

-- Replaces slot k and returns the old one.
function Rings.swapSlot(ring, k, slot)
  local old = ring.slots[k]
  ring.slots[k] = slot
  return old
end

-- A binding key in the hotkey corner's short form: SHIFT- S-, CTRL- C-,
-- ALT- A-, BUTTON4 M4. "" for no key.
function Rings.shortKey(key)
  if type(key) ~= "string" then return "" end
  local s = key:gsub("SHIFT%-", "S-"):gsub("CTRL%-", "C-"):gsub("ALT%-", "A-"):gsub("BUTTON(%d+)", "M%1")
  return s
end

ns.Rings = Rings

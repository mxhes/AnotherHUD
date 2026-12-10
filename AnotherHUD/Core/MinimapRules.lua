local ADDON, ns = ...

-- Pure rules of the minimap: the mask texture and the GetMinimapShape answer
-- of a Shape setting, and the mouse wheel zoom step. No client calls.
local MinimapRules = {}
local Util = ns.Util

-- Square: a plain white texture (square confirmed in the client 2026-11-28).
-- Round: our disc (Theme.textures.disc), the texture the skin ring is drawn
-- with, so the map circle meets the ring. Blizzard's own atlas (the one
-- Forever's minimap sets itself) gave a smaller, off-centre circle in the
-- ring (2026-11-28); it is only put back when the module turns off.
-- Checked in the client: Minimap:SetMaskTexture with an addon
-- texture file gives a round map that fills the frame.
local MASKS = { Square = "Interface\\Buttons\\WHITE8x8" }
MinimapRules.BLIZZARD_MASK = "ui-hud-minimap-frame-generic-mask"

function MinimapRules.mask(shape)
  return MASKS[shape] or ns.Theme.textures.disc
end

-- What GetMinimapShape() answers for a Shape setting.
function MinimapRules.shapeName(shape)
  return shape == "Square" and "SQUARE" or "ROUND"
end

local function plain(v)
  return not Util.isSecret(v) and Util.isNumber(v)
end

-- The zoom after a wheel turn (delta > 0 zooms in, < 0 out), or nil when it
-- would leave 0 .. levels - 1 or an input is not a plain number.
function MinimapRules.zoom(current, delta, levels)
  if not plain(current) or not plain(delta) or not plain(levels) or delta == 0 then return nil end
  local z = current + (delta > 0 and 1 or -1)
  if z < 0 or z > levels - 1 then return nil end
  return z
end

-- The corner slots (mockup 7): x / y side of the frame per slot.
local CORNERS = { mail = { 0, 0 }, queue = { 1, 0 }, container = { 0, 1 }, tracking = { 1, 1 } }

-- The centre of a corner badge in frame pixels from the frame's TOPLEFT
-- (y downwards): inside the corners on Square, on the rim on Round (the
-- inset scales with the map size); nil for an unknown slot or size.
function MinimapRules.corner(slot, shape, size)
  local c = CORNERS[slot]
  if not c or not plain(size) then return nil end
  local S = ns.Theme.sizes.minimap
  local inset = shape == "Square" and S.cornerInset or size * S.roundCorner
  return c[1] == 0 and inset or size - inset, c[2] == 0 and inset or size - inset
end

-- Blizzard's own buttons on or around the map whose names don't start with
-- "Minimap" (never taken into the addon container).
MinimapRules.BLIZZARD_BUTTONS = {
  GameTimeFrame = true, TimeManagerClockButton = true, QueueStatusButton = true,
  ExpansionLandingPageMinimapButton = true, GarrisonLandingPageMinimapButton = true,
  AddonCompartmentFrame = true, GuildInstanceDifficulty = true,
}

-- Whether a frame of this object type and name is an addon's minimap button
-- (the container takes it): a LibDBIcon button, or a named button that wears
-- the usual minimap button art (`hasArt`, see isButtonArt). Unnamed frames,
-- Blizzard's ("Minimap..." in any case, BLIZZARD_BUTTONS), our frames (except
-- the options button AnotherHUDMinimapButton, which the container takes) and map pins
-- are not: pins (Questie, route addons) have no button art and move every
-- frame while the player walks, so taking them in fought their addon each
-- frame (seen in the client 2026-11-29: frame rate dropped while moving).
function MinimapRules.isAddonButton(objectType, name, hasArt)
  if objectType ~= "Button" and objectType ~= "CheckButton" then return false end
  if Util.isSecret(name) or type(name) ~= "string" or name == "" then return false end
  -- our own minimap button goes into the container like any addon's
  if name == "AnotherHUDMinimapButton" then return true end
  if name:lower():find("^minimap") or name:find("^AnotherHUD") then return false end
  if MinimapRules.BLIZZARD_BUTTONS[name] then return false end
  return name:find("^LibDBIcon10_") ~= nil or hasArt == true
end

-- The usual minimap button border and background (file IDs and paths),
-- hidden while a button sits in the container.
-- Checked in the client: GetTexture() answers these file IDs (or
-- paths) for MiniMap-TrackingBorder and UI-Minimap-Background.
local BUTTON_ART = {
  [136430] = true, [136467] = true,
  ["interface\\minimap\\minimap-trackingborder"] = true,
  ["interface\\minimap\\ui-minimap-background"] = true,
}

function MinimapRules.isButtonArt(texture)
  if Util.isSecret(texture) then return false end
  if type(texture) == "string" then texture = texture:lower() end
  return texture ~= nil and BUTTON_ART[texture] == true
end

-- The container panel for n buttons inside a skin edge of `edge` px:
-- { w, h, cells }, cells[i] = { x, y } the i-th button's centre from the
-- panel's TOPLEFT (y downwards), row by row; as wide as the buttons when
-- fewer than a full row, a full row wide when empty.
function MinimapRules.grid(n, edge)
  local S = ns.Theme.sizes.minimap
  local size, gap, pad = S.containerButton, S.containerGap, S.containerPad
  local cols = n > 0 and math.min(n, S.containerCols) or S.containerCols
  local rows = math.max(1, math.ceil(n / cols))
  local inset = edge + pad
  local cells = {}
  for i = 1, n do
    local c, r = (i - 1) % cols, math.floor((i - 1) / cols)
    cells[i] = { inset + c * (size + gap) + size / 2, inset + r * (size + gap) + size / 2 }
  end
  return {
    w = cols * size + (cols - 1) * gap + 2 * inset,
    h = rows * size + (rows - 1) * gap + 2 * inset,
    cells = cells,
  }
end

-- Which side of the map the panel opens on: right when the map's left edge
-- is too close to the screen's left for the panel, left otherwise.
function MinimapRules.panelSide(mapLeft, width, gap)
  if plain(mapLeft) and mapLeft < width + gap then return "RIGHT" end
  return "LEFT"
end

-- "14:05" / "09:05" (military) or "2:05 PM"; "" without plain numbers.
function MinimapRules.clockText(hour, minute, military)
  if not plain(hour) or not plain(minute) then return "" end
  if military then return string.format("%02d:%02d", hour, minute) end
  local suffix = hour < 12 and ns.L["AM"] or ns.L["PM"]
  local h = hour % 12
  if h == 0 then h = 12 end
  return string.format("%d:%02d %s", h, minute, suffix)
end

-- x, y in 0..1 -> "42.1, 65.8"; "" when either is not a plain number or both
-- are 0 (the client's "no position").
function MinimapRules.coordText(x, y)
  if not plain(x) or not plain(y) or (x == 0 and y == 0) then return "" end
  return string.format("%.1f, %.1f", x * 100, y * 100)
end

-- The zone name color of a PvP type (a copy), the normal gold for others.
function MinimapRules.zoneColor(pvpType)
  local colors = ns.Theme.minimapZoneColors
  local c = (type(pvpType) == "string" and colors[pvpType]) or colors.normal
  return { c[1], c[2], c[3] }
end

ns.MinimapRules = MinimapRules

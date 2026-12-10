local h = ...
local fakes = dofile("tests/fakes.lua")

local function load()
  return h.load({ "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/MinimapRules.lua" })
end

h.test("clock text, 24 h and 12 h", function()
  local R = load().MinimapRules
  h.eq(R.clockText(14, 5, true), "14:05")
  h.eq(R.clockText(14, 5, false), "2:05 PM")
  h.eq(R.clockText(0, 0, false), "12:00 AM")
  h.eq(R.clockText(12, 0, false), "12:00 PM")
  -- Blizzard's 24 h clock pads the hour
  h.eq(R.clockText(0, 7, true), "00:07")
  h.eq(R.clockText(9, 5, true), "09:05")
  h.eq(R.clockText(nil, 5, true), "")
end)

h.test("AM and PM have German texts", function()
  local strings
  local fake = { Locale = { register = function(_, s) strings = s end } }
  local chunk = assert(loadfile("AnotherHUD/Locales/deDE.lua"))
  chunk("AnotherHUD", fake)
  h.eq(type(strings["AM"]), "string", "AM")
  h.eq(type(strings["PM"]), "string", "PM")
end)

h.test("coordinate text", function()
  local R = load().MinimapRules
  h.eq(R.coordText(0.421, 0.658), "42.1, 65.8")
  h.eq(R.coordText(0, 0), "")
  h.eq(R.coordText(nil, 0.5), "")
  fakes.withGlobals({ issecretvalue = fakes.isSecret }, function()
    h.eq(R.coordText(fakes.secret(0.4), 0.5), "")
  end)
end)

h.test("zone colors are copies with a fallback", function()
  local ns = load()
  local R = ns.MinimapRules
  h.eq(R.zoneColor("friendly"), { 0.10, 1.00, 0.10 })
  h.eq(R.zoneColor("nonsense"), ns.Theme.minimapZoneColors.normal)
  h.eq(R.zoneColor(nil), ns.Theme.minimapZoneColors.normal)
  local c = R.zoneColor("friendly")
  c[1] = 9
  h.eq(R.zoneColor("friendly"), { 0.10, 1.00, 0.10 })
end)

h.test("minimap mask follows the shape", function()
  local R = load().MinimapRules
  h.eq(R.mask("Square"), "Interface\\Buttons\\WHITE8x8")
  -- our disc, the one the skin ring is drawn with: a centred circle that
  -- meets the ring (Blizzard's atlas is smaller and off-centre)
  h.eq(R.mask("Round"), "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Disc")
  h.eq(R.mask(nil), "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Disc")
  h.eq(R.BLIZZARD_MASK, "ui-hud-minimap-frame-generic-mask")
end)

h.test("shape name for GetMinimapShape", function()
  local R = load().MinimapRules
  h.eq(R.shapeName("Square"), "SQUARE")
  h.eq(R.shapeName("Round"), "ROUND")
  h.eq(R.shapeName(nil), "ROUND")
end)

h.test("wheel zoom stays in range", function()
  local R = load().MinimapRules
  h.eq(R.zoom(0, 1, 6), 1)
  h.eq(R.zoom(5, 1, 6), nil)
  h.eq(R.zoom(0, -1, 6), nil)
  h.eq(R.zoom(3, -1, 6), 2)
  h.eq(R.zoom(nil, 1, 6), nil)
  h.eq(R.zoom(1, 1, nil), nil)
  h.eq(R.zoom(1, 0, 6), nil)
end)

h.test("corner positions", function()
  local R = load().MinimapRules
  local function r3(x, y) return { math.floor(x * 1000 + 0.5) / 1000, math.floor(y * 1000 + 0.5) / 1000 } end
  h.eq({ R.corner("mail", "Square", 180) }, { 16, 16 })
  h.eq({ R.corner("queue", "Square", 180) }, { 164, 16 })
  h.eq({ R.corner("container", "Square", 240) }, { 16, 224 })
  h.eq(r3(R.corner("tracking", "Round", 180)), { 158, 158 })
  h.eq(r3(R.corner("mail", "Round", 240)), { 29.333, 29.333 })
  h.eq(R.corner("nonsense", "Square", 180), nil)
  h.eq(R.corner("mail", "Square", fakes.secret(180)), nil)
end)

h.test("addon button names", function()
  local R = load().MinimapRules
  h.eq(R.isAddonButton("Button", "LibDBIcon10_AnotherLedger"), true)
  h.eq(R.isAddonButton("CheckButton", "SomeAddonButton", true), true)
  -- a named button without the minimap button art is a map pin (Questie,
  -- route addons): their pins move every frame while the player walks
  h.eq(R.isAddonButton("Button", "QuestieFrame12", false), false)
  h.eq(R.isAddonButton("Button", "QuestieFrame12"), false)
  h.eq(R.isAddonButton("Button", "LibDBIcon10_AnotherLedger", false), true)
  h.eq(R.isAddonButton("Frame", "LibDBIcon10_X"), false)
  h.eq(R.isAddonButton("Button", nil), false)
  h.eq(R.isAddonButton("Button", ""), false)
  h.eq(R.isAddonButton("Button", "MinimapZoomIn", true), false)
  h.eq(R.isAddonButton("Button", "MiniMapTracking"), false)
  h.eq(R.isAddonButton("Button", "GameTimeFrame"), false)
  h.eq(R.isAddonButton("Button", "AddonCompartmentFrame"), false)
  h.eq(R.isAddonButton("Button", "AnotherHUDMinimap"), false)
  h.eq(R.isAddonButton("Button", "AnotherHUDMinimapButton"), true)
  h.eq(R.isAddonButton("Button", "AnotherHUDMinimapButton", false), true)
  fakes.withGlobals({ issecretvalue = fakes.isSecret }, function()
    h.eq(R.isAddonButton("Button", fakes.secret("X")), false)
  end)
end)

h.test("minimap button art", function()
  local R = load().MinimapRules
  h.eq(R.isButtonArt(136430), true)
  h.eq(R.isButtonArt(136467), true)
  h.eq(R.isButtonArt("Interface\\Minimap\\MiniMap-TrackingBorder"), true)
  h.eq(R.isButtonArt("interface\\minimap\\ui-minimap-background"), true)
  h.eq(R.isButtonArt(134400), false)
  h.eq(R.isButtonArt(nil), false)
end)

h.test("container grid", function()
  local R = load().MinimapRules
  local g = R.grid(7, 3)
  h.eq({ g.w, g.h }, { 130, 70 })
  h.eq(g.cells[1], { 20, 20 })
  h.eq(g.cells[4], { 110, 20 })
  h.eq(g.cells[5], { 20, 50 })
  h.eq(#g.cells, 7)
  local two = R.grid(2, 3)
  h.eq({ two.w, two.h }, { 70, 40 })
  local none = R.grid(0, 3)
  h.eq({ none.w, none.h, #none.cells }, { 130, 40, 0 })
end)

h.test("container panel side", function()
  local R = load().MinimapRules
  h.eq(R.panelSide(1600, 130, 8), "LEFT")
  h.eq(R.panelSide(100, 130, 8), "RIGHT")
  h.eq(R.panelSide(nil, 130, 8), "LEFT")
  fakes.withGlobals({ issecretvalue = fakes.isSecret }, function()
    h.eq(R.panelSide(fakes.secret(100), 130, 8), "LEFT")
  end)
end)

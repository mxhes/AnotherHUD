local ADDON, ns = ...

-- The minimap button (APPROVED.md §13, icon A: a small unit frame, a ring
-- with a gold center and two bars). Left click shows / hides the options
-- window, right click opens a small menu (Open options, Edit Mode, Run setup
-- again, Hide this button), dragging moves it around the minimap rim. Shown
-- unless the account option `minimapButton` is off (/ahud minimap toggles it);
-- the angle is `minimapAngle`. Adapted from AnotherLedger's UI/Minimap.lua.
-- Client-only; every client call sits inside a function. While the addon
-- container (Map/Container.lua) is on, it collects this button too
-- (MinimapRules.isAddonButton takes AnotherHUDMinimapButton).
-- UNVERIFIED (check in client): the button on the rim of a round and a square
-- minimap, drag math with the cursor scale.
ns.UI = ns.UI or {}
local B = {}
ns.UI.MinimapButton = B

local L = ns.L

local SIZE = 31
local RIM_PADDING = 5 -- distance of the button center outside the minimap edge
local DEFAULT_ANGLE = 225
local NAME = "AnotherHUDMinimapButton"

local button

-- ---------------------------------------------------------------------------
-- Pure helpers

-- Offset (x, y) of the button center from the minimap center, for an angle in
-- degrees (0 = right, counter-clockwise) on a circle of `radius`.
function B.offset(angle, radius)
  local rad = math.rad(angle)
  return math.cos(rad) * radius, math.sin(rad) * radius
end

-- Angle in degrees (0..360) of the point (dx, dy) seen from the center; the
-- center itself is 0.
function B.angleOf(dx, dy)
  if dx == 0 and dy == 0 then return 0 end
  local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
  return math.deg(atan2(dy, dx)) % 360
end

-- ---------------------------------------------------------------------------
-- Button

local function minimap() return rawget(_G, "Minimap") end

local function angle()
  local a = ns.db and ns.db.minimapAngle
  return ns.Util.isNumber(a) and a or DEFAULT_ANGLE
end

local function place()
  local map = minimap()
  if not button or not map then return end
  -- in the container (another parent) its layout owns the spot
  if button:GetParent() ~= map then return end
  local radius = (map:GetWidth() or 140) / 2 + RIM_PADDING
  local x, y = B.offset(angle(), radius)
  button:ClearAllPoints()
  button:SetPoint("CENTER", map, "CENTER", x, y)
end

local function dragUpdate()
  local map = minimap()
  if not map or not ns.db then return end
  local mx, my = map:GetCenter()
  local cursor = rawget(_G, "GetCursorPosition")
  if not (mx and my and type(cursor) == "function") then return end
  local cx, cy = cursor()
  local scale = map:GetEffectiveScale() or 1
  ns.db.minimapAngle = B.angleOf(cx / scale - mx, cy / scale - my)
  place()
end

local function showTooltip(self)
  local tip = rawget(_G, "GameTooltip")
  if not tip then return end
  tip:SetOwner(self, "ANCHOR_LEFT")
  tip:SetText("AnotherHUD")
  tip:AddLine(L["Left click: options"], 1, 1, 1)
  tip:AddLine(L["Right click: menu"], 1, 1, 1)
  tip:AddLine(L["Drag: move the button"], 1, 1, 1)
  tip:Show()
end

local function menu()
  local W = ns.UI.OptionsWindow
  if not W then return end
  W.openChoices(button, {
    { "open", "Open options" }, { "edit", "Edit Mode" }, { "setup", "Run setup again" }, { "hide", "Hide this button" },
  }, nil, function(pick)
    if pick == "open" then W.open()
    elseif pick == "edit" then W.openEditMode()
    elseif pick == "setup" then
      local wizard = ns.UI.SetupWizard
      if wizard and wizard.open then wizard.open(1) end
    elseif pick == "hide" then B.setShown(false) end
  end)
end

local function paint()
  if not button then return end
  local skin = ns.UI.Settings and ns.UI.Settings.current and ns.UI.Settings.current("skin") or nil
  local look = ns.Theme.optionsLook(skin)
  local function tint(tex, name, alpha)
    local col = look.colors[name]
    tex:SetVertexColor(col[1], col[2], col[3], alpha or 1)
  end
  tint(button.edge, button.hover and "accent" or "edge")
  tint(button.disc, "panel")
  tint(button.ring, "accent")
  tint(button.hole, "panel")
  tint(button.core, "gold")
end

local function disc(parent, size, layer)
  local t = parent:CreateTexture(nil, layer or "ARTWORK")
  t:SetTexture(ns.Theme.textures.disc)
  t:SetSize(size, size)
  return t
end

local function bar(parent, r, g, b)
  local t = parent:CreateTexture(nil, "OVERLAY")
  t:SetTexture(ns.Theme.textures.line)
  t:SetVertexColor(r, g, b, 1)
  return t
end

-- Sizes and places every piece for the button's current size (31 px on the
-- rim, smaller in the container).
local function fit(f)
  local w = f:GetWidth()
  local k = (type(w) == "number" and w > 0 and w or SIZE) / SIZE
  local function size(tex, s) tex:SetSize(s * k, s * k) end
  size(f.edge, SIZE)
  size(f.disc, SIZE - 2)
  size(f.ring, 12)
  size(f.hole, 8.8)
  size(f.core, 4)
  f.ring:ClearAllPoints()
  f.ring:SetPoint("CENTER", f, "CENTER", -4 * k, 2 * k)
  for _, spec in ipairs({ { f.bar1, 6 }, { f.bar2, 1 } }) do
    spec[1]:SetSize(8 * k, 3 * k)
    spec[1]:ClearAllPoints()
    spec[1]:SetPoint("TOPLEFT", f, "CENTER", 1 * k, spec[2] * k)
  end
end

local function build()
  local map = minimap()
  local f = CreateFrame("Button", NAME, map)
  f:SetSize(SIZE, SIZE)
  f:SetFrameStrata("MEDIUM")
  f:SetFrameLevel(8)
  f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
  f:RegisterForDrag("LeftButton")

  f.edge = disc(f, SIZE, "BACKGROUND")
  f.edge:SetPoint("CENTER", f, "CENTER", 0, 0)
  f.disc = disc(f, SIZE - 2, "BORDER")
  f.disc:SetPoint("CENTER", f, "CENTER", 0, 0)
  -- icon A: ring, hole, gold center on the left; a green and a blue bar on the right
  f.ring = disc(f, 12, "ARTWORK")
  f.hole = disc(f, 8.8, "OVERLAY")
  f.hole:SetPoint("CENTER", f.ring, "CENTER", 0, 0)
  f.core = disc(f, 4, "OVERLAY")
  f.core:SetPoint("CENTER", f.ring, "CENTER", 0, 0)
  f.bar1 = bar(f, 0.45, 0.85, 0.35)
  f.bar2 = bar(f, 0.30, 0.72, 1.00)
  fit(f)
  f:SetScript("OnSizeChanged", fit)

  f:SetScript("OnClick", function(_, mouseButton)
    if mouseButton == "RightButton" then
      menu()
    elseif ns.UI.OptionsWindow then
      ns.UI.OptionsWindow.toggle()
    end
  end)
  f:SetScript("OnDragStart", function(self)
    local tip = rawget(_G, "GameTooltip")
    if tip then tip:Hide() end
    self:SetScript("OnUpdate", dragUpdate)
  end)
  f:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
  f:SetScript("OnEnter", function(self)
    self.hover = true
    paint()
    showTooltip(self)
  end)
  f:SetScript("OnLeave", function(self)
    self.hover = false
    paint()
    local tip = rawget(_G, "GameTooltip")
    if tip then tip:Hide() end
  end)
  -- the minimap module and its Map size slider resize Blizzard's Minimap
  -- after the button was placed: stay on the rim (once per build, a hook)
  -- UNVERIFIED (check in client): HookScript OnSizeChanged on Minimap leaves no taint.
  if type(map.HookScript) == "function" then
    map:HookScript("OnSizeChanged", function() place() end)
  end
  return f
end

-- The frame (nil until built); for tests and the skin repaint.
function B.button() return button end

-- Re-tints the button (after a skin change).
function B.repaint() paint() end

-- Builds, places, shows or hides the button by the `minimapButton` option.
function B.refresh()
  if not ns.db then return end
  if ns.db.minimapButton == false then
    if button then button:Hide() end
    return
  end
  if not minimap() then return end
  if not button then
    button = build()
    paint()
  end
  place()
  button:Show()
end

-- Turns the option on or off and shows or hides the button.
function B.setShown(on)
  if not ns.db then return end
  ns.db.minimapButton = on == true
  B.refresh()
end

-- Forgets the frame (tests build a fresh one each time).
function B.reset() button = nil end

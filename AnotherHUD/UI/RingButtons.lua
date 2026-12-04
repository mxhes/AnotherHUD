local ADDON, ns = ...

-- The optional on-screen ring buttons (AnotherBars docs/mockups/APPROVED.md §8, mockup
-- 8-radial.html onScreen()): one 36 px button per ring with `button` on, in
-- the approved button look (§4, as Skin/TotemSlot.lua): the ring's first
-- slot as icon (an empty ring: the approved empty slot look, as the "+"
-- slot of Skin/RingView.lua), its key in the
-- hotkey corner (Rings.shortKey) and the ring name under it in 9 pt. A click
-- opens the ring around the button in tap mode (ActionBars/Rings.lua refuses in
-- combat). Moved in Edit Mode through Glue.addFrame under
-- "ring:<full character name>:<uid>" (positions are account-wide, uids per character);
-- a ring turned off or deleted loses its button (hidden, Glue.removeFrame).
--
-- Plain buttons (not secure), reused by uid (AnotherHUDRingButton<uid>);
-- creating, showing and hiding wait for combat to end
-- (Combat.after("rings:buttons")). ActionBars/Rings.lua calls refresh on create
-- and on every RingStore change.
ns.UI = ns.UI or {}
local RingButtons = {}

local L = ns.L
local buttons = {} -- uid -> state { button, icon, hotkey, name, ... }
local added = {}   -- uid -> true while the button is in Edit Mode

local function T() return ns.Theme end
local function D() return ns.Skin.Draw end
local function R() return ns.Theme.rings end

local function glueId(uid) return "ring:" .. tostring(ns.RingStore.charKey()) .. ":" .. uid end

-- The button's centre in UIParent units (bottom-left origin), or nil.
local function centre(b)
  local x, y = b:GetCenter()
  if not (ns.Util.isNumber(x) and ns.Util.isNumber(y)) then return nil end
  local s = (b.GetEffectiveScale and b:GetEffectiveScale()) or 1
  local ps = UIParent:GetEffectiveScale() or 1
  return { x * s / ps, y * s / ps }
end

-- Hover: buttonEdgeHover edges and the hoverFill overlay.
local function setHover(st, on)
  st.hover = on and true or false
  if st.border then ns.Skin.Base.paintEdges(st) end
  if on then st.hoverFill:Show() else st.hoverFill:Hide() end
end

local function build(uid)
  local b = CreateFrame("Button", "AnotherHUDRingButton" .. uid, UIParent)
  local size = R().buttonSize
  b:SetSize(size, size)
  b:RegisterForClicks("LeftButtonUp")
  local function child(template)
    local f = CreateFrame("Frame", nil, b, template)
    f:SetAllPoints(b)
    return f
  end
  local st = { button = b, uid = uid, hover = false }
  ns.Skin.Base.build(st, child("BackdropTemplate"), child())
  st.art, st.text = child(), child()
  st.icon = st.art:CreateTexture(nil, "ARTWORK")
  st.hoverFill = D().tile(st.front, "ARTWORK", 4)
  st.pressedFill = D().tile(st.front, "ARTWORK", 3)
  -- the empty slot look (an empty ring): panel at 75%, dark inner shadow
  st.empty = D().tile(st.front, "BACKGROUND")
  st.emptyShadow = D().strips(st.front, "BACKGROUND", 1)
  st.hotkey = st.text:CreateFontString(nil, "OVERLAY")
  st.hotkey:SetFont(ns.Look.font(), 10, "OUTLINE")
  st.hotkey:SetText("")
  st.name = st.text:CreateFontString(nil, "OVERLAY")
  st.name:SetFont(ns.Look.font(), R().buttonFont, "OUTLINE")
  st.name:SetText("")
  st.hoverFill:Hide()
  st.pressedFill:Hide()
  b:SetScript("OnEnter", function() setHover(st, true) end)
  b:SetScript("OnLeave", function() setHover(st, false); st.pressedFill:Hide() end)
  b:SetScript("OnMouseDown", function() st.pressedFill:Show() end)
  b:SetScript("OnMouseUp", function() st.pressedFill:Hide() end)
  b:SetScript("OnClick", function(self)
    ns.RingsModule.open(uid, "tap", centre(self))
  end)
  b:Hide()
  buttons[uid] = st
  return st
end

-- The approved button look at 36 px for the current skin.
local function layout(st)
  local Th, Dr = T(), D()
  local B = Th.button
  local b = st.button
  local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
  st.back:SetFrameLevel(level)
  st.art:SetFrameLevel(level + 1)
  st.front:SetFrameLevel(level + 2)
  st.text:SetFrameLevel(level + 3)

  local e = ns.Skin.Base.layout(st, {})
  Dr.inset(st.icon, b, e)
  Dr.inset(st.hoverFill, st.front, e)
  Dr.tint(st.hoverFill, ns.Look.colors().hoverFill)
  Dr.inset(st.pressedFill, st.front, e)
  Dr.tint(st.pressedFill, B.pressed)
  Dr.inset(st.empty, st.front, e)
  Dr.tint(st.empty, ns.Look.colors().panelTint, B.emptyAlpha)
  Dr.placeStrips(st.emptyShadow, st.front, e, B.emptyShadowSize, B.emptyShadow, B.emptyShadow[4], true)

  local sizes = ns.Look.fontSizes(10)
  st.hotkey:SetFont(ns.Look.font(), sizes.hotkey, "OUTLINE")
  st.hotkey:SetTextColor(1, 1, 1, 1)
  st.hotkey:ClearAllPoints()
  st.hotkey:SetPoint("TOPRIGHT", st.text, "TOPRIGHT", -(e + 1), -e)

  st.name:SetFont(ns.Look.font(), R().buttonFont, "OUTLINE")
  st.name:SetTextColor(1, 1, 1, 1)
  st.name:ClearAllPoints()
  st.name:SetPoint("TOP", b, "BOTTOM", 0, -4)
end

-- Icon, key and name of `ring`.
local function paint(st, ring)
  local icon = st.icon
  local first = ring.slots and ring.slots[1]
  st.isEmpty = first == nil
  if first then
    local c = T().button.iconCrop
    icon:SetTexCoord(c, 1 - c, c, 1 - c)
    icon:SetTexture(ns.RingSlot.info(first).icon)
    icon:SetVertexColor(1, 1, 1)
    icon:Show()
  else
    -- an empty ring: no icon, the approved empty slot look
    icon:SetTexture(nil)
    icon:Hide()
  end
  if st.isEmpty then st.empty:Show() else st.empty:Hide() end
  D().showAll(st.emptyShadow, st.isEmpty)
  st.hotkey:SetText(ns.Rings.shortKey(ring.key))
  st.name:SetText(ring.name or "")
end

local function defaultPosition(index)
  return { point = "CENTER", x = -200 + 50 * (index - 1), y = -150 }
end

local function doRefresh()
  local Glue = ns.EditMode and ns.EditMode.Glue
  local wanted = {}
  for index, ring in ipairs(ns.RingStore.mine().list) do
    if ring.button == true then
      local uid = ring.uid
      wanted[uid] = true
      local st = buttons[uid] or build(uid)
      layout(st)
      paint(st, ring)
      st.button:Show()
      if not added[uid] then
        added[uid] = true
        local label = string.format(L["Ring: %s"], ring.name or "")
        if Glue then Glue.addFrame(glueId(uid), st.button, label, defaultPosition(index)) end
      end
    end
  end
  for uid, st in pairs(buttons) do
    if not wanted[uid] then
      if added[uid] then
        added[uid] = nil
        if Glue then Glue.removeFrame(glueId(uid)) end
      end
      setHover(st, false)
      st.button:Hide()
    end
  end
end

-- Buttons from the store: made, painted, shown or hidden. Out of combat only.
function RingButtons.refresh()
  ns.Combat.after("rings:buttons", doRefresh)
end

-- After a skin change: the look of every button made so far (out of combat,
-- as Settings.setSkin calls it).
function RingButtons.relayoutAll()
  for _, st in pairs(buttons) do layout(st) end
end

-- uid -> state (tests and checks).
function RingButtons.state()
  return buttons
end

ns.UI.RingButtons = RingButtons

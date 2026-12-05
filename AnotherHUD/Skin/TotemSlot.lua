local ADDON, ns = ...

-- One totem slot (docs/mockups/APPROVED.md §5, mockup 5-resources.html
-- totem()): a secure button of ours that destroys its totem on right-click,
-- drawn in the approved button look (Skin/Base.lua) with the icon inside the
-- edge, the time left in gold at the bottom and a 3 px drain bar under it.
-- An empty slot is only a faint panel. Frames per slot:
--   back  (level)    : the base fill / round edge
--   art   (level + 1): the icon
--   front (level + 2): edge lines, shading
--   empty (level + 2): the empty look
--   text  (level + 3): the time
-- create runs out of combat (ActionBars/Totem.lua); set / clear / sample only
-- touch our own regions and widgets, so they are safe in combat. Client
-- values (icon, duration) go straight to widgets.
ns.Skin = ns.Skin or {}
local TotemSlot = {}

local slots = {} -- states in create order (relayoutAll)

local function T() return ns.Theme end
local function D() return ns.Skin.Draw end

-- Minutes and seconds from the client; nil when it has no formatter.
-- Checked in the client: C_StringUtil.CreateSecondsFormatter output
-- for a totem's time ("1:42", "24").
local function timeFormatter()
  local util = _G.C_StringUtil
  if type(util) ~= "table" then return nil end
  local ok, fmt = pcall(util.CreateSecondsFormatter)
  if ok and fmt then return fmt end
  return nil
end

-- A client binding that counts the duration down by itself (as AnotherHUD's
-- cast bar). Missing: no binding, the time text stays empty.
-- Checked in the client: C_DurationUtil.CreateDurationTextBinding with
-- a totem duration.
local function timeBinding(fs)
  local util = _G.C_DurationUtil
  if type(util) ~= "table" or type(util.CreateDurationTextBinding) ~= "function" then return nil end
  local ok, binding = pcall(util.CreateDurationTextBinding)
  if not ok or not binding then return nil end
  pcall(binding.SetFontString, binding, fs)
  local fmt = timeFormatter()
  if fmt then pcall(binding.SetFormatter, binding, fmt) end
  pcall(binding.SetZeroDurationText, binding, "")
  pcall(binding.SetUpdateInterval, binding, 0.1)
  return binding
end

local function bindingCall(st, method, ...)
  local b = st.binding
  if b and type(b[method]) == "function" then pcall(b[method], b, ...) end
end

-- The slot's button and our frames on it. Out of combat only.
-- Checked in the client: SecureActionButtonTemplate with type2 =
-- "destroytotem" and "totem-slot" destroys the totem on right-click,
-- RegisterForClicks("RightButtonUp").
function TotemSlot.create(holder, inner, slot)
  local Tot = ns.Totems
  local b = CreateFrame("Button", "AnotherHUDTotemSlot" .. slot, inner, "SecureActionButtonTemplate")
  b:SetSize(Tot.SIZE, Tot.SIZE)
  b:ClearAllPoints()
  b:SetPoint("TOPLEFT", inner, "TOPLEFT", Tot.offset(slot), 0)
  b:RegisterForClicks("RightButtonUp")
  b:SetAttribute("type2", "destroytotem")
  b:SetAttribute("totem-slot", slot)

  local function child(template)
    local f = CreateFrame("Frame", nil, b, template)
    f:SetAllPoints(b)
    return f
  end
  local st = { button = b, holder = holder, slot = slot, opts = {} }
  ns.Skin.Base.build(st, child("BackdropTemplate"), child())
  st.art, st.emptyFrame, st.text = child(), child(), child()
  st.icon = st.art:CreateTexture(nil, "ARTWORK")
  st.emptyFill = D().tile(st.emptyFrame, "BACKGROUND")
  st.emptyEdge = D().rect(st.emptyFrame, "BORDER")
  st.time = st.text:CreateFontString(nil, "OVERLAY")
  ns.Look.setFont(st.time, 11)
  st.time:SetText("")
  st.drain = CreateFrame("StatusBar", nil, b)
  st.drain:SetMinMaxValues(0, 1)
  st.track = st.drain:CreateTexture(nil, "BACKGROUND")
  st.track:SetAllPoints(st.drain)
  st.binding = timeBinding(st.time)
  slots[#slots + 1] = st
  TotemSlot.clear(st)
  return st
end

-- Places and tints everything. opts = { shading, timeText, fontSize }.
function TotemSlot.layout(st, opts)
  opts = opts or {}
  st.opts = opts
  local Th, Dr, Tot = T(), D(), ns.Totems
  local b = st.button
  local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
  st.back:SetFrameLevel(level)
  st.art:SetFrameLevel(level + 1)
  st.front:SetFrameLevel(level + 2)
  st.emptyFrame:SetFrameLevel(level + 2)
  st.text:SetFrameLevel(level + 3)

  local e = ns.Skin.Base.layout(st, { shading = opts.shading })
  st.native = ns.Look.native()
  if st.native then
    TotemSlot.layoutNative(st, opts)
    return
  end

  ns.Skin.Base.placeIcon(st, st.icon, b, e)
  local c = Th.button.iconCrop
  st.icon:SetTexCoord(c, 1 - c, c, 1 - c)

  -- empty: panel at 50%, 1 px edge in the dimmed border at 60%
  Dr.inset(st.emptyFill, st.emptyFrame, 0)
  Dr.tint(st.emptyFill, ns.Look.colors().panelTint, 0.5)
  Dr.placeRect(st.emptyEdge, st.emptyFrame, 0, 1)
  Dr.tintAll(st.emptyEdge, Th.scaleColor(ns.Look.colors().panelBorder, 0.5), 0.6)

  -- time: gold, centered, bottom at the edge width - 1
  local size = ns.Util.isNumber(opts.fontSize) and opts.fontSize or 11
  ns.Look.setFont(st.time, size)
  local g = ns.Look.colors().gold
  st.time:SetTextColor(g[1], g[2], g[3], 1)
  st.time:ClearAllPoints()
  st.time:SetPoint("BOTTOM", st.text, "BOTTOM", 0, e - 1)
  st.time:SetAlpha(opts.timeText == false and 0 or 1)

  -- drain: 3 px, 2 px under the slot, as wide as it; a dim track behind
  local d = st.drain
  d:ClearAllPoints()
  d:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -Tot.DRAIN_GAP)
  d:SetPoint("TOPRIGHT", b, "BOTTOMRIGHT", 0, -Tot.DRAIN_GAP)
  d:SetHeight(Tot.DRAIN)
  d:SetStatusBarTexture(Th.textures.line)
  local gl = ns.Look.colors().goldLine
  d:SetStatusBarColor(gl[1], gl[2], gl[3], 1)
  st.track:SetTexture(Th.textures.line)
  Dr.tint(st.track, Th.scaleColor(gl, 0.18), 0.9)
end

-- Blizzard skin (APPROVED.md §10): Blizzard's icon frame, mask, empty
-- slot, hover and pressed art; the time under the icon in Blizzard's small
-- white font; no drain bar.
-- Checked in the client: HookScript OnEnter / OnMouseDown on our
-- secure button, the GameFontHighlightSmall font object.
function TotemSlot.layoutNative(st, opts)
  local A, Dr, Tot = T().atlas, D(), ns.Totems
  local b = st.button
  ns.Skin.Base.nativeIcon(st, st.icon, b)
  st.emptyFill:SetAtlas(A.slot)
  st.emptyFill:SetVertexColor(1, 1, 1, 1)
  Dr.inset(st.emptyFill, st.emptyFrame, 0)
  Dr.showAll(st.emptyEdge, false)
  -- hover and pressed art on our front frame (above the icon), driven by
  -- the button's mouse scripts; hooked once
  if not st.hoverArt then
    st.hoverArt = st.front:CreateTexture(nil, "OVERLAY", nil, 2)
    st.downArt = st.front:CreateTexture(nil, "OVERLAY", nil, 1)
    st.hoverArt:Hide(); st.downArt:Hide()
    b:HookScript("OnEnter", function() st.hoverArt:Show() end)
    b:HookScript("OnLeave", function() st.hoverArt:Hide(); st.downArt:Hide() end)
    b:HookScript("OnMouseDown", function() st.downArt:Show() end)
    b:HookScript("OnMouseUp", function() st.downArt:Hide() end)
  end
  st.hoverArt:SetAtlas(A.hover); st.hoverArt:SetAllPoints(st.front)
  st.downArt:SetAtlas(A.down); st.downArt:SetAllPoints(st.front)
  st.time:SetFontObject("GameFontHighlightSmall")
  st.time:SetTextColor(1, 1, 1, 1)
  st.time:ClearAllPoints()
  st.time:SetPoint("TOP", b, "BOTTOM", 0, -Tot.TIME_GAP)
  st.time:SetAlpha(opts.timeText == false and 0 or 1)
  st.drain:Hide()
end

-- Up: the full look; empty: only the faint panel (Blizzard: Blizzard's
-- empty slot). The drain bar never shows in the Blizzard skin.
local function showUp(st, up)
  local shown = { st.back, st.front, st.art, st.time }
  if not st.native then shown[#shown + 1] = st.drain end
  for _, f in ipairs(shown) do
    if up then f:Show() else f:Hide() end
  end
  if up then st.emptyFrame:Hide(); st.emptyFill:Hide() else st.emptyFrame:Show(); st.emptyFill:Show() end
  if up then st.icon:Show() else st.icon:Hide() end
end

-- A static drain (no timer): `v` of the bar filled.
local function staticDrain(st, v)
  local d = st.drain
  if type(d.ClearTimerDuration) == "function" then pcall(d.ClearTimerDuration, d) end
  d:SetValue(v)
end

-- A live totem. `duration` is the client's duration object (may be secret)
-- or nil: then the bar shows full and the time stays empty.
-- Checked in the client: StatusBar:SetTimerDuration with a totem
-- duration (GetTotemDuration).
function TotemSlot.set(st, icon, duration)
  st.icon:SetTexture(icon)
  showUp(st, true)
  if duration == nil then
    bindingCall(st, "Disable")
    st.time:SetText("")
    staticDrain(st, 1)
    return
  end
  local E = _G.Enum
  local Dir, Int = E and E.StatusBarTimerDirection, E and E.StatusBarInterpolation
  local d = st.drain
  if Dir and Int and type(d.SetTimerDuration) == "function" then
    pcall(d.SetTimerDuration, d, duration, Int.Immediate, Dir.RemainingTime)
  else
    staticDrain(st, 1)
  end
  bindingCall(st, "Enable")
  bindingCall(st, "SetDuration", duration)
end

-- No totem in the slot.
function TotemSlot.clear(st)
  bindingCall(st, "Disable")
  st.time:SetText("")
  showUp(st, false)
end

-- An Edit Mode sample { icon, text, fill } (Totems.SAMPLES); no icon: empty.
function TotemSlot.sample(st, s)
  bindingCall(st, "Disable")
  if not (s and s.icon) then
    st.time:SetText("")
    showUp(st, false)
    return
  end
  st.icon:SetTexture(s.icon)
  showUp(st, true)
  st.time:SetText(s.text or "")
  staticDrain(st, s.fill or 0)
end

-- After a skin change: every slot again with its last opts.
function TotemSlot.relayoutAll()
  for _, st in ipairs(slots) do TotemSlot.layout(st, st.opts) end
end

ns.Skin.TotemSlot = TotemSlot

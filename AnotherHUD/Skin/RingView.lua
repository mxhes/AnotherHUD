local ADDON, ns = ...

-- One radial menu ring on screen in the approved look (docs/mockups/APPROVED.md
-- §8, look 1 "line"; mockup 8-radial.html): the slots are our own secure
-- buttons in the approved button look (§4, as Skin/TotemSlot.lua) spread on
-- one circle, drawn in the skin's ring lines (a stack of thin circle
-- outlines, one per shade, as the disc stack of Skin/Autocast.lua) over a
-- soft panelTint band. The centre badge (a 34 px disc stack) names the ring;
-- the aimed slot's name sits under it, a wedge in the glow color points at it and the
-- slot shows the hover look and the gold pulse (Skin/Glow.lua). An empty ring
-- shows the badge and a hint panel with an "Open setup" button; while
-- something is dragged, a "+" slot takes the next place.
--
-- Frames, inside one holder at DIALOG strata (levels from the holder's):
--   back  (+1): band, ring lines, wedge
--   slots (buttons, +2 and their own frames above)
--   hub   (+10): badge, ring name, aimed name; hint panel (+10)
-- create / layout / showAt / hide touch secure buttons, so they wait for
-- combat to end (ns.Combat.after). setAim only changes art on our own
-- non-secure regions and never touches attributes.
ns.Skin = ns.Skin or {}
local RingView = {}

local L = ns.L
local views = 0

local function T() return ns.Theme end
local function D() return ns.Skin.Draw end
local function R() return ns.Theme.rings end

local function centred(region, rel, x, y, w, h)
  region:ClearAllPoints()
  region:SetPoint("CENTER", rel, "CENTER", x or 0, y or 0)
  region:SetSize(w, h or w)
end


-- ---------------------------------------------------------------------------
-- Slot buttons

-- Checked in the client: our SecureActionButtonTemplate slot buttons
-- use the attributes RingSlot.attributes gives on a click; a Cooldown frame
-- with CooldownFrameTemplate on them.
-- The secure click acts on the press when `useOnKeyDown` (nil: the "cast on
-- key down" CVar ActionButtonUseKeyDown) says so, else on the release; with
-- the CVar on, an up-only button did nothing in the client (2026-11-29), so
-- the slots always act on the release.
local function buildSlot(holder, i)
  local b = CreateFrame("Button", "AnotherHUDRingSlot" .. i, holder, "SecureActionButtonTemplate")
  b:SetSize(R().slot, R().slot)
  b:RegisterForClicks("AnyUp")
  b:SetAttribute("useOnKeyDown", false)
  local function child(template)
    local f = CreateFrame("Frame", nil, b, template)
    f:SetAllPoints(b)
    return f
  end
  local st = { button = b, hover = false }
  ns.Skin.Base.build(st, child("BackdropTemplate"), child())
  st.art, st.text = child(), child()
  st.icon = st.art:CreateTexture(nil, "ARTWORK")
  st.cooldown = CreateFrame("Cooldown", nil, b, "CooldownFrameTemplate")
  st.hoverFill = D().tile(st.front, "ARTWORK", 4)
  st.count = st.text:CreateFontString(nil, "OVERLAY")
  ns.Look.setFont(st.count, 10)
  st.count:SetText("")
  st.glow = ns.Skin.Glow.attachFor(b)
  b:Hide()
  return st
end

-- The approved button look at the slot size, for the current skin.
local function layoutSlot(st, opts)
  local Th, Dr = T(), D()
  local B = Th.button
  local b = st.button
  local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
  st.back:SetFrameLevel(level)
  st.art:SetFrameLevel(level + 1)
  st.cooldown:SetFrameLevel(level + 2)
  st.front:SetFrameLevel(level + 3)
  st.text:SetFrameLevel(level + 4)
  st.glow.frame:SetFrameLevel(level + 5)

  local e = ns.Skin.Base.layout(st, { shading = opts.shading })
  if ns.Look.native() then
    -- Blizzard skin (APPROVED.md §10): Blizzard's icon frame, mask and hover
    -- art; the cooldown and count as Blizzard draws its own buttons.
    ns.Skin.Base.nativeIcon(st, st.icon, b)
    st.cooldown:ClearAllPoints()
    st.cooldown:SetAllPoints(b)
    st.hoverFill:SetAtlas(Th.atlas.hover)
    st.hoverFill:SetVertexColor(1, 1, 1, 1)
    st.hoverFill:SetAllPoints(st.front)
    ns.Skin.Glow.paint(st.glow)
    ns.Skin.Glow.place(st.glow, 0)
    st.count:SetFontObject("NumberFontNormal")
    st.count:ClearAllPoints()
    st.count:SetPoint("BOTTOMRIGHT", st.text, "BOTTOMRIGHT", -2, 2)
    return
  end
  Dr.inset(st.icon, b, e)
  local c = B.iconCrop
  st.icon:SetTexCoord(c, 1 - c, c, 1 - c)

  -- text sizes scaled to the 32 px slot (the approved sizes are at 40 px)
  local sizes = ns.Look.fontSizes(8)
  local cd = st.cooldown
  cd:ClearAllPoints()
  cd:SetPoint("TOPLEFT", b, "TOPLEFT", e, -e)
  cd:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -e, e)
  if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, B.swipeAlpha) end
  if cd.SetDrawEdge then cd:SetDrawEdge(false) end
  if cd.SetCountdownFont then cd:SetCountdownFont(Dr.cooldownFont(sizes.cooldown)) end

  Dr.inset(st.hoverFill, st.front, e)
  Dr.tint(st.hoverFill, ns.Look.colors().hoverFill)
  ns.Skin.Glow.paint(st.glow)
  ns.Skin.Glow.place(st.glow, 0)

  ns.Look.setFont(st.count, sizes.count)
  st.count:ClearAllPoints()
  st.count:SetPoint("BOTTOMRIGHT", st.text, "BOTTOMRIGHT", -(e + 1), e - 1)
end

-- Hover look (buttonEdgeHover edges and the hoverFill overlay) and the gold pulse.
local function setHover(st, on)
  st.hover = on and true or false
  if st.border then ns.Skin.Base.paintEdges(st) end
  if on then st.hoverFill:Show(); st.glow:show() else st.hoverFill:Hide(); st.glow:hide() end
end

-- Icon, unusable tint, cooldown and count from RingSlot.info. Count and
-- cooldown values may be secret: they only go to widgets.
-- Checked in the client: Cooldown:SetCooldown and FontString:SetText
-- with secret values; Cooldown:Clear.
local function paintSlot(st, info)
  local icon = st.icon
  icon:SetTexture(info.icon)
  if info.usable then
    icon:SetVertexColor(1, 1, 1)
    icon:SetDesaturated(false)
  else
    local tint = ns.Look.iconTint(true, false, false)
    icon:SetVertexColor(tint[1], tint[2], tint[3])
    icon:SetDesaturated(true)
  end
  local cd = st.cooldown
  if type(info.cdStart) ~= "nil" and type(info.cdDuration) ~= "nil" then
    pcall(cd.SetCooldown, cd, info.cdStart, info.cdDuration)
  elseif type(cd.Clear) == "function" then
    cd:Clear()
  end
  local count = info.count
  if ns.Util.isSecret(count) or type(count) == "number" then st.count:SetText(count) else st.count:SetText("") end
end

-- The secure attributes of a slot; the keys of the last ones are cleared first.
local function setAttributes(st, attrs)
  local b = st.button
  for k in pairs(st.attrs or {}) do b:SetAttribute(k, nil) end
  for k, v in pairs(attrs) do b:SetAttribute(k, v) end
  st.attrs = attrs
end

-- ---------------------------------------------------------------------------
-- Hub, plus slot, hint

local function disc(frame, layer, sub)
  local t = frame:CreateTexture(nil, layer, nil, sub)
  t:SetTexture(T().textures.disc)
  return t
end

local function buildHub(holder)
  local frame = CreateFrame("Frame", nil, holder)
  frame:SetAllPoints(holder)
  local hub = { frame = frame, lines = {} }
  hub.fill = disc(frame, "ARTWORK", 0)
  hub.label = frame:CreateFontString(nil, "OVERLAY")
  ns.Look.setFont(hub.label, R().hubFont)
  hub.label:SetText("")
  return hub
end

-- The badge: the skin's ring lines (filled discs, each smaller one leaving
-- a 1 px line) around a panelTint disc.
local function layoutHub(hub, list)
  local Th, Dr = T(), D()
  ns.Look.setFont(hub.label, R().hubFont)
  local size = R().hub
  for i, k in ipairs(list) do
    local t = hub.lines[i]
    if not t then t = disc(hub.frame, "BORDER", math.min(i - 1, 7)); hub.lines[i] = t end
    centred(t, hub.frame, 0, 0, size - 2 * (i - 1))
    Dr.tint(t, Th.scaleColor(ns.Look.colors().panelBorder, k))
    t:Show()
  end
  for i = #list + 1, #hub.lines do hub.lines[i]:Hide() end
  centred(hub.fill, hub.frame, 0, 0, size - 2 * #list)
  Dr.tint(hub.fill, ns.Look.colors().panelTint, 0.95)
  local g = ns.Look.colors().gold
  hub.label:SetTextColor(g[1], g[2], g[3], 1)
  hub.label:ClearAllPoints()
  hub.label:SetPoint("CENTER", hub.frame, "CENTER", 0, 2)
end

-- The "+" slot: the approved empty slot look with a gold "+". A plain button
-- (drops land on it, ActionBars/Rings.lua).
local function buildPlus(holder)
  local b = CreateFrame("Button", nil, holder)
  b:SetSize(R().slot, R().slot)
  local function child(template)
    local f = CreateFrame("Frame", nil, b, template)
    f:SetAllPoints(b)
    return f
  end
  local plus = { button = b }
  ns.Skin.Base.build(plus, child("BackdropTemplate"), child())
  plus.empty = D().tile(plus.front, "BACKGROUND")
  plus.emptyShadow = D().strips(plus.front, "BACKGROUND", 1)
  plus.text = child()
  plus.mark = plus.text:CreateFontString(nil, "OVERLAY")
  ns.Look.setFont(plus.mark, 16)
  plus.mark:SetText("+")
  b:Hide()
  return plus
end

local function layoutPlus(plus, opts)
  local Th, Dr = T(), D()
  ns.Look.setFont(plus.mark, 16)
  local B = Th.button
  local b = plus.button
  local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
  plus.back:SetFrameLevel(level)
  plus.front:SetFrameLevel(level + 1)
  plus.text:SetFrameLevel(level + 2)
  local e = ns.Skin.Base.layout(plus, { shading = opts.shading })
  Dr.inset(plus.empty, plus.front, e)
  Dr.tint(plus.empty, ns.Look.colors().panelTint, B.emptyAlpha)
  Dr.placeStrips(plus.emptyShadow, plus.front, e, B.emptyShadowSize, B.emptyShadow, B.emptyShadow[4], true)
  local g = ns.Look.colors().gold
  plus.mark:SetTextColor(g[1], g[2], g[3], 1)
  plus.mark:ClearAllPoints()
  plus.mark:SetPoint("CENTER", plus.text, "CENTER", 0, 1)
end

-- The empty ring's hint: a small skin panel with a line of text and an
-- "Open setup" button (the mockup's small window button: buttonFill, a 1 px
-- buttonEdge line, buttonEdgeHover on hover).
local function buildHint(holder, view)
  local frame = CreateFrame("Frame", nil, holder)
  frame:SetSize(184, 46)
  local hint = { frame = frame }
  ns.Skin.Base.build(hint, CreateFrame("Frame", nil, frame, "BackdropTemplate"), CreateFrame("Frame", nil, frame))
  hint.back:SetAllPoints(frame)
  hint.front:SetAllPoints(frame)
  hint.text = hint.front:CreateFontString(nil, "OVERLAY")
  ns.Look.setFont(hint.text, 9)
  hint.text:SetText(L["Drag something here or"])

  local b = CreateFrame("Button", nil, frame)
  b:SetSize(90, 16)
  hint.button = b
  hint.buttonFill = D().tile(b, "BACKGROUND")
  hint.buttonEdge = D().rect(b, "BORDER")
  hint.label = b:CreateFontString(nil, "OVERLAY")
  hint.label:SetFont(ns.Look.font(), 9, "")
  hint.label:SetText(L["Open setup"])
  local function edge(over)
    local c = over and ns.Look.colors().buttonEdgeHover or ns.Look.colors().buttonEdge
    D().tintAll(hint.buttonEdge, c)
  end
  b:SetScript("OnEnter", function() edge(true) end)
  b:SetScript("OnLeave", function() edge(false) end)
  b:SetScript("OnClick", function()
    local ui = ns.UI
    local ring = view.ring
    if ring and ui and ui.RingSetup and type(ui.RingSetup.open) == "function" then
      ui.RingSetup.open(ring.uid)
    end
  end)
  frame:Hide()
  return hint
end

local function layoutHint(hint, holder)
  local Dr = D()
  ns.Look.setFont(hint.text, 9)
  hint.label:SetFont(ns.Look.font(), 9, "")
  local frame = hint.frame
  frame:ClearAllPoints()
  frame:SetPoint("TOP", holder, "CENTER", 0, -26)
  local level = (frame.GetFrameLevel and frame:GetFrameLevel()) or 1
  hint.back:SetFrameLevel(level)
  hint.front:SetFrameLevel(level + 1)
  hint.button:SetFrameLevel(level + 2)
  ns.Skin.Base.layout(hint, { shading = "Flat" })
  hint.text:SetTextColor(1, 1, 1, 1)
  hint.text:ClearAllPoints()
  hint.text:SetPoint("TOP", frame, "TOP", 0, -8)
  local b = hint.button
  b:ClearAllPoints()
  b:SetPoint("TOP", frame, "TOP", 0, -22)
  Dr.inset(hint.buttonFill, b, 0)
  Dr.tint(hint.buttonFill, ns.Look.colors().buttonFill)
  Dr.placeRect(hint.buttonEdge, b, 0, 1)
  Dr.tintAll(hint.buttonEdge, ns.Look.colors().buttonEdge)
  hint.label:SetTextColor(1, 1, 1, 1)
  hint.label:ClearAllPoints()
  hint.label:SetPoint("CENTER", b, "CENTER", 0, 0)
end

-- ---------------------------------------------------------------------------
-- The view

-- The holder (DIALOG strata, hidden), 12 slot buttons and the art. Out of
-- combat only.
function RingView.create(parent)
  views = views + 1
  local holder = CreateFrame("Frame", nil, parent or UIParent)
  holder:SetFrameStrata("DIALOG")
  holder:SetSize(1, 1)
  local level = (holder.GetFrameLevel and holder:GetFrameLevel()) or 1
  local view = { holder = holder, parent = parent or UIParent, slots = {}, names = {}, lines = {},
    n = 0, total = 0, radius = R().minRadius,
    key = views == 1 and "rings:view" or ("rings:view" .. views) }

  local back = CreateFrame("Frame", nil, holder)
  back:SetAllPoints(holder)
  back:SetFrameLevel(level + 1)
  view.back = back
  view.band = back:CreateTexture(nil, "BACKGROUND")
  view.band:SetTexture(T().textures.ringBand)
  view.wedge = back:CreateTexture(nil, "ARTWORK")
  view.wedge:Hide()

  for i = 1, R().maxSlots do
    local st = buildSlot(holder, i)
    st.button:SetFrameLevel(level + 2)
    view.slots[i] = st
  end
  view.plus = buildPlus(holder)
  view.plus.button:SetFrameLevel(level + 2)

  view.hub = buildHub(holder)
  view.hub.frame:SetFrameLevel(level + 10)
  view.name = view.hub.frame:CreateFontString(nil, "OVERLAY")
  ns.Look.setFont(view.name, R().nameFont)
  view.name:SetText("")
  view.hint = buildHint(holder, view)
  view.hint.frame:SetFrameLevel(level + 10)
  holder:Hide()
  return view
end

-- Ring lines: one circle outline per shade, each 1 px inside the last.
local function layoutLines(view, list, dia, shown)
  local Th, Dr = T(), D()
  for i, k in ipairs(list) do
    local t = view.lines[i]
    if not t then
      t = view.back:CreateTexture(nil, "BORDER", nil, math.min(i - 1, 7))
      t:SetTexture(Th.textures.ringLine)
      view.lines[i] = t
    end
    centred(t, view.holder, 0, 0, dia - 2 * (i - 1))
    Dr.tint(t, Th.scaleColor(ns.Look.colors().panelBorder, k))
    if shown then t:Show() else t:Hide() end
  end
  for i = #list + 1, #view.lines do view.lines[i]:Hide() end
end

local function doLayout(view, ring, opts)
  local Th, Dr, Rings = T(), D(), ns.Rings
  local slots = (ring and ring.slots) or {}
  local n = math.min(#slots, R().maxSlots)
  local plus = opts.plus == true and n < R().maxSlots
  local total = n + (plus and 1 or 0)
  local r = Rings.radius(total)
  view.ring, view.opts, view.n, view.total, view.radius = ring, opts, n, total, r
  view.aim = nil

  local skin = ns.Look.skin()
  local list = Th.ringShades(skin)
  local band = math.floor(2 * r / R().bandLine + 0.5)
  view.holder:SetSize(band, band)

  -- band, ring lines, wedge
  local hasSlots = total > 0
  centred(view.band, view.holder, 0, 0, band)
  Dr.tint(view.band, ns.Look.colors().panelTint)
  if hasSlots then view.band:Show() else view.band:Hide() end
  layoutLines(view, list, 2 * r + 2, hasSlots)
  centred(view.wedge, view.holder, 0, 0, 2 * r)
  Dr.tint(view.wedge, ns.Look.colors().glow)
  view.wedge:Hide()

  -- slots
  for k, st in ipairs(view.slots) do
    local b = st.button
    if k <= n then
      layoutSlot(st, opts)
      local x, y = Rings.slotPos(total, k, r)
      b:ClearAllPoints()
      b:SetPoint("CENTER", view.holder, "CENTER", x, y)
      setAttributes(st, ns.RingSlot.attributes(slots[k]))
      local info = ns.RingSlot.info(slots[k])
      paintSlot(st, info)
      view.names[k] = info.name
      setHover(st, false)
      b:Show()
    else
      setAttributes(st, {})
      view.names[k] = nil
      setHover(st, false)
      b:Hide()
    end
  end

  -- the "+" slot at place n + 1 of n + 1
  local pb = view.plus.button
  if plus then
    layoutPlus(view.plus, opts)
    local x, y = Rings.slotPos(total, total, r)
    pb:ClearAllPoints()
    pb:SetPoint("CENTER", view.holder, "CENTER", x, y)
    pb:Show()
  else
    pb:Hide()
  end

  -- badge, names, hint
  layoutHub(view.hub, list)
  view.hub.label:SetText((ring and ring.name) or "")
  view.hub.frame:Show()
  ns.Look.setFont(view.name, R().nameFont)
  view.name:SetTextColor(1, 1, 1, 1)
  view.name:ClearAllPoints()
  view.name:SetPoint("TOP", view.holder, "CENTER", 0, -22)
  view.name:SetText("")
  if total == 0 then
    layoutHint(view.hint, view.holder)
    view.hint.frame:Show()
  else
    view.hint.frame:Hide()
  end
end

-- Lays the ring out: slots on the radius, attributes from RingSlot.attributes,
-- art from RingSlot.info. opts = { plus, shading }. Waits for combat to end.
function RingView.layout(view, ring, opts)
  opts = opts or {}
  ns.Combat.after(view.key, function() doLayout(view, ring, opts) end)
end

-- Shows the ring centred on (x, y) of the parent (bottom-left origin), moved
-- so the whole ring stays on screen. Waits for combat to end.
function RingView.showAt(view, x, y)
  ns.Combat.after(view.key .. ":shown", function()
    local p = view.parent
    local w = (p.GetWidth and p:GetWidth()) or 0
    local h = (p.GetHeight and p:GetHeight()) or 0
    x, y = ns.Rings.clampCentre(x, y, view.radius, w, h)
    view.x, view.y = x, y
    view.holder:ClearAllPoints()
    view.holder:SetPoint("CENTER", p, "BOTTOMLEFT", x, y)
    view.holder:Show()
  end)
end

function RingView.hide(view)
  ns.Combat.after(view.key .. ":shown", function()
    RingView.setAim(view, nil)
    view.holder:Hide()
  end)
end

-- Aims at slot k (nil: nothing): hover look and gold pulse on the slot (a
-- greyed one too), the wedge turned toward it and its name under the badge.
-- Our own regions only: safe in combat.
function RingView.setAim(view, k)
  if k ~= nil and (type(k) ~= "number" or k < 1 or k > view.n) then k = nil end
  local old = view.aim
  if old and view.slots[old] then setHover(view.slots[old], false) end
  view.aim = k
  if not k then
    view.wedge:Hide()
    view.name:SetText("")
    return
  end
  setHover(view.slots[k], true)
  -- SetRotation turns counter-clockwise; the wedge angle is clockwise.
  view.wedge:SetTexture(T().ringWedge(view.total))
  view.wedge:SetRotation(-ns.Rings.wedgeAngle(view.total, k))
  view.wedge:Show()
  view.name:SetText(view.names[k] or "")
end

-- The secure button of slot k.
function RingView.slotAt(view, k)
  local st = view.slots[k]
  return st and st.button
end

ns.Skin.RingView = RingView

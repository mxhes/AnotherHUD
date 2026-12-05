local ADDON, ns = ...

-- The base of the approved button look (docs/mockups/APPROVED.md §4), shared
-- by the action buttons (Skin/Button.lua) and the totem slots
-- (Skin/TotemSlot.lua): the panel fill (Classic: the round tooltip edge,
-- Modern: the Rounded strip),
-- the skin's edge lines and the shading pick. Only ever called on frames we
-- created.
ns.Skin = ns.Skin or {}
local Base = {}

local function T() return ns.Theme end
local function D() return ns.Skin.Draw end

-- Adds the base regions to `st` (back: a BackdropTemplate frame, front: the
-- frame above the icon) and returns it.
function Base.build(st, back, front)
  st.back, st.front, st.rects = back, front, st.rects or {}
  st.fill = D().tile(back, "BACKGROUND")
  st.shade = D().rect(front, "ARTWORK")
  st.topLight = D().tile(front, "ARTWORK", 1)
  -- Blizzard skin: Blizzard's icon frame over the whole button
  st.frameArt = front:CreateTexture(nil, "OVERLAY")
  st.frameArt:Hide()
  return st
end

-- Blizzard skin: `icon` over the whole of `rel`, uncropped, its corners cut
-- by Blizzard's icon mask (one mask texture on st.art, made once).
function Base.nativeIcon(st, icon, rel)
  icon:ClearAllPoints()
  icon:SetAllPoints(rel)
  icon:SetTexCoord(0, 1, 0, 1)
  if not st.mask then
    st.mask = (st.art or st.front):CreateMaskTexture()
    st.mask:SetAtlas(T().atlas.mask)
    st.mask:SetAllPoints(rel)
    icon:AddMaskTexture(st.mask)
  end
end

-- Modern (APPROVED.md §11): the Rounded line on a frame of its own above
-- the icon, so no fill can show between icon and edge at any UI scale.
local function topEdge(st, on)
  if not on then
    if st.edge then st.edge:Hide() end
    return
  end
  if not st.edge then st.edge = CreateFrame("Frame", nil, st.front, "BackdropTemplate") end
  local Th = T()
  st.edge:SetAllPoints(st.front)
  st.edge:SetFrameLevel((st.front:GetFrameLevel() or 0) + 1)
  st.edge:SetBackdrop({ edgeFile = Th.textures.skinRounded, edgeSize = Th.sizes.roundedEdge })
  st.edge:Show()
end

-- Whether the icon goes under the top edge (Modern, not framed).
function Base.iconUnderEdge(st)
  return st.edge ~= nil and st.edge:IsShown() == true
end

-- Places `icon` in `rel` for the current skin: under the top edge it fills
-- `rel`, cut by the rounded mask (made and added once); else `e` inside,
-- without that mask.
-- UNVERIFIED (check in client): the mask's round corners line up with the
-- Rounded edge on 45 px action buttons and on smaller pet / stance buttons.
function Base.placeIcon(st, icon, rel, e)
  local Dr = D()
  if Base.iconUnderEdge(st) then
    Dr.inset(icon, rel, 0)
    if not st.roundMask then
      st.roundMask = st.front:CreateMaskTexture()
      st.roundMask:SetTexture(T().textures.iconMaskRounded)
      st.roundMask:SetAllPoints(rel)
    end
    if not st.roundMasked and icon.AddMaskTexture then
      icon:AddMaskTexture(st.roundMask)
      st.roundMasked = true
    end
    return
  end
  Dr.inset(icon, rel, e)
  if st.roundMasked and icon.RemoveMaskTexture then
    icon:RemoveMaskTexture(st.roundMask)
    st.roundMasked = false
  end
end

-- The edge colors for st.hover (st.framed: none, the bar frame draws them).
function Base.paintEdges(st)
  local border = st.border
  if st.framed then return end
  local edges = ns.Look.edges(border, st.hover)
  if border == "round" or border == "rounded" then
    local C = ns.Look.colors()
    local c = st.hover and C.buttonEdgeHover or C.panelBorder
    st.back:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    if st.edge then st.edge:SetBackdropBorderColor(c[1], c[2], c[3], 1) end
    return
  end
  for i, e in ipairs(edges) do D().tintAll(st.rects[i], e.color) end
end

-- Places and tints the base for the current skin. opts = { shading, framed }.
-- Returns the edge width (how far the icon sits inside).
function Base.layout(st, opts)
  local Th, Dr = T(), D()
  local B = Th.button
  local skin = ns.Look.skin()
  local border = skin.border
  local e = ns.Look.edgeWidth(border)
  local framed = opts.framed == true
  st.border, st.framed = border, framed

  -- Blizzard skin (APPROVED.md §10): Blizzard's icon frame only, no fill,
  -- edge lines or shading of ours; the icon fills the button.
  topEdge(st, not skin.native and not framed and border == "rounded")
  if skin.native then
    st.framed = false
    st.back:SetBackdrop(nil)
    st.fill:Hide()
    for _, r in ipairs(st.rects) do Dr.showAll(r, false) end
    Dr.showAll(st.shade, false)
    st.topLight:Hide()
    st.frameArt:SetAtlas(Th.atlas.frame)
    st.frameArt:SetAllPoints(st.front)
    st.frameArt:Show()
    return 0
  end
  st.frameArt:Hide()

  -- back: the fill, and for Classic the round tooltip edge
  local panel = ns.Look.colors().panelTint
  if framed then
    st.back:SetBackdrop(nil)
    st.fill:Hide()
  elseif border == "round" then
    local inset = 2
    st.back:SetBackdrop({ bgFile = Th.textures.parchment, edgeFile = Th.textures.frameBorder, tile = true,
      tileSize = Th.sizes.backdropTile, edgeSize = B.roundEdgeSize,
      insets = { left = inset, right = inset, top = inset, bottom = inset } })
    st.back:SetBackdropColor(panel[1], panel[2], panel[3], 1)
    st.fill:Hide()
  elseif border == "rounded" then
    -- Modern: the Rounded strip (1 px line, 4 px round corners)
    st.back:SetBackdrop(Th.backdropSpec("rounded"))
    st.back:SetBackdropColor(panel[1], panel[2], panel[3], 1)
    st.fill:Hide()
  else
    st.back:SetBackdrop(nil)
    Dr.inset(st.fill, st.back, 0)
    Dr.tint(st.fill, panel)
    st.fill:Show()
  end

  -- edge lines (not for round)
  local rects = (border == "round" or border == "rounded" or framed) and {} or Th.edgeRects(border)
  for i, r in ipairs(rects) do
    if not st.rects[i] then st.rects[i] = Dr.rect(st.front, "BORDER") end
    Dr.placeRect(st.rects[i], st.front, r.inset, 1)
    Dr.showAll(st.rects[i], true)
  end
  for i = #rects + 1, #st.rects do Dr.showAll(st.rects[i], false) end
  Base.paintEdges(st)

  -- shading inside the edge (Buttons pick)
  local shading = ns.Look.shading(opts.shading, skin)
  local pb = ns.Look.colors().panelBorder
  Dr.placeRect(st.shade, st.front, e, 1)
  st.topLight:Hide()
  if shading == "bronze" then
    Dr.tintAll(st.shade, Th.scaleColor(pb, 0.3), 0.85)
    Dr.showAll(st.shade, true)
    st.topLight:ClearAllPoints()
    st.topLight:SetPoint("TOPLEFT", st.front, "TOPLEFT", e + 1, -(e + 1))
    st.topLight:SetPoint("TOPRIGHT", st.front, "TOPRIGHT", -(e + 1), -(e + 1))
    st.topLight:SetHeight(8)
    Dr.tint(st.topLight, { 1, 0.86, 0.63 }, 0.18)
    st.topLight:Show()
  elseif shading == "raised" then
    local light, dark = Th.scaleColor(pb, 1.9), Th.scaleColor(pb, 0.25)
    Dr.tint(st.shade[1], light, 0.8); Dr.tint(st.shade[3], light, 0.8)
    Dr.tint(st.shade[2], dark, 0.9); Dr.tint(st.shade[4], dark, 0.9)
    Dr.showAll(st.shade, true)
  else
    Dr.showAll(st.shade, false)
  end
  return e
end

ns.Skin.Base = Base

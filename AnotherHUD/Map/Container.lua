local ADDON, ns = ...

-- The addon container (approved mockup 7, variant C): a badge on the map's
-- bottom left corner; a click opens a skinned panel beside the map with
-- every addon's minimap button on a ring, 4 per row, alphabetical. Each
-- button is collected once per frame: its parent, anchors, size, level,
-- alpha, border / background art and drag scripts are remembered and given
-- back by release. Addon buttons are other addons' frames (not Blizzard's);
-- nothing is written to Blizzard tables. Callers run scan / releaseAll out
-- of combat (ns.Combat.after); the addon's own moves re-queue the layout.
ns.Map = ns.Map or {}

local unpack = unpack or rawget(table, "unpack")
local Rules = ns.MinimapRules

local Container = {}
Container.__index = Container

-- frame levels in the panel: the skin panel, the rings, the buttons
local LEVEL = 20

-- def = { parent = frame (the badge's), anchor = frame (the map),
--   sources = fn() -> { frame, ... } }
function Container.new(def)
  local T = ns.Theme
  local self = setmetatable({ def = def, taken = {}, rings = {}, busy = false }, Container)
  if not Container.hidden then
    Container.hidden = CreateFrame("Frame")
    Container.hidden:Hide()
  end
  self.badge = ns.Map.Badge.create(def.parent)
  self.badge:setIcon(T.textures.container, T.gameIcons.container)
  self.badge.button:SetScript("OnClick", function() self:toggle() end)
  self.badge.button:Hide()
  -- UNVERIFIED (check in client): a full-screen button on UIParent in the
  -- DIALOG strata, one level below the panel, catches a click elsewhere.
  self.catcher = CreateFrame("Button", nil, UIParent)
  self.catcher:SetAllPoints(UIParent)
  self.catcher:SetFrameStrata("DIALOG")
  self.catcher:SetFrameLevel(LEVEL - 1)
  self.catcher:RegisterForClicks("AnyUp")
  self.catcher:SetScript("OnClick", function() self:close() end)
  self.catcher:Hide()
  self.panel = CreateFrame("Frame", nil, UIParent)
  self.panel:SetFrameStrata("DIALOG")
  self.panel:SetFrameLevel(LEVEL)
  self.panel:EnableMouse(true)
  -- many rows or a map near a screen edge: kept on screen
  self.panel:SetClampedToScreen(true)
  self.panel:Hide()
  self.skinPanel = ns.Units.Parts.Panel.create(self.panel)
  self.skinPanel.frame:SetFrameLevel(LEVEL)
  self.empty = self.panel:CreateFontString(nil, "OVERLAY")
  ns.Fonts.apply(self.empty, nil, T.sizes.minimap.containerFont)
  self.empty:SetPoint("CENTER", self.panel, "CENTER", 0, 0)
  self.empty:SetText(ns.L["No addon buttons"])
  self.empty:Hide()
  return self
end

-- Runs fn with the busy guard (our own moves don't re-queue the layout).
local function guarded(self, fn)
  self.busy = true
  local ok, err = pcall(fn)
  self.busy = false
  if not ok then error(err, 0) end
end

local function skinOf(self)
  return self.skin or ns.Theme.skins.classic
end

-- The badge centred on (x, y) frame pixels of the anchor's TOPLEFT, in the
-- badge look of skin (also the panel's skin); `text` the text style
-- (Fonts.style) of the empty text.
function Container:place(x, y, skin, text)
  self.skin, self.text = skin, text
  local b = self.badge
  b:layout(ns.Theme.sizes.minimap.cornerBadge, skinOf(self))
  b.button:ClearAllPoints()
  b.button:SetPoint("CENTER", self.def.anchor, "TOPLEFT", x, -y)
  b.button:Show()
end

function Container:hide()
  self:close()
  self.badge.button:Hide()
end

function Container:isOpen()
  return self.panel:IsShown() == true
end

-- Opening scans first (a button made since), out of combat only.
function Container:open()
  if not InCombatLockdown() then self:scan() end
  self.catcher:Show()
  self.panel:Show()
end

function Container:close()
  self.catcher:Hide()
  self.panel:Hide()
end

function Container:toggle()
  if self:isOpen() then self:close() else self:open() end
end

function Container:queueLayout()
  ns.Combat.after("minimap:containerLayout", function() self:layout() end)
end

-- The button's minimap border and background: LibDBIcon's fields and every
-- texture region with the usual minimap button art.
-- UNVERIFIED (check in client): LibDBIcon buttons keep their art in
-- `border` / `background`; GetRegions / GetTexture answer the regions and
-- their file IDs.
local function artOf(f)
  local list, seen = {}, {}
  local function add(r)
    if type(r) == "table" and not seen[r] then
      seen[r] = true
      list[#list + 1] = r
    end
  end
  add(f.border)
  add(f.background)
  for _, r in ipairs({ f:GetRegions() }) do
    if type(r) == "table" and type(r.GetTexture) == "function" and Rules.isButtonArt(r:GetTexture()) then add(r) end
  end
  return list
end

-- Calls f:method(...) when the frame has it (older clients lack the fixed
-- strata / level methods); answers its first return.
local function try(f, method, ...)
  if type(f[method]) == "function" then return f[method](f, ...) end
  return nil
end

-- Strata and level, also when the addon pinned them: LibDBIcon creates its
-- buttons MEDIUM, level 8, with SetFixedFrameStrata / SetFixedFrameLevel, so
-- SetParent and SetFrameLevel alone leave them under our DIALOG panel.
-- UNVERIFIED (check in client): IsFixedFrameStrata / IsFixedFrameLevel and
-- the Set* pair; LibDBIcon pins its buttons.
local function setLayer(f, strata, level, fixedStrata, fixedLevel)
  try(f, "SetFixedFrameStrata", false)
  try(f, "SetFixedFrameLevel", false)
  if strata then f:SetFrameStrata(strata) end
  if type(level) == "number" then f:SetFrameLevel(level) end
  if fixedStrata then try(f, "SetFixedFrameStrata", true) end
  if fixedLevel then try(f, "SetFixedFrameLevel", true) end
end

local function remember(f)
  local o = { parent = f:GetParent(), points = {}, width = f:GetWidth(), height = f:GetHeight(),
    level = f:GetFrameLevel(), strata = try(f, "GetFrameStrata"),
    fixedStrata = try(f, "IsFixedFrameStrata") and true or false,
    fixedLevel = try(f, "IsFixedFrameLevel") and true or false, alpha = f:GetAlpha(), art = {},
    dragStart = f:GetScript("OnDragStart"), dragStop = f:GetScript("OnDragStop") }
  for i = 1, (f:GetNumPoints() or 0) do o.points[i] = { f:GetPoint(i) } end
  for _, r in ipairs(artOf(f)) do o.art[#o.art + 1] = { region = r, parent = r:GetParent() } end
  return o
end

-- Hooks once per frame: the addon's moves and show / hide re-lay out the
-- grid, its fades are undone, a click closes the panel; all inert while the
-- button is not collected.
-- UNVERIFIED (check in client): hooksecurefunc and HookScript on other
-- addons' buttons.
local function hook(self, rec)
  local f = rec.button
  local function relayout()
    if self.busy or not rec.collected then return end
    self:queueLayout()
  end
  hooksecurefunc(f, "SetPoint", relayout)
  hooksecurefunc(f, "SetParent", relayout)
  hooksecurefunc(f, "SetSize", relayout)
  hooksecurefunc(f, "Show", relayout)
  hooksecurefunc(f, "Hide", relayout)
  hooksecurefunc(f, "SetAlpha", function()
    if self.busy or not rec.collected then return end
    guarded(self, function() f:SetAlpha(1) end)
  end)
  f:HookScript("OnClick", function()
    if rec.collected then self:close() end
  end)
  -- LibDBIcon's "show on mouseover" fades with an animation group
  -- (fadeOut), not SetAlpha: stopped while collected.
  -- UNVERIFIED (check in client): LibDBIcon buttons keep it in `fadeOut`
  -- and HookScript("OnPlay") works on it.
  local fade = f.fadeOut
  if type(fade) == "table" and type(fade.HookScript) == "function" then
    fade:HookScript("OnPlay", function(anim)
      if not rec.collected then return end
      anim:Stop()
      guarded(self, function() f:SetAlpha(1) end)
    end)
  end
end

local function collect(self, f)
  local rec = self.taken[f]
  if rec and rec.collected then return end
  if not rec then
    rec = { button = f, name = f:GetName() }
    self.taken[f] = rec
    hook(self, rec)
  end
  rec.original = remember(f)
  guarded(self, function()
    f:SetScript("OnDragStart", nil)
    f:SetScript("OnDragStop", nil)
    for _, a in ipairs(rec.original.art) do a.region:SetParent(Container.hidden) end
    f:SetParent(self.panel)
    local s = ns.Theme.sizes.minimap.containerButton
    f:SetSize(s, s)
    setLayer(f, "DIALOG", LEVEL + 2, rec.original.fixedStrata, rec.original.fixedLevel)
    f:SetAlpha(1)
  end)
  rec.collected = true
end

local function release(self, rec)
  local f, o = rec.button, rec.original
  rec.collected = false
  guarded(self, function()
    f:SetParent(o.parent)
    if #o.points > 0 then
      f:ClearAllPoints()
      for _, p in ipairs(o.points) do f:SetPoint(unpack(p)) end
    end
    if o.width and o.height then f:SetSize(o.width, o.height) end
    setLayer(f, o.strata, o.level, o.fixedStrata, o.fixedLevel)
    if o.alpha ~= nil then f:SetAlpha(o.alpha) end
    for _, a in ipairs(o.art) do a.region:SetParent(a.parent) end
    f:SetScript("OnDragStart", o.dragStart)
    f:SetScript("OnDragStop", o.dragStop)
  end)
end

-- Collects every addon button among def.sources() (each frame once), then
-- lays out the grid.
-- UNVERIFIED (check in client): GetObjectType / GetName answer plain
-- strings for addon buttons.
function Container:scan()
  for _, f in ipairs(self.def.sources() or {}) do
    -- a protected (secure) button would make the panel protected in
    -- combat: it stays where its addon put it
    if type(f) == "table" and type(f.GetObjectType) == "function"
      and not try(f, "IsProtected")
      and Rules.isAddonButton(f:GetObjectType(), f:GetName(), #artOf(f) > 0) then
      collect(self, f)
    end
  end
  self:layout()
end

function Container:releaseAll()
  for _, rec in pairs(self.taken) do
    if rec.collected then release(self, rec) end
  end
  self:close()
  self:layout()
end

-- The shown collected buttons, alphabetical, each on its ring in the grid;
-- the panel sized to them and opened on the side of the map with room.
function Container:layout()
  local T = ns.Theme
  local S = T.sizes.minimap
  local skin = skinOf(self)
  local shown = {}
  for _, rec in pairs(self.taken) do
    if rec.collected and rec.button:IsShown() then shown[#shown + 1] = rec end
  end
  table.sort(shown, function(a, b) return tostring(a.name) < tostring(b.name) end)
  local g = Rules.grid(#shown, ns.UnitLayout.edgeWidth(skin.border))
  local panel = self.panel
  panel:SetSize(g.w, g.h)
  self.skinPanel:layout({ skin = skin })
  ns.Fonts.apply(self.empty, self.text or ns.Fonts.style(skin), S.containerFont)
  for i, rec in ipairs(shown) do
    local x, y = g.cells[i][1], g.cells[i][2]
    local ring = self.rings[i]
    if not ring then
      ring = ns.Map.Badge.create(panel)
      ring.button:EnableMouse(false)
      ring.button:SetFrameLevel(LEVEL + 1)
      self.rings[i] = ring
    end
    ring:layout(S.containerButton, skin)
    ring.button:ClearAllPoints()
    ring.button:SetPoint("CENTER", panel, "TOPLEFT", x, -y)
    ring.button:Show()
    -- the addon may have moved it to another parent or size meanwhile
    guarded(self, function()
      local f = rec.button
      if f:GetParent() ~= panel then f:SetParent(panel) end
      f:SetSize(S.containerButton, S.containerButton)
      f:ClearAllPoints()
      f:SetPoint("CENTER", panel, "TOPLEFT", x, -y)
    end)
  end
  for i = #shown + 1, #self.rings do self.rings[i].button:Hide() end
  if #shown == 0 then self.empty:Show() else self.empty:Hide() end
  -- the map's left edge in UIParent units (the panel's), when the scales
  -- are plain numbers
  local anchor = self.def.anchor
  local left = anchor:GetLeft()
  local mine, theirs = try(anchor, "GetEffectiveScale"), try(UIParent, "GetEffectiveScale")
  if type(left) == "number" and type(mine) == "number" and type(theirs) == "number" and theirs > 0 then
    left = left * mine / theirs
  end
  panel:ClearAllPoints()
  if Rules.panelSide(left, g.w, S.containerSide) == "RIGHT" then
    panel:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", S.containerSide, 0)
  else
    panel:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMLEFT", -S.containerSide, 0)
  end
end

ns.Map.Container = Container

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
  self.badge:setIcon(T.textures.container)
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
  self.panel:Hide()
  self.skinPanel = ns.Units.Parts.Panel.create(self.panel)
  self.skinPanel.frame:SetFrameLevel(LEVEL)
  self.empty = self.panel:CreateFontString(nil, "OVERLAY")
  self.empty:SetFont(T.fonts.file, T.sizes.minimap.containerFont, "OUTLINE")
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
-- badge look of skin (also the panel's skin).
function Container:place(x, y, skin)
  self.skin = skin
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

local function remember(f)
  local o = { parent = f:GetParent(), points = {}, width = f:GetWidth(), height = f:GetHeight(),
    level = f:GetFrameLevel(), alpha = f:GetAlpha(), art = {},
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
  hooksecurefunc(f, "Show", relayout)
  hooksecurefunc(f, "Hide", relayout)
  hooksecurefunc(f, "SetAlpha", function()
    if self.busy or not rec.collected then return end
    guarded(self, function() f:SetAlpha(1) end)
  end)
  f:HookScript("OnClick", function()
    if rec.collected then self:close() end
  end)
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
    f:SetFrameLevel(LEVEL + 2)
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
    if type(o.level) == "number" then f:SetFrameLevel(o.level) end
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
    if type(f) == "table" and type(f.GetObjectType) == "function"
      and Rules.isAddonButton(f:GetObjectType(), f:GetName()) then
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
    guarded(self, function()
      rec.button:ClearAllPoints()
      rec.button:SetPoint("CENTER", panel, "TOPLEFT", x, -y)
    end)
  end
  for i = #shown + 1, #self.rings do self.rings[i].button:Hide() end
  if #shown == 0 then self.empty:Show() else self.empty:Hide() end
  local anchor = self.def.anchor
  panel:ClearAllPoints()
  if Rules.panelSide(anchor:GetLeft(), g.w, S.containerSide) == "RIGHT" then
    panel:SetPoint("BOTTOMLEFT", anchor, "BOTTOMRIGHT", S.containerSide, 0)
  else
    panel:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMLEFT", -S.containerSide, 0)
  end
end

ns.Map.Container = Container

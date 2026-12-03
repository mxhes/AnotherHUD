local ADDON, ns = ...

-- A minimap corner: one of Blizzard's own buttons (mail, group finder eye,
-- tracking) taken onto a corner of our map in the badge look. Blizzard's
-- frame stays the clickable part (its menus, tooltips and show / hide keep
-- working); its art goes into a hidden frame and a Badge is drawn as a
-- child of it, so the badge shows and hides with Blizzard's frame. All state
-- lives in the corner object, nothing is written to Blizzard's frames.
-- Callers run take / stash / release out of combat (ns.Combat.after).
ns.Map = ns.Map or {}

local unpack = unpack or rawget(table, "unpack")

local Corner = {}
Corner.__index = Corner

-- def = { get = fn() -> frame|nil, art = fn(frame) -> { region, ... },
--   icon = file, color = color|nil, onMoved = fn() }
function Corner.new(def)
  if not Corner.hidden then
    Corner.hidden = CreateFrame("Frame")
    Corner.hidden:Hide()
    -- Blizzard's mail frame ends its events with self:GetParent():Layout()
    -- (its home is a layout frame); the frames we park it on bring a no-op.
    Corner.hidden.Layout = function() end
  end
  return setmetatable({ def = def }, Corner)
end

-- Remembers the frame's first parent, anchors and size, and its art's
-- parents; hooks Blizzard's moves (once per frame).
-- UNVERIFIED (check in client): GetNumPoints / GetPoint answer the frame's
-- anchors; hooksecurefunc on a Blizzard frame's SetParent / SetPoint.
local function remember(self, f)
  if self.frame == f then return end
  self.frame = f
  local o = { parent = f:GetParent(), points = {}, width = f:GetWidth(), height = f:GetHeight(), art = {} }
  for i = 1, (f:GetNumPoints() or 0) do o.points[i] = { f:GetPoint(i) } end
  for _, r in ipairs(self.def.art(f) or {}) do o.art[#o.art + 1] = { region = r, parent = r:GetParent() } end
  self.original = o
  local function moved()
    if self.busy or not self.taken then return end
    if self.def.onMoved then self.def.onMoved() end
  end
  -- Blizzard's own moves are its latest wish (the eye gets its anchors from
  -- Edit Mode only after we took it): release gives that back.
  hooksecurefunc(f, "SetParent", function(_, p)
    if self.busy or not self.taken then return end
    if p ~= nil and p ~= Corner.hidden and p ~= self.holder then o.parent = p end
    moved()
  end)
  hooksecurefunc(f, "SetPoint", function()
    if self.busy or not self.taken then return end
    local points = {}
    for i = 1, (f:GetNumPoints() or 0) do
      local p = { f:GetPoint(i) }
      if p[2] ~= self.relTo then points[#points + 1] = p end
    end
    if #points > 0 then o.points = points end
    moved()
  end)
end

-- Runs fn with the busy guard (our own moves don't call onMoved).
local function guarded(self, fn)
  self.busy = true
  local ok, err = pcall(fn)
  self.busy = false
  if not ok then error(err, 0) end
end

-- Puts the frame centred on (x, y) frame pixels of relTo's TOPLEFT, on
-- parent, at the corner badge size, in the badge look of skin.
function Corner:take(parent, relTo, x, y, skin)
  local f = self.def.get()
  if not f then return end
  remember(self, f)
  local T = ns.Theme
  local d = T.sizes.minimap.cornerBadge
  -- our own holder (with a no-op Layout, see Corner.new) between the
  -- given parent and Blizzard's frame
  if not self.holder then
    self.holder = CreateFrame("Frame", nil, parent)
    self.holder.Layout = function() end
  end
  self.holder:SetParent(parent)
  self.holder:SetAllPoints(parent)
  self.relTo = relTo
  guarded(self, function()
    f:SetParent(self.holder)
    f:ClearAllPoints()
    f:SetPoint("CENTER", relTo, "TOPLEFT", x, -y)
    f:SetSize(d, d)
    for _, a in ipairs(self.original.art) do a.region:SetParent(Corner.hidden) end
  end)
  if not self.badge then
    self.badge = ns.Map.Badge.create(f)
    self.badge.button:EnableMouse(false)
    self.badge.button:SetAllPoints(f)
    self.badge:setIcon(self.def.icon, self.def.gameIcon)
    if self.def.color then self.badge:setIconColor(self.def.color) end
  end
  self.badge:layout(d, skin)
  self.badge.button:Show()
  self.taken = true
end

-- The frame into the hidden frame: Blizzard's later Show keeps it off screen.
function Corner:stash()
  local f = self.def.get()
  if not f then return end
  remember(self, f)
  guarded(self, function() f:SetParent(Corner.hidden) end)
  self.taken = true
end

-- Frame and art back to where Blizzard had them; the badge hidden.
function Corner:release()
  local f, o = self.frame, self.original
  if not f or not self.taken then return end
  self.taken = false
  guarded(self, function()
    f:SetParent(o.parent)
    if #o.points > 0 then
      f:ClearAllPoints()
      for _, p in ipairs(o.points) do f:SetPoint(unpack(p)) end
    end
    if o.width and o.height then f:SetSize(o.width, o.height) end
    for _, a in ipairs(o.art) do a.region:SetParent(a.parent) end
  end)
  if self.badge then self.badge.button:Hide() end
end

ns.Map.Corner = Corner

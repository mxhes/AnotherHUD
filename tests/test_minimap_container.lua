local h = ...
local fakes = dofile("tests/fakes.lua")
local unpack = unpack or table.unpack

-- The minimap addon container (Map/Container.lua): addons' minimap buttons
-- taken into a skinned panel grid behind a badge, and given back.

local function load()
  return h.load({ "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/UnitLayout.lua",
    "Core/Combat.lua", "Core/MinimapRules.lua", "Units/Parts/Ring.lua", "Units/Parts/Panel.lua",
    "Map/Badge.lua", "Map/Container.lua" })
end

local function lastPoint(f)
  for i = #f.calls, 1, -1 do
    if f.calls[i][1] == "SetPoint" then return f.calls[i] end
  end
end

-- A LibDBIcon-like button on `map`: 31 px, two anchors, border / background
-- art, an icon, drag scripts.
local function addon(name, map, opts)
  opts = opts or {}
  local b = fakes.frame(name)
  b._type = opts.type or "Button"
  b._parent, b._width, b._height = map, 31, 31
  b.points = { { "CENTER", map, "CENTER", -50, 60 }, { "TOPLEFT", map, "TOPLEFT", 1, -1 } }
  b.GetNumPoints = function(self) return #self.points end
  b.GetPoint = function(self, i) return unpack(self.points[i]) end
  b.border, b.background, b.icon = fakes.frame(), fakes.frame(), fakes.frame()
  b.border._texture, b.background._texture, b.icon._texture = 136430, 136467, 134400
  b.border._parent, b.background._parent, b.icon._parent = b, b, b
  b._regions = { b.border, b.background, b.icon }
  b.dragStart, b.dragStop = function() end, function() end
  b._scripts.OnDragStart, b._scripts.OnDragStop = b.dragStart, b.dragStop
  return b
end

-- fn(ns, client, c, map, list): a container on a map frame at _left (1500
-- unless opts.left), its sources the list (changeable by the test).
local function withContainer(opts, fn)
  opts = opts or {}
  local client = fakes.client({})
  local ok, err = pcall(function()
    local ns = load()
    local map = CreateFrame("Frame", "AnotherHUDMinimap", UIParent)
    map._left = opts.left or 1500
    local list = {}
    local c = ns.Map.Container.new({ parent = map, anchor = map, sources = function() return list end })
    c:place(16, 164, ns.Theme.skins.classic)
    fn(ns, client, c, map, list)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function cell(ns, i)
  local e = ns.UnitLayout.edgeWidth(ns.Theme.skins.classic.border)
  return ns.MinimapRules.grid(4, e).cells[i]
end

h.test("scan collects addon buttons alphabetically into the grid", function()
  withContainer({}, function(ns, _, c, map, list)
    local b, a = addon("B", map), addon("A", map)
    local frame = addon("C", map, { type = "Frame" })
    list[1], list[2], list[3] = b, a, frame
    c:scan()
    local p1, p2 = cell(ns, 1), cell(ns, 2)
    h.eq(a:GetParent(), c.panel)
    h.eq(lastPoint(a), { "SetPoint", "CENTER", c.panel, "TOPLEFT", p1[1], -p1[2] })
    h.eq(lastPoint(b), { "SetPoint", "CENTER", c.panel, "TOPLEFT", p2[1], -p2[2] })
    h.eq({ a._width, a._height }, { 26, 26 })
    h.eq(frame:GetParent(), map, "a frame is not a button")
    h.eq(#c.rings >= 2, true)
    h.eq(c.rings[1].button:IsShown(), true)
  end)
end)

h.test("collected buttons lose their border and dragging", function()
  withContainer({}, function(_, _, c, map, list)
    local a = addon("A", map)
    list[1] = a
    c:scan()
    h.eq(a.border:GetParent() ~= a, true, "border hidden")
    h.eq(a.background:GetParent() ~= a, true, "background hidden")
    h.eq(a.icon:GetParent(), a, "icon stays")
    h.eq(a:GetScript("OnDragStart"), nil)
    h.eq(a:GetScript("OnDragStop"), nil)
    a:SetAlpha(0)
    h.eq(a:GetAlpha(), 1, "kept visible")
  end)
end)

h.test("a hidden button takes no cell and the empty panel says so", function()
  withContainer({}, function(ns, _, c, map, list)
    local a, b = addon("A", map), addon("B", map)
    list[1], list[2] = a, b
    c:scan()
    a:Hide()
    local p1 = cell(ns, 1)
    h.eq(lastPoint(b), { "SetPoint", "CENTER", c.panel, "TOPLEFT", p1[1], -p1[2] })
    local e = ns.UnitLayout.edgeWidth(ns.Theme.skins.classic.border)
    local one = ns.MinimapRules.grid(1, e)
    h.eq({ c.panel._width, c.panel._height }, { one.w, one.h })
    h.eq(c.empty:IsShown(), false)
    b:Hide()
    h.eq(c.empty:IsShown(), true)
    h.eq(c.rings[1].button:IsShown(), false)
  end)
end)

h.test("the addon moving its button puts it back in its cell", function()
  withContainer({}, function(ns, client, c, map, list)
    local a = addon("A", map)
    list[1] = a
    c:scan()
    local p1 = cell(ns, 1)
    a:SetPoint("CENTER", map, "CENTER", 80, 0)
    h.eq(lastPoint(a), { "SetPoint", "CENTER", c.panel, "TOPLEFT", p1[1], -p1[2] })
    client.setCombat(true)
    a:SetPoint("CENTER", map, "CENTER", 80, 0)
    h.eq(lastPoint(a)[3], map, "nothing in combat")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(lastPoint(a), { "SetPoint", "CENTER", c.panel, "TOPLEFT", p1[1], -p1[2] })
  end)
end)

h.test("releaseAll gives everything back", function()
  withContainer({}, function(_, _, c, map, list)
    local a = addon("A", map)
    list[1] = a
    c:scan()
    c:releaseAll()
    h.eq(a:GetParent(), map)
    h.eq(lastPoint(a), { "SetPoint", "TOPLEFT", map, "TOPLEFT", 1, -1 })
    h.eq({ a._width, a._height }, { 31, 31 })
    h.eq(a.border:GetParent(), a)
    h.eq(a.background:GetParent(), a)
    h.eq(a:GetScript("OnDragStart"), a.dragStart)
    h.eq(a:GetScript("OnDragStop"), a.dragStop)
    -- released: the addon's own moves stay its own
    a:SetPoint("CENTER", map, "CENTER", 80, 0)
    h.eq(lastPoint(a)[3], map)
    -- collected again: one ring, one close per click
    c:scan()
    h.eq(a:GetParent(), c.panel)
    h.eq(#c.rings, 1)
    local closes = 0
    local close = c.close
    c.close = function(self) closes = closes + 1; close(self) end
    c:open()
    a._scripts.OnClick(a)
    h.eq(closes, 1)
  end)
end)

h.test("open, close, toggle and the catcher", function()
  withContainer({}, function(_, _, c, map, list)
    local a = addon("A", map)
    list[1] = a
    h.eq(c:isOpen(), false)
    c.badge.button._scripts.OnClick(c.badge.button)
    h.eq(c:isOpen(), true)
    h.eq(c.catcher:IsShown(), true)
    h.eq(a:GetParent(), c.panel, "opening scans")
    c.catcher._scripts.OnClick(c.catcher)
    h.eq(c:isOpen(), false)
    h.eq(c.catcher:IsShown(), false)
    c:toggle()
    a._scripts.OnClick(a)
    h.eq(c:isOpen(), false, "a click on a button closes")
    c:toggle()
    c:toggle()
    h.eq(c:isOpen(), false)
  end)
end)

h.test("the panel opens beside the map, right near the screen's left edge", function()
  withContainer({}, function(_, _, c, map)
    c:scan()
    h.eq(lastPoint(c.panel), { "SetPoint", "BOTTOMRIGHT", map, "BOTTOMLEFT", -8, 0 })
  end)
  withContainer({ left = 50 }, function(_, _, c, map)
    c:scan()
    h.eq(lastPoint(c.panel), { "SetPoint", "BOTTOMLEFT", map, "BOTTOMRIGHT", 8, 0 })
  end)
end)

h.test("a scan twice takes each button once", function()
  withContainer({}, function(_, _, c, map, list)
    local a = addon("A", map)
    list[1], list[2] = a, a
    c:scan()
    c:scan()
    local n = 0
    for _ in pairs(c.taken) do n = n + 1 end
    h.eq(n, 1)
    h.eq(#c.rings, 1)
  end)
end)

h.test("the badge sits on its corner in the container look", function()
  withContainer({}, function(ns, _, c, map)
    h.eq(lastPoint(c.badge.button), { "SetPoint", "CENTER", map, "TOPLEFT", 16, -164 })
    h.eq(c.badge.icon._texture, ns.Theme.textures.container)
    h.eq(c.badge.button:IsShown(), true)
    c:hide()
    h.eq(c.badge.button:IsShown(), false)
    h.eq(c:isOpen(), false)
  end)
end)

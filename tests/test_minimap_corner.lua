local h = ...
local fakes = dofile("tests/fakes.lua")
local unpack = unpack or table.unpack

-- The minimap corner part (Map/Corner.lua): a Blizzard frame taken onto a
-- map corner in the badge look, and given back.

local function load()
  return h.load({ "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/UnitLayout.lua",
    "Units/Parts/Ring.lua", "Map/Badge.lua", "Map/Corner.lua" })
end

local function withClient(fn)
  local client = fakes.client({})
  local ok, err = pcall(fn, load(), client)
  client.restore()
  if not ok then error(err, 0) end
end

-- A Blizzard frame (32 x 24, two anchors) with two art regions.
local function blizzard(home)
  local f = fakes.frame()
  f._parent, f._width, f._height = home, 32, 24
  f.points = { { "TOPLEFT", home, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", home, "BOTTOMRIGHT", -4, 4 } }
  f.GetNumPoints = function(self) return #self.points end
  f.GetPoint = function(self, i) return unpack(self.points[i]) end
  f.Icon, f.Shine = fakes.frame(), fakes.frame()
  f.Icon._parent, f.Shine._parent = f, f
  return f
end

local function lastPoint(f)
  for i = #f.calls, 1, -1 do
    if f.calls[i][1] == "SetPoint" then return f.calls[i] end
  end
end

local function setup(ns, opts)
  opts = opts or {}
  local home = fakes.frame()
  local host = CreateFrame("Frame", nil, UIParent)
  local b = blizzard(home)
  local moved = 0
  local c = ns.Map.Corner.new({
    get = function() if opts.none then return nil end return b end,
    art = function(f) return { f.Icon, f.Shine } end,
    icon = ns.Theme.textures.mail, color = opts.color,
    onMoved = function() moved = moved + 1 end,
  })
  return c, b, host, home, function() return moved end
end

h.test("take puts the frame on the corner", function()
  withClient(function(ns)
    local c, b, host = setup(ns)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    h.eq(b:GetParent():GetParent(), host, "on its holder on host")
    h.eq(lastPoint(b), { "SetPoint", "CENTER", host, "TOPLEFT", 16, -16 })
    h.eq({ b._width, b._height }, { 20, 20 })
    h.eq(b.Icon:GetParent(), ns.Map.Corner.hidden)
    h.eq(b.Shine:GetParent(), ns.Map.Corner.hidden)
    h.eq(c.badge.button:GetParent(), b, "the badge lives on the Blizzard frame")
    h.eq(c.badge.button._mouse, false, "clicks go to Blizzard's frame")
    h.eq(c.badge.icon._texture, ns.Theme.textures.mail)
    h.eq(c.badge.button:IsShown(), true)
  end)
end)

h.test("release gives everything back", function()
  withClient(function(ns)
    local c, b, host, home = setup(ns)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    b.calls = {}
    c:release()
    h.eq(b:GetParent(), home)
    local pts = {}
    for _, call in ipairs(b.calls) do
      if call[1] == "SetPoint" then pts[#pts + 1] = { call[2], call[3], call[4], call[5], call[6] } end
    end
    h.eq(pts, { { "TOPLEFT", home, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", home, "BOTTOMRIGHT", -4, 4 } })
    h.eq({ b._width, b._height }, { 32, 24 })
    h.eq(b.Icon:GetParent(), b)
    h.eq(b.Shine:GetParent(), b)
    h.eq(c.badge.button:IsShown(), false)
  end)
end)

h.test("take twice makes one badge", function()
  withClient(function(ns)
    local c, _, host = setup(ns)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    local first = c.badge
    c:release()
    c:take(host, host, 30, 30, ns.Theme.skins.slate)
    h.eq(c.badge, first)
  end)
end)

h.test("Blizzard moving it calls onMoved, our own moves don't", function()
  withClient(function(ns)
    local c, b, host, home, moved = setup(ns)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    h.eq(moved(), 0)
    b:SetPoint("CENTER", home, "CENTER", 0, 0)
    h.eq(moved(), 1)
    b:SetParent(home)
    h.eq(moved(), 2)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    c:stash()
    c:release()
    h.eq(moved(), 2)
  end)
end)

h.test("stash hides it in the hidden frame", function()
  withClient(function(ns)
    local c, b, host = setup(ns)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    c:stash()
    h.eq(b:GetParent(), ns.Map.Corner.hidden)
    h.eq(ns.Map.Corner.hidden:IsShown(), false)
  end)
end)

h.test("no frame, no error", function()
  withClient(function(ns)
    local c, _, host = setup(ns, { none = true })
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    c:stash()
    c:release()
    h.eq(c.badge, nil)
  end)
end)

h.test("a corner's icon color", function()
  withClient(function(ns)
    local c, _, host = setup(ns, { color = ns.Theme.colors.queue })
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    h.eq(c.badge.icon._color, { 0.45, 0.85, 1, 1 })
    local d = setup(ns)
    d:take(host, host, 16, 16, ns.Theme.skins.classic)
    local g = ns.Theme.colors.gold
    h.eq(d.badge.icon._color, { g[1], g[2], g[3], g[4] or 1 })
  end)
end)

-- Blizzard's mail frame ends its events with self:GetParent():Layout()
-- (Blizzard_Minimap Minimap.lua); real frames have no Layout, so the
-- frames we park it on must bring their own.
h.test("the frame's parent has a Layout, taken and stashed", function()
  withClient(function(ns)
    local c, b, host = setup(ns)
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    h.eq(type(rawget(b:GetParent(), "Layout")), "function", "taken")
    h.eq(b:GetParent():GetParent(), host, "its holder sits on the given parent")
    c:stash()
    h.eq(type(rawget(b:GetParent(), "Layout")), "function", "stashed")
  end)
end)

-- The eye has no anchors until Edit Mode places it, after we took it.
h.test("release uses Blizzard's latest anchors", function()
  withClient(function(ns)
    local c, b, host, home = setup(ns)
    b.points = {}
    c:take(host, host, 16, 16, ns.Theme.skins.classic)
    b.points = { { "TOPRIGHT", home, "BOTTOMLEFT", 5, 6 } }
    b:SetPoint("TOPRIGHT", home, "BOTTOMLEFT", 5, 6)
    b.calls = {}
    c:release()
    h.eq(lastPoint(b), { "SetPoint", "TOPRIGHT", home, "BOTTOMLEFT", 5, 6 })
  end)
end)

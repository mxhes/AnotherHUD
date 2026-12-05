local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/Combat.lua", "Core/Look.lua",
  "Core/Rings.lua", "Core/RingSlot.lua", "Skin/Blizzard.lua", "Skin/Draw.lua", "Skin/Glow.lua",
  "Skin/Base.lua", "Skin/RingView.lua" }

-- A client with a recording CreateFrame (kind, template, parent kept on the
-- frame) and slot info / attributes from the slot's id (id 99: unusable).
local function setup(opts)
  local client = fakes.client(opts)
  local plain = _G.CreateFrame
  _G.CreateFrame = function(kind, name, parent, template)
    local f = plain(kind, name, parent, template)
    f._kind, f._template, f._parent = kind, template, parent
    return f
  end
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.DB.profile().skin = "classic"; ns.Look.refresh() -- these tests check the leather look
  ns.RingSlot.info = function(slot)
    return { icon = "icon" .. slot.id, name = "Slot " .. slot.id, usable = slot.id ~= 99 }
  end
  ns.RingSlot.attributes = function(slot) return { type = "spell", spell = slot.id } end
  local function cleanup()
    for i = 1, 12 do _G["AnotherHUDRingSlot" .. i] = nil end
    client.restore()
  end
  return ns, client, cleanup
end

local function ringOf(n)
  local slots = {}
  for i = 1, n do slots[i] = { kind = "spell", id = i } end
  return { uid = "r1", name = "Travel", slots = slots }
end

local function centre(f)
  local p = f._points[1]
  return p[1], p[2], p[3], p[4], p[5]
end

h.test("create makes 12 secure slots in a hidden DIALOG holder", function()
  local ns, _, cleanup = setup()
  local view = ns.Skin.RingView.create(UIParent)
  h.eq(view.holder._strata, "DIALOG")
  h.eq(view.holder:IsShown(), false)
  for i = 1, 12 do
    local b = ns.Skin.RingView.slotAt(view, i)
    h.eq(b._name, "AnotherHUDRingSlot" .. i)
    h.eq(b._template, "SecureActionButtonTemplate")
  end
  cleanup()
end)

h.test("layout places n slots on the radius and hides the rest", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  V.layout(view, ringOf(5), {})
  local r = ns.Rings.radius(5)
  for k = 1, 5 do
    local b = V.slotAt(view, k)
    h.eq(b:IsShown(), true, "slot " .. k)
    local point, rel, relPoint, x, y = centre(b)
    h.eq({ point, rel, relPoint }, { "CENTER", view.holder, "CENTER" })
    local ex, ey = ns.Rings.slotPos(5, k, r)
    h.near(x, ex); h.near(y, ey)
    h.eq(b:GetAttribute("type"), "spell")
    h.eq(b:GetAttribute("spell"), k)
    h.eq(b:GetAttribute("useOnKeyDown"), false, "a click acts on the release")
    h.eq(view.slots[k].icon._texture, "icon" .. k)
  end
  for k = 6, 12 do h.eq(V.slotAt(view, k):IsShown(), false, "slot " .. k) end
  h.eq(view.plus.button:IsShown(), false)
  h.eq(view.hint.frame:IsShown(), false)
  h.eq(view.hub.label:GetText(), "Travel")
  cleanup()
end)

h.test("an unusable slot is greyed and a gone slot loses its attributes", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  local ring = ringOf(3)
  ring.slots[2].id = 99
  V.layout(view, ring, {})
  h.eq(view.slots[2].icon._desaturated, true)
  h.eq(view.slots[1].icon._desaturated, false)
  V.layout(view, ringOf(1), {})
  h.eq(V.slotAt(view, 2):GetAttribute("type"), nil)
  cleanup()
end)

h.test("slots use the shared gold cooldown font", function()
  local ns, _, cleanup = setup()
  local made = {}
  local size = ns.Look.fontSizes(8).cooldown
  local before = rawget(_G, "AnotherHUDCooldown" .. size) -- another test file may have made it
  _G["AnotherHUDCooldown" .. size] = nil
  local saved = rawget(_G, "CreateFont")
  _G.CreateFont = function(name) made[#made + 1] = name; local f = fakes.frame(name); _G[name] = f; return f end
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  local cd = view.slots[1].cooldown
  cd.SetCountdownFont = function(self, font) self._countdownFont = font end
  V.layout(view, ringOf(1), {})
  local name = ns.Skin.Draw.cooldownFont(size) -- already made: no second object
  h.eq(cd._countdownFont, name)
  h.eq(made, { name }) -- one font object, made by the shared helper
  _G[name] = before
  _G.CreateFont = saved
  cleanup()
end)

h.test("setAim shows the name and the wedge only when aimed", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  local ring = ringOf(5)
  ring.slots[2].id = 99 -- greyed: still lights up
  V.layout(view, ring, {})
  V.setAim(view, 2)
  h.eq(view.name:GetText(), "Slot 99")
  h.eq(view.wedge:IsShown(), true)
  h.eq(view.wedge._texture, ns.Theme.ringWedge(5))
  h.near(view.wedge._rotation, -ns.Rings.wedgeAngle(5, 2))
  h.eq(view.slots[2].glow.on, true)
  h.eq(view.slots[2].hoverFill:IsShown(), true)
  h.eq(view.slots[1].glow.on, nil)
  V.setAim(view, nil)
  h.eq(view.name:GetText(), "")
  h.eq(view.wedge:IsShown(), false)
  h.eq(view.slots[2].glow.on, false)
  h.eq(view.slots[2].hoverFill:IsShown(), false)
  cleanup()
end)

h.test("plus takes the next place", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  V.layout(view, ringOf(3), { plus = true })
  local r = ns.Rings.radius(4)
  h.eq(view.plus.button:IsShown(), true)
  local _, _, _, x, y = centre(view.plus.button)
  local ex, ey = ns.Rings.slotPos(4, 4, r)
  h.near(x, ex); h.near(y, ey)
  local _, _, _, x1, y1 = centre(V.slotAt(view, 2))
  ex, ey = ns.Rings.slotPos(4, 2, r)
  h.near(x1, ex); h.near(y1, ey)
  h.eq(view.radius, r)
  -- a full ring has no room
  V.layout(view, ringOf(12), { plus = true })
  h.eq(view.plus.button:IsShown(), false)
  h.eq(view.radius, ns.Rings.radius(12))
  cleanup()
end)

h.test("an empty ring shows the hint", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  V.layout(view, ringOf(0), {})
  h.eq(view.hint.frame:IsShown(), true)
  h.eq(view.hint.text:GetText(), "Drag something here or")
  h.eq(view.hint.label:GetText(), "Open setup")
  h.eq(view.hub.frame:IsShown(), true)
  for k = 1, 12 do h.eq(V.slotAt(view, k):IsShown(), false) end
  h.eq(view.band:IsShown(), false)
  -- without the setup window the button does nothing
  view.hint.button._scripts.OnClick(view.hint.button)
  local opened
  ns.UI = { RingSetup = { open = function(uid) opened = uid end } }
  view.hint.button._scripts.OnClick(view.hint.button)
  h.eq(opened, "r1")
  V.layout(view, ringOf(2), {})
  h.eq(view.hint.frame:IsShown(), false)
  h.eq(view.band:IsShown(), true)
  cleanup()
end)

h.test("the hint label follows the Font and Text shadow options, with the fallback", function()
  local ns, _, cleanup = setup()
  ns.UI = { Settings = { current = function(key)
    if key == "skin" then return "classic" end
    if key == "fontFace" then return "Inter" end
    if key == "fontShadow" then return true end
    return nil
  end } }
  ns.Look.refresh()
  local made = _G.CreateFrame
  _G.CreateFrame = function(...)
    local f = made(...)
    local cfs = f.CreateFontString
    f.CreateFontString = function(self, ...)
      local fs = cfs(self, ...)
      fs._refuse = { [ns.Theme.fontFiles.inter] = true }
      return fs
    end
    return f
  end
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  V.layout(view, ringOf(0), {})
  h.eq(view.hint.label._font, { ns.Theme.fontFiles.game, 9, "" })
  h.eq(view.hint.label._shadow, { 1, -1, 0, 0, 0, 1 })
  _G.CreateFrame = made
  cleanup()
end)

h.test("showAt keeps the ring on screen", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  V.layout(view, ringOf(4), {})
  V.showAt(view, 5, 500)
  local ex, ey = ns.Rings.clampCentre(5, 500, view.radius, 1920, 1080)
  local point, rel, relPoint, x, y = centre(view.holder)
  h.eq({ point, rel, relPoint }, { "CENTER", UIParent, "BOTTOMLEFT" })
  h.eq({ x, y }, { ex, ey })
  h.eq({ view.x, view.y }, { ex, ey })
  h.eq(view.holder:IsShown(), true)
  V.hide(view)
  h.eq(view.holder:IsShown(), false)
  cleanup()
end)

h.test("layout in combat is queued", function()
  local ns, client, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  client.setCombat(true)
  V.layout(view, ringOf(2), {})
  h.eq(V.slotAt(view, 1):GetAttribute("type"), nil)
  h.eq(V.slotAt(view, 1):IsShown(), false)
  client.setCombat(false)
  client.fire("PLAYER_REGEN_ENABLED")
  h.eq(V.slotAt(view, 1):GetAttribute("type"), "spell")
  h.eq(V.slotAt(view, 1):IsShown(), true)
  cleanup()
end)

h.test("a skin switch repaints the wedge, slot glow and texts", function()
  local ns, _, cleanup = setup()
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  V.layout(view, ringOf(5), {})
  ns.DB.profile().skin = "modern"; ns.Look.refresh()
  V.layout(view, ringOf(5), {})
  local hex = ns.Theme.colorToHex
  h.eq(hex(view.wedge._color), "e6ba66")
  h.eq(hex(view.slots[1].glow.parts[1]._color), "e6ba66")
  h.eq(view.name._font[1], ns.Theme.fontFiles.inter)
  cleanup()
end)

h.test("Blizzard ring slot: icon frame and hover atlases, Blizzard's cooldown", function()
  local ns, _, cleanup = setup()
  ns.DB.profile().skin = "blizzard"; ns.Look.refresh()
  local A = ns.Theme.atlas
  local V = ns.Skin.RingView
  local view = V.create(UIParent)
  local st = view.slots[1]
  local cdCalls = {}
  st.cooldown.SetCountdownFont = function() cdCalls[#cdCalls + 1] = "font" end
  st.cooldown.SetSwipeColor = function() cdCalls[#cdCalls + 1] = "swipe" end
  V.layout(view, ringOf(1), {})
  h.eq(st.frameArt._atlas, A.frame)
  h.eq(st.hoverFill._atlas, A.hover)
  h.eq(st.icon._masks[1]._atlas, A.mask)
  h.eq(st.count._fontObject, "NumberFontNormal")
  h.eq(cdCalls, {})
  cleanup()
end)

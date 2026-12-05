local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/Combat.lua", "Core/Look.lua",
  "Core/Totems.lua", "Skin/Draw.lua", "Skin/Base.lua", "Skin/TotemSlot.lua" }

-- A client with a recording CreateFrame (template kept on the frame), the
-- timer enums and a duration text binding that records what it is given.
local function setup()
  local client = fakes.client()
  local plain = _G.CreateFrame
  _G.CreateFrame = function(kind, name, parent, template)
    local f = plain(kind, name, parent, template)
    f._kind, f._template, f._parent = kind, template, parent
    return f
  end
  local binding = { calls = {} }
  for _, m in ipairs({ "SetFontString", "SetFormatter", "SetZeroDurationText", "SetUpdateInterval", "Enable",
    "Disable", "SetDuration" }) do
    binding[m] = function(_, v) binding.calls[#binding.calls + 1] = { m, v } end
  end
  local saved = { C_DurationUtil = rawget(_G, "C_DurationUtil"), Enum = rawget(_G, "Enum") }
  _G.C_DurationUtil = { CreateDurationTextBinding = function() return binding end }
  _G.Enum = { StatusBarTimerDirection = { RemainingTime = 1, ElapsedTime = 0 },
    StatusBarInterpolation = { Immediate = 0 } }
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  local holder, inner = fakes.frame(), fakes.frame()
  local function cleanup()
    _G.C_DurationUtil, _G.Enum = saved.C_DurationUtil, saved.Enum
    for i = 1, 4 do _G["AnotherHUDTotemSlot" .. i] = nil end
    client.restore()
  end
  return ns, holder, inner, binding, cleanup
end

local function last(binding, name)
  for i = #binding.calls, 1, -1 do
    if binding.calls[i][1] == name then return binding.calls[i] end
  end
end

h.test("a slot is a secure right-click destroy button", function()
  local ns, holder, inner, _, cleanup = setup()
  local st = ns.Skin.TotemSlot.create(holder, inner, 2)
  h.eq(st.button._template, "SecureActionButtonTemplate")
  h.eq(st.button._name, "AnotherHUDTotemSlot2")
  h.eq(st.button._parent, inner)
  h.eq(st.button:GetAttribute("type2"), "destroytotem")
  h.eq(st.button:GetAttribute("totem-slot"), 2)
  local p = st.button._points[1]
  h.eq({ p[1], p[2], p[3], p[4], p[5] }, { "TOPLEFT", inner, "TOPLEFT", 36, 0 })
  cleanup()
end)

h.test("set passes the duration through untouched", function()
  local ns, holder, inner, binding, cleanup = setup()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  local duration = fakes.secret()
  S.set(st, "icon-file", duration)
  h.eq(st.icon._texture, "icon-file")
  h.eq(st.drain._timer[1], duration)
  h.eq(st.drain._timer[3], 1) -- remaining time
  h.eq(last(binding, "SetDuration")[2], duration)
  h.eq(st.icon._shown, true)
  h.eq(st.drain._shown, true)
  h.eq(st.emptyFill._shown, false)
  cleanup()
end)

h.test("no duration: icon shown, empty time, full drain", function()
  local ns, holder, inner, _, cleanup = setup()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  S.set(st, "icon-file", nil)
  h.eq(st.icon._shown, true)
  h.eq(st.drain._value, 1)
  h.eq(st.time._text, "")
  cleanup()
end)

h.test("clear shows the empty look", function()
  local ns, holder, inner, _, cleanup = setup()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  S.set(st, "icon-file", fakes.secret())
  S.clear(st)
  h.eq(st.emptyFill._shown, true)
  h.eq(st.icon._shown, false)
  h.eq(st.drain._shown, false)
  h.eq(st.time._shown, false)
  cleanup()
end)

h.test("time text follows Show time left and the font size", function()
  local ns, holder, inner, _, cleanup = setup()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  h.eq(st.time._font[2], 11)
  h.eq(st.time._alpha, 1)
  S.layout(st, { timeText = false, fontSize = 14 })
  h.eq(st.time._font[2], 14)
  h.eq(st.time._alpha, 0)
  cleanup()
end)

h.test("the drain bar is 3 px, 2 px under the slot", function()
  local ns, holder, inner, _, cleanup = setup()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  h.eq(st.drain._height, 3)
  local pts = {}
  for _, p in ipairs(st.drain._points) do pts[p[1]] = { p[2], p[3], p[4], p[5] } end
  h.eq(pts.TOPLEFT, { st.button, "BOTTOMLEFT", 0, -2 })
  h.eq(pts.TOPRIGHT, { st.button, "BOTTOMRIGHT", 0, -2 })
  cleanup()
end)

h.test("a sample shows its static text and fill", function()
  local ns, holder, inner, binding, cleanup = setup()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  S.sample(st, ns.Totems.SAMPLES[2])
  h.eq(last(binding, "Disable") ~= nil, true)
  h.eq(st.time._text, "24")
  h.eq(st.drain._value, 0.4)
  h.eq(st.icon._shown, true)
  S.sample(st, ns.Totems.SAMPLES[4])
  h.eq(st.emptyFill._shown, true)
  h.eq(st.icon._shown, false)
  cleanup()
end)

h.test("Modern: the time text in Inter and amber", function()
  local ns, holder, inner, _, cleanup = setup()
  ns.DB.profile().skin = "modern"; ns.Look.refresh()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  h.eq(st.time._font[1], ns.Theme.fontFiles.inter)
  h.eq(ns.Theme.colorToHex(st.time._textColor), "e6ba66")
  cleanup()
end)

h.test("Modern totem slot: the icon fills the slot under the top edge and its rounded mask", function()
  local ns, holder, inner, _, cleanup = setup()
  ns.DB.profile().skin = "modern"; ns.Look.refresh()
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  h.eq(st.edge._shown, true)
  h.eq(st.edge._level > st.art._level, true)
  local tl
  for _, p in ipairs(st.icon._points or {}) do if p[1] == "TOPLEFT" then tl = { p[4], p[5] } end end
  h.eq(tl, { 0, 0 })
  h.eq(st.icon._masks[1]._texture, ns.Theme.textures.iconMaskRounded)
  cleanup()
end)

h.test("Blizzard totem slot: icon frame atlas, no drain bar, time under the icon", function()
  local ns, holder, inner, _, cleanup = setup()
  ns.DB.profile().skin = "blizzard"; ns.Look.refresh()
  local A = ns.Theme.atlas
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  h.eq(st.frameArt._atlas, A.frame); h.eq(st.frameArt._shown, true)
  h.eq(st.icon._masks[1]._atlas, A.mask)
  h.eq(st.hoverArt._atlas, A.hover); h.eq(st.downArt._atlas, A.down)
  h.eq(st.time._fontObject, "GameFontHighlightSmall")
  local p = st.time._points[1]
  h.eq({ p[1], p[2], p[3], p[4], p[5] }, { "TOP", st.button, "BOTTOM", 0, -ns.Totems.TIME_GAP })
  S.clear(st)
  h.eq(st.emptyFill._atlas, A.slot); h.eq(st.emptyFill._shown, true)
  S.set(st, "icon-file", fakes.secret())
  h.eq(st.drain._shown, false)
  S.sample(st, { icon = "x", text = "1:00", fill = 0.5 })
  h.eq(st.drain._shown, false)
  S.layout(st, { timeText = false })
  h.eq(st.time._alpha, 0)
  cleanup()
end)

h.test("final: Blizzard totem hover and pressed art sit above the icon", function()
  local ns, holder, inner, _, cleanup = setup()
  ns.DB.profile().skin = "blizzard"; ns.Look.refresh()
  local A = ns.Theme.atlas
  local S = ns.Skin.TotemSlot
  local st = S.create(holder, inner, 1)
  S.layout(st, {})
  S.layout(st, {}) -- a second layout hooks nothing twice
  h.eq(st.hoverArt._atlas, A.hover); h.eq(st.downArt._atlas, A.down)
  h.eq(st.hoverArt._shown, false); h.eq(st.downArt._shown, false)
  local b = st.button
  b:GetScript("OnEnter")(b); h.eq(st.hoverArt._shown, true)
  b:GetScript("OnMouseDown")(b); h.eq(st.downArt._shown, true)
  b:GetScript("OnMouseUp")(b); h.eq(st.downArt._shown, false)
  b:GetScript("OnLeave")(b); h.eq(st.hoverArt._shown, false)
  cleanup()
end)

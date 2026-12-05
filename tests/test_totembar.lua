local h = ...
local fakes = dofile("tests/fakes.lua")
local unpack = unpack or table.unpack

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/Modules.lua",
  "Core/Combat.lua", "Core/Options.lua", "Core/BarList.lua", "Core/Look.lua", "Core/Fade.lua", "Core/Totems.lua",
  "Skin/Draw.lua", "Skin/Base.lua", "Skin/TotemSlot.lua", "Skin/Fade.lua", "ActionBars/Totem.lua" }

-- A client with fake totems: totems[i] = { have, icon } (nil: empty slot).
local function setup(opts)
  opts = opts or {}
  local client = fakes.client()
  local totems = {}
  local durations = {}
  local saved = { GetTotemInfo = rawget(_G, "GetTotemInfo"), GetTotemDuration = rawget(_G, "GetTotemDuration"),
    TotemFrame = rawget(_G, "TotemFrame"), Enum = rawget(_G, "Enum") }
  _G.Enum = { StatusBarTimerDirection = { RemainingTime = 1 }, StatusBarInterpolation = { Immediate = 0 } }
  _G.GetTotemInfo = function(i)
    local t = totems[i]
    if not t then return false, "", 0, 0, nil end
    return t.have, "Totem", 0, 0, t.icon
  end
  _G.GetTotemDuration = function(i)
    durations[i] = durations[i] or fakes.secret(i)
    return durations[i]
  end
  if opts.totemFrame then _G.TotemFrame = fakes.frame("TotemFrame") end
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  local spec = ns.Modules.get("totem")
  local function cleanup()
    _G.GetTotemInfo, _G.GetTotemDuration, _G.TotemFrame = saved.GetTotemInfo, saved.GetTotemDuration,
      saved.TotemFrame
    _G.Enum = saved.Enum
    _G.AnotherHUDTotemBar = nil
    for i = 1, 4 do _G["AnotherHUDTotemSlot" .. i] = nil end
    ns.Skin.Fade.setCombat(false)
    ns.Skin.Fade.setEditMode(false)
    client.restore()
  end
  return ns, spec, client, totems, cleanup
end

local function hid(frame)
  for _, c in ipairs(frame.calls) do if c[1] == "Hide" then return true end end
  return false
end

h.test("the module: an own Edit Mode frame that hides TotemFrame", function()
  local ns, spec, _, _, cleanup = setup()
  h.eq(spec.kind, "bar")
  h.eq(spec.system, nil)
  h.eq(spec.defaultPosition, { point = "BOTTOM", x = 0, y = 230 })
  h.eq(spec.blizzard, { "TotemFrame" })
  h.eq(spec.defaults, { shading = "Skin", timeText = true, fontSize = 11, fadeAlpha = 100, fadeMouseover = true })
  local keys = {}
  for _, s in ipairs(spec.settings) do
    for _, c in ipairs(s.controls) do
      keys[#keys + 1] = c.key
      h.eq(type(c.tooltip), "string", c.key)
      h.eq(#c.label <= 24, true, c.label)
    end
  end
  h.eq(keys, { "shading", "timeText", "fontSize", "fadeAlpha", "fadeMouseover" })
  h.eq(ns.Options.get("totem", "fontSize"), 11)
  cleanup()
end)

h.test("no totem: the bar is invisible, not hidden", function()
  local ns, spec, _, _, cleanup = setup()
  spec.create(spec)
  local st = ns.BarModules.Totem.state()
  h.eq(spec.frame, st.holder)
  h.eq(#st.slots, 4)
  h.eq(st.inner._alpha, 0)
  h.eq(hid(st.inner), false)
  h.eq(hid(st.holder), false)
  cleanup()
end)

h.test("a totem placed in combat shows at once", function()
  local ns, spec, client, totems, cleanup = setup()
  spec.create(spec)
  client.setCombat(true)
  totems[1] = { have = true, icon = "searing" }
  client.fire("PLAYER_TOTEM_UPDATE", 1)
  local st = ns.BarModules.Totem.state()
  h.eq(st.inner._alpha, 1)
  h.eq(st.slots[1].icon._texture, "searing")
  h.eq(fakes.isSecret(st.slots[1].drain._timer[1]), true)
  h.eq(ns.Combat.pending(), 0)
  cleanup()
end)

h.test("a secret haveTotem counts as up", function()
  local ns, spec, client, totems, cleanup = setup()
  spec.create(spec)
  totems[2] = { have = fakes.secret(), icon = "stoneskin" }
  client.fire("PLAYER_TOTEM_UPDATE", 2)
  local st = ns.BarModules.Totem.state()
  h.eq(st.inner._alpha, 1)
  h.eq(st.slots[2].icon._texture, "stoneskin")
  cleanup()
end)

h.test("Edit Mode shows the samples; leaving it shows the real state", function()
  local ns, spec, _, _, cleanup = setup()
  spec.create(spec)
  local st = ns.BarModules.Totem.state()
  spec.onEditMode(spec, true)
  h.eq(st.inner._alpha, 1)
  h.eq(st.slots[2].time._text, "24")
  h.eq(st.slots[4].emptyFill._shown, true)
  spec.onEditMode(spec, false)
  h.eq(st.inner._alpha, 0)
  h.eq(st.slots[2].emptyFill._shown, true)
  cleanup()
end)

h.test("TotemFrame is moved to our hidden frame out of combat", function()
  local _, spec, _, _, cleanup = setup({ totemFrame = true })
  local tf = _G.TotemFrame
  spec.create(spec)
  local parent = tf:GetParent()
  h.eq(parent ~= nil, true)
  h.eq(parent:IsShown(), false)
  cleanup()
end)

h.test("turning it off asks for /reload", function()
  local ns, spec, _, _, cleanup = setup()
  spec.create(spec)
  h.eq(ns.Modules.setEnabled("totem", false), true)
  cleanup()
end)

h.test("a setting change re-lays out the slots and the fade", function()
  local ns, spec, _, _, cleanup = setup()
  spec.create(spec)
  ns.Options.set("totem", "fontSize", 14)
  local st = ns.BarModules.Totem.state()
  h.eq(st.slots[1].time._font[2], 14)
  ns.Options.set("totem", "fadeAlpha", 40)
  h.eq(ns.Skin.Fade.state("totem").frame._shown, true)
  cleanup()
end)

-- With the Edit Mode glue and its module toggle loaded (no LibEditMode).
local function setupGlue()
  local saved = FILES
  FILES = {}
  for _, f in ipairs(saved) do FILES[#FILES + 1] = f end
  for _, f in ipairs({ "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua", "EditMode/Checklist.lua", "UI/Settings.lua" }) do
    FILES[#FILES + 1] = f
  end
  local results = { setup() }
  FILES = saved
  results[1].Util.say = function() end -- the toggle's /reload and Edit Mode lines
  return unpack(results)
end

h.test("off then on keeps the one placed bar", function()
  local ns, _, _, _, cleanup = setupGlue()
  ns.EditMode.Glue.registerAll()
  local first = ns.BarModules.Totem.state().holder
  h.eq(first ~= nil, true)
  h.eq(ns.UI.Settings.toggleBar("totem", false), true)
  ns.UI.Settings.toggleBar("totem", true)
  h.eq(ns.BarModules.Totem.state().holder == first, true)
  cleanup()
end)

h.test("off at load, then on: the bar is created and placed", function()
  local ns, _, _, _, cleanup = setupGlue()
  ns.Modules.setEnabled("totem", false)
  ns.EditMode.Glue.registerAll()
  h.eq(ns.BarModules.Totem.state().holder, nil)
  ns.UI.Settings.toggleBar("totem", true)
  local holder = ns.BarModules.Totem.state().holder
  h.eq(holder ~= nil, true)
  local placed = false
  for _, c in ipairs(holder.calls) do if c[1] == "SetPoint" then placed = true end end
  h.eq(placed, true)
  cleanup()
end)

h.test("create twice keeps one bar", function()
  local ns, spec, _, _, cleanup = setup()
  spec.create(spec)
  local first = ns.BarModules.Totem.state().holder
  spec.create(spec)
  h.eq(ns.BarModules.Totem.state().holder == first, true)
  h.eq(#ns.BarModules.Totem.state().slots, 4)
  cleanup()
end)

local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua",
  "Core/Combat.lua", "Core/Look.lua", "ActionBars/Style.lua" }

local PER_RESTYLE = 5 -- Button, Autocast, TotemSlot, RingButtons, RingSetup

-- Style on a page with values `vals`; the relayout functions count calls.
local function load(vals)
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.UI = { Settings = { current = function(key) return vals[key] end } }
  local rec = { relayout = 0, layout = 0, say = {} }
  local function count() rec.relayout = rec.relayout + 1 end
  ns.Skin = { Button = { relayoutAll = count }, Autocast = { relayoutAll = count }, TotemSlot = { relayoutAll = count } }
  ns.UI.RingButtons = { relayoutAll = count }
  ns.UI.RingSetup = { widgets = { restyle = count } }
  ns.BarModules = { Common = { layoutAll = function() rec.layout = rec.layout + 1 end } }
  ns.Util.say = function(msg) rec.say[#rec.say + 1] = msg end
  ns.Look.refresh() -- the bars drawn at load
  return ns, rec
end

h.test("Modern to Classic restyles live", function()
  local client = fakes.client{}
  local vals = { skin = "Modern" }
  local ns, rec = load(vals)
  vals.skin = "Classic"
  h.eq(ns.ActionBars.Style.changed("skin"), false)
  h.eq(rec.relayout, PER_RESTYLE)
  h.eq(rec.layout, 1)
  h.eq(rec.say, {})
  h.eq(ns.Look.skin().id, "classic")
  client.restore()
end)

h.test("Modern to Blizzard asks for a /reload and keeps the drawn skin", function()
  local client = fakes.client{}
  local vals = { skin = "Modern" }
  local ns, rec = load(vals)
  vals.skin = "Blizzard"
  h.eq(ns.ActionBars.Style.changed("skin"), true)
  h.eq(#rec.say, 1)
  h.eq(rec.say[1], ns.L["Type /reload to apply"])
  h.eq(ns.Look.skin().id, "modern")
  h.eq(rec.relayout, 0)
  client.restore()
end)

h.test("Modern to Blizzard and back needs no /reload", function()
  local client = fakes.client{}
  local vals = { skin = "Modern" }
  local ns, rec = load(vals)
  vals.skin = "Blizzard"
  h.eq(ns.ActionBars.Style.changed("skin"), true)
  vals.skin = "Modern"
  h.eq(ns.ActionBars.Style.changed("skin"), false)
  h.eq(#rec.say, 1)
  h.eq(ns.Look.skin().id, "modern")
  -- the pin is cleared: a later Classic shows live
  vals.skin = "Classic"
  h.eq(ns.ActionBars.Style.changed("skin"), false)
  h.eq(ns.Look.skin().id, "classic")
  client.restore()
end)

h.test("Blizzard to Classic at load in Blizzard asks for a /reload", function()
  local client = fakes.client{}
  local vals = { skin = "Blizzard" }
  local ns, rec = load(vals)
  vals.skin = "Classic"
  h.eq(ns.ActionBars.Style.changed("skin"), true)
  h.eq(#rec.say, 1)
  h.eq(ns.Look.skin().id, "blizzard")
  h.eq(rec.relayout, 0)
  client.restore()
end)

h.test("a font change in combat restyles after combat", function()
  local client = fakes.client{ inCombat = true }
  local vals = { skin = "Modern", fontShadow = false }
  local ns, rec = load(vals)
  vals.fontShadow = true
  h.eq(ns.ActionBars.Style.changed("fontShadow"), false)
  h.eq(rec.relayout, 0)
  client.setCombat(false)
  client.fire("PLAYER_REGEN_ENABLED")
  h.eq(rec.relayout, PER_RESTYLE)
  h.eq(ns.Look.style().shadow, true)
  client.restore()
end)

h.test("a font change keeps the drawn skin when a unit frame's own skin differs", function()
  local client = fakes.client{}
  -- the page's Skin never used: Settings.current answers the Player
  -- frame's own Edit Mode skin, here Blizzard, while the bars are Modern
  local vals = {}
  local ns, rec = load(vals)
  h.eq(ns.Look.skin().id, "graphite")
  vals.skin = "Blizzard"
  vals.fontFace = "Inter"
  h.eq(ns.ActionBars.Style.changed("fontFace"), false)
  h.eq(ns.Look.skin().id, "graphite")
  h.eq(rec.say, {})
  h.eq(rec.relayout, PER_RESTYLE)
  h.eq(ns.Look.style().file, ns.Theme.fontFiles.inter)
  -- the skin was not re-read either: Classic on the frame, still Graphite
  vals.skin = "Classic"
  ns.ActionBars.Style.changed("fontOutline")
  h.eq(ns.Look.skin().id, "graphite")
  client.restore()
end)

h.test("other keys do nothing", function()
  local client = fakes.client{}
  local ns, rec = load({ skin = "Modern" })
  h.eq(ns.ActionBars.Style.changed("barTexture"), false)
  h.eq(rec.relayout, 0)
  h.eq(rec.layout, 0)
  h.eq(rec.say, {})
  client.restore()
end)

h.test("look: the bars restyle at once, no /reload line, the skin stays", function()
  local client = fakes.client{}
  local ns, rec = load({ skin = "Modern" })
  h.eq(ns.ActionBars.Style.changed("look"), false)
  h.eq(rec.relayout, PER_RESTYLE)
  h.eq(rec.say, {})
  h.eq(ns.Look.skin().id, "modern")
  client.restore()
end)

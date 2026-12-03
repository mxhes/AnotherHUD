local h = ...

-- LibEditMode's SettingType with and without the Divider row type.
local TYPES = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" }
-- With the library's Expander row type (foldable sections).
local FOLD = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider",
  Expander = "expander" }
local BASIC = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10 }

local function load()
  local ns = h.load({ "Core/Util.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
    "Core/Options.lua", "EditMode/Panel.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  local spec = ns.Modules.define{
    id = "m", label = "M", kind = "unit",
    defaults = { width = 200, mode = "a", on = true, tint = { 1, 0, 0, 1 } },
    settings = {
      { section = "Size", controls = {
        { key = "width", type = "slider", label = "Width", tooltip = "How wide", min = 80, max = 400, step = 1 },
        { key = "mode", type = "dropdown", label = "Mode", values = { "a", "b" } },
      } },
      { section = "Look", controls = {
        { key = "on", type = "checkbox", label = "Show" },
        { key = "tint", type = "color", label = "Tint" },
      } },
    },
  }
  return ns, spec
end

local function find(settings, name)
  for _, s in ipairs(settings) do
    if s.name == name then return s end
  end
end

h.test("slider maps min/max/step", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, TYPES)
  local s = find(settings, "Width")
  h.eq(s.kind, TYPES.Slider)
  h.eq(s.minValue, 80)
  h.eq(s.maxValue, 400)
  h.eq(s.valueStep, 1)
  h.eq(s.default, 200)
  h.eq(s.desc, "How wide")
  h.eq(s.get("Modern"), 200)
  local d = find(settings, "Mode")
  h.eq(d.kind, TYPES.Dropdown)
  h.eq(d.values, { { text = "a", value = "a" }, { text = "b", value = "b" } })
  h.eq(find(settings, "Show").kind, TYPES.Checkbox)
  h.eq(find(settings, "Tint").kind, TYPES.ColorPicker)
end)

h.test("colour opacity from the control or the default alpha", function()
  local ns, spec = load()
  h.eq(find(ns.EditMode.Panel.build(spec, TYPES), "Tint").hasOpacity, false)
  spec.settings[2].controls[2].hasOpacity = true
  h.eq(find(ns.EditMode.Panel.build(spec, TYPES), "Tint").hasOpacity, true)
  spec.settings[2].controls[2].hasOpacity = nil
  spec.defaults.tint = { 1, 0, 0, 0.5 }
  h.eq(find(ns.EditMode.Panel.build(spec, TYPES), "Tint").hasOpacity, true)
end)

h.test("one header per section", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, TYPES)
  h.eq(#settings, 6)
  h.eq(settings[1].kind, TYPES.Divider)
  h.eq(settings[1].name, "Size")
  h.eq(settings[4].kind, TYPES.Divider)
  h.eq(settings[4].name, "Look")
  -- without a Divider type: a disabled line carrying the section name
  local plain = ns.EditMode.Panel.build(spec, BASIC)
  h.eq(#plain, 6)
  h.eq(plain[1].name, "Size")
  h.eq(plain[1].disabled, true)
  h.eq(plain[4].name, "Look")
  h.eq(plain[4].disabled, true)
  local headers = 0
  for _, s in ipairs(plain) do if s.disabled then headers = headers + 1 end end
  h.eq(headers, 2)
end)

h.test("header rows take get and set (library Reset Settings)", function()
  local ns, spec = load()
  for _, types in ipairs({ TYPES, BASIC, { Expander = "expander", Slider = 2 } }) do
    local headers = 0
    for _, s in ipairs(ns.EditMode.Panel.build(spec, types)) do
      if s.name == "Size" or s.name == "Look" then
        headers = headers + 1
        h.eq(type(s.get), "function", s.name)
        h.eq(type(s.set), "function", s.name)
        s.set("Modern", s.default, true)
        s.get("Modern")
      end
    end
    h.eq(headers, 2)
  end
end)

h.test("set writes through Options.set", function()
  local ns, spec = load()
  local applied = {}
  spec.apply = function(_, key, value) applied[#applied + 1] = { key, value } end
  local settings = ns.EditMode.Panel.build(spec, TYPES)
  find(settings, "Width").set("Modern", 500, false)
  h.eq(ns.Options.get("m", "width"), 400) -- clamped by Options.set
  h.eq(find(settings, "Width").get("Modern"), 400)
  h.eq(applied, { { "width", 400 } })
  find(settings, "Mode").set("Modern", "zzz")
  h.eq(ns.Options.get("m", "mode"), "a")
  find(settings, "Show").set("Modern", false)
  h.eq(ns.Options.get("m", "on"), false)
end)

h.test("color goes through rgba tables", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, TYPES)
  local c = find(settings, "Tint")
  -- outside the client (no CreateColor) the value is the plain table
  h.eq(c.get("Modern"), { 1, 0, 0, 1 })
  local mixin = { GetRGBA = function() return 0, 0.5, 1, 0.8 end }
  c.set("Modern", mixin)
  h.eq(ns.Options.get("m", "tint"), { 0, 0.5, 1, 0.8 })
end)

h.test("no header row type at all still builds", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, { Slider = 2 })
  -- only the slider has a row type; headers fall back to nothing usable
  h.eq(find(settings, "Width").kind, 2)
  h.eq(find(settings, "Mode"), nil)
end)

h.test("foldable sections: expander headers, first open, rows hide when folded", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, FOLD)
  h.eq(#settings, 6)
  local size, look = settings[1], settings[4]
  h.eq(size.kind, FOLD.Expander)
  h.eq(size.name, "Size")
  h.eq(look.kind, FOLD.Expander)
  h.eq(size.get("Modern"), true, "first section starts open")
  h.eq(look.get("Modern"), false, "others start closed")
  local width, show = find(settings, "Width"), find(settings, "Show")
  h.eq(width.hidden("Modern"), false)
  h.eq(show.hidden("Modern"), true)
  look.set("Modern", true, false)
  h.eq(show.hidden("Modern"), false)
  size.set("Modern", false, false)
  h.eq(width.hidden("Modern"), true)
  h.eq(size.hidden, nil, "headers always show")
end)

h.test("fold state is saved per module and survives a rebuild", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, FOLD)
  settings[4].set("Modern", true, false)
  settings[1].set("Modern", false, false)
  h.eq(ns.db.panelOpen.m, { Size = false, Look = true })
  local again = ns.EditMode.Panel.build(spec, FOLD)
  h.eq(again[1].get("Modern"), false)
  h.eq(again[4].get("Modern"), true)
  h.eq(find(again, "Width").hidden("Modern"), true)
end)

h.test("library Reset Settings leaves the fold state alone", function()
  local ns, spec = load()
  local settings = ns.EditMode.Panel.build(spec, FOLD)
  settings[4].set("Modern", true, false)
  settings[4].set("Modern", settings[4].default, true)
  h.eq(settings[4].get("Modern"), true)
end)

h.test("without the Expander type nothing folds", function()
  local ns, spec = load()
  for _, types in ipairs({ TYPES, BASIC }) do
    for _, s in ipairs(ns.EditMode.Panel.build(spec, types)) do h.eq(s.hidden, nil, s.name) end
  end
end)

h.test("a control's own hidden reaches its row, with and without folding", function()
  local ns = load()
  local gone = false
  local spec = ns.Modules.define{ id = "h", label = "H", kind = "misc", defaults = { hide = false },
    settings = { { section = "AnotherHUD", controls = {
      { key = "hide", type = "checkbox", label = "Hide", hidden = function() return gone end },
    } } } }
  local plain = find(ns.EditMode.Panel.build(spec, TYPES), "Hide")
  local folded = find(ns.EditMode.Panel.build(spec, FOLD), "Hide")
  h.eq(plain.hidden("Modern"), false)
  h.eq(folded.hidden("Modern"), false, "first section is open")
  gone = true
  h.eq(plain.hidden("Modern"), true)
  h.eq(folded.hidden("Modern"), true)
  gone = false
  ns.db.panelOpen.h = { AnotherHUD = false }
  h.eq(folded.hidden("Modern"), true, "folded still hides")
end)

local function hideRow(settings)
  return find(settings, "Hide")
end

h.test("own panels get a Hide row hidden while the switch is off", function()
  local ns, spec = load()
  ns.Modules.define{ id = "qolsystems", label = "Q", kind = "misc", defaultEnabled = false }
  h.eq(hideRow(ns.EditMode.Panel.build(spec, TYPES)), nil, "no frame: no Hide row")
  spec.frame = {}
  for _, types in ipairs({ TYPES, FOLD }) do
    local settings = ns.EditMode.Panel.build(spec, types)
    local title = find(settings, "Quality of life")
    local row = hideRow(settings)
    h.eq(title ~= nil, true, "Quality of life header")
    h.eq(row.kind, types.Checkbox)
    h.eq(row.desc, "Hides this frame outside Edit Mode; it stays here to select")
    h.eq(row.default, false)
    h.eq(settings[#settings], row, "last row")
    h.eq(settings[#settings - 1], title, "header right before it")
    h.eq(title.hidden(), true, "header hidden while the switch is off")
    h.eq(row.hidden(), true, "row hidden while the switch is off")
    ns.Modules.setEnabled("qolsystems", true)
    h.eq(title.hidden(), false, "header shown with the switch on")
    h.eq(row.hidden(), false, "row shown with the switch on, section open by default")
    h.eq(row.get("Modern") == true, false)
    row.set("Modern", true)
    h.eq(ns.Options.get("m", "hide"), true)
    row.set("Modern", false)
    ns.Modules.setEnabled("qolsystems", false)
  end
end)

h.test("the Quality of life section is open by default, other sections keep their fold", function()
  local ns, spec = load()
  ns.Modules.define{ id = "qolsystems", label = "Q", kind = "misc", defaultEnabled = false }
  ns.Modules.setEnabled("qolsystems", true)
  spec.frame = {}
  local settings = ns.EditMode.Panel.build(spec, FOLD)
  h.eq(find(settings, "Quality of life").get("Modern"), true)
  h.eq(hideRow(settings).hidden(), false)
  h.eq(find(settings, "Size").get("Modern"), true, "first section open")
  h.eq(find(settings, "Look").get("Modern"), false, "second section folded")
  h.eq(find(settings, "Show").hidden("Modern"), true)
  find(settings, "Quality of life").set("Modern", false)
  h.eq(hideRow(settings).hidden(), true, "a saved fold still wins")
end)

h.test("the tooltip and qol children get no Hide row", function()
  local ns = load()
  ns.Modules.define{ id = "qolsystems", label = "Q", kind = "misc" }
  for _, id in ipairs({ "tooltip", "qol:buffs" }) do
    local s = ns.Modules.define{ id = id, label = id, kind = "misc", defaults = {}, settings = {} }
    s.frame = {}
    h.eq(hideRow(ns.EditMode.Panel.build(s, TYPES)), nil, id)
  end
end)

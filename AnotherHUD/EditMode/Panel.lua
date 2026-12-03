local ADDON, ns = ...

-- Builds a module's Edit Mode panel: turns its `settings` sections into
-- LibEditMode setting tables. Pure except that colors become ColorMixins
-- (CreateColor, looked up at call time) when the client has them.
ns.EditMode = ns.EditMode or {}
local Panel = {}

local L = ns.L

-- Stored colors are { r, g, b, a }; LibEditMode's color picker wants a
-- ColorMixin and hands one back.
local function toColor(v)
  if type(v) ~= "table" then return v end
  if CreateColor then return CreateColor(v[1], v[2], v[3], v[4] or 1) end
  return v
end

local function fromColor(c)
  if type(c) == "table" and type(c.GetRGBA) == "function" then
    local r, g, b, a = c:GetRGBA()
    return { r, g, b, a }
  end
  return c
end

local function dropdownValues(control)
  local out = {}
  for _, v in ipairs(control.values or {}) do
    out[#out + 1] = { text = L[tostring(v)], value = v }
  end
  return out
end

local KIND = { slider = "Slider", dropdown = "Dropdown", checkbox = "Checkbox", color = "ColorPicker" }

local function setting(spec, control, types)
  local kind = KIND[control.type] and types[KIND[control.type]]
  if kind == nil or type(control.key) ~= "string" then return nil end
  local id, key = spec.id, control.key
  local isColor = control.type == "color"
  local default = spec.defaults and spec.defaults[key]
  if default == nil then default = control.default end
  local s = {
    name = L[control.label or key],
    desc = control.tooltip and L[control.tooltip] or nil,
    kind = kind,
    default = isColor and toColor(default) or default,
    get = function(layoutName)
      local v = ns.Options.get(id, key)
      if isColor then return toColor(v) end
      return v
    end,
    set = function(layoutName, value)
      if isColor then value = fromColor(value) end
      ns.Options.set(id, key, value)
    end,
  }
  if control.type == "slider" then
    s.minValue, s.maxValue, s.valueStep = control.min, control.max, control.step
  elseif control.type == "dropdown" then
    if control.live then
      -- a list that grows (the Font list): read on each open, scrolling
      s.values = function() return dropdownValues(control) end
      s.height = 300
    else
      s.values = dropdownValues(control)
    end
  elseif isColor then
    local alpha = type(default) == "table" and default[4]
    s.hasOpacity = control.hasOpacity == true or (type(alpha) == "number" and alpha < 1)
  end
  return s
end

-- Fold state, account-wide: ns.db.panelOpen[moduleId][section] = true |
-- false; a section never set is open when it is the module's first.
local function openTable(id)
  local db = ns.db
  if not db then return nil end
  db.panelOpen = db.panelOpen or {}
  db.panelOpen[id] = db.panelOpen[id] or {}
  return db.panelOpen[id]
end

local function isOpen(id, section, first)
  local t = openTable(id)
  local v = t and t[section]
  if v == nil then return first end
  return v
end

-- The section title row: the library's Expander (the section folds; its
-- rows hide while closed), else a Divider, else a disabled checkbox line
-- carrying the name. Every header has a get / set, so a library Reset
-- Settings that calls set on every row cannot error; a reset leaves the
-- fold state alone. Returns the row and whether the section folds.
local function header(name, types, id, section, first)
  if types.Expander ~= nil then
    return { name = name, kind = types.Expander, default = first,
      get = function() return isOpen(id, section, first) end,
      set = function(_, v, fromReset)
        if fromReset then return end
        local t = openTable(id)
        if t then t[section] = v and true or false end
      end }, true
  end
  if types.Divider ~= nil then
    return { name = name, kind = types.Divider,
      get = function() return nil end, set = function() end }, false
  end
  if types.Checkbox ~= nil then
    return { name = name, kind = types.Checkbox, default = false, disabled = true,
      get = function() return false end, set = function() end }, false
  end
end

-- The QoL switch's Hide row on our own frames: a "Quality of life" section
-- with one checkbox, both hidden while the switch ("Hide in Edit Mode") is
-- off. Modules.isShown reads the value.
local function switchOff()
  return not ns.Modules.isEnabled("qolsystems")
end

local QOL_SECTION = { section = "Quality of life", hidden = switchOff, controls = {
  { key = "hide", type = "checkbox", label = "Hide", default = false,
    tooltip = "Hides this frame outside Edit Mode; it stays here to select", hidden = switchOff },
} }

-- The module's sections, plus the QoL section when its frame can take Hide.
local function sectionsOf(spec)
  local list = {}
  for i, section in ipairs(spec.settings or {}) do list[i] = section end
  if ns.Modules.canHide(spec) then list[#list + 1] = QOL_SECTION end
  return list
end

-- `types` is the library's SettingType table. Controls whose type the
-- library lacks are left out. section.hidden / control.hidden (functions):
-- the header / row also hides while they say so.
function Panel.build(spec, types)
  types = types or {}
  local out = {}
  for i, section in ipairs(sectionsOf(spec)) do
    local name = section.section
    local first = i == 1 or section == QOL_SECTION
    local title, folds
    if type(name) == "string" then
      title, folds = header(L[name], types, spec.id, name, first)
    end
    if title then
      local gone = section.hidden
      if type(gone) == "function" then title.hidden = function() return gone() and true or false end end
      out[#out + 1] = title
    end
    for _, control in ipairs(section.controls or {}) do
      local s = setting(spec, control, types)
      if s then
        local own = type(control.hidden) == "function" and control.hidden or nil
        if folds then
          s.hidden = function()
            if own and own() then return true end
            return not isOpen(spec.id, name, first)
          end
        elseif own then
          s.hidden = function() return own() and true or false end
        end
        out[#out + 1] = s
      end
    end
  end
  return out
end

ns.EditMode.Panel = Panel

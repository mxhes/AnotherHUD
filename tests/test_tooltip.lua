local h = ...
local fakes = dofile("tests/fakes.lua")

-- The Tooltip module (Misc/Tooltip.lua) loaded from the .toc and started
-- through Core.init with a fake client, a fake LibEditMode, a fake
-- GameTooltip (records SetOwner / SetScale / ClearAllPoints) and a fake
-- GameTooltip_SetDefaultAnchor that places it the way Blizzard does.

local BLIZZARD = { "PlayerFrame", "PlayerCastingBarFrame", "TargetFrame", "FocusFrame", "PetFrame",
  "PartyFrame", "CompactPartyFrame", "BossTargetFrameContainer", "StatusTrackingBarManager",
  "MinimapCluster", "Minimap" }

local function fakeLem()
  local lem = { SettingType = { Checkbox = 1, Slider = 2, Dropdown = 3, Divider = 4 }, callbacks = {}, frames = {} }
  function lem:AddFrame(frame, _, _, name) self.frames[#self.frames + 1] = { frame = frame, name = name } end
  function lem:AddFrameSettings() end
  function lem:AddFrameSettingsButtons() end
  -- as the real library: every registered callback runs, in order
  function lem:RegisterCallback(name, fn)
    local prev = self.callbacks[name]
    self.callbacks[name] = prev and function(...) prev(...); fn(...) end or fn
  end
  function lem:GetActiveLayoutName() return "Modern" end
  return lem
end

local function fakeTip(name)
  local tip = fakes.frame(name)
  function tip:SetOwner(...) self.calls[#self.calls + 1] = { "SetOwner", ... } end
  function tip:SetScale(s) self._scale = s end
  function tip:ClearAllPoints() self.calls[#self.calls + 1] = { "ClearAllPoints" } end
  return tip
end

local function last(f, name)
  local p
  for _, c in ipairs(f.calls) do if c[1] == name then p = c end end
  return p
end

-- Runs fn(ns, tip, lem) after Core.init.
local function withTooltip(fn)
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 42,
    health = 100, healthMax = 100, isPlayer = true } })
  local lem = fakeLem()
  local tip = fakeTip("GameTooltip")
  local globals = {
    LibStub = fakes.libstub({ LibEditMode = lem }),
    AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL, EditModeManagerFrame = fakes.NIL,
    GameTooltip = tip,
    GameTooltip_SetDefaultAnchor = function(t, parent)
      t:SetOwner(parent, "ANCHOR_NONE")
      t:ClearAllPoints()
      t:SetPoint("BOTTOMRIGHT", UIParent, "BOTTOMRIGHT", -95, 110)
    end,
  }
  for _, name in ipairs(BLIZZARD) do globals[name] = fakes.frame(name) end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    fn(ns, tip, lem)
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end

h.test("the tooltip module registers with Edit Mode and the checklist", function()
  withTooltip(function(ns, _, lem)
    local spec = ns.Modules.get("tooltip")
    h.eq(spec.kind, "misc")
    h.eq(spec.label, "Tooltip")
    h.eq(spec.blizzard, nil, "hides no Blizzard frame")
    h.eq(spec.defaultPosition, { point = "BOTTOMRIGHT", x = -95, y = 110 })
    h.eq(spec.frame:GetName(), "AnotherHUDTooltipAnchor")
    h.eq({ spec.frame._width, spec.frame._height }, { 200, 80 })
    h.eq(spec.frame._mouse, false, "never takes clicks")
    local found
    for _, e in ipairs(lem.frames) do if e.frame == spec.frame then found = e.name end end
    h.eq(found, "Tooltip", "registered with LibEditMode")
    local listed = false
    for _, e in ipairs(ns.EditMode.Checklist.entries()) do if e.id == "tooltip" then listed = true end end
    h.eq(listed, true, "listed in the checklist")
    h.eq(ns.Options.get("tooltip", "pinCursor"), false)
    h.eq(ns.Options.get("tooltip", "cursorX"), 16)
    h.eq(ns.Options.get("tooltip", "cursorY"), 4)
    h.eq(ns.Options.get("tooltip", "scale"), 100)
  end)
end)

h.test("the default anchor moves to the anchor frame by its point", function()
  withTooltip(function(ns, tip)
    local anchor = ns.Modules.get("tooltip").frame
    local owner = fakes.frame("Owner")
    GameTooltip_SetDefaultAnchor(tip, owner)
    h.eq(last(tip, "SetPoint"), { "SetPoint", "BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 0, 0 })
    h.eq(last(tip, "SetOwner"), { "SetOwner", owner, "ANCHOR_NONE" }, "owner left as Blizzard set it")
    -- dragged to the top left third: the library anchors it by TOPLEFT
    anchor:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 40, -40)
    GameTooltip_SetDefaultAnchor(tip, owner)
    h.eq(last(tip, "SetPoint"), { "SetPoint", "TOPLEFT", anchor, "TOPLEFT", 0, 0 })
  end)
end)

h.test("pin to cursor follows the mouse with the offsets", function()
  withTooltip(function(ns, tip)
    ns.Options.set("tooltip", "pinCursor", true)
    ns.Options.set("tooltip", "cursorX", 20)
    local owner = fakes.frame("Owner")
    local before = #tip.calls
    GameTooltip_SetDefaultAnchor(tip, owner)
    h.eq(last(tip, "SetOwner"), { "SetOwner", owner, "ANCHOR_CURSOR_RIGHT", 20, 4 })
    local moved = false
    for i = before + 1, #tip.calls do
      local c = tip.calls[i]
      if c[1] == "SetPoint" and c[3] == ns.Modules.get("tooltip").frame then moved = true end
    end
    h.eq(moved, false, "not anchored to the frame")
  end)
end)

h.test("other tooltips through the default anchor are left alone", function()
  withTooltip(function(_, _)
    local other = fakeTip("ShoppingTooltip1")
    GameTooltip_SetDefaultAnchor(other, fakes.frame("Owner"))
    h.eq(#other.calls, 3, "only Blizzard's three calls")
  end)
end)

h.test("scale applies and the module off leaves the tooltip to Blizzard", function()
  withTooltip(function(ns, tip)
    h.eq(tip._scale, 1)
    ns.Options.set("tooltip", "scale", 120)
    h.eq(tip._scale, 1.2)
    ns.EditMode.Checklist.toggle("tooltip", false)
    h.eq(tip._scale, 1, "scale back to 1")
    local spec = ns.Modules.get("tooltip")
    h.eq(spec.frame:IsShown(), false, "anchor frame hidden")
    local before = #tip.calls
    GameTooltip_SetDefaultAnchor(tip, fakes.frame("Owner"))
    h.eq(#tip.calls - before, 3, "only Blizzard's three calls")
  end)
end)

h.test("tooltip texts have German entries", function()
  local strings
  local fake = { Locale = { register = function(_, s) strings = s end } }
  local chunk = assert(loadfile("AnotherHUD/Locales/deDE.lua"))
  chunk("AnotherHUD", fake)
  for _, key in ipairs({ "Tooltip", "Pin to cursor", "Cursor offset X", "Cursor offset Y", "Scale" }) do
    h.eq(type(strings[key]), "string", key)
  end
end)

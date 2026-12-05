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

-- Unit info (class colors, target) -------------------------------------------

-- Runs fn(ns, tip, lines, colors) with unit fakes: `u` = { player = bool,
-- class = "MAGE", target = { exists, name, isMe } }.
local function withUnit(u, fn)
  withTooltip(function(ns, tip)
    local lines, colors = {}, {}
    function tip:GetUnit() return "Name", "mouseover" end
    function tip:AddDoubleLine(a, b) lines[#lines + 1] = a .. " " .. tostring(b) end
    function tip:Show() lines.shown = true end
    local left = { SetTextColor = function(_, r, g, b) colors[#colors + 1] = { r, g, b } end }
    local t = u.target or {}
    local globals = {
      GameTooltipTextLeft1 = left,
      RAID_CLASS_COLORS = { MAGE = { r = 0.25, g = 0.78, b = 0.92 } },
      UnitIsPlayer = function() return u.player == true end,
      UnitClass = function() return "Mage", u.class end,
      UnitExists = function() return t.exists == true end,
      UnitName = function() return t.name end,
      UnitIsUnit = function() return t.isMe == true end,
    }
    fakes.withGlobals(globals, function() fn(ns, tip, lines, colors) end)
  end)
end

h.test("unit info options are on by default and in the Tooltip panel", function()
  withTooltip(function(ns)
    h.eq(ns.Options.get("tooltip", "classColor"), true)
    h.eq(ns.Options.get("tooltip", "showTarget"), true)
    local found = {}
    for _, sec in ipairs(ns.Modules.get("tooltip").settings) do
      if sec.section == "Unit info" then
        for _, c in ipairs(sec.controls) do found[#found + 1] = c.key .. ":" .. c.type end
      end
    end
    h.eq(found, { "classColor:checkbox", "showTarget:checkbox", "guildRank:checkbox", "showIds:checkbox" })
    h.eq(ns.Options.get("tooltip", "guildRank"), true)
    h.eq(ns.Options.get("tooltip", "showIds"), false)
  end)
end)

h.test("both options off: the unit tooltip is untouched", function()
  withUnit({ player = true, class = "MAGE", target = { exists = true, name = "Bob" } }, function(ns, tip, lines, colors)
    ns.Options.set("tooltip", "classColor", false)
    ns.Options.set("tooltip", "showTarget", false)
    ns.Tooltip.onUnit(tip)
    h.eq(lines, {})
    h.eq(colors, {})
  end)
end)

h.test("class colors recolor a player's name line, not a creature's", function()
  withUnit({ player = true, class = "MAGE" }, function(ns, tip, _, colors)
    ns.Options.set("tooltip", "classColor", true)
    ns.Tooltip.onUnit(tip)
    h.eq(colors, { { 0.25, 0.78, 0.92 } })
  end)
  withUnit({ player = false, class = "MAGE" }, function(ns, tip, _, colors)
    ns.Options.set("tooltip", "classColor", true)
    ns.Tooltip.onUnit(tip)
    h.eq(colors, {})
  end)
end)

h.test("show target adds a Targeting line, you for the player, nothing without a target", function()
  withUnit({ target = { exists = true, name = "Bob" } }, function(ns, tip, lines)
    ns.Options.set("tooltip", "showTarget", true)
    ns.Tooltip.onUnit(tip)
    h.eq(lines, { "Targeting: Bob", shown = true })
  end)
  withUnit({ target = { exists = true, name = "Me", isMe = true } }, function(ns, tip, lines)
    ns.Options.set("tooltip", "showTarget", true)
    ns.Tooltip.onUnit(tip)
    h.eq(lines, { "Targeting: you", shown = true })
  end)
  withUnit({ target = { exists = false } }, function(ns, tip, lines)
    ns.Options.set("tooltip", "showTarget", true)
    ns.Tooltip.onUnit(tip)
    h.eq(lines, {})
  end)
end)

h.test("the Tooltip module off: unit info still works (it is its own switch)", function()
  withUnit({ player = true, class = "MAGE", target = { exists = true, name = "Bob" } }, function(ns, tip, lines, colors)
    ns.EditMode.Checklist.toggle("tooltip", false)
    ns.Tooltip.onUnit(tip)
    h.eq(lines, { "Targeting: Bob", shown = true })
    h.eq(colors, { { 0.25, 0.78, 0.92 } })
  end)
end)

h.test("no unit or missing unit calls: no error", function()
  withTooltip(function(ns, tip)
    ns.Options.set("tooltip", "classColor", true)
    ns.Options.set("tooltip", "showTarget", true)
    function tip:GetUnit() return nil end
    ns.Tooltip.onUnit(tip)
    function tip:GetUnit() return "Name", "mouseover" end
    ns.Tooltip.onUnit(tip)
    ns.Tooltip.onUnit(nil)
    h.eq(true, true)
  end)
end)

h.test("unit info texts have German entries", function()
  local strings
  local fake = { Locale = { register = function(_, s) strings = s end } }
  assert(loadfile("AnotherHUD/Locales/deDE.lua"))("AnotherHUD", fake)
  for _, key in ipairs({ "Unit info", "Class colors", "Show target", "Targeting:", "you" }) do
    h.eq(type(strings[key]), "string", key)
  end
end)

h.test("secret values: a secret class file does not recolor, a secret target name still reaches the widget", function()
  local secret = fakes.secret
  withUnit({ player = true, class = "MAGE", target = { exists = true, name = secret("name") } }, function(ns, tip, lines, colors)
    ns.Options.set("tooltip", "classColor", true)
    ns.Options.set("tooltip", "showTarget", true)
    _G.UnitClass = function() return "Mage", secret("class") end
    ns.Tooltip.onUnit(tip)
    h.eq(colors, {}, "a secret class file is dropped")
    h.eq(#lines, 1, "the secret name went to AddDoubleLine unread")
  end)
end)

h.test("secret values: a secret unit token or secret booleans change nothing and raise nothing", function()
  local secret = fakes.secret
  withUnit({ player = true, class = "MAGE", target = { exists = true, name = "Bob" } }, function(ns, tip, lines, colors)
    ns.Options.set("tooltip", "classColor", true)
    ns.Options.set("tooltip", "showTarget", true)
    function tip:GetUnit() return "Name", secret("unit") end
    ns.Tooltip.onUnit(tip)
    function tip:GetUnit() return "Name", "mouseover" end
    _G.UnitIsPlayer = function() return secret("b") end
    _G.UnitExists = function() return secret("b") end
    ns.Tooltip.onUnit(tip)
    h.eq(lines, {})
    h.eq(colors, {})
  end)
end)

h.test("a target without a readable name adds no line", function()
  withUnit({ target = { exists = true, name = nil } }, function(ns, tip, lines)
    ns.Options.set("tooltip", "showTarget", true)
    ns.Tooltip.onUnit(tip)
    h.eq(lines, {})
  end)
end)

h.test("the unit hook goes to onUnit through HookScript when TooltipDataProcessor is missing", function()
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 42,
    health = 100, healthMax = 100, isPlayer = true } })
  local lem = fakeLem()
  local tip = fakeTip("GameTooltip")
  local hooked = {}
  function tip:HookScript(name, f) hooked[#hooked + 1] = { name, f } end
  local globals = { LibStub = fakes.libstub({ LibEditMode = lem }), AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL,
    EditModeManagerFrame = fakes.NIL, GameTooltip = tip, TooltipDataProcessor = fakes.NIL,
    GameTooltip_SetDefaultAnchor = function() end }
  for _, name in ipairs(BLIZZARD) do globals[name] = fakes.frame(name) end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    h.eq(#hooked, 1)
    h.eq(hooked[1][1], "OnTooltipSetUnit")
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end)

h.test("the unit hook is installed even with the Tooltip module off", function()
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 42,
    health = 100, healthMax = 100, isPlayer = true } })
  local tip = fakeTip("GameTooltip")
  local hooked = {}
  function tip:HookScript(name, f) hooked[#hooked + 1] = { name, f } end
  local saved = { profiles = { Default = { modules = { tooltip = { enabled = false } } } } }
  local globals = { LibStub = fakes.libstub({ LibEditMode = fakeLem() }), AnotherHUDDB = saved, AnotherHUDCharDB = fakes.NIL,
    EditModeManagerFrame = fakes.NIL, GameTooltip = tip, TooltipDataProcessor = fakes.NIL,
    GameTooltip_SetDefaultAnchor = function() end }
  for _, name in ipairs(BLIZZARD) do globals[name] = fakes.frame(name) end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    h.eq(ns.Modules.isEnabled("tooltip"), false)
    h.eq(#hooked, 1)
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end)

-- Guild rank and item / spell IDs ----------------------------------------------

local function guildLine(text)
  local line = { text = text }
  function line:GetText() return self.text end
  function line:SetText(t) self.text = t end
  return line
end

-- Runs fn(ns, tip, line) as a player with the guild "Nova", rank "Officer".
local function withGuild(u, lineText, fn)
  u.player = true
  withUnit(u, function(ns, tip, lines, colors)
    ns.Options.set("tooltip", "classColor", false)
    ns.Options.set("tooltip", "showTarget", false)
    local line = guildLine(lineText)
    local info = u.noGuild and function() return nil end or function() return "Nova", "Officer", 1 end
    fakes.withGlobals({ GameTooltipTextLeft2 = line, GetGuildInfo = info }, function() fn(ns, tip, line, colors, lines) end)
  end)
end

h.test("guild rank: the guild line gets the rank", function()
  withGuild({}, "<Nova>", function(ns, tip, line, _, lines)
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Nova> - Officer")
    h.eq(lines.shown, true, "the tooltip is resized for the longer line")
    ns.Tooltip.onUnit(tip) -- the post call runs again: no second rewrite
    h.eq(line.text, "<Nova> - Officer")
  end)
end)

h.test("guild rank: no change for a creature, no guild, another line text, or the option off", function()
  withGuild({}, "<Nova>", function(ns, tip, line)
    _G.UnitIsPlayer = function() return false end
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Nova>")
  end)
  withGuild({ noGuild = true }, "<Nova>", function(ns, tip, line)
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Nova>")
  end)
  withGuild({}, "<Other>", function(ns, tip, line)
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Other>")
  end)
  withGuild({}, "<Nova>", function(ns, tip, line)
    ns.Options.set("tooltip", "guildRank", false)
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Nova>")
  end)
end)

h.test("guild rank: secret values and missing calls change nothing and raise nothing", function()
  local secret = fakes.secret
  withGuild({}, "<Nova>", function(ns, tip, line)
    _G.GetGuildInfo = function() return secret("g"), "Officer" end
    ns.Tooltip.onUnit(tip)
    _G.GetGuildInfo = function() return "Nova", secret("r") end
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Nova>")
  end)
  withGuild({}, secret("t"), function(ns, tip, line, _, lines)
    local before = line.text
    ns.Tooltip.onUnit(tip)
    h.eq(line.text == before, true, "a secret line text is left alone")
    h.eq(lines.shown, nil)
  end)
  withGuild({}, "<Nova>", function(ns, tip, line)
    _G.GetGuildInfo = nil
    ns.Tooltip.onUnit(tip)
    _G.GetGuildInfo = function() return "Nova", "Officer" end
    _G.GameTooltipTextLeft2 = nil
    ns.Tooltip.onUnit(tip)
    h.eq(line.text, "<Nova>")
  end)
end)

local function withIds(fn)
  withTooltip(function(ns, tip)
    local lines = {}
    function tip:AddLine(text, r, g, b) lines[#lines + 1] = { text, r, g, b } end
    function tip:Show() lines.shown = true end
    fn(ns, tip, lines)
  end)
end

h.test("IDs: a dim ID line on item and spell tooltips, only with the option on", function()
  withIds(function(ns, tip, lines)
    ns.Tooltip.onId(tip, { id = 12345 })
    h.eq(lines, {})
    ns.Options.set("tooltip", "showIds", true)
    ns.Tooltip.onId(tip, { id = 12345 })
    h.eq(lines, { { "ID 12345", 0.6, 0.6, 0.6 }, shown = true })
  end)
end)

h.test("IDs: no data, no id, a bad id or a secret id adds nothing and raises nothing", function()
  withIds(function(ns, tip, lines)
    ns.Options.set("tooltip", "showIds", true)
    for _, data in ipairs({ {}, { id = 0 }, { id = 1.5 }, { id = "7" }, { id = fakes.secret("id") } }) do
      ns.Tooltip.onId(tip, data)
    end
    ns.Tooltip.onId(tip, nil)
    ns.Tooltip.onId(tip, fakes.secret("data"))
    ns.Tooltip.onId(nil, { id = 5 })
    ns.Tooltip.onId({}, { id = 5 })
    h.eq(lines, {})
  end)
end)

h.test("IDs: the item and spell post calls are registered next to the unit one", function()
  local client = fakes.client({})
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 42,
    health = 100, healthMax = 100, isPlayer = true } })
  local tip = fakeTip("GameTooltip")
  local calls = {}
  local proc = { AddTooltipPostCall = function(kind, f) calls[kind] = f end }
  local globals = { LibStub = fakes.libstub({ LibEditMode = fakeLem() }), AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL,
    EditModeManagerFrame = fakes.NIL, GameTooltip = tip, TooltipDataProcessor = proc,
    Enum = { TooltipDataType = { Unit = 1, Item = 2, Spell = 3 } }, GameTooltip_SetDefaultAnchor = function() end }
  for _, name in ipairs(BLIZZARD) do globals[name] = fakes.frame(name) end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    h.eq(type(calls[1]), "function")
    h.eq(type(calls[2]), "function")
    h.eq(type(calls[3]), "function")
    ns.Options.set("tooltip", "showIds", true)
    local lines = {}
    function tip:AddLine(text) lines[#lines + 1] = text end
    function tip:Show() end
    calls[3](tip, { id = 7 })
    h.eq(lines, { "ID 7" })
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end)

h.test("tooltip guild rank and ID texts have German entries", function()
  local strings
  local fake = { Locale = { register = function(_, s) strings = s end } }
  assert(loadfile("AnotherHUD/Locales/deDE.lua"))("AnotherHUD", fake)
  for _, key in ipairs({ "Show guild rank", "Adds the guild rank to a player's guild line.",
    "Show item / spell IDs", "Adds an ID line to item and spell tooltips." }) do
    h.eq(type(strings[key]), "string", key)
  end
end)

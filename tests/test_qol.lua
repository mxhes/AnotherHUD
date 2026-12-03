local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLCatalog.lua", "EditMode/Panel.lua", "EditMode/Snap.lua", "EditMode/Glue.lua",
  "EditMode/Checklist.lua", "EditMode/System.lua", "QoL/Systems.lua", "QoL/QoL.lua" }

local TYPES = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" }

-- Blizzard frames of the catalog that exist in this fake client; every
-- other catalog frame (LootFrame, ...) is missing.
local NAMES = { "BuffFrame", "ChatFrame1", "GeneralDockManager", "ExtraAbilityContainer" }
local MISSING = { "DebuffFrame", "ObjectiveTrackerFrame", "ChatFrameMenuButton", "ChatFrameChannelButton",
  "QuickJoinToastButton", "TalkingHeadFrame", "EncounterBar", "MainMenuBarVehicleLeaveButton", "LootFrame",
  "DurabilityFrame", "VehicleSeatIndicator" }

-- Runs fn(ns, client, frames) with a fake client and the frames above
-- (parented to UIParent); `extra` adds globals (LibStub, Enum).
local function with(extra, fn)
  local client = fakes.client{}
  local frames = {}
  local globals = { LibStub = fakes.NIL }
  for _, name in ipairs(NAMES) do
    local f = fakes.frame(name)
    f._parent = UIParent
    frames[name] = f
    globals[name] = f
  end
  for _, name in ipairs(MISSING) do globals[name] = fakes.NIL end
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, client, frames)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function groupOn(ns)
  ns.EditMode.Checklist.toggle("qolsystems", true)
end

local function entry(ns, id)
  return ns.Modules.get("qol:" .. id).entry
end

h.test("the group is off by default and nothing is hooked", function()
  with(nil, function(ns, _, frames)
    h.eq(ns.Modules.isEnabled("qolsystems"), false)
    h.eq(ns.Modules.isEnabled("qol:buffs"), false)
    ns.Options.set("qol:buffs", "hide", true)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.BuffFrame), false)
    h.eq(ns.QoL.Systems.hooked(), false)
    h.eq(rawget(_G, "AnotherHUDQoLHidden"), nil)
  end)
end)

h.test("the group and its children are defined as specified", function()
  with(nil, function(ns)
    local group = ns.Modules.get("qolsystems")
    h.eq(group.label, "Edit Mode frames")
    h.eq(group.kind, "misc")
    h.eq(group.qol, true)
    h.eq(group.defaultEnabled, false)
    local child = ns.Modules.get("qol:buffs")
    h.eq(child.parent, "qolsystems")
    h.eq(child.system, { name = "AuraFrame", index = "BuffFrame", indexEnum = "EditModeAuraFrameSystemIndices" })
    h.eq(child.defaults, { hide = false })
    h.eq(child.settings[1].controls[1].label, "Hide")
    h.eq(child.settings[1].controls[1].tooltip, "Hides your buffs outside Edit Mode")
    h.eq(ns.Modules.get("qol:chat").system, { name = "ChatFrame" })
    h.eq(#ns.EditMode.Checklist.entries(), 1)
  end)
end)

h.test("hide parks the frame under the hidden parent", function()
  with(nil, function(ns, _, frames)
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    local hidden = _G.AnotherHUDQoLHidden
    h.eq(hidden ~= nil, true)
    h.eq(hidden:IsShown(), false)
    h.eq(frames.BuffFrame:GetParent(), hidden)
    h.eq(ns.QoL.Systems.isParked(frames.BuffFrame), true)
    h.eq(ns.QoL.Systems.hooked(), true)
    h.eq(rawget(frames.BuffFrame, "ahudParked"), nil)
  end)
end)

h.test("also frames are parked with it", function()
  with(nil, function(ns, _, frames)
    groupOn(ns)
    ns.Options.set("qol:chat", "hide", true)
    local hidden = _G.AnotherHUDQoLHidden
    h.eq(frames.ChatFrame1:GetParent(), hidden)
    h.eq(frames.GeneralDockManager:GetParent(), hidden)
    h.eq(ns.QoL.Systems.isParked(frames.GeneralDockManager), true)
  end)
end)

h.test("un-hide gives the original parent back", function()
  with(nil, function(ns, _, frames)
    local before = fakes.frame("Before")
    frames.BuffFrame._parent = before
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    ns.Options.set("qol:buffs", "hide", false)
    h.eq(frames.BuffFrame:GetParent(), before)
    h.eq(ns.QoL.Systems.isParked(frames.BuffFrame), false)
  end)
end)

h.test("Blizzard re-parenting a parked frame parks it again", function()
  with(nil, function(ns, _, frames)
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    local other = fakes.frame("Other")
    frames.BuffFrame:SetParent(other)
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
    ns.Options.set("qol:buffs", "hide", false)
    h.eq(frames.BuffFrame:GetParent(), other)
    -- shown again: Blizzard's re-parenting is left alone
    local third = fakes.frame("Third")
    frames.BuffFrame:SetParent(third)
    h.eq(frames.BuffFrame:GetParent(), third)
  end)
end)

h.test("hiding twice installs one hook per frame", function()
  with(nil, function(ns, _, frames)
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    ns.Options.set("qol:buffs", "hide", false)
    ns.Options.set("qol:buffs", "hide", true)
    local n = #frames.BuffFrame.calls
    frames.BuffFrame:SetParent(fakes.frame("Other"))
    -- Blizzard's call plus exactly one re-park of ours
    h.eq(#frames.BuffFrame.calls, n + 2)
  end)
end)

h.test("Edit Mode shows hidden frames, exit hides them again", function()
  with(nil, function(ns, _, frames)
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    ns.QoL.Systems.setEditMode(true)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    ns.QoL.Systems.setEditMode(true)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    ns.QoL.Systems.setEditMode(false)
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("a child's onEditMode reaches the engine", function()
  with(nil, function(ns, _, frames)
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    local child = ns.Modules.get("qol:buffs")
    child.onEditMode(child, true)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    child.onEditMode(child, false)
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("protected entries wait for combat's end", function()
  with(nil, function(ns, client, frames)
    groupOn(ns)
    client.setCombat(true)
    ns.DB.profile().modules["qol:extraability"] = { hide = true }
    ns.QoL.Systems.refresh(entry(ns, "extraability"))
    h.eq(frames.ExtraAbilityContainer:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.ExtraAbilityContainer), false)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(frames.ExtraAbilityContainer:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("unprotected entries hide in combat", function()
  with(nil, function(ns, client, frames)
    groupOn(ns)
    client.setCombat(true)
    ns.DB.profile().modules["qol:buffs"] = { hide = true }
    ns.QoL.Systems.refresh(entry(ns, "buffs"))
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("a missing frame is skipped", function()
  with(nil, function(ns)
    groupOn(ns)
    h.eq(ns.Options.set("qol:loot", "hide", true), true)
    ns.QoL.Systems.refreshAll()
    h.eq(ns.QoL.Systems.hooked(), false)
  end)
end)

h.test("turning the group off unparks and asks for reload once attached", function()
  local lem = { SettingType = TYPES }
  function lem:AddSystemSettings() end
  function lem:AddSystemSettingsButtons() end
  function lem:RegisterCallback() end
  local enum = { EditModeSystem = { AuraFrame = 3 }, EditModeAuraFrameSystemIndices = { BuffFrame = 1 } }
  with({ LibStub = fakes.libstub({ LibEditMode = lem }), Enum = enum }, function(ns, _, frames)
    ns.Util.say = function() end
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", true), false)
    h.eq(ns.EditMode.System.attached("qol:buffs"), true)
    ns.Options.set("qol:buffs", "hide", true)
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", false), true)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.BuffFrame), false)
  end)
end)

h.test("the group off without anything attached needs no reload", function()
  with(nil, function(ns)
    groupOn(ns)
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", false), false)
  end)
end)

h.test("German QoL texts are translated and fit 24 glyphs", function()
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  local texts = { "Edit Mode frames", "Hide", "Adds a Hide checkbox to Blizzard's own Edit Mode panels" }
  for _, e in ipairs(ns.QoLCatalog.byGroup("systems")) do
    texts[#texts + 1] = e.label
    texts[#texts + 1] = e.tip
  end
  for _, text in ipairs(texts) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
  end
  for _, e in ipairs(ns.QoLCatalog.byGroup("systems")) do
    h.eq(ns.Options.glyphs(ns.L[e.label]) <= 24, true, ns.L[e.label])
  end
  h.eq(ns.L["Edit Mode frames"], "Edit-Mode-Rahmen")
  h.eq(ns.L["Hide"], "Ausblenden")
end)

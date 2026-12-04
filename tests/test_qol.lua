local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLCatalog.lua", "Core/QoLDiscover.lua", "EditMode/Panel.lua", "EditMode/Snap.lua",
  "EditMode/Glue.lua", "EditMode/Checklist.lua", "EditMode/System.lua", "QoL/Systems.lua", "QoL/QoL.lua" }

local TYPES = { Dropdown = 0, Checkbox = 1, Slider = 2, ColorPicker = 10, Divider = "divider" }

-- Blizzard frames of the catalog that exist in this fake client; every
-- other catalog frame (LootFrame, ...) is missing.
local NAMES = { "BuffFrame", "ChatFrame1", "GeneralDockManager", "ExtraAbilityContainer" }
local MISSING = { "DebuffFrame", "ObjectiveTrackerFrame", "ChatFrameMenuButton", "ChatFrameChannelButton",
  "QuickJoinToastButton", "TalkingHeadFrame", "EncounterBar", "MainMenuBarVehicleLeaveButton", "LootFrame",
  "DurabilityFrame" }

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
    h.eq(group.label, "Hide in Edit Mode")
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
    -- the switches are listed, their children are not
    local listed = {}
    for _, e in ipairs(ns.EditMode.Checklist.entries()) do listed[#listed + 1] = e.id end
    h.eq(listed, { "qolsystems", "qolscreen", "qolwindows" })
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

h.test("turning the group off unparks and needs no reload once attached", function()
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
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", false), false)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.BuffFrame), false)
  end)
end)

h.test("a frame protected at run time waits for combat's end", function()
  with(nil, function(ns, client, frames)
    groupOn(ns)
    -- the entry is not protected, the frame says it is (a tracked quest item)
    frames.BuffFrame.IsProtected = function() return true end
    client.setCombat(true)
    ns.DB.profile().modules["qol:buffs"] = { hide = true }
    ns.QoL.Systems.refresh(entry(ns, "buffs"))
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.BuffFrame), false)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

h.test("Blizzard re-parenting a protected parked frame in combat waits", function()
  with(nil, function(ns, client, frames)
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
    frames.BuffFrame.IsProtected = function() return true end
    client.setCombat(true)
    local other = fakes.frame("Other")
    frames.BuffFrame:SetParent(other)
    h.eq(frames.BuffFrame:GetParent(), other)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(frames.BuffFrame:GetParent(), _G.AnotherHUDQoLHidden)
    ns.Options.set("qol:buffs", "hide", false)
    h.eq(frames.BuffFrame:GetParent(), other)
  end)
end)

-- Wraps CreateFrame so a test sees every frame made after it (and the
-- events those frames registered).
local function recordFrames()
  local made = {}
  local create = _G.CreateFrame
  _G.CreateFrame = function(...)
    local f = create(...)
    made[#made + 1] = f
    return f
  end
  return made
end

local function registered(made, event)
  for _, f in ipairs(made) do
    if f._events[event] then return true end
  end
  return false
end

h.test("with the group on, a frame loaded later is parked on the next load event", function()
  with(nil, function(ns, client)
    local made = recordFrames()
    groupOn(ns)
    ns.DB.profile().modules["qol:talkinghead"] = { hide = true }
    ns.DB.profile().modules["qol:loot"] = { hide = true }
    ns.QoL.Systems.refreshAll()
    local head = fakes.frame("TalkingHeadFrame")
    head._parent = UIParent
    _G.TalkingHeadFrame = head
    client.fire("ADDON_LOADED", "SomeoneElse")
    h.eq(head:GetParent(), UIParent, "another addon's load is ignored")
    client.fire("ADDON_LOADED", "Blizzard_TalkingHeadUI")
    h.eq(head:GetParent(), _G.AnotherHUDQoLHidden)
    -- the first entering-world pass, then no more
    local loot = fakes.frame("LootFrame")
    loot._parent = UIParent
    _G.LootFrame = loot
    h.eq(registered(made, "PLAYER_ENTERING_WORLD"), true)
    client.fire("PLAYER_ENTERING_WORLD")
    h.eq(loot:GetParent(), _G.AnotherHUDQoLHidden)
    h.eq(registered(made, "PLAYER_ENTERING_WORLD"), false)
    ns.QoL.Systems.refreshAll()
    h.eq(registered(made, "PLAYER_ENTERING_WORLD"), false, "not again after the first")
  end)
end)

h.test("a group that is off registers no load events", function()
  with(nil, function(ns, client)
    local made = recordFrames()
    ns.DB.profile().modules["qol:talkinghead"] = { hide = true }
    ns.QoL.Systems.refreshAll()
    h.eq(registered(made, "ADDON_LOADED"), false)
    h.eq(registered(made, "PLAYER_ENTERING_WORLD"), false)
    -- on, then off again: the events go
    groupOn(ns)
    h.eq(registered(made, "ADDON_LOADED"), true)
    ns.EditMode.Checklist.toggle("qolsystems", false)
    h.eq(registered(made, "ADDON_LOADED"), false)
    local head = fakes.frame("TalkingHeadFrame")
    head._parent = UIParent
    _G.TalkingHeadFrame = head
    client.fire("ADDON_LOADED", "Blizzard_TalkingHeadUI")
    h.eq(head:GetParent(), UIParent)
  end)
end)

h.test("qolsystems off and qolscreen off: the watcher registers nothing", function()
  with(nil, function(ns)
    local made = recordFrames()
    ns.QoL.Systems.refreshAll()
    h.eq(registered(made, "ADDON_LOADED"), false)
    h.eq(registered(made, "PLAYER_ENTERING_WORLD"), false)
    -- either switch on turns it on; both off turn it off again
    ns.Modules.setEnabled("qolscreen", true)
    ns.QoL.Systems.refreshAll()
    h.eq(registered(made, "ADDON_LOADED"), true)
    groupOn(ns)
    ns.Modules.setEnabled("qolscreen", false)
    ns.QoL.Systems.refreshAll()
    h.eq(registered(made, "ADDON_LOADED"), true)
    ns.EditMode.Checklist.toggle("qolsystems", false)
    h.eq(registered(made, "ADDON_LOADED"), false)
  end)
end)

h.test("hiding Chat parks the docked chat windows, not the floating ones", function()
  local docked, floating, flagged = fakes.frame("ChatFrame2"), fakes.frame("ChatFrame3"), fakes.frame("ChatFrame4")
  with({ ChatFrame2 = docked, ChatFrame3 = floating, ChatFrame4 = flagged, NUM_CHAT_WINDOWS = 4 },
    function(ns, _, frames)
      docked._parent, floating._parent, flagged._parent = UIParent, UIParent, UIParent
      frames.GeneralDockManager.DOCKED_CHAT_FRAMES = { frames.ChatFrame1, docked }
      groupOn(ns)
      ns.Options.set("qol:chat", "hide", true)
      local hidden = _G.AnotherHUDQoLHidden
      h.eq(docked:GetParent(), hidden)
      h.eq(floating:GetParent(), UIParent)
      h.eq(flagged:GetParent(), UIParent, "the dock list decides when it exists")
      h.eq(rawget(docked, "isDocked"), nil)
      ns.Options.set("qol:chat", "hide", false)
      h.eq(docked:GetParent(), UIParent)
    end)
end)

h.test("without a dock list the docked flag decides", function()
  local docked, floating = fakes.frame("ChatFrame2"), fakes.frame("ChatFrame3")
  docked.isDocked = 1
  with({ ChatFrame2 = docked, ChatFrame3 = floating, NUM_CHAT_WINDOWS = 3 }, function(ns)
    docked._parent, floating._parent = UIParent, UIParent
    groupOn(ns)
    ns.Options.set("qol:chat", "hide", true)
    h.eq(docked:GetParent(), _G.AnotherHUDQoLHidden)
    h.eq(floating:GetParent(), UIParent)
  end)
end)

h.test("turning the group on again needs no reload", function()
  local lem = { SettingType = TYPES }
  function lem:AddSystemSettings() end
  function lem:AddSystemSettingsButtons() end
  function lem:RegisterCallback() end
  local enum = { EditModeSystem = { AuraFrame = 3 }, EditModeAuraFrameSystemIndices = { BuffFrame = 1 } }
  with({ LibStub = fakes.libstub({ LibEditMode = lem }), Enum = enum }, function(ns)
    local said = {}
    ns.Util.say = function(msg) said[#said + 1] = msg end
    groupOn(ns)
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", false), false)
    said = {}
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", true), false)
    h.eq(said, {})
  end)
end)

-- Makes f:SetParent throw while f._fail is set (after any hook of ours).
local function failing(f)
  local orig = f.SetParent
  f.SetParent = function(self, p)
    if self._fail then error("SetParent failed") end
    return orig(self, p)
  end
end

h.test("one failing entry does not stop refreshAll", function()
  local errors = {}
  with({ geterrorhandler = function() return function(e) errors[#errors + 1] = e end end }, function(ns, _, frames)
    groupOn(ns)
    failing(frames.BuffFrame)
    frames.BuffFrame._fail = true
    ns.DB.profile().modules["qol:buffs"] = { hide = true }
    ns.DB.profile().modules["qol:chat"] = { hide = true }
    ns.QoL.Systems.refreshAll()
    h.eq(frames.ChatFrame1:GetParent(), _G.AnotherHUDQoLHidden)
    h.eq(#errors, 1)
  end)
end)

h.test("a failed give-back keeps that frame parked", function()
  with({ geterrorhandler = function() return function() end end }, function(ns, _, frames)
    groupOn(ns)
    ns.DB.profile().modules["qol:chat"] = { hide = true }
    ns.QoL.Systems.refreshAll()
    failing(frames.GeneralDockManager)
    frames.GeneralDockManager._fail = true
    ns.DB.profile().modules["qol:chat"].hide = false
    ns.QoL.Systems.refreshAll()
    h.eq(frames.ChatFrame1:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.ChatFrame1), false)
    h.eq(ns.QoL.Systems.isParked(frames.GeneralDockManager), true)
    frames.GeneralDockManager._fail = nil
    ns.QoL.Systems.refreshAll()
    h.eq(frames.GeneralDockManager:GetParent(), UIParent)
    h.eq(ns.QoL.Systems.isParked(frames.GeneralDockManager), false)
  end)
end)

h.test("the frame level is given back with the parent", function()
  with(nil, function(ns, _, frames)
    frames.BuffFrame._level = 7
    groupOn(ns)
    ns.Options.set("qol:buffs", "hide", true)
    frames.BuffFrame._level = 2 -- the client re-levels it under our frame
    ns.Options.set("qol:buffs", "hide", false)
    h.eq(frames.BuffFrame:GetParent(), UIParent)
    h.eq(frames.BuffFrame:GetFrameLevel(), 7)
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
  local texts = { "Hide in Edit Mode", "Hide", "Adds a Hide checkbox to the frames in Edit Mode",
    "Hides this frame outside Edit Mode" }
  for _, g in ipairs({ "systems", "screen" }) do
    for _, e in ipairs(ns.QoLCatalog.byGroup(g)) do
      texts[#texts + 1] = e.label
      texts[#texts + 1] = e.tip
    end
  end
  for _, text in ipairs(texts) do
    h.eq(ns.L[text] ~= text, true, text .. " translated")
  end
  for _, g in ipairs({ "systems", "screen" }) do
    for _, e in ipairs(ns.QoLCatalog.byGroup(g)) do
      h.eq(ns.Options.glyphs(ns.L[e.label]) <= 24, true, ns.L[e.label])
    end
  end
  h.eq(ns.L["Hide in Edit Mode"], "Rahmen ausblenden")
  h.eq(ns.Options.glyphs(ns.L["Hide in Edit Mode"]) <= 24, true)
  h.eq(ns.L["Hide"], "Ausblenden")
end)

-- Discovery (QoL.discover): Blizzard's registered Edit Mode frames.

local DENUM = {
  EditModeSystem = { ActionBar = 1, AuraFrame = 3, UnitFrame = 5, ChatFrame = 7, CastBar = 9, DamageMeter = 20 },
  EditModeAuraFrameSystemIndices = { BuffFrame = 1 },
  EditModeUnitFrameSystemIndices = { Player = 1 },
}

-- A fake LibEditMode that records AddSystemSettings calls.
local function recLem()
  local lem = { SettingType = TYPES, calls = {} }
  function lem:AddSystemSettings(system, settings, index)
    self.calls[#self.calls + 1] = { system = system, settings = settings, index = index }
  end
  function lem:AddSystemSettingsButtons() end
  function lem:RegisterCallback() end
  return lem
end

-- A registered Edit Mode frame that is no global; fields it lacks read nil
-- as on a client frame.
local function sysFrame(name, system, index, label)
  local f = fakes.frame(name)
  f._parent = UIParent
  local idx = getmetatable(f).__index
  setmetatable(f, { __index = function(t, k)
    if k == "systemIndex" or k == "frame" then return nil end
    return idx(t, k)
  end })
  f.system, f.systemIndex = system, index
  if label then f.GetSystemName = function() return label end end
  return f
end

local function children(ns)
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.parent == "qolsystems" then out[#out + 1] = spec.id end
  end
  return out
end

local function has(list, id)
  for _, v in ipairs(list) do
    if v == id then return true end
  end
  return false
end

-- Runs fn(ns, frames, mgr, lem, client) with LibEditMode, Enum and the Edit Mode
-- manager whose list fn fills.
local function withManager(fn)
  local lem, mgr = recLem(), {}
  with({ LibStub = fakes.libstub({ LibEditMode = lem }), Enum = DENUM, EditModeManagerFrame = mgr },
    function(ns, client, frames)
      ns.Util.say = function() end
      frames.BuffFrame.system, frames.BuffFrame.systemIndex = 3, 1
      fn(ns, frames, mgr, lem, client)
    end)
end

h.test("discover defines a child per registered frame and attaches it", function()
  withManager(function(ns, frames, mgr)
    local meter = sysFrame("DamageMeter", 20, nil, "Damage Meter")
    local bar = sysFrame("MainMenuBar", 1, 1)
    mgr.registeredSystemFrames = { frames.BuffFrame, meter, bar }
    ns.DB.profile().modules.qolsystems = { enabled = true }
    h.eq(ns.QoL.discover(), 1)
    local meterSpec = ns.Modules.get("qol:sys_damagemeter")
    h.eq(meterSpec ~= nil, true)
    h.eq(meterSpec.parent, "qolsystems")
    h.eq(meterSpec.system, { name = "DamageMeter" })
    h.eq(meterSpec.label, "Damage Meter")
    h.eq(meterSpec.settings[1].controls[1].tooltip, "Hides this frame outside Edit Mode")
    h.eq(ns.EditMode.System.attached("qol:buffs"), true)
    h.eq(ns.EditMode.System.attached("qol:sys_damagemeter"), true)
    for _, id in ipairs(children(ns)) do
      h.eq(id:find("actionbar") == nil, true, id)
    end
    h.eq(rawget(meter, "ahudParked"), nil)
  end)
end)

h.test("discover falls back to the catalog without the list", function()
  with(nil, function(ns)
    ns.DB.profile().modules.qolsystems = { enabled = true }
    h.eq(ns.QoL.discover(), 0)
    h.eq(#children(ns), 10)
    h.eq(#children(ns), #ns.QoLCatalog.byGroup("systems"))
  end)
  withManager(function(ns, _, mgr)
    mgr.registeredSystemFrames = "not a list"
    ns.DB.profile().modules.qolsystems = { enabled = true }
    h.eq(ns.QoL.discover(), 0)
    h.eq(#children(ns), 10)
  end)
end)

h.test("discover twice defines nothing new", function()
  withManager(function(ns, frames, mgr)
    mgr.registeredSystemFrames = { frames.BuffFrame, sysFrame("DamageMeter", 20, nil, "Damage Meter") }
    groupOn(ns)
    h.eq(ns.Modules.get("qol:sys_damagemeter") ~= nil, true)
    h.eq(ns.QoL.discover(), 0)
  end)
end)

h.test("a discovered frame hides like a catalog one", function()
  withManager(function(ns, frames, mgr)
    local meter = sysFrame("DamageMeter", 20, nil, "Damage Meter")
    mgr.registeredSystemFrames = { frames.BuffFrame, meter }
    groupOn(ns)
    ns.Options.set("qol:sys_damagemeter", "hide", true)
    h.eq(meter:GetParent(), _G.AnotherHUDQoLHidden)
    h.eq(ns.QoL.Systems.isParked(meter), true)
    ns.QoL.Systems.setEditMode(true)
    h.eq(meter:GetParent(), UIParent)
    ns.QoL.Systems.setEditMode(false)
    h.eq(meter:GetParent(), _G.AnotherHUDQoLHidden)
    ns.Options.set("qol:sys_damagemeter", "hide", false)
    h.eq(meter:GetParent(), UIParent)
  end)
end)

h.test("Hide rows hide when the switch is off", function()
  withManager(function(ns, frames, mgr, lem)
    mgr.registeredSystemFrames = { frames.BuffFrame }
    groupOn(ns)
    local control = ns.Modules.get("qol:buffs").settings[1].controls[1]
    local row
    for _, call in ipairs(lem.calls) do
      if call.system == 3 then
        for _, s in ipairs(call.settings) do
          if s.name == "Hide" then row = s end
        end
      end
    end
    h.eq(row ~= nil, true)
    h.eq(control.hidden(), false)
    h.eq(row.hidden("Modern"), false)
    ns.EditMode.Checklist.toggle("qolsystems", false)
    h.eq(control.hidden(), true)
    h.eq(row.hidden("Modern"), true)
  end)
end)

h.test("turning the switch off needs no reload", function()
  withManager(function(ns, frames, mgr)
    mgr.registeredSystemFrames = { frames.BuffFrame }
    groupOn(ns)
    h.eq(ns.EditMode.System.attached("qol:buffs"), true)
    h.eq(ns.Modules.get("qolsystems").needsReload, nil)
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", false), false)
  end)
end)

h.test("the switch is labelled Hide in Edit Mode", function()
  with(nil, function(ns)
    local group = ns.Modules.get("qolsystems")
    h.eq(group.label, "Hide in Edit Mode")
    h.eq(group.tooltip, "Adds a Hide checkbox to the frames in Edit Mode")
    h.eq(#group.label <= 24, true)
  end)
end)

h.test("the Player UnitFrame is skipped while AnotherHUD's player module is on, kept when off", function()
  withManager(function(ns, _, mgr)
    ns.Modules.define{ id = "player", label = "Player", kind = "unit", defaults = { castBar = true } }
    mgr.registeredSystemFrames = { sysFrame("PlayerFrame", 5, 1, "Player Frame") }
    ns.DB.profile().modules.qolsystems = { enabled = true }
    h.eq(ns.QoL.discover(), 0)
    h.eq(ns.Modules.get("qol:sys_unitframe_player"), nil)
    ns.Modules.setEnabled("player", false)
    h.eq(ns.QoL.discover(), 1)
    h.eq(ns.Modules.get("qol:sys_unitframe_player").system,
      { name = "UnitFrame", index = "Player", indexEnum = "EditModeUnitFrameSystemIndices" })
  end)
end)

h.test("the Cast Bar is skipped while the player module is on, castBar option or not", function()
  withManager(function(ns, _, mgr)
    ns.Modules.define{ id = "player", label = "Player", kind = "unit", defaults = { castBar = true } }
    mgr.registeredSystemFrames = { sysFrame("PlayerCastingBarFrame", 9, nil, "Cast Bar") }
    ns.DB.profile().modules.qolsystems = { enabled = true }
    h.eq(ns.QoL.discover(), 0)
    ns.Options.set("player", "castBar", false)
    h.eq(ns.QoL.discover(), 0, "castBar off: Units/Player still hides Blizzard's cast bar")
    h.eq(ns.Modules.get("qol:sys_castbar"), nil)
    ns.Modules.setEnabled("player", false)
    h.eq(ns.QoL.discover(), 1)
    h.eq(ns.Modules.get("qol:sys_castbar") ~= nil, true)
  end)
end)

h.test("the AnotherHUD header on a Blizzard panel hides with the switch off", function()
  with(nil, function(ns)
    local section = ns.Modules.get("qol:buffs").settings[1]
    h.eq(type(section.hidden), "function")
    h.eq(section.hidden(), true)
    groupOn(ns)
    h.eq(section.hidden(), false)
    ns.EditMode.Checklist.toggle("qolsystems", false)
    h.eq(section.hidden(), true)
  end)
end)

h.test("a Blizzard_* load while the switch is on runs discover, other loads do not", function()
  with(nil, function(ns, client)
    groupOn(ns)
    local calls = 0
    local real = ns.QoL.discover
    ns.QoL.discover = function() calls = calls + 1; return real() end
    client.fire("ADDON_LOADED", "SomeoneElse")
    h.eq(calls, 0)
    client.fire("ADDON_LOADED", "Blizzard_TalkingHeadUI")
    h.eq(calls, 1)
    ns.EditMode.Checklist.toggle("qolsystems", false)
    client.fire("ADDON_LOADED", "Blizzard_TalkingHeadUI")
    h.eq(calls, 1, "switch off: nothing runs")
  end)
end)

h.test("a frame Blizzard registers late gets its child on the next Blizzard_* load", function()
  withManager(function(ns, _, mgr, _, client)
    mgr.registeredSystemFrames = {}
    ns.DB.profile().modules.qolsystems = { enabled = true }
    ns.QoL.discover()
    h.eq(ns.Modules.get("qol:sys_damagemeter"), nil)
    mgr.registeredSystemFrames = { sysFrame("DamageMeter", 20, nil, "Damage Meter") }
    client.fire("ADDON_LOADED", "Blizzard_DamageMeter")
    h.eq(ns.Modules.get("qol:sys_damagemeter") ~= nil, true)
  end)
end)

h.test("a rule for an AnotherHUD module that does not exist excludes nothing", function()
  withManager(function(ns, _, mgr)
    mgr.registeredSystemFrames = { sysFrame("PlayerFrame", 5, 1, "Player Frame") }
    ns.DB.profile().modules.qolsystems = { enabled = true }
    h.eq(ns.QoL.discover(), 1)
  end)
end)

h.test("the first entering-world pass discovers frames registered after init", function()
  withManager(function(ns, frames, mgr, _, client)
    mgr.registeredSystemFrames = { frames.BuffFrame }
    groupOn(ns)
    h.eq(ns.Modules.get("qol:sys_damagemeter"), nil)
    local meter = sysFrame("DamageMeter", 20, nil, "Damage Meter")
    mgr.registeredSystemFrames[2] = meter
    ns.DB.profile().modules["qol:sys_damagemeter"] = { hide = true }
    client.fire("PLAYER_ENTERING_WORLD")
    h.eq(ns.Modules.get("qol:sys_damagemeter") ~= nil, true)
    h.eq(ns.EditMode.System.attached("qol:sys_damagemeter"), true)
    h.eq(meter:GetParent(), _G.AnotherHUDQoLHidden)
  end)
end)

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
    h.eq(ns.EditMode.Checklist.toggle("qolsystems", false), true)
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
  h.eq(ns.L["Edit Mode frames"], "Bearbeitungsmodus-Rahmen")
  h.eq(ns.L["Hide"], "Ausblenden")
end)

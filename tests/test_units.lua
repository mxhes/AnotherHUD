local h = ...
local fakes = dofile("tests/fakes.lua")

-- The unit modules (Units/Player.lua ... Units/Pet.lua) loaded from the
-- .toc and started through Core.init with a fake client, fake unit API and
-- a fake LibEditMode.

local BLIZZARD = { "PlayerFrame", "PlayerCastingBarFrame", "TargetFrame", "FocusFrame", "PetFrame",
  "PartyFrame", "CompactPartyFrame", "BossTargetFrameContainer" }

local function fakeLem()
  local lem = { SettingType = { Checkbox = 1, Slider = 2, Dropdown = 3, Divider = 4 }, frames = 0, labels = {} }
  function lem:AddFrame(frame, onMove, default, label)
    self.frames = self.frames + 1
    self.labels[#self.labels + 1] = label
  end
  function lem:AddFrameSettings() end
  function lem:AddFrameSettingsButtons() end
  lem.callbacks = {}
  -- as the real library: every registered callback runs, in order
  function lem:RegisterCallback(name, fn)
    local prev = self.callbacks[name]
    self.callbacks[name] = prev and function(...) prev(...); fn(...) end or fn
  end
  function lem:GetActiveLayoutName() return "Modern" end
  return lem
end

-- Runs fn(ns, client, lem, blizzard, units) after Core.init; restores the unit API
-- first, then the client, even on failure.
local function withInit(opts, fn)
  local client = fakes.client(opts)
  local units = fakes.units({ player = { exists = true, name = "Me", class = "MAGE", level = 60,
    health = 100, healthMax = 100, isPlayer = true } })
  local lem = fakeLem()
  local blizzard, globals = {}, {
    LibStub = fakes.libstub({ LibEditMode = lem }),
    AnotherHUDDB = fakes.NIL, AnotherHUDCharDB = fakes.NIL,
    EditModeManagerFrame = fakes.NIL,
    -- some XP, so the XP / Reputation bar has a row to show
    UnitXP = function() return 10 end, UnitXPMax = function() return 100 end,
  }
  for _, name in ipairs(BLIZZARD) do
    blizzard[name] = fakes.frame(name)
    globals[name] = blizzard[name]
  end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(h.toc())
    ns.Util.say = function() end
    ns.Core.init()
    fn(ns, client, lem, blizzard, units)
  end)
  units.restore()
  client.restore()
  if not ok then error(err, 0) end
end

h.test("all twelve modules and the totem bar register with Edit Mode", function()
  withInit({}, function(ns, _, lem)
    h.eq(lem.frames, 13)
    for _, id in ipairs({ "player", "playercast", "resource", "tracking", "target", "targettarget", "focus", "pet",
      "party", "boss", "minimap", "tooltip" }) do
      h.eq(ns.Modules.get(id) ~= nil and ns.Modules.get(id).frame ~= nil, true, id .. " frame")
      local bar = id == "resource" or id == "tracking"
      h.eq(ns.Modules.get(id).kind, (id == "minimap" or id == "tooltip") and "misc" or bar and "bar" or "unit", id .. " kind")
    end
    h.eq(ns.Modules.get("resource").frame:GetName(), "AnotherHUDResourceBarHolder")
    h.eq(ns.Modules.get("tracking").frame:GetName(), "AnotherHUDTrackingBar")
    h.eq(ns.Modules.get("spike"), nil, "no spike module")
    h.eq(ns.Modules.get("player").frame:GetName(), "AnotherHUDPlayerFrame")
    h.eq(ns.Modules.get("playercast").frame:GetName(), "AnotherHUDPlayerCastBarHolder")
    h.eq(ns.Modules.get("party").frame:GetName(), "AnotherHUDParty")
    h.eq(ns.Modules.get("boss").frame:GetName(), "AnotherHUDBoss")
    h.eq(ns.Modules.get("targettarget").frame:GetName(), "AnotherHUDTargetTargetFrame")
  end)
end)

h.test("checklist shows the unit frames, the XP / Reputation bar, the minimap, the tooltip and the QoL groups", function()
  withInit({}, function(ns)
    local ids = {}
    for _, entry in ipairs(ns.EditMode.Checklist.entries()) do ids[#ids + 1] = entry.id end
    h.eq(ids, { "player", "target", "targettarget", "focus", "pet", "party", "boss", "tracking", "minimap", "tooltip",
      "qolsystems", "qolscreen", "qolwindows" })
  end)
end)

h.test("unit modules have their parts and defaults", function()
  withInit({}, function(ns)
    local get = ns.Options.get
    local player, target = ns.Modules.get("player").frame, ns.Modules.get("target").frame
    local tot, focus, pet = ns.Modules.get("targettarget").frame, ns.Modules.get("focus").frame,
      ns.Modules.get("pet").frame
    h.eq(player.unit, "player")
    h.eq(player.mirror, false)
    h.eq(target.mirror, true)
    h.eq(tot.mirror, true)
    h.eq(player.badge, 18)
    h.eq(target.badge, 18)
    h.eq(focus.badge, 14)
    h.eq(tot.badge, false)
    h.eq(pet.badge, false)
    h.eq(player.cast ~= false and target.cast ~= false and focus.cast ~= false, true, "cast bars")
    h.eq(tot.cast, false)
    h.eq(pet.cast, false)
    h.eq(tot.auras, false)
    h.eq(pet.auras ~= false, true, "pet auras")
    h.eq(get("player", "castDetach"), false)
    h.eq(get("target", "castDetach"), nil, "target cannot detach")
    h.eq({ get("target", "healthText"), get("target", "powerText") }, { "Percent", "None" })
    h.eq({ get("targettarget", "width"), get("targettarget", "height"), get("targettarget", "fontSize"),
      get("targettarget", "healthText"), get("targettarget", "powerHeight") }, { 120, 26, 10, "None", nil })
    h.eq({ get("focus", "width"), get("focus", "height"), get("focus", "powerHeight"), get("focus", "fontSize") },
      { 160, 40, 8, 10 })
    h.eq({ get("pet", "width"), get("pet", "height"), get("pet", "powerHeight"), get("pet", "showInVehicle") },
      { 120, 34, 6, nil })
    h.eq(ns.Modules.get("playercast").parent, "player")
    h.eq(ns.Modules.get("playercast").settings, {})
    h.eq(ns.Modules.get("targettarget").blizzard, nil, "ToT hides nothing of its own")
    h.eq(ns.Modules.get("focus").defaultPosition, { point = "CENTER", x = -420, y = 40 })
  end)
end)

h.test("labels and defaults fit", function()
  withInit({}, function(ns)
    h.eq(ns.Options.longLabels(ns.Modules.list(), ns.L, 24), {})
  end)
  local ns
  fakes.withGlobals({ GetLocale = function() return "deDE" end }, function() ns = h.load(h.toc()) end)
  h.eq(ns.Options.longLabels(ns.Modules.list(), ns.L, 24), {})
  for _, spec in ipairs(ns.Modules.list()) do
    h.eq(ns.L[spec.label] ~= spec.label or spec.label == "Boss" or spec.label == "Tooltip" or spec.label == "Bank" or spec.label == "Quest", true,
      spec.label .. " translated") -- "Boss" and "Tooltip" are the same words in German
  end
end)

local function castParent(ns)
  return ns.Modules.get("player").frame.cast.frame:GetParent()
end

h.test("detach moves the cast bar to its holder", function()
  withInit({}, function(ns, client)
    local player, holder = ns.Modules.get("player").frame, ns.Modules.get("playercast").frame
    h.eq(castParent(ns), player, "attached at login")
    h.eq(holder:IsShown(), false, "holder hidden while attached")
    h.eq(holder._width, 200)
    h.eq(holder._height, 18)
    ns.Options.set("player", "castDetach", true)
    h.eq(castParent(ns), holder, "on the holder")
    h.eq(client.drivers[holder] ~= nil, true, "holder driven while detached")
    ns.Options.set("player", "castWidth", 250)
    h.eq(holder._width, 250, "holder follows the cast bar size")
    ns.Options.set("player", "castDetach", false)
    h.eq(castParent(ns), player, "back under the player frame")
    h.eq(holder:IsShown(), false)
  end)
end)

h.test("detach in combat applies after combat", function()
  withInit({}, function(ns, client)
    local player, holder = ns.Modules.get("player").frame, ns.Modules.get("playercast").frame
    client.setCombat(true)
    ns.Options.set("player", "castDetach", true)
    h.eq(castParent(ns), player, "nothing moves in combat")
    h.eq(holder:IsShown(), false)
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(castParent(ns), holder, "moved after combat")
    h.eq(client.drivers[holder] ~= nil, true)
  end)
end)

h.test("blizzard frames hidden at init", function()
  withInit({}, function(ns, _, _, blizzard)
    for _, name in ipairs(BLIZZARD) do
      local f = blizzard[name]
      h.eq(f:GetParent() ~= nil and f:GetParent() ~= UIParent, true, name .. " reparented")
      h.eq(f:IsShown(), false, name .. " hidden")
    end
  end)
end)

h.test("a frame turned off stays off until turned on", function()
  withInit({}, function(ns, client, lem, _, units)
    local spec = ns.Modules.get("targettarget")
    local frame = spec.frame
    h.eq(client.drivers[frame] ~= nil, true, "driver at login")
    lem.callbacks.enter()
    ns.EditMode.Checklist.toggle("targettarget", false)
    h.eq(frame:IsShown(), false, "hidden at once")
    h.eq(client.drivers[frame], nil, "no driver")
    lem.callbacks.exit()
    h.eq(frame:IsShown(), false, "still hidden after Edit Mode")
    h.eq(client.drivers[frame], nil, "no driver after Edit Mode")
    units.set("targettarget", "exists", true)
    units.set("targettarget", "name", "Tank")
    client.fire("UNIT_TARGET", "target")
    client.fire("PLAYER_TARGET_CHANGED")
    h.eq(frame:IsShown(), false, "unit change keeps it hidden")
    h.eq(client.drivers[frame], nil)
    -- off, the frame ignores its events (no update while hidden)
    local text = frame.bars.name:GetText()
    lem.callbacks.enter()
    h.eq(frame:IsShown(), false, "no sample while off")
    h.eq(frame.sampling, false)
    h.eq(frame.bars.name:GetText(), text, "no sample text written")
    lem.callbacks.exit()
    ns.EditMode.Checklist.toggle("targettarget", true)
    h.eq(client.drivers[frame] ~= nil, true, "driver back")
    h.eq(frame.bars.name:GetText(), "Tank", "frame updates")
  end)
end)

h.test("a frame turned on in Edit Mode shows its sample", function()
  withInit({}, function(ns, client, lem)
    local frame = ns.Modules.get("focus").frame
    lem.callbacks.enter()
    ns.EditMode.Checklist.toggle("focus", false)
    h.eq(frame:IsShown(), false)
    h.eq(frame.sampling, false)
    ns.EditMode.Checklist.toggle("focus", true)
    h.eq(frame:IsShown(), true, "shown again")
    h.eq(frame.sampling, true, "sample again")
    h.eq(client.drivers[frame], nil, "no driver while editing")
    lem.callbacks.exit()
    h.eq(client.drivers[frame] ~= nil, true, "driver after Edit Mode")
  end)
end)

h.test("player off hides its detached cast bar", function()
  withInit({}, function(ns, client)
    local player, holder = ns.Modules.get("player").frame, ns.Modules.get("playercast").frame
    ns.Options.set("player", "castDetach", true)
    h.eq(client.drivers[holder] ~= nil, true)
    ns.EditMode.Checklist.toggle("player", false)
    h.eq(player:IsShown(), false, "player hidden")
    h.eq(holder:IsShown(), false, "holder hidden")
    h.eq(client.drivers[holder], nil, "no holder driver")
    h.eq(client.drivers[player], nil)
    ns.EditMode.Checklist.toggle("player", true)
    h.eq(client.drivers[holder] ~= nil, true, "holder back")
    h.eq(castParent(ns), holder)
    h.eq(client.drivers[player] ~= nil, true, "driver back")
  end)
end)

h.test("party hides both Blizzard party frames", function()
  withInit({}, function(ns, _, _, blizzard)
    h.eq(ns.Modules.get("party").blizzard, { "PartyFrame", "CompactPartyFrame" })
    for _, name in ipairs({ "PartyFrame", "CompactPartyFrame" }) do
      h.eq(blizzard[name]:IsShown(), false, name .. " hidden")
    end
    h.eq(ns.Modules.get("party").members[2]._events.GROUP_ROSTER_UPDATE, true, "members follow the roster")
  end)
end)

h.test("boss hides the Blizzard boss container", function()
  withInit({}, function(ns, _, _, blizzard)
    h.eq(ns.Modules.get("boss").blizzard, { "BossTargetFrameContainer" })
    h.eq(blizzard.BossTargetFrameContainer:IsShown(), false)
    h.eq(ns.Modules.get("boss").members[1]._events.GROUP_ROSTER_UPDATE, nil, "no roster event")
  end)
end)

local function sectionsOf(spec)
  local out = {}
  for _, entry in ipairs(spec.settings) do
    if out[#out] ~= entry.section then out[#out + 1] = entry.section end
  end
  return out
end

h.test("Player lists Resource Bar after Cast Bar", function()
  withInit({}, function(ns)
    h.eq(sectionsOf(ns.Modules.get("player")),
      { "Size", "Text", "Look", "Behaviour", "Cast Bar", "Resource Bar", "Auras", "Fading" })
    h.eq(ns.Options.get("player", "showResource"), true)
    h.eq(ns.Options.get("target", "showResource"), nil, "only the Player has it")
  end)
end)

h.test("party panel sections in spec order", function()
  withInit({}, function(ns)
    h.eq(sectionsOf(ns.Modules.get("party")),
      { "Group", "Size", "Text", "Look", "Behaviour", "Auras", "Fading" })
  end)
end)

h.test("boss panel sections", function()
  withInit({}, function(ns)
    h.eq(sectionsOf(ns.Modules.get("boss")), { "Group", "Size", "Text", "Look", "Cast Bar", "Auras" })
  end)
end)

h.test("party and boss samples and defaults", function()
  withInit({}, function(ns)
    local get = ns.Options.get
    h.eq({ get("party", "width"), get("party", "height"), get("party", "powerHeight"), get("party", "auraSize") },
      { 160, 40, 5, 20 })
    h.eq({ get("boss", "width"), get("boss", "height"), get("boss", "castWidth"), get("boss", "gap") },
      { 180, 42, 180, 12 })
    h.eq(ns.Modules.get("party").defaultPosition, { point = "LEFT", x = 40, y = 120 })
    h.eq(ns.Modules.get("boss").defaultPosition, { point = "RIGHT", x = -120, y = 120 })
    ns.EditMode.Glue.inEditMode = function() return true end
    local party, boss = ns.Modules.get("party"), ns.Modules.get("boss")
    party.onEditMode(party, true)
    boss.onEditMode(boss, true)
    h.eq(party.members[1].bars.name:GetText(), "Arthelis")
    h.eq(party.members[5].bars.name:GetText(), "Torvald")
    h.eq(boss.members[1].bars.name:GetText(), "Vyrastra")
    h.eq(boss.members[3].bars.name:GetText(), "The Hollow King")
  end)
end)

h.test("every module's apply honors isEnabled", function()
  withInit({}, function(ns, client)
    local checked = 0
    for _, spec in ipairs(ns.Modules.list()) do
      -- the action bars turn off with a /reload (their apply restyles only)
      if spec.frame and type(spec.apply) == "function" and spec.group ~= "actionbars" then
        checked = checked + 1
        ns.Modules.setEnabled(spec.id, false)
        spec.apply(spec)
        h.eq(spec.frame:IsShown(), false, spec.id .. " hidden when off")
        h.eq(client.drivers[spec.frame], nil, spec.id .. " no driver when off")
        ns.Modules.setEnabled(spec.id, true)
        spec.apply(spec)
        if not spec.parent then -- a child holder (playercast) shows only with its parent's setting
          local on = spec.frame:IsShown() or client.drivers[spec.frame] ~= nil
          h.eq(on, true, spec.id .. " shown or driven when on")
        end
      end
    end
    h.eq(checked >= 8, true, "all modules checked")
  end)
end)

-- Turned-off unit frames stop their events (spec 2026-11-29).

local function eventSet(f)
  local out = {}
  for ev in pairs(f._events) do out[#out + 1] = ev end
  table.sort(out)
  return out
end

h.test("a unit frame turned off has no events, on again the same ones", function()
  withInit({}, function(ns)
    local frame = ns.Modules.get("target").frame
    local before = eventSet(frame)
    h.eq(#before > 0, true)
    ns.EditMode.Checklist.toggle("target", false)
    h.eq(next(frame._events), nil, "no events while off")
    ns.EditMode.Checklist.toggle("target", true)
    h.eq(eventSet(frame), before)
  end)
end)

h.test("turned on in combat it fades with the real combat state", function()
  withInit({}, function(ns, client)
    local frame = ns.Modules.get("focus").frame
    ns.EditMode.Checklist.toggle("focus", false)
    client.setCombat(true)
    ns.EditMode.Checklist.toggle("focus", true)
    h.eq(frame.combat, true)
    h.eq(frame._events.UNIT_HEALTH, true, "events back in combat")
  end)
end)

h.test("the detached cast bar follows the Player's visibility", function()
  withInit({}, function(ns, client, lem)
    local holder = ns.Modules.get("playercast").frame
    h.eq(client.drivers[holder], nil, "no driver while attached")
    ns.Options.set("player", "castDetach", true)
    h.eq(client.drivers[holder].cond, ns.UnitState.visibility("player", true))
    ns.Options.set("player", "showInVehicle", false)
    h.eq(client.drivers[holder].cond, ns.UnitState.visibility("player", false))
    h.eq(client.drivers[holder].cond:find("[vehicleui] hide", 1, true) ~= nil, true)
    lem.callbacks.enter()
    h.eq(client.drivers[holder], nil, "no driver in Edit Mode")
    h.eq(holder:IsShown(), true, "shown to move it")
    lem.callbacks.exit()
    h.eq(client.drivers[holder] ~= nil, true, "driver back")
    ns.EditMode.Checklist.toggle("player", false)
    h.eq(client.drivers[holder], nil, "Player off: no driver")
    h.eq(holder:IsShown(), false)
    ns.EditMode.Checklist.toggle("player", true)
    ns.Options.set("player", "castDetach", false)
    h.eq(client.drivers[holder], nil, "attached again: no driver")
    h.eq(holder:IsShown(), false)
  end)
end)

-- QoL Hide on our own frames (plan 2, task 3).

local function hideable(spec)
  return spec.frame ~= nil and spec.id ~= "tooltip" and spec.id:sub(1, 4) ~= "qol:"
    and spec.group ~= "actionbars"
end

h.test("every module's apply honors Hide while the switch is on", function()
  withInit({}, function(ns, client)
    ns.Options.set("player", "castDetach", true) -- the detached holder shows
    local checked = 0
    for _, spec in ipairs(ns.Modules.list()) do
      if hideable(spec) and type(spec.apply) == "function" then
        checked = checked + 1
        -- the resource bar's Hide counts only while detached
        ns.Options.set("player", "resourceDetach", spec.id == "resource")
        ns.Modules.setEnabled("qolsystems", true)
        ns.Options.set(spec.id, "hide", true)
        spec.apply(spec)
        h.eq(spec.frame:IsShown(), false, spec.id .. " hidden with Hide")
        h.eq(client.drivers[spec.frame], nil, spec.id .. " no driver with Hide")
        ns.Modules.setEnabled("qolsystems", false)
        spec.apply(spec)
        if spec.id ~= "resource" then -- a mage has no resource to show
          local on = spec.frame:IsShown() or client.drivers[spec.frame] ~= nil
          h.eq(on, true, spec.id .. " shown or driven with the switch off")
        end
        ns.Options.set(spec.id, "hide", false)
      end
    end
    h.eq(checked >= 11, true, "all own modules checked")
  end)
end)

h.test("a hidden own frame shows in Edit Mode and hides again on exit", function()
  withInit({}, function(ns, client, lem)
    local frame = ns.Modules.get("target").frame
    ns.Modules.setEnabled("qolsystems", true)
    ns.Options.set("target", "hide", true)
    h.eq(frame:IsShown(), false)
    lem.callbacks.enter()
    h.eq(frame:IsShown(), true, "shown in Edit Mode to be selected")
    h.eq(frame.sampling, true)
    lem.callbacks.exit()
    h.eq(frame:IsShown(), false, "hidden again")
    h.eq(client.drivers[frame], nil)
  end)
end)

h.test("a hidden unit frame in combat changes after combat", function()
  withInit({}, function(ns, client)
    local frame = ns.Modules.get("target").frame
    ns.Modules.setEnabled("qolsystems", true)
    h.eq(client.drivers[frame] ~= nil, true, "driven before")
    client.setCombat(true)
    ns.Options.set("target", "hide", true)
    h.eq(client.drivers[frame] ~= nil, true, "unchanged in combat")
    client.setCombat(false)
    client.fire("PLAYER_REGEN_ENABLED")
    h.eq(client.drivers[frame], nil, "no driver after combat")
    h.eq(frame:IsShown(), false, "hidden after combat")
  end)
end)

h.test("a hidden group keeps hiding Blizzard's late frames", function()
  withInit({}, function(ns, client, _, blizzard)
    local spec = ns.Modules.get("party")
    ns.Modules.setEnabled("qolsystems", true)
    ns.Options.set("party", "hide", true)
    h.eq(spec.frame:IsShown(), false)
    h.eq(client.drivers[spec.frame], nil)
    h.eq(spec.frame._events.GROUP_ROSTER_UPDATE, true, "holder still listens")
    h.eq(blizzard.CompactPartyFrame:IsShown(), false)
  end)
end)

h.test("turning the switch off shows hidden own frames again", function()
  withInit({}, function(ns, client)
    ns.EditMode.Checklist.toggle("qolsystems", true)
    ns.Options.set("target", "hide", true)
    ns.Options.set("tracking", "hide", true)
    local target, tracking = ns.Modules.get("target").frame, ns.Modules.get("tracking").frame
    h.eq(client.drivers[target], nil)
    h.eq(tracking:IsShown(), false)
    ns.EditMode.Checklist.toggle("qolsystems", false)
    h.eq(client.drivers[target] ~= nil, true, "target driven again")
    h.eq(tracking:IsShown(), true, "tracking shown again")
    ns.EditMode.Checklist.toggle("qolsystems", true)
    h.eq(client.drivers[target], nil, "hidden again with the switch on")
    h.eq(tracking:IsShown(), false)
  end)
end)

h.test("Hide on the detached cast bar keeps it detached", function()
  withInit({}, function(ns, client)
    local holder = ns.Modules.get("playercast").frame
    ns.Options.set("player", "castDetach", true)
    ns.Modules.setEnabled("qolsystems", true)
    ns.Options.set("playercast", "hide", true)
    h.eq(castParent(ns), holder, "still on the holder")
    h.eq(client.drivers[holder], nil)
    h.eq(holder:IsShown(), false)
  end)
end)

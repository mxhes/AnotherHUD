local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/QoLCatalog.lua", "Core/QoLDiscover.lua" })
end

local function frame(name, system, index, sysName)
  return {
    system = system,
    systemIndex = index,
    GetName = function() return name end,
    GetSystemName = sysName and function() return sysName end or nil,
  }
end

local ENUM = {
  EditModeSystem = {
    AuraFrame = 3, DamageMeter = 20, ActionBar = 1, MicroMenu = 4, UnitFrame = 5,
  },
  EditModeAuraFrameSystemIndices = { BuffFrame = 1, DebuffFrame = 2 },
  EditModeUnitFrameSystemIndices = { Player = 1, Raid = 7 },
}

local function never() return false end

h.test("maps a registered frame to an entry with system and index keys", function()
  local ns = load()
  local f = frame("SomeAuras", 3, 1, "Auras")
  local list = ns.QoLDiscover.entries({ f }, ENUM, {}, never)
  h.eq(#list, 1)
  h.eq(list[1].system, "AuraFrame")
  h.eq(list[1].index, "BuffFrame")
  h.eq(list[1].indexEnum, "EditModeAuraFrameSystemIndices")
  h.eq(list[1].frame, f)
  h.eq(list[1].group, "systems")
end)

h.test("a frame with a catalog line keeps the catalog entry", function()
  local ns = load()
  local cat = ns.QoLCatalog.byGroup("systems")
  local f = frame("BuffFrame", 3, 1, "Buffs")
  local list = ns.QoLDiscover.entries({ f }, ENUM, cat, never)
  h.eq(#list, 1)
  h.eq(list[1].id, "buffs")
  h.eq(list[1].tip, "Hides your buffs outside Edit Mode")
  h.eq(list[1].frame, f)
end)

h.test("an unknown frame gets a generic entry", function()
  local ns = load()
  local f = frame("DamageMeter", 20, nil, "Damage Meter")
  local list = ns.QoLDiscover.entries({ f }, ENUM, {}, never)
  h.eq(#list, 1)
  h.eq(list[1].id, "sys_damagemeter")
  h.eq(list[1].label, "Damage Meter")
  h.eq(list[1].tip, "Hides this frame outside Edit Mode")
  h.eq(list[1].protected, false)
  h.eq(list[1].index, nil)
  h.eq(list[1].frames[1], "DamageMeter")
  h.eq((ns.QoLCatalog.validate(list[1])), true)
end)

h.test("generic label falls back to the system key", function()
  local ns = load()
  local f = frame("DamageMeter", 20, nil)
  local list = ns.QoLDiscover.entries({ f }, ENUM, {}, never)
  h.eq(list[1].label, "DamageMeter")
  local bad = frame("DamageMeter", 20, nil)
  bad.GetSystemName = function() error("boom") end
  h.eq(ns.QoLDiscover.entries({ bad }, ENUM, {}, never)[1].label, "DamageMeter")
end)

h.test("an index in an index enum becomes part of the id", function()
  local ns = load()
  local f = frame("RaidFrameX", 5, 7, "Raid")
  local list = ns.QoLDiscover.entries({ f }, ENUM, {}, never)
  h.eq(list[1].id, "sys_unitframe_raid")
  h.eq(list[1].index, "Raid")
  h.eq(list[1].indexEnum, "EditModeUnitFrameSystemIndices")
end)

h.test("excluded systems are skipped", function()
  local ns = load()
  local frames = {
    frame("Bar1", 1, 1, "Bar"),
    frame("Micro", 4, nil, "Micro"),
    frame("RaidFrameX", 5, 7, "Raid"),
    frame("PlayerFrameX", 5, 1, "Player"),
  }
  local asked = {}
  local function isExcluded(sys, idx)
    asked[#asked + 1] = sys .. ":" .. tostring(idx)
    return sys == "ActionBar" or sys == "MicroMenu" or (sys == "UnitFrame" and idx == "Player")
  end
  local list = ns.QoLDiscover.entries(frames, ENUM, {}, isExcluded)
  h.eq(#list, 1)
  h.eq(list[1].id, "sys_unitframe_raid")
  h.eq(asked[3], "UnitFrame:Raid")
end)

h.test("unknown system numbers and duplicates are skipped", function()
  local ns = load()
  local frames = {
    frame("Mystery", 999, nil, "?"),
    frame("DamageMeter", 20, nil, "Damage Meter"),
    frame("DamageMeter2", 20, nil, "Damage Meter"),
  }
  local list = ns.QoLDiscover.entries(frames, ENUM, {}, never)
  h.eq(#list, 1)
  h.eq(list[1].frames[1], "DamageMeter")
end)

h.test("EXCLUDE lists the always rules and module rules", function()
  local ns = load()
  local seen = {}
  for _, r in ipairs(ns.QoLDiscover.EXCLUDE) do
    seen[r.system .. ":" .. tostring(r.index)] = r.when
  end
  h.eq(seen["ActionBar:nil"], "always")
  h.eq(seen["MicroMenu:nil"], "always")
  h.eq(seen["Bags:nil"], "always")
  h.eq(seen["HudTooltip:nil"], "always")
  h.eq(seen["UnitFrame:Player"], "player")
  h.eq(seen["UnitFrame:Boss"], "boss")
  h.eq(seen["CastBar:nil"], "castbar")
  h.eq(seen["Minimap:nil"], "minimap")
  h.eq(seen["StatusTrackingBar:nil"], "tracking")
end)

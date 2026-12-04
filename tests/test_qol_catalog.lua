local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/QoLCatalog.lua" })
end

h.test("every entry is valid", function()
  local ns = load()
  for _, e in ipairs(ns.QoLCatalog.entries) do
    local ok, err = ns.QoLCatalog.validate(e)
    h.eq(ok, true, e.id .. ": " .. tostring(err))
  end
end)

h.test("ids are unique", function()
  local seen = {}
  for _, e in ipairs(load().QoLCatalog.entries) do
    h.eq(seen[e.id], nil, "duplicate " .. e.id)
    seen[e.id] = true
  end
end)

h.test("labels are at most 24 characters", function()
  for _, e in ipairs(load().QoLCatalog.entries) do
    h.eq(#e.label <= 24, true, e.id)
  end
end)

h.test("entries with an index name their enum", function()
  for _, e in ipairs(load().QoLCatalog.entries) do
    if e.index then
      h.eq(e.indexEnum, "EditModeAuraFrameSystemIndices", e.id)
    end
  end
end)

h.test("validate rejects bad entries", function()
  local V = load().QoLCatalog.validate
  h.eq((V({ id = "x", group = "wat", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = {}, system = "S", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "screen", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = string.rep("a", 25), frames = { "F" }, system = "S", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, system = "S", index = "I", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, system = "S", tip = "t" })), true)
end)

h.test("byGroup keeps order", function()
  local ns = load()
  local s = ns.QoLCatalog.byGroup("systems")
  h.eq(s[1].id, "buffs")
  h.eq(s[2].id, "debuffs")
  h.eq(#ns.QoLCatalog.byGroup("windows"), 19)
end)

h.test("window entries: the agreed order, valid, no tip says hide", function()
  local ns = load()
  local ids = {}
  for _, e in ipairs(ns.QoLCatalog.byGroup("windows")) do
    assert(ns.QoLCatalog.validate(e))
    ids[#ids + 1] = e.id
    h.eq(e.protected, false, e.id)
    h.eq(e.tip:lower():find("hide", 1, true), nil, e.id)
  end
  h.eq(table.concat(ids, ","), "character,bags,spellbook,professions,collections,groupfinder,achievements,worldmap,bank,mail,vendor,trainer,gossip,quest,auction,friends,guild,calendar,gamemenu")
  local bags = ns.QoLCatalog.byGroup("windows")[2]
  h.eq(bags.frames, { "ContainerFrameCombinedBags", "ContainerFrame1" })
  h.eq(bags.pickShown, true)
  h.eq(bags.size, { w = 380, h = 420 })
  h.eq(ns.QoLCatalog.byGroup("windows")[1].size, { w = 340, h = 425 })
end)

h.test("validate accepts pickShown only as a boolean", function()
  local V = load().QoLCatalog.validate
  local function entry(pick)
    return { id = "x", group = "windows", label = "X", frames = { "F" }, tip = "t",
      size = { w = 1, h = 1 }, pickShown = pick }
  end
  h.eq((V(entry(true))), true)
  h.eq((V(entry(false))), true)
  h.eq((V(entry(nil))), true)
  h.eq((V(entry("yes"))), false)
  h.eq((V(entry(1))), false)
end)

h.test("validate accepts windowedOnly only as a boolean; the world map has it", function()
  local ns = load()
  local V = ns.QoLCatalog.validate
  local function entry(v)
    return { id = "x", group = "windows", label = "X", frames = { "F" }, tip = "t",
      size = { w = 1, h = 1 }, windowedOnly = v }
  end
  h.eq((V(entry(true))), true)
  h.eq((V(entry(nil))), true)
  h.eq((V(entry("yes"))), false)
  for _, e in ipairs(ns.QoLCatalog.byGroup("windows")) do
    h.eq(e.windowedOnly, e.id == "worldmap" and true or nil, e.id)
  end
end)

h.test("screen entries are valid and in the agreed order", function()
  local ns = load()
  local ids = {}
  for _, e in ipairs(ns.QoLCatalog.byGroup("screen")) do
    assert(ns.QoLCatalog.validate(e))
    ids[#ids + 1] = e.id
  end
  h.eq(table.concat(ids, ","),
    "raidmanager,vehicleseat,zonetext,errors,topcenter,alerts,readycheck,rolepoll,bntoast,gmticket")
end)

h.test("only the raid manager is marked protected", function()
  for _, e in ipairs(load().QoLCatalog.byGroup("screen")) do
    h.eq(e.protected, e.id == "raidmanager", e.id)
  end
end)

h.test("ready check and role poll tips warn that a hidden popup can't be answered", function()
  for _, e in ipairs(load().QoLCatalog.byGroup("screen")) do
    if e.id == "readycheck" or e.id == "rolepoll" then
      h.eq(e.tip:find("can't answer", 1, true) ~= nil, true, e.id)
    end
  end
end)

h.test("validate rejects a screen entry whose pos has no point string", function()
  local V = load().QoLCatalog.validate
  local function entry(pos)
    return { id = "x", group = "screen", label = "X", frames = { "F" }, tip = "t",
      size = { w = 1, h = 1 }, pos = pos }
  end
  h.eq((V(entry({ x = 0, y = 0 }))), false)
  h.eq((V(entry({ point = "CENTER", x = "a", y = 0 }))), false)
  h.eq((V(entry("CENTER"))), false)
  h.eq((V(entry({ point = "CENTER", x = 0, y = 0 }))), true)
  h.eq((V(entry(nil))), true)
end)

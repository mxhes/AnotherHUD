local ADDON, ns = ...

-- One-time copy of the player's AnotherBars data (AnotherBars is part of
-- AnotherHUD now). Pure: Core.init passes the saved tables in. AnotherHUD's
-- own values always win (only what is missing is filled, deeply); the old
-- tables are never modified. Skin, lastLayout and version are not copied.
local BarsCopy = {}

-- AnotherBars module ids that are named differently here: its Pet Bar is
-- "petbar" (the "pet" id belongs to the Pet unit frame). Any other id maps
-- to itself.
BarsCopy.ID_MAP = { pet = "petbar" }

local function mapId(id)
  return BarsCopy.ID_MAP[id] or id
end

local function isTable(v)
  return type(v) == "table"
end

-- Fills dst[key] (a table, created when missing or not a table) from a copy
-- of src; returns true when src was a non-empty table that was merged.
local function fill(dst, key, src)
  if not isTable(src) or next(src) == nil then return false end
  if not isTable(dst[key]) then dst[key] = {} end
  ns.Util.merge(dst[key], src) -- merge copies each value it fills in
  return true
end

-- Bar settings of one AnotherBars profile into one AnotherHUD profile table.
local function copyModules(hudProfile, srcModules)
  if not isTable(srcModules) then return false end
  if not isTable(hudProfile.modules) then hudProfile.modules = {} end
  local copied = false
  for id, settings in pairs(srcModules) do
    if type(id) == "string" and fill(hudProfile.modules, mapId(id), settings) then copied = true end
  end
  return copied
end

-- db / chardb: ns.db / ns.chardb; barsDb / barsChar: AnotherBarsDB /
-- AnotherBarsCharDB (nil or anything when AnotherBars is off). Returns true
-- when something was copied.
function BarsCopy.run(db, chardb, barsDb, barsChar)
  if db.barsCopied or not isTable(barsDb) then return false end
  local copied = false
  if not isTable(db.profiles) then db.profiles = {} end

  if isTable(barsDb.profiles) then
    for name, profile in pairs(barsDb.profiles) do
      if type(name) == "string" and isTable(profile) and isTable(profile.modules) then
        if not isTable(db.profiles[name]) then db.profiles[name] = { modules = {} } end
        if copyModules(db.profiles[name], profile.modules) then copied = true end
      end
    end
    -- the logged-in character's profile names may differ: its active
    -- AnotherHUD profile also gets the settings of its AnotherBars profile
    local barsActive = isTable(barsChar) and barsChar.profile
    local hudActive = isTable(chardb) and chardb.profile
    if type(barsActive) == "string" and type(hudActive) == "string" then
      local src = barsDb.profiles[barsActive]
      if isTable(src) and isTable(src.modules) then
        if not isTable(db.profiles[hudActive]) then db.profiles[hudActive] = { modules = {} } end
        if copyModules(db.profiles[hudActive], src.modules) then copied = true end
      end
    end
  end

  if isTable(barsDb.positions) then
    if not isTable(db.positions) then db.positions = {} end
    for layout, list in pairs(barsDb.positions) do
      if type(layout) == "string" and isTable(list) then
        if not isTable(db.positions[layout]) then db.positions[layout] = {} end
        for id, pos in pairs(list) do
          if type(id) == "string" and fill(db.positions[layout], mapId(id), pos) then copied = true end
        end
      end
    end
  end

  if isTable(barsDb.rings) then
    if not isTable(db.rings) then db.rings = {} end
    for char, rings in pairs(barsDb.rings) do
      -- a ring list is never merged index by index (rings would mix): the
      -- copy happens only when ours has no list yet
      local mine = db.rings[char]
      local ours = isTable(mine) and isTable(mine.list) and next(mine.list) ~= nil
      if type(char) == "string" and not ours and isTable(rings) and isTable(rings.list)
        and next(rings.list) ~= nil then
        if not isTable(mine) then mine = {}; db.rings[char] = mine end
        mine.list = ns.Util.copy(rings.list)
        copied = true
      end
    end
  end

  db.barsCopied = true
  return copied
end

ns.BarsCopy = BarsCopy

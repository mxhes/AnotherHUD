local ADDON, ns = ...

-- Turns Blizzard's list of registered Edit Mode frames into Quality of life
-- entries (the shape of Core/QoLCatalog.lua), so every Edit Mode frame can get
-- a Hide checkbox. Plain Lua: frames, Enum, catalog and the exclusion callback
-- come in as arguments; nothing is read from the client here.
local QoLDiscover = {}

local TIP = "Hides this frame outside Edit Mode"

-- UNVERIFIED (check in client): which Enum table names the indices of a
-- system. Systems not listed here pass the raw systemIndex through.
local INDEX_ENUM = {
  UnitFrame = "EditModeUnitFrameSystemIndices",
  AuraFrame = "EditModeAuraFrameSystemIndices",
  ActionBar = "EditModeActionBarSystemIndices",
}

-- Data only: frames AnotherHUD (or its sibling addons) already replace or
-- manage, so no Hide checkbox is added. `when` is "always", the id of the
-- AnotherHUD module whose being enabled excludes the frame (the cast bar
-- follows "player": Units/Player hides Blizzard's whenever it is enabled).
-- The caller builds the isExcluded callback from this list.
-- UNVERIFIED (check in client): every system / index key below.
QoLDiscover.EXCLUDE = {
  { system = "ActionBar", when = "always" },
  { system = "MicroMenu", when = "always" },
  { system = "Bags", when = "always" },
  { system = "HudTooltip", when = "always" },
  { system = "UnitFrame", index = "Player", when = "player" },
  { system = "UnitFrame", index = "Target", when = "target" },
  { system = "UnitFrame", index = "Focus", when = "focus" },
  { system = "UnitFrame", index = "Pet", when = "pet" },
  { system = "UnitFrame", index = "Party", when = "party" },
  { system = "UnitFrame", index = "Boss", when = "boss" },
  { system = "CastBar", when = "player" },
  { system = "Minimap", when = "minimap" },
  { system = "StatusTrackingBar", when = "tracking" },
}

local function keyOf(tbl, value)
  if type(tbl) ~= "table" then return nil end
  for k, v in pairs(tbl) do
    if v == value then return k end
  end
  return nil
end

local function copy(t)
  local out = {}
  for k, v in pairs(t) do out[k] = v end
  return out
end

local function frameName(f)
  local ok, name = pcall(f.GetName, f)
  if ok and type(name) == "string" and name ~= "" then return name end
  return nil
end

local function systemLabel(f, systemKey)
  if type(f.GetSystemName) == "function" then
    local ok, label = pcall(f.GetSystemName, f)
    if ok and type(label) == "string" and label ~= "" then return label end
  end
  return systemKey
end

function QoLDiscover.entries(systemFrames, enum, catalog, isExcluded)
  local out, seen = {}, {}
  local byFrame = {}
  for _, e in ipairs(catalog or {}) do
    if e.frames and e.frames[1] and not byFrame[e.frames[1]] then
      byFrame[e.frames[1]] = e
    end
  end
  enum = enum or {}

  for _, f in ipairs(systemFrames or {}) do
    local systemKey = keyOf(enum.EditModeSystem, f.system)
    if systemKey then
      local indexKey, indexEnum
      if f.systemIndex ~= nil then
        indexEnum = INDEX_ENUM[systemKey]
        indexKey = indexEnum and keyOf(enum[indexEnum], f.systemIndex)
        if indexKey == nil then
          -- No index Enum for this system (or the value is not in it): raw value.
          indexKey, indexEnum = f.systemIndex, nil
        end
      end

      if not (isExcluded and isExcluded(systemKey, indexKey)) then
        local name = frameName(f)
        local entry
        local base = name and byFrame[name]
        if base then
          entry = copy(base)
        else
          entry = {
            id = "sys_" .. systemKey:lower() .. (indexKey ~= nil and ("_" .. tostring(indexKey):lower()) or ""),
            group = "systems",
            label = systemLabel(f, systemKey),
            frames = { name or systemKey },
            system = systemKey,
            index = indexKey,
            indexEnum = indexEnum,
            protected = false,
            tip = TIP,
          }
        end
        entry.frame = f
        if not seen[entry.id] then
          seen[entry.id] = true
          out[#out + 1] = entry
        end
      end
    end
  end
  return out
end

ns.QoLDiscover = QoLDiscover

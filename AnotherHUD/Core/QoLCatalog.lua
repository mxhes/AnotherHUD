local ADDON, ns = ...

-- Catalog of the Blizzard frames the Quality of life part hides outside Edit
-- Mode. Plain Lua, no client calls; later code resolves the names.
local QoLCatalog = {}

local GROUPS = { systems = true, screen = true, windows = true }
local MAX_LABEL = 24
local AURA_ENUM = "EditModeAuraFrameSystemIndices"

-- UNVERIFIED (check in client): every frame name and Enum key below is
-- retail's and has not been checked on Forever.
QoLCatalog.entries = {
  { id = "buffs", group = "systems", label = "Buffs", frames = { "BuffFrame" },
    system = "AuraFrame", index = "BuffFrame", indexEnum = AURA_ENUM, protected = false,
    tip = "Hides your buffs outside Edit Mode" },
  { id = "debuffs", group = "systems", label = "Debuffs", frames = { "DebuffFrame" },
    system = "AuraFrame", index = "DebuffFrame", indexEnum = AURA_ENUM, protected = false,
    tip = "Hides your debuffs outside Edit Mode" },
  { id = "objectives", group = "systems", label = "Objective tracker",
    frames = { "ObjectiveTrackerFrame" }, system = "ObjectiveTracker", protected = false,
    tip = "Hides the quest and objective list outside Edit Mode" },
  { id = "chat", group = "systems", label = "Chat", frames = { "ChatFrame1" },
    also = { "GeneralDockManager", "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton" },
    dockedChat = true, -- the docked chat windows (Combat Log, ...) go with it; floating ones stay
    system = "ChatFrame", protected = false,
    tip = "Hides the chat window and its buttons outside Edit Mode; chat still arrives" },
  { id = "talkinghead", group = "systems", label = "Talking head", frames = { "TalkingHeadFrame" },
    system = "TalkingHeadFrame", protected = false,
    tip = "Hides the talking head pop-ups" },
  { id = "encounterbar", group = "systems", label = "Encounter bar", frames = { "EncounterBar" },
    system = "EncounterBar", protected = false,
    tip = "Hides the encounter bar (boss and event power)" },
  { id = "extraability", group = "systems", label = "Extra action button",
    frames = { "ExtraAbilityContainer" }, system = "ExtraAbilities", protected = true,
    tip = "Hides the extra action button and zone ability" },
  { id = "vehicleleave", group = "systems", label = "Vehicle leave button",
    frames = { "MainMenuBarVehicleLeaveButton" }, system = "VehicleLeaveButton", protected = true,
    tip = "Hides the leave vehicle button; leave with the key binding" },
  { id = "loot", group = "systems", label = "Loot window", frames = { "LootFrame" },
    system = "LootFrame", protected = false,
    tip = "Hides the loot window; use auto loot" },
  { id = "durability", group = "systems", label = "Durability", frames = { "DurabilityFrame" },
    system = "DurabilityFrame", protected = false,
    tip = "Hides the durability figure" },
  { id = "vehicleseat", group = "systems", label = "Vehicle seat", frames = { "VehicleSeatIndicator" },
    system = "VehicleSeatIndicator", protected = false,
    tip = "Hides the vehicle seat display" },
}

local function isString(v)
  return type(v) == "string" and v ~= ""
end

local function stringList(t)
  if type(t) ~= "table" then return false end
  for _, v in ipairs(t) do
    if not isString(v) then return false end
  end
  return true
end

function QoLCatalog.validate(e)
  if type(e) ~= "table" then return false, "not a table" end
  if not isString(e.id) then return false, "id" end
  if not GROUPS[e.group] then return false, "group" end
  if not isString(e.label) or #e.label > MAX_LABEL then return false, "label" end
  if not stringList(e.frames) or #e.frames == 0 then return false, "frames" end
  if e.also ~= nil and not stringList(e.also) then return false, "also" end
  if not isString(e.tip) then return false, "tip" end
  if e.group == "systems" then
    if not isString(e.system) then return false, "system" end
  else
    local s = e.size
    if type(s) ~= "table" or not ns.Util.isNumber(s.w) or not ns.Util.isNumber(s.h) then
      return false, "size"
    end
  end
  if e.index ~= nil and not isString(e.indexEnum) then return false, "indexEnum" end
  return true
end

function QoLCatalog.byGroup(group)
  local out = {}
  for _, e in ipairs(QoLCatalog.entries) do
    if e.group == group then out[#out + 1] = e end
  end
  return out
end

ns.QoLCatalog = QoLCatalog

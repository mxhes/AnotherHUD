local ADDON, ns = ...

-- Thank buffs (`qolthanks`), on by default (`group = "requests"`: the
-- "Requests" fold-out on the Quality of life page, not in the Edit Mode box).
-- When another, friendly player puts a new helpful aura on the player in the
-- open world, the player does /thanks for them (Core/QoLThanksRules.lua:
-- never in an instance, arena or battleground, never in combat, one thank
-- you per player per 60 seconds). Only newly added auras of a normal update
-- count, so login and zoning (full updates) thank nobody. Every aura is read
-- inside a pcall and through Util.plainString: an aura or name that cannot
-- be read safely is skipped. One event frame, created on the first listen,
-- registered only while the switch is on. No client calls at load; a call
-- missing on Forever does nothing.
-- UNVERIFIED (check in client): the UNIT_AURA payload (updateInfo.addedAuras
-- entries with isHelpful and sourceUnit, readable out of combat),
-- RegisterUnitEvent, IsInInstance() answering "none" in the open world,
-- UnitIsFriend("player", unit), DoEmote("THANK", name) callable from addon
-- code, UnitName(sourceUnit) readable.
ns.QoL = ns.QoL or {}
local Thanks = {}

local ID = "qolthanks"
local EMOTE = "THANK"

local frame
local lastAt = {} -- buffer name -> GetTime() of the last thank you

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

local function now()
  local f = fn("GetTime")
  return f and f() or 0
end

local function instanceType()
  local f = fn("IsInInstance")
  if not f then return nil end
  local _, kind = f()
  return kind
end

local function inCombat()
  local f = fn("InCombatLockdown")
  return f ~= nil and f() and true or false
end

-- Whether `source` is in the player's party or raid (group auras and
-- re-buffs come back on every range change: no thanks for them).
local function groupmate(source)
  local party, raid = fn("UnitInParty"), fn("UnitInRaid")
  local inParty = party and ns.Util.plain(party(source))
  local inRaid = raid and ns.Util.plain(raid(source))
  return (inParty ~= nil and inParty ~= false) or (inRaid ~= nil and inRaid ~= false)
end

-- The name of the player behind a helpful aura, and whether that player is
-- another, friendly player outside the group; nil, false when anything
-- cannot be read.
local function bufferOf(aura)
  if type(aura) ~= "table" then return nil, false end
  -- a secret flag or source (a tainted aura event) cannot be read: skip it
  local helpful, source = ns.Util.plain(aura.isHelpful), ns.Util.plainString(aura.sourceUnit)
  if helpful ~= true or not source then return nil, false end
  local isPlayer, isFriend, isUnit, unitName = fn("UnitIsPlayer"), fn("UnitIsFriend"), fn("UnitIsUnit"), fn("UnitName")
  if not (isPlayer and isFriend and isUnit and unitName) then return nil, false end
  local other = isPlayer(source) == true and isUnit(source, "player") ~= true
  local friendly = isFriend("player", source) == true
  return ns.Util.plainString(unitName(source)), other and friendly and not groupmate(source)
end

local function thank(aura)
  local ok, name, good = pcall(bufferOf, aura)
  if not ok or not name then return end
  local t = now()
  if not ns.QoLThanksRules.shouldThank(name, good, good, instanceType(), inCombat(), lastAt[name], t) then return end
  local emote = fn("DoEmote")
  if not emote then return end
  lastAt[name] = t
  pcall(emote, EMOTE, name)
end

function Thanks.onEvent(event, unit, updateInfo)
  if event ~= "UNIT_AURA" or unit ~= "player" then return end
  if not ns.Modules.isEnabled(ID) then return end
  if type(updateInfo) ~= "table" then return end
  -- the update's fields can be secret values (execution tainted): reading one
  -- in a condition raises an error, so such an update is skipped unread
  local full, added = updateInfo.isFullUpdate, updateInfo.addedAuras
  if ns.Util.isSecret(full) or ns.Util.isSecret(added) then return end
  if full or type(added) ~= "table" then return end
  for _, aura in ipairs(added) do thank(aura) end
end

-- Listens while the switch is on (Core.init and the switch).
function Thanks.refresh()
  local on = ns.Modules.isEnabled(ID)
  if on and not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, ...) Thanks.onEvent(event, ...) end)
  end
  if not frame then return end
  pcall(function()
    if on then frame:RegisterUnitEvent("UNIT_AURA", "player") else frame:UnregisterEvent("UNIT_AURA") end
  end)
end

ns.Modules.define({
  id = ID, label = "Thank buffs", kind = "misc", group = "requests", defaultEnabled = true,
  tooltip = "Says thanks with an emote when another player outside your group buffs you in the open world, once a minute per player.",
  onToggle = function() Thanks.refresh() end,
})

ns.QoL.Thanks = Thanks

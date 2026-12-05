local ADDON, ns = ...

-- Pure rule of Accept summons (QoL/Summons.lua). Plain Lua, no client calls.
local QoLSummonRules = {}

-- Seconds between a summon arriving and the automatic accept.
QoLSummonRules.DELAY = 5

-- True when a summon should be accepted: a known summoner who is in the
-- player's group, the player not in combat, and the summon not over
-- (`timeLeft` nil = unknown, counts as still open).
function QoLSummonRules.shouldAccept(summoner, inGroup, inCombat, timeLeft)
  if type(summoner) ~= "string" or summoner == "" then return false end
  if not inGroup or inCombat then return false end
  if timeLeft ~= nil and (type(timeLeft) ~= "number" or timeLeft <= 0) then return false end
  return true
end

ns.QoLSummonRules = QoLSummonRules

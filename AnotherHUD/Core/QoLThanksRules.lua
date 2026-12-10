local ADDON, ns = ...

-- Pure rule of Thank buffs (QoL/Thanks.lua). Plain Lua, no client calls.
local QoLThanksRules = {}

-- Seconds before the same player is thanked again.
QoLThanksRules.COOLDOWN = 60

-- True when a buff should be thanked: a known buffer who is another, friendly
-- player, the player in the open world (`instanceType` "none"; anything else,
-- or unknown, does not count) and not in combat, and the buffer not thanked
-- within the cooldown (`lastAt` nil = never).
function QoLThanksRules.shouldThank(buffer, isOtherPlayer, isFriendly, instanceType, inCombat, lastAt, now)
  if type(buffer) ~= "string" or buffer == "" then return false end
  if not isOtherPlayer or not isFriendly or inCombat then return false end
  if instanceType ~= "none" then return false end
  if lastAt ~= nil and now - lastAt < QoLThanksRules.COOLDOWN then return false end
  return true
end

ns.QoLThanksRules = QoLThanksRules

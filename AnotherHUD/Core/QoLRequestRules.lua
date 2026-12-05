local ADDON, ns = ...

-- Pure rule of Decline duels and Decline guild invites (QoL/Requests.lua).
-- Plain Lua, no client calls.
local QoLRequestRules = {}

-- A request from `name` is declined unless the sender is a friend or a
-- member of the player's guild; a sender that is not known (nil, empty, not
-- a string) is left to the player.
function QoLRequestRules.declineRequest(name, isFriend, isGuildMember)
  if type(name) ~= "string" or name == "" then return false end
  return not (isFriend or isGuildMember)
end

ns.QoLRequestRules = QoLRequestRules

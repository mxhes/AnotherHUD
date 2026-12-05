local ADDON, ns = ...

-- Decline duels (`qolduel`) and Decline guild invites (`qolguild`), off by
-- default (`group = "requests"`: the "Requests" fold-out on the Quality of
-- life page, not in the Edit Mode box). A request from someone who is not a
-- friend and not in the player's guild (Core/QoLRequestRules.lua) is
-- declined and one chat line says so; friends, guild members and requests
-- with no known sender are left to the player.
--   DUEL_REQUESTED(name) -> CancelDuel()
--   GUILD_INVITE_REQUEST(inviter, guildName) -> DeclineGuild(), then the
--     GUILD_INVITE popup is hidden
-- One event frame, created on the first switch-on; each event is registered
-- only while its own switch is on. No client calls at load; a call missing
-- on Forever does nothing (and says nothing).
-- Names are compared without realm tag; with an empty roster nobody is
-- declined (roster requested with C_GuildInfo.GuildRoster when a switch is on).
-- UNVERIFIED (check in client): DUEL_REQUESTED and GUILD_INVITE_REQUEST with
-- those arguments, CancelDuel, DeclineGuild, StaticPopup_Hide("GUILD_INVITE"),
-- C_FriendList.GetFriendInfo(name), IsInGuild, GetNumGuildMembers,
-- GetGuildRosterInfo (first return the name) on Forever; Battle.net friends
-- not on the character friend list may not count as friends.
ns.QoL = ns.QoL or {}
local Requests = {}
local L = ns.L

local DUEL, GUILD = "qolduel", "qolguild"

local frame

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

local function isFriend(name)
  local api = rawget(_G, "C_FriendList")
  if type(api) ~= "table" or type(api.GetFriendInfo) ~= "function" then return false end
  return api.GetFriendInfo(name) ~= nil
end

-- Roster names carry a realm tag ("Name-Realm"), event names may not.
local function bare(name)
  return (tostring(name):gsub("%-.*$", ""))
end

-- true when `name` is on the guild roster; also true (do not decline) when
-- the player is in a guild but the roster has not loaded yet (empty).
local function isGuildMember(name)
  local inGuild, count, info = fn("IsInGuild"), fn("GetNumGuildMembers"), fn("GetGuildRosterInfo")
  if not (inGuild and count and info and inGuild()) then return false end
  local n = count() or 0
  if n == 0 then return true end
  local want = bare(name)
  for i = 1, n do
    local member = info(i)
    if member and bare(member) == want then return true end
  end
  return false
end

-- Asks the game for the guild roster (answered by GUILD_ROSTER_UPDATE).
local function requestRoster()
  local inGuild = fn("IsInGuild")
  local api = rawget(_G, "C_GuildInfo")
  if inGuild and inGuild() and type(api) == "table" and type(api.GuildRoster) == "function" then
    api.GuildRoster()
  end
end

local function decline(name)
  if type(name) ~= "string" or name == "" then return false end
  return ns.QoLRequestRules.declineRequest(name, isFriend(name), isGuildMember(name))
end

function Requests.onEvent(event, name, guildName)
  if event == "DUEL_REQUESTED" then
    local cancel = fn("CancelDuel")
    if ns.Modules.isEnabled(DUEL) and cancel and decline(name) then
      cancel()
      local hide = fn("StaticPopup_Hide")
      if hide then hide("DUEL_REQUESTED") end
      ns.Util.say(string.format(L["Declined a duel from %s"], name))
    end
  elseif event == "GUILD_INVITE_REQUEST" then
    local refuse = fn("DeclineGuild")
    if ns.Modules.isEnabled(GUILD) and refuse and decline(name) then
      refuse()
      local hide = fn("StaticPopup_Hide")
      if hide then hide("GUILD_INVITE") end
      if type(guildName) == "string" and guildName ~= "" then
        ns.Util.say(string.format(L["Declined a guild invite from %s (%s)"], name, guildName))
      else
        ns.Util.say(string.format(L["Declined a guild invite from %s"], name))
      end
    end
  end
end

-- Listens to each event while its switch is on (Core.init and the switches).
function Requests.refresh()
  local duel, guild = ns.Modules.isEnabled(DUEL), ns.Modules.isEnabled(GUILD)
  if (duel or guild) and not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, ...) Requests.onEvent(event, ...) end)
  end
  if not frame then return end
  if duel or guild then requestRoster() end
  if duel then frame:RegisterEvent("DUEL_REQUESTED") else frame:UnregisterEvent("DUEL_REQUESTED") end
  if guild then frame:RegisterEvent("GUILD_INVITE_REQUEST") else frame:UnregisterEvent("GUILD_INVITE_REQUEST") end
end

local function define(id, label, tooltip)
  ns.Modules.define({
    id = id, label = label, tooltip = tooltip, kind = "misc", group = "requests", defaultEnabled = false,
    onToggle = function() Requests.refresh() end,
  })
end

define(DUEL, "Decline duels", "Declines duel requests, except from friends and your guild.")
define(GUILD, "Decline guild invites", "Declines guild invites, except from friends and your guild.")

ns.QoL.Requests = Requests

local ADDON, ns = ...

-- Accept summons (`qolsummon`), off by default (`group = "requests"`: the
-- "Requests" fold-out on the Quality of life page, not in the Edit Mode
-- box). A summon from someone in the player's party or raid is accepted 5
-- seconds after it arrives (Core/QoLSummonRules.lua); the delay is the
-- window to act by hand. Nothing is accepted in combat, after the summon is
-- over or cancelled, after the switch went off, or for a stranger. One
-- event frame, created on the first switch-on, listens only while on. No
-- client calls at load; a call missing on Forever does nothing.
-- If ConfirmSummon turns out to be protected the module cannot work.
-- Checked in the client: CONFIRM_SUMMON_CANCELLED does not exist on Forever.
-- UNVERIFIED (check in client): CONFIRM_SUMMON,
-- C_SummonInfo.GetSummonConfirmSummoner / GetSummonConfirmTimeLeft /
-- ConfirmSummon (callable from addon code), UnitInParty / UnitInRaid with
-- the summoner's name, StaticPopup_Hide("CONFIRM_SUMMON") needed or not.
ns.QoL = ns.QoL or {}
local Summons = {}
local L = ns.L

local ID = "qolsummon"

local frame
local run = 0 -- bumped by every summon and every cancel: a stale timer does nothing

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

local function summonApi()
  local api = rawget(_G, "C_SummonInfo")
  return type(api) == "table" and api or nil
end

local function inGroup(name)
  local party, raid = fn("UnitInParty"), fn("UnitInRaid")
  if (party and party(name)) or (raid and raid(name)) then return true end
  -- the name may carry a realm tag ("Name-Realm"): try the bare name
  local short = tostring(name):gsub("%-.*$", "")
  if short ~= name then
    return ((party and party(short)) or (raid and raid(short))) and true or false
  end
  return false
end

local function timeLeft(api)
  if type(api.GetSummonConfirmTimeLeft) ~= "function" then return nil end
  return api.GetSummonConfirmTimeLeft()
end

local function inCombat()
  local f = fn("InCombatLockdown")
  return f ~= nil and f() and true or false
end

local function accept(mine, summoner)
  if mine ~= run or not ns.Modules.isEnabled(ID) then return end
  local api = summonApi()
  if not api or type(api.ConfirmSummon) ~= "function" then return end
  -- the same summon must still be waiting (not answered by hand)
  if type(api.GetSummonConfirmSummoner) ~= "function" or api.GetSummonConfirmSummoner() ~= summoner then return end
  if not ns.QoLSummonRules.shouldAccept(summoner, inGroup(summoner), inCombat(), timeLeft(api)) then return end
  api.ConfirmSummon()
  local hide = fn("StaticPopup_Hide")
  if hide then hide("CONFIRM_SUMMON") end
  ns.Util.say(string.format(L["Accepted summon from %s"], summoner))
end

function Summons.onEvent(event)
  if not ns.Modules.isEnabled(ID) then return end
  if event ~= "CONFIRM_SUMMON" then return end
  run = run + 1 -- a newer summon: a pending accept of an older one stops
  local api, timer = summonApi(), rawget(_G, "C_Timer")
  if not api or type(api.GetSummonConfirmSummoner) ~= "function" then return end
  if type(timer) ~= "table" or type(timer.After) ~= "function" then return end
  local summoner = api.GetSummonConfirmSummoner()
  if not ns.QoLSummonRules.shouldAccept(summoner, inGroup(summoner), false, timeLeft(api)) then return end
  local mine = run
  ns.Util.say(string.format(L["Accepting summon from %s in %d seconds"], summoner, ns.QoLSummonRules.DELAY))
  timer.After(ns.QoLSummonRules.DELAY, function() accept(mine, summoner) end)
end

-- Listens while the switch is on (Core.init and the switch).
function Summons.refresh()
  local on = ns.Modules.isEnabled(ID)
  if on and not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event) Summons.onEvent(event) end)
  end
  if not frame then return end
  -- CONFIRM_SUMMON_CANCELLED does not exist on Forever (registering it
  -- raised an error, checked in the client): accept() checks instead that the
  -- same summon is still pending. The pcall keeps the switch working should
  -- a client not know CONFIRM_SUMMON either.
  pcall(function()
    if on then frame:RegisterEvent("CONFIRM_SUMMON") else frame:UnregisterEvent("CONFIRM_SUMMON") end
  end)
  if not on then run = run + 1 end
end

ns.Modules.define({
  id = ID, label = "Accept summons", kind = "misc", group = "requests", defaultEnabled = false,
  tooltip = "Accepts a summon from your group after 5 seconds, not in combat. Decline or accept yourself in that time.",
  onToggle = function() Summons.refresh() end,
})

ns.QoL.Summons = Summons

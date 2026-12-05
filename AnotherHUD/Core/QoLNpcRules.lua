local ADDON, ns = ...

-- Pure rules of the NPC shortcuts (QoL/Gossip.lua, QoL/Merchant.lua):
-- which gossip option opens the bank / flight map, which bag items are
-- junk, who pays a repair. Plain Lua, no client calls.
local QoLNpcRules = {}

-- Icon file IDs of the gossip options that open the bank and the flight
-- map; matched by icon so it works in every client language.
-- Checked in the client (2026-12-05): Forever's banker and flight master options
-- carry these icons (retail's BankerGossipIcon / TaxiGossipIcon).
QoLNpcRules.ICONS = { bank = 132050, taxi = 132057 }

-- The gossipOptionID to pick for `kind` ("bank" / "taxi"), or nil: nil with
-- Shift held, with any quest at the NPC, and unless exactly one option has
-- the kind's icon.
function QoLNpcRules.pickOption(options, kind, numQuests, shift)
  local icon = QoLNpcRules.ICONS[kind]
  if shift or not icon or type(options) ~= "table" or (numQuests or 0) > 0 then return nil end
  local found
  for _, option in ipairs(options) do
    if type(option) == "table" and option.icon == icon then
      if found then return nil end
      found = option.gossipOptionID
    end
  end
  return found
end

-- The gossipOptionID of an NPC window's one selectable option (Skip single
-- gossip), or nil: nil with Shift, with any quest at the NPC, after a pick
-- in this conversation (`used`), and unless exactly one option is
-- selectable (status 0 or no status; locked or greyed-out ones are not).
-- An option flagged `selectOptionWhenOnlyOption` is left to Blizzard, which
-- selects it itself.
function QoLNpcRules.pickSingle(options, numQuests, shift, used)
  if shift or used or (numQuests or 0) > 0 or type(options) ~= "table" then return nil end
  local found
  for _, option in ipairs(options) do
    if type(option) == "table" and (option.status == nil or option.status == 0) then
      if found or option.selectOptionWhenOnlyOption then return nil end
      found = option.gossipOptionID
    end
  end
  return found
end

-- A bag slot's item info (C_Container.GetContainerItemInfo) is junk: grey
-- (Poor, quality 0), sells for something and is not locked.
function QoLNpcRules.isJunk(info)
  return type(info) == "table" and info.quality == 0 and not info.hasNoValue and not info.isLocked
end

-- Who pays a repair of `cost`: "guild" when the guild allows it and both
-- the withdraw limit (-1 = unlimited) and the guild bank cover it, else
-- "own" when `money` covers it, else "poor"; nil with nothing to repair.
-- guild = { can = bool, withdraw = n, bank = n } or nil.
function QoLNpcRules.repairPayer(cost, money, guild)
  if type(cost) ~= "number" or cost <= 0 then return nil end
  if type(guild) == "table" and guild.can and type(guild.withdraw) == "number" and type(guild.bank) == "number"
    and (guild.withdraw == -1 or guild.withdraw >= cost) and guild.bank >= cost then
    return "guild"
  end
  if type(money) == "number" and money >= cost then return "own" end
  return "poor"
end

ns.QoLNpcRules = QoLNpcRules

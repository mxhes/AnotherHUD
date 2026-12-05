local ADDON, ns = ...

-- NPC shortcuts, Sell junk (`qoljunk`) and Auto repair (`qolrepair`), off
-- by default (`group = "npc"`, as in QoL/Gossip.lua). On MERCHANT_SHOW:
-- repair first (guild money first, Core/QoLNpcRules.lua repairPayer), then
-- sell every grey item in the bags; one chat line each. One event frame,
-- created on the first switch-on, listens only while a switch is on. No
-- client calls at load.
ns.QoL = ns.QoL or {}
local Merchant = {}
local L = ns.L

local IDS = { "qoljunk", "qolrepair" }

local frame

local function money(n)
  local fmt = rawget(_G, "GetMoneyString")
  if type(fmt) == "function" then return fmt(n) end
  return tostring(n)
end

-- Checked in the client (2026-12-05): CanGuildBankRepair,
-- GetGuildBankWithdrawMoney, GetGuildBankMoney and RepairAllItems(true)
-- exist on Forever; without them the guild never pays.
local function guildInfo()
  local can, withdraw, bank = rawget(_G, "CanGuildBankRepair"), rawget(_G, "GetGuildBankWithdrawMoney"),
    rawget(_G, "GetGuildBankMoney")
  if type(can) ~= "function" or type(withdraw) ~= "function" or type(bank) ~= "function" then
    return { can = false }
  end
  return { can = can() and true or false, withdraw = withdraw(), bank = bank() }
end

-- Checked in the client (2026-12-05): CanMerchantRepair, GetRepairAllCost,
-- RepairAllItems and GetMoney on Forever.
local function repair()
  if not CanMerchantRepair() then return end
  local cost, canRepair = GetRepairAllCost()
  if not canRepair then return end
  local payer = ns.QoLNpcRules.repairPayer(cost, GetMoney(), guildInfo())
  if payer == "guild" then
    RepairAllItems(true)
    ns.Util.say(string.format(L["Repaired for %s (guild money)"], money(cost)))
  elseif payer == "own" then
    RepairAllItems()
    ns.Util.say(string.format(L["Repaired for %s"], money(cost)))
  elseif payer == "poor" then
    ns.Util.say(L["Not enough gold to repair"])
  end
end

-- Checked in the client (2026-12-05): C_Container.GetContainerNumSlots /
-- GetContainerItemInfo / UseContainerItem and C_Item.GetItemInfo's sell
-- price (11th return) on Forever; selling many items in one go is not
-- throttled.
local function sellJunk()
  local last = rawget(_G, "NUM_TOTAL_EQUIPPED_BAG_SLOTS") or rawget(_G, "NUM_BAG_SLOTS") or 4
  local total, sold = 0, false
  for bag = 0, last do
    for slot = 1, C_Container.GetContainerNumSlots(bag) or 0 do
      local info = C_Container.GetContainerItemInfo(bag, slot)
      if ns.QoLNpcRules.isJunk(info) then
        local price = select(11, C_Item.GetItemInfo(info.itemID)) or 0
        total = total + price * (info.stackCount or 1)
        C_Container.UseContainerItem(bag, slot)
        sold = true
      end
    end
  end
  if sold then ns.Util.say(string.format(L["Sold junk for %s"], money(total))) end
end

function Merchant.onShow()
  if ns.Modules.isEnabled("qolrepair") then repair() end
  if ns.Modules.isEnabled("qoljunk") then sellJunk() end
end

-- Listens to MERCHANT_SHOW while a switch is on (Core.init and the switches).
function Merchant.refresh()
  local on = false
  for _, id in ipairs(IDS) do
    if ns.Modules.isEnabled(id) then on = true end
  end
  if on then
    if not frame then
      frame = CreateFrame("Frame")
      frame:SetScript("OnEvent", function() Merchant.onShow() end)
    end
    frame:RegisterEvent("MERCHANT_SHOW")
  elseif frame then
    frame:UnregisterEvent("MERCHANT_SHOW")
  end
end

local function define(id, label, tooltip)
  ns.Modules.define({
    id = id, label = label, tooltip = tooltip, kind = "misc", group = "npc", defaultEnabled = false,
    onToggle = function() Merchant.refresh() end,
  })
end

define("qoljunk", "Sell junk", "Sells grey items when a vendor window opens.")
define("qolrepair", "Auto repair", "Repairs at vendors, with guild money first.")

ns.QoL.Merchant = Merchant

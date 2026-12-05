local ADDON, ns = ...

-- Fast loot (`qolfastloot`, group "loot", off by default): on LOOT_READY,
-- while the game's auto-loot is in effect (Core/QoLLootRules.lua), takes
-- every loot slot in one pass, last slot first. Bind-on-pickup
-- confirmations, rolls and what does not fit stay with Blizzard; the loot
-- window is not touched. One event frame, created on the first switch-on,
-- listens only while the switch is on. No client calls at load.
-- Checked in the client (2026-12-05): LOOT_READY's auto-loot argument,
-- GetNumLootItems, LootSlot, GetCVarBool("autoLootDefault") and
-- IsModifiedClick("AUTOLOOTTOGGLE") on Forever.
ns.QoL = ns.QoL or {}
local Loot = {}

local ID = "qolfastloot"
local frame

local function call(name, ...)
  local fn = rawget(_G, name)
  if type(fn) == "function" then return fn(...) end
  return nil
end

function Loot.onReady(autoLoot)
  local on = ns.QoLLootRules.autoLootOn(autoLoot, call("GetCVarBool", "autoLootDefault"),
    call("IsModifiedClick", "AUTOLOOTTOGGLE"))
  local slot = rawget(_G, "LootSlot")
  if not on or type(slot) ~= "function" then return end
  for i = (call("GetNumLootItems") or 0), 1, -1 do slot(i) end
end

-- Listens to LOOT_READY while the switch is on (Core.init and the switch).
function Loot.refresh()
  if ns.Modules.isEnabled(ID) then
    if not frame then
      frame = CreateFrame("Frame")
      frame:SetScript("OnEvent", function(_, _, autoLoot) Loot.onReady(autoLoot) end)
    end
    frame:RegisterEvent("LOOT_READY")
  elseif frame then
    frame:UnregisterEvent("LOOT_READY")
  end
end

ns.Modules.define({
  id = ID, label = "Fast loot", tooltip = "Takes all loot at once while auto-loot is on.",
  kind = "misc", group = "loot", defaultEnabled = false,
  onToggle = function() Loot.refresh() end,
})

ns.QoL.Loot = Loot

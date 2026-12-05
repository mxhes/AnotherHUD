local ADDON, ns = ...

-- NPC shortcuts, Instant bank (`qolbank`) and Instant flight map
-- (`qoltaxi`), off by default (`group = "npc"`: listed under "NPC
-- shortcuts" on the Quality of life page, not in the Edit Mode box).
-- On GOSSIP_SHOW the one banker / flight master option is picked
-- (Core/QoLNpcRules.lua), so the bank or the flight map opens without the
-- chat window; never with Shift held or a quest at the NPC. One event frame,
-- created on the first switch-on, listens only while a switch is on. No
-- client calls at load.
ns.QoL = ns.QoL or {}
local Gossip = {}

local KINDS = { { id = "qolbank", kind = "bank" }, { id = "qoltaxi", kind = "taxi" } }

local frame

local function anyOn()
  for _, k in ipairs(KINDS) do
    if ns.Modules.isEnabled(k.id) then return true end
  end
  return false
end

-- Checked in the client (2026-12-05): C_GossipInfo.GetOptions /
-- GetNumAvailableQuests / GetNumActiveQuests / SelectOption on Forever, and
-- selecting the option opens the bank / flight map as a click does.
function Gossip.onShow()
  local api = rawget(_G, "C_GossipInfo")
  -- a function missing on Forever: do nothing, no error on every NPC
  if type(api) ~= "table" then return end
  for _, name in ipairs({ "GetNumAvailableQuests", "GetNumActiveQuests", "GetOptions", "SelectOption" }) do
    if type(api[name]) ~= "function" then return end
  end
  local quests = (api.GetNumAvailableQuests() or 0) + (api.GetNumActiveQuests() or 0)
  local options = api.GetOptions()
  local shift = IsShiftKeyDown() and true or false
  for _, k in ipairs(KINDS) do
    if ns.Modules.isEnabled(k.id) then
      local id = ns.QoLNpcRules.pickOption(options, k.kind, quests, shift)
      if id then
        api.SelectOption(id)
        return
      end
    end
  end
end

-- Listens to GOSSIP_SHOW while a switch is on (Core.init and the switches).
function Gossip.refresh()
  if anyOn() then
    if not frame then
      frame = CreateFrame("Frame")
      frame:SetScript("OnEvent", function() Gossip.onShow() end)
    end
    frame:RegisterEvent("GOSSIP_SHOW")
  elseif frame then
    frame:UnregisterEvent("GOSSIP_SHOW")
  end
end

local function define(id, label, tooltip)
  ns.Modules.define({
    id = id, label = label, tooltip = tooltip, kind = "misc", group = "npc", defaultEnabled = false,
    onToggle = function() Gossip.refresh() end,
  })
end

define("qolbank", "Instant bank", "Talking to a banker opens the bank. Hold Shift for the chat.")
define("qoltaxi", "Instant flight map", "Talking to a flight master opens the flight map. Hold Shift for the chat.")

ns.QoL.Gossip = Gossip

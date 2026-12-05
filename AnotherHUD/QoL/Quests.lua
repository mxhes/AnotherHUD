local ADDON, ns = ...

-- Quick quests, Accept quests (`qolaccept`) and Hand in quests
-- (`qolturnin`), off by default (`group = "quests"`: the "Quests" fold-out
-- on the Quality of life page, not in the Edit Mode box). Rules in
-- Core/QoLQuestRules.lua. Nothing happens with Shift held.
--   GOSSIP_SHOW / QUEST_GREETING: select the next quest (finished first,
--     then a non-grey new one); the game opens its quest window.
--   QUEST_DETAIL: accept (Accept quests), not a grey quest, one shared by
--     a party member or one the game accepts by itself.
--   QUEST_PROGRESS: complete when completable and no gold is asked.
--   QUEST_COMPLETE: take the reward when there is one or none.
-- One event frame, created on the first switch-on, listens only while a
-- switch is on. No client calls at load; a call missing on Forever does
-- nothing.
-- Checked in the client (2026-12-05): C_GossipInfo.GetActiveQuests /
-- GetAvailableQuests (questID, isComplete, isTrivial) / SelectActiveQuest /
-- SelectAvailableQuest, the QUEST_GREETING calls GetNumActiveQuests,
-- GetActiveTitle, GetNumAvailableQuests, GetAvailableQuestInfo,
-- SelectActiveQuest, SelectAvailableQuest, and AcceptQuest,
-- IsQuestCompletable, GetQuestMoneyToGet, CompleteQuest, GetNumQuestChoices,
-- GetQuestReward, and for the accept window GetQuestID,
-- C_QuestLog.IsQuestTrivial, UnitIsPlayer("npc") (a shared quest) and
-- QuestGetAutoAccept on Forever.
ns.QoL = ns.QoL or {}
local Quests = {}

local ACCEPT, TURNIN = "qolaccept", "qolturnin"
local EVENTS = { "GOSSIP_SHOW", "QUEST_GREETING", "QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE" }

local frame

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

local function call(name, ...)
  local f = fn(name)
  if f then return f(...) end
  return nil
end

-- The switches and Shift, as QoLQuestRules.pick takes them.
local function opts()
  return { accept = ns.Modules.isEnabled(ACCEPT), turnin = ns.Modules.isEnabled(TURNIN),
    shift = call("IsShiftKeyDown") and true or false }
end

local function gossip(o)
  local api = rawget(_G, "C_GossipInfo")
  if type(api) ~= "table" then return end
  for _, name in ipairs({ "GetActiveQuests", "GetAvailableQuests", "SelectActiveQuest", "SelectAvailableQuest" }) do
    if type(api[name]) ~= "function" then return end
  end
  local active, available = {}, {}
  for _, q in ipairs(api.GetActiveQuests() or {}) do
    active[#active + 1] = { id = q.questID, isComplete = q.isComplete }
  end
  for _, q in ipairs(api.GetAvailableQuests() or {}) do
    available[#available + 1] = { id = q.questID, isTrivial = q.isTrivial }
  end
  local pick = ns.QoLQuestRules.pick(active, available, o)
  if not pick then return end
  if pick.kind == "active" then api.SelectActiveQuest(pick.id) else api.SelectAvailableQuest(pick.id) end
end

-- The older NPC quest list, by index.
local function greeting(o)
  local c = {}
  for _, name in ipairs({ "GetNumActiveQuests", "GetActiveTitle", "GetNumAvailableQuests", "GetAvailableQuestInfo",
    "SelectActiveQuest", "SelectAvailableQuest" }) do
    c[name] = fn(name)
    if not c[name] then return end
  end
  local active, available = {}, {}
  for i = 1, c.GetNumActiveQuests() or 0 do
    local _, complete = c.GetActiveTitle(i)
    active[#active + 1] = { id = i, isComplete = complete and true or false }
  end
  for i = 1, c.GetNumAvailableQuests() or 0 do
    local trivial = c.GetAvailableQuestInfo(i)
    available[#available + 1] = { id = i, isTrivial = trivial and true or false }
  end
  local pick = ns.QoLQuestRules.pick(active, available, o)
  if not pick then return end
  if pick.kind == "active" then c.SelectActiveQuest(pick.id) else c.SelectAvailableQuest(pick.id) end
end

-- The quest in the accept window, as QoLQuestRules.acceptDetail takes it.
local function detail()
  local log = rawget(_G, "C_QuestLog")
  local id = call("GetQuestID")
  local trivial = id and type(log) == "table" and type(log.IsQuestTrivial) == "function" and log.IsQuestTrivial(id)
  return { trivial = trivial and true or false, shared = call("UnitIsPlayer", "npc") and true or false,
    autoAccept = call("QuestGetAutoAccept") and true or false }
end

function Quests.onEvent(event)
  local o = opts()
  if o.shift then return end
  if event == "GOSSIP_SHOW" then
    gossip(o)
  elseif event == "QUEST_GREETING" then
    greeting(o)
  elseif event == "QUEST_DETAIL" then
    if o.accept and ns.QoLQuestRules.acceptDetail(detail()) then call("AcceptQuest") end
  elseif event == "QUEST_PROGRESS" then
    if o.turnin and ns.QoLQuestRules.canComplete(call("IsQuestCompletable"), call("GetQuestMoneyToGet")) then
      call("CompleteQuest")
    end
  elseif event == "QUEST_COMPLETE" then
    local index = o.turnin and ns.QoLQuestRules.reward(call("GetNumQuestChoices")) or nil
    if index then call("GetQuestReward", index) end
  end
end

-- Listens to the quest events while a switch is on (Core.init and the
-- switches).
function Quests.refresh()
  local on = ns.Modules.isEnabled(ACCEPT) or ns.Modules.isEnabled(TURNIN)
  if on and not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event) Quests.onEvent(event) end)
  end
  if not frame then return end
  for _, e in ipairs(EVENTS) do
    if on then frame:RegisterEvent(e) else frame:UnregisterEvent(e) end
  end
end

local function define(id, label, tooltip)
  ns.Modules.define({
    id = id, label = label, tooltip = tooltip, kind = "misc", group = "quests", defaultEnabled = false,
    onToggle = function() Quests.refresh() end,
  })
end

define(ACCEPT, "Accept quests", "Accepts quests from NPCs, grey ones not. Hold Shift to read them.")
define(TURNIN, "Hand in quests", "Hands in finished quests; with several rewards you choose. Hold Shift to skip.")

ns.QoL.Quests = Quests

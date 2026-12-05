local ADDON, ns = ...

-- Pure rules of Quick quests (QoL/Quests.lua): which quest at an NPC to
-- pick next, which reward to take, whether a quest may be handed in. Plain
-- Lua, no client calls.
local QoLQuestRules = {}

-- The next quest to select, { kind = "active" | "available", id = id } or
-- nil. `active` = { { id, isComplete } }, `available` = { { id, isTrivial } },
-- `opts` = { accept, turnin, shift }. A finished active quest first (hand
-- in on), then the first non-grey available one (accept on); nothing with
-- Shift held. Unfinished active quests are never picked.
function QoLQuestRules.pick(active, available, opts)
  opts = opts or {}
  if opts.shift then return nil end
  if opts.turnin and type(active) == "table" then
    for _, q in ipairs(active) do
      if type(q) == "table" and q.isComplete == true then return { kind = "active", id = q.id } end
    end
  end
  if opts.accept and type(available) == "table" then
    for _, q in ipairs(available) do
      if type(q) == "table" and not q.isTrivial then return { kind = "available", id = q.id } end
    end
  end
  return nil
end

-- The reward index to take: 0 with no choice, 1 with one, nil with two or
-- more (the player chooses).
function QoLQuestRules.reward(numChoices)
  local n = numChoices or 0
  if n <= 0 then return 0 end
  if n == 1 then return 1 end
  return nil
end

-- A quest may be handed in: the game says it is completable and it asks for
-- no gold.
function QoLQuestRules.canComplete(completable, money)
  return completable == true and (money or 0) == 0
end

-- The quest in the accept window may be accepted: not grey, not shared by
-- a party member, not one the game accepts by itself.
-- info = { trivial, shared, autoAccept }.
function QoLQuestRules.acceptDetail(info)
  info = info or {}
  return not (info.trivial or info.shared or info.autoAccept)
end

ns.QoLQuestRules = QoLQuestRules

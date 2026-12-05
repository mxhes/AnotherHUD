local ADDON, ns = ...

-- Pure rule of Open all mail (QoL/Mail.lua): the next take from the inbox.
-- Plain Lua, no client calls.
local QoLMailRules = {}

-- A take's key: "money:<i>" or "item:<i>:<slot>".
function QoLMailRules.key(take)
  if take.kind == "money" then return "money:" .. take.index end
  return "item:" .. take.index .. ":" .. tostring(take.slot)
end

-- `letters` in inbox order: { { money = n, cod = n, items = { slot, ... } } }
-- (items: the attachment slots holding an item); `freeSlots`: free bag
-- slots; `skip`: takes to pass over ({ [key] = true }, the ones the game
-- would not do). Returns { kind = "money", index = i }, { kind = "item",
-- index = i, slot = a }, or { stop = "done" | "bags" }. Cash-on-delivery
-- letters are skipped; a letter's gold comes before its items. With no free
-- bag slot, gold is still taken; only when items alone are left it stops
-- with "bags".
function QoLMailRules.nextTake(letters, freeSlots, skip)
  skip = skip or {}
  local blocked = false
  for i, letter in ipairs(type(letters) == "table" and letters or {}) do
    if type(letter) == "table" and (letter.cod or 0) == 0 then
      if (letter.money or 0) > 0 and not skip["money:" .. i] then return { kind = "money", index = i } end
      for _, slot in ipairs(type(letter.items) == "table" and letter.items or {}) do
        if not skip["item:" .. i .. ":" .. slot] then
          if (freeSlots or 0) > 0 then return { kind = "item", index = i, slot = slot } end
          blocked = true
          break
        end
      end
    end
  end
  return { stop = blocked and "bags" or "done" }
end

ns.QoLMailRules = QoLMailRules

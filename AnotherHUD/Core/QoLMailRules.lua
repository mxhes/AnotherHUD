local ADDON, ns = ...

-- Pure rule of Open all mail (QoL/Mail.lua): the next take from the inbox.
-- Plain Lua, no client calls.
local QoLMailRules = {}

-- `letters` in inbox order: { { money = n, cod = n, items = { slot, ... } } }
-- (items: the attachment slots holding an item); `freeSlots`: free bag
-- slots. Returns { kind = "money", index = i }, { kind = "item", index = i,
-- slot = a }, or { stop = "done" | "bags" }. Cash-on-delivery letters are
-- skipped; a letter's gold comes before its items. With no free bag slot,
-- gold is still taken; only when items alone are left it stops with "bags".
function QoLMailRules.nextTake(letters, freeSlots)
  local blocked = false
  for i, letter in ipairs(type(letters) == "table" and letters or {}) do
    if type(letter) == "table" and (letter.cod or 0) == 0 then
      if (letter.money or 0) > 0 then return { kind = "money", index = i } end
      local slot = type(letter.items) == "table" and letter.items[1] or nil
      if slot then
        if (freeSlots or 0) > 0 then return { kind = "item", index = i, slot = slot } end
        blocked = true
      end
    end
  end
  return { stop = blocked and "bags" or "done" }
end

ns.QoLMailRules = QoLMailRules

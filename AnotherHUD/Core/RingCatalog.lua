local ADDON, ns = ...

-- The lists the radial menu's picker shows: every mount / toy / item with a use
-- / spell the player has, as rows { slot, name, icon, usable } sorted by name.
-- This file only knows which IDs exist; name, icon and usable come from
-- ns.RingSlot.info. Every client API is looked up at call time and nil-checked:
-- a missing one gives an empty list, never an error.
local RingCatalog = {}

local function api(name)
  return _G[name]
end

-- The table _G[group] when it has every named function, else nil.
local function group(name, ...)
  local t = api(name)
  if type(t) ~= "table" then return nil end
  for i = 1, select("#", ...) do
    if type(t[select(i, ...)]) ~= "function" then return nil end
  end
  return t
end

-- Checked in the client: C_MountJournal.GetMountIDs, GetMountInfoByID
-- (10th value shouldHideOnChar, 11th isCollected).
local function mountIDs()
  local mj = group("C_MountJournal", "GetMountIDs", "GetMountInfoByID")
  local ids = {}
  if not mj then return ids end
  for _, id in ipairs(mj.GetMountIDs() or {}) do
    local _, _, _, _, _, _, _, _, _, hide, collected = mj.GetMountInfoByID(id)
    if collected == true and hide ~= true then ids[#ids + 1] = id end
  end
  return ids
end

-- Checked in the client: C_ToyBox.GetNumToys, GetToyFromIndex (itemID),
-- PlayerHasToy. The toy box may only report the entries its filters show.
local function toyIDs()
  local tb = group("C_ToyBox", "GetNumToys", "GetToyFromIndex")
  local has = api("PlayerHasToy")
  local ids = {}
  if not tb or type(has) ~= "function" then return ids end
  for i = 1, tb.GetNumToys() or 0 do
    local id = tb.GetToyFromIndex(i)
    if type(id) == "number" and id > 0 and has(id) then ids[#ids + 1] = id end
  end
  return ids
end

-- Checked in the client: C_Container.GetContainerNumSlots,
-- GetContainerItemInfo (table with itemID), C_Item.GetItemSpell (a spell for
-- an item with a use). Bags 0 to 4.
local function itemIDs()
  local ct = group("C_Container", "GetContainerNumSlots", "GetContainerItemInfo")
  local ci = group("C_Item", "GetItemSpell")
  local ids, seen = {}, {}
  if not ct or not ci then return ids end
  for bag = 0, 4 do
    for slot = 1, ct.GetContainerNumSlots(bag) or 0 do
      local info = ct.GetContainerItemInfo(bag, slot)
      local id = type(info) == "table" and info.itemID
      if type(id) == "number" and not seen[id] then
        seen[id] = true
        if ci.GetItemSpell(id) ~= nil then ids[#ids + 1] = id end
      end
    end
  end
  return ids
end

-- Checked in the client: C_SpellBook.GetNumSpellBookSkillLines,
-- GetSpellBookSkillLineInfo (itemIndexOffset, numSpellBookItems),
-- GetSpellBookItemInfo(index, Enum.SpellBookSpellBank.Player) (itemType,
-- spellID, isPassive), Enum.SpellBookItemType.Spell.
local function spellIDs()
  local sb = group("C_SpellBook", "GetNumSpellBookSkillLines", "GetSpellBookSkillLineInfo", "GetSpellBookItemInfo")
  local en = api("Enum")
  local ids, seen = {}, {}
  if not sb or type(en) ~= "table" or type(en.SpellBookSpellBank) ~= "table"
    or type(en.SpellBookItemType) ~= "table" then return ids end
  local bank, spellType = en.SpellBookSpellBank.Player, en.SpellBookItemType.Spell
  for line = 1, sb.GetNumSpellBookSkillLines() or 0 do
    local li = sb.GetSpellBookSkillLineInfo(line)
    if type(li) == "table" then
      for i = 1, li.numSpellBookItems or 0 do
        local it = sb.GetSpellBookItemInfo((li.itemIndexOffset or 0) + i, bank)
        local id = type(it) == "table" and it.spellID
        if type(id) == "number" and it.itemType == spellType and it.isPassive ~= true
          and not seen[id] then
          seen[id] = true
          ids[#ids + 1] = id
        end
      end
    end
  end
  return ids
end

local SOURCES = {
  mounts = { kind = "mount", ids = mountIDs },
  toys = { kind = "toy", ids = toyIDs },
  items = { kind = "item", ids = itemIDs },
  spells = { kind = "spell", ids = spellIDs },
}

-- Rows for a tab ("mounts" | "toys" | "items" | "spells"), sorted by name
-- (case-insensitive, ties in ID order). An unknown tab gives {}.
function RingCatalog.list(tab)
  local src = SOURCES[tab]
  local rows = {}
  if not src then return rows end
  for n, id in ipairs(src.ids()) do
    local slot = { kind = src.kind, id = id }
    local info = ns.RingSlot.info(slot)
    if type(info.name) == "string" and info.name ~= "" then
      rows[#rows + 1] = { slot = slot, name = info.name, icon = info.icon, usable = info.usable, order = n }
    end
  end
  table.sort(rows, function(a, b)
    local x, y = string.lower(a.name), string.lower(b.name)
    if x ~= y then return x < y end
    return a.order < b.order
  end)
  for _, r in ipairs(rows) do r.order = nil end
  return rows
end

-- The rows whose name contains `text` (case-insensitive, plain), order kept.
-- Empty or nil text returns the list.
function RingCatalog.filter(list, text)
  if text == nil or text == "" then return list end
  local needle = string.lower(text)
  local out = {}
  for _, r in ipairs(list) do
    if string.find(string.lower(r.name), needle, 1, true) then out[#out + 1] = r end
  end
  return out
end

ns.RingCatalog = RingCatalog

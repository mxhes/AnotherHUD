local h = ...
local fakes = dofile("tests/fakes.lua")

local function load()
  local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/RingSlot.lua", "Core/RingCatalog.lua" })
  return ns.RingCatalog
end

local NIL = fakes.NIL
local unpack = table.unpack or unpack
-- Every client API this file reads, cleared; a test sets only what it needs.
local CLEAR = {
  C_MountJournal = NIL, C_ToyBox = NIL, C_Item = NIL, C_Container = NIL,
  C_Spell = NIL, C_SpellBook = NIL, PlayerHasToy = NIL, IsSpellKnown = NIL,
  Enum = NIL, issecretvalue = fakes.isSecret,
}

local function with(globals, fn)
  local all = {}
  for k, v in pairs(CLEAR) do all[k] = v end
  for k, v in pairs(globals) do all[k] = v end
  fakes.withGlobals(all, fn)
end

local function names(rows)
  local out = {}
  for i, r in ipairs(rows) do out[i] = r.name end
  return out
end

h.test("filter is case-insensitive and keeps order", function()
  local C = load()
  local list = { { name = "Zebra" }, { name = "apple" }, { name = "Grapple" }, { name = "Mango" } }
  h.eq(names(C.filter(list, "APP")), { "apple", "Grapple" })
  h.eq(names(C.filter(list, "")), { "Zebra", "apple", "Grapple", "Mango" })
  h.eq(names(C.filter(list, nil)), { "Zebra", "apple", "Grapple", "Mango" })
  h.eq(names(C.filter(list, "a.")), {})
end)

h.test("items: one row per item ID, only items with a use", function()
  local C = load()
  local bags = {
    [0] = { { itemID = 10 }, { itemID = 11 }, { itemID = 10 } },
    [1] = { { itemID = 12 } },
  }
  local itemNames = { [10] = "potion", [11] = "Junk", [12] = "Bandage" }
  with({
    C_Container = {
      GetContainerNumSlots = function(bag) return bags[bag] and #bags[bag] or 0 end,
      GetContainerItemInfo = function(bag, slot) return bags[bag][slot] end,
    },
    C_Item = {
      GetItemSpell = function(id) if id ~= 11 then return "Use", 500 + id end end,
      GetItemNameByID = function(id) return itemNames[id] end,
      GetItemIconByID = function(id) return 1000 + id end,
      GetItemCount = function(id) return id == 12 and 0 or 3 end,
    },
  }, function()
    local rows = C.list("items")
    h.eq(names(rows), { "Bandage", "potion" })
    h.eq(rows[2].slot, { kind = "item", id = 10 })
    h.eq(rows[2].icon, 1010)
    h.eq(rows[2].usable, true)
    h.eq(rows[1].usable, false)
  end)
end)

h.test("spells: passive spells left out", function()
  local C = load()
  local book = {
    { itemType = 1, spellID = 100, isPassive = false },
    { itemType = 1, spellID = 101, isPassive = true },
    { itemType = 2, spellID = 102, isPassive = false },
    { itemType = 1, spellID = 100, isPassive = false },
    { itemType = 1, spellID = 103, isPassive = false },
  }
  local spellNames = { [100] = "Bolt", [103] = "arc" }
  with({
    Enum = { SpellBookSpellBank = { Player = 0 }, SpellBookItemType = { Spell = 1 } },
    C_SpellBook = {
      GetNumSpellBookSkillLines = function() return 2 end,
      GetSpellBookSkillLineInfo = function(i)
        if i == 1 then return { itemIndexOffset = 0, numSpellBookItems = 3 } end
        return { itemIndexOffset = 3, numSpellBookItems = 2 }
      end,
      GetSpellBookItemInfo = function(index, bank)
        if bank ~= 0 then return nil end
        return book[index]
      end,
      IsSpellKnown = function() return true end,
    },
    C_Spell = { GetSpellInfo = function(id) return { name = spellNames[id], iconID = id } end },
  }, function()
    local rows = C.list("spells")
    h.eq(names(rows), { "arc", "Bolt" })
    h.eq(rows[2].slot, { kind = "spell", id = 100 })
    h.eq(rows[2].usable, true)
  end)
end)

h.test("mounts: collected and not hidden, unusable ones kept", function()
  local C = load()
  local data = {
    [1] = { "Horse", 900, 111, false, true, 0, false, false, nil, false, true },
    [2] = { "Locked", 901, 112, false, false, 0, false, false, nil, false, true },
    [3] = { "Hidden", 902, 113, false, true, 0, false, false, nil, true, true },
    [4] = { "Missing", 903, 114, false, true, 0, false, false, nil, false, false },
  }
  with({ C_MountJournal = {
    GetMountIDs = function() return { 1, 2, 3, 4 } end,
    GetMountInfoByID = function(id) if data[id] then return unpack(data[id]) end end,
  } }, function()
    local rows = C.list("mounts")
    h.eq(names(rows), { "Horse", "Locked" })
    h.eq(rows[1].usable, true)
    h.eq(rows[2].usable, false)
    h.eq(rows[1].slot, { kind = "mount", id = 1 })
  end)
end)

h.test("toys: owned ones, sorted", function()
  local C = load()
  local toys = { 30, 31, 32 }
  local info = { [30] = "Yo-yo", [31] = "ball", [32] = "Kite" }
  with({
    PlayerHasToy = function(id) return id ~= 32 end,
    C_ToyBox = {
      GetNumToys = function() return 3 end,
      GetToyFromIndex = function(i) return toys[i] end,
      GetToyInfo = function(id) return id, info[id], 7 end,
      IsToyUsable = function() return true end,
    },
  }, function()
    local rows = C.list("toys")
    h.eq(names(rows), { "ball", "Yo-yo" })
    h.eq(rows[1].slot, { kind = "toy", id = 31 })
  end)
end)

h.test("a missing API gives an empty list", function()
  local C = load()
  with({}, function()
    h.eq(C.list("mounts"), {})
    h.eq(C.list("toys"), {})
    h.eq(C.list("items"), {})
    h.eq(C.list("spells"), {})
    h.eq(C.list("bogus"), {})
  end)
end)

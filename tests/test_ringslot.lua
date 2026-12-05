local h = ...
local fakes = dofile("tests/fakes.lua")

local function load()
  local ns = h.load({ "Core/Util.lua", "Core/Theme.lua", "Core/RingSlot.lua" })
  return ns.RingSlot, ns
end

local NIL = fakes.NIL
-- Every client API this file reads, cleared; a test sets only what it needs.
local CLEAR = {
  C_MountJournal = NIL, C_ToyBox = NIL, C_Item = NIL, C_Container = NIL,
  C_Spell = NIL, C_SpellBook = NIL, GetCursorInfo = NIL, PlayerHasToy = NIL,
  IsSpellKnown = NIL, issecretvalue = fakes.isSecret,
}

local function with(globals, fn)
  local all = {}
  for k, v in pairs(CLEAR) do all[k] = v end
  for k, v in pairs(globals) do all[k] = v end
  fakes.withGlobals(all, fn)
end

local function mounts()
  return { GetMountInfoByID = function(id)
    if id == 7 then return "Horse", 900, 111, false, true, 0, false, false, nil, false, true end
    if id == 8 then return "Locked", 901, 112, false, false, 0, false, false, nil, false, true end
    return nil
  end }
end

h.test("each kind maps to its secure attributes", function()
  local R = load()
  h.eq(R.attributes({ kind = "spell", id = 5 }), { type = "spell", spell = 5 })
  h.eq(R.attributes({ kind = "item", id = 6 }), { type = "item", item = "item:6" })
  h.eq(R.attributes({ kind = "toy", id = 7 }), { type = "toy", toy = 7 })
  -- casting the mount's spell did nothing in the client (2026-11-29): the
  -- journal summons it, without needing the journal's data first
  local summon = { type = "macro", macrotext = "/run C_MountJournal.SummonByID(7)" }
  with({ C_MountJournal = mounts() }, function()
    h.eq(R.attributes({ kind = "mount", id = 7 }), summon)
  end)
  h.eq(R.attributes({ kind = "mount", id = 7 }), summon)
  h.eq(R.attributes({ kind = "bogus", id = 1 }), {})
  h.eq(R.attributes(nil), {})
end)

h.test("cursor item that is a toy becomes a toy slot", function()
  local R = load()
  with({ GetCursorInfo = function() return "item", 33 end, PlayerHasToy = function(id) return id == 33 end }, function()
    h.eq(R.fromCursor(), { kind = "toy", id = 33 })
  end)
  with({ GetCursorInfo = function() return "item", 34 end, PlayerHasToy = function() return false end }, function()
    h.eq(R.fromCursor(), { kind = "item", id = 34 })
  end)
  with({ GetCursorInfo = function() return "item", 34 end }, function()
    h.eq(R.fromCursor(), { kind = "item", id = 34 })
  end)
  with({ GetCursorInfo = function() return "spell", 0, "spell", 4242 end }, function()
    h.eq(R.fromCursor(), { kind = "spell", id = 4242 })
  end)
  with({ GetCursorInfo = function() return "mount", 7, 3 end }, function()
    h.eq(R.fromCursor(), { kind = "mount", id = 7 })
  end)
end)

h.test("an unknown cursor type gives nil", function()
  local R = load()
  with({ GetCursorInfo = function() return "money", 100 end }, function() h.eq(R.fromCursor(), nil) end)
  with({ GetCursorInfo = function() return nil end }, function() h.eq(R.fromCursor(), nil) end)
  with({ GetCursorInfo = function() return "item", nil end }, function() h.eq(R.fromCursor(), nil) end)
  h.eq(R.fromCursor(), nil)
end)

h.test("a toy not owned, an item not in the bags, an unknown mount or spell are unusable, without errors", function()
  local R = load()
  with({
    PlayerHasToy = function() return false end,
    C_ToyBox = { IsToyUsable = function() return true end, GetToyInfo = function() return 1, "Toy", 55 end },
    C_Item = { GetItemCount = function() return 0 end, GetItemNameByID = function() return "Potion" end,
      GetItemIconByID = function() return 66 end },
    C_MountJournal = mounts(),
    C_Spell = { GetSpellInfo = function() return nil end },
    C_SpellBook = { IsSpellKnown = function() return false end },
  }, function()
    h.eq(R.info({ kind = "toy", id = 1 }).usable, false)
    local item = R.info({ kind = "item", id = 2 })
    h.eq(item.usable, false)
    h.eq(item.count, 0)
    h.eq(item.name, "Potion")
    h.eq(item.icon, 66)
    h.eq(R.info({ kind = "mount", id = 99 }).usable, false)
    h.eq(R.info({ kind = "mount", id = 8 }).usable, false)
    local spell = R.info({ kind = "spell", id = 3 })
    h.eq(spell.usable, false)
    h.eq(spell.icon, 134400)
  end)
end)

h.test("owned things are usable and carry name and icon", function()
  local R = load()
  with({
    PlayerHasToy = function() return true end,
    C_ToyBox = { IsToyUsable = function() return true end, GetToyInfo = function() return 1, "Toy", 55 end },
    C_Item = { GetItemCount = function() return 3 end, GetItemNameByID = function() return "Potion" end,
      GetItemIconByID = function() return 66 end,
      GetItemCooldown = function() return 10, 30, 1 end },
    C_MountJournal = mounts(),
    C_Spell = { GetSpellInfo = function() return { name = "Bolt", iconID = 77 } end,
      GetSpellCooldown = function() return { startTime = 5, duration = 8 } end },
    C_SpellBook = { IsSpellKnown = function() return true end },
  }, function()
    local toy = R.info({ kind = "toy", id = 1 })
    h.eq(toy.usable, true); h.eq(toy.name, "Toy"); h.eq(toy.icon, 55)
    h.eq(toy.cdStart, 10); h.eq(toy.cdDuration, 30)
    local item = R.info({ kind = "item", id = 2 })
    h.eq(item.usable, true); h.eq(item.count, 3); h.eq(item.cdStart, 10)
    local mount = R.info({ kind = "mount", id = 7 })
    h.eq(mount.usable, true); h.eq(mount.name, "Horse"); h.eq(mount.icon, 111)
    local spell = R.info({ kind = "spell", id = 3 })
    h.eq(spell.usable, true); h.eq(spell.name, "Bolt"); h.eq(spell.icon, 77)
    h.eq(spell.cdStart, 5); h.eq(spell.cdDuration, 8)
  end)
end)

h.test("secret counts and cooldowns are passed on without arithmetic", function()
  local R = load()
  local count, start, dur = fakes.secret("c"), fakes.secret("s"), fakes.secret("d")
  with({
    C_Item = { GetItemCount = function() return count end, GetItemCooldown = function() return start, dur, 1 end,
      GetItemNameByID = function() return "X" end, GetItemIconByID = function() return 1 end },
  }, function()
    local info = R.info({ kind = "item", id = 2 })
    h.eq(type(info.usable), "boolean")
    h.eq(info.count == count, true)
    h.eq(info.cdStart == start, true)
    h.eq(info.cdDuration == dur, true)
  end)
end)

h.test("a missing API leaves the slot unusable with the question mark icon", function()
  local R, ns = load()
  for _, kind in ipairs({ "spell", "item", "toy", "mount" }) do
    local info = R.info({ kind = kind, id = 1 })
    h.eq(info.usable, false, kind)
    h.eq(info.icon, ns.Theme.textures.unknownIcon, kind)
    h.eq(info.icon, 134400, kind)
  end
  h.eq(R.info(nil).usable, false)
  R.pickup({ kind = "spell", id = 1 })
  R.pickup({ kind = "mount", id = 1 })
  R.pickup(nil)
end)

h.test("pickup puts the thing on the cursor", function()
  local R = load()
  local got = {}
  with({
    C_Spell = { PickupSpell = function(id) got[#got + 1] = "spell" .. id end },
    C_Item = { PickupItem = function(id) got[#got + 1] = "item" .. id end },
    C_ToyBox = { PickupToyBoxItem = function(id) got[#got + 1] = "toy" .. id end },
    C_MountJournal = { Pickup = function(id) got[#got + 1] = "mount" .. id end },
  }, function()
    R.pickup({ kind = "spell", id = 1 })
    R.pickup({ kind = "item", id = 2 })
    R.pickup({ kind = "toy", id = 3 })
    R.pickup({ kind = "mount", id = 4 })
  end)
  h.eq(got, { "spell1", "item2", "toy3", "mount4" })
end)

local ADDON, ns = ...

-- Reactive spells: on Forever the game never signals a proc, so the gold
-- pulse shows on these spells while they are usable and off cooldown
-- (Skin/Procs.lua). Pure: no WoW globals.
--
-- TO ADD A SPELL: add one line `{ id = <spell id>, name = "<English name>" }`
-- under the class (the class token as UnitClass returns it, e.g. "DRUID";
-- a new class is a new key). Any rank's id works: buttons match by the
-- spell's name, so every rank glows. `name` is only for reading the list
-- (and the tests); the game's own name is looked up from the id.
local Reactive = {}

Reactive.SPELLS = {
  WARRIOR = {
    { id = 7384, name = "Overpower" },       -- after the target dodges
    { id = 6572, name = "Revenge" },         -- after a block, dodge or parry
    { id = 5308, name = "Execute" },         -- target below 20% health
  },
  ROGUE = {
    { id = 14251, name = "Riposte" },        -- after a parry
  },
  HUNTER = {
    { id = 19306, name = "Counterattack" },  -- after a parry
    { id = 1495, name = "Mongoose Bite" },   -- after the target dodges
  },
  PALADIN = {
    { id = 24275, name = "Hammer of Wrath" }, -- target below 20% health
  },
}

-- The spell ids of a class token; {} for a class without reactive spells.
function Reactive.idsFor(classToken)
  local out = {}
  for i, entry in ipairs(Reactive.SPELLS[classToken or ""] or {}) do out[i] = entry.id end
  return out
end

-- Whether a reactive spell glows: true when usable and not on cooldown,
-- false when not usable or on cooldown, nil when usability is unknown
-- (a secret value: the glow keeps its last state). An unknown cooldown
-- (nil) counts as off cooldown.
function Reactive.isUp(usable, onCooldown)
  if usable == nil then return nil end
  return usable == true and onCooldown ~= true
end

-- Buff procs (Plan 7): while the buff is up on the player, its listed
-- spells glow (the spells worth spending it on, the player's choice).
--
-- TO ADD A BUFF: one entry `{ buff = <buff id>, name = "<buff name>",
-- spells = { { id = <spell id>, name = "<English name>" }, ... } }` under
-- the class. The buff id is the aura on the player (not the talent); spell
-- ids are any rank (buttons match by name).
Reactive.BUFFS = {
  DRUID = {
    { buff = 16870, name = "Clearcasting", spells = { -- Omen of Clarity
      { id = 5185, name = "Healing Touch" }, { id = 8936, name = "Regrowth" },
      { id = 2912, name = "Starfire" }, { id = 5221, name = "Shred" } } },
  },
  MAGE = {
    { buff = 12536, name = "Clearcasting", spells = { -- Arcane Concentration
      { id = 5143, name = "Arcane Missiles" }, { id = 133, name = "Fireball" },
      { id = 116, name = "Frostbolt" }, { id = 11366, name = "Pyroblast" } } },
  },
  SHAMAN = {
    { buff = 16246, name = "Clearcasting", spells = { -- Elemental Focus
      { id = 403, name = "Lightning Bolt" }, { id = 421, name = "Chain Lightning" } } },
  },
  WARLOCK = {
    { buff = 17941, name = "Shadow Trance", spells = { -- Nightfall
      { id = 686, name = "Shadow Bolt" } } },
  },
}

-- The buffs of a class token: { { buff = id, spells = { id, ... } }, ... };
-- {} for a class without buff procs.
function Reactive.buffsFor(classToken)
  local out = {}
  for i, entry in ipairs(Reactive.BUFFS[classToken or ""] or {}) do
    local ids = {}
    for j, s in ipairs(entry.spells) do ids[j] = s.id end
    out[i] = { buff = entry.buff, spells = ids }
  end
  return out
end

-- Whether a buff is up from the aura lookup: true for an aura (a table),
-- false for none, nil when the result is a secret (keep the last state).
function Reactive.buffUp(aura, isSecret)
  if isSecret then return nil end
  return type(aura) == "table"
end

ns.Reactive = Reactive

local ADDON, ns = ...

-- What one radial menu slot does and shows. A slot is { kind, id } with kind
-- "mount" | "toy" | "item" | "spell". Every client API is looked up at call
-- time and nil-checked: a missing one makes the slot unusable (question mark
-- icon), never an error. Counts and cooldowns from the client may be secret:
-- they are passed on as they are, never used in arithmetic.
local RingSlot = {}

local Util = ns.Util

-- Looks up _G[name] now (never at file load), nil when absent.
local function api(name)
  return _G[name]
end

local function unknownIcon()
  return ns.Theme.textures.unknownIcon
end

-- The mount journal's data for a mount ID, or nil.
-- Checked in the client: C_MountJournal.GetMountInfoByID returns
-- name, spellID, icon, isActive, isUsable, sourceType, isFavorite,
-- isFactionSpecific, faction, shouldHideOnChar, isCollected.
local function mountInfo(id)
  local mj = api("C_MountJournal")
  if type(mj) ~= "table" or type(mj.GetMountInfoByID) ~= "function" then return nil end
  local name, spellID, icon, _, isUsable, _, _, _, _, _, isCollected = mj.GetMountInfoByID(id)
  if name == nil then return nil end
  return { name = name, spellID = spellID, icon = icon, usable = isCollected == true and isUsable == true }
end

-- Checked in the client: C_SpellBook.IsSpellKnown (or the global
-- IsSpellKnown without C_SpellBook).
local function spellKnown(id)
  local sb = api("C_SpellBook")
  if type(sb) == "table" and type(sb.IsSpellKnown) == "function" then
    return sb.IsSpellKnown(id) == true
  end
  local f = api("IsSpellKnown")
  if type(f) == "function" then return f(id) == true end
  return false
end

-- The secure button attributes that use the slot ({} = does nothing).
-- Spells, items and toys worked in the client (2026-11-29). Casting a
-- mount's spell did nothing there, so a mount is summoned through the mount
-- journal by a macro line.
-- Checked in the client: the macrotext "/run
-- C_MountJournal.SummonByID(id)" summons the mount on Forever.
function RingSlot.attributes(slot)
  if type(slot) ~= "table" or type(slot.id) ~= "number" then return {} end
  if slot.kind == "spell" then return { type = "spell", spell = slot.id } end
  if slot.kind == "item" then return { type = "item", item = "item:" .. slot.id } end
  if slot.kind == "toy" then return { type = "toy", toy = slot.id } end
  if slot.kind == "mount" then
    return { type = "macro", macrotext = ("/run C_MountJournal.SummonByID(%d)"):format(slot.id) }
  end
  return {}
end

-- The slot for what the cursor carries, or nil.
-- Checked in the client: GetCursorInfo returns ("item", itemID),
-- ("spell", _, _, spellID), ("mount", mountID); PlayerHasToy.
function RingSlot.fromCursor()
  local get = api("GetCursorInfo")
  if type(get) ~= "function" then return nil end
  local kind, a, _, d = get()
  if kind == "item" and type(a) == "number" then
    local has = api("PlayerHasToy")
    if type(has) == "function" and has(a) then return { kind = "toy", id = a } end
    return { kind = "item", id = a }
  elseif kind == "spell" and type(d) == "number" then
    return { kind = "spell", id = d }
  elseif kind == "mount" and type(a) == "number" then
    return { kind = "mount", id = a }
  end
  return nil
end

-- Puts the slot's thing on the cursor.
-- Checked in the client: C_Spell.PickupSpell, C_Item.PickupItem,
-- C_ToyBox.PickupToyBoxItem, C_MountJournal.Pickup (it may want the journal
-- index, not the mount ID).
function RingSlot.pickup(slot)
  if type(slot) ~= "table" then return end
  local group, fn
  if slot.kind == "spell" then group, fn = "C_Spell", "PickupSpell"
  elseif slot.kind == "item" then group, fn = "C_Item", "PickupItem"
  elseif slot.kind == "toy" then group, fn = "C_ToyBox", "PickupToyBoxItem"
  elseif slot.kind == "mount" then group, fn = "C_MountJournal", "Pickup"
  else return end
  local t = api(group)
  if type(t) == "table" and type(t[fn]) == "function" then t[fn](slot.id) end
end

-- Item cooldown: start, duration (possibly secret, passed on).
-- Checked in the client: C_Item.GetItemCooldown, else
-- C_Container.GetItemCooldown.
local function itemCooldown(id)
  for _, group in ipairs({ "C_Item", "C_Container" }) do
    local t = api(group)
    if type(t) == "table" and type(t.GetItemCooldown) == "function" then
      local start, duration = t.GetItemCooldown(id)
      return start, duration
    end
  end
  return nil, nil
end

-- Checked in the client: C_Spell.GetSpellCooldown returns a table with
-- startTime and duration.
local function spellCooldown(id)
  local cs = api("C_Spell")
  if type(cs) == "table" and type(cs.GetSpellCooldown) == "function" then
    local cd = cs.GetSpellCooldown(id)
    if type(cd) == "table" then return cd.startTime, cd.duration end
  end
  return nil, nil
end

-- Checked in the client: C_Spell.GetSpellInfo returns a table with
-- name and iconID.
local function spellNameIcon(id)
  local cs = api("C_Spell")
  if type(cs) == "table" and type(cs.GetSpellInfo) == "function" then
    local sp = cs.GetSpellInfo(id)
    if type(sp) == "table" then return sp.name, sp.iconID end
  end
  return nil, nil
end

local function itemSlotInfo(id, info)
  local ci = api("C_Item")
  -- Checked in the client: C_Item.GetItemNameByID, GetItemIconByID.
  if type(ci) == "table" then
    if type(ci.GetItemNameByID) == "function" then info.name = ci.GetItemNameByID(id) end
    if type(ci.GetItemIconByID) == "function" then info.icon = ci.GetItemIconByID(id) end
  end
  -- Checked in the client: C_Item.GetItemCount; the count may be secret
  -- on Forever (then the item counts as usable, the count is still passed on).
  if type(ci) == "table" and type(ci.GetItemCount) == "function" then
    local count = ci.GetItemCount(id)
    info.count = count
    if Util.isSecret(count) then
      info.usable = true
    else
      info.usable = type(count) == "number" and count > 0
    end
  end
  info.cdStart, info.cdDuration = itemCooldown(id)
end

local function toySlotInfo(id, info)
  -- Checked in the client: C_ToyBox.GetToyInfo -> itemID, name, icon;
  -- C_ToyBox.IsToyUsable.
  local tb = api("C_ToyBox")
  if type(tb) == "table" and type(tb.GetToyInfo) == "function" then
    local _, name, icon = tb.GetToyInfo(id)
    info.name, info.icon = name, icon
  end
  local has = api("PlayerHasToy")
  if type(has) == "function" and has(id) then
    info.usable = true
    if type(tb) == "table" and type(tb.IsToyUsable) == "function" then
      info.usable = tb.IsToyUsable(id) == true
    end
  end
  info.cdStart, info.cdDuration = itemCooldown(id)
end

local function mountSlotInfo(id, info)
  local m = mountInfo(id)
  if not m then return end
  info.name, info.icon, info.usable = m.name, m.icon, m.usable
  if type(m.spellID) == "number" then info.cdStart, info.cdDuration = spellCooldown(m.spellID) end
end

local function spellSlotInfo(id, info)
  info.name, info.icon = spellNameIcon(id)
  info.usable = spellKnown(id)
  info.cdStart, info.cdDuration = spellCooldown(id)
end

-- { icon, name, usable, count, cdStart, cdDuration } for a slot. `usable` is
-- always a plain boolean; `icon` falls back to the question mark.
function RingSlot.info(slot)
  local info = { usable = false }
  if type(slot) == "table" and type(slot.id) == "number" then
    if slot.kind == "item" then itemSlotInfo(slot.id, info)
    elseif slot.kind == "toy" then toySlotInfo(slot.id, info)
    elseif slot.kind == "mount" then mountSlotInfo(slot.id, info)
    elseif slot.kind == "spell" then spellSlotInfo(slot.id, info) end
  end
  if info.icon == nil then info.icon = unknownIcon() end
  info.usable = info.usable == true
  return info
end

ns.RingSlot = RingSlot

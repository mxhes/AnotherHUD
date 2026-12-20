local ADDON, ns = ...

-- Saved radial menu rings, per character:
--   ns.db.rings[charKey] = { list = { ring, ... } }
--   ring = { uid, name, key, button = false, slots = {} }
-- `uid` is stable within one character's list. Reads ns.db (set by Core.init);
-- client calls (UnitFullName, UnitName) only inside functions.
local RingStore = {}

local callbacks = {}

local function report(err)
  if geterrorhandler then geterrorhandler()(err) end
end

-- Every listener runs, even when one before it throws (its error goes to
-- the error handler).
local function fire()
  for _, fn in ipairs(callbacks) do
    local ok, err = pcall(fn)
    if not ok then report(err) end
  end
end

local function known(s)
  return type(s) == "string" and s ~= "" and s ~= "Unknown" and s ~= rawget(_G, "UNKNOWNOBJECT")
end

-- The character's name parts: UnitFullName("player") (forename and
-- surname on Forever), else UnitName("player") alone. Forever has no realms
-- (the player, 2026-11-29: GetRealmName() and GetNormalizedRealmName() give
-- nothing, "Wren Bashford" is the full character name).
-- Checked in the client: UnitFullName gives ("Wren", "Bashford") or
-- ("Wren Bashford"); both make the key "Wren Bashford".
local function nameParts()
  local fullName = rawget(_G, "UnitFullName")
  local first, second
  if fullName then first, second = fullName("player") end
  if not known(first) then first, second = UnitName("player"), nil end
  if not known(first) then return nil end
  if not known(second) or first:find(second, 1, true) then second = nil end
  return first, second
end

-- The full character name ("Wren Bashford"), or nil while the client
-- doesn't know the name yet.
-- Checked in the client: the name is known at ADDON_LOADED (else nil
-- or "Unknown" until PLAYER_LOGIN; ActionBars/Rings.lua reads the store again then).
function RingStore.charKey()
  local first, second = nameParts()
  if not first then return nil end
  if second then return first .. " " .. second end
  return first
end

-- Keys this character's rings were saved under while the store used realms
-- ("Wren-Bashford", or "Wren" alone).
local function oldKeys()
  local first, second = nameParts()
  if not first then return {} end
  local name = UnitName("player")
  if not known(name) then name = first end
  local keys = {}
  if second then keys[#keys + 1] = name .. "-" .. second end
  if name ~= RingStore.charKey() then keys[#keys + 1] = name end
  return keys
end

-- This character's saved table; created on first use (rings saved under an
-- old key move over). Without a name yet: an empty table that is not saved
-- (nothing lands under a wrong key).
function RingStore.mine()
  local all = ns.db.rings
  local key = RingStore.charKey()
  if not key then return { list = {} } end
  if type(all[key]) ~= "table" then
    for _, old in ipairs(oldKeys()) do
      if type(all[old]) == "table" then
        all[key], all[old] = all[old], nil
        break
      end
    end
  end
  if type(all[key]) ~= "table" then all[key] = { list = {} } end
  if type(all[key].list) ~= "table" then all[key].list = {} end
  return all[key]
end

function RingStore.get(uid)
  for _, ring in ipairs(RingStore.mine().list) do
    if ring.uid == uid then return ring end
  end
  return nil
end

function RingStore.new(name)
  local list = RingStore.mine().list
  local uid = 0
  for _, ring in ipairs(list) do
    -- (a ring copied in from AnotherBars may lack its uid)
    if type(ring.uid) == "number" and ring.uid > uid then uid = ring.uid end
  end
  local ring = { uid = uid + 1, name = name, key = nil, button = false, slots = {} }
  list[#list + 1] = ring
  fire()
  return ring
end

function RingStore.delete(uid)
  local list = RingStore.mine().list
  for i, ring in ipairs(list) do
    if ring.uid == uid then
      table.remove(list, i)
      break
    end
  end
  fire()
end

function RingStore.rename(uid, name)
  local ring = RingStore.get(uid)
  if ring then ring.name = name end
  fire()
end

-- Binds `key` to a ring (nil clears it). Returns true, or false and the ring
-- of this character that already has the key.
function RingStore.setKey(uid, key)
  local ring = RingStore.get(uid)
  if not ring then return false end
  local other = RingStore.takenBy(key, uid)
  if other then return false, other end
  ring.key = key
  fire()
  return true
end

-- The ring of this character other than `uid` that has `key`, or nil.
function RingStore.takenBy(key, uid)
  if key == nil then return nil end
  for _, other in ipairs(RingStore.mine().list) do
    if other.uid ~= uid and other.key == key then return other end
  end
  return nil
end

-- The other characters that have rings, sorted.
function RingStore.others()
  local me = RingStore.charKey()
  local out = {}
  for key, saved in pairs(ns.db.rings) do
    if key ~= me and type(saved) == "table" and type(saved.list) == "table" and #saved.list > 0 then
      out[#out + 1] = key
    end
  end
  table.sort(out)
  return out
end

-- Replaces this character's rings with a deep copy of another's. The keys
-- are dropped: the binding belongs to the character.
function RingStore.copyFrom(charKey)
  local source = ns.db.rings[charKey]
  local list = {}
  if type(source) == "table" and type(source.list) == "table" then
    list = ns.Util.copy(source.list)
    for _, ring in ipairs(list) do ring.key = nil end
  end
  RingStore.mine().list = list
  fire()
end

-- For edits made on a ring's own tables (slots, the button flag): tells
-- every onChange listener that ring `uid` changed.
function RingStore.changed(uid)
  fire()
end

-- fn() runs after every change.
function RingStore.onChange(fn)
  callbacks[#callbacks + 1] = fn
end

ns.RingStore = RingStore

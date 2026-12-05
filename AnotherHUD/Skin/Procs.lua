local ADDON, ns = ...

-- Which skinned buttons show the proc glow. On Forever the game never
-- signals a proc (checked in the client), so the main source is
-- our list of reactive spells (Core/Reactive.lua): a button whose spell (or
-- macro spell) has a listed spell's name glows while usable and off
-- cooldown. Buff procs (Reactive.BUFFS, Plan 7) are the second: a button
-- whose spell a proc buff lists glows while that buff is up on the player.
-- The game's proc events (SPELL_ACTIVATION_OVERLAY_GLOW_SHOW / _HIDE) and
-- Blizzard's alert hooks (Skin/Button.lua) stay as a third: a button glows
-- when any of them says so. Client values pass Util.plain first (a secret
-- changes nothing).
ns.Skin = ns.Skin or {}
local Procs = {}

local active = {} -- [spellID] = true while the game's proc event says so
local reactiveUp = setmetatable({}, { __mode = "k" }) -- [button] = last known state
local buffActive = {} -- [buff id] = last known state (Reactive.buffUp)
local buffIds = {} -- the player's proc buff ids
local frame

Procs.names = {} -- [spell name] = true: the player's reactive spells
Procs.buffNames = {} -- [spell name] = { buff id, ... }: spells a proc buff lists

-- Checked in the client: GetActionInfo returns "macro", spellID,
-- "spell" for a macro that shows a spell; GetMacroSpell for older macros.
function Procs.spellOf(b)
  local slot = b.action
  local info = rawget(_G, "GetActionInfo")
  if type(slot) ~= "number" or type(info) ~= "function" then return nil end
  local kind, id, sub = info(slot)
  kind, id, sub = ns.Util.plain(kind), ns.Util.plain(id), ns.Util.plain(sub)
  if kind == "spell" then return id end
  if kind == "macro" then
    if sub == "spell" then return id end
    local macroSpell = rawget(_G, "GetMacroSpell")
    if type(macroSpell) == "function" and id ~= nil then return ns.Util.plain(macroSpell(id)) end
  end
  return nil
end

-- A spell's name. Checked in the client: C_Spell.GetSpellName,
-- else GetSpellInfo.
local function nameOf(id)
  if id == nil then return nil end
  local api = rawget(_G, "C_Spell")
  if type(api) == "table" and type(api.GetSpellName) == "function" then
    return ns.Util.plainString(api.GetSpellName(id))
  end
  local info = rawget(_G, "GetSpellInfo")
  if type(info) == "function" then return ns.Util.plainString((info(id))) end
  return nil
end

-- Whether the spell is on cooldown: a boolean field only (no math on
-- cooldown numbers); nil when unknown.
-- Checked in the client: C_Spell.GetSpellCooldown(id).isActive.
local function onCooldown(id)
  local api = rawget(_G, "C_Spell")
  if type(api) ~= "table" or type(api.GetSpellCooldown) ~= "function" then return nil end
  local info = api.GetSpellCooldown(id)
  if type(info) ~= "table" then return nil end
  -- The global cooldown alone is not a cooldown: the glow stays through it.
  -- Checked in the client: the isOnGCD field.
  if ns.Util.plain(info.isOnGCD) == true then return false end
  local v = ns.Util.plain(info.isActive)
  if type(v) == "boolean" then return v end
  return nil
end

-- The player's reactive spell names and buff proc spells (Core/Reactive.lua
-- by class).
local function buildNames()
  Procs.names, Procs.buffNames, buffIds = {}, {}, {}
  local unitClass = rawget(_G, "UnitClass")
  local token = nil
  if type(unitClass) == "function" then token = ns.Util.plainString(select(2, unitClass("player"))) end
  for _, id in ipairs(ns.Reactive.idsFor(token)) do
    local name = nameOf(id)
    if name then Procs.names[name] = true end
  end
  for _, entry in ipairs(ns.Reactive.buffsFor(token)) do
    buffIds[#buffIds + 1] = entry.buff
    for _, id in ipairs(entry.spells) do
      local name = nameOf(id)
      if name then
        Procs.buffNames[name] = Procs.buffNames[name] or {}
        table.insert(Procs.buffNames[name], entry.buff)
      end
    end
  end
end

-- Re-reads each proc buff of the player; a secret result keeps the last
-- state. Returns true when a buff's state changed.
-- Checked in the client: C_UnitAuras.GetPlayerAuraBySpellID(id)
-- returns the aura table while the buff is up, nil otherwise.
local function readBuffs()
  local api = rawget(_G, "C_UnitAuras")
  local get = type(api) == "table" and api.GetPlayerAuraBySpellID
  local changed = false
  for _, id in ipairs(buffIds) do
    local up = false
    if type(get) == "function" then
      local ok, aura = pcall(get, id)
      if ok then up = ns.Reactive.buffUp(aura, ns.Util.isSecret(aura)) end
    end
    if up ~= nil and buffActive[id] ~= up then
      buffActive[id] = up
      changed = true
    end
  end
  return changed
end

-- Whether a buff of the button's spell is up and the spell is not plainly
-- unusable (an unknown usable value still glows).
local function byBuff(b)
  local buffs = Procs.buffNames[nameOf(Procs.spellOf(b)) or ""]
  if not buffs then return false end
  local up = false
  for _, id in ipairs(buffs) do
    if buffActive[id] == true then up = true end
  end
  if not up then return false end
  local isUsable = rawget(_G, "IsUsableAction")
  if type(isUsable) ~= "function" then return true end
  return ns.Util.plain((isUsable(b.action))) ~= false
end

function Procs.isReactive(b)
  local name = nameOf(Procs.spellOf(b))
  return name ~= nil and Procs.names[name] == true
end

local function reactive(b, id)
  if not Procs.isReactive(b) then
    reactiveUp[b] = nil
    return false
  end
  local isUsable = rawget(_G, "IsUsableAction")
  local usable = nil
  if type(isUsable) == "function" then usable = ns.Util.plain((isUsable(b.action))) end
  local up = ns.Reactive.isUp(usable, onCooldown(id))
  if up ~= nil then reactiveUp[b] = up end
  return reactiveUp[b] == true
end

local function update(b)
  local id = Procs.spellOf(b)
  local byEvent = id ~= nil and active[id] == true
  local byUse = reactive(b, id)
  ns.Skin.Button.setProc(b, byEvent or byUse or byBuff(b))
end

function Procs.updateAll()
  ns.Skin.Button.each(update)
end

-- Procs already up (after /reload): asks the client for every button's spell.
-- Checked in the client: IsSpellOverlayed or
-- C_SpellActivationOverlay.IsSpellOverlayed.
local function seed()
  local api = rawget(_G, "C_SpellActivationOverlay")
  local is = (type(api) == "table" and api.IsSpellOverlayed) or rawget(_G, "IsSpellOverlayed")
  if type(is) ~= "function" then return end
  ns.Skin.Button.each(function(b)
    local id = Procs.spellOf(b)
    if id ~= nil and ns.Util.plain(is(id)) == true then active[id] = true end
  end)
end

local EVENTS = { "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE",
  "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR", "PLAYER_ENTERING_WORLD",
  "ACTIONBAR_UPDATE_USABLE", "SPELL_UPDATE_USABLE", "ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN",
  "PLAYER_TARGET_CHANGED", "UPDATE_SHAPESHIFT_FORM" }

local function onEvent(_, event, spellID)
  if event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or event == "SPELL_ACTIVATION_OVERLAY_GLOW_HIDE" then
    local id = ns.Util.plain(spellID)
    if id == nil then return end
    active[id] = event == "SPELL_ACTIVATION_OVERLAY_GLOW_SHOW" or nil
  elseif event == "PLAYER_ENTERING_WORLD" then
    buildNames()
    seed()
    readBuffs()
  elseif event == "UNIT_AURA" then
    -- Fires often: the buttons are re-checked only when a proc buff changed.
    if not readBuffs() then return end
  end
  Procs.updateAll()
end

function Procs.start()
  if not frame then
    frame = CreateFrame("Frame")
    for _, ev in ipairs(EVENTS) do pcall(frame.RegisterEvent, frame, ev) end
    -- Execute / Hammer of Wrath turn usable on the target's health.
    pcall(frame.RegisterUnitEvent, frame, "UNIT_HEALTH", "target")
    -- Proc buffs come and go on the player's auras.
    pcall(frame.RegisterUnitEvent, frame, "UNIT_AURA", "player")
    frame:SetScript("OnEvent", onEvent)
  end
  buildNames()
  seed()
  readBuffs()
  Procs.updateAll()
end

ns.Skin.Procs = Procs

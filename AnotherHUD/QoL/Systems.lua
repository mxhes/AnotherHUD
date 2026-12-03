local ADDON, ns = ...

-- Quality of life, group A: Blizzard frames that are Edit Mode systems
-- (Buffs, Chat, ...) hidden through a Hide checkbox on Blizzard's own panel.
-- Hidden = parked under one hidden frame of ours (AnotherHUDQoLHidden), so
-- whatever Blizzard shows later, also in combat, stays invisible. In Edit
-- Mode the frames go back to their own parent so they can be selected and
-- un-hidden. Only frames we parked are ever given back; their position is
-- never touched.
-- Taint: nothing is written onto Blizzard's frames; per-frame state lives
-- in our own tables keyed by frame. SetParent is a method call; the one
-- hook per frame is a hooksecurefunc, installed only when a frame is first
-- parked (a group that is off installs none). Protected entries change
-- only out of combat (ns.Combat.after); the others at once, also in combat.
-- Client calls only inside functions.
ns.QoL = ns.QoL or {}
local Systems = {}

local hidden            -- our hidden parent, created on first park
local origParent = {}   -- frame -> the parent to give back
local parked = {}       -- frame -> true while we keep it under `hidden`
local busy = {}         -- frame -> true while we call its SetParent
local hookedFrames = {} -- frame -> true once its SetParent hook is in
local entryOf = {}      -- frame -> catalog entry that parked it
local byEntry = {}      -- entry id -> { frames we parked }
local anyHook = false
local editMode = false

local function hiddenParent()
  if not hidden then
    hidden = CreateFrame("Frame", "AnotherHUDQoLHidden", UIParent)
    hidden:Hide()
  end
  return hidden
end

-- Our own SetParent: the hook ignores it.
local function setParent(f, parent)
  busy[f] = true
  local ok, err = pcall(f.SetParent, f, parent)
  busy[f] = nil
  if not ok then error(err, 0) end
end

-- The entry's frames that exist now: the first of `frames` that exists,
-- then every `also` frame that exists.
-- UNVERIFIED (check in client): the catalog's frame names exist on Forever
-- when Core.init runs; a missing one is skipped.
local function framesOf(entry)
  local out = {}
  for _, name in ipairs(entry.frames or {}) do
    local f = _G[name]
    if f then out[1] = f; break end
  end
  for _, name in ipairs(entry.also or {}) do
    local f = _G[name]
    if f then out[#out + 1] = f end
  end
  return out
end

local function wantHidden(entry)
  local id = "qol:" .. entry.id
  return not editMode and ns.Modules.isEnabled(id) and ns.Options.get(id, "hide") == true
end

local onSetParent

local function park(entry, f)
  if not parked[f] then
    origParent[f] = f:GetParent()
    parked[f] = true
    entryOf[f] = entry
    local list = byEntry[entry.id] or {}
    list[#list + 1] = f
    byEntry[entry.id] = list
  end
  if not hookedFrames[f] then
    hookedFrames[f] = true
    anyHook = true
    hooksecurefunc(f, "SetParent", onSetParent)
  end
  local h = hiddenParent()
  if f:GetParent() ~= h then setParent(f, h) end
end

local function unparkAll(entry)
  local list = byEntry[entry.id]
  if not list then return end
  byEntry[entry.id] = nil
  for _, f in ipairs(list) do
    local parent = origParent[f]
    parked[f], origParent[f], entryOf[f] = nil, nil, nil
    setParent(f, parent)
  end
end

local function apply(entry)
  if wantHidden(entry) then
    for _, f in ipairs(framesOf(entry)) do park(entry, f) end
  else
    unparkAll(entry)
  end
end

-- Hides or shows one entry's frames from its Hide setting, its module's
-- enabled state and Edit Mode.
function Systems.refresh(entry)
  if entry.protected then
    ns.Combat.after("qol:" .. entry.id, function() apply(entry) end)
  else
    apply(entry)
  end
end

function Systems.refreshAll()
  for _, entry in ipairs(ns.QoLCatalog.byGroup("systems")) do Systems.refresh(entry) end
end

-- Blizzard re-parented a frame we parked: that is now the parent to give
-- back, and the frame is parked again.
onSetParent = function(f, parent)
  if busy[f] or not parked[f] or parent == hidden then return end
  origParent[f] = parent
  Systems.refresh(entryOf[f])
end

-- Called once per child module on Edit Mode enter / exit: cheap when the
-- state did not change.
-- UNVERIFIED (check in client): a frame given back to its parent on enter
-- can be selected in Edit Mode, and parking it again on exit does not
-- confuse Edit Mode.
function Systems.setEditMode(active)
  active = active and true or false
  if active == editMode then return end
  editMode = active
  Systems.refreshAll()
end

function Systems.isParked(frame)
  return parked[frame] == true
end

-- True once any SetParent hook is in (hooks cannot be removed).
function Systems.hooked()
  return anyHook
end

ns.QoL.Systems = Systems

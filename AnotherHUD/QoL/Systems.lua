local ADDON, ns = ...

-- Quality of life, the parking engine of both groups (Systems.GROUPS).
-- Group A (`qolsystems`): Blizzard frames that are Edit Mode systems (Buffs,
-- Chat, and every discovered one) hidden through a Hide checkbox on
-- Blizzard's own panel; a discovered entry carries its frame table. Group B
-- (`qolscreen`, QoL/Screen.lua): frames Edit Mode leaves out, hidden through
-- the Hide checkbox of our own Edit Mode box. The entries are those of the
-- groups' child modules (QoL/QoL.lua).
-- Hidden = parked under one hidden frame of ours (AnotherHUDQoLHidden), so
-- whatever Blizzard shows later, also in combat, stays invisible. In Edit
-- Mode the frames go back to their own parent (and frame level) so they can
-- be selected and un-hidden. Only frames we parked are ever given back;
-- their position is never touched.
-- Taint: nothing is written onto Blizzard's frames; per-frame state lives
-- in our own tables keyed by frame. SetParent is a method call; the one
-- hook per frame is a hooksecurefunc, installed only when a frame is first
-- parked (a group that is off installs none). An entry changes only out of
-- combat (ns.Combat.after) when it is marked protected or one of its frames
-- says it is protected right now (the objective tracker is, while a quest
-- item button is tracked); the others change at once, also in combat.
-- Login safety net: while either group is on, our own event frame runs, once
-- on the first PLAYER_ENTERING_WORLD and on every Blizzard_* ADDON_LOADED
-- (load-on-demand frames such as the talking head appear after Core.init),
-- QoL.discover (which refreshes all) while `qolsystems` is on and
-- QoL.Screen.refreshAll while `qolscreen` is on. With both off nothing is
-- registered.
-- Client calls only inside functions.
ns.QoL = ns.QoL or {}
local Systems = {}

-- The QoL switches whose children this engine parks; the first is group A
-- (the one QoL.discover belongs to).
Systems.GROUPS = { "qolsystems", "qolscreen" }
local SYSTEMS, SCREEN = "qolsystems", "qolscreen"

local hidden            -- our hidden parent, created on first park
local origParent = {}   -- frame -> the parent to give back
local origLevel = {}    -- frame -> its frame level before we parked it
local parked = {}       -- frame -> true while we keep it under `hidden`
local busy = {}         -- frame -> true while we call its SetParent
local hookedFrames = {} -- frame -> true once its SetParent hook is in
local entryOf = {}      -- frame -> catalog entry that parked it
local byEntry = {}      -- entry id -> { frames we parked }
local anyHook = false
local editMode = false
local watcher           -- our event frame for the login safety net
local enteredWorld = false

local function report(err)
  if geterrorhandler then geterrorhandler()(err) end
end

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

-- A docked chat window (ChatFrame2 .. ChatFrame<NUM_CHAT_WINDOWS>): listed
-- in the dock manager's docked list when that list exists, else its docked
-- flag is set. Both are only read.
-- UNVERIFIED (check in client): GeneralDockManager.DOCKED_CHAT_FRAMES and
-- the chat frame's isDocked flag exist on Forever as on retail.
local function dockedChatFrames()
  local out = {}
  local dock = _G.GeneralDockManager
  local list = dock and dock.DOCKED_CHAT_FRAMES
  if type(list) ~= "table" then list = nil end
  local inDock = {}
  if list then
    for _, f in ipairs(list) do inDock[f] = true end
  end
  local n = tonumber(_G.NUM_CHAT_WINDOWS) or 10
  for i = 2, n do
    local f = _G["ChatFrame" .. i]
    if f then
      local flag = not list and f.isDocked
      if (list and inDock[f]) or (flag and type(flag) ~= "function") then out[#out + 1] = f end
    end
  end
  return out
end

-- The entry's frames that exist now: the discovered frame (entry.frame, the
-- table from Blizzard's Edit Mode list) or else the first of `frames` that
-- exists, then every `also` frame that exists, then (entry.dockedChat) the
-- docked chat windows.
-- Checked in the client (2026-12-03): the catalog's frame names exist on
-- Forever; a missing one is skipped.
local function framesOf(entry)
  local out = {}
  if type(entry.frame) == "table" then
    out[1] = entry.frame
  else
    for _, name in ipairs(entry.frames or {}) do
      local f = _G[name]
      if f then out[1] = f; break end
    end
  end
  for _, name in ipairs(entry.also or {}) do
    local f = _G[name]
    if f then out[#out + 1] = f end
  end
  if entry.dockedChat then
    for _, f in ipairs(dockedChatFrames()) do out[#out + 1] = f end
  end
  return out
end

local function wantHidden(entry)
  local id = "qol:" .. entry.id
  return not editMode and ns.Modules.isEnabled(id) and ns.Options.get(id, "hide") == true
end

local function frameProtected(f)
  return type(f.IsProtected) == "function" and f:IsProtected() and true or false
end

-- Protected now: the catalog says so, or one of its frames (existing or
-- parked) is protected at this moment.
local function isProtected(entry)
  if entry.protected then return true end
  for _, f in ipairs(framesOf(entry)) do
    if frameProtected(f) then return true end
  end
  for _, f in ipairs(byEntry[entry.id] or {}) do
    if frameProtected(f) then return true end
  end
  return false
end

local onSetParent

local function park(entry, f)
  if not parked[f] then
    origParent[f] = f:GetParent()
    if type(f.GetFrameLevel) == "function" then origLevel[f] = f:GetFrameLevel() end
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

-- Gives every parked frame of the entry back. A frame whose give-back
-- fails stays parked (state kept) and the first error is raised after the
-- others were given back.
local function unparkAll(entry)
  local list = byEntry[entry.id]
  if not list then return end
  local kept, firstErr = {}, nil
  for _, f in ipairs(list) do
    local ok, err = pcall(setParent, f, origParent[f])
    if ok then
      local level = origLevel[f]
      parked[f], origParent[f], origLevel[f], entryOf[f] = nil, nil, nil, nil
      if level and type(f.SetFrameLevel) == "function" then f:SetFrameLevel(level) end
    else
      kept[#kept + 1] = f
      firstErr = firstErr or err
    end
  end
  byEntry[entry.id] = #kept > 0 and kept or nil
  if firstErr then error(firstErr, 0) end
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
  if isProtected(entry) then
    ns.Combat.after("qol:" .. entry.id, function() apply(entry) end)
  else
    apply(entry)
  end
end

-- The first PLAYER_ENTERING_WORLD and every Blizzard_* ADDON_LOADED discover
-- Edit Mode frames that registered after Core.init (ns.QoL.discover,
-- QoL/QoL.lua, read at call time: QoL.lua loads after this file; discover is
-- idempotent and refreshes) while group A is on, and refresh the screen
-- elements (ns.QoL.Screen.refreshAll, QoL/Screen.lua) while group B is on:
-- a frame that appears late is hidden then.
local function onEvent(_, event, name)
  if event == "PLAYER_ENTERING_WORLD" then
    enteredWorld = true
    if watcher then watcher:UnregisterEvent("PLAYER_ENTERING_WORLD") end
  elseif event ~= "ADDON_LOADED" or type(name) ~= "string" or name:sub(1, 9) ~= "Blizzard_" then
    return
  end
  if ns.Modules.isEnabled(SYSTEMS) then
    if type(ns.QoL.discover) == "function" then
      ns.QoL.discover()
    else
      Systems.refreshAll()
    end
  end
  local screen = ns.QoL.Screen
  if ns.Modules.isEnabled(SCREEN) and screen and type(screen.refreshAll) == "function" then
    screen.refreshAll()
  end
end

-- The login safety net's events: registered while either group is on, gone
-- when both are off.
-- UNVERIFIED (check in client): a load-on-demand frame (talking head)
-- exists at its Blizzard_* ADDON_LOADED.
local function watch(on)
  if on then
    if not watcher then
      watcher = CreateFrame("Frame")
      watcher:SetScript("OnEvent", onEvent)
    end
    watcher:RegisterEvent("ADDON_LOADED")
    if not enteredWorld then watcher:RegisterEvent("PLAYER_ENTERING_WORLD") end
  elseif watcher then
    watcher:UnregisterAllEvents()
  end
end

local function inGroups(id)
  for _, group in ipairs(Systems.GROUPS) do
    if id == group then return true end
  end
  return false
end

local function anyGroupOn()
  for _, group in ipairs(Systems.GROUPS) do
    if ns.Modules.get(group) and ns.Modules.isEnabled(group) then return true end
  end
  return false
end

-- Every entry of both groups' child modules (catalog and discovered); one
-- that fails is reported and does not stop the others.
function Systems.refreshAll()
  watch(anyGroupOn())
  for _, spec in ipairs(ns.Modules.list()) do
    if inGroups(spec.parent) and type(spec.entry) == "table" then
      local ok, err = pcall(Systems.refresh, spec.entry)
      if not ok then report(err) end
    end
  end
end

-- Blizzard re-parented a frame we parked: that is now the parent to give
-- back, and the frame is parked again (after combat when it is protected).
onSetParent = function(f, parent)
  if busy[f] or not parked[f] or parent == hidden then return end
  origParent[f] = parent
  Systems.refresh(entryOf[f])
end

-- Called once per child module on Edit Mode enter / exit: cheap when the
-- state did not change.
-- Checked in the client (2026-12-03): a frame given back to its parent on
-- enter can be selected in Edit Mode, and parking it again on exit does not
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

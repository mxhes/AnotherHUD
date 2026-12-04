local ADDON, ns = ...

-- Quality of life, group C (`qolwindows`, "Windows", off by default):
-- Blizzard windows (Character, Bags, ...) moved through an Edit Mode box of
-- ours. Each window is a child module `qol:<id>` of the switch (QoL/QoL.lua)
-- that is off until its checkbox is ticked (`defaultEnabled = false`): only
-- a ticked window gets a box, is anchored once its box is moved and is
-- scaled. Box, move and scale are the screen element engine's
-- (QoL/Screen.lua); the box starts at the window's cascade spot
-- (Core/QoLWindowRules.lua), not where Blizzard draws the window. Windows
-- have no Hide and are not in Systems.GROUPS: they are never parked.
-- Watcher: while the switch is on, our own event frame refreshes every
-- window on each Blizzard_* ADDON_LOADED, so a window whose addon loads
-- late (or that does not exist yet) is anchored to its moved box when it
-- appears. With the switch off nothing is registered.
-- Dragging: while the switch is on, every window frame that exists (each
-- bag frame) gets a drag handle, a frame of ours with the window as parent,
-- over its title bar (created on refresh and on the watcher's
-- ADDON_LOADED). Out of combat it moves the window; the drop ticks the
-- window and saves its spot (Glue.setPosition), and the window is anchored
-- to its box there. With the switch off the handles are hidden and ignore
-- the mouse. Nothing is written onto Blizzard's windows: our state lives in
-- our own tables; the only calls on a window are SetMovable, StartMoving,
-- StopMovingOrSizing and SetUserPlaced (and reading its rect).
-- Client calls only inside functions.
ns.QoL = ns.QoL or {}
local Windows = {}

local GROUP = "qolwindows"

local watcher -- our event frame, created the first time the switch is on

-- The drag handle's height and the room it leaves for the close button.
local HANDLE_HEIGHT = 24
local CLOSE_ROOM = 30

local handles = {}  -- window frame -> our drag handle
local ownerOf = {}  -- handle -> the window child it moves (bags: every bag frame -> qol:bags)
local dragging = {} -- handle -> true between a drag's start and its drop
local origMovable = {} -- window frame -> its own IsMovable() before our first drag

local function report(err)
  if geterrorhandler then geterrorhandler()(err) end
end

local function childId(id)
  if type(id) == "string" and id:sub(1, 4) == "qol:" then return id end
  return "qol:" .. tostring(id)
end

local function onEvent(_, event, name)
  if event ~= "ADDON_LOADED" or type(name) ~= "string" or name:sub(1, 9) ~= "Blizzard_" then return end
  if ns.Modules.isEnabled(GROUP) then Windows.refreshAll() end
end

-- The watcher's event: registered while the switch is on, gone when off.
-- UNVERIFIED (check in client): the load-on-demand windows exist at their
-- Blizzard_* ADDON_LOADED.
local function watch(on)
  if on then
    if not watcher then
      watcher = CreateFrame("Frame")
      watcher:SetScript("OnEvent", onEvent)
    end
    watcher:RegisterEvent("ADDON_LOADED")
  elseif watcher then
    watcher:UnregisterAllEvents()
  end
end

-- The window children (`qol:<id>` with a catalog entry), in define order.
local function children()
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.parent == GROUP and type(spec.entry) == "table" then out[#out + 1] = spec end
  end
  return out
end

-- The drop: where the window now is becomes its box's spot in the active
-- layout. setChecked ticks it (and makes and registers its box when new),
-- setPosition saves the spot and places the box, and its onPosition
-- (Screen.apply) anchors the window to the box there: no jump.
local function drop(spec, window)
  local rect = ns.QoL.Screen.rectOf(window)
  local spot = ns.QoLWindowRules.dropPosition(rect, UIParent:GetWidth(), UIParent:GetHeight())
  if not spot then return end
  Windows.setChecked(spec.id, true)
  ns.EditMode.Glue.setPosition(spec, spot)
end

-- The window may change only out of combat: the catalog says so, or the
-- window says it is protected now.
local function isProtected(spec, window)
  if spec and spec.entry and spec.entry.protected then return true end
  return type(window.IsProtected) == "function" and window:IsProtected() and true or false
end

-- Runs fn now, or (a protected window in combat) when combat ends.
local function onWindow(spec, window, key, fn)
  if InCombatLockdown() and isProtected(spec, window) then
    ns.Combat.after(key, fn)
  else
    fn()
  end
end

-- Ends our move of the window: it stays where it is now.
local function stopMoving(spec, window)
  onWindow(spec, window, "qolwinstop:" .. tostring(spec and spec.id), function()
    window:StopMovingOrSizing()
    window:SetUserPlaced(false)
  end)
end

-- UNVERIFIED (check in client): SetMovable / StartMoving on the window work
-- out of combat without taint, and SetUserPlaced(false) keeps the client's
-- layout cache out of it.
local function onMouseDown(handle, button)
  if button ~= "LeftButton" or InCombatLockdown() then return end
  local window = handle:GetParent()
  local spec = ownerOf[handle]
  if spec and ns.QoL.Screen.suspended(spec.entry, window) then return end
  if origMovable[window] == nil then
    origMovable[window] = type(window.IsMovable) == "function" and window:IsMovable() and true or false
  end
  dragging[handle] = true
  window:SetMovable(true)
  window:StartMoving()
end

-- The drop. In combat the spot is read now and saved (box moved, window
-- anchored) when combat ends, so the window stays where it was dropped
-- instead of jumping to the box's old spot.
local function onMouseUp(handle)
  if not dragging[handle] then return end
  local spec, window = ownerOf[handle], handle:GetParent()
  stopMoving(spec, window)
  dragging[handle] = nil
  if InCombatLockdown() then
    local rect = ns.QoL.Screen.rectOf(window)
    local spot = ns.QoLWindowRules.dropPosition(rect, UIParent:GetWidth(), UIParent:GetHeight())
    if not spot then return end
    ns.Combat.after("qolwindrop:" .. spec.id, function()
      Windows.setChecked(spec.id, true)
      ns.EditMode.Glue.setPosition(spec, spot)
    end)
  else
    drop(spec, window)
  end
end

-- The handle hidden mid-drag (the window closed by a key): the move ends,
-- nothing is saved.
local function onHide(handle)
  if not dragging[handle] then return end
  stopMoving(ownerOf[handle], handle:GetParent())
  dragging[handle] = nil
end

-- The window's drag handle, made the first time: our frame, the window its
-- parent, over the title bar (the close button left free).
local function handleFor(window, spec)
  local handle = handles[window]
  if handle then return handle end
  handle = CreateFrame("Frame", nil, window)
  handle:SetPoint("TOPLEFT", window, "TOPLEFT", 0, 0)
  handle:SetPoint("TOPRIGHT", window, "TOPRIGHT", -CLOSE_ROOM, 0)
  handle:SetHeight(HANDLE_HEIGHT)
  handle:SetScript("OnMouseDown", onMouseDown)
  handle:SetScript("OnMouseUp", onMouseUp)
  handle:SetScript("OnHide", onHide)
  handles[window] = handle
  ownerOf[handle] = spec
  return handle
end

-- Switch on: every window frame that exists has a shown handle taking the
-- mouse. Off: the handles made so far are hidden and ignore the mouse.
local function refreshHandles(on)
  if on then
    for _, spec in ipairs(children()) do
      for _, name in ipairs(spec.entry.frames or {}) do
        local window = _G[name]
        if window then
          local handle = handleFor(window, spec)
          handle:EnableMouse(true)
          handle:Show()
        end
      end
    end
  else
    for window, handle in pairs(handles) do
      local spec = ownerOf[handle]
      if dragging[handle] then
        stopMoving(spec, window)
        dragging[handle] = nil
      end
      local own = origMovable[window]
      if own ~= nil then
        origMovable[window] = nil
        onWindow(spec, window, "qolwinmovable:" .. tostring(window:GetName()), function()
          window:SetMovable(own)
        end)
      end
      handle:EnableMouse(false)
      handle:Hide()
    end
  end
end

-- The drag handle of a window frame, or nil (tests).
function Windows.handleOf(window)
  return handles[window]
end

-- True while the window frame is being dragged by its handle (Screen.lua's
-- SetPoint hook leaves it alone then).
function Windows.isDragging(window)
  local handle = handles[window]
  return handle ~= nil and dragging[handle] == true
end

-- Every window child that has a box: its box, move and scale follow the
-- switch and its own tick. One that fails is reported and does not stop the
-- others. Also starts or stops the watcher and the drag handles with the
-- switch.
function Windows.refreshAll()
  local on = ns.Modules.get(GROUP) ~= nil and ns.Modules.isEnabled(GROUP)
  watch(on)
  local ok, err = pcall(refreshHandles, on)
  if not ok then report(err) end
  local screen = ns.QoL.Screen
  for _, spec in ipairs(children()) do
    if spec.frame then
      ok, err = pcall(screen.apply, spec)
      if not ok then report(err) end
    end
  end
end

-- Reset all windows: every window's spot in the active layout goes (other
-- layouts keep theirs); its box goes back to its cascade spot and the
-- window to where Blizzard places it. Ticks stay.
function Windows.resetAll()
  for _, spec in ipairs(children()) do ns.EditMode.Glue.forget(spec) end
end

-- Ticks or unticks one window (`id`: the catalog id, "character", or the
-- child's id, "qol:character"): stores the child's own flag; ticked, its box
-- is created and registered (Glue skips one that exists); then the child is
-- applied (unticked: the window is given back, its saved spot kept). An
-- id that is not a window is reported to the error handler.
function Windows.setChecked(id, on)
  local spec = ns.Modules.get(childId(id))
  if not spec or spec.parent ~= GROUP then
    report("AnotherHUD: no window " .. tostring(id))
    return
  end
  ns.Modules.setEnabled(spec.id, on)
  if on then ns.EditMode.Glue.registerAll() end
  if spec.frame then ns.QoL.Screen.apply(spec) end
end

ns.QoL.Windows = Windows

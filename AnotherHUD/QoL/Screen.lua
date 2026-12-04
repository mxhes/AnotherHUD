local ADDON, ns = ...

-- Quality of life, group B (`qolscreen`, "Screen elements", off by default):
-- Blizzard frames Edit Mode leaves out (raid manager, zone text, errors,
-- ...) get an Edit Mode box of ours, a placeholder: a frame
-- AnotherHUDQoL<Id> on UIParent, registered through EditMode/Glue.lua like
-- the tooltip anchor (Misc/Tooltip.lua). It shows only in Edit Mode (a dim
-- tile and the entry's label, "(hidden)" added while Hide is on), never
-- takes the mouse outside the library's own selection, and starts where
-- Blizzard draws the frame (read once, at create). Hide parks the frame (and
-- its `also` frames) through the group A engine (QoL/Systems.lua).
-- Move: once the placeholder is moved in the active layout (Glue.isMoved),
-- Blizzard's frame (the entry's first frame, not its `also` frames) is
-- anchored CENTER to CENTER on it; its own points are recorded before the
-- first anchoring and given back on Reset Position, on a layout without a
-- saved spot and with the switch off. One SetPoint hook per frame (first
-- anchoring only) puts it back when Blizzard moves it. Scale: the frame's
-- scale (and each `also` frame's) is the Scale setting while not 100 (its
-- own scale given back at 100 or off); the placeholder keeps scale 1 and
-- grows with it.
-- Taint: nothing is written onto Blizzard's frames; per-frame state lives in
-- our own tables keyed by frame; anchors and scale are method calls, the
-- hook a hooksecurefunc. A protected entry (catalog, or the frame says so
-- now) changes only out of combat (ns.Combat.after), the others at once.
-- Its placeholder too: a frame a protected frame is anchored to becomes
-- protected, so its size and Show / Hide wait for combat's end as well.
-- A switch that is off creates no placeholder and installs no hook.
-- Group C (`qolwindows`, QoL/Windows.lua) reuses create / apply for
-- Blizzard windows: the box starts at the child's spec.cascade, and an
-- entry with `pickShown` moves every one of its frames that exists (the pick
-- only gives the box its size). An entry with `windowedOnly` (the world map)
-- is left alone while its frame is maximized.
-- Client calls only inside functions.
ns.QoL = ns.QoL or {}
local Screen = {}

local GROUP = "qolscreen"
-- Alpha of the placeholder's tile (Theme.colors.panelTint).
local DIM = 0.6

local labels = {} -- module id -> the placeholder's label font string
local base = {}   -- module id -> { w, h }: the placeholder's size at scale 100

local origPoints = {} -- frame -> its own points, recorded before we first anchored it
local anchored = {}   -- frame -> true while we keep it on its placeholder
local specOf = {}     -- frame -> the child module that anchored it
local origScale = {}  -- frame -> its own scale while we scale it
local hooked = {}     -- frame -> true once its SetPoint hook is in
local busy = {}       -- frame -> true while we anchor it

local unpack = unpack or rawget(table, "unpack")

local function report(err)
  if geterrorhandler then geterrorhandler()(err) end
end

-- "AnotherHUDQoL" .. the id with its first letter upper-cased.
local function frameName(id)
  return "AnotherHUDQoL" .. id:sub(1, 1):upper() .. id:sub(2)
end

local function call(obj, method)
  local fn = obj and obj[method]
  if type(fn) ~= "function" then return nil end
  return fn(obj)
end

local function isNumber(v)
  return type(v) == "number" and v == v
end

-- The first of the entry's frames that exists, or nil. With
-- `entry.pickShown` (the bags: combined or separate) the first that exists
-- and is shown, else the first that exists.
function Screen.frameOf(entry)
  local first
  for _, name in ipairs(entry.frames or {}) do
    local f = _G[name]
    if f then
      if not entry.pickShown then return f end
      if call(f, "IsShown") then return f end
      first = first or f
    end
  end
  return first
end

-- The frame's rect in UIParent units ({ left, bottom, width, height }), or
-- nil when it has no position yet: its own units times its effective scale
-- over UIParent's.
-- UNVERIFIED (check in client): the screen frames report a position (and
-- the right size) at the time the placeholder is created (login, or the
-- switch turned on).
local function rectOf(f)
  local left, bottom = call(f, "GetLeft"), call(f, "GetBottom")
  local w, hgt = call(f, "GetWidth"), call(f, "GetHeight")
  if not (isNumber(left) and isNumber(bottom) and isNumber(w) and isNumber(hgt)) then return nil end
  local own, parent = call(f, "GetEffectiveScale"), call(UIParent, "GetEffectiveScale")
  local s = 1
  if isNumber(own) and isNumber(parent) and own > 0 and parent > 0 then s = own / parent end
  return { left = left * s, bottom = bottom * s, width = w * s, height = hgt * s }
end

-- The same rect, for QoL/Windows.lua (where a dragged window was dropped).
Screen.rectOf = rectOf

-- The placeholder's label font string (tests).
function Screen.labelOf(spec)
  return labels[spec.id]
end

-- The child module's create: the placeholder, sized and placed from the
-- Blizzard frame (else the catalog's size and spot; a window's spec.cascade
-- when it has one), before Glue registers it.
function Screen.create(spec)
  local entry = spec.entry
  local T = ns.Theme
  local frame = CreateFrame("Frame", frameName(entry.id), UIParent)
  frame:EnableMouse(false)
  local blizzard = Screen.frameOf(entry)
  local rect = blizzard and rectOf(blizzard) or nil
  local w, hgt = ns.QoLScreenRules.size(rect and rect.width, rect and rect.height, entry.size)
  base[spec.id] = { w = w, h = hgt }
  frame:SetSize(w, hgt)
  local tile = frame:CreateTexture(nil, "BACKGROUND")
  tile:SetAllPoints(frame)
  tile:SetTexture(T.textures.line)
  local c = T.colors.panelTint
  tile:SetVertexColor(c[1], c[2], c[3], DIM)
  local label = frame:CreateFontString(nil, "OVERLAY", T.fonts.body)
  label:SetPoint("CENTER", frame, "CENTER", 0, 0)
  labels[spec.id] = label
  if type(spec.cascade) == "table" then
    -- a window (QoL/Windows.lua): its box starts at its cascade spot
    local c = spec.cascade
    spec.defaultPosition = { point = c.point, x = c.x, y = c.y }
  else
    spec.defaultPosition = ns.QoLScreenRules.defaultPosition(rect, UIParent:GetWidth(), UIParent:GetHeight(),
      entry.pos)
  end
  frame:Hide()
  spec.frame = frame
  Screen.apply(spec)
end

local function wantMoved(spec)
  return spec.frame ~= nil and ns.Modules.isEnabled(spec.id) and ns.EditMode.Glue.isMoved(spec)
end

-- The scale the frame should have while we scale it, or nil (100 or off).
local function wantScale(spec)
  if not ns.Modules.isEnabled(spec.id) then return nil end
  local s = ns.QoLScreenRules.scale(ns.Options.get(spec.id, "scale"))
  if s == 1 then return nil end
  return s
end

-- Anchors run with the busy guard up: our own SetPoint is not Blizzard's.
local function guarded(f, fn)
  busy[f] = true
  local ok, err = pcall(fn)
  busy[f] = nil
  if not ok then error(err, 0) end
end

-- The values with their count (a point's relative frame may be nil).
local function pack(...)
  return { n = select("#", ...), ... }
end

local onSetPoint

local function anchor(spec, f)
  if not anchored[f] then
    local points = {}
    local n = call(f, "GetNumPoints")
    if isNumber(n) then
      for i = 1, n do points[i] = pack(f:GetPoint(i)) end
    end
    origPoints[f], anchored[f], specOf[f] = points, true, spec
  end
  if not hooked[f] then
    hooked[f] = true
    hooksecurefunc(f, "SetPoint", onSetPoint)
  end
  local box = spec.frame
  guarded(f, function()
    f:ClearAllPoints()
    f:SetPoint("CENTER", box, "CENTER", 0, 0)
  end)
end

-- Gives back the points the frame had before we first anchored it.
local function release(f)
  local points = origPoints[f]
  guarded(f, function()
    f:ClearAllPoints()
    for _, p in ipairs(points or {}) do f:SetPoint(unpack(p, 1, p.n)) end
  end)
  origPoints[f], anchored[f], specOf[f] = nil, nil, nil
end

local function rescale(spec, f)
  local s = wantScale(spec)
  if s then
    if origScale[f] == nil then origScale[f] = call(f, "GetScale") or 1 end
    f:SetScale(s)
  elseif origScale[f] ~= nil then
    f:SetScale(origScale[f])
    origScale[f] = nil
  end
end

local function isProtected(f)
  return f ~= nil and type(f.IsProtected) == "function" and f:IsProtected() and true or false
end

-- The entry's `also` frames that exist now.
local function alsoOf(entry)
  local out = {}
  for _, name in ipairs(entry.also or {}) do
    local f = _G[name]
    if f then out[#out + 1] = f end
  end
  return out
end

-- The frames the box moves and scales: the entry's frame (Screen.frameOf);
-- with `pickShown` (the bags) every one of its frames that exists, shown or
-- not, so whichever the player opens sits on the box. There `pickShown`
-- only picks the frame that gives the box its size.
local function movedOf(entry)
  if not entry.pickShown then
    local f = Screen.frameOf(entry)
    return f and { f } or {}
  end
  local out = {}
  for _, name in ipairs(entry.frames or {}) do
    local f = _G[name]
    if f then out[#out + 1] = f end
  end
  return out
end

-- The entry changes only out of combat: the catalog says so, or its frame,
-- an `also` frame or its placeholder is protected now.
local function entryProtected(spec)
  local entry = spec.entry
  if entry.protected or isProtected(spec.frame) then return true end
  for _, f in ipairs(movedOf(entry)) do
    if isProtected(f) then return true end
  end
  for _, f in ipairs(alsoOf(entry)) do
    if isProtected(f) then return true end
  end
  return false
end

-- True while a `windowedOnly` entry's frame is maximized: we neither anchor
-- nor scale it then, and QoL/Windows.lua offers no drag. A method call, no
-- taint. UNVERIFIED (check in client): IsMaximized on WorldMapFrame.
function Screen.suspended(entry, f)
  return entry ~= nil and entry.windowedOnly == true and f ~= nil
    and type(f.IsMaximized) == "function" and f:IsMaximized() and true or false
end

-- The placeholder's size: its size at 100 times the scale.
local function resize(spec)
  local box, b = spec.frame, base[spec.id]
  if not (box and b) then return end
  local s = wantScale(spec) or 1
  box:SetSize(b.w * s, b.h * s)
end

-- Placeholder size, then move and scale of the entry's frame (every frame
-- with `pickShown`; scale of its `also` frames too), at once or (protected) after combat.
-- UNVERIFIED (check in client): the raid manager (and any frame that says
-- IsProtected) can be anchored to our placeholder and scaled out of combat
-- without taint.
local function place(spec)
  local entry = spec.entry
  local function change()
    resize(spec)
    local moved = wantMoved(spec)
    for _, frame in ipairs(movedOf(entry)) do
      -- maximized: Blizzard's own SetPoint re-runs this (hook) once it is
      -- windowed again. A frame not anchored yet gets its spec and hook now,
      -- so that SetPoint finds it; anchored / origPoints wait for anchor().
      if Screen.suspended(entry, frame) then
        if moved then
          specOf[frame] = spec
          if not hooked[frame] then
            hooked[frame] = true
            hooksecurefunc(frame, "SetPoint", onSetPoint)
          end
        end
      else
        if moved then
          anchor(spec, frame)
        elseif anchored[frame] then
          release(frame)
        end
        rescale(spec, frame)
      end
    end
    for _, f in ipairs(alsoOf(entry)) do rescale(spec, f) end
  end
  if entryProtected(spec) then
    ns.Combat.after("qolscreen:" .. entry.id, change)
  else
    change()
  end
end

-- Blizzard anchored a frame we keep on its placeholder: back on it (our own
-- anchors pass the busy guard; a frame given back is left alone).
onSetPoint = function(f)
  if busy[f] or not (anchored[f] or specOf[f]) then return end
  -- a QoL window being dragged by its title bar (QoL/Windows.lua): the drop decides
  local windows = ns.QoL.Windows
  if windows and windows.isDragging and windows.isDragging(f) then return end
  local spec = specOf[f]
  if spec and wantMoved(spec) then place(spec) end
end

-- The child module's apply: the placeholder shows only in Edit Mode while
-- the child is on, its label says when the frame is hidden; then the
-- frame's move and scale; then its Hide (parked or given back).
function Screen.apply(spec)
  local frame = spec.frame
  if frame then
    local label = labels[spec.id]
    if label then
      local text = ns.L[spec.label]
      if ns.Options.get(spec.id, "hide") == true then text = text .. " " .. ns.L["(hidden)"] end
      label:SetText(text)
    end
    local show = function()
      if ns.EditMode.Glue.inEditMode() and ns.Modules.isEnabled(spec.id) then frame:Show() else frame:Hide() end
    end
    if entryProtected(spec) then
      ns.Combat.after("qolscreenbox:" .. spec.entry.id, show)
    else
      show()
    end
  end
  place(spec)
  -- A window has no Hide: refresh finds nothing to park for it.
  ns.QoL.Systems.refresh(spec.entry)
end

-- Every child of the group that has a placeholder; one that fails is
-- reported and does not stop the others.
function Screen.refreshAll()
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.parent == GROUP and spec.frame and type(spec.entry) == "table" then
      local ok, err = pcall(Screen.apply, spec)
      if not ok then report(err) end
    end
  end
end

ns.QoL.Screen = Screen

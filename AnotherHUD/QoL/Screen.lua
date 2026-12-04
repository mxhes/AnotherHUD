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
-- Taint: nothing is written onto Blizzard's frames; they are only read
-- here (position, size, scale). A switch that is off creates no placeholder
-- and installs no hook.
-- Client calls only inside functions.
ns.QoL = ns.QoL or {}
local Screen = {}

local GROUP = "qolscreen"
-- Alpha of the placeholder's tile (Theme.colors.panelTint).
local DIM = 0.6

local labels = {} -- module id -> the placeholder's label font string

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

-- The first of the entry's frames that exists, or nil.
function Screen.frameOf(entry)
  for _, name in ipairs(entry.frames or {}) do
    local f = _G[name]
    if f then return f end
  end
  return nil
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

-- The placeholder's label font string (tests).
function Screen.labelOf(spec)
  return labels[spec.id]
end

-- The child module's create: the placeholder, sized and placed from the
-- Blizzard frame (else the catalog's size and spot), before Glue registers
-- it.
function Screen.create(spec)
  local entry = spec.entry
  local T = ns.Theme
  local frame = CreateFrame("Frame", frameName(entry.id), UIParent)
  frame:EnableMouse(false)
  local blizzard = Screen.frameOf(entry)
  local rect = blizzard and rectOf(blizzard) or nil
  frame:SetSize(ns.QoLScreenRules.size(rect and rect.width, rect and rect.height, entry.size))
  local tile = frame:CreateTexture(nil, "BACKGROUND")
  tile:SetAllPoints(frame)
  tile:SetTexture(T.textures.line)
  local c = T.colors.panelTint
  tile:SetVertexColor(c[1], c[2], c[3], DIM)
  local label = frame:CreateFontString(nil, "OVERLAY", T.fonts.body)
  label:SetPoint("CENTER", frame, "CENTER", 0, 0)
  labels[spec.id] = label
  spec.defaultPosition = ns.QoLScreenRules.defaultPosition(rect, UIParent:GetWidth(), UIParent:GetHeight(),
    entry.pos)
  frame:Hide()
  spec.frame = frame
  Screen.apply(spec)
end

-- The child module's apply: the placeholder shows only in Edit Mode while
-- the child is on, its label says when the frame is hidden; then the
-- frame's Hide (parked or given back).
function Screen.apply(spec)
  local frame = spec.frame
  if frame then
    local label = labels[spec.id]
    if label then
      local text = ns.L[spec.label]
      if ns.Options.get(spec.id, "hide") == true then text = text .. " " .. ns.L["(hidden)"] end
      label:SetText(text)
    end
    if ns.EditMode.Glue.inEditMode() and ns.Modules.isEnabled(spec.id) then frame:Show() else frame:Hide() end
  end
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

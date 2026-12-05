local ADDON, ns = ...

-- The radial menu rings (spec docs/superpowers/specs/2026-11-29-radial-menu-design.md,
-- "Opening a ring", approach A): one hidden secure launcher button per ring
-- (`AnotherHUDRingLauncher<uid>`, reused by uid), bound to the ring's key
-- with an override binding click, and one ring view (Skin/RingView.lua) for
-- whichever ring is open. Only one ring is open at a time.
--
-- Key down opens the ring ("hold") at the cursor; nothing is used. While it
-- is open, a driver frame of ours aims at the slot in the cursor's direction.
-- Key up copies the aimed slot's attributes onto the launcher, so the
-- launcher's own click uses it, and PostClick closes the ring. A short tap
-- (let go within tapTime, never out of the dead zone) leaves the ring open
-- ("tap"): a click on a slot uses it (the slots carry their own attributes),
-- Escape or a click outside closes it. A slot click while the key is held
-- closes the ring too, so the key up uses nothing more. A slot edit (drop,
-- drag off) while the key is held makes the key up use nothing: the ring
-- stays open as after a tap.
--
-- Out of combat only: an open ring closes on PLAYER_REGEN_DISABLED and a key
-- in combat only prints a message (at most every 5 s). The launcher's type
-- is cleared whenever the ring closes, so the key does nothing in combat.
-- Keyboard and OnUpdate live on our own driver frame (no secure children),
-- so closing in combat can still stop them.
local RingsModule = {}

local ID = "rings"
local SAY_EVERY = 5

local view, driver, events
local launchers = {}   -- uid -> launcher button
local launcherAttrs = {} -- launcher -> the attributes set on it last
local current          -- the open ring: { uid, ring, mode, plus, since, moved, edited }
local lastSay
local boundAs          -- the rings' uids and keys the bindings were made for

local function R() return ns.Theme.rings end

-- ---------------------------------------------------------------------------
-- Helpers

local function locked()
  return InCombatLockdown() and true or false
end

local function combatSay()
  local now = GetTime()
  if lastSay and now - lastSay < SAY_EVERY then return end
  lastSay = now
  ns.Util.say(ns.L["Rings don't open in combat."])
end

-- The cursor in UIParent units (bottom-left origin, y up).
local function cursor()
  local x, y = GetCursorPosition()
  local s = UIParent:GetEffectiveScale()
  return x / s, y / s
end

-- The aimed slot (nil in the dead zone or on the "+" slot) and whether the
-- cursor is out of the dead zone.
local function aimNow()
  if not view or not view.x then return nil, false end
  local x, y = cursor()
  local k = ns.Rings.aim(view.total, x - view.x, y - view.y)
  if k and k > view.n then return nil, true end
  return k, k ~= nil
end

local function clearAttrs(b)
  for k in pairs(launcherAttrs[b] or {}) do b:SetAttribute(k, nil) end
  b:SetAttribute("type", nil)
  launcherAttrs[b] = nil
end

local function setAttrs(b, attrs)
  clearAttrs(b)
  for k, v in pairs(attrs) do b:SetAttribute(k, v) end
  launcherAttrs[b] = attrs
end

-- Something on the cursor this ring can take.
local function canAdd(ring)
  return ns.RingSlot.fromCursor() ~= nil and #ring.slots < R().maxSlots
end

local function relayout()
  if not current then return end
  current.plus = canAdd(current.ring)
  ns.Skin.RingView.layout(view, current.ring, { plus = current.plus })
end

-- ---------------------------------------------------------------------------
-- Open / close

-- The secure part of closing: the view hidden, every launcher's type gone.
local function finishClose()
  ns.Skin.RingView.hide(view)
  for _, b in pairs(launchers) do clearAttrs(b) end
end

function RingsModule.close()
  if not current then return end
  current = nil
  driver:EnableKeyboard(false)
  driver:Hide()
  ns.Skin.RingView.setAim(view, nil)
  if locked() then
    -- Combat already started: our art goes invisible now, the rest after.
    -- Checked in the client: SetAlpha on the holder (a plain frame
    -- with secure children) is allowed in combat.
    view.holder:SetAlpha(0)
    ns.Combat.after("rings:close", finishClose)
  else
    finishClose()
  end
end

-- Opens ring `uid` at the cursor, or centred on `at` = { x, y } (UIParent
-- units, bottom-left origin) when given; mode "hold" (key held) or "tap".
-- In combat nothing opens (a queued show would pop the ring open after combat).
function RingsModule.open(uid, mode, at)
  if locked() then
    combatSay()
    return false
  end
  if not view then return false end
  local ring = ns.RingStore.get(uid)
  if not ring then return false end
  RingsModule.close()
  current = { uid = uid, ring = ring, mode = mode == "tap" and "tap" or "hold", since = GetTime(), moved = false }
  relayout()
  view.holder:SetAlpha(1)
  local x, y
  if type(at) == "table" and ns.Util.isNumber(at[1]) and ns.Util.isNumber(at[2]) then
    x, y = at[1], at[2]
  else
    x, y = cursor()
  end
  ns.Skin.RingView.showAt(view, x, y)
  driver:EnableKeyboard(current.mode == "tap")
  driver:Show()
  return true
end

function RingsModule.openUid()
  return current and current.uid or nil
end

-- ---------------------------------------------------------------------------
-- Launchers and keys

-- Checked in the client: a binding click on a hidden button
-- registered for AnyDown and AnyUp fires PreClick / the action / PostClick
-- once with down = true on key down and once with down = false on key up.
local function launcher(uid)
  local b = launchers[uid]
  if b then return b end
  b = CreateFrame("Button", "AnotherHUDRingLauncher" .. uid, UIParent, "SecureActionButtonTemplate")
  b:Hide()
  -- The secure click acts on the press when `useOnKeyDown` (nil: the "cast
  -- on key down" CVar ActionButtonUseKeyDown) says so, else on the release.
  -- With the CVar on, the up press we set the slot on did nothing in the
  -- client (2026-11-29), so the launcher always acts on the release.
  -- Checked in the client: useOnKeyDown = false on Forever.
  b:RegisterForClicks("AnyDown", "AnyUp")
  b:SetAttribute("useOnKeyDown", false)
  b:SetScript("PreClick", function(self, _, down)
    if locked() then
      if down then combatSay() end
      return
    end
    if down then
      -- a key repeat while held changes nothing
      if not (current and current.uid == uid and current.mode == "hold") then RingsModule.open(uid, "hold") end
      clearAttrs(self)
      return
    end
    if not current or current.uid ~= uid or current.mode ~= "hold" then
      clearAttrs(self)
      return
    end
    local k, out = aimNow()
    if out then current.moved = true end
    if current.edited or (not out and not current.moved and GetTime() - current.since < R().tapTime) then
      -- a tap, or the ring was edited while held: it stays open, nothing used
      current.mode = "tap"
      driver:EnableKeyboard(true)
      clearAttrs(self)
    elseif k then
      setAttrs(self, ns.RingSlot.attributes(current.ring.slots[k]))
    else
      clearAttrs(self)
    end
  end)
  b:SetScript("PostClick", function(_, _, down)
    if not down and current and current.uid == uid and current.mode == "hold" then RingsModule.close() end
  end)
  launchers[uid] = b
  return b
end

local function hasKey(ring)
  return type(ring.key) == "string" and ring.key ~= ""
end

-- The rings' uids and keys, to tell whether the bindings must change.
local function bindingsSig(list)
  local parts = {}
  for _, ring in ipairs(list) do
    parts[#parts + 1] = tostring(ring.uid) .. "=" .. (hasKey(ring) and ring.key or "")
  end
  return table.concat(parts, ";")
end

-- Launchers and override bindings from the store; out of combat only. The
-- bindings are made again only when the rings or their keys changed, so a
-- slot edit while a ring's key is held leaves that key alone.
local function rebuild()
  local list = ns.RingStore.mine().list
  local sig = bindingsSig(list)
  if sig ~= boundAs then
    boundAs = sig
    for _, b in pairs(launchers) do
      ClearOverrideBindings(b)
      clearAttrs(b)
    end
    for _, ring in ipairs(list) do
      local b = launcher(ring.uid)
      if hasKey(ring) then
        SetOverrideBindingClick(b, true, ring.key, b:GetName(), "LeftButton")
      end
    end
  end
  if current then
    local ring = ns.RingStore.get(current.uid)
    if ring then
      current.ring = ring
      relayout()
    else
      RingsModule.close()
    end
  end
end

function RingsModule.refresh()
  ns.Combat.after("rings:bindings", rebuild)
end

-- ---------------------------------------------------------------------------
-- Aim, Escape, clicks outside

local function onUpdate()
  if not current then return end
  local k
  if current.mode == "hold" then
    local out
    k, out = aimNow()
    if out then current.moved = true end
  else
    for i = 1, view.n do
      if ns.Skin.RingView.slotAt(view, i):IsMouseOver() then k = i; break end
    end
  end
  if k ~= view.aim then ns.Skin.RingView.setAim(view, k) end
end

-- Checked in the client: OnKeyDown with EnableKeyboard on our frame
-- and SetPropagateKeyboardInput(true) let every other key through.
local function onKeyDown(self, key)
  local esc = key == "ESCAPE" and current ~= nil
  if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(not esc) end
  if esc then RingsModule.close() end
end

-- ---------------------------------------------------------------------------
-- Dragging onto and off the ring

local function canEdit()
  return current ~= nil and not locked()
end

-- A slot edit on the open ring: the store tells every listener (the setup
-- window, the on-screen buttons and our own rebuild, which lays the ring out
-- again). While the key is held, its up press now uses nothing.
local function edited()
  current.edited = true
  ns.RingStore.changed(current.ring.uid)
end

-- A drop on slot k swaps: the dropped thing goes in, the old one on the cursor.
local function dropOn(k)
  if not canEdit() then return end
  local slot = ns.RingSlot.fromCursor()
  if not slot or not current.ring.slots[k] then return end
  ClearCursor()
  local old = ns.Rings.swapSlot(current.ring, k, slot)
  if old then ns.RingSlot.pickup(old) end
  edited()
end

local function dropOnPlus()
  if not canEdit() then return end
  local slot = ns.RingSlot.fromCursor()
  if not slot then return end
  if ns.Rings.addSlot(current.ring, slot) then
    ClearCursor()
    edited()
  else
    relayout()
  end
end

-- Dragging a slot off the ring puts it on the cursor and removes it.
local function dragOff(k)
  if not canEdit() then return end
  local slot = current.ring.slots[k]
  if not slot then return end
  ns.RingSlot.pickup(slot)
  ns.Rings.removeSlot(current.ring, k)
  edited()
end

local function cursorEmpty()
  return GetCursorInfo() == nil
end

-- Checked in the client: CURSOR_CHANGED fires when a drag starts and
-- ends; GLOBAL_MOUSE_UP fires on every mouse button release, after a click
-- has picked something up (else a click that picks up a bag item closes a
-- tap ring); Region:IsMouseOver. A tap ring closes on a release outside it
-- with nothing on the cursor, so the press that starts a drag from the bags
-- or the spell book keeps it open.
local function onEvent(_, event)
  if event == "PLAYER_REGEN_DISABLED" then
    RingsModule.close()
  elseif event == "CURSOR_CHANGED" then
    if canEdit() and canAdd(current.ring) ~= current.plus then relayout() end
  elseif event == "GLOBAL_MOUSE_UP" then
    if current and current.mode == "tap" and not view.holder:IsMouseOver() and cursorEmpty() then
      RingsModule.close()
    end
  elseif event == "PLAYER_LOGIN" then
    -- the character's name may only be known now (RingStore.charKey)
    ns.RingStore.changed()
  end
end

-- ---------------------------------------------------------------------------
-- The module

-- Once per session, out of combat (Core.init queues it).
local function create(spec)
  if view then return end
  local V = ns.Skin.RingView
  view = V.create(UIParent)
  driver = CreateFrame("Frame", nil, UIParent)
  driver:Hide()
  driver:SetScript("OnUpdate", onUpdate)
  driver:SetScript("OnKeyDown", onKeyDown)
  for i = 1, R().maxSlots do
    local b = V.slotAt(view, i)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnReceiveDrag", function() dropOn(i) end)
    b:SetScript("OnDragStart", function() dragOff(i) end)
    -- a slot click ends the ring in either mode (held: the key up then
    -- finds no ring and uses nothing)
    b:HookScript("PostClick", function()
      if current then RingsModule.close() end
    end)
  end
  view.plus.button:SetScript("OnReceiveDrag", dropOnPlus)
  events = CreateFrame("Frame")
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
  events:RegisterEvent("CURSOR_CHANGED")
  events:RegisterEvent("GLOBAL_MOUSE_UP")
  events:RegisterEvent("PLAYER_LOGIN")
  events:SetScript("OnEvent", onEvent)
  ns.RingStore.onChange(RingsModule.refresh)
  rebuild()
  -- the on-screen ring buttons (UI/RingButtons.lua) follow the store too
  local buttons = ns.UI and ns.UI.RingButtons
  if buttons then
    ns.RingStore.onChange(buttons.refresh)
    buttons.refresh()
  end
end

-- For tests and checks.
function RingsModule.state()
  return { view = view, driver = driver, launchers = launchers }
end

ns.Modules.define{
  id = ID,
  label = "Rings",
  kind = "misc",
  group = "actionbars",
  defaults = {},
  settings = {},
  create = create,
}

ns.RingsModule = RingsModule

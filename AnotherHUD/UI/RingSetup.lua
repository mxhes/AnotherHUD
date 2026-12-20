local ADDON, ns = ...

-- The radial menu's setup window (AnotherBars docs/mockups/APPROVED.md §8, mockup
-- 8-radial.html setup()): the rings of this character on the left ("+ New
-- ring", "Copy from character...", "Rings are this character's."), the
-- chosen ring on the right: name, key (a press-a-key field with "Clear"),
-- the on-screen button toggle, its slots with up / down / remove (six rows,
-- the mouse wheel scrolls), "+ Add slot" (UI/RingPicker.lua) and "Delete
-- ring". Also the small window widgets both windows draw with
-- (RingSetup.widgets): the skin's panel (Skin/Base.lua, as the empty ring's
-- hint of Skin/RingView.lua), buttons, input boxes, a check box, the
-- skin's lines and the approved button look at icon size.
--
-- Nothing here is secure: every edit goes to Core/RingStore.lua, whose
-- onChange listeners (ActionBars/Rings.lua: RingsModule.refresh, out of combat;
-- UI/RingButtons.lua) bring the secure frames along. Edits made on a ring's
-- own tables call RingStore.changed. The window is a plain frame at DIALOG
-- strata, movable, closed by Escape (UISpecialFrames) and when combat
-- starts; it does not open in combat. Built on the first open.
ns.UI = ns.UI or {}
local RingSetup = {}

local L = ns.L
local WIDTH, HEIGHT = 430, 300
local RIGHT = 144            -- left edge of the chosen ring's side
local VISIBLE_RINGS = 8
local VISIBLE_SLOTS = 6
-- Key capture: the modifiers in the game's order, the lone modifier keys
-- (they wait for the real key) and the mouse buttons a ring may take.
local MOD_ORDER = {
  { prefix = "ALT-", down = "IsAltKeyDown" },
  { prefix = "CTRL-", down = "IsControlKeyDown" },
  { prefix = "SHIFT-", down = "IsShiftKeyDown" },
}
local LONE = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true,
  SHIFT = true, CTRL = true, ALT = true, LMETA = true, RMETA = true, META = true }
local MOUSE = { MiddleButton = "BUTTON3", Button4 = "BUTTON4", Button5 = "BUTTON5" }

local ui     -- the window's state, see build()
local events -- closes both windows when combat starts

local function T() return ns.Theme end
local function D() return ns.Skin.Draw end
local function maxSlots() return ns.Theme.rings.maxSlots end

-- ---------------------------------------------------------------------------
-- Widgets (shared with UI/RingPicker.lua)

local W = {}
RingSetup.widgets = W

local function color(fs, c)
  fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
end

-- What W.restyle repaints after a skin switch: texts with their size and
-- palette color key (nil: the owner colors it), tinted textures with their
-- key, and the widgets W.paint draws. Weak, so dropped widgets go.
local texts = setmetatable({}, { __mode = "k" })   -- [fontString] = { size, key }
local tints = setmetatable({}, { __mode = "k" })   -- [texture] = { key, alpha }
local widgets = setmetatable({}, { __mode = "k" }) -- [wd] = true

-- The palette key of color table `c` in the active palette (nil if none).
local function keyOf(c)
  for k, v in pairs(ns.Look.colors()) do if v == c then return k end end
  return nil
end

local function setFont(fs, size, key)
  fs:SetFont(ns.Look.font(), size, "")
  texts[fs] = { size = size, key = key }
  if key then color(fs, ns.Look.colors()[key]) end
end

local function tintKey(tex, key, alpha)
  D().tint(tex, ns.Look.colors()[key], alpha)
  tints[tex] = { key = key, alpha = alpha }
end

function W.text(parent, size, c)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  setFont(fs, size, c and keyOf(c) or "ink")
  fs:SetJustifyH("LEFT")
  if c and not keyOf(c) then color(fs, c) end
  fs:SetText("")
  return fs
end

-- Repaints every text, tint and widget in the active skin's font and
-- palette (ActionBars.Style.restyle and every window open).
function W.restyle()
  for fs, t in pairs(texts) do setFont(fs, t.size, t.key) end
  for tex, t in pairs(tints) do tintKey(tex, t.key, t.alpha) end
  for wd in pairs(widgets) do W.paint(wd) end
end

-- Places a region at the mockup's offsets (x right, y down from the top left).
function W.place(region, parent, x, y)
  region:ClearAllPoints()
  region:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
end

-- A widget's look for its state: buttonFill with a 1 px buttonEdge line
-- (buttonEdgeHover on hover), white label; selected: a lighter fill, goldLine
-- edge, gold label; disabled: the disabled text color. An input-style widget
-- (wd.input) has inputFill and a dimmer edge.
function W.paint(wd)
  widgets[wd] = true
  local C, Th = ns.Look.colors(), T()
  local fill, edge
  if wd.input then
    fill = C.inputFill
    edge = (wd.active or wd.over) and C.buttonEdgeHover or Th.scaleColor(C.buttonEdge, 0.7)
  else
    fill = wd.selected and Th.scaleColor(C.buttonFill, 2.2) or C.buttonFill
    edge = (wd.selected or (wd.over and wd.enabled)) and C.buttonEdgeHover or C.buttonEdge
  end
  D().tint(wd.fill, fill)
  D().tintAll(wd.edge, edge)
  local text = C.buttonText
  if not wd.enabled then text = C.buttonTextDisabled
  elseif wd.selected then text = C.gold
  elseif wd.dim then text = C.hint end
  if wd.label then color(wd.label, text) end
  if wd.glyph then D().tint(wd.glyph, text) end
end

local function boxArt(wd, frame)
  wd.fill = D().tile(frame, "BACKGROUND")
  D().inset(wd.fill, frame, 0)
  wd.edge = D().rect(frame, "BORDER")
  D().placeRect(wd.edge, frame, 0, 1)
end

-- A small window button. W.onClick runs fn only while it is enabled.
function W.button(parent, w, h, label)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(w, h or 16)
  b:RegisterForClicks("LeftButtonUp")
  local wd = { frame = b, enabled = true, selected = false, over = false }
  boxArt(wd, b)
  wd.label = b:CreateFontString(nil, "OVERLAY")
  setFont(wd.label, 9, nil)
  wd.label:SetPoint("CENTER", b, "CENTER", 0, 0)
  wd.label:SetText(label or "")
  b:SetScript("OnEnter", function() wd.over = true; W.paint(wd) end)
  b:SetScript("OnLeave", function() wd.over = false; W.paint(wd) end)
  W.paint(wd)
  return wd
end

-- A button with the theme's arrow glyph turned up or down.
function W.arrow(parent, dir)
  local wd = W.button(parent, 16, 16, "")
  wd.glyph = wd.frame:CreateTexture(nil, "OVERLAY")
  wd.glyph:SetTexture(T().textures.arrow)
  wd.glyph:SetSize(8, 8)
  wd.glyph:SetPoint("CENTER", wd.frame, "CENTER", 0, 0)
  -- the arrow points right; SetRotation turns counter-clockwise
  wd.glyph:SetRotation(dir == "up" and math.pi / 2 or -math.pi / 2)
  W.paint(wd)
  return wd
end

function W.onClick(wd, fn)
  wd.frame:SetScript("OnClick", function(_, button)
    if wd.enabled then fn(button) end
  end)
end

function W.setEnabled(wd, on)
  wd.enabled = on and true or false
  if on then wd.frame:Enable() else wd.frame:Disable() end
  W.paint(wd)
end

function W.setSelected(wd, on)
  wd.selected = on and true or false
  W.paint(wd)
end

-- An input box (inputFill, a dim 1 px edge, white 9 pt text).
function W.field(parent, w, letters)
  local e = CreateFrame("EditBox", nil, parent)
  e:SetSize(w, 16)
  e:SetAutoFocus(false)
  e:SetMaxLetters(letters or 32)
  setFont(e, 9, nil)
  e:SetTextInsets(4, 4, 0, 0)
  e:SetTextColor(1, 1, 1, 1)
  local wd = { frame = e, input = true, enabled = true }
  boxArt(wd, e)
  e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  e:SetScript("OnEditFocusGained", function() wd.active = true; W.paint(wd) end)
  e:SetScript("OnEditFocusLost", function() wd.active = false; W.paint(wd) end)
  W.paint(wd)
  return e, wd
end

-- A check box with its label (the whole line is clickable); wd.on.
function W.check(parent, label)
  local b = CreateFrame("Button", nil, parent)
  b:SetSize(272, 15)
  b:RegisterForClicks("LeftButtonUp")
  local wd = { frame = b, enabled = true, on = false }
  local box = CreateFrame("Frame", nil, b)
  box:SetSize(11, 11)
  box:SetPoint("TOPLEFT", b, "TOPLEFT", 0, -2)
  wd.input = true
  boxArt(wd, box)
  wd.mark = D().tile(box, "ARTWORK")
  D().inset(wd.mark, box, 2)
  tintKey(wd.mark, "gold")
  wd.text = W.text(b, 9)
  wd.text:SetPoint("TOPLEFT", b, "TOPLEFT", 16, -3)
  wd.text:SetText(label)
  b:SetScript("OnEnter", function() wd.over = true; W.paint(wd) end)
  b:SetScript("OnLeave", function() wd.over = false; W.paint(wd) end)
  W.paint(wd)
  wd.mark:Hide()
  return wd
end

function W.setChecked(wd, on)
  wd.on = on and true or false
  if wd.on then wd.mark:Show() else wd.mark:Hide() end
end

-- A styled line of the skin's Lines pick (Theme.lineColors): gold, a groove
-- (dark line over a light one) or plain. W.placeRule lays it out.
function W.rule(parent)
  return { parent = parent, main = D().tile(parent, "ARTWORK"), light = D().tile(parent, "ARTWORK", 1) }
end

function W.placeRule(r, x, y, len, vertical)
  local Th = T()
  local C = ns.Look.colors()
  local lines = ns.Look.skin().lines
  local main, light = Th.lineColors(lines, lines == "gold" and C.divider or C.goldLine, C.panelTint)
  local function put(t, dx, dy)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", r.parent, "TOPLEFT", x + dx, -(y + dy))
    if vertical then t:SetSize(1, len) else t:SetSize(len, 1) end
  end
  put(r.main, 0, 0)
  D().tint(r.main, main)
  if light then
    put(r.light, vertical and 1 or 0, vertical and 0 or 1)
    D().tint(r.light, light, Th.skinScales.grooveLightAlpha)
    r.light:Show()
  else
    r.light:Hide()
  end
end

-- The approved button look (Skin/Base.lua) at icon size, with an icon.
function W.icon(parent, size)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(size, size)
  local st = { frame = f }
  ns.Skin.Base.build(st, CreateFrame("Frame", nil, f, "BackdropTemplate"), CreateFrame("Frame", nil, f))
  st.back:SetAllPoints(f)
  st.front:SetAllPoints(f)
  st.icon = st.back:CreateTexture(nil, "ARTWORK")
  return st
end

function W.layoutIcon(st)
  local level = (st.frame.GetFrameLevel and st.frame:GetFrameLevel()) or 1
  st.back:SetFrameLevel(level)
  st.front:SetFrameLevel(level + 1)
  local e = ns.Skin.Base.layout(st, {})
  D().inset(st.icon, st.frame, e)
  local c = T().button.iconCrop
  st.icon:SetTexCoord(c, 1 - c, c, 1 - c)
end

-- Icon and the unusable tint from a RingSlot.info / RingCatalog row.
function W.paintIcon(st, info)
  st.icon:SetTexture(info.icon)
  if info.usable then
    st.icon:SetVertexColor(1, 1, 1)
    st.icon:SetDesaturated(false)
  else
    local tint = ns.Look.iconTint(true, false, false)
    st.icon:SetVertexColor(tint[1], tint[2], tint[3])
    st.icon:SetDesaturated(true)
  end
end

-- A list row (22 px, a faint panel fill) with an icon and a name.
function W.row(parent, w)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(w, 22)
  local row = { frame = f }
  row.fill = D().tile(f, "BACKGROUND")
  D().inset(row.fill, f, 0)
  tintKey(row.fill, "panelTint", 0.6)
  row.icon = W.icon(f, 18)
  W.place(row.icon.frame, f, 2, 2)
  row.name = W.text(f, 9)
  texts[row.name].key = nil -- W.paintRow colors it (usable or not)
  W.place(row.name, f, 26, 6)
  return row
end

function W.paintRow(row, info)
  W.paintIcon(row.icon, info)
  row.name:SetText(info.name or "")
  color(row.name, info.usable and ns.Look.colors().ink or ns.Look.colors().hint)
end

-- A window in the skin's panel: DIALOG strata, movable, closed by Escape,
-- a gold title, a close button and the line under the title. Widgets go on
-- win.content (above the panel art).
-- Checked in the client: UISpecialFrames closes our named frame on
-- Escape; StartMoving / StopMovingOrSizing on a plain frame.
function W.window(name, w, h)
  local f = CreateFrame("Frame", name, UIParent)
  f:SetSize(w, h)
  f:SetFrameStrata("DIALOG")
  f:SetToplevel(true)
  f:EnableMouse(true)
  f:SetMovable(true)
  f:SetClampedToScreen(true)
  f:RegisterForDrag("LeftButton")
  f:SetScript("OnDragStart", function(self) self:StartMoving() end)
  f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  local win = { frame = f, w = w, h = h }
  ns.Skin.Base.build(win, CreateFrame("Frame", nil, f, "BackdropTemplate"), CreateFrame("Frame", nil, f))
  win.back:SetAllPoints(f)
  win.front:SetAllPoints(f)
  win.content = CreateFrame("Frame", nil, f)
  win.content:SetAllPoints(f)
  win.title = W.text(win.content, 12, ns.Look.colors().gold)
  W.place(win.title, win.content, 12, 10)
  win.close = W.button(win.content, 16, 16, "×")
  W.place(win.close.frame, win.content, w - 24, 8)
  W.onClick(win.close, function() f:Hide() end)
  win.rule = W.rule(win.content)
  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then special[#special + 1] = name end
  f:Hide()
  return win
end

-- The panel art for the current skin (on every open: the skin may change).
function W.layoutWindow(win)
  local level = (win.frame.GetFrameLevel and win.frame:GetFrameLevel()) or 1
  win.back:SetFrameLevel(level)
  win.front:SetFrameLevel(level + 1)
  win.content:SetFrameLevel(level + 2)
  ns.Skin.Base.layout(win, { shading = "Flat" })
  W.placeRule(win.rule, 10, 30, win.w - 20)
  W.restyle()
end

-- ---------------------------------------------------------------------------
-- Keys

-- The binding key for `key` with the held modifiers (ALT-, CTRL-, SHIFT- in
-- that order, the game's own order), or nil for a lone modifier key.
-- Checked in the client: IsShiftKeyDown / IsControlKeyDown /
-- IsAltKeyDown while OnKeyDown runs.
function RingSetup.keyFrom(key)
  if type(key) ~= "string" or key == "" or LONE[key] then return nil end
  local out = ""
  for _, m in ipairs(MOD_ORDER) do
    local down = _G[m.down]
    if type(down) == "function" and down() then out = out .. m.prefix end
  end
  return out .. key
end

-- A key as the player reads it: "SHIFT-F" -> "Shift-F", "BUTTON4" -> "Mouse 4".
function RingSetup.keyText(key)
  if type(key) ~= "string" or key == "" then return "" end
  local text = key:gsub("SHIFT%-", "Shift-"):gsub("CTRL%-", "Ctrl-"):gsub("ALT%-", "Alt-")
  text = text:gsub("BUTTON(%d+)", function(n) return L["Mouse %s"]:format(n) end)
  return text
end

local function say(msg)
  if ui then ui.message:SetText(msg or "") end
end

local function applyKey(uid, key)
  local ok, other = ns.RingStore.setKey(uid, key)
  if not ok and other then say(L["Already used by %s."]:format(other.name)) end
end

-- Takes `key` for ring `uid`: refused when another ring has it, asked first
-- when the game binds it to something.
-- Checked in the client: GetBindingAction(key) answers the normal
-- binding ("" for none), GetBindingName its readable name.
function RingSetup.takeKey(uid, key)
  local ring = ns.RingStore.get(uid)
  if not ring or ring.key == key then return end
  local other = ns.RingStore.takenBy(key, uid)
  if other then
    say(L["Already used by %s."]:format(other.name))
    return
  end
  local action = GetBindingAction(key)
  if type(action) == "string" and action ~= "" then
    local name = type(GetBindingName) == "function" and GetBindingName(action)
    if type(name) ~= "string" or name == "" then name = action end
    StaticPopup_Show("ANOTHERHUD_RINGS_KEY", RingSetup.keyText(key), name, { uid = uid, key = key })
    return
  end
  applyKey(uid, key)
end

-- ---------------------------------------------------------------------------
-- Confirm dialogs (our own StaticPopupDialogs entries)

-- Checked in the client: StaticPopup_Show(which, text1, text2, data)
-- passes data as OnAccept's second argument on Forever.
local function dialogs()
  local all = rawget(_G, "StaticPopupDialogs")
  if type(all) ~= "table" or all.ANOTHERHUD_RINGS_DELETE then return end
  local yes = rawget(_G, "YES") or L["Yes"]
  local no = rawget(_G, "NO") or L["No"]
  local function dialog(text, accept)
    return { text = text, button1 = yes, button2 = no, OnAccept = function(_, data) accept(data) end,
      timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3 }
  end
  all.ANOTHERHUD_RINGS_DELETE = dialog(L["Delete the ring \"%s\"?"], function(uid) ns.RingStore.delete(uid) end)
  all.ANOTHERHUD_RINGS_COPY = dialog(L["Replace your rings with %s's?"], function(charKey)
    ns.RingStore.copyFrom(charKey)
  end)
  all.ANOTHERHUD_RINGS_KEY = dialog(L["%s is bound to %s. Use it for this ring?"], function(data)
    applyKey(data.uid, data.key)
  end)
end

-- ---------------------------------------------------------------------------
-- Painting

local function selectedRing()
  return ui.uid and ns.RingStore.get(ui.uid) or nil
end

local function paintKey(ring)
  local wd = ui.key
  wd.active = ui.capturing
  if ui.capturing then
    wd.label:SetText(L["Press a key"])
    wd.dim = true
  else
    wd.label:SetText(RingSetup.keyText(ring and ring.key))
    wd.dim = false
  end
  W.paint(wd)
end

local function paintRings(list)
  local most = math.max(0, #list - VISIBLE_RINGS)
  if ui.ringScroll > most then ui.ringScroll = most end
  local shown = 0
  for i, row in ipairs(ui.ringRows) do
    local ring = list[i + ui.ringScroll]
    if ring then
      shown = i
      row.uid = ring.uid
      row.label:SetText(ring.name or "")
      W.setSelected(row, ring.uid == ui.uid)
      row.frame:Show()
    else
      row.uid = nil
      row.frame:Hide()
    end
  end
  W.place(ui.newRing.frame, ui.win.content, 12, 52 + shown * 20 + 6)
end

local function paintSlots(ring)
  local slots = ring.slots
  local n = #slots
  local most = math.max(0, n - VISIBLE_SLOTS)
  if ui.slotScroll > most then ui.slotScroll = most end
  for k, row in ipairs(ui.slotRows) do
    local i = k + ui.slotScroll
    if slots[i] then
      row.index = i
      W.paintRow(row, ns.RingSlot.info(slots[i]))
      W.setEnabled(row.up, i > 1)
      W.setEnabled(row.down, i < n)
      row.frame:Show()
    else
      row.index = nil
      row.frame:Hide()
    end
  end
  local more = n - VISIBLE_SLOTS - ui.slotScroll
  if more > 0 then
    ui.more:SetText(L["... %d more"]:format(more))
    ui.more:Show()
  else
    ui.more:Hide()
  end
  ui.slotsLabel:SetText(L["Slots (%d of %d)"]:format(n, maxSlots()))
  W.setEnabled(ui.addSlot, n < maxSlots())
end

-- Repaints the window from the store (also after every store change).
local function refresh()
  if not ui or not ui.frame:IsShown() then return end
  local list = ns.RingStore.mine().list
  if ui.uid and not ns.RingStore.get(ui.uid) then ui.uid = nil end
  if not ui.uid and list[1] then ui.uid = list[1].uid end
  paintRings(list)
  local ring = selectedRing()
  for _, region in ipairs(ui.right) do
    if ring then region:Show() else region:Hide() end
  end
  if not ring then
    ui.more:Hide()
    return
  end
  if not (ui.name.HasFocus and ui.name:HasFocus()) then ui.name:SetText(ring.name or "") end
  paintKey(ring)
  W.setChecked(ui.check, ring.button == true)
  paintSlots(ring)
end
RingSetup.refresh = refresh

-- ---------------------------------------------------------------------------
-- Actions

local function stopCapture()
  if not ui then return end
  ui.capturing = false
  ui.key.frame:EnableKeyboard(false)
  paintKey(selectedRing())
end

-- Checked in the client: EnableKeyboard and
-- SetPropagateKeyboardInput(false) on our button take every key (Escape
-- too) away from the game while the field waits.
local function startCapture()
  if not selectedRing() then return end
  ui.capturing = true
  say("")
  ui.name:ClearFocus()
  local b = ui.key.frame
  b:EnableKeyboard(true)
  if b.SetPropagateKeyboardInput then b:SetPropagateKeyboardInput(false) end
  paintKey(selectedRing())
end

local function captured(key)
  stopCapture()
  if ui.uid then RingSetup.takeKey(ui.uid, key) end
end

local function onKeyDown(_, key)
  if not ui.capturing then return end
  if key == "ESCAPE" then
    stopCapture()
    return
  end
  local full = RingSetup.keyFrom(key)
  if full then captured(full) end
end

local function onMouseDown(_, button)
  if not ui.capturing or not MOUSE[button] then return end
  captured(RingSetup.keyFrom(MOUSE[button]))
end

local function commitName()
  local ring = selectedRing()
  if not ring then return end
  local text = (ui.name:GetText() or ""):match("^%s*(.-)%s*$")
  if text == "" then
    ui.name:SetText(ring.name or "")
  elseif text ~= ring.name then
    ns.RingStore.rename(ring.uid, text)
  end
end

-- A name being typed goes to the ring it was typed for, before another
-- ring is chosen or made.
local function leaveName()
  commitName()
  ui.name:ClearFocus()
end

-- Chooses ring `uid`; an open picker follows.
local function choose(uid)
  if uid ~= ui.uid then
    leaveName()
    stopCapture()
    ui.slotScroll = 0
    say("")
  end
  ui.uid = uid
  refresh()
  local picker = ns.UI.RingPicker and ns.UI.RingPicker.state()
  if picker and picker.frame:IsShown() and picker.uid ~= uid then ns.UI.RingPicker.open(uid) end
end

local function newRing()
  leaveName()
  local list = ns.RingStore.mine().list
  local taken = {}
  for _, ring in ipairs(list) do taken[ring.name or ""] = true end
  local n = #list + 1
  while taken[L["Ring %d"]:format(n)] do n = n + 1 end
  local ring = ns.RingStore.new(L["Ring %d"]:format(n))
  ui.ringScroll = math.max(0, #list - VISIBLE_RINGS)
  choose(ring.uid)
end

-- An edit on the chosen ring's own tables (slots, the button flag), then the
-- store tells every listener.
local function editRing(fn)
  local ring = selectedRing()
  if not ring then return end
  fn(ring)
  ns.RingStore.changed(ring.uid)
end

local function hideCopy()
  if ui then ui.copyList.frame:Hide() end
end

local function showCopy()
  local cl = ui.copyList
  if cl.frame:IsShown() then
    cl.frame:Hide()
    return
  end
  local others = ns.RingStore.others()
  for i, charKey in ipairs(others) do
    local row = cl.rows[i]
    if not row then
      row = W.button(cl.frame, 156, 16, "")
      W.place(row.frame, cl.frame, 8, 26 + (i - 1) * 20)
      W.onClick(row, function()
        cl.frame:Hide()
        StaticPopup_Show("ANOTHERHUD_RINGS_COPY", row.charKey, nil, row.charKey)
      end)
      cl.rows[i] = row
    end
    row.charKey = charKey
    row.label:SetText(charKey)
    row.frame:Show()
  end
  for i = #others + 1, #cl.rows do cl.rows[i].frame:Hide() end
  if #others == 0 then cl.empty:Show() else cl.empty:Hide() end
  cl.frame:SetHeight(26 + math.max(1, #others) * 20 + 8)
  cl.frame:Show()
end

local function onHide()
  stopCapture()
  hideCopy()
  if ns.UI.RingPicker then ns.UI.RingPicker.close() end
end

-- ---------------------------------------------------------------------------
-- Building

-- The mouse wheel scrolls a list (ui[field] is its first shown entry - 1).
local function wheel(frame, field)
  frame:EnableMouseWheel(true)
  frame:SetScript("OnMouseWheel", function(_, delta)
    ui[field] = math.max(0, ui[field] - delta)
    refresh()
  end)
end

local function buildSlotRow(parent, k)
  local w = WIDTH - RIGHT - 14
  local row = W.row(parent, w)
  W.place(row.frame, parent, 0, (k - 1) * 24)
  row.up = W.arrow(row.frame, "up")
  row.down = W.arrow(row.frame, "down")
  row.remove = W.button(row.frame, 16, 16, "×")
  W.place(row.up.frame, row.frame, w - 58, 3)
  W.place(row.down.frame, row.frame, w - 40, 3)
  W.place(row.remove.frame, row.frame, w - 22, 3)
  W.onClick(row.up, function() editRing(function(r) ns.Rings.moveSlot(r, row.index, -1) end) end)
  W.onClick(row.down, function() editRing(function(r) ns.Rings.moveSlot(r, row.index, 1) end) end)
  W.onClick(row.remove, function() editRing(function(r) ns.Rings.removeSlot(r, row.index) end) end)
  return row
end

local function buildCopyList(win)
  local f = CreateFrame("Frame", nil, win.content)
  f:SetSize(172, 54)
  f:SetPoint("BOTTOMLEFT", win.content, "TOPLEFT", 4, -(HEIGHT - 48))
  f:SetClampedToScreen(true)
  f:EnableMouse(true)
  local cl = { frame = f, rows = {} }
  ns.Skin.Base.build(cl, CreateFrame("Frame", nil, f, "BackdropTemplate"), CreateFrame("Frame", nil, f))
  cl.back:SetAllPoints(f)
  cl.front:SetAllPoints(f)
  cl.title = W.text(f, 9, ns.Look.colors().hint)
  W.place(cl.title, f, 8, 10)
  cl.title:SetText(L["Copy from character..."])
  cl.empty = W.text(f, 9, ns.Look.colors().hint)
  W.place(cl.empty, f, 8, 30)
  cl.empty:SetText(L["No other character has rings yet."])
  f:Hide()
  return cl
end

local function layout()
  W.layoutWindow(ui.win)
  W.placeRule(ui.split, RIGHT - 12, 38, HEIGHT - 48, true)
  for _, row in ipairs(ui.slotRows) do W.layoutIcon(row.icon) end
  local cl = ui.copyList
  local level = (ui.win.content.GetFrameLevel and ui.win.content:GetFrameLevel()) or 1
  cl.frame:SetFrameLevel(level + 10)
  cl.back:SetFrameLevel(level + 10)
  cl.front:SetFrameLevel(level + 11)
  ns.Skin.Base.layout(cl, { shading = "Flat" })
end

local function build()
  local win = W.window("AnotherHUDRingSetup", WIDTH, HEIGHT)
  local f, c = win.frame, win.content
  f:SetPoint("CENTER", UIParent, "CENTER", -140, 40)
  win.title:SetText(L["AnotherHUD: Rings"])
  ui = { win = win, frame = f, uid = nil, capturing = false, ringRows = {}, slotRows = {},
    ringScroll = 0, slotScroll = 0, right = {} }
  ui.split = W.rule(c)

  -- left: the ring list
  local label = W.text(c, 9, ns.Look.colors().hint)
  W.place(label, c, 12, 38)
  label:SetText(L["Rings"])
  local listArea = CreateFrame("Frame", nil, c)
  listArea:SetSize(110, VISIBLE_RINGS * 20)
  W.place(listArea, c, 12, 52)
  wheel(listArea, "ringScroll")
  for i = 1, VISIBLE_RINGS do
    local row = W.button(listArea, 110, 16, "")
    W.place(row.frame, listArea, 0, (i - 1) * 20)
    W.onClick(row, function() if row.uid then choose(row.uid) end end)
    ui.ringRows[i] = row
  end
  ui.newRing = W.button(c, 110, 16, L["+ New ring"])
  W.onClick(ui.newRing, newRing)
  ui.copy = W.button(c, 110, 16, L["Copy from character..."])
  W.place(ui.copy.frame, c, 12, HEIGHT - 46)
  W.onClick(ui.copy, showCopy)
  local note = W.text(c, 8, ns.Look.colors().hint)
  W.place(note, c, 12, HEIGHT - 24)
  note:SetText(L["Rings are this character's."])
  ui.copyList = buildCopyList(win)

  -- right: the chosen ring
  local right = ui.right
  local function add(region) right[#right + 1] = region; return region end
  local nameLabel = add(W.text(c, 9, ns.Look.colors().hint))
  W.place(nameLabel, c, RIGHT, 43)
  nameLabel:SetText(L["Name"])
  ui.name = add((W.field(c, 140)))
  W.place(ui.name, c, RIGHT + 52, 40)
  ui.name:SetScript("OnEnterPressed", function(self) commitName(); self:ClearFocus() end)
  ui.name:HookScript("OnEditFocusLost", commitName)
  ui.name:SetScript("OnEscapePressed", function(self)
    local ring = selectedRing()
    self:SetText((ring and ring.name) or "")
    self:ClearFocus()
  end)

  local keyLabel = add(W.text(c, 9, ns.Look.colors().hint))
  W.place(keyLabel, c, RIGHT, 65)
  keyLabel:SetText(L["Key"])
  ui.key = W.button(c, 84, 16, "")
  ui.key.input = true
  ui.key.label:ClearAllPoints()
  ui.key.label:SetPoint("LEFT", ui.key.frame, "LEFT", 4, 0)
  add(ui.key.frame)
  W.place(ui.key.frame, c, RIGHT + 52, 62)
  W.onClick(ui.key, function() if not ui.capturing then startCapture() end end)
  ui.key.frame:SetScript("OnKeyDown", onKeyDown)
  ui.key.frame:SetScript("OnMouseDown", onMouseDown)
  ui.clear = W.button(c, 50, 16, L["Clear"])
  add(ui.clear.frame)
  W.place(ui.clear.frame, c, RIGHT + 140, 62)
  W.onClick(ui.clear, function()
    stopCapture()
    say("")
    if ui.uid then ns.RingStore.setKey(ui.uid, nil) end
  end)

  ui.check = W.check(c, L["Show on-screen button (move it in Edit Mode)"])
  add(ui.check.frame)
  W.place(ui.check.frame, c, RIGHT, 84)
  W.onClick(ui.check, function()
    editRing(function(r) r.button = not r.button end)
  end)

  ui.slotsLabel = add(W.text(c, 9, ns.Look.colors().hint))
  W.place(ui.slotsLabel, c, RIGHT, 106)
  ui.message = add(W.text(c, 9, ns.Look.colors().tipWarn))
  ui.message:SetJustifyH("RIGHT")
  ui.message:SetPoint("TOPRIGHT", c, "TOPRIGHT", -14, -106)
  local slotArea = add(CreateFrame("Frame", nil, c))
  slotArea:SetSize(WIDTH - RIGHT - 14, VISIBLE_SLOTS * 24)
  W.place(slotArea, c, RIGHT, 120)
  wheel(slotArea, "slotScroll")
  for k = 1, VISIBLE_SLOTS do ui.slotRows[k] = buildSlotRow(slotArea, k) end
  ui.more = W.text(c, 8, ns.Look.colors().hint)
  W.place(ui.more, c, RIGHT, 266)
  ui.addSlot = W.button(c, 90, 16, L["+ Add slot"])
  add(ui.addSlot.frame)
  W.place(ui.addSlot.frame, c, RIGHT, 278)
  W.onClick(ui.addSlot, function()
    if ui.uid and ns.UI.RingPicker then ns.UI.RingPicker.open(ui.uid) end
  end)
  ui.delete = W.button(c, 90, 16, L["Delete ring"])
  add(ui.delete.frame)
  W.place(ui.delete.frame, c, RIGHT + 96, 278)
  W.onClick(ui.delete, function()
    local ring = selectedRing()
    if ring then StaticPopup_Show("ANOTHERHUD_RINGS_DELETE", ring.name, nil, ring.uid) end
  end)

  f:SetScript("OnHide", onHide)
  ns.RingStore.onChange(refresh)
  events = CreateFrame("Frame")
  events:RegisterEvent("PLAYER_REGEN_DISABLED")
  events:SetScript("OnEvent", function() RingSetup.close() end)
end

-- ---------------------------------------------------------------------------
-- Open / close

-- Opens the setup on ring `uid` (nil: the chosen one, else the first). Not
-- in combat. An open ring closes first.
function RingSetup.open(uid)
  if InCombatLockdown() then
    ns.Util.say(L["Rings can't be set up in combat."])
    return false
  end
  if not ui then build() end
  dialogs()
  if ns.RingsModule and ns.RingsModule.openUid() then ns.RingsModule.close() end
  if uid and ns.RingStore.get(uid) then choose(uid) end
  layout()
  ui.frame:Show()
  refresh()
  return true
end

function RingSetup.close()
  if ns.UI.RingPicker then ns.UI.RingPicker.close() end
  if not ui then return end
  ui.frame:Hide()
  onHide()
end

-- For tests and checks: the window's state (ui.uid, ui.capturing, widgets).
function RingSetup.state()
  return ui
end

ns.UI.RingSetup = RingSetup

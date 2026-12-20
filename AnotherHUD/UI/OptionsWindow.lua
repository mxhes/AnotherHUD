local ADDON, ns = ...

-- The options window (APPROVED.md §13, mockup 13): a movable window with a
-- category list on the left and one scrolling page on the right, drawing the
-- page model of Core/OptionsPages.lua (rows are get / set pairs, so what the
-- window shows is always what the option holds). Look: Theme.optionsLook
-- (each skin's own options look: Blizzard, Graphite, else Modern);
-- W.refresh() re-reads every row and repaints. Widgets are adapted from
-- AnotherLedger's UI/OptionsPanel.lua. Client-only; every client call sits
-- inside a function. No secure frame is touched, so it also opens in combat.
-- UNVERIFIED (check in client): BackdropTemplate frames with WHITE8X8 fill and
-- edge, ScrollFrame with a mouse wheel, UISpecialFrames (Esc closes), the
-- ChatFrameExpandArrow texture rotated by SetRotation.
ns.UI = ns.UI or {}
local W = {}
ns.UI.OptionsWindow = W

local L = ns.L

local FRAME_NAME = "AnotherHUDOptions"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local frame, scroll, thumb, titleText, versionText, footerSetup
local navItems = {}   -- page id -> nav button
local pages = {}      -- page id -> page record (built on first select)
local widgets = {}    -- row id -> widget record { row, frame, refresh }
local paints = {}     -- functions (look) that repaint one thing
local selected        -- the page id on show
local look            -- the look in use

local function O() return ns.Theme.options end

local function currentSkin()
  local S = ns.UI.Settings
  return S and S.current and S.current("skin") or nil
end

local function c(name, alpha)
  local col = look.colors[name]
  return col[1], col[2], col[3], alpha or col[4] or 1
end

local function setFont(fs, size, bold)
  fs:SetFont(bold and look.fontBold or look.font, size, "")
end

local function text(parent, size, colorName, bold, justify)
  local fs = parent:CreateFontString(nil, "OVERLAY")
  fs:SetJustifyH(justify or "LEFT")
  paints[#paints + 1] = function()
    setFont(fs, size, bold)
    fs:SetTextColor(c(colorName))
  end
  paints[#paints](look)
  return fs
end

local function line(parent, colorName)
  local t = parent:CreateTexture(nil, "ARTWORK")
  t:SetTexture(WHITE)
  paints[#paints + 1] = function() t:SetVertexColor(c(colorName)) end
  paints[#paints](look)
  return t
end

-- A frame with a flat fill and a 1 px edge; `fill` and `edge` are color names
-- (edge may be changed with box.setEdge).
local function flat(parent, fill, edge)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  f:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
  f.fill, f.edge = fill, edge
  local function paint()
    f:SetBackdropColor(c(f.fill))
    f:SetBackdropBorderColor(c(f.edge))
  end
  f.repaint = paint
  paints[#paints + 1] = paint
  paint()
  return f
end

local function showTip(owner, label, tip)
  if not GameTooltip then return end
  GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
  GameTooltip:SetText(L[label] or label)
  if tip then GameTooltip:AddLine(L[tip] or tip, 1, 1, 1, true) end
  GameTooltip:Show()
end

local function hideTip()
  if GameTooltip then GameTooltip:Hide() end
end

local function hoverTip(btn, row)
  btn:SetScript("OnEnter", function(self)
    if self.onEnter then self.onEnter() end
    showTip(self, row.label or "", row.tooltip)
  end)
  btn:SetScript("OnLeave", function(self)
    if self.onLeave then self.onLeave() end
    hideTip()
  end)
end

-- A flat text button (footer, button rows). `row` (optional) gives it a tooltip.
local function makeButton(parent, label, width, onClick, row)
  local b = flat(parent, "button", "buttonEdge")
  b:SetSize(width, 22)
  local fs = text(b, 12, "text")
  fs:SetPoint("CENTER", b, "CENTER", 0, 0)
  fs:SetText(L[label] or label)
  b:EnableMouse(true)
  b:SetScript("OnMouseUp", function(_, button)
    if button == nil or button == "LeftButton" then onClick() end
  end)
  b:SetScript("OnEnter", function(self)
    self.edge = "accent"
    self.repaint()
    if row then showTip(self, row.label or label, row.tooltip) end
  end)
  b:SetScript("OnLeave", function(self)
    self.edge = "buttonEdge"
    self.repaint()
    hideTip()
  end)
  b.label = fs
  return b
end

-- The choice popup: a flat list under `anchor`, a click-away catcher behind
-- it; at most MAX_CHOICES rows show, the wheel scrolls the rest.
local MAX_CHOICES = 12
local popup, catcher

function W.closeChoices()
  if popup then popup:Hide() end
  if catcher then catcher:Hide() end
end

function W.openChoices(anchor, choices, current, onPick)
  look = look or ns.Theme.optionsLook(currentSkin())
  W.closeChoices()
  local o = O()
  if not catcher then
    catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:SetFrameLevel(1)
    catcher:SetScript("OnClick", function() W.closeChoices() end)
  end
  if not popup then
    popup = flat(UIParent, "inset", "edge")
    popup:SetFrameStrata("FULLSCREEN_DIALOG")
    popup:SetFrameLevel(10)
    popup:SetClampedToScreen(true)
    popup:EnableMouse(true)
    popup.scroll = CreateFrame("ScrollFrame", nil, popup)
    popup.scroll:SetPoint("TOPLEFT", popup, "TOPLEFT", 1, -1)
    popup.scroll:SetPoint("BOTTOMRIGHT", popup, "BOTTOMRIGHT", -1, 1)
    popup.scroll:EnableMouseWheel(true)
    popup.scroll:SetScript("OnMouseWheel", function(self, delta)
      local maxScroll = math.max(0, (popup.total or 0) - (popup.viewH or 0))
      self:SetVerticalScroll(math.min(maxScroll, math.max(0, (self:GetVerticalScroll() or 0) - delta * o.menuRow * 2)))
    end)
    popup.list = CreateFrame("Frame", nil, popup.scroll)
    popup.scroll:SetScrollChild(popup.list)
    popup.rows = {}
  end
  local count = #choices
  local width = math.max(anchor:GetWidth() or o.control, o.control)
  popup.viewH = math.min(count, MAX_CHOICES) * o.menuRow
  popup.total = count * o.menuRow
  popup:SetSize(width, popup.viewH + 2)
  popup.list:SetSize(width - 2, popup.total)
  popup.scroll:SetVerticalScroll(0)
  for i, choice in ipairs(choices) do
    local row = popup.rows[i]
    if not row then
      row = CreateFrame("Button", nil, popup.list)
      row.fill = row:CreateTexture(nil, "BACKGROUND")
      row.fill:SetTexture(WHITE)
      row.fill:SetAllPoints(row)
      row.fill:Hide()
      row.label = text(row, 12, "text")
      row.label:SetPoint("LEFT", row, "LEFT", 8, 0)
      row:SetScript("OnEnter", function(self) self.fill:Show() end)
      row:SetScript("OnLeave", function(self) self.fill:Hide() end)
      paints[#paints + 1] = function() row.fill:SetVertexColor(c("accent", 0.14)) end
      paints[#paints](look)
      popup.rows[i] = row
    end
    row:SetSize(width - 2, o.menuRow)
    row:ClearAllPoints()
    row:SetPoint("TOPLEFT", popup.list, "TOPLEFT", 0, -(i - 1) * o.menuRow)
    row.label:SetText(L[choice[2]] or tostring(choice[2]))
    row.label:SetTextColor(c(choice[1] == current and "accent" or "text"))
    row:SetScript("OnClick", function()
      W.closeChoices()
      onPick(choice[1])
    end)
    row:Show()
  end
  for i = count + 1, #popup.rows do popup.rows[i]:Hide() end
  popup:ClearAllPoints()
  popup:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
  catcher:Show()
  popup:Show()
end

-- Widgets -------------------------------------------------------------------
-- Each maker returns a widget record { frame, refresh, height }; the record
-- is put in `widgets` by the caller. `width` is the room the row may use.
local MAKE = {}

function MAKE.checkbox(parent, row, width)
  local btn = CreateFrame("Button", nil, parent)
  btn:SetSize(width, O().row)
  local box = flat(btn, "inset", "buttonEdge")
  box:SetSize(O().box, O().box)
  box:SetPoint("LEFT", btn, "LEFT", 0, 0)
  local tick = box:CreateTexture(nil, "OVERLAY")
  tick:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
  tick:SetPoint("CENTER", box, "CENTER", 0, 0)
  tick:SetSize(O().box + 6, O().box + 6)
  paints[#paints + 1] = function() tick:SetVertexColor(c("accent")) end
  paints[#paints](look)
  local label = text(btn, 12, "text")
  label:SetPoint("LEFT", btn, "LEFT", O().box + 7, 0)
  label:SetText(L[row.label] or row.label)
  local w = { row = row, frame = btn, value = false, height = O().row }
  function w.refresh()
    w.value = row.get() == true
    if w.value then tick:Show() else tick:Hide() end
    box.edge = w.value and "accent" or "buttonEdge"
    box.repaint()
  end
  btn.onEnter = function() box.edge = "accent"; box.repaint() end
  btn.onLeave = function() w.refresh() end
  btn:SetScript("OnClick", function()
    row.set(not w.value)
    w.refresh()
  end)
  hoverTip(btn, row)
  return w
end

function MAKE.text(parent, row, width)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(width, O().row)
  local fs = text(holder, 12, row.label and "gold" or "hint", false)
  fs:SetPoint("TOPLEFT", holder, "TOPLEFT", 0, -3)
  fs:SetWidth(width)
  if fs.SetWordWrap then fs:SetWordWrap(true) end
  local w = { row = row, frame = holder, height = O().row }
  function w.refresh()
    local body = type(row.text) == "function" and row.text() or row.text
    local shown = L[body] or body
    if row.label then shown = (L[row.label] or row.label) .. "  " .. shown end
    fs:SetText(shown)
    local h = fs.GetStringHeight and fs:GetStringHeight()
    w.height = (type(h) == "number" and h > 0 and h or 14) + 8
    holder:SetHeight(w.height)
  end
  return w
end

function MAKE.dropdown(parent, row, width)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(width, O().row)
  local label = text(holder, 12, "text")
  label:SetPoint("LEFT", holder, "LEFT", 0, 0)
  label:SetText(L[row.label] or row.label)
  local ctl = flat(holder, "inset", "buttonEdge")
  ctl:SetSize(O().control, 20)
  ctl:SetPoint("RIGHT", holder, "RIGHT", 0, 0)
  ctl:EnableMouse(true)
  local shown = text(ctl, 12, "text")
  shown:SetPoint("LEFT", ctl, "LEFT", 6, 0)
  shown:SetPoint("RIGHT", ctl, "RIGHT", -16, 0)
  local arrow = ctl:CreateTexture(nil, "OVERLAY")
  arrow:SetTexture(ns.Theme.textures.arrow)
  arrow:SetSize(10, 10)
  arrow:SetPoint("RIGHT", ctl, "RIGHT", -4, 0)
  arrow:SetRotation(-math.pi / 2)
  paints[#paints + 1] = function() arrow:SetVertexColor(c("accent")) end
  paints[#paints](look)
  local w = { row = row, frame = holder, value = nil, height = O().row }
  function w.refresh()
    w.value = row.get()
    local name = tostring(w.value)
    for _, choice in ipairs(row.choices()) do
      if choice[1] == w.value then name = L[choice[2]] or tostring(choice[2]) end
    end
    shown:SetText(name)
  end
  ctl:SetScript("OnMouseUp", function(_, button)
    if button ~= nil and button ~= "LeftButton" then return end
    W.openChoices(ctl, row.choices(), w.value, function(v)
      row.set(v)
      w.refresh()
    end)
  end)
  ctl:SetScript("OnEnter", function(self)
    self.edge = "accent"
    self.repaint()
    showTip(self, row.label, row.tooltip)
  end)
  ctl:SetScript("OnLeave", function(self)
    self.edge = "buttonEdge"
    self.repaint()
    hideTip()
  end)
  w.control = ctl
  return w
end

-- A slider: the label on the left, a rail with a thumb in the control column
-- and the value as a percent on the right. Left drag or a click on the rail
-- sets it, the wheel moves one step. `setFraction(f)` (0..1) and `step(n)` are
-- what the mouse scripts call (tests call them too).
function MAKE.slider(parent, row, width)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(width, O().row)
  local label = text(holder, 12, "text")
  label:SetPoint("LEFT", holder, "LEFT", 0, 0)
  label:SetText(L[row.label] or row.label)
  local valueText = text(holder, 11, "hint", false, "RIGHT")
  valueText:SetPoint("RIGHT", holder, "RIGHT", 0, 0)
  valueText:SetWidth(36)
  local railW = O().control - 42
  local track = CreateFrame("Frame", nil, holder)
  track:SetSize(railW, 20)
  track:SetPoint("RIGHT", holder, "RIGHT", -42, 0)
  track:EnableMouse(true)
  track:EnableMouseWheel(true)
  local rail = line(track, "buttonEdge")
  rail:SetPoint("LEFT", track, "LEFT", 0, 0)
  rail:SetPoint("RIGHT", track, "RIGHT", 0, 0)
  rail:SetHeight(3)
  local fill = line(track, "accent")
  fill:SetPoint("LEFT", track, "LEFT", 0, 0)
  fill:SetHeight(3)
  local thumb = flat(track, "text", "text")
  thumb:SetSize(10, 12)
  local w = { row = row, frame = holder, value = nil, height = O().row, track = track, valueText = valueText }
  local function show()
    local span = row.max - row.min
    local f = span > 0 and (w.value - row.min) / span or 0
    fill:SetWidth(math.max(1, f * railW))
    thumb:ClearAllPoints()
    thumb:SetPoint("CENTER", track, "LEFT", f * railW, 0)
    valueText:SetText(string.format("%d%%", w.value))
  end
  function w.refresh()
    w.value = row.get()
    show()
  end
  local function commit(value)
    value = ns.Util.clamp(value, row.min, row.max)
    if value == w.value then return end
    row.set(value)
    w.refresh()
  end
  function w.setFraction(f)
    f = ns.Util.clamp(f, 0, 1)
    local raw = row.min + f * (row.max - row.min)
    commit(row.min + math.floor((raw - row.min) / row.step + 0.5) * row.step)
  end
  function w.step(n) commit((w.value or row.min) + n * row.step) end
  -- UNVERIFIED (check in client): GetCursorPosition with the rail's scale
  local function fromCursor()
    local cx = select(1, GetCursorPosition())
    local left, scale = track:GetLeft(), track:GetEffectiveScale()
    if type(cx) == "number" and type(left) == "number" and type(scale) == "number" and scale > 0 then
      w.setFraction((cx / scale - left) / railW)
    end
  end
  track:SetScript("OnMouseDown", function(_, button)
    if button ~= nil and button ~= "LeftButton" then return end
    fromCursor()
    -- follow the cursor only while the button is held
    track:SetScript("OnUpdate", fromCursor)
  end)
  track:SetScript("OnMouseUp", function() track:SetScript("OnUpdate", nil) end)
  track:SetScript("OnMouseWheel", function(_, delta) w.step(delta > 0 and 1 or -1) end)
  track:SetScript("OnEnter", function(self) showTip(self, row.label, row.tooltip) end)
  track:SetScript("OnLeave", hideTip)
  return w
end

function MAKE.button(parent, row, width)
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(width, O().row + 4)
  local b = makeButton(holder, row.label, O().control, function() row.click() end, row)
  b:SetPoint("LEFT", holder, "LEFT", 0, 0)
  local w = { row = row, frame = holder, height = O().row + 4, button = b }
  function w.refresh() end
  return w
end

-- Pages ---------------------------------------------------------------------
local function pageWidth()
  return O().width - O().nav - 1 - 2 * O().pagePad - O().scrollBar - 2
end

local function arrowRotation(open) return open and -math.pi / 2 or 0 end

-- Places every header and row of a page under each other; closed fold-outs
-- hide their rows. Checkboxes go two to a line.
local function layout(pg)
  local o = O()
  local y = o.fold
  local colGap = o.colGap
  for _, sec in ipairs(pg.sections) do
    sec.y = y
    if sec.header then
      sec.header.frame:ClearAllPoints()
      sec.header.frame:SetPoint("TOPLEFT", pg.frame, "TOPLEFT", 0, -y)
      sec.header.frame:Show()
      sec.header.arrow:SetRotation(arrowRotation(pg.open[sec.data.id]))
      y = y + o.fold
    end
    local show = not sec.data.fold or pg.open[sec.data.id] == true
    local indent = sec.data.fold and 12 or 0
    local colW = (pageWidth() - indent - colGap) / 2
    local col = 0
    for _, w in ipairs(sec.widgets) do
      if not show then
        w.frame:Hide()
      else
        w.frame:ClearAllPoints()
        if w.row.type == "checkbox" then
          w.frame:SetWidth(colW)
          w.frame:SetPoint("TOPLEFT", pg.frame, "TOPLEFT", indent + col * (colW + colGap), -y)
          col = col + 1
          if col == 2 then col, y = 0, y + o.row end
        else
          if col ~= 0 then col, y = 0, y + o.row end
          w.frame:SetPoint("TOPLEFT", pg.frame, "TOPLEFT", indent, -y)
          y = y + w.height
        end
        w.frame:Show()
      end
    end
    if show and col ~= 0 then y = y + o.row end
    y = y + 4
  end
  pg.height = y
  pg.frame:SetHeight(y)
end

local function foldHeader(pg, sec)
  local o = O()
  local btn = CreateFrame("Button", nil, pg.frame)
  btn:SetSize(pageWidth(), o.fold)
  local top = line(btn, "divider")
  top:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
  top:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0)
  top:SetHeight(1)
  local arrow = btn:CreateTexture(nil, "OVERLAY")
  arrow:SetTexture(ns.Theme.textures.arrow)
  arrow:SetSize(12, 12)
  arrow:SetPoint("LEFT", btn, "LEFT", 0, 0)
  paints[#paints + 1] = function() arrow:SetVertexColor(c("accent")) end
  paints[#paints](look)
  local label = text(btn, 12, "text", true)
  label:SetPoint("LEFT", btn, "LEFT", 16, 0)
  label:SetText(L[sec.data.label] or sec.data.label)
  btn:SetScript("OnClick", function()
    pg.open[sec.data.id] = not pg.open[sec.data.id]
    layout(pg)
    W.updateThumb()
  end)
  return { frame = btn, arrow = arrow }
end

local function buildPage(id, data)
  local pg = { id = id, data = data, open = {}, sections = {} }
  pg.frame = CreateFrame("Frame", nil, scroll)
  pg.frame:SetSize(pageWidth(), O().height)
  local title = text(pg.frame, 13, "gold", true)
  title:SetPoint("TOPLEFT", pg.frame, "TOPLEFT", 0, 0)
  title:SetText(L[data.label] or data.label)
  for _, sdata in ipairs(data.sections) do
    local sec = { data = sdata, widgets = {} }
    if sdata.fold and sdata.label then sec.header = foldHeader(pg, sec) end
    for _, row in ipairs(sdata.rows) do
      local make = MAKE[row.type]
      if make then
        local w = make(pg.frame, row, pageWidth())
        widgets[row.id] = w
        sec.widgets[#sec.widgets + 1] = w
        w.refresh()
      end
    end
    pg.sections[#pg.sections + 1] = sec
  end
  layout(pg)
  pg.frame:Hide()
  return pg
end

-- The thumb of the thin scroll bar.
function W.updateThumb()
  if not thumb or not selected or not pages[selected] then return end
  local pg = pages[selected]
  local viewH = scroll:GetHeight() or O().height
  local total = pg.height or viewH
  if total <= viewH then thumb:Hide() return end
  local cur = scroll:GetVerticalScroll() or 0
  local h = math.max(20, viewH * viewH / total)
  local travel = viewH - h
  thumb:SetHeight(h)
  thumb:ClearAllPoints()
  thumb:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", O().scrollBar + 2, -(travel * cur / math.max(1, total - viewH)))
  thumb:Show()
end

local function scrollTo(value)
  local pg = pages[selected]
  local viewH = scroll:GetHeight() or O().height
  local maxScroll = math.max(0, (pg and pg.height or 0) - viewH)
  scroll:SetVerticalScroll(math.min(maxScroll, math.max(0, value)))
  W.updateThumb()
end

-- Nav -------------------------------------------------------------------------
local function paintNav()
  for id, item in pairs(navItems) do
    local on = id == selected
    if on then item.bar:Show() item.fill:Show() else item.bar:Hide() item.fill:Hide() end
    item.label:SetTextColor(c(on and "text" or "hint"))
  end
end

function W.select(id)
  if not frame then return false end
  local data
  for _, p in ipairs(ns.OptionsPages.pages()) do if p.id == id then data = p end end
  if not data then return false end
  if selected and pages[selected] then pages[selected].frame:Hide() end
  selected = id
  if not pages[id] then pages[id] = buildPage(id, data) end
  local pg = pages[id]
  scroll:SetScrollChild(pg.frame)
  pg.frame:Show()
  scroll:SetVerticalScroll(0)
  paintNav()
  W.updateThumb()
  return true
end

local function buildNav(parent)
  local o = O()
  local y = o.title + 8
  for _, p in ipairs(ns.OptionsPages.pages()) do
    local btn = CreateFrame("Button", nil, parent)
    btn:SetSize(o.nav, o.navItem)
    btn:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -y)
    local fill = btn:CreateTexture(nil, "BACKGROUND")
    fill:SetTexture(WHITE)
    fill:SetAllPoints(btn)
    paints[#paints + 1] = function() fill:SetVertexColor(c("accent", 0.08)) end
    paints[#paints](look)
    local bar = btn:CreateTexture(nil, "OVERLAY")
    bar:SetTexture(WHITE)
    bar:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0)
    bar:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0)
    bar:SetWidth(o.navBar)
    paints[#paints + 1] = function() bar:SetVertexColor(c("accent")) end
    paints[#paints](look)
    local label = text(btn, 12, "hint")
    label:SetPoint("LEFT", btn, "LEFT", 12, 0)
    label:SetText(L[p.label] or p.label)
    btn:SetScript("OnClick", function() W.select(p.id) end)
    navItems[p.id] = { frame = btn, fill = fill, bar = bar, label = label }
    y = y + o.navItem + o.navGap
  end
end

-- The window ---------------------------------------------------------------------
local function savePosition(f)
  if not ns.db then return end
  local fx, fy = f:GetCenter()
  local ux, uy = UIParent:GetCenter()
  if not (fx and fy and ux and uy) then return end
  ns.db.optionsPosition = { x = fx - ux, y = fy - uy }
end

local function place(f)
  local p = ns.db and ns.db.optionsPosition
  f:ClearAllPoints()
  if type(p) == "table" and ns.Util.isNumber(p.x) and ns.Util.isNumber(p.y) then
    f:SetPoint("CENTER", UIParent, "CENTER", p.x, p.y)
  else
    f:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  end
end

local function paintFrame(f)
  local t = ns.Theme
  if look.border == "rounded" then
    f:SetBackdrop({ bgFile = WHITE, edgeFile = t.textures.skinRounded, edgeSize = t.sizes.roundedEdge,
      insets = { left = t.sizes.roundedInset, right = t.sizes.roundedInset, top = t.sizes.roundedInset, bottom = t.sizes.roundedInset } })
  else
    f:SetBackdrop({ bgFile = WHITE, edgeFile = t.textures.frameBorder, edgeSize = t.sizes.backdropEdge,
      insets = { left = 4, right = 4, top = 4, bottom = 4 } })
  end
  f:SetBackdropColor(c("panel"))
  f:SetBackdropBorderColor(c("edge"))
end

function W.openEditMode()
  local combat = rawget(_G, "InCombatLockdown")
  if type(combat) == "function" and combat() then
    ns.Util.say(L["Edit Mode can't open in combat"])
    return
  end
  -- UNVERIFIED (check in client): ShowUIPanel(EditModeManagerFrame) from addon
  -- code opens Edit Mode without taint.
  pcall(function()
    local manager = rawget(_G, "EditModeManagerFrame")
    local show = rawget(_G, "ShowUIPanel")
    if type(show) == "function" and manager then show(manager) elseif manager and manager.Show then manager:Show() end
  end)
end

-- The drawing pieces for other windows (UI/SetupWizard.lua): the same flat
-- look, repainted by W.refresh() when the skin changes. Each call makes sure
-- a look exists first, so they work before the options window was built.
local function ensureLook()
  if not look then look = ns.Theme.optionsLook(currentSkin()) end
end

W.kit = {
  look = function() ensureLook() return look end,
  color = function(name, alpha) ensureLook() return c(name, alpha) end,
  flat = function(parent, fill, edge) ensureLook() return flat(parent, fill, edge) end,
  text = function(parent, size, colorName, bold, justify) ensureLook() return text(parent, size, colorName, bold, justify) end,
  line = function(parent, colorName) ensureLook() return line(parent, colorName) end,
  makeButton = function(parent, label, width, onClick, row) ensureLook() return makeButton(parent, label, width, onClick, row) end,
  -- the window background and edge (a BackdropTemplate frame), repainted on a skin change
  panel = function(f) ensureLook() paints[#paints + 1] = function() paintFrame(f) end paintFrame(f) end,
  -- registers fn(look) to run now and on every refresh
  paint = function(fn) ensureLook() paints[#paints + 1] = fn fn(look) end,
}

local function build()
  look = ns.Theme.optionsLook(currentSkin())
  local o = O()
  frame = CreateFrame("Frame", FRAME_NAME, UIParent, "BackdropTemplate")
  frame:SetSize(o.width, o.height)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    savePosition(self)
  end)
  paints[#paints + 1] = function() paintFrame(frame) end
  paintFrame(frame)

  titleText = text(frame, 13, "text", true)
  titleText:SetPoint("TOPLEFT", frame, "TOPLEFT", o.pad, -7)
  titleText:SetText("AnotherHUD")
  versionText = text(frame, 11, "hint")
  versionText:SetPoint("LEFT", titleText, "RIGHT", 8, 0)
  versionText:SetText(ns.UI.Settings and ns.UI.Settings.version and ns.UI.Settings.version() or "")
  local close = CreateFrame("Button", nil, frame)
  close:SetSize(20, 20)
  close:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -6, -3)
  local x = text(close, 14, "hint", false, "CENTER")
  x:SetPoint("CENTER", close, "CENTER", 0, 0)
  x:SetText("x")
  close:SetScript("OnClick", function() W.close() end)

  local top = line(frame, "divider")
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -o.title)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -o.title)
  top:SetHeight(1)
  local navLine = line(frame, "divider")
  navLine:SetPoint("TOPLEFT", frame, "TOPLEFT", o.nav, -o.title)
  navLine:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", o.nav, o.footer)
  navLine:SetWidth(1)
  local bottom = line(frame, "divider")
  bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, o.footer)
  bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, o.footer)
  bottom:SetHeight(1)

  local navHolder = CreateFrame("Frame", nil, frame)
  navHolder:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, 0)
  navHolder:SetSize(o.nav, o.height)
  buildNav(navHolder)

  scroll = CreateFrame("ScrollFrame", nil, frame)
  scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", o.nav + 1 + o.pagePad, -(o.title + 10))
  scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -(o.pagePad + o.scrollBar + 2), o.footer + 6)
  scroll:SetSize(pageWidth(), o.height - o.title - o.footer - 16)
  scroll:EnableMouseWheel(true)
  scroll:SetScript("OnMouseWheel", function(_, delta)
    scrollTo((scroll:GetVerticalScroll() or 0) - delta * 36)
  end)
  thumb = frame:CreateTexture(nil, "OVERLAY")
  thumb:SetTexture(WHITE)
  thumb:SetWidth(o.scrollBar)
  paints[#paints + 1] = function() thumb:SetVertexColor(c("buttonEdge")) end
  paints[#paints](look)

  local edit = makeButton(frame, "Edit Mode", 90, W.openEditMode)
  edit:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", o.pad, 6)
  footerSetup = makeButton(frame, "Run setup again", 120, function()
    local wizard = ns.UI.SetupWizard
    if wizard and wizard.open then wizard.open(1) end
  end)
  footerSetup:SetPoint("LEFT", edit, "RIGHT", 6, 0)
  local hint = text(frame, 11, "hint", false, "RIGHT")
  hint:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -o.pad, 12)
  hint:SetText("/ahud")

  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then table.insert(special, FRAME_NAME) end
  -- Escape hides the window through UISpecialFrames, past W.close: an open
  -- dropdown list and its click catcher must go with it
  frame:SetScript("OnHide", function() W.closeChoices() end)
  frame:Hide()
end

-- Re-reads every row and repaints (also after a skin or profile change).
function W.refresh()
  look = ns.Theme.optionsLook(currentSkin())
  for _, paint in ipairs(paints) do paint(look) end
  if not frame then return end
  paintNav()
  for _, w in pairs(widgets) do w.refresh() end
  for _, pg in pairs(pages) do layout(pg) end
  W.updateThumb()
end

-- Opens the window on a page: `target` is a page name ("qol"), a module id
-- (its page opens with the section that holds its switch) or nil (the page
-- last shown, General the first time). An unknown id shows General.
function W.open(target)
  if not ns.db then return end
  if not frame then build() end
  local pageId, sectionId
  if target == nil then
    pageId = selected or "general"
  else
    local p, s = ns.OptionsPages.sectionOf(target)
    pageId, sectionId = p or ns.OptionsPages.pageOf(target), s
  end
  place(frame)
  frame:Show()
  W.select(pageId)
  W.refresh()
  local pg = pages[pageId]
  if pg and sectionId then
    for _, sec in ipairs(pg.sections) do
      if sec.data.id == sectionId and sec.data.fold then
        pg.open[sectionId] = true
        layout(pg)
        scrollTo(sec.y or 0)
      end
    end
  end
end

function W.close()
  W.closeChoices()
  if frame then frame:Hide() end
end

function W.isShown()
  return frame ~= nil and frame:IsShown() == true
end

function W.toggle()
  if W.isShown() then W.close() else W.open() end
end

-- For tests and the other UI files: the widget of a row and the state.
function W.widget(rowId) return widgets[rowId] end
function W.page(id) return pages[id] end
function W.selected() return selected end
function W.frame() return frame end
function W.footerSetup() return footerSetup end
function W.popup() return popup end

-- Forgets everything (tests build a fresh window each time).
function W.reset()
  frame, scroll, thumb, titleText, versionText, footerSetup, selected, look = nil, nil, nil, nil, nil, nil, nil, nil
  navItems, pages, widgets, paints = {}, {}, {}, {}
  popup, catcher = nil, nil
end

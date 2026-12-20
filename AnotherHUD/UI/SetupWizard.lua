local ADDON, ns = ...

-- The first-run setup (APPROVED.md §14, mockup 14): four steps (skin, what
-- AnotherHUD draws, a few helpers, a closing note) in a small window drawn
-- with the options window's kit (UI/OptionsWindow.lua), so it follows the
-- skin. Every choice applies at once through the same calls as the options
-- window. The step is kept in ns.db.setup.step; Skip, Finish and Esc set
-- ns.db.setup.done. Client-only; every client call sits inside a function.
-- UNVERIFIED (check in client): layout and skin cards, Esc closing a second
-- special frame, the first-login flow.
ns.UI = ns.UI or {}
local Wiz = {}
ns.UI.SetupWizard = Wiz

local L = ns.L

local FRAME_NAME = "AnotherHUDSetup"
local WHITE = "Interface\\Buttons\\WHITE8X8"

local frame, titleCount, skipButton, backButton, nextButton, editButton
local bodies = {}        -- step -> body frame
local dots = {}          -- step -> texture
local options = {}       -- part / helper id -> { row, on, refresh }
local cards = {}         -- skin label -> { frame, selected, refresh }
local reloadNote = { shown = false }
local reloadText
local previewRec     -- the larger skin preview of step 1
local step = 1
local closing = false
local needsReload = false

local function T() return ns.Theme.setup end
local function kit() return ns.UI.OptionsWindow.kit end

local function rules() return ns.SetupRules end

local function S() return ns.UI.Settings end

-- The module ids of a part that exist (the action bars come from Settings).
local function idsOf(part)
  local out = {}
  if part.modules == "bars" then
    for _, bar in ipairs(S().bars()) do out[#out + 1] = bar.id end
    return out
  end
  for _, id in ipairs(part.modules) do
    if ns.Modules.get(id) then out[#out + 1] = id end
  end
  return out
end

local function setModule(id, on, isBar)
  local reload
  if isBar then
    reload = S().toggleBar(id, on)
  else
    local checklist = ns.EditMode and ns.EditMode.Checklist
    if checklist then reload = checklist.toggle(id, on) else reload = ns.Modules.setEnabled(id, on) end
  end
  if reload then needsReload = true end
end

-- Pieces -------------------------------------------------------------------------
local function heading(body, title, sub)
  local t = T()
  local k = kit()
  local h1 = k.text(body, 15, "gold", true)
  h1:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -14)
  h1:SetText(L[title] or title)
  local p = k.text(body, 12, "hint")
  p:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -38)
  p:SetWidth(t.width - 2 * t.pad)
  p:SetWordWrap(true)
  p:SetText(L[sub] or sub)
  return p
end

-- One checkbox row: a box, a bold title and a hint line. A click calls
-- set(not on); refresh() re-reads get().
local function option(parent, id, x, y, w, rowHeight, title, hint, get, set)
  local k = kit()
  local row = k.flat(parent, "inset", "divider")
  row:SetSize(w, rowHeight)
  row:SetPoint("TOPLEFT", parent, "TOPLEFT", x, -y)
  row:EnableMouse(true)
  local box = k.flat(row, "inset", "buttonEdge")
  box:SetSize(14, 14)
  box:SetPoint("TOPLEFT", row, "TOPLEFT", 8, -8)
  local mark = k.flat(box, "accent", "accent")
  mark:SetSize(8, 8)
  mark:SetPoint("CENTER", box, "CENTER", 0, 0)
  local name = k.text(row, 12, "text", true)
  name:SetPoint("TOPLEFT", row, "TOPLEFT", 30, -7)
  name:SetText(L[title] or title)
  local sub = k.text(row, 11, "hint")
  sub:SetPoint("TOPLEFT", row, "TOPLEFT", 30, -22)
  sub:SetWidth(w - 38)
  sub:SetWordWrap(true)
  sub:SetText(L[hint] or hint or "")
  local rec = { row = row, on = false }
  function rec.refresh()
    rec.on = get() == true
    if rec.on then mark:Show() else mark:Hide() end
    row.edge = rec.on and "accent" or "divider"
    row.repaint()
  end
  row:SetScript("OnMouseUp", function(_, button)
    if button ~= nil and button ~= "LeftButton" then return end
    set(not rec.on)
    rec.refresh()
  end)
  options[id] = rec
  rec.refresh()
  return rec
end

-- The steps ----------------------------------------------------------------------
-- A mini unit frame in a skin (the real Panel border code): a ring, a health
-- and a power bar. `paint(label)` redraws it for another skin.
local function miniFrame(parent, w, h, withText)
  local k = kit()
  local holder = CreateFrame("Frame", nil, parent)
  holder:SetSize(w, h)
  local panel = ns.Units.Parts.Panel.create(holder)
  local top = CreateFrame("Frame", nil, holder)
  top:SetAllPoints(holder)
  local d = h - 12
  local ring = top:CreateTexture(nil, "ARTWORK")
  ring:SetTexture(ns.Theme.textures.disc)
  ring:SetSize(d, d)
  ring:SetPoint("LEFT", top, "LEFT", 6, 0)
  local face = top:CreateTexture(nil, "OVERLAY")
  face:SetTexture(ns.Theme.textures.disc)
  face:SetSize(d - 4, d - 4)
  face:SetPoint("CENTER", ring, "CENTER", 0, 0)
  face:SetVertexColor(0.30, 0.42, 0.32)
  local barW = w - d - 20
  local hp = top:CreateTexture(nil, "ARTWORK")
  hp:SetSize(barW * 0.78, math.max(4, math.floor(h * 0.22)))
  local pw = top:CreateTexture(nil, "ARTWORK")
  pw:SetSize(barW * 0.55, math.max(3, math.floor(h * 0.14)))
  local name, value
  if withText then
    name = k.text(top, 10, "text")
    name:SetPoint("TOPLEFT", ring, "TOPRIGHT", 6, 0)
    value = k.text(top, 10, "text", false, "RIGHT")
    value:SetPoint("TOPRIGHT", top, "TOPRIGHT", -6, -5)
    hp:SetPoint("TOPLEFT", ring, "TOPRIGHT", 6, -14)
  else
    hp:SetPoint("TOPLEFT", ring, "TOPRIGHT", 6, -3)
  end
  pw:SetPoint("TOPLEFT", hp, "BOTTOMLEFT", 0, -3)
  local rec = { frame = holder, name = name, value = value }
  function rec.paint(label, hpColor)
    local pv = ns.Theme.skinPreview(label)
    panel:layout({ skin = pv.skin })
    local edge = pv.colors.panelBorder
    ring:SetVertexColor(edge[1], edge[2], edge[3], 1)
    for _, bar in ipairs({ hp, pw }) do bar:SetTexture(pv.texture.file) end
    local c = hpColor or { 0.25, 0.64, 0.30 }
    hp:SetVertexColor(c[1], c[2], c[3], 1)
    pw:SetVertexColor(0.24, 0.49, 0.85, 1)
    if name then name:SetText(L["Wren"]) end
    if value then value:SetText("5.2K") end
  end
  return rec
end

-- The larger preview of the picked skin, built once and repainted: a Player
-- frame with a cast bar, a Target frame, three buttons and a map corner.
local function buildPreview(body, y)
  local t = T()
  local k = kit()
  local p = t.preview
  local box = k.flat(body, "inset", "divider")
  box:SetSize(t.width - 2 * t.pad, p.height)
  box:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -y)
  local player = miniFrame(box, p.frameW, p.frameH, true)
  player.frame:SetPoint("TOPLEFT", box, "TOPLEFT", 10, -10)
  local cast = box:CreateTexture(nil, "ARTWORK")
  cast:SetSize(p.frameW * 0.62, 10)
  cast:SetPoint("TOPLEFT", player.frame, "BOTTOMLEFT", 0, -6)
  cast:SetVertexColor(0.85, 0.63, 0.23, 1)
  local castText = k.text(box, 10, "text")
  castText:SetPoint("LEFT", cast, "LEFT", 4, 0)
  castText:SetText(L["Frostbolt"])
  local target = miniFrame(box, p.frameW, p.frameH, true)
  target.frame:SetPoint("TOPLEFT", box, "TOPLEFT", 190, -10)
  local buttons = {}
  for i = 1, 3 do
    local b = miniFrame(box, 26, 26, false)
    b.frame:SetPoint("TOPLEFT", box, "TOPLEFT", 366 + (i - 1) * 30, -12)
    buttons[i] = b
  end
  local map = miniFrame(box, 56, 56, false)
  map.frame:SetPoint("TOPLEFT", box, "TOPLEFT", 458, -24)
  local rec = { frame = box, skin = nil }
  function rec.paint(label)
    local pv = ns.Theme.skinPreview(label)
    rec.skin = label
    player.paint(label)
    target.paint(label, { 0.77, 0.27, 0.27 })
    target.name:SetText(L["Gruk"])
    target.value:SetText("100%")
    cast:SetTexture(pv.texture.file)
    for _, b in ipairs(buttons) do b.paint(label) end
    map.paint(label)
  end
  return rec
end

local function buildSkin(body)
  local t = T()
  local k = kit()
  heading(body, "Welcome to AnotherHUD",
    "Pick a look. It applies to all unit frames, bars and the minimap at once, and you can change it any time in the options window.")
  local choices = ns.Theme.skinChoices
  local cardW = (t.width - 2 * t.pad - (#choices - 1) * t.gap) / #choices
  local preview
  local function paintPreview() if preview then preview.paint(S().current("skin")) end end
  for i, skin in ipairs(choices) do
    local card = k.flat(body, "inset", "buttonEdge")
    card:SetSize(cardW, t.cardHeight)
    card:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad + (i - 1) * (cardW + t.gap), -84)
    card:EnableMouse(true)
    local mini = miniFrame(card, cardW - 10, t.preview.cardFrameH, false)
    mini.frame:SetPoint("TOPLEFT", card, "TOPLEFT", 5, -5)
    mini.paint(skin)
    local label = k.text(card, 12, "text", false, "CENTER")
    label:SetPoint("BOTTOM", card, "BOTTOM", 0, 7)
    label:SetText(L[skin] or skin)
    local rec = { frame = card, mini = mini, selected = false }
    function rec.refresh()
      rec.selected = S().current("skin") == skin
      card.edge = rec.selected and "accent" or "buttonEdge"
      card.repaint()
      label:SetTextColor(k.color(rec.selected and "text" or "hint"))
      if rec.selected then paintPreview() end
    end
    k.paint(function() rec.refresh() end)
    card:SetScript("OnMouseUp", function(_, button)
      if button ~= nil and button ~= "LeftButton" then return end
      local _, reload = S().setAll("skin", skin)
      if reload then needsReload = true end
      for _, c in pairs(cards) do c.refresh() end
    end)
    cards[skin] = rec
  end
  local y = 84 + t.cardHeight + 10
  preview = buildPreview(body, y)
  previewRec = preview
  local nt = k.text(body, 11, "hint")
  nt:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -(y + t.preview.height + 8))
  nt:SetText(L["Your unit frames and bars change as you click a card, so you see the result right away."])
  paintPreview()
end

local function buildParts(body)
  local t = T()
  heading(body, "What should AnotherHUD draw?",
    "Everything is on to start. Turn off a part to keep Blizzard's own version of it.")
  local y = 70
  for _, part in ipairs(rules().PARTS) do
    local ids = idsOf(part)
    if #ids > 0 then
      local isBar = part.modules == "bars"
      option(body, part.id, t.pad, y, t.width - 2 * t.pad, t.rowHeight, part.label, part.tooltip,
        function()
          for _, id in ipairs(ids) do
            if ns.Modules.isEnabled(id) then return true end
          end
          return false
        end,
        function(on)
          for _, id in ipairs(ids) do setModule(id, on, isBar) end
        end)
      y = y + t.rowHeight + t.rowGap
    end
  end
end

local function buildHelpers(body)
  local t = T()
  heading(body, "Small helpers",
    "These are the most useful ones. All of them, and many more, are in the options window under Quality of life.")
  local colW = (t.width - 2 * t.pad - t.gap) / 2
  local n = 0
  for _, id in ipairs(rules().HELPERS) do
    local spec = ns.Modules.get(id)
    if spec then
      local col, row = n % 2, math.floor(n / 2)
      option(body, id, t.pad + col * (colW + t.gap), 80 + row * (t.rowHeightTall + t.rowGap), colW,
        t.rowHeightTall, spec.label, spec.tooltip,
        function() return ns.Modules.isEnabled(id) end,
        function(on) setModule(id, on, false) end)
      n = n + 1
    end
  end
end

local function buildDone(body)
  local t = T()
  local k = kit()
  heading(body, "You're set", "Three things worth knowing:")
  local lines = {
    "Edit Mode moves and scales every frame and bar. The Edit Mode button below opens it now.",
    "The minimap button, or /ahud, opens the options window.",
    "Run setup again, in the options window or the minimap button's menu, shows this setup once more.",
  }
  local y = 76
  for _, line in ipairs(lines) do
    local fs = k.text(body, 12, "text")
    fs:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -y)
    fs:SetWidth(t.width - 2 * t.pad)
    fs:SetWordWrap(true)
    fs:SetText(L[line] or line)
    y = y + 36
  end
  reloadText = k.text(body, 12, "gold", true)
  reloadText:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -y - 8)
  reloadText:SetText(L["Type /reload to apply your choices."])
  reloadText:Hide()
end

-- Navigation ---------------------------------------------------------------------
local function paintDots()
  local k = kit()
  for i, d in ipairs(dots) do d:SetVertexColor(k.color(i == step and "accent" or "divider")) end
end

local function show(n)
  local total = #rules().STEPS
  step = math.max(1, math.min(total, n))
  if ns.db and ns.db.setup then ns.db.setup.step = step end
  for i, body in ipairs(bodies) do
    if i == step then body:Show() else body:Hide() end
  end
  for _, rec in pairs(options) do rec.refresh() end
  for _, rec in pairs(cards) do rec.refresh() end
  titleCount:SetText(string.format(L["%d of %d"], step, total))
  if step == total then skipButton:Hide() else skipButton:Show() end
  if step == total then editButton:Show() else editButton:Hide() end
  nextButton.label:SetText(L[step == total and "Finish" or "Next"])
  backButton:SetAlpha(step == 1 and 0.4 or 1)
  reloadNote.shown = step == total and needsReload
  if reloadText then
    if reloadNote.shown then reloadText:Show() else reloadText:Hide() end
  end
  paintDots()
end

local function done()
  if ns.db and ns.db.setup then ns.db.setup.done = true end
  closing = true
  if frame then frame:Hide() end
  closing = false
end

function Wiz.next()
  if not frame then return end
  if rules().stepAfter(step) then show(step + 1) else done() end
end

function Wiz.back()
  if not frame then return end
  local before = rules().stepBefore(step)
  if before then show(before) end
end

function Wiz.skip() done() end
function Wiz.finish() done() end

-- The window ---------------------------------------------------------------------
local function build()
  local t = T()
  local k = kit()
  frame = CreateFrame("Frame", FRAME_NAME, UIParent, "BackdropTemplate")
  frame:SetSize(t.width, t.height)
  frame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
  frame:SetFrameStrata("DIALOG")
  frame:SetToplevel(true)
  frame:SetClampedToScreen(true)
  frame:EnableMouse(true)
  frame:SetMovable(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", function(self) self:StartMoving() end)
  frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing() end)
  frame:SetScript("OnHide", function(self)
    -- Esc (UISpecialFrames) and any other hide of the wizard count as Skip;
    -- a hidden UIParent (Alt-Z, Hide UI for screenshots, a cinematic) leaves
    -- the wizard's own shown flag set and is no Skip
    if self:IsShown() then return end
    if not closing and ns.db and ns.db.setup then ns.db.setup.done = true end
  end)
  k.panel(frame)

  local title = k.text(frame, 13, "text", true)
  title:SetPoint("TOPLEFT", frame, "TOPLEFT", 10, -7)
  title:SetText(L["AnotherHUD setup"])
  titleCount = k.text(frame, 11, "hint")
  titleCount:SetPoint("LEFT", title, "RIGHT", 8, 0)
  skipButton = CreateFrame("Button", nil, frame)
  skipButton:SetSize(90, 20)
  skipButton:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, -3)
  local skipText = k.text(skipButton, 11, "hint", false, "RIGHT")
  skipText:SetPoint("RIGHT", skipButton, "RIGHT", 0, 0)
  skipText:SetText(L["Skip setup"])
  skipButton:SetScript("OnClick", function() Wiz.skip() end)

  local top = k.line(frame, "divider")
  top:SetPoint("TOPLEFT", frame, "TOPLEFT", 1, -t.title)
  top:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -1, -t.title)
  top:SetHeight(1)
  local bottom = k.line(frame, "divider")
  bottom:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 1, t.footer)
  bottom:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -1, t.footer)
  bottom:SetHeight(1)

  local builders = { buildSkin, buildParts, buildHelpers, buildDone }
  for i, build_ in ipairs(builders) do
    local body = CreateFrame("Frame", nil, frame)
    body:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -t.title - 1)
    body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, t.footer + 1)
    bodies[i] = body
    build_(body)
    body:Hide()
  end

  backButton = k.makeButton(frame, "Back", 70, function() Wiz.back() end)
  backButton:SetPoint("BOTTOMLEFT", frame, "BOTTOMLEFT", 12, 8)
  nextButton = k.makeButton(frame, "Next", 80, function() Wiz.next() end)
  nextButton:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -12, 8)
  editButton = k.makeButton(frame, "Edit Mode", 90, function() ns.UI.OptionsWindow.openEditMode() end)
  editButton:SetPoint("RIGHT", nextButton, "LEFT", -8, 0)
  for i = 1, #rules().STEPS do
    local d = frame:CreateTexture(nil, "OVERLAY")
    d:SetTexture(WHITE)
    d:SetSize(7, 7)
    d:SetPoint("BOTTOM", frame, "BOTTOM", (i - (#rules().STEPS + 1) / 2) * 13, 17)
    dots[i] = d
  end
  k.paint(paintDots)

  local special = rawget(_G, "UISpecialFrames")
  if type(special) == "table" then table.insert(special, FRAME_NAME) end
  frame:Hide()
end

-- Shows the wizard on `n` (1..4; nil: the saved step, else 1).
function Wiz.open(n)
  if not ns.db or not ns.db.setup then return end
  if not frame then build() end
  needsReload = false
  frame:Show()
  show(n or ns.db.setup.step or 1)
end

-- Opens the wizard by itself while the setup is not done (a fresh install, or
-- a /reload mid-way: it resumes on the saved step). In combat it waits for the
-- end of combat (the queue keeps one entry).
function Wiz.maybeOpen()
  if not ns.db or not rules().shouldOpen(ns.db.setup, false) then return end
  ns.Combat.after("setup", function()
    if ns.db and rules().shouldOpen(ns.db.setup, false) and not Wiz.isShown() then Wiz.open() end
  end)
end

function Wiz.close()
  closing = true
  if frame then frame:Hide() end
  closing = false
end

function Wiz.isShown() return frame ~= nil and frame:IsShown() == true end

-- For tests and the other UI files.
function Wiz.step() return step end
function Wiz.frame() return frame end
function Wiz.card(skin) return cards[skin] end
function Wiz.preview() return previewRec end
function Wiz.box(id) return options[id] end
function Wiz.reloadNote() return reloadNote end
function Wiz.editButton() return editButton end

function Wiz.reset()
  frame, titleCount, skipButton, backButton, nextButton, editButton, reloadText = nil, nil, nil, nil, nil, nil, nil
  bodies, dots, options, cards = {}, {}, {}, {}
  previewRec = nil
  reloadNote = { shown = false }
  step, closing, needsReload = 1, false, false
end

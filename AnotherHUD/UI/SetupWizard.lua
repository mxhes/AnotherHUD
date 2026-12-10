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
local function buildSkin(body)
  local t = T()
  local k = kit()
  heading(body, "Welcome to AnotherHUD",
    "Pick a look. It applies to all unit frames, bars and the minimap at once, and you can change it any time in the options window.")
  local choices = ns.Theme.skinChoices
  local cardW = (t.width - 2 * t.pad - (#choices - 1) * t.gap) / #choices
  for i, skin in ipairs(choices) do
    local card = k.flat(body, "inset", "buttonEdge")
    card:SetSize(cardW, t.cardHeight)
    card:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad + (i - 1) * (cardW + t.gap), -84)
    card:EnableMouse(true)
    local sw = ns.Theme.skinSwatches[skin] or ns.Theme.skinSwatches.Modern
    local swatch = CreateFrame("Frame", nil, card, "BackdropTemplate")
    swatch:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    swatch:SetBackdropColor(ns.Theme.hexToRGB(sw.fill))
    swatch:SetBackdropBorderColor(ns.Theme.hexToRGB(sw.edge))
    swatch:SetPoint("TOPLEFT", card, "TOPLEFT", 6, -6)
    swatch:SetPoint("TOPRIGHT", card, "TOPRIGHT", -6, -6)
    swatch:SetHeight(38)
    local ring = swatch:CreateTexture(nil, "ARTWORK")
    ring:SetTexture(ns.Theme.textures.disc)
    ring:SetVertexColor(ns.Theme.hexToRGB(sw.edge))
    ring:SetSize(22, 22)
    ring:SetPoint("LEFT", swatch, "LEFT", 6, 0)
    local hole = swatch:CreateTexture(nil, "OVERLAY")
    hole:SetTexture(ns.Theme.textures.disc)
    hole:SetVertexColor(ns.Theme.hexToRGB(sw.fill))
    hole:SetSize(16, 16)
    hole:SetPoint("CENTER", ring, "CENTER", 0, 0)
    local green = swatch:CreateTexture(nil, "ARTWORK")
    green:SetTexture(WHITE)
    green:SetVertexColor(0.25, 0.64, 0.30)
    green:SetSize(36, 8)
    green:SetPoint("TOPLEFT", ring, "TOPRIGHT", 6, -3)
    local blue = swatch:CreateTexture(nil, "ARTWORK")
    blue:SetTexture(WHITE)
    blue:SetVertexColor(0.24, 0.49, 0.85)
    blue:SetSize(36, 6)
    blue:SetPoint("TOPLEFT", green, "BOTTOMLEFT", 0, -4)
    local label = k.text(card, 12, "text", false, "CENTER")
    label:SetPoint("BOTTOM", card, "BOTTOM", 0, 7)
    label:SetText(L[skin] or skin)
    local rec = { frame = card, selected = false }
    function rec.refresh()
      rec.selected = S().current("skin") == skin
      card.edge = rec.selected and "accent" or "buttonEdge"
      card.repaint()
      label:SetTextColor(k.color(rec.selected and "text" or "hint"))
    end
    k.paint(function() rec.refresh() end)
    card:SetScript("OnMouseUp", function(_, button)
      if button ~= nil and button ~= "LeftButton" then return end
      S().setAll("skin", skin)
      for _, c in pairs(cards) do c.refresh() end
    end)
    cards[skin] = rec
  end
  local note = k.flat(body, "panel", "divider")
  note:SetPoint("TOPLEFT", body, "TOPLEFT", t.pad, -84 - t.cardHeight - 14)
  note:SetPoint("TOPRIGHT", body, "TOPRIGHT", -t.pad, -84 - t.cardHeight - 14)
  note:SetHeight(34)
  local nt = k.text(note, 11, "hint")
  nt:SetPoint("LEFT", note, "LEFT", 10, 0)
  nt:SetText(L["Your unit frames and bars change as you click a card, so you see the result right away."])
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
  frame:SetScript("OnHide", function()
    -- Esc (UISpecialFrames) and any other hide count as Skip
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
function Wiz.box(id) return options[id] end
function Wiz.reloadNote() return reloadNote end
function Wiz.editButton() return editButton end

function Wiz.reset()
  frame, titleCount, skipButton, backButton, nextButton, editButton, reloadText = nil, nil, nil, nil, nil, nil, nil
  bodies, dots, options, cards = {}, {}, {}, {}
  reloadNote = { shown = false }
  step, closing, needsReload = 1, false, false
end

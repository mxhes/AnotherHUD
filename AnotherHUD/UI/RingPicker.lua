local ADDON, ns = ...

-- The radial menu's picker (AnotherBars docs/mockups/APPROVED.md §8, mockup
-- 8-radial.html picker()): 'Add to "<ring>"' with the tabs Mounts / Toys /
-- Items / Spells, a search box that filters as you type and six rows (the
-- mouse wheel scrolls) from Core/RingCatalog.lua, each with an Add button.
-- Add puts the slot at the end of the ring and keeps the picker open; at
-- 12 slots the Add buttons grey out. Drawn with the setup window's widgets
-- (UI/RingSetup.lua, RingSetup.widgets).
--
-- A plain frame (nothing secure): Add goes to Core/Rings.lua and
-- RingStore.changed, whose listeners bring the secure frames along. Closes
-- with the setup window, on Escape and when combat starts. Item names the
-- client has not cached yet are missing from the first list: while the
-- picker is open, GET_ITEM_INFO_RECEIVED reads the list again.
ns.UI = ns.UI or {}
local RingPicker = {}

local L = ns.L
local WIDTH, HEIGHT = 260, 300
local VISIBLE = 6
local TABS = {
  { id = "mounts", label = "Mounts", x = 12, w = 56 },
  { id = "toys", label = "Toys", x = 72, w = 50 },
  { id = "items", label = "Items", x = 126, w = 50 },
  { id = "spells", label = "Spells", x = 180, w = 50 },
}
local RELOAD_DELAY = 0.2

local p -- the window's state, see build()

local function W() return ns.UI.RingSetup.widgets end
local function T() return ns.Theme end

local function ring()
  return p and p.uid and ns.RingStore.get(p.uid) or nil
end

-- ---------------------------------------------------------------------------
-- Painting

local function paint()
  if not p or not p.frame:IsShown() then return end
  local Wd = W()
  local r = ring()
  if not r then
    RingPicker.close()
    return
  end
  p.win.title:SetText(L["Add to \"%s\""]:format(r.name or ""))
  for _, tab in ipairs(TABS) do Wd.setSelected(p.tabs[tab.id], tab.id == p.tab) end
  local most = math.max(0, #p.rows - VISIBLE)
  if p.scroll > most then p.scroll = most end
  local room = #r.slots < T().rings.maxSlots
  for k, rw in ipairs(p.rowWidgets) do
    local row = p.rows[k + p.scroll]
    rw.row = row
    if row then
      Wd.paintRow(rw, row)
      Wd.setEnabled(rw.add, room)
      rw.frame:Show()
    else
      rw.frame:Hide()
    end
  end
  if #p.rows == 0 then p.empty:Show() else p.empty:Hide() end
end

-- The rows of the tab, filtered by the search text.
local function filter()
  p.rows = ns.RingCatalog.filter(p.all, p.text)
  paint()
end

-- Reads the tab's list again (bags and journals may have changed).
local function reload()
  p.all = ns.RingCatalog.list(p.tab)
  filter()
end

-- GET_ITEM_INFO_RECEIVED comes in bursts: one reload a moment after the first.
-- Checked in the client: GET_ITEM_INFO_RECEIVED fires for the items
-- the first list could not name.
local function reloadSoon()
  if p.pending then return end
  local timer = rawget(_G, "C_Timer")
  if type(timer) ~= "table" or type(timer.After) ~= "function" then
    reload()
    return
  end
  p.pending = true
  timer.After(RELOAD_DELAY, function()
    p.pending = false
    if p.frame:IsShown() then reload() end
  end)
end

-- ---------------------------------------------------------------------------
-- Actions

function RingPicker.setTab(id)
  p.tab = id
  p.scroll = 0
  reload()
end

local function add(row)
  local r = ring()
  if not r or not row then return end
  if ns.Rings.addSlot(r, ns.Util.copy(row.slot)) then ns.RingStore.changed(r.uid) end
end

-- ---------------------------------------------------------------------------
-- Building

local function build()
  local Wd = W()
  local win = Wd.window("AnotherHUDRingPicker", WIDTH, HEIGHT)
  local f, c = win.frame, win.content
  p = { win = win, frame = f, tab = "mounts", text = "", all = {}, rows = {}, rowWidgets = {}, tabs = {},
    scroll = 0, placed = false }

  for _, tab in ipairs(TABS) do
    local wd = Wd.button(c, tab.w, 16, L[tab.label])
    Wd.place(wd.frame, c, tab.x, 32)
    Wd.onClick(wd, function() RingPicker.setTab(tab.id) end)
    p.tabs[tab.id] = wd
  end

  local label = Wd.text(c, 9, ns.Look.colors().hint)
  Wd.place(label, c, 12, 59)
  label:SetText(L["Search"])
  p.search = Wd.field(c, 190, 40)
  Wd.place(p.search, c, 52, 56)
  p.search:SetScript("OnTextChanged", function(self)
    p.text = self:GetText() or ""
    p.scroll = 0
    filter()
  end)
  p.search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)

  local area = CreateFrame("Frame", nil, c)
  area:SetSize(WIDTH - 24, VISIBLE * 24)
  Wd.place(area, c, 12, 80)
  area:EnableMouseWheel(true)
  area:SetScript("OnMouseWheel", function(_, delta)
    p.scroll = math.max(0, p.scroll - delta)
    paint()
  end)
  for k = 1, VISIBLE do
    local w = WIDTH - 24
    local rw = Wd.row(area, w)
    Wd.place(rw.frame, area, 0, (k - 1) * 24)
    rw.add = Wd.button(rw.frame, 36, 16, L["Add"])
    Wd.place(rw.add.frame, rw.frame, w - 40, 3)
    Wd.onClick(rw.add, function() add(rw.row) end)
    p.rowWidgets[k] = rw
  end
  p.empty = Wd.text(c, 9, ns.Look.colors().hint)
  Wd.place(p.empty, c, 12, 84)
  p.empty:SetText(L["Nothing found."])

  local note = Wd.text(c, 8, ns.Look.colors().hint)
  Wd.place(note, c, 12, HEIGHT - 24)
  note:SetText(L["Only what this character can use. Dragging works too."])

  ns.RingStore.onChange(paint)
  f:RegisterEvent("GET_ITEM_INFO_RECEIVED")
  f:RegisterEvent("PLAYER_REGEN_DISABLED")
  f:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_REGEN_DISABLED" then
      RingPicker.close()
    elseif f:IsShown() then
      reloadSoon()
    end
  end)
end

-- Places the picker next to the setup window the first time.
local function place()
  if p.placed then return end
  p.placed = true
  local setup = ns.UI.RingSetup.state()
  p.frame:ClearAllPoints()
  if setup and setup.frame:IsShown() then
    p.frame:SetPoint("TOPLEFT", setup.frame, "TOPRIGHT", 8, 0)
  else
    p.frame:SetPoint("CENTER", UIParent, "CENTER", 200, 40)
  end
end

-- ---------------------------------------------------------------------------
-- Open / close

-- Opens the picker for ring `uid` (the last tab and search kept, the list
-- read again). Not in combat.
function RingPicker.open(uid)
  if InCombatLockdown() or not ns.RingStore.get(uid) then return false end
  if not p then build() end
  p.uid = uid
  p.scroll = 0
  W().layoutWindow(p.win)
  for _, rw in ipairs(p.rowWidgets) do W().layoutIcon(rw.icon) end
  place()
  p.frame:Show()
  reload()
  return true
end

function RingPicker.close()
  if p then p.frame:Hide() end
end

-- For tests and checks: the window's state (tab, rows, rowWidgets, search).
function RingPicker.state()
  return p
end

ns.UI.RingPicker = RingPicker

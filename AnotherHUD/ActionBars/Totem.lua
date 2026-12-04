local ADDON, ns = ...

-- The totem bar (spec "Totem bar", AnotherBars APPROVED.md §5): our own Edit Mode frame
-- (EditMode/Glue.lua creates it out of combat) with four secure slots
-- (Skin/TotemSlot.lua). Blizzard's TotemFrame goes to a hidden frame of ours.
-- The slots are never shown or hidden after create: without a totem the
-- inner frame goes to alpha 0 (the player's choice, 2026-11-27), so a totem
-- dropped in combat shows at once and right-click still destroys it. Edit
-- Mode shows the samples. Fading runs on the holder (Skin/Fade.lua).
ns.BarModules = ns.BarModules or {}
local Totem = {}

local ID = "totem"
local holder, inner, hidden, events
local slots = {}
local editing = false

function Totem.state()
  return { holder = holder, inner = inner, slots = slots }
end

local function slotOpts()
  local get = ns.Options.get
  return { shading = get(ID, "shading"), timeText = get(ID, "timeText"), fontSize = get(ID, "fontSize") }
end

local function fadeOpts()
  return { fadeAlpha = ns.Options.get(ID, "fadeAlpha"), fadeMouseover = ns.Options.get(ID, "fadeMouseover") }
end

local function fade()
  local buttons = {}
  for i, st in ipairs(slots) do buttons[i] = st.button end
  ns.Skin.Fade.apply(ID, fadeOpts(), { frame = holder, buttons = buttons })
end

-- The slot's duration object, or nil.
-- Checked in the client: GetTotemDuration(slot) returns a duration
-- object for SetTimerDuration / the text binding.
local function duration(i)
  local f = rawget(_G, "GetTotemDuration")
  if type(f) ~= "function" then return nil end
  local ok, d = pcall(f, i)
  if ok then return d end
  return nil
end

-- Reads every slot and shows the bar while any totem is up. Widget calls and
-- SetAlpha only: safe in combat.
-- Checked in the client: GetTotemInfo(slot) returns haveTotem, name,
-- startTime, duration, icon on Forever.
local function update()
  if editing or not inner then return end
  local ups = {}
  for i, st in ipairs(slots) do
    local have, _, _, _, icon = GetTotemInfo(i)
    local up = ns.Totems.isUp(have)
    ups[i] = up
    if up then ns.Skin.TotemSlot.set(st, icon, duration(i)) else ns.Skin.TotemSlot.clear(st) end
  end
  inner:SetAlpha(ns.Totems.visible(ups, false) and 1 or 0)
end

-- Checked in the client: TotemFrame exists and stays hidden once its
-- parent is our hidden frame.
local function hideBlizzard()
  ns.Combat.after("totem:blizzard", function()
    local tf = rawget(_G, "TotemFrame")
    if type(tf) ~= "table" or type(tf.SetParent) ~= "function" then return end
    if not hidden then
      hidden = CreateFrame("Frame")
      hidden:Hide()
    end
    tf:SetParent(hidden)
  end)
end

local function relayout()
  ns.Combat.after("totem:layout", function()
    local o = slotOpts()
    for _, st in ipairs(slots) do ns.Skin.TotemSlot.layout(st, o) end
  end)
end

-- Once per session: a second call (the bar turned back on) keeps the bar.
local function create(spec)
  if holder then
    spec.frame = holder
    return
  end
  local Tot = ns.Totems
  holder = CreateFrame("Frame", "AnotherHUDTotemBar", UIParent)
  holder:SetSize(Tot.holderSize(ns.Look.native()))
  inner = CreateFrame("Frame", nil, holder)
  inner:SetAllPoints(holder)
  local o = slotOpts()
  for i = 1, Tot.SLOTS do
    slots[i] = ns.Skin.TotemSlot.create(holder, inner, i)
    ns.Skin.TotemSlot.layout(slots[i], o)
  end
  spec.frame = holder
  hideBlizzard()
  -- Checked in the client: PLAYER_TOTEM_UPDATE on Forever.
  events = CreateFrame("Frame")
  events:RegisterEvent("PLAYER_TOTEM_UPDATE")
  events:RegisterEvent("PLAYER_ENTERING_WORLD")
  events:SetScript("OnEvent", update)
  update()
  fade()
end

-- Edit Mode: the samples at full alpha; on exit the real state again.
local function onEditMode(_, active)
  editing = active and true or false
  if not inner then return end
  if editing then
    for i, st in ipairs(slots) do ns.Skin.TotemSlot.sample(st, ns.Totems.SAMPLES[i]) end
    inner:SetAlpha(1)
  else
    update()
  end
end

ns.Modules.define{
  id = ID,
  label = "Totem bar",
  kind = "bar",
  group = "actionbars",
  defaultPosition = { point = "BOTTOM", x = 0, y = 230 },
  blizzard = { "TotemFrame" },
  defaults = { shading = "Skin", timeText = true, fontSize = 11, fadeAlpha = 100, fadeMouseover = true },
  settings = {
    { section = "Look", controls = {
      { key = "shading", type = "dropdown", label = "Button shading", values = { "Skin", "Bronze", "Raised", "Flat" },
        tooltip = "Inner shading of the buttons; Skin follows the skin's pick" },
    } },
    { section = "Text", controls = {
      { key = "timeText", type = "checkbox", label = "Show time left", tooltip = "The time left on each totem" },
      { key = "fontSize", type = "slider", label = "Font size", min = 6, max = 16, step = 1,
        tooltip = "Size of the time left" },
    } },
    { section = "Fading", controls = {
      { key = "fadeAlpha", type = "slider", label = "Opacity out of combat", min = 0, max = 100, step = 5,
        tooltip = "How visible the bar is out of combat; 100 never fades" },
      { key = "fadeMouseover", type = "checkbox", label = "Full on mouse-over",
        tooltip = "Shows the bar fully while the mouse is over it" },
    } },
  },
  create = create,
  apply = function()
    if not holder then return end
    relayout()
    fade()
  end,
  onEditMode = onEditMode,
}

ns.BarModules.Totem = Totem

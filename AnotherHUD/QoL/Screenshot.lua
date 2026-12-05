local ADDON, ns = ...

-- Clean screenshots (`qolshot`), off by default (`group = "screenshots"`: the
-- "Screenshots" fold-out on the Quality of life page, not in the Edit Mode
-- box). While on, SCREENSHOT_STARTED hides UIParent (every frame of ours and
-- Blizzard's hangs under it) and SCREENSHOT_SUCCEEDED / SCREENSHOT_FAILED
-- show it again; a 3 second timer shows it if neither comes. The rule is in
-- Core/QoLShotRules.lua: nothing is hidden in combat, while Edit Mode is
-- open or when the UI is already hidden (Alt+Z), and only a UI we hid is
-- shown (in combat the Show waits for the end of it). One event frame,
-- created on the first switch-on, listens only while on. No client calls at
-- load; every call is guarded and in a pcall.
-- UNVERIFIED (check in client): SCREENSHOT_STARTED / SCREENSHOT_SUCCEEDED /
-- SCREENSHOT_FAILED exist on Forever and fire before the shot is taken, the
-- shot misses the hidden UI, UIParent:Hide() / Show() from addon code out of
-- combat.
ns.QoL = ns.QoL or {}
local Screenshot = {}

local ID = "qolshot"
local EVENTS = { "SCREENSHOT_STARTED", "SCREENSHOT_SUCCEEDED", "SCREENSHOT_FAILED" }
local FALLBACK = 3

local frame
local hidByUs = false
local run = 0 -- bumped by every hide and every restore: a stale timer does nothing

local function uiParent()
  local f = rawget(_G, "UIParent")
  return type(f) == "table" and f or nil
end

local function inCombat()
  local f = rawget(_G, "InCombatLockdown")
  return type(f) == "function" and f() and true or false
end

-- Shows the UI again; in combat the Show waits for the end of it (it is a
-- protected change), and the UI stays ours (hidByUs) until it really ran.
local function restore()
  if ns.QoLShotRules.onDone({ hidByUs = hidByUs }) ~= "show" then return end
  run = run + 1
  ns.Combat.after("qolshot:show", function()
    if not hidByUs then return end
    local p = uiParent()
    if p and type(p.Show) == "function" and pcall(p.Show, p) then hidByUs = false end
  end)
end

-- Edit Mode open: hiding UIParent would run the hide handlers of its panels.
local function editModeOpen()
  local f = rawget(_G, "EditModeManagerFrame")
  return type(f) == "table" and type(f.IsShown) == "function" and f:IsShown() and true or false
end

local function started()
  local p = uiParent()
  if not p or type(p.IsShown) ~= "function" or type(p.Hide) ~= "function" then return end
  local ok, visible = pcall(p.IsShown, p)
  if not ok then return end
  local state = { visible = visible == true, inCombat = inCombat() or editModeOpen(), hidByUs = hidByUs }
  if ns.QoLShotRules.onStarted(state) ~= "hide" then return end
  if not pcall(p.Hide, p) then return end
  hidByUs = true
  run = run + 1
  local mine = run
  local timer = rawget(_G, "C_Timer")
  if type(timer) == "table" and type(timer.After) == "function" then
    timer.After(FALLBACK, function() if mine == run then restore() end end)
  end
end

function Screenshot.onEvent(event)
  if not ns.Modules.isEnabled(ID) then return end
  if event == "SCREENSHOT_STARTED" then
    started()
  elseif event == "SCREENSHOT_SUCCEEDED" or event == "SCREENSHOT_FAILED" then
    restore()
  end
end

-- Listens while the switch is on (Core.init and the switch); switching off
-- gives the UI back.
function Screenshot.refresh()
  local on = ns.Modules.isEnabled(ID)
  if on and not frame and type(rawget(_G, "CreateFrame")) == "function" then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event) Screenshot.onEvent(event) end)
  end
  if frame then
    for _, e in ipairs(EVENTS) do
      pcall(function()
        if on then frame:RegisterEvent(e) else frame:UnregisterEvent(e) end
      end)
    end
  end
  if not on then restore() end
end

ns.Modules.define({
  id = ID, label = "Hide UI for screenshots", kind = "misc", group = "screenshots", defaultEnabled = false,
  tooltip = "Hides the whole interface while a screenshot is taken and shows it again right after.",
  onToggle = function() Screenshot.refresh() end,
})

ns.QoL.Screenshot = Screenshot

local ADDON, ns = ...

-- Quieter error text (`qolerrors`), off by default (`group = "errors"`: the
-- "Errors" fold-out on the Quality of life page, not in the Edit Mode box).
-- While on, UI_ERROR_MESSAGE goes to our own frame instead of Blizzard's
-- UIErrorsFrame; every line that is not on the spam list
-- (Core/QoLErrorRules.lua) is passed on with UIErrorsFrame:AddMessage, the
-- spam is dropped. Switching off gives the event back to Blizzard's frame.
-- No Blizzard function is replaced and no Blizzard table written. Chat and
-- sounds are not touched. A missing frame or call does nothing.
-- UNVERIFIED (check in client): UI_ERROR_MESSAGE(errorType, message) on
-- Forever, the message globals of QoLErrorRules.NAMES, UIErrorsFrame taking
-- UnregisterEvent / RegisterEvent for it, the red of a passed-on line.
ns.QoL = ns.QoL or {}
local Errors = {}

local ID, EVENT = "qolerrors", "UI_ERROR_MESSAGE"

local frame, list

local function blizzard()
  local f = rawget(_G, "UIErrorsFrame")
  return type(f) == "table" and f or nil
end

function Errors.onEvent(event, _, message)
  if event ~= EVENT or not ns.Modules.isEnabled(ID) then return end
  if type(message) ~= "string" or message == "" then return end
  list = list or ns.QoLErrorRules.spamList(_G)
  if ns.QoLErrorRules.isSpam(message, list) then return end
  local f = blizzard()
  if f and type(f.AddMessage) == "function" then f:AddMessage(message, 1, 0.1, 0.1) end
end

-- Takes the event over while the switch is on, gives it back when off.
function Errors.refresh()
  local on = ns.Modules.isEnabled(ID)
  if on and not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event, ...) Errors.onEvent(event, ...) end)
  end
  local f = blizzard()
  if on then
    list = nil
    if f and type(f.UnregisterEvent) == "function" then f:UnregisterEvent(EVENT) end
    frame:RegisterEvent(EVENT)
  elseif frame then
    frame:UnregisterEvent(EVENT)
    if f and type(f.RegisterEvent) == "function" then f:RegisterEvent(EVENT) end
  end
end

ns.Modules.define({
  id = ID, label = "Quieter error text", kind = "misc", group = "errors", defaultEnabled = false,
  tooltip = "Hides red error lines like 'Not enough rage' or 'Ability is not ready yet'. Other errors still show.",
  onToggle = function() Errors.refresh() end,
})

ns.QoL.Errors = Errors

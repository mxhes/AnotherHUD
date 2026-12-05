local ADDON, ns = ...

-- Quieter error text (`qolerrors`), off by default (`group = "errors"`: the
-- "Errors" fold-out on the Quality of life page, not in the Edit Mode box).
-- While on, UI_ERROR_MESSAGE goes to our own frame instead of Blizzard's
-- UIErrorsFrame; every line that is not on the spam list
-- (Core/QoLErrorRules.lua) is passed on with UIErrorsFrame:AddMessage, the
-- spam is dropped. Switching off gives the event back to Blizzard's frame.
-- No Blizzard function is replaced and no Blizzard table written. Chat is
-- not touched; the error voice still plays for kept lines. A missing frame or call does nothing.
-- UNVERIFIED (check in client): UI_ERROR_MESSAGE(errorType, message) on
-- Forever, the message globals of QoLErrorRules.NAMES, UIErrorsFrame taking
-- UnregisterEvent / RegisterEvent for it, UIErrorsFrame:TryDisplayMessage(
-- errorType, message, color) (plays the error voice), the red of a line.
ns.QoL = ns.QoL or {}
local Errors = {}

local ID, EVENT = "qolerrors", "UI_ERROR_MESSAGE"

local frame, list

local function blizzard()
  local f = rawget(_G, "UIErrorsFrame")
  return type(f) == "table" and f or nil
end

-- Arguments (errorType, message); an event with the message alone is read
-- as the message. A line that is kept goes through Blizzard's own
-- TryDisplayMessage when the frame has it (so the error voice and sound
-- stay), else AddMessage with the type as message id (a repeat replaces
-- its line).
function Errors.onEvent(event, errorType, message)
  if event ~= EVENT or not ns.Modules.isEnabled(ID) then return end
  if type(message) ~= "string" and type(errorType) == "string" then
    errorType, message = nil, errorType
  end
  if type(message) ~= "string" or message == "" then return end
  list = list or ns.QoLErrorRules.spamList(_G)
  if ns.QoLErrorRules.isSpam(message, list) then return end
  local f = blizzard()
  if not f then return end
  -- Forever's TryDisplayMessage takes the color as three numbers (r, g, b);
  -- if it errors anyway, AddMessage shows the line (without the voice).
  local shown = false
  if type(f.TryDisplayMessage) == "function" and errorType ~= nil then
    local r, g, b = 1, 0.125, 0.125
    local red = rawget(_G, "RED_FONT_COLOR")
    if type(red) == "table" and type(red.GetRGB) == "function" then r, g, b = red:GetRGB() end
    shown = pcall(f.TryDisplayMessage, f, errorType, message, r, g, b)
  end
  if not shown and type(f.AddMessage) == "function" then
    f:AddMessage(message, 1, 0.1, 0.1, 1, errorType)
  end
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

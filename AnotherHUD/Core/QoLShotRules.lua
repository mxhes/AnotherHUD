local ADDON, ns = ...

-- Pure rule of Clean screenshots (QoL/Screenshot.lua): when the UI is hidden
-- for a screenshot and when it comes back. `state = { visible, inCombat,
-- hidByUs }`. Plain Lua, no client calls.
local QoLShotRules = {}

-- "hide" when the UI is shown, we are out of combat and we have not hidden it
-- already; otherwise nil (a UI hidden by Alt+Z is left alone).
function QoLShotRules.onStarted(state)
  if type(state) ~= "table" then return nil end
  if state.visible == true and state.inCombat ~= true and state.hidByUs ~= true then return "hide" end
  return nil
end

-- "show" only for a UI we hid.
function QoLShotRules.onDone(state)
  if type(state) == "table" and state.hidByUs == true then return "show" end
  return nil
end

ns.QoLShotRules = QoLShotRules

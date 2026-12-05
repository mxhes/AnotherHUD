local ADDON, ns = ...

-- Pure rule of Fast loot (QoL/Loot.lua): is the game's auto-loot in effect
-- for this loot? Plain Lua, no client calls.
local QoLLootRules = {}

-- `eventArg`: LOOT_READY's auto-loot argument (the client's own answer,
-- Shift already applied); a boolean wins. Without it: the auto-loot
-- setting, swapped while the auto-loot modifier is held.
function QoLLootRules.autoLootOn(eventArg, setting, modifier)
  if type(eventArg) == "boolean" then return eventArg end
  return (setting == true) ~= (modifier == true)
end

ns.QoLLootRules = QoLLootRules

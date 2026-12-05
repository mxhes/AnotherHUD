local ADDON, ns = ...

-- Pure rule of Quieter error text (QoL/Errors.lua): which red on-screen
-- error lines are spam. Plain Lua, no client calls.
local QoLErrorRules = {}

-- Names of the game's own message globals; matched on their translated
-- text, so every client language works. A name missing on Forever is skipped.
-- UNVERIFIED (check in client): which of these exist on Forever.
QoLErrorRules.NAMES = {
  "ERR_OUT_OF_RAGE", "ERR_OUT_OF_ENERGY", "ERR_OUT_OF_MANA", "ERR_OUT_OF_FOCUS",
  "ERR_OUT_OF_RUNIC_POWER", "ERR_OUT_OF_FURY", "ERR_OUT_OF_HEALTH", "ERR_OUT_OF_RANGE",
  "SPELL_FAILED_NOT_READY", "ERR_ABILITY_COOLDOWN", "ERR_SPELL_COOLDOWN", "ERR_ITEM_COOLDOWN",
  "SPELL_FAILED_UNIT_NOT_INFRONT", "SPELL_FAILED_BAD_TARGETS",
  "SPELL_FAILED_OUT_OF_RANGE", "ERR_GENERIC_NO_TARGET", "ERR_ATTACK_PLAYER_TARGET_REQUIRED",
}

-- { [text] = true } of the spam texts found in `globals` (name -> value).
function QoLErrorRules.spamList(globals)
  local list = {}
  if type(globals) ~= "table" then return list end
  for _, name in ipairs(QoLErrorRules.NAMES) do
    local text = globals[name]
    if type(text) == "string" and text ~= "" then list[text] = true end
  end
  return list
end

-- True when `message` is one of the spam texts in `list`.
function QoLErrorRules.isSpam(message, list)
  return type(message) == "string" and type(list) == "table" and list[message] == true
end

ns.QoLErrorRules = QoLErrorRules

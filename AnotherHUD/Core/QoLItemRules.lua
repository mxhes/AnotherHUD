local ADDON, ns = ...

-- Pure rule of Auto-type DELETE (QoL/Items.lua): which of the game's popups
-- asks for the word to be typed. Plain Lua, no client calls.
local QoLItemRules = {}

-- The game's typing confirmations for destroying a good item and a good
-- quest item; the plain "Are you sure?" popups (DELETE_ITEM and the like)
-- ask for nothing and are left alone.
-- UNVERIFIED (check in client): the two popup names on Forever.
local TYPED = { DELETE_GOOD_ITEM = true, DELETE_GOOD_QUEST_ITEM = true }

function QoLItemRules.isTypedDelete(which)
  return type(which) == "string" and TYPED[which] == true
end

ns.QoLItemRules = QoLItemRules

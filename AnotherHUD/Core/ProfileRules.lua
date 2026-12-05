local ADDON, ns = ...

-- Pure rules of the profile picker (Core/DB.lua, UI/Settings.lua). Plain
-- Lua, no client calls.
local ProfileRules = {}

ProfileRules.MAX = 24
ProfileRules.DEFAULT = "Default"

-- The trimmed name when it is usable, else nil and a reason: "empty",
-- "long" (more than MAX characters), "taken" (an `existing` name equals it,
-- ignoring case).
function ProfileRules.validName(name, existing)
  if type(name) ~= "string" then return nil, "empty" end
  local trimmed = name:match("^%s*(.-)%s*$")
  if trimmed == "" then return nil, "empty" end
  -- letters, not bytes (a UTF-8 letter such as "ä" is two bytes)
  local _, letters = trimmed:gsub("[^\128-\191]", "")
  if letters > ProfileRules.MAX then return nil, "long" end
  local lower = trimmed:lower()
  for _, other in ipairs(existing or {}) do
    if type(other) == "string" and other:lower() == lower then return nil, "taken" end
  end
  return trimmed
end

-- True when `name` may be deleted: not Default, not the active profile.
function ProfileRules.canDelete(name, active)
  return type(name) == "string" and name ~= ProfileRules.DEFAULT and name ~= active
end

ns.ProfileRules = ProfileRules

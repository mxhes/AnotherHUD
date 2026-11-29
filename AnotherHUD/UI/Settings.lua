local ADDON, ns = ...

-- The options page: an "AnotherHUD" page in Blizzard's own Settings panel
-- (native controls, no art of ours) with the skin for all frames. Opened by
-- the Edit Mode panels' Settings button (EditMode/Glue.lua) and /ahud.
-- Adapted from AnotherBars UI/Settings.lua. The pure parts (skinChoices,
-- currentSkin, setSkin) are tested; register / open touch the client.
ns.UI = ns.UI or {}
local Settings = {}

local L = ns.L
local category

-- The Skin dropdown values, in choice order ("Modern", "Classic", ...).
function Settings.skinChoices()
  return ns.Theme.skinChoices
end

-- The ids of the modules with a Skin setting, in define order.
local function skinned()
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.defaults and spec.defaults.skin ~= nil then out[#out + 1] = spec.id end
  end
  return out
end

-- What the dropdown shows: the skin every frame has; when they differ, the
-- last skin picked here, else the Player's (the first frame's).
function Settings.currentSkin()
  local ids = skinned()
  local first = ids[1] and ns.Options.get(ids[1], "skin")
  for i = 2, #ids do
    if ns.Options.get(ids[i], "skin") ~= first then
      return ns.DB.profile().skin or first
    end
  end
  return first or ns.Theme.skinChoices[1]
end

-- Gives every frame with a Skin setting the skin `value` (a Skin dropdown
-- value); each module re-applies itself (out of combat, Options.set). The
-- frames can still be changed one by one in Edit Mode afterwards. False for
-- an unknown skin.
function Settings.setSkin(value)
  local ok = false
  for _, v in ipairs(ns.Theme.skinChoices) do
    if v == value then ok = true end
  end
  if not ok then return false end
  ns.DB.profile().skin = value
  for _, id in ipairs(skinned()) do ns.Options.set(id, "skin", value) end
  return true
end

-- UNVERIFIED (check in client): Settings.RegisterVerticalLayoutCategory,
-- RegisterProxySetting, CreateDropdown, CreateControlTextContainer,
-- RegisterAddOnCategory and OpenToCategory on Forever (as in AnotherBars).
function Settings.register()
  local api = rawget(_G, "Settings")
  if type(api) ~= "table" or type(api.RegisterVerticalLayoutCategory) ~= "function" then return end
  category = api.RegisterVerticalLayoutCategory("AnotherHUD")
  local types = api.VarType or {}
  local skin = api.RegisterProxySetting(category, "ANOTHERHUD_SKIN", types.String or "string", L["Skin"],
    ns.Theme.skinChoices[1], function() return Settings.currentSkin() end, function(v) Settings.setSkin(v) end)
  api.CreateDropdown(category, skin, function()
    local c = api.CreateControlTextContainer()
    for _, v in ipairs(Settings.skinChoices()) do c:Add(v, L[v]) end
    return c:GetData()
  end, L["Border and decoration style of all frames."])
  api.RegisterAddOnCategory(category)
end

-- Opens the page (`id`, the module whose panel asked, is not used yet).
function Settings.open(id)
  local api = rawget(_G, "Settings")
  if not category or type(api) ~= "table" or type(api.OpenToCategory) ~= "function" then return end
  api.OpenToCategory(category:GetID())
end

-- /ahud and /anotherhud open the page.
function Settings.registerSlash()
  if type(rawget(_G, "SlashCmdList")) ~= "table" then return end
  _G.SLASH_ANOTHERHUD1, _G.SLASH_ANOTHERHUD2 = "/ahud", "/anotherhud"
  _G.SlashCmdList.ANOTHERHUD = function() Settings.open() end
end

ns.UI.Settings = Settings

local ADDON, ns = ...

-- Camera (`camera`): two rows on the Quality of life page
-- (Camera follow, Reduce camera motion) that set the game's own camera
-- settings (CVars; which ones: Core/QoLCameraRules.lua). A module without a
-- frame or Edit Mode box (`group = "camera"`); its options are read with
-- Options.get. The game's value of a setting is saved the first time a row
-- changes it (`ns.db.cameraSaved`, account-wide like the CVars) and restored
-- when the row goes back to default. A setting the game does not have is
-- skipped. Applied at PLAYER_ENTERING_WORLD (login and every loading screen: the
-- game may reset them) and after an option changes. Client calls only inside
-- functions, in a pcall; a missing call does nothing.
-- UNVERIFIED (check in client): GetCVar / SetCVar of the CVars in
-- QoLCameraRules.CVARS on Forever, their values, whether the game resets
-- them.
ns.QoL = ns.QoL or {}
local Camera = {}

local ID = "camera"

local frame

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

-- Sets what the rows ask for, restores what went back to default
-- (the shared loop is Core/CVarApply.lua).
function Camera.refresh()
  local get, set = fn("GetCVar"), fn("SetCVar")
  if not get or not set or type(ns.db) ~= "table" then return end
  local plan = ns.QoLCameraRules.plan({ follow = ns.Options.get(ID, "follow"), calm = ns.Options.get(ID, "calm") })
  ns.CVarApply.apply(plan, ns.QoLCameraRules.CVARS, ns.db, "cameraSaved", get, set)
end

-- Called from Core.init: listens for PLAYER_ENTERING_WORLD, the first time
-- the rows are applied at login (the game's synced settings are in by then,
-- so the value saved is the player's own) and again after every loading
-- screen (the game may reset them).
function Camera.listen()
  if frame or type(rawget(_G, "CreateFrame")) ~= "function" then return end
  frame = CreateFrame("Frame")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:SetScript("OnEvent", function() Camera.refresh() end)
end

local function dropdown(key, label, tooltip, choices)
  local values = {}
  for _, c in ipairs(choices) do values[#values + 1] = c[1] end
  return { key = key, type = "dropdown", label = label, tooltip = tooltip, values = values }
end

ns.Modules.define({
  id = ID, label = "Camera", kind = "misc", group = "camera",
  defaults = { follow = "default", calm = false },
  settings = { { section = "Camera", controls = {
    dropdown("follow", "Camera follow", "How the camera follows you while you move.", ns.QoLCameraRules.followChoices()),
    { key = "calm", type = "checkbox", label = "Reduce camera motion",
      tooltip = "Turns off camera bobbing and makes the camera turn more gently." },
  } } },
  apply = function() Camera.refresh() end,
})

ns.QoL.Camera = Camera

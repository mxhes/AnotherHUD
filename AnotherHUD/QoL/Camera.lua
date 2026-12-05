local ADDON, ns = ...

-- Camera (`camera`): three rows on the Quality of life page (Max zoom out,
-- Camera follow, Reduce camera motion) that set the game's own camera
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

local function savedTable()
  if type(ns.db) ~= "table" then return nil end
  if type(ns.db.cameraSaved) ~= "table" then ns.db.cameraSaved = {} end
  return ns.db.cameraSaved
end

-- Equal as text or as numbers ("2.600000" is "2.6").
local function same(a, b)
  if a == b then return true end
  local x, y = tonumber(a), tonumber(b)
  return x ~= nil and y ~= nil and x == y
end

-- Sets what the rows ask for, restores what went back to default.
function Camera.refresh()
  local get, set = fn("GetCVar"), fn("SetCVar")
  if not get or not set then return end
  local plan = ns.QoLCameraRules.plan({ zoom = ns.Options.get(ID, "zoom"),
    follow = ns.Options.get(ID, "follow"), calm = ns.Options.get(ID, "calm") })
  local saved
  for _, name in ipairs(ns.QoLCameraRules.CVARS) do
    local wanted = plan[name]
    local ok, current = pcall(get, name)
    if ok and current ~= nil then
      if wanted then
        -- only a change leaves a trace: nothing is saved while all rows are default,
        -- and our own value is never taken for the game's
        saved = saved or savedTable()
        if saved and saved[name] == nil and not same(current, wanted) then saved[name] = current end
        if not same(current, wanted) then pcall(set, name, wanted) end
      elseif type(ns.db) == "table" and type(ns.db.cameraSaved) == "table" and ns.db.cameraSaved[name] ~= nil then
        -- the saved value goes only once the game took it back
        local back = ns.db.cameraSaved[name]
        if same(current, back) or pcall(set, name, back) then ns.db.cameraSaved[name] = nil end
      end
    end
  end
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
  defaults = { zoom = "default", follow = "default", calm = false },
  settings = { { section = "Camera", controls = {
    dropdown("zoom", "Max zoom out", "How far the camera can zoom out.", ns.QoLCameraRules.zoomChoices()),
    dropdown("follow", "Camera follow", "How the camera follows you while you move.", ns.QoLCameraRules.followChoices()),
    { key = "calm", type = "checkbox", label = "Reduce camera motion",
      tooltip = "Turns off camera bobbing and makes the camera turn more gently." },
  } } },
  apply = function() Camera.refresh() end,
})

ns.QoL.Camera = Camera

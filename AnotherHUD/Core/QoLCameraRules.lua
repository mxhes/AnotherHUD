local ADDON, ns = ...

-- Pure rules of Camera (QoL/Camera.lua): which game settings (CVars) each
-- row of the Camera fold-out asks for. Plain Lua, no client calls.
-- UNVERIFIED (check in client): the CVar names, the cameraSmoothStyle
-- values (0 never, 1 smart, 2 always) and the calm speeds on Forever.
local QoLCameraRules = {}

-- value -> CVar value text; "default" asks for nothing
local ZOOM = { far = "2.2", farther = "2.4", farthest = "2.6" }
local FOLLOW = { smart = "1", always = "2", never = "0" }
local CALM = { cameraBobbing = "0", cameraYawSmoothSpeed = "90", cameraPitchSmoothSpeed = "90" }

-- Every CVar a plan can set.
QoLCameraRules.CVARS = { "cameraDistanceMaxZoomFactor", "cameraSmoothStyle",
  "cameraBobbing", "cameraYawSmoothSpeed", "cameraPitchSmoothSpeed" }

-- { [cvar] = text } for options { zoom, follow, calm }; an unknown value is
-- the default.
function QoLCameraRules.plan(options)
  local out = {}
  if type(options) ~= "table" then return out end
  local zoom = type(options.zoom) == "string" and ZOOM[options.zoom]
  if zoom then out.cameraDistanceMaxZoomFactor = zoom end
  local follow = type(options.follow) == "string" and FOLLOW[options.follow]
  if follow then out.cameraSmoothStyle = follow end
  if options.calm == true then
    for name, value in pairs(CALM) do out[name] = value end
  end
  return out
end

-- { { value, label } } for the dropdowns, default first; labels are English
-- texts that go through ns.L.
function QoLCameraRules.zoomChoices()
  return { { "default", "Game default" }, { "far", "Far" }, { "farther", "Farther" }, { "farthest", "Farthest" } }
end

function QoLCameraRules.followChoices()
  return { { "default", "Game default" }, { "smart", "Smart" }, { "always", "Always" }, { "never", "Never" } }
end

ns.QoLCameraRules = QoLCameraRules

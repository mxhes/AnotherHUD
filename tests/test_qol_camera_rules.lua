local h = ...

-- Pure rules of Camera (Core/QoLCameraRules.lua).
local function rules()
  return h.load({ "Core/QoLCameraRules.lua" }).QoLCameraRules
end

h.test("camera plan: every row at default asks for nothing", function()
  local R = rules()
  h.eq(R.plan({ zoom = "default", follow = "default", calm = false }), {})
  h.eq(R.plan({}), {})
  h.eq(R.plan(nil), {})
end)

h.test("camera plan: max zoom out maps to the zoom factor", function()
  local R = rules()
  h.eq(R.plan({ zoom = "far" }), { cameraDistanceMaxZoomFactor = "2.2" })
  h.eq(R.plan({ zoom = "farther" }), { cameraDistanceMaxZoomFactor = "2.4" })
  h.eq(R.plan({ zoom = "farthest" }), { cameraDistanceMaxZoomFactor = "2.6" })
end)

h.test("camera plan: follow style maps to the smooth style", function()
  local R = rules()
  h.eq(R.plan({ follow = "smart" }), { cameraSmoothStyle = "1" })
  h.eq(R.plan({ follow = "always" }), { cameraSmoothStyle = "2" })
  h.eq(R.plan({ follow = "never" }), { cameraSmoothStyle = "0" })
end)

h.test("camera plan: reduced motion sets bobbing off and calmer smooth speeds", function()
  local R = rules()
  h.eq(R.plan({ calm = true }), { cameraBobbing = "0", cameraYawSmoothSpeed = "90", cameraPitchSmoothSpeed = "90" })
end)

h.test("camera plan: unknown values count as default", function()
  local R = rules()
  h.eq(R.plan({ zoom = "x", follow = 5, calm = "yes" }), {})
  h.eq(R.plan("nope"), {})
end)

h.test("camera plan: rows combine", function()
  local R = rules()
  local p = R.plan({ zoom = "farther", follow = "never", calm = true })
  h.eq(p.cameraDistanceMaxZoomFactor, "2.4")
  h.eq(p.cameraSmoothStyle, "0")
  h.eq(p.cameraBobbing, "0")
end)

h.test("camera CVARS lists every cvar a plan can set", function()
  local R = rules()
  local seen = {}
  for _, name in ipairs(R.CVARS) do seen[name] = true end
  for _, p in ipairs({ R.plan({ zoom = "farthest", follow = "smart", calm = true }) }) do
    for name in pairs(p) do h.eq(seen[name], true, name) end
  end
end)

h.test("camera choices start with the default", function()
  local R = rules()
  h.eq(R.zoomChoices()[1][1], "default")
  h.eq(R.followChoices()[1][1], "default")
  h.eq(#R.zoomChoices(), 4)
  h.eq(#R.followChoices(), 4)
end)

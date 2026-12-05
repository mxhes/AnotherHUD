local h = ...
local fakes = dofile("tests/fakes.lua")

-- Camera (QoL/Camera.lua): game settings (CVars) set from three rows, the
-- game's own value saved first and restored when a row goes back to default.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLCameraRules.lua", "EditMode/Checklist.lua", "QoL/Camera.lua" }

-- cvars: { name = value text }; sets: ordered list of "name=value"
local function with(cvars, fn, extra)
  local client = fakes.client{}
  local sets = {}
  local globals = {
    GetCVar = function(name) return cvars[name] end,
    SetCVar = function(name, value) sets[#sets + 1] = name .. "=" .. value; cvars[name] = value end,
  }
  for k, v in pairs(extra or {}) do globals[k] = v end
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, sets, cvars)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

local function game()
  return { cameraDistanceMaxZoomFactor = "1.9", cameraSmoothStyle = "0", cameraBobbing = "1",
    cameraYawSmoothSpeed = "180", cameraPitchSmoothSpeed = "90" }
end

h.test("camera module: defined without a frame, all rows at default", function()
  with(game(), function(ns)
    h.eq(ns.Options.get("camera", "zoom"), "default")
    h.eq(ns.Options.get("camera", "follow"), "default")
    h.eq(ns.Options.get("camera", "calm"), false)
    h.eq(ns.Modules.get("camera").group, "camera")
  end)
end)

h.test("camera: every row at default sets nothing and saves nothing", function()
  with(game(), function(ns, sets)
    ns.QoL.Camera.refresh()
    h.eq(sets, {})
    h.eq(ns.db.cameraSaved, nil)
  end)
end)

h.test("camera: a changed row sets its game setting and saves the game's value first", function()
  with(game(), function(ns, sets, cvars)
    ns.Options.set("camera", "zoom", "farthest")
    ns.QoL.Camera.refresh()
    h.eq(sets, { "cameraDistanceMaxZoomFactor=2.6" })
    h.eq(ns.db.cameraSaved, { cameraDistanceMaxZoomFactor = "1.9" })
    h.eq(cvars.cameraSmoothStyle, "0")
  end)
end)

h.test("camera: back to default restores the game's value once", function()
  with(game(), function(ns, sets, cvars)
    ns.Options.set("camera", "zoom", "farthest")
    ns.QoL.Camera.refresh()
    ns.Options.set("camera", "zoom", "default")
    ns.QoL.Camera.refresh()
    h.eq(cvars.cameraDistanceMaxZoomFactor, "1.9")
    h.eq(ns.db.cameraSaved, {})
    local n = #sets
    ns.QoL.Camera.refresh()
    h.eq(#sets, n)
  end)
end)

h.test("camera: changing a row twice keeps the game's own value saved", function()
  with(game(), function(ns, _, cvars)
    ns.Options.set("camera", "zoom", "far")
    ns.QoL.Camera.refresh()
    ns.Options.set("camera", "zoom", "farthest")
    ns.QoL.Camera.refresh()
    h.eq(ns.db.cameraSaved.cameraDistanceMaxZoomFactor, "1.9")
    ns.Options.set("camera", "zoom", "default")
    ns.QoL.Camera.refresh()
    h.eq(cvars.cameraDistanceMaxZoomFactor, "1.9")
  end)
end)

h.test("camera: reduced motion sets and restores the three motion settings", function()
  with(game(), function(ns, _, cvars)
    ns.Options.set("camera", "calm", true)
    ns.QoL.Camera.refresh()
    h.eq({ cvars.cameraBobbing, cvars.cameraYawSmoothSpeed, cvars.cameraPitchSmoothSpeed }, { "0", "90", "90" })
    ns.Options.set("camera", "calm", false)
    ns.QoL.Camera.refresh()
    h.eq({ cvars.cameraBobbing, cvars.cameraYawSmoothSpeed, cvars.cameraPitchSmoothSpeed }, { "1", "180", "90" })
  end)
end)

h.test("camera: a setting the game does not know is skipped without an error", function()
  local cv = game()
  cv.cameraSmoothStyle = nil
  with(cv, function(ns, sets)
    ns.Options.set("camera", "follow", "smart")
    ns.Options.set("camera", "zoom", "farther")
    ns.QoL.Camera.refresh()
    h.eq(sets, { "cameraDistanceMaxZoomFactor=2.4" })
  end)
end)

h.test("camera: missing or throwing client calls raise nothing", function()
  with(game(), function(ns)
    ns.Options.set("camera", "zoom", "farther")
    ns.QoL.Camera.refresh()
    h.eq(ns.db.cameraSaved, { cameraDistanceMaxZoomFactor = "1.9" })
  end, { SetCVar = function() error("protected") end })
  with(game(), function(ns)
    ns.Options.set("camera", "zoom", "farther")
    ns.QoL.Camera.refresh()
    h.eq(ns.db.cameraSaved, nil)
  end, { GetCVar = fakes.NIL, SetCVar = fakes.NIL })
end)

h.test("camera: saved data with unknown values reads as default", function()
  with(game(), function(ns, sets)
    ns.DB.profile().modules.camera = { zoom = "999", follow = 3, calm = "x" }
    ns.QoL.Camera.refresh()
    h.eq(sets, {})
  end)
end)

h.test("camera: Blizzard resetting a setting is corrected at PLAYER_ENTERING_WORLD", function()
  local frames = {}
  local function CreateFrame()
    local f = { events = {} }
    function f:RegisterEvent(e) self.events[e] = true end
    function f:SetScript(_, fn) self.onEvent = fn end
    frames[#frames + 1] = f
    return f
  end
  with(game(), function(ns, sets, cvars)
    ns.Options.set("camera", "zoom", "farther")
    ns.QoL.Camera.listen()
    h.eq(frames[1].events.PLAYER_ENTERING_WORLD, true)
    cvars.cameraDistanceMaxZoomFactor = "1.9" -- the game resets it
    frames[1].onEvent(frames[1], "PLAYER_ENTERING_WORLD")
    h.eq(cvars.cameraDistanceMaxZoomFactor, "2.4")
    h.eq(#sets, 2)
  end, { CreateFrame = CreateFrame })
end)

h.test("camera is not a box in the Edit Mode checklist", function()
  with(game(), function(ns)
    for _, e in ipairs(ns.EditMode.Checklist.entries()) do h.eq(e.id ~= "camera", true) end
  end)
end)

h.test("camera: a restore the game refuses keeps the saved value for the next try", function()
  local refuse = false
  local cv = game()
  with(cv, function(ns, _, cvars)
    ns.Options.set("camera", "zoom", "farthest")
    refuse = true
    ns.Options.set("camera", "zoom", "default")
    h.eq(cvars.cameraDistanceMaxZoomFactor, "2.6")
    h.eq(ns.db.cameraSaved, { cameraDistanceMaxZoomFactor = "1.9" })
    refuse = false
    ns.QoL.Camera.refresh()
    h.eq(cvars.cameraDistanceMaxZoomFactor, "1.9")
    h.eq(ns.db.cameraSaved, {})
  end, { SetCVar = function(name, value)
    if refuse then error("protected") end
    cv[name] = value
  end })
end)

h.test("camera: the game's own setting is never taken from our value, floats compare as numbers", function()
  local cv = game()
  cv.cameraDistanceMaxZoomFactor = "2.600000" -- already ours (saved data lost)
  with(cv, function(ns, sets)
    ns.Options.set("camera", "zoom", "farthest")
    ns.QoL.Camera.refresh()
    h.eq(next(ns.db.cameraSaved or {}), nil)
    h.eq(sets, {})
  end)
end)

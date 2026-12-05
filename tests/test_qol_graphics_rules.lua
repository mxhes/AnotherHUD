local h = ...

-- Pure rules of Graphics (Core/QoLGraphicsRules.lua).
local function rules()
  return h.load({ "Core/QoLGraphicsRules.lua" }).QoLGraphicsRules
end

h.test("graphics plan: every row at default asks for nothing", function()
  local R = rules()
  h.eq(R.plan({ hdr = false, hdrFactor = "default", grass = "default", distance = "default", bloom = "default" }), {})
  h.eq(R.plan({}), {})
  h.eq(R.plan(nil), {})
end)

h.test("graphics plan: HDR output ticked sets HDROutput", function()
  local R = rules()
  h.eq(R.plan({ hdr = true }), { HDROutput = "1" })
end)

h.test("graphics plan: HDR strength, grass density and view distance map to their settings", function()
  local R = rules()
  h.eq(R.plan({ hdrFactor = "1.6" }), { HDRFactor = "1.6" })
  h.eq(R.plan({ hdrFactor = "1.0" }), { HDRFactor = "1.0" })
  h.eq(R.plan({ grass = "128" }), { groundEffectDensity = "128" })
  h.eq(R.plan({ grass = "256" }), { groundEffectDensity = "256" })
  h.eq(R.plan({ distance = "9" }), { graphicsViewDistance = "9" })
  h.eq(R.plan({ distance = "5" }), { graphicsViewDistance = "5" })
end)

h.test("graphics plan: bloom off, soft and strong", function()
  local R = rules()
  h.eq(R.plan({ bloom = "off" }), { bloomEnable = "0" })
  h.eq(R.plan({ bloom = "soft" }), { bloomEnable = "1", bloomUserMult = "0.5" })
  h.eq(R.plan({ bloom = "strong" }), { bloomEnable = "1", bloomUserMult = "1.5" })
end)

h.test("graphics plan: unknown values count as default", function()
  local R = rules()
  h.eq(R.plan({ hdr = "yes", hdrFactor = 3, grass = "999", distance = {}, bloom = "x" }), {})
  h.eq(R.plan("nope"), {})
end)

h.test("graphics plan: rows combine", function()
  local R = rules()
  local p = R.plan({ hdr = true, hdrFactor = "1.3", grass = "80", distance = "7", bloom = "soft" })
  h.eq(p, { HDROutput = "1", HDRFactor = "1.3", groundEffectDensity = "80", graphicsViewDistance = "7",
    bloomEnable = "1", bloomUserMult = "0.5" })
end)

h.test("graphics CVARS lists every cvar a plan can set", function()
  local R = rules()
  local seen = {}
  for _, name in ipairs(R.CVARS) do seen[name] = true end
  local p = R.plan({ hdr = true, hdrFactor = "2.0", grass = "48", distance = "9", bloom = "strong" })
  local n = 0
  for name in pairs(p) do h.eq(seen[name], true, name); n = n + 1 end
  h.eq(n, #R.CVARS)
end)

h.test("graphics choices start with the default and match what plan accepts", function()
  local R = rules()
  for key, list in pairs({ hdrFactor = R.hdrFactorChoices(), grass = R.grassChoices(),
    distance = R.distanceChoices(), bloom = R.bloomChoices() }) do
    h.eq(list[1][1], "default", key)
    for i = 2, #list do
      h.eq(next(R.plan({ [key] = list[i][1] })) ~= nil, true, key .. " " .. list[i][1])
    end
  end
  h.eq(#R.hdrFactorChoices(), 5)
  h.eq(#R.grassChoices(), 5)
  h.eq(#R.distanceChoices(), 4)
  h.eq(#R.bloomChoices(), 4)
end)

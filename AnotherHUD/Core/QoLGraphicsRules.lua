local ADDON, ns = ...

-- Pure rules of Graphics (QoL/Graphics.lua): which game settings (CVars) each
-- row of the Graphics fold-out asks for. Plain Lua, no client calls.
-- UNVERIFIED (check in client): the CVar names, their value ranges and
-- whether each takes effect at once on Forever (sources: community guides and
-- the Classic CVar list).
local QoLGraphicsRules = {}

-- row value -> CVar text; "default" asks for nothing
local HDR_FACTOR = { ["1.0"] = "1.0", ["1.3"] = "1.3", ["1.6"] = "1.6", ["2.0"] = "2.0" }
local GRASS = { ["48"] = "48", ["80"] = "80", ["128"] = "128", ["256"] = "256" }
local DISTANCE = { ["5"] = "5", ["7"] = "7", ["9"] = "9" }
local BLOOM = {
  off = { bloomEnable = "0" },
  soft = { bloomEnable = "1", bloomUserMult = "0.5" },
  strong = { bloomEnable = "1", bloomUserMult = "1.5" },
}

-- Every CVar a plan can set.
QoLGraphicsRules.CVARS = { "HDROutput", "HDRFactor", "groundEffectDensity", "graphicsViewDistance",
  "bloomEnable", "bloomUserMult" }

local function pick(table_, key)
  return type(key) == "string" and table_[key] or nil
end

-- { [cvar] = text } for options { hdr, hdrFactor, grass, distance, bloom };
-- an unknown value is the default.
function QoLGraphicsRules.plan(options)
  local out = {}
  if type(options) ~= "table" then return out end
  if options.hdr == true then out.HDROutput = "1" end
  out.HDRFactor = pick(HDR_FACTOR, options.hdrFactor)
  out.groundEffectDensity = pick(GRASS, options.grass)
  out.graphicsViewDistance = pick(DISTANCE, options.distance)
  local bloom = pick(BLOOM, options.bloom)
  if bloom then
    for name, value in pairs(bloom) do out[name] = value end
  end
  return out
end

-- { { value, label } } for the dropdowns, default first; labels are English
-- texts that go through ns.L.
function QoLGraphicsRules.hdrFactorChoices()
  return { { "default", "Game default" }, { "1.0", "Soft" }, { "1.3", "Medium" }, { "1.6", "Strong" },
    { "2.0", "Full" } }
end

function QoLGraphicsRules.grassChoices()
  return { { "default", "Game default" }, { "48", "Light" }, { "80", "Medium" }, { "128", "Dense" },
    { "256", "Maximum" } }
end

function QoLGraphicsRules.distanceChoices()
  return { { "default", "Game default" }, { "5", "5" }, { "7", "7" }, { "9", "9" } }
end

function QoLGraphicsRules.bloomChoices()
  return { { "default", "Game default" }, { "off", "Off" }, { "soft", "Soft" }, { "strong", "Strong" } }
end

ns.QoLGraphicsRules = QoLGraphicsRules

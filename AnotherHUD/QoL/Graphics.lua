local ADDON, ns = ...

-- Graphics (`graphics`): five rows on the Quality of life page (HDR output,
-- HDR strength, Grass density, View distance, Bloom) that set game settings
-- (CVars; which ones: Core/QoLGraphicsRules.lua) Blizzard's graphics window
-- does not show. A module without a frame or Edit Mode box
-- (`group = "graphics"`); its options are read with Options.get. The game's
-- value of a setting is saved the first time a row changes it
-- (`ns.db.graphicsSaved`, account-wide like the CVars) and restored when the
-- row goes back to default (the shared loop is Core/CVarApply.lua). A setting
-- the game does not have is skipped. Applied at PLAYER_ENTERING_WORLD (login
-- and every loading screen: the game may reset them) and after an option
-- changes; in combat the change waits for its end. Client calls only inside
-- functions, in a pcall; a missing call does nothing.
-- UNVERIFIED (check in client): GetCVar / SetCVar of the CVars in
-- QoLGraphicsRules.CVARS on Forever, their values, whether each takes effect
-- at once, whether the game resets them.
ns.QoL = ns.QoL or {}
local Graphics = {}

local ID = "graphics"

local frame

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

-- Sets what the rows ask for, restores what went back to default.
function Graphics.refresh()
  ns.Combat.after("graphics:apply", function()
    local get, set = fn("GetCVar"), fn("SetCVar")
    if not get or not set or type(ns.db) ~= "table" then return end
    local R = ns.QoLGraphicsRules
    local plan = R.plan({ hdr = ns.Options.get(ID, "hdr"), hdrFactor = ns.Options.get(ID, "hdrFactor"),
      grass = ns.Options.get(ID, "grass"), distance = ns.Options.get(ID, "distance"),
      bloom = ns.Options.get(ID, "bloom") })
    ns.CVarApply.apply(plan, R.CVARS, ns.db, "graphicsSaved", get, set)
  end)
end

-- Called from Core.init: listens for PLAYER_ENTERING_WORLD, where the rows are
-- first applied (the game's synced settings are in by then, so the value saved
-- is the player's own) and again after every loading screen.
function Graphics.listen()
  if frame or type(rawget(_G, "CreateFrame")) ~= "function" then return end
  frame = CreateFrame("Frame")
  frame:RegisterEvent("PLAYER_ENTERING_WORLD")
  frame:SetScript("OnEvent", function() Graphics.refresh() end)
end

local function dropdown(key, label, tooltip, choices)
  local values = {}
  for _, c in ipairs(choices) do values[#values + 1] = c[1] end
  return { key = key, type = "dropdown", label = label, tooltip = tooltip, values = values }
end

local R = ns.QoLGraphicsRules

ns.Modules.define({
  id = ID, label = "Graphics", kind = "misc", group = "graphics",
  defaults = { hdr = false, hdrFactor = "default", grass = "default", distance = "default", bloom = "default" },
  settings = { { section = "Graphics", controls = {
    { key = "hdr", type = "checkbox", label = "HDR output",
      tooltip = "Needs HDR switched on in Windows and a monitor that supports it." },
    dropdown("hdrFactor", "HDR strength", "How strongly HDR lighting can exceed normal white.", R.hdrFactorChoices()),
    dropdown("grass", "Grass density", "How much grass and small ground clutter is drawn.", R.grassChoices()),
    dropdown("distance", "View distance", "How far terrain and objects are drawn.", R.distanceChoices()),
    dropdown("bloom", "Bloom", "How strong the glow around bright light is.", R.bloomChoices()),
  } } },
  apply = function() Graphics.refresh() end,
})

ns.QoL.Graphics = Graphics

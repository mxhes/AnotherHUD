local ADDON, ns = ...

-- Pure rules of the first-run setup wizard (UI/SetupWizard.lua): the steps,
-- the parts AnotherHUD can draw, the helper switches and when the wizard
-- opens by itself.
local Rules = {}

Rules.STEPS = { "skin", "parts", "helpers", "done" }

-- `modules`: module ids, or "bars" for the action bars (UI/Settings.lua bars()).
Rules.PARTS = {
  { id = "frames", label = "Unit frames",
    tooltip = "Player, Target, Target of Target, Focus, Pet, Party, Boss and the cast bar",
    modules = { "player", "target", "targettarget", "focus", "pet", "party", "boss" } },
  { id = "bars", label = "Resource and XP bars",
    tooltip = "Class resource bar, XP / reputation / honor bar",
    modules = { "resource", "tracking" } },
  { id = "actionbars", label = "Action bars",
    tooltip = "Action bars 1-8, Stance, Pet, totem bar and the radial menu rings",
    modules = "bars" },
  { id = "minimap", label = "Minimap",
    tooltip = "Round or square map with zone name, clock, mail and the addon container",
    modules = { "minimap" } },
}

Rules.HELPERS = { "qolthanks", "qolfastloot", "qoljunk", "qolrepair", "qolaccept", "qolerrors" }

-- The step before / after one (1-based); nil past either end.
function Rules.stepAfter(step)
  if step < #Rules.STEPS then return step + 1 end
  return nil
end

function Rules.stepBefore(step)
  if step > 1 then return step - 1 end
  return nil
end

-- Whether the wizard opens by itself: not done yet and not in combat.
function Rules.shouldOpen(setup, inCombat)
  if type(setup) ~= "table" or setup.done == true then return false end
  return not inCombat
end

ns.SetupRules = Rules

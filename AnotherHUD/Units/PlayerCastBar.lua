local ADDON, ns = ...

-- The detached player cast bar's holder: a plain frame of the cast bar's
-- size that Edit Mode moves like any module (child of `player`: off with
-- it, not in the checklist; its options are the Player's Cast Bar
-- section). Detach cast bar on (and the cast bar on): the Player's cast bar
-- is parented and anchored to the holder, which shows and hides with the
-- Player frame (Base.followPlayer; shown in Edit Mode). Off: the
-- holder stays hidden, so Edit Mode can't select it, and the bar hangs
-- under the Player frame. Shown and moved together through Combat.after.
-- Also off while the Player is turned off (Player's apply re-applies the
-- holder, so the holder hides with it).
local function detached()
  local get = ns.Options.get
  return ns.Modules.isEnabled("player") and get("player", "castBar") == true
    and get("player", "castDetach") == true
end

local function apply(spec)
  local holder = spec.frame
  if not holder then return end
  local on = detached()
  ns.Combat.after("unit:playercast", function()
    local get = ns.Options.get
    holder:SetSize(get("player", "castWidth"), get("player", "castHeight"))
    -- Checked in the client: LibEditMode does not show or select a
    -- registered frame while it is hidden.
    -- Detached: shown and hidden with the Player frame (vehicles). Its QoL
    -- Hide hides the holder (and the bar on it) but keeps it detached.
    ns.Units.Base.followPlayer(holder, on and ns.Modules.isShown("playercast"))
  end)
  local player = ns.Modules.get("player")
  if player and player.frame then ns.Units.Base.anchorCast(player.frame, on and holder or nil) end
end

ns.Modules.define({
  id = "playercast", label = "Player Cast Bar", kind = "unit", parent = "player",
  defaults = {}, settings = {},
  defaultPosition = { point = "CENTER", x = 0, y = -280 },
  create = function(spec)
    local holder = CreateFrame("Frame", "AnotherHUDPlayerCastBarHolder", UIParent)
    holder:Hide()
    spec.frame = holder
    apply(spec)
  end,
  apply = function(spec) apply(spec) end,
  -- Edit Mode open: the holder shown to be moved; closed: its driver back.
  onEditMode = function(spec) apply(spec) end,
})

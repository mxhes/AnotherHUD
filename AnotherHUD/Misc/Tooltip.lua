local ADDON, ns = ...

-- The game tooltip's default spot: an empty frame (AnotherHUDTooltipAnchor,
-- child of UIParent, the Edit Mode frame; LibEditMode draws its selection
-- and name over it in Edit Mode, nothing is drawn otherwise and it never
-- takes the mouse). A hooksecurefunc on GameTooltip_SetDefaultAnchor
-- re-anchors GameTooltip after Blizzard placed it: to the frame by the
-- frame's own point (so it grows away from the nearest screen edge) or,
-- with Pin to cursor, to the mouse with the cursor offsets. Other tooltips
-- and tooltips anchored elsewhere are left alone. Scale sets GameTooltip's
-- scale. Nothing of Blizzard's is replaced or hidden: module off, the hook
-- does nothing and the scale goes back to 1, no /reload needed.
local R = ns.TooltipRules

local ID = "tooltip"
local SIZE = { width = 200, height = 80 }

local function opt(key)
  return ns.Options.get(ID, key)
end

local function tooltip()
  return _G.GameTooltip
end

-- After Blizzard's GameTooltip_SetDefaultAnchor(tip, parent).
local function onDefaultAnchor(spec, tip, parent)
  if tip == nil or tip ~= tooltip() or not spec.frame or not ns.Modules.isEnabled(ID) then return end
  local a = R.anchor({ pin = opt("pinCursor"), x = opt("cursorX"), y = opt("cursorY"),
    point = (spec.frame:GetPoint()) })
  if a.mode == "cursor" then
    -- Checked in the client (2026-11-29): SetOwner(owner, "ANCHOR_CURSOR_RIGHT",
    -- x, y) on Forever keeps the tooltip at the cursor's right with the
    -- offsets and follows the mouse, and setting the owner again right after
    -- Blizzard's SetOwner(parent, "ANCHOR_NONE") keeps the lines added after.
    tip:SetOwner(parent or UIParent, "ANCHOR_CURSOR_RIGHT", a.x, a.y)
  else
    tip:ClearAllPoints()
    tip:SetPoint(a.point, spec.frame, a.point, 0, 0)
  end
end

local function apply(spec)
  local frame = spec.frame
  if not frame then return end
  local on = ns.Modules.isEnabled(ID)
  if on then frame:Show() else frame:Hide() end
  local tip = tooltip()
  -- SetScale on GameTooltip is not protected: also in combat.
  if tip and tip.SetScale then tip:SetScale(on and R.scale(opt("scale")) or 1) end
end

local function slider(key, label, tip, min, max, step)
  return { key = key, type = "slider", label = label, tooltip = tip, min = min, max = max, step = step }
end

ns.Modules.define({
  id = ID, label = "Tooltip", kind = "misc",
  defaults = { pinCursor = false, cursorX = 16, cursorY = 4, scale = 100 },
  settings = {
    { section = "Position", controls = {
      { key = "pinCursor", type = "checkbox", label = "Pin to cursor",
        tooltip = "Show the tooltip at the mouse cursor instead of at this frame." },
      slider("cursorX", "Cursor offset X", "Distance of the tooltip to the right of the cursor.", -100, 100, 1),
      slider("cursorY", "Cursor offset Y", "Distance of the tooltip above the cursor.", -100, 100, 1),
    } },
    { section = "Size", controls = {
      slider("scale", "Scale", "Size of the tooltip, in percent.", 50, 150, 5),
    } },
  },
  -- Near Blizzard's own default spot (bottom right, above the bags).
  defaultPosition = { point = "BOTTOMRIGHT", x = -95, y = 110 },
  create = function(spec)
    local frame = CreateFrame("Frame", "AnotherHUDTooltipAnchor", UIParent)
    frame:SetSize(SIZE.width, SIZE.height)
    frame:EnableMouse(false)
    spec.frame = frame
    -- Checked in the client (2026-11-29): Forever has GameTooltip_SetDefaultAnchor
    -- (tooltip, parent) and Blizzard's unit frames, bags, buffs and action
    -- buttons go through it.
    if not spec.hooked and type(_G.GameTooltip_SetDefaultAnchor) == "function" then
      spec.hooked = true
      hooksecurefunc("GameTooltip_SetDefaultAnchor", function(tip, parent) onDefaultAnchor(spec, tip, parent) end)
    end
    apply(spec)
  end,
  apply = function(spec) apply(spec) end,
})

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
-- Unit info (own switches, on by default except the IDs, independent of the
-- module's switch): a player's name line in their class color, a "Targeting:"
-- line for the unit's target, the guild line as "<Guild> - Rank", and (off by
-- default) a dim "ID n" line on item and spell tooltips. The IDs need
-- TooltipDataProcessor (not the OnTooltipSetUnit fallback). The unit token, class file and flags are read through
-- Util.plain / plainString (a secret value is dropped unread); the target's
-- name is only handed to the widget (AddDoubleLine), never compared or
-- formatted; the whole handler runs in a pcall as a backstop so a client
-- difference can never break a tooltip.
-- UNVERIFIED (check in client): TooltipDataProcessor.AddTooltipPostCall with
-- Enum.TooltipDataType.Unit (else GameTooltip:HookScript("OnTooltipSetUnit")),
-- GameTooltip:GetUnit() giving a unit token in the hook, UnitClass's second
-- return, RAID_CLASS_COLORS, GameTooltipTextLeft1, and an added line staying
-- after the tooltip resizes.
local R = ns.TooltipRules
local L = ns.L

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

local GREY = { 0.7, 0.7, 0.7 }
local TARGET_COLORS = { you = { 1, 0.45, 0.3 }, other = { 1, 1, 1 } }

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

local function unitInfo(tip)
  -- its own switches (Class colors, Show target), not the module's: the unit
  -- info works with the move / scale part of the Tooltip off
  if tip ~= tooltip() then return end
  local classColor, showTarget, guildRank = opt("classColor"), opt("showTarget"), opt("guildRank")
  if not (classColor or showTarget or guildRank) or type(tip.GetUnit) ~= "function" then return end
  -- the unit token and every flag are read through Util.plain / plainString:
  -- a secret value is dropped unread (comparing or indexing it would raise)
  local _, token = tip:GetUnit()
  local unit = ns.Util.plainString(token)
  if not unit then return end
  local isPlayer, unitClass = fn("UnitIsPlayer"), fn("UnitClass")
  if classColor and isPlayer and unitClass and ns.Util.plain(isPlayer(unit)) == true then
    local _, classFile = unitClass(unit)
    local file = ns.Util.plainString(classFile)
    local r, g, b
    if file then r, g, b = R.classColor(file, rawget(_G, "RAID_CLASS_COLORS")) end
    local left = rawget(_G, "GameTooltipTextLeft1")
    if r and type(left) == "table" and type(left.SetTextColor) == "function" then left:SetTextColor(r, g, b) end
  end
  if guildRank and isPlayer and ns.Util.plain(isPlayer(unit)) == true then
    -- the guild line is rewritten only when it is exactly "<Guild>" (read
    -- through plainString): another text or a secret value leaves it alone
    local guildInfo = fn("GetGuildInfo")
    local left2 = rawget(_G, "GameTooltipTextLeft2")
    if guildInfo and type(left2) == "table" and type(left2.GetText) == "function" and type(left2.SetText) == "function" then
      local guild, rank = guildInfo(unit)
      guild, rank = ns.Util.plainString(guild), ns.Util.plainString(rank)
      local text = guild and ns.Util.plainString(left2:GetText())
      local line = guild and R.guildLine(guild, rank)
      -- UNVERIFIED (check in client): GetGuildInfo(unit) giving guild and rank,
      -- GameTooltipTextLeft2 being the guild line with exactly "<Guild>"; Show
      -- makes the tooltip fit the longer line
      if line and text == "<" .. guild .. ">" then
        left2:SetText(line)
        if type(tip.Show) == "function" then tip:Show() end
      end
    end
  end
  local exists, isUnit, name = fn("UnitExists"), fn("UnitIsUnit"), fn("UnitName")
  if showTarget and exists and isUnit and name and type(tip.AddDoubleLine) == "function" then
    local target = unit .. "target"
    local kind = R.targetKind(ns.Util.plain(exists(target)), ns.Util.plain(isUnit(target, "player")))
    -- the name goes to the widget as it is (it may be secret); no name, no line
    local who = kind == "other" and name(target) or nil
    if kind == "you" or who ~= nil then
      local c = TARGET_COLORS[kind]
      tip:AddDoubleLine(L["Targeting:"], kind == "you" and L["you"] or who,
        GREY[1], GREY[2], GREY[3], c[1], c[2], c[3])
      if type(tip.Show) == "function" then tip:Show() end
    end
  end
end

-- After the game filled an item or spell tooltip: a dim "ID n" line.
local function idInfo(tip, data)
  if not opt("showIds") or type(tip) ~= "table" or type(tip.AddLine) ~= "function" then return end
  if type(data) ~= "table" or ns.Util.isSecret(data) then return end
  local line = R.idLine(ns.Util.plain(data.id))
  if not line then return end
  tip:AddLine(line, 0.6, 0.6, 0.6)
  if type(tip.Show) == "function" then tip:Show() end
end

local Tooltip = {}
-- After the game filled a unit tooltip (safe: errors are swallowed).
function Tooltip.onUnit(tip) pcall(unitInfo, tip) end
-- After the game filled an item or spell tooltip (data.id is the id).
function Tooltip.onId(tip, data) pcall(idInfo, tip, data) end
ns.Tooltip = Tooltip

local unitHooked

-- Hooks the unit tooltip once: TooltipDataProcessor when Forever has it,
-- else GameTooltip's OnTooltipSetUnit script.
local function hookUnit()
  if unitHooked then return end
  local proc, enum = rawget(_G, "TooltipDataProcessor"), rawget(_G, "Enum")
  local unitType = type(enum) == "table" and type(enum.TooltipDataType) == "table" and enum.TooltipDataType.Unit
  if type(proc) == "table" and type(proc.AddTooltipPostCall) == "function" and unitType then
    unitHooked = true
    proc.AddTooltipPostCall(unitType, function(tip) Tooltip.onUnit(tip) end)
    -- UNVERIFIED (check in client): the Item and Spell data types and data.id
    for _, kind in ipairs({ "Item", "Spell" }) do
      if enum.TooltipDataType[kind] then
        proc.AddTooltipPostCall(enum.TooltipDataType[kind], function(tip, data) Tooltip.onId(tip, data) end)
      end
    end
  elseif tooltip() and type(tooltip().HookScript) == "function" then
    unitHooked = pcall(function()
      tooltip():HookScript("OnTooltipSetUnit", function(tip) Tooltip.onUnit(tip) end)
    end)
  end
end

-- Called from Core.init: the unit info does not need the module's frame.
function Tooltip.hook() hookUnit() end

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
  defaults = { pinCursor = false, cursorX = 16, cursorY = 4, scale = 100, classColor = true, showTarget = true,
    guildRank = true, showIds = false },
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
    { section = "Unit info", controls = {
      { key = "classColor", type = "checkbox", label = "Class colors",
        tooltip = "Colors a player's name in the tooltip by their class." },
      { key = "showTarget", type = "checkbox", label = "Show target",
        tooltip = "Adds a line with the unit's target to the tooltip." },
      { key = "guildRank", type = "checkbox", label = "Show guild rank",
        tooltip = "Adds the guild rank to a player's guild line." },
      { key = "showIds", type = "checkbox", label = "Show item / spell IDs",
        tooltip = "Adds an ID line to item and spell tooltips." },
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
    hookUnit()
    apply(spec)
  end,
  apply = function(spec) apply(spec) end,
})

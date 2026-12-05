local ADDON, ns = ...

-- The approved action button look (docs/mockups/APPROVED.md §4) on a
-- Blizzard button. Once per button, out of combat, we add our own frames,
-- parented to the button:
--   back  (level - 1): the panel fill (Classic: the round tooltip edge too)
--   cooldown          : Blizzard's, moved to level + 1 and restyled
--   front (level + 2): edge lines, shading, active / hover / pressed / empty
--                      overlays
--   text  (level + 3): Blizzard's hotkey / count / macro name, re-parented
--   glow  (level + 4): the proc glow (Skin/Glow.lua)
-- Blizzard's own border, highlight, pushed, checked and flash textures go to
-- alpha 0. Hooks (Skin/Blizzard.lua) only show / hide / tint our regions and
-- tint the icon; their client values pass Util.plain first (secret -> skip).
-- Per-button data lives in `state`, never on the button.
ns.Skin = ns.Skin or {}
local Button = {}

local state = setmetatable({}, { __mode = "k" })
local skinned = {} -- buttons in skin order (relayoutAll)
local wiredGlobal = false

local function T() return ns.Theme end
local function D() return ns.Skin.Draw end


function Button.state(b)
  return state[b]
end


-- State flags -> our overlays.
local function paintEdges(st)
  ns.Skin.Base.paintEdges(st)
end

local function showState(st)
  D().showAll(st.active, st.checked)
  D().showAll(st.activeGlow, st.checked)
  if st.hover then st.hoverFill:Show() else st.hoverFill:Hide() end
  D().showAll(st.hoverEdge, st.framed and st.hover)
  if st.pressed then st.pressedFill:Show() else st.pressedFill:Hide() end
  if st.isEmpty then st.empty:Show() else st.empty:Hide() end
  D().showAll(st.emptyShadow, st.isEmpty)
  D().showAll(st.equipGlow, st.equipped and not st.isEmpty)
end

-- Whether the button's action is an equipped item (a trinket on the bar);
-- nil when unknown (no action, no API, a secret answer).
-- Checked in the client (2026-12-05): IsEquippedAction on Forever.
local function equippedNow(b)
  local action = b.action
  local api = rawget(_G, "C_ActionBar")
  local f = rawget(_G, "IsEquippedAction") or (type(api) == "table" and api.IsEquippedAction) or nil
  if type(action) ~= "number" or type(f) ~= "function" then return nil end
  local ok, v = pcall(f, action)
  if not ok then return nil end
  v = ns.Util.plain(v)
  if v == nil then return nil end
  return v and true or false
end

local function tintIcon(b, st)
  local icon = st.regions.icon
  if not icon then return end
  -- Stance and pet buttons have no action: Blizzard tints them.
  local action = b.action
  local isUsable = rawget(_G, "IsUsableAction")
  if type(action) ~= "number" or type(isUsable) ~= "function" then return end
  local u, m = isUsable(action)
  local tint = ns.Look.iconTint(st.inRange, ns.Util.plain(u), ns.Util.plain(m))
  if not tint then
    -- unknown (secret): take back a tint of ours, so the icon doesn't stay red
    if st.tinted then
      icon:SetVertexColor(1, 1, 1)
      if icon.SetDesaturated then icon:SetDesaturated(false) end
      st.tinted = false
    end
    return
  end
  icon:SetVertexColor(tint[1], tint[2], tint[3])
  if icon.SetDesaturated then icon:SetDesaturated(tint.desaturate and true or false) end
  st.tinted = tint[1] ~= 1 or tint[2] ~= 1 or tint[3] ~= 1 or tint.desaturate == true
end

local function onChecked(b, checked)
  local st = state[b]
  local v = ns.Util.plain(checked)
  if not st or st.native or v == nil then return end
  st.checked = v and true or false
  showState(st)
end

-- Re-reads the checked flag: the game clears it without SetChecked at times.
local function syncChecked(b)
  onChecked(b, ns.Skin.Blizzard.checked(b))
end

local function onUpdate(b)
  local st = state[b]
  if not st or st.native then return end
  syncChecked(b)
  local icon = st.regions.icon
  local shown = icon and ns.Util.plain(icon:IsShown())
  if shown ~= nil then st.isEmpty = not shown end
  local equipped = equippedNow(b)
  if equipped ~= nil and equipped ~= st.equipped then
    st.equipped = equipped
    paintEdges(st)
  end
  showState(st)
  tintIcon(b, st)
end

-- Re-reads the empty slot and the tint (for bars Blizzard updates as a
-- whole: pet, stance).
Button.refresh = function(b) onUpdate(b) end

local function onRange(b, inRange, checksRange)
  local st = state[b]
  if not st or st.native then return end
  local checks, r = ns.Util.plain(checksRange), ns.Util.plain(inRange)
  if checks == false then st.inRange = true
  elseif checks == nil or r == nil then st.inRange = nil
  else st.inRange = r and true or false end
  tintIcon(b, st)
end

local function onPressed(b, pressed)
  local st = state[b]
  if not st then return end
  st.pressed = pressed and true or false
  showState(st)
  if not pressed then syncChecked(b) end
end

local function onHover(b, over)
  local st = state[b]
  if not st then return end
  st.hover = over and true or false
  paintEdges(st)
  showState(st)
end

-- The proc glow on / off (from Blizzard's alert hooks or Skin/Procs.lua).
function Button.setProc(b, on)
  local st = state[b]
  if not (st and st.glow) then return end
  if on then st.glow:show() else st.glow:hide() end
end

-- fn(button) for every skinned button.
function Button.each(fn)
  for _, b in ipairs(skinned) do
    if state[b] then fn(b) end
  end
end

local function onAlertShow(b)
  Button.setProc(b, true)
end

local function onAlertHide(b)
  Button.setProc(b, false)
end

-- Our frames and textures of one button (created once).
local function build(b)
  local regions = ns.Skin.Blizzard.regions(b)
  -- Checked in the client: a child frame one level below its parent
  -- draws under the parent's icon.
  local back = CreateFrame("Frame", nil, b, "BackdropTemplate")
  back:SetAllPoints(b)
  local front = CreateFrame("Frame", nil, b)
  front:SetAllPoints(b)
  local text = CreateFrame("Frame", nil, b)
  text:SetAllPoints(b)
  local st = { regions = regions, text = text,
    inRange = true, checked = false, hover = false, pressed = false, isEmpty = false }
  ns.Skin.Base.build(st, back, front)
  st.empty = D().tile(front, "BACKGROUND")
  st.emptyShadow = D().strips(front, "BACKGROUND", 1)
  st.active = D().rect(front, "OVERLAY")
  st.activeGlow = D().strips(front, "ARTWORK", 2)
  st.pressedFill = D().tile(front, "ARTWORK", 3)
  st.hoverFill = D().tile(front, "ARTWORK", 4)
  st.hoverEdge = D().rect(front, "OVERLAY", 2) -- padding 0: hover's inner gold edge
  st.equipGlow = D().strips(front, "ARTWORK", 1) -- equipped item: green inner glow
  st.glow = ns.Skin.Glow.attachFor(b)
  return st
end

-- Blizzard skin (APPROVED.md §10): Blizzard's art, fonts, cooldown and
-- tints stay as they are; we only add the proc glow and its hooks.
local function buildNative(b)
  local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
  return { native = true, glow = ns.Skin.Glow.attachFor(b, level + 4) }
end

local function wire(b, native)
  local B = ns.Skin.Blizzard
  if not native then
    -- Blizzard shows its equipped frame again on updates (and resets its
    -- alpha, seen 2026-12-05): hide it after each Show / SetAlpha
    local border = state[b] and state[b].regions.border
    if border then
      local function hide() border:Hide() end
      B.hookOnce(border, "Show", hide)
      B.hookOnce(border, "SetAlpha", hide)
    end
    B.onUpdate(b, onUpdate)
    B.onChecked(b, onChecked)
    B.onPressed(b, onPressed)
    B.onHover(b, onHover)
  end
  if not wiredGlobal then
    wiredGlobal = true
    B.onRange(onRange)
    B.onAlert(onAlertShow, onAlertHide)
    -- Casts starting / ending: re-read every button's checked flag.
    local events = CreateFrame("Frame")
    events:RegisterEvent("ACTIONBAR_UPDATE_STATE")
    events:SetScript("OnEvent", function()
      for sb in pairs(state) do syncChecked(sb) end
    end)
  end
end

local function placeText(fs, parent, point, x, y, size, color, shown)
  if not fs then return end
  fs:SetParent(parent)
  ns.Look.setFont(fs, size)
  if color then fs:SetTextColor(color[1], color[2], color[3], color[4] or 1) end
  fs:ClearAllPoints()
  fs:SetPoint(point, parent, point, x, y)
  fs:SetAlpha(shown and 1 or 0)
end

-- Places and tints everything for the current skin and the bar's opts.
local function layout(b, st, opts)
  local Th, Dr = T(), D()
  local B = Th.button
  local framed = opts.framed == true
  local level = (b.GetFrameLevel and b:GetFrameLevel()) or 1
  st.back:SetFrameLevel(math.max(0, level - 1))
  st.front:SetFrameLevel(level + 2)
  st.text:SetFrameLevel(level + 3)
  st.glow.frame:SetFrameLevel(level + 4)

  for _, t in ipairs(st.regions.hide) do t:SetAlpha(0) end
  for _, t in ipairs(st.regions.autocast) do t:SetAlpha(0) end

  -- fill, edge lines and shading (Skin/Base.lua)
  local e = ns.Skin.Base.layout(st, opts)
  local panel = ns.Look.colors().panelTint

  -- icon and cooldown inside the edge
  local icon = st.regions.icon
  if icon then
    ns.Skin.Base.placeIcon(st, icon, b, e)
    local c = B.iconCrop
    icon:SetTexCoord(c, 1 - c, c, 1 - c)
    if st.regions.mask and icon.RemoveMaskTexture then pcall(icon.RemoveMaskTexture, icon, st.regions.mask) end
  end
  -- Blizzard's green equipped-item frame: hidden, our green edge and glow
  -- stand in (APPROVED.md §12)
  if st.regions.border then st.regions.border:Hide() end
  Dr.placeStrips(st.equipGlow, st.front, e, B.equippedGlow, B.equipped, B.equippedGlowAlpha, true)

  local sizes = ns.Look.fontSizes(opts.fontSize)
  local cd = st.regions.cooldown
  if cd then
    cd:ClearAllPoints()
    cd:SetPoint("TOPLEFT", b, "TOPLEFT", e, -e)
    cd:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -e, e)
    cd:SetFrameLevel(level + 1)
    if cd.SetSwipeColor then cd:SetSwipeColor(0, 0, 0, B.swipeAlpha) end
    if cd.SetDrawEdge then cd:SetDrawEdge(false) end
    if cd.SetCountdownFont then cd:SetCountdownFont(Dr.cooldownFont(sizes.cooldown)) end
  end

  -- state overlays inside the edge
  Dr.placeRect(st.active, st.front, e, B.activeEdge)
  Dr.tintAll(st.active, ns.Look.colors().gold)
  Dr.placeStrips(st.activeGlow, st.front, e + B.activeEdge, B.activeGlow, ns.Look.colors().gold, B.activeGlowAlpha, true)
  Dr.placeRect(st.hoverEdge, st.front, e, 1)
  Dr.tintAll(st.hoverEdge, ns.Look.colors().buttonEdgeHover)
  ns.Skin.Glow.paint(st.glow)
  ns.Skin.Glow.place(st.glow, framed and e or 0)
  Dr.inset(st.hoverFill, st.front, e)
  Dr.tint(st.hoverFill, ns.Look.colors().hoverFill)
  Dr.inset(st.pressedFill, st.front, e)
  Dr.tint(st.pressedFill, B.pressed)
  Dr.inset(st.empty, st.front, e)
  Dr.tint(st.empty, panel, B.emptyAlpha)
  Dr.placeStrips(st.emptyShadow, st.front, e, B.emptyShadowSize, B.emptyShadow, B.emptyShadow[4], true)

  -- texts
  local r = st.regions
  placeText(r.hotkey, st.text, "TOPRIGHT", -(e + 1), -e, sizes.hotkey, nil, opts.hotkey ~= false)
  placeText(r.count, st.text, "BOTTOMRIGHT", -(e + 1), e - 1, sizes.count, nil, opts.count ~= false)
  placeText(r.name, st.text, "BOTTOM", 0, e, sizes.macro, B.macroColor, opts.macro ~= false)
  if r.name and r.name.SetJustifyH then r.name:SetJustifyH("CENTER") end

  onUpdate(b)
end

-- Skins `b` with the bar's opts { shading, hotkey, count, macro, fontSize };
-- again with new opts it only relayouts. Waits for combat to end.
function Button.skin(b, opts)
  if type(b) ~= "table" then return end
  opts = opts or {}
  local key = "skin:" .. tostring(b.GetName and b:GetName() or b)
  ns.Combat.after(key, function()
    local st = state[b]
    if not st then
      local native = ns.Look.native()
      st = native and buildNative(b) or build(b)
      state[b] = st
      skinned[#skinned + 1] = b
      wire(b, native)
    end
    st.opts = opts
    if st.native then return end
    layout(b, st, opts)
  end)
end

-- Every skinned button again with its last opts (after a skin change).
function Button.relayoutAll()
  for _, b in ipairs(skinned) do
    local st = state[b]
    if st then Button.skin(b, st.opts) end
  end
end

ns.Skin.Button = Button

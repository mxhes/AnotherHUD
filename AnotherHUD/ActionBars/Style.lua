local ADDON, ns = ...

-- The action bars follow the options page: a changed Skin, Font, Outline or
-- Text shadow restyles every bar (buttons, autocast, totem slots, ring
-- buttons, the ring setup window). Called by UI/Settings.setAll after the
-- value is stored. The bars read the General look through Core/Look.lua
-- (cached; Look.refresh re-reads the page, Look.refreshFonts only the font
-- options: a font change never re-reads the skin). Into or out of a native
-- skin (Blizzard) nothing is redrawn: the bars stay in the skin they are
-- drawn in (Look.pin) until a /reload.
ns.ActionBars = ns.ActionBars or {}
local Style = {}

local L = ns.L

-- The relayout of everything skinned, out of combat; each part only when
-- its file is loaded.
local function restyle()
  ns.Combat.after("bars:restyle", function()
    if ns.Skin then
      if ns.Skin.Button then ns.Skin.Button.relayoutAll() end
      if ns.Skin.Autocast then ns.Skin.Autocast.relayoutAll() end
      if ns.Skin.TotemSlot then ns.Skin.TotemSlot.relayoutAll() end
    end
    if ns.UI then
      if ns.UI.RingButtons then ns.UI.RingButtons.relayoutAll() end
      if ns.UI.RingSetup and ns.UI.RingSetup.widgets then ns.UI.RingSetup.widgets.restyle() end
    end
    -- the edge width sets the padding-0 step
    if ns.BarModules and ns.BarModules.Common then ns.BarModules.Common.layoutAll() end
  end)
end

-- Reacts to option `key` of the page having changed. Returns true when a
-- /reload is needed (the line telling so is printed here).
function Style.changed(key)
  if key == "skin" then
    local drawn = ns.Look.skin() -- before the refresh: what the bars wear now
    ns.Look.refresh()
    local wanted = ns.Theme.barSkin(ns.Look.wantedId())
    if (drawn.native == true) ~= (wanted.native == true) then
      ns.Look.pin(drawn.id)
      ns.Util.say(L["Type /reload to apply"])
      return true
    end
    ns.Look.pin(nil)
    restyle()
    return false
  elseif key == "look" then
    restyle() -- the global Frame look rows: Look.skin() reads them on each call
    return false
  elseif key == "fontFace" or key == "fontOutline" or key == "fontShadow" then
    ns.Look.refreshFonts() -- the skin the bars wear stays
    restyle()
    return false
  end
  return false
end

ns.ActionBars.Style = Style

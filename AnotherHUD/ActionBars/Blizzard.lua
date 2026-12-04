local ADDON, ns = ...

-- Blizzard's Micro Menu and Bag Bar (spec 2026-11-29-micro-bags-design.md):
-- not ours, not restyled. A Hide checkbox and an Opacity slider on their own
-- Edit Mode panels (spec.system by name, EditMode/System.lua). Hidden = the
-- frame is hidden, so it catches no clicks; key bindings still open bags and
-- panels. Blizzard showing a hidden bar again (bag / micro button updates)
-- hides it again through a hook on its Show. In Edit Mode both show fully.
-- Only a bar we hid is shown again: one Blizzard hid stays Blizzard's.
-- Client calls only inside functions.

-- Checked in the client: Hide / Show / SetAlpha on these frames out of
-- combat cause no taint of Edit Mode or the micro buttons.
local function define(id, label, systemName, frameNames, hideTip)
  local hooked, editing, weHid = false, false, false

  -- Checked in the client: the frame names on Forever
  -- (MicroMenuContainer / MicroMenu, BagsBar).
  local function frame()
    for _, name in ipairs(frameNames) do
      local f = rawget(_G, name)
      if type(f) == "table" and type(f.Hide) == "function" then return f end
    end
  end

  local function wantHidden()
    return ns.Options.get(id, "hide") and not editing
  end

  local function hide(f)
    ns.Combat.after(id .. ":hide", function()
      f:Hide()
      weHid = true
    end)
  end

  local function hook(f)
    if hooked or type(hooksecurefunc) ~= "function" then return end
    hooked = true
    hooksecurefunc(f, "Show", function(self)
      if wantHidden() then hide(self) end
    end)
  end

  local function refresh()
    local f = frame()
    if not f then return end
    hook(f)
    ns.Combat.after(id .. ":look", function()
      if editing then
        f:SetAlpha(1)
      else
        f:SetAlpha((ns.Options.get(id, "alpha") or 100) / 100)
      end
      if wantHidden() then
        hide(f)
      elseif weHid then
        weHid = false
        f:Show()
      end
    end)
  end

  ns.Modules.define{
    id = id,
    label = label,
    kind = "misc",
    group = "actionbars",
    system = { name = systemName },
    defaults = { hide = false, alpha = 100 },
    settings = {
      { section = "Look", controls = {
        { key = "hide", type = "checkbox", label = "Hide bar",
          tooltip = hideTip },
        { key = "alpha", type = "slider", label = "Opacity", min = 10, max = 100, step = 5,
          tooltip = "How visible the bar is; 100 is fully visible" },
      } },
    },
    -- no spec.frame: the frame is Blizzard's, not one of our Edit Mode frames
    create = function() refresh() end,
    apply = function() refresh() end,
    onEditMode = function(_, active)
      editing = active and true or false
      refresh()
    end,
  }
end

-- Checked in the client: Enum.EditModeSystem.MicroMenu and .Bags on
-- Forever.
define("micromenu", "Micro menu", "MicroMenu", { "MicroMenuContainer", "MicroMenu" },
  "Hides the micro menu outside Edit Mode; key bindings still work")
define("bagbar", "Bag bar", "Bags", { "BagsBar" },
  "Hides the bag bar outside Edit Mode; key bindings still work")

local ADDON, ns = ...

-- Auto-type DELETE (`qolautodelete`, group "items", off by default): when
-- the game shows its typing confirmation for destroying a good item or quest
-- item (Core/QoLItemRules.lua isTypedDelete), the edit box is filled with
-- the word the game expects and loses the cursor (Enter would delete). Only
-- the box is filled: the player clicks Delete. The hook is a hooksecurefunc on StaticPopup_Show, installed once
-- on the first switch-on and never removed; it does nothing while the
-- switch is off. Nothing is written into Blizzard's tables. No client calls
-- at load; a call missing on Forever does nothing.
-- UNVERIFIED (check in client): StaticPopup_Show, StaticPopup_Visible (the
-- shown popup's frame name), the box as frame.EditBox / frame.editBox /
-- <name>EditBox, DELETE_ITEM_CONFIRM_STRING, and that setting the text
-- enables the Delete button on Forever.
ns.QoL = ns.QoL or {}
local Items = {}

local ID = "qolautodelete"
local hooked = false

-- The popup's edit box for the shown popup `which`, or nil.
local function editBox(which)
  local visible = rawget(_G, "StaticPopup_Visible")
  if type(visible) ~= "function" then return nil end
  local name = visible(which)
  if type(name) ~= "string" then return nil end
  local frame = rawget(_G, name)
  if type(frame) ~= "table" then return nil end
  local box = frame.EditBox or frame.editBox or rawget(_G, name .. "EditBox")
  if type(box) == "table" and type(box.SetText) == "function" then return box end
  return nil
end

function Items.onShow(which)
  if not ns.Modules.isEnabled(ID) or not ns.QoLItemRules.isTypedDelete(which) then return end
  local word = rawget(_G, "DELETE_ITEM_CONFIRM_STRING")
  if type(word) ~= "string" or word == "" then return end
  local box = editBox(which)
  if box then
    box:SetText(word)
    -- the popup puts the cursor in the box and Enter deletes once Delete is
    -- enabled: give the cursor up so only a click deletes
    if type(box.ClearFocus) == "function" then box:ClearFocus() end
  end
end

-- Installs the hook on the first switch-on (Core.init and the switch).
function Items.refresh()
  if hooked or not ns.Modules.isEnabled(ID) then return end
  local hook, show = rawget(_G, "hooksecurefunc"), rawget(_G, "StaticPopup_Show")
  if type(hook) ~= "function" or type(show) ~= "function" then return end
  hooked = true
  hook("StaticPopup_Show", function(which) Items.onShow(which) end)
end

ns.Modules.define({
  id = ID, label = "Auto-type DELETE",
  tooltip = "Fills in the word the game asks for when you destroy a good item. You still click Delete.",
  kind = "misc", group = "items", defaultEnabled = false,
  onToggle = function() Items.refresh() end,
})

ns.QoL.Items = Items

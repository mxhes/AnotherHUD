local h = ...
local fakes = dofile("tests/fakes.lua")

-- Auto-type DELETE (QoL/Items.lua): a switch, off by default, that fills the
-- confirm word into the game's typing popups for destroying an item.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLItemRules.lua", "EditMode/Checklist.lua", "QoL/Items.lua" }

local function with(globals, fn)
  local client = fakes.client{}
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, client)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

-- Fake popups: plain tables (a fake frame answers every key). `state.box`
-- names the edit box field the popup frame carries; fills land in
-- `state.filled`.
local function popups(state)
  state.filled, state.cleared = {}, 0
  local box = { SetText = function(_, text) state.filled[#state.filled + 1] = text end,
    ClearFocus = function() state.cleared = state.cleared + 1 end }
  local frame = {}
  if state.box == "EditBox" or state.box == nil then frame.EditBox = box end
  if state.box == "editBox" then frame.editBox = box end
  local g = {
    StaticPopup_Show = function() end,
    StaticPopup_Visible = function() return "StaticPopup1" end,
    StaticPopup1 = frame,
    DELETE_ITEM_CONFIRM_STRING = state.word or "DELETE",
  }
  if state.box == "global" then g.StaticPopup1EditBox = box end
  return g
end

h.test("auto-type DELETE is defined off by default in group items", function()
  with(popups({}), function(ns)
    local spec = ns.Modules.get("qolautodelete")
    h.eq({ ns.Modules.isEnabled("qolautodelete"), spec.label, spec.group, spec.kind },
      { false, "Auto-type DELETE", "items", "misc" })
  end)
end)

h.test("switched off: the popup is left empty", function()
  local state = {}
  with(popups(state), function()
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq(state.filled, {})
  end)
end)

h.test("switched on: both typing popups get the confirm word", function()
  local state = {}
  with(popups(state), function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    StaticPopup_Show("DELETE_GOOD_QUEST_ITEM")
    h.eq(state.filled, { "DELETE", "DELETE" })
  end)
end)

h.test("the confirm word is the game's own (other languages)", function()
  local state = { word = "LÖSCHEN" }
  with(popups(state), function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq(state.filled, { "LÖSCHEN" })
  end)
end)

h.test("the edit box is found as editBox or as StaticPopup1EditBox too", function()
  for _, field in ipairs({ "editBox", "global" }) do
    local state = { box = field }
    with(popups(state), function(ns)
      ns.EditMode.Checklist.toggle("qolautodelete", true)
      StaticPopup_Show("DELETE_GOOD_ITEM")
      h.eq(state.filled, { "DELETE" }, field)
    end)
  end
end)

h.test("other popups are left alone", function()
  local state = {}
  with(popups(state), function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_ITEM")
    StaticPopup_Show("ANOTHERHUD_RINGS_KEY")
    StaticPopup_Show(nil)
    h.eq(state.filled, {})
  end)
end)

h.test("switched off again: the hook does nothing", function()
  local state = {}
  with(popups(state), function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    ns.EditMode.Checklist.toggle("qolautodelete", false)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq(state.filled, {})
  end)
end)

h.test("toggling on twice installs the hook once", function()
  local state = {}
  with(popups(state), function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    ns.EditMode.Checklist.toggle("qolautodelete", false)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq(state.filled, { "DELETE" })
  end)
end)

h.test("missing popup helpers, word or box: no error", function()
  for _, missing in ipairs({ "StaticPopup_Visible", "DELETE_ITEM_CONFIRM_STRING", "StaticPopup1" }) do
    local state = {}
    local g = popups(state)
    g[missing] = fakes.NIL
    with(g, function(ns)
      ns.EditMode.Checklist.toggle("qolautodelete", true)
      StaticPopup_Show("DELETE_GOOD_ITEM")
      h.eq(state.filled, {}, missing)
    end)
  end
end)

h.test("without StaticPopup_Show or hooksecurefunc: switching on is no error", function()
  with({ StaticPopup_Show = fakes.NIL }, function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
  end)
end)

h.test("after the fill the box gives up the cursor, so Enter cannot delete", function()
  local state = {}
  with(popups(state), function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq({ state.filled, state.cleared }, { { "DELETE" }, 1 })
    StaticPopup_Show("DELETE_ITEM")
    h.eq(state.cleared, 1)
  end)
end)

h.test("a popup frame without an edit box: no error", function()
  local state = {}
  local g = popups(state)
  g.StaticPopup1 = {}
  with(g, function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq(state.filled, {})
  end)
end)

h.test("a box without ClearFocus is still filled", function()
  local state = {}
  local g = popups(state)
  g.StaticPopup1 = { EditBox = { SetText = function(_, t) state.filled[#state.filled + 1] = t end } }
  with(g, function(ns)
    ns.EditMode.Checklist.toggle("qolautodelete", true)
    StaticPopup_Show("DELETE_GOOD_ITEM")
    h.eq(state.filled, { "DELETE" })
  end)
end)

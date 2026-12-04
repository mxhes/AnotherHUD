local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/Look.lua", "Core/Rings.lua", "Core/RingStore.lua", "Core/RingSlot.lua",
  "Core/RingCatalog.lua", "Skin/Draw.lua", "Skin/Base.lua", "UI/RingSetup.lua", "UI/RingPicker.lua" }

-- The client globals the windows use, the store for "Me" with
-- rings[i] = { name, key, n } (n spell slots with ids 1..n), and the module
-- files loaded. t.popups lists StaticPopup_Show calls { which, a1, a2, data };
-- t.accept() runs the last one's OnAccept. t.mods sets the held modifiers,
-- t.bound[key] what GetBindingAction answers.
local function setup(rings)
  local client = fakes.client()
  local t = { popups = {}, mods = {}, bound = {}, said = {} }
  local globals = {
    UnitName = function() return "Me" end,
    GetRealmName = function() return "Realm" end,
    UISpecialFrames = {},
    StaticPopupDialogs = {},
    StaticPopup_Show = function(which, a1, a2, data)
      t.popups[#t.popups + 1] = { which = which, a1 = a1, a2 = a2, data = data }
    end,
    GetBindingAction = function(key) return t.bound[key] or "" end,
    GetBindingName = function(action) return "Name of " .. action end,
    IsShiftKeyDown = function() return t.mods.shift == true end,
    IsControlKeyDown = function() return t.mods.ctrl == true end,
    IsAltKeyDown = function() return t.mods.alt == true end,
  }
  local previous = {}
  for k, v in pairs(globals) do previous[k] = rawget(_G, k); _G[k] = v end
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.Util.say = function(msg) t.said[#t.said + 1] = msg end
  ns.RingSlot.info = function(slot) return { icon = "icon" .. slot.id, name = "Slot " .. slot.id, usable = true } end
  for _, r in ipairs(rings or {}) do
    local ring = ns.RingStore.new(r.name)
    for i = 1, r.n or 0 do ring.slots[i] = { kind = "spell", id = i } end
    if r.key then ns.RingStore.setKey(ring.uid, r.key) end
  end
  t.ns, t.client = ns, client
  function t.ui() return ns.UI.RingSetup.state() end
  function t.click(w, button) w.frame._scripts.OnClick(w.frame, button or "LeftButton") end
  function t.accept()
    local p = t.popups[#t.popups]
    _G.StaticPopupDialogs[p.which].OnAccept({}, p.data)
  end
  function t.cleanup()
    for k in pairs(globals) do _G[k] = previous[k] end
    client.restore()
  end
  return t
end

h.test("new ring, rename, delete through the setup", function()
  local t = setup()
  local S = t.ns.RingStore
  t.ns.UI.RingSetup.open()
  local ui = t.ui()
  h.eq(ui.frame:IsShown(), true)
  h.eq(ui.frame._strata, "DIALOG")
  h.eq(ui.uid, nil)
  local found = false
  for _, name in ipairs(_G.UISpecialFrames) do if name == ui.frame:GetName() then found = true end end
  h.eq(found, true, "closed by Escape")
  t.click(ui.newRing)
  local list = S.mine().list
  h.eq(#list, 1)
  h.eq(list[1].name, "Ring 1")
  h.eq(ui.uid, list[1].uid)
  h.eq(ui.ringRows[1].label:GetText(), "Ring 1")
  t.click(ui.newRing)
  h.eq(list[2].name, "Ring 2")
  h.eq(ui.uid, list[2].uid)
  -- rename through the name field
  ui.name:SetText("Travel")
  ui.name._scripts.OnEnterPressed(ui.name)
  h.eq(S.get(list[2].uid).name, "Travel")
  h.eq(ui.ringRows[2].label:GetText(), "Travel")
  -- an empty name is not taken
  ui.name:SetText("")
  ui.name._scripts.OnEnterPressed(ui.name)
  h.eq(S.get(list[2].uid).name, "Travel")
  h.eq(ui.name:GetText(), "Travel")
  -- delete asks first
  local uid = ui.uid
  t.click(ui.delete)
  h.eq(t.popups[1].which, "ANOTHERHUD_RINGS_DELETE")
  h.eq(t.popups[1].a1, "Travel")
  h.eq(S.get(uid) ~= nil, true)
  t.accept()
  h.eq(S.get(uid), nil)
  h.eq(ui.uid, list[1].uid)
  -- combat closes the window
  t.client.fire("PLAYER_REGEN_DISABLED")
  h.eq(ui.frame:IsShown(), false)
  t.cleanup()
end)

h.test("key capture builds SHIFT-F and refuses a taken key", function()
  local t = setup({ { name = "Travel", key = "G" }, { name = "Toys" } })
  local S = t.ns.RingStore
  t.ns.UI.RingSetup.open(2)
  local ui = t.ui()
  local kb = ui.key.frame
  t.click(ui.key)
  h.eq(ui.capturing, true)
  t.mods.shift = true
  kb._scripts.OnKeyDown(kb, "LSHIFT") -- a lone modifier waits for the key
  h.eq(ui.capturing, true)
  kb._scripts.OnKeyDown(kb, "F")
  h.eq(ui.capturing, false)
  h.eq(S.get(2).key, "SHIFT-F")
  h.eq(ui.key.label:GetText(), "Shift-F")
  -- all three modifiers in the game's order
  t.mods.ctrl, t.mods.alt = true, true
  h.eq(t.ns.UI.RingSetup.keyFrom("F"), "ALT-CTRL-SHIFT-F")
  t.mods = {}
  -- a key of another ring is refused
  t.click(ui.key)
  kb._scripts.OnKeyDown(kb, "G")
  h.eq(S.get(2).key, "SHIFT-F")
  h.eq(ui.message:GetText(), "Already used by Travel.")
  -- a bound key asks first
  t.bound.H = "JUMP"
  t.click(ui.key)
  kb._scripts.OnKeyDown(kb, "H")
  h.eq(S.get(2).key, "SHIFT-F")
  h.eq(t.popups[1].which, "ANOTHERHUD_RINGS_KEY")
  h.eq(t.popups[1].a1, "H")
  h.eq(t.popups[1].a2, "Name of JUMP")
  t.accept()
  h.eq(S.get(2).key, "H")
  -- mouse buttons 3 to 5, Escape cancels, Clear clears
  t.click(ui.key)
  kb._scripts.OnMouseDown(kb, "Button4")
  h.eq(S.get(2).key, "BUTTON4")
  t.click(ui.key)
  kb._scripts.OnKeyDown(kb, "ESCAPE")
  h.eq(ui.capturing, false)
  h.eq(S.get(2).key, "BUTTON4")
  t.click(ui.clear)
  h.eq(S.get(2).key, nil)
  t.cleanup()
end)

h.test("copy asks first, then replaces", function()
  local t = setup({ { name = "Mine", n = 1 } })
  local S = t.ns.RingStore
  t.ns.UI.RingSetup.open()
  local ui = t.ui()
  -- no other character yet
  t.click(ui.copy)
  h.eq(ui.copyList.frame:IsShown(), true)
  h.eq(ui.copyList.empty:GetText(), "No other character has rings yet.")
  h.eq(ui.copyList.empty:IsShown(), true)
  t.click(ui.copy) -- a second click closes the list
  h.eq(ui.copyList.frame:IsShown(), false)
  t.ns.db.rings["Alt"] = { list = { { uid = 1, name = "Herbs", key = "F", button = false, slots = {} } } }
  t.click(ui.copy)
  h.eq(ui.copyList.empty:IsShown(), false)
  local row = ui.copyList.rows[1]
  h.eq(row.label:GetText(), "Alt")
  t.click(row)
  h.eq(t.popups[1].which, "ANOTHERHUD_RINGS_COPY")
  h.eq(t.popups[1].a1, "Alt")
  h.eq(S.mine().list[1].name, "Mine") -- nothing changed yet
  t.accept()
  h.eq(S.mine().list[1].name, "Herbs")
  h.eq(S.mine().list[1].key, nil)
  h.eq(ui.ringRows[1].label:GetText(), "Herbs")
  t.cleanup()
end)

h.test("picker add stops at 12", function()
  local t = setup({ { name = "Travel", n = 10 } })
  local rows = {}
  for i = 1, 13 do rows[i] = { slot = { kind = "mount", id = 100 + i }, name = "Mount " .. i, icon = i, usable = true } end
  t.ns.RingCatalog.list = function(tab) return tab == "mounts" and rows or {} end
  local changes = 0
  t.ns.RingStore.onChange(function() changes = changes + 1 end)
  t.ns.UI.RingPicker.open(1)
  local P = t.ns.UI.RingPicker.state()
  h.eq(P.frame:IsShown(), true)
  h.eq(P.tab, "mounts")
  h.eq(#P.rows, 13)
  -- search filters as you type
  P.search:SetText("mount 1")
  P.search._scripts.OnTextChanged(P.search, true)
  h.eq(#P.rows, 5) -- 1, 10, 11, 12, 13
  P.search:SetText("")
  P.search._scripts.OnTextChanged(P.search, true)
  local ring = t.ns.RingStore.get(1)
  t.click(P.rowWidgets[1].add)
  h.eq(#ring.slots, 11)
  h.eq(ring.slots[11], { kind = "mount", id = 101 })
  h.eq(changes, 1)
  h.eq(P.frame:IsShown(), true, "the picker stays open")
  h.eq(P.rowWidgets[2].add.enabled, true)
  t.click(P.rowWidgets[2].add)
  h.eq(#ring.slots, 12)
  h.eq(P.rowWidgets[3].add.enabled, false)
  t.click(P.rowWidgets[3].add)
  h.eq(#ring.slots, 12)
  h.eq(changes, 2)
  -- the setup's "+ Add slot" greys out too
  t.ns.UI.RingSetup.open(1)
  h.eq(t.ui().addSlot.enabled, false)
  h.eq(t.ui().slotsLabel:GetText(), "Slots (12 of 12)")
  -- uncached item names come in later: the list is read again
  rows[14] = { slot = { kind = "mount", id = 200 }, name = "Late", icon = 1, usable = true }
  t.client.fire("GET_ITEM_INFO_RECEIVED")
  h.eq(#P.rows, 14)
  t.cleanup()
end)

h.test("setup slot rows move and remove through the store", function()
  local t = setup({ { name = "Travel", n = 3 } })
  local changes = 0
  t.ns.RingStore.onChange(function() changes = changes + 1 end)
  t.ns.UI.RingSetup.open(1)
  local ui = t.ui()
  local ring = t.ns.RingStore.get(1)
  h.eq(ui.slotsLabel:GetText(), "Slots (3 of 12)")
  t.click(ui.slotRows[1].down)
  h.eq(ring.slots[1].id, 2)
  h.eq(ring.slots[2].id, 1)
  t.click(ui.slotRows[2].up)
  h.eq(ring.slots[1].id, 1)
  t.click(ui.slotRows[3].remove)
  h.eq(#ring.slots, 2)
  h.eq(changes, 3)
  h.eq(ui.slotRows[3].frame:IsShown(), false)
  -- the on-screen button toggle
  t.click(ui.check)
  h.eq(ring.button, true)
  t.cleanup()
end)

h.test("a name typed for one ring stays with it when another ring is chosen", function()
  local t = setup({ { name = "Travel" }, { name = "Toys" } })
  local S = t.ns.RingStore
  t.ns.UI.RingSetup.open(2)
  local ui = t.ui()
  ui.name:SetText("Fun")
  ui.name.HasFocus = function() return true end -- still typing: refresh leaves the field alone
  ui.name.ClearFocus = function(self) self.HasFocus = nil end
  t.click(ui.ringRows[1]) -- no Enter
  h.eq(S.get(2).name, "Fun")
  h.eq(S.get(1).name, "Travel")
  h.eq(ui.uid, 1)
  h.eq(ui.name:GetText(), "Travel")
  t.cleanup()
end)

h.test("reopening after a skin switch repaints the window's texts", function()
  local t = setup()
  local hex = t.ns.Theme.colorToHex
  t.ns.DB.profile().skin = "classic"; t.ns.Look.refresh()
  t.ns.UI.RingSetup.open()
  local ui = t.ui()
  h.eq(ui.win.title._font[1], t.ns.Theme.fontFiles.game)
  h.eq(hex(ui.win.title._textColor), "ffd100")
  t.ns.UI.RingSetup.close()
  t.ns.DB.profile().skin = "modern"; t.ns.Look.refresh()
  t.ns.UI.RingSetup.open()
  h.eq(ui.win.title._font[1], t.ns.Theme.fontFiles.inter)
  h.eq(hex(ui.win.title._textColor), "e6ba66")
  h.eq(hex(ui.slotsLabel._textColor), "9aa8bd")
  h.eq(ui.win.close.label._font[1], t.ns.Theme.fontFiles.inter)
  t.cleanup()
end)

h.test("a skin switch repaints an open window at once", function()
  local t = setup()
  t.ns.UI.RingSetup.open()
  local ui = t.ui()
  t.ns.DB.profile().skin = "modern"; t.ns.Look.refresh()
  t.ns.UI.RingSetup.widgets.restyle()
  h.eq(ui.win.title._font[1], t.ns.Theme.fontFiles.inter)
  h.eq(t.ns.Theme.colorToHex(ui.win.title._textColor), "e6ba66")
  t.cleanup()
end)

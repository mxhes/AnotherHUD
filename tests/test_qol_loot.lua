local h = ...
local fakes = dofile("tests/fakes.lua")

-- Fast loot (QoL/Loot.lua): a switch, off by default, that takes every loot
-- slot on LOOT_READY while the game's auto-loot is in effect.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLLootRules.lua", "EditMode/Checklist.lua", "QoL/Loot.lua" }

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

-- Fake loot: `state.items` slots, `state.setting` (autoLootDefault),
-- `state.modifier` (AUTOLOOTTOGGLE held); looted slots go into `state.looted`.
local function loot(state)
  state.looted = {}
  return {
    GetNumLootItems = function() return state.items or 0 end,
    LootSlot = function(i) state.looted[#state.looted + 1] = i end,
    GetCVarBool = function(name) return name == "autoLootDefault" and state.setting == true end,
    IsModifiedClick = function(name) return name == "AUTOLOOTTOGGLE" and state.modifier == true end,
  }
end

h.test("fast loot is defined off by default in group loot", function()
  with(loot({}), function(ns)
    local spec = ns.Modules.get("qolfastloot")
    h.eq(ns.Modules.isEnabled("qolfastloot"), false)
    h.eq({ spec.label, spec.group, spec.kind }, { "Fast loot", "loot", "misc" })
  end)
end)

h.test("switched off: LOOT_READY takes nothing", function()
  local state = { items = 3 }
  with(loot(state), function(_, client)
    client.fire("LOOT_READY", true)
    h.eq(state.looted, {})
  end)
end)

h.test("switched on: LOOT_READY with auto-loot takes every slot, last first", function()
  local state = { items = 3 }
  with(loot(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolfastloot", true)
    client.fire("LOOT_READY", true)
    h.eq(state.looted, { 3, 2, 1 })
  end)
end)

h.test("switched on: LOOT_READY without auto-loot takes nothing", function()
  local state = { items = 3 }
  with(loot(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolfastloot", true)
    client.fire("LOOT_READY", false)
    h.eq(state.looted, {})
  end)
end)

h.test("no event argument: the setting decides, the modifier swaps it", function()
  local state = { items = 2, setting = true, modifier = true }
  with(loot(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolfastloot", true)
    client.fire("LOOT_READY")
    h.eq(state.looted, {})
    state.modifier = false
    client.fire("LOOT_READY")
    h.eq(state.looted, { 2, 1 })
  end)
end)

h.test("missing loot calls: no error, nothing taken", function()
  with({ GetNumLootItems = fakes.NIL, LootSlot = fakes.NIL }, function(ns, client)
    ns.EditMode.Checklist.toggle("qolfastloot", true)
    client.fire("LOOT_READY", true)
  end)
end)

h.test("switched on then off: LOOT_READY takes nothing", function()
  local state = { items = 3 }
  with(loot(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolfastloot", true)
    ns.EditMode.Checklist.toggle("qolfastloot", false)
    client.fire("LOOT_READY", true)
    h.eq(state.looted, {})
  end)
end)

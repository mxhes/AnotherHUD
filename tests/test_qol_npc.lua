local h = ...
local fakes = dofile("tests/fakes.lua")

-- NPC shortcuts (QoL/Gossip.lua, QoL/Merchant.lua): four switches, off by
-- default, that act on GOSSIP_SHOW / MERCHANT_SHOW.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLNpcRules.lua", "EditMode/Checklist.lua", "QoL/Gossip.lua" }

-- Runs fn(ns, client, g) with a fake client; `g` is the table of fake
-- globals (changed by the test before firing).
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

-- Fake gossip: `state.options`, `state.available`, `state.active`,
-- `state.shift`; selected ids go into `state.selected`.
local function gossip(state)
  state.selected = {}
  return {
    C_GossipInfo = {
      GetOptions = function() return state.options end,
      GetNumAvailableQuests = function() return state.available or 0 end,
      GetNumActiveQuests = function() return state.active or 0 end,
      SelectOption = function(id) state.selected[#state.selected + 1] = id end,
    },
    IsShiftKeyDown = function() return state.shift and true or false end,
  }
end

local function bankOption(ns) return { gossipOptionID = 7, icon = ns.QoLNpcRules.ICONS.bank } end

h.test("bank and taxi switches are defined off by default in group npc", function()
  with(gossip({}), function(ns)
    for _, id in ipairs({ "qolbank", "qoltaxi" }) do
      h.eq(ns.Modules.isEnabled(id), false, id)
      h.eq(ns.Modules.get(id).group, "npc", id)
      h.eq(ns.Modules.get(id).kind, "misc", id)
    end
    h.eq(ns.Modules.get("qolbank").label, "Instant bank")
    h.eq(ns.Modules.get("qoltaxi").label, "Instant flight map")
  end)
end)

h.test("switched on: a banker opens the bank", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { { gossipOptionID = 3, icon = 1 }, bankOption(ns) }
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
    ns.EditMode.Checklist.toggle("qolbank", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 7 })
  end)
end)

h.test("a flight master opens the flight map", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { { gossipOptionID = 9, icon = ns.QoLNpcRules.ICONS.taxi } }
    ns.EditMode.Checklist.toggle("qoltaxi", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 9 })
  end)
end)

h.test("the taxi switch does not open the bank", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { bankOption(ns) }
    ns.EditMode.Checklist.toggle("qoltaxi", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
  end)
end)

h.test("Shift or a quest shows the chat", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { bankOption(ns) }
    ns.EditMode.Checklist.toggle("qolbank", true)
    state.shift = true
    client.fire("GOSSIP_SHOW")
    state.shift, state.available = false, 1
    client.fire("GOSSIP_SHOW")
    state.available, state.active = 0, 1
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
  end)
end)

h.test("switched off: nothing selected", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { bankOption(ns) }
    ns.EditMode.Checklist.toggle("qolbank", true)
    ns.EditMode.Checklist.toggle("qolbank", false)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
  end)
end)

h.test("a switch saved on works after refresh at login", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { bankOption(ns) }
    ns.Modules.setEnabled("qolbank", true)
    ns.QoL.Gossip.refresh()
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 7 })
  end)
end)

local h = ...
local fakes = dofile("tests/fakes.lua")

-- NPC shortcuts (QoL/Gossip.lua, QoL/Merchant.lua): four switches, off by
-- default, that act on GOSSIP_SHOW / MERCHANT_SHOW.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLNpcRules.lua", "EditMode/Checklist.lua", "QoL/Gossip.lua", "QoL/Merchant.lua" }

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
      ForceGossip = function() return state.force and true or false end,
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

-- Fake vendor: `m.cost`, `m.canRepair`, `m.merchantRepairs`, `m.money`,
-- `m.guild = { can, withdraw, bank }`, `m.bags[bag][slot] = info`,
-- `m.prices[itemID]`; calls go into `m.calls` ({ "repair", guild } /
-- { "sell", bag, slot }), chat lines into `m.said`.
local function merchant(m)
  m.calls, m.said, m.bags, m.prices = {}, {}, m.bags or {}, m.prices or {}
  local g = gossip({})
  g.CanMerchantRepair = function() return m.merchantRepairs ~= false end
  g.GetRepairAllCost = function() return m.cost or 0, m.canRepair and true or false end
  g.RepairAllItems = function(guild) m.calls[#m.calls + 1] = { "repair", guild } end
  g.GetMoney = function() return m.money or 0 end
  g.CanGuildBankRepair = function() return m.guild and m.guild.can end
  g.GetGuildBankWithdrawMoney = function() return m.guild and m.guild.withdraw or 0 end
  g.GetGuildBankMoney = function() return m.guild and m.guild.bank or 0 end
  g.GetMoneyString = function(n) return tostring(n) .. "c" end
  g.NUM_BAG_SLOTS = 1
  g.NUM_TOTAL_EQUIPPED_BAG_SLOTS = fakes.NIL
  g.C_Container = {
    GetContainerNumSlots = function(bag) return m.bags[bag] and #m.bags[bag] or 0 end,
    GetContainerItemInfo = function(bag, slot) return m.bags[bag] and m.bags[bag][slot] end,
    UseContainerItem = function(bag, slot) m.calls[#m.calls + 1] = { "sell", bag, slot } end,
  }
  g.C_Item = { GetItemInfo = function(id)
    return nil, nil, nil, nil, nil, nil, nil, nil, nil, nil, m.prices[id]
  end }
  g.print = function(msg) m.said[#m.said + 1] = msg end
  return g
end

local function said(m)
  local out = {}
  for i, line in ipairs(m.said) do out[i] = (line:gsub("^.-: ", "")) end
  return out
end

h.test("junk and repair switches are defined off by default in group npc", function()
  local m = {}
  with(merchant(m), function(ns)
    for _, id in ipairs({ "qoljunk", "qolrepair" }) do
      h.eq(ns.Modules.isEnabled(id), false, id)
      h.eq(ns.Modules.get(id).group, "npc", id)
    end
    h.eq(ns.Modules.get("qoljunk").label, "Sell junk")
    h.eq(ns.Modules.get("qolrepair").label, "Auto repair")
  end)
end)

h.test("repair pays from the guild when allowed", function()
  local m = { cost = 100, canRepair = true, money = 500, guild = { can = true, withdraw = -1, bank = 1000 } }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qolrepair", true)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, { { "repair", true } })
    h.eq(said(m), { "Repaired for 100c (guild money)" })
  end)
end)

h.test("repair falls back to own gold", function()
  local m = { cost = 100, canRepair = true, money = 500, guild = { can = false } }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qolrepair", true)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, { { "repair", nil } })
    h.eq(said(m), { "Repaired for 100c" })
  end)
end)

h.test("not enough gold: no repair, one line", function()
  local m = { cost = 100, canRepair = true, money = 0 }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qolrepair", true)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, {})
    h.eq(said(m), { "Not enough gold to repair" })
  end)
end)

h.test("no repair line when nothing to repair", function()
  local m = { cost = 0, canRepair = false, money = 500 }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qolrepair", true)
    client.fire("MERCHANT_SHOW")
    m.cost, m.canRepair, m.merchantRepairs = 100, true, false
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, {})
    h.eq(m.said, {})
  end)
end)

h.test("sells only junk and says the total", function()
  local m = {
    bags = { [0] = { { quality = 0, itemID = 1, stackCount = 3 }, { quality = 0, itemID = 2, hasNoValue = true } },
      [1] = { { quality = 1, itemID = 3 }, false } },
    prices = { [1] = 5, [2] = 0, [3] = 50 },
  }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qoljunk", true)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, { { "sell", 0, 1 } })
    h.eq(said(m), { "Sold junk for 15c" })
  end)
end)

h.test("no junk: nothing sold, no line", function()
  local m = { bags = { [0] = { { quality = 2, itemID = 3 } } } }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qoljunk", true)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, {})
    h.eq(m.said, {})
  end)
end)

h.test("repair runs before selling", function()
  local m = { cost = 10, canRepair = true, money = 500, bags = { [0] = { { quality = 0, itemID = 1 } } },
    prices = { [1] = 5 } }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qoljunk", true)
    ns.EditMode.Checklist.toggle("qolrepair", true)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, { { "repair", nil }, { "sell", 0, 1 } })
  end)
end)

h.test("vendor switches off: nothing happens", function()
  local m = { cost = 10, canRepair = true, money = 500, bags = { [0] = { { quality = 0, itemID = 1 } } } }
  with(merchant(m), function(ns, client)
    ns.EditMode.Checklist.toggle("qoljunk", true)
    ns.EditMode.Checklist.toggle("qoljunk", false)
    client.fire("MERCHANT_SHOW")
    h.eq(m.calls, {})
  end)
end)

h.test("a missing gossip function: no error, nothing selected", function()
  local state = {}
  local g = gossip(state)
  g.C_GossipInfo.GetNumActiveQuests = nil
  with(g, function(ns, client)
    state.options = { bankOption(ns) }
    ns.EditMode.Checklist.toggle("qolbank", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
  end)
end)

h.test("skip single gossip is defined off by default in group npc", function()
  with(gossip({}), function(ns)
    local spec = ns.Modules.get("qolsingle")
    h.eq({ ns.Modules.isEnabled("qolsingle"), spec.label, spec.group, spec.kind },
      { false, "Skip single gossip", "npc", "misc" })
  end)
end)

h.test("skip single: switched off picks nothing, on picks the one option", function()
  local state = {}
  with(gossip(state), function(ns, client)
    state.options = { { gossipOptionID = 4, icon = 1 } }
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
    ns.EditMode.Checklist.toggle("qolsingle", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4 })
  end)
end)

h.test("skip single: two options, Shift or a quest pick nothing; a locked option is ignored", function()
  local state = {}
  with(gossip(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolsingle", true)
    state.options = { { gossipOptionID = 4 }, { gossipOptionID = 5 } }
    client.fire("GOSSIP_SHOW")
    state.options = { { gossipOptionID = 4 } }
    state.shift = true
    client.fire("GOSSIP_SHOW")
    state.shift, state.available = false, 1
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
    state.available = 0
    state.options = { { gossipOptionID = 4, status = 2 }, { gossipOptionID = 5, status = 0 } }
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 5 })
  end)
end)

h.test("skip single: once per conversation, again after GOSSIP_CLOSED", function()
  local state = {}
  with(gossip(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolsingle", true)
    state.options = { { gossipOptionID = 4 } }
    client.fire("GOSSIP_SHOW")
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4 })
    client.fire("GOSSIP_CLOSED")
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4, 4 })
  end)
end)

h.test("skip single with Instant bank: a banker with one option is selected once", function()
  local state = {}
  with(gossip(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolbank", true)
    ns.EditMode.Checklist.toggle("qolsingle", true)
    state.options = { bankOption(ns) }
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 7 })
  end)
end)

h.test("skip single: leaves the option to Blizzard when it selects it itself or the NPC forces the window", function()
  local state = {}
  with(gossip(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolsingle", true)
    state.options = { { gossipOptionID = 4, selectOptionWhenOnlyOption = true } }
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
    state.options = { { gossipOptionID = 4 } }
    state.force = true
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, {})
    state.force = false
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4 })
  end)
end)

h.test("skip single: GOSSIP_CLOSED while the interaction continues keeps the conversation", function()
  local state = {}
  with(gossip(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolsingle", true)
    state.options = { { gossipOptionID = 4 } }
    client.fire("GOSSIP_SHOW")
    client.fire("GOSSIP_CLOSED", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4 })
    client.fire("GOSSIP_CLOSED", false)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4, 4 })
  end)
end)

h.test("skip single: switched off picks nothing and a new switch-on starts a fresh conversation", function()
  local state = {}
  with(gossip(state), function(ns, client)
    ns.EditMode.Checklist.toggle("qolsingle", true)
    state.options = { { gossipOptionID = 4 } }
    client.fire("GOSSIP_SHOW")
    ns.EditMode.Checklist.toggle("qolsingle", false)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4 })
    ns.EditMode.Checklist.toggle("qolsingle", true)
    client.fire("GOSSIP_SHOW")
    h.eq(state.selected, { 4, 4 })
  end)
end)

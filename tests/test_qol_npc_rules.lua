local h = ...

-- Pure rules of the NPC shortcuts (Core/QoLNpcRules.lua).
local function rules()
  return h.load({ "Core/QoLNpcRules.lua" }).QoLNpcRules
end

local function opts(R)
  return { gossipOptionID = 7, icon = R.ICONS.bank }, { gossipOptionID = 9, icon = R.ICONS.taxi },
    { gossipOptionID = 3, icon = 1 }
end

h.test("pickOption finds the bank among other options", function()
  local R = rules()
  local bank, taxi, inn = opts(R)
  h.eq(R.pickOption({ inn, bank }, "bank", 0, false), 7)
  h.eq(R.pickOption({ taxi }, "taxi", 0, false), 9)
  h.eq(R.pickOption({ taxi }, "bank", 0, false), nil)
end)

h.test("pickOption skips with quests or Shift", function()
  local R = rules()
  local bank = opts(R)
  h.eq(R.pickOption({ bank }, "bank", 1, false), nil)
  h.eq(R.pickOption({ bank }, "bank", 0, true), nil)
end)

h.test("pickOption does nothing for two matches or no options", function()
  local R = rules()
  local bank = opts(R)
  h.eq(R.pickOption({ bank, { gossipOptionID = 8, icon = R.ICONS.bank } }, "bank", 0, false), nil)
  h.eq(R.pickOption(nil, "bank", 0, false), nil)
  h.eq(R.pickOption({ bank }, "wat", 0, false), nil)
end)

h.test("isJunk: grey with a sell value, not locked", function()
  local R = rules()
  h.eq(R.isJunk({ quality = 0 }), true)
  h.eq(R.isJunk({ quality = 1 }), false)
  h.eq(R.isJunk({ quality = 0, hasNoValue = true }), false)
  h.eq(R.isJunk({ quality = 0, isLocked = true }), false)
  h.eq(R.isJunk(nil), false)
end)

h.test("repairPayer: guild money first, then own gold", function()
  local R = rules()
  local g = { can = true, withdraw = -1, bank = 500 }
  h.eq(R.repairPayer(0, 100, g), nil)
  h.eq(R.repairPayer(nil, 100, g), nil)
  h.eq(R.repairPayer(100, 0, g), "guild")
  h.eq(R.repairPayer(100, 200, { can = true, withdraw = 50, bank = 500 }), "own")
  h.eq(R.repairPayer(100, 200, { can = true, withdraw = -1, bank = 50 }), "own")
  h.eq(R.repairPayer(100, 200, { can = false, withdraw = -1, bank = 500 }), "own")
  h.eq(R.repairPayer(100, 50, { can = false }), "poor")
  h.eq(R.repairPayer(100, 50, nil), "poor")
end)

h.test("pickSingle: the one selectable option", function()
  local R = rules()
  h.eq(R.pickSingle({ { gossipOptionID = 4 } }, 0, false, false), 4)
  h.eq(R.pickSingle({ { gossipOptionID = 4, status = 0 } }, 0, false, false), 4)
  h.eq(R.pickSingle({ { gossipOptionID = 4, status = 2 }, { gossipOptionID = 5, status = 0 } }, 0, false, false), 5)
end)

h.test("pickSingle: nothing with no, two or only locked options", function()
  local R = rules()
  h.eq(R.pickSingle({}, 0, false, false), nil)
  h.eq(R.pickSingle(nil, 0, false, false), nil)
  h.eq(R.pickSingle({ { gossipOptionID = 4 }, { gossipOptionID = 5 } }, 0, false, false), nil)
  h.eq(R.pickSingle({ { gossipOptionID = 4, status = 2 } }, 0, false, false), nil)
end)

h.test("pickSingle: nothing with a quest, Shift or after a pick in this conversation", function()
  local R = rules()
  local one = { { gossipOptionID = 4 } }
  h.eq(R.pickSingle(one, 1, false, false), nil)
  h.eq(R.pickSingle(one, 0, true, false), nil)
  h.eq(R.pickSingle(one, 0, false, true), nil)
end)

h.test("pickSingle: an option Blizzard selects itself is left alone", function()
  local R = rules()
  h.eq(R.pickSingle({ { gossipOptionID = 4, selectOptionWhenOnlyOption = true } }, 0, false, false), nil)
  h.eq(R.pickSingle({ { gossipOptionID = 4, selectOptionWhenOnlyOption = false } }, 0, false, false), 4)
end)

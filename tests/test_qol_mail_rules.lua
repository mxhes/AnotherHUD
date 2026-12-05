local h = ...

-- Pure rule of Open all mail (Core/QoLMailRules.lua): the next take.
local function rules()
  return h.load({ "Core/QoLMailRules.lua" }).QoLMailRules
end

h.test("nextTake: a letter's gold before its items", function()
  local R = rules()
  h.eq(R.nextTake({ { money = 50, cod = 0, items = { 3 } } }, 5), { kind = "money", index = 1 })
  h.eq(R.nextTake({ { money = 0, cod = 0, items = { 3, 7 } } }, 5), { kind = "item", index = 1, slot = 3 })
end)

h.test("nextTake: cash-on-delivery and text-only letters are skipped", function()
  local R = rules()
  local letters = { { money = 0, cod = 0, items = {} }, { money = 0, cod = 100, items = { 1 } },
    { money = 20, cod = 0, items = {} } }
  h.eq(R.nextTake(letters, 5), { kind = "money", index = 3 })
end)

h.test("nextTake: full bags stop items, gold is still taken", function()
  local R = rules()
  h.eq(R.nextTake({ { money = 0, cod = 0, items = { 1 } } }, 0), { stop = "bags" })
  h.eq(R.nextTake({ { money = 0, cod = 0, items = { 1 } }, { money = 9, cod = 0, items = {} } }, 0),
    { kind = "money", index = 2 })
end)

h.test("nextTake: nothing left is done", function()
  local R = rules()
  h.eq(R.nextTake({}, 5), { stop = "done" })
  h.eq(R.nextTake(nil, 5), { stop = "done" })
  h.eq(R.nextTake({ { money = 0, cod = 0, items = {} } }, 5), { stop = "done" })
end)

h.test("nextTake: skipped takes are passed over", function()
  local R = rules()
  local letters = { { money = 5, cod = 0, items = { 2, 4 } }, { money = 9, cod = 0, items = {} } }
  h.eq(R.nextTake(letters, 5, { ["money:1"] = true }), { kind = "item", index = 1, slot = 2 })
  h.eq(R.nextTake(letters, 5, { ["money:1"] = true, ["item:1:2"] = true }), { kind = "item", index = 1, slot = 4 })
  h.eq(R.nextTake(letters, 5, { ["money:1"] = true, ["item:1:2"] = true, ["item:1:4"] = true }),
    { kind = "money", index = 2 })
  h.eq(R.key({ kind = "item", index = 1, slot = 4 }), "item:1:4")
  h.eq(R.key({ kind = "money", index = 2 }), "money:2")
end)

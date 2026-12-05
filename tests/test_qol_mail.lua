local h = ...
local fakes = dofile("tests/fakes.lua")

-- Open all mail (QoL/Mail.lua): a switch, off by default, that adds an
-- "Open all" button to the inbox; a click takes all gold and items, one take
-- per pause (the fake C_Timer.After runs at once).

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLMailRules.lua", "EditMode/Checklist.lua", "QoL/Mail.lua" }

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

-- Fake inbox: `m.letters` = { { money, cod, items = { [slot] = name } } };
-- takes land in `m.takes` and empty the money / slot (unless `m.stuck`);
-- `m.free` free bag slots (bag 0); chat lines in `m.said`; `m.onTake` runs
-- after each take.
local function inbox(m)
  m.takes, m.said, m.free = {}, {}, m.free or 10
  local function after(i)
    local l = m.letters[i]
    if m.deleteEmpty and l and (l.money or 0) == 0 and next(l.items or {}) == nil then table.remove(m.letters, i) end
    if m.onTake then m.onTake() end
  end
  return {
    InboxFrame = fakes.frame("InboxFrame"),
    GetInboxNumItems = function() return #m.letters end,
    GetInboxHeaderInfo = function(i)
      local l = m.letters[i]
      local count = 0
      for _ in pairs(l.items or {}) do count = count + 1 end
      return nil, nil, "Sender", "Subject", l.money or 0, l.cod or 0, 30, count
    end,
    GetInboxItem = function(i, a) return m.letters[i].items and m.letters[i].items[a] end,
    TakeInboxMoney = function(i)
      m.takes[#m.takes + 1] = "money:" .. i
      if not m.stuck then m.letters[i].money = 0 end
      after(i)
    end,
    TakeInboxItem = function(i, a)
      m.takes[#m.takes + 1] = "item:" .. i .. ":" .. a
      if not m.stuck and not (m.unlootable and m.unlootable[m.letters[i].items[a]]) then
        m.letters[i].items[a] = nil; m.free = m.free - 1
      end
      after(i)
    end,
    C_Container = { GetContainerNumFreeSlots = function(bag)
      if bag == 5 then return m.reagentFree or 0 end
      return bag == 0 and m.free or 0
    end },
    NUM_BAG_SLOTS = 4,
    NUM_TOTAL_EQUIPPED_BAG_SLOTS = 5,
    ATTACHMENTS_MAX_RECEIVE = 16,
    GetMoneyString = function(n) return n .. "c" end,
    print = function(msg) m.said[#m.said + 1] = (msg:gsub("^.-: ", "")) end,
  }
end

local function button() return rawget(_G, "AnotherHUDOpenAllMail") end

local function opened(ns, client)
  ns.EditMode.Checklist.toggle("qolmail", true)
  client.fire("MAIL_SHOW")
  return button()
end

h.test("open all mail is defined off by default in group mail", function()
  with(inbox({ letters = {} }), function(ns)
    local spec = ns.Modules.get("qolmail")
    h.eq({ ns.Modules.isEnabled("qolmail"), spec.label, spec.group, spec.kind }, { false, "Open all mail", "mail", "misc" })
  end)
end)

h.test("switched off: the mailbox gets no button", function()
  with(inbox({ letters = {} }), function(_, client)
    client.fire("MAIL_SHOW")
    h.eq(button(), nil)
  end)
end)

h.test("switched on: the inbox shows an Open all button", function()
  with(inbox({ letters = {} }), function(ns, client)
    local b = opened(ns, client)
    h.eq({ b:GetText(), b:IsShown(), b:GetParent() == rawget(_G, "InboxFrame") }, { "Open all", true, true })
  end)
end)

h.test("a click empties the letters, gold first, and says the total", function()
  local m = { letters = { { money = 50, items = { [2] = "Ore" } }, { money = 0, items = { [1] = "Cloth", [3] = "Gem" } } } }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.takes, { "money:1", "item:1:2", "item:2:1", "item:2:3" })
    h.eq(m.said, { "Mail: took 50c and 3 items" })
    h.eq(button():GetText(), "Open all")
  end)
end)

h.test("cash-on-delivery letters are not touched", function()
  local m = { letters = { { money = 0, cod = 100, items = { [1] = "Ore" } }, { money = 5, items = {} } } }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.takes, { "money:2" })
  end)
end)

h.test("full bags stop the run with the bags line", function()
  local m = { free = 1, letters = { { money = 0, items = { [1] = "Ore", [2] = "Gem" } } } }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.takes, { "item:1:1" })
    h.eq(m.said, { "Mail: took 0c and 1 items – bags full" })
  end)
end)

h.test("nothing to take says so", function()
  local m = { letters = {} }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.said, { "Mail: nothing to take" })
  end)
end)

h.test("closing the mailbox mid-run stops it", function()
  local m = { letters = { { money = 5, items = {} }, { money = 7, items = {} } } }
  with(inbox(m), function(ns, client)
    m.onTake = function() client.fire("MAIL_CLOSED") end
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.takes, { "money:1" })
  end)
end)

h.test("a take that changes nothing is given up after a few tries", function()
  local m = { stuck = true, letters = { { money = 5, items = {} } } }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(#m.takes, 10)
    h.eq(m.said, { "Mail: nothing to take – some could not be taken" })
  end)
end)

h.test("letters that delete themselves when emptied do not stop the run", function()
  local m = { deleteEmpty = true, letters = {} }
  for i = 1, 15 do m.letters[i] = { money = 1, items = {} } end
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(#m.takes, 15)
    h.eq(m.said, { "Mail: took 15c and 0 items" })
  end)
end)

h.test("an item that cannot be looted is passed over, the next letter emptied", function()
  local m = { unlootable = { Unique = true }, letters = { { money = 0, items = { [1] = "Unique" } },
    { money = 7, items = {} } } }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.takes[#m.takes], "money:2")
    h.eq(m.said, { "Mail: took 7c and 0 items – some could not be taken" })
  end)
end)

h.test("free slots in the reagent bag do not count", function()
  local m = { free = 0, reagentFree = 5, letters = { { money = 0, items = { [1] = "Ore" } } } }
  with(inbox(m), function(ns, client)
    opened(ns, client):GetScript("OnClick")()
    h.eq(m.takes, {})
  end)
end)

h.test("Stop then a quick Start runs one chain only", function()
  local m = { letters = { { money = 1, items = {} }, { money = 2, items = {} }, { money = 3, items = {} } } }
  local g = inbox(m)
  local queue = {}
  g.C_Timer = { After = function(_, f) queue[#queue + 1] = f end }
  with(g, function(ns, client)
    local click = opened(ns, client):GetScript("OnClick")
    click() -- start: money:1, timer A queued
    click() -- stop
    click() -- start again: money:2, timer B queued
    h.eq(m.takes, { "money:1", "money:2" })
    queue[1]() -- the old timer A: must do nothing
    h.eq(m.takes, { "money:1", "money:2" })
    queue[2]() -- timer B goes on
    h.eq(m.takes, { "money:1", "money:2", "money:3" })
  end)
end)

h.test("switched off: the button hides", function()
  with(inbox({ letters = {} }), function(ns, client)
    local b = opened(ns, client)
    ns.EditMode.Checklist.toggle("qolmail", false)
    h.eq(b:IsShown(), false)
  end)
end)

h.test("missing inbox calls: no error", function()
  local g = inbox({ letters = {} })
  g.GetInboxNumItems = fakes.NIL
  with(g, function(ns, client)
    opened(ns, client):GetScript("OnClick")()
  end)
end)

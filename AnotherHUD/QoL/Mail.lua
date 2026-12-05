local ADDON, ns = ...

-- Open all mail (`qolmail`, group "mail", off by default): an "Open all"
-- button on the inbox (the game's own panel button, created on the first
-- MAIL_SHOW with the switch on, shown only while it is on). A click starts a
-- run: read the inbox, take what Core/QoLMailRules.lua nextTake says (a
-- letter's gold, then its items; cash-on-delivery letters skipped), wait
-- Mail.DELAY, read again; until done, bags full, Stop, MAIL_CLOSED or the
-- switch going off. The same take 10 times in a row (the mailbox does not
-- answer) ends the run. The chat line counts what left the inbox (gold and
-- items before minus after). No client calls at load.
-- UNVERIFIED (check in client): MAIL_SHOW / MAIL_CLOSED, InboxFrame,
-- GetInboxNumItems, GetInboxHeaderInfo (5th money, 6th COD, 8th item count),
-- GetInboxItem, TakeInboxMoney, TakeInboxItem, ATTACHMENTS_MAX_RECEIVE,
-- C_Container.GetContainerNumFreeSlots, and that 0.3 s between takes is
-- enough on Forever.
ns.QoL = ns.QoL or {}
local Mail = {}
local L = ns.L

local ID = "qolmail"
local MAX_REPEATS = 10
Mail.DELAY = 0.3

local frame, button
local run -- { start = totals, last = key, repeats = n } while running

local function fn(name)
  local f = rawget(_G, name)
  return type(f) == "function" and f or nil
end

local function money(n)
  local fmt = fn("GetMoneyString")
  if fmt then return fmt(n) end
  return tostring(n)
end

-- The inbox as QoLMailRules takes it, and its totals (gold and items of
-- letters without cash on delivery).
local function readInbox()
  local num, header, item = fn("GetInboxNumItems"), fn("GetInboxHeaderInfo"), fn("GetInboxItem")
  local letters, totals = {}, { money = 0, items = 0 }
  if not (num and header and item) then return letters, totals end
  local slots = rawget(_G, "ATTACHMENTS_MAX_RECEIVE") or 16
  for i = 1, num() or 0 do
    local _, _, _, _, gold, cod, _, count = header(i)
    local letter = { money = gold or 0, cod = cod or 0, items = {} }
    if (count or 0) > 0 then
      for a = 1, slots do
        if item(i, a) then letter.items[#letter.items + 1] = a end
      end
    end
    if letter.cod == 0 then
      totals.money = totals.money + letter.money
      totals.items = totals.items + #letter.items
    end
    letters[#letters + 1] = letter
  end
  return letters, totals
end

local function freeSlots()
  local api = rawget(_G, "C_Container")
  if type(api) ~= "table" or type(api.GetContainerNumFreeSlots) ~= "function" then return 0 end
  local last = rawget(_G, "NUM_TOTAL_EQUIPPED_BAG_SLOTS") or rawget(_G, "NUM_BAG_SLOTS") or 4
  local free = 0
  for bag = 0, last do free = free + (api.GetContainerNumFreeSlots(bag) or 0) end
  return free
end

local function label()
  if button then button:SetText(run and L["Stop"] or L["Open all"]) end
end

-- Ends the run; `why` ("done" / "bags" / "busy") says the chat line, nil
-- stops silently (closed, switch off, Stop click).
local function finish(why)
  local r = run
  run = nil
  label()
  if not (r and why) then return end
  if why == "busy" then
    ns.Util.say(L["Mail: stopped, the mailbox did not answer"])
    return
  end
  local _, now = readInbox()
  local gold, items = r.start.money - now.money, r.start.items - now.items
  if gold <= 0 and items <= 0 then
    ns.Util.say(L["Mail: nothing to take"])
    return
  end
  local line = string.format(L["Mail: took %s and %d items"], money(math.max(gold, 0)), math.max(items, 0))
  if why == "bags" then line = line .. L[" – bags full"] end
  ns.Util.say(line)
end

local function step()
  if not run then return end
  local letters = readInbox()
  local take = ns.QoLMailRules.nextTake(letters, freeSlots())
  if take.stop then return finish(take.stop) end
  local key = take.kind .. ":" .. take.index .. ":" .. tostring(take.slot)
  if key == run.last then run.repeats = run.repeats + 1 else run.last, run.repeats = key, 1 end
  if run.repeats > MAX_REPEATS then return finish("busy") end
  if take.kind == "money" then
    local f = fn("TakeInboxMoney")
    if not f then return finish(nil) end
    f(take.index)
  else
    local f = fn("TakeInboxItem")
    if not f then return finish(nil) end
    f(take.index, take.slot)
  end
  if not run then return end
  local timer = rawget(_G, "C_Timer")
  if type(timer) == "table" and type(timer.After) == "function" then
    timer.After(Mail.DELAY, step)
  else
    finish(nil)
  end
end

function Mail.start()
  if run then return end
  local _, totals = readInbox()
  run = { start = totals, repeats = 0 }
  label()
  step()
end

function Mail.stop() finish(nil) end

local function makeButton()
  local inboxFrame = rawget(_G, "InboxFrame")
  if button or not inboxFrame then return end
  button = CreateFrame("Button", "AnotherHUDOpenAllMail", inboxFrame, "UIPanelButtonTemplate")
  button:SetSize(90, 22)
  button:SetPoint("BOTTOMLEFT", inboxFrame, "BOTTOMLEFT", 16, 8)
  button:SetScript("OnClick", function()
    if run then Mail.stop() else Mail.start() end
  end)
  label()
end

function Mail.onEvent(event)
  if event == "MAIL_SHOW" then
    makeButton()
    if button then button:Show() end
  elseif event == "MAIL_CLOSED" then
    Mail.stop()
  end
end

-- Listens to the mail events and shows the button while the switch is on
-- (Core.init and the switch).
function Mail.refresh()
  local on = ns.Modules.isEnabled(ID)
  if on and not frame then
    frame = CreateFrame("Frame")
    frame:SetScript("OnEvent", function(_, event) Mail.onEvent(event) end)
  end
  if frame then
    for _, e in ipairs({ "MAIL_SHOW", "MAIL_CLOSED" }) do
      if on then frame:RegisterEvent(e) else frame:UnregisterEvent(e) end
    end
  end
  if not on then
    Mail.stop()
    if button then button:Hide() end
  end
end

ns.Modules.define({
  id = ID, label = "Open all mail", tooltip = "Adds an Open all button to the mailbox that takes all gold and items.",
  kind = "misc", group = "mail", defaultEnabled = false,
  onToggle = function() Mail.refresh() end,
})

ns.QoL.Mail = Mail

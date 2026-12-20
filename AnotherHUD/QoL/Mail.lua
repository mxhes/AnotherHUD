local ADDON, ns = ...

-- Open all mail (`qolmail`, group "mail", off by default): an "Open all"
-- button on the inbox (the game's own panel button, created on the first
-- MAIL_SHOW with the switch on, shown only while it is on). A click starts a
-- run: read the inbox, take what Core/QoLMailRules.lua nextTake says (a
-- letter's gold, then its items; cash-on-delivery letters skipped), wait
-- Mail.DELAY, read again; until done, bags full, Stop, MAIL_CLOSED or the
-- switch going off. A take repeated 10 times with the inbox unchanged (an
-- item the game will not give, a busy mailbox) is skipped for the rest of
-- the run, and the chat line says some could not be taken. Each run is its
-- own table: a pending timer of a stopped run does nothing. The chat line
-- counts what left the inbox (gold and items before minus after). No client
-- calls at load.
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

-- Free slots of the backpack and the equipped bags (not the reagent bag:
-- mail items rarely fit there).
local function freeSlots()
  local api = rawget(_G, "C_Container")
  if type(api) ~= "table" or type(api.GetContainerNumFreeSlots) ~= "function" then return 0 end
  local last = rawget(_G, "NUM_BAG_SLOTS") or 4
  local free = 0
  for bag = 0, last do free = free + (api.GetContainerNumFreeSlots(bag) or 0) end
  return free
end

local function label()
  if button then button:SetText(run and L["Stop"] or L["Open all"]) end
end

-- Ends the run `r` (if it is still the current one); `why` ("done" /
-- "bags") says the chat line, nil stops silently (closed, switch off, Stop
-- click).
local function finish(r, why)
  if not r or r ~= run then return end
  run = nil
  label()
  if not why then return end
  local _, now = readInbox()
  local gold, items = r.start.money - now.money, r.start.items - now.items
  local line
  if gold <= 0 and items <= 0 then
    line = L["Mail: nothing to take"]
  else
    line = string.format(L["Mail: took %s and %d items"], money(math.max(gold, 0)), math.max(items, 0))
  end
  if why == "bags" then line = line .. L[" – bags full"] end
  if r.skipped then line = line .. L[" – some could not be taken"] end
  ns.Util.say(line)
end

-- One take of run `r`; a timer from an older run finds `r ~= run` and does
-- nothing. A take repeated with the inbox unchanged (letter count, gold,
-- items) MAX_REPEATS times is one the game will not do: it is skipped for
-- the rest of the run (QoLMailRules skip set).
local function step(r)
  if not r or r ~= run then return end
  local letters, totals = readInbox()
  local take = ns.QoLMailRules.nextTake(letters, freeSlots(), r.skip)
  if take.stop then return finish(r, take.stop) end
  local key = ns.QoLMailRules.key(take)
  local state = #letters .. ":" .. totals.money .. ":" .. totals.items
  if key == r.last and state == r.state then r.repeats = r.repeats + 1 else r.repeats = 1 end
  r.last, r.state = key, state
  if r.repeats > MAX_REPEATS then
    r.skip[key], r.skipped, r.last = true, true, nil
    return step(r)
  end
  local f = fn(take.kind == "money" and "TakeInboxMoney" or "TakeInboxItem")
  if not f then return finish(r, nil) end
  f(take.index, take.slot)
  if r ~= run then return end
  local timer = rawget(_G, "C_Timer")
  if type(timer) == "table" and type(timer.After) == "function" then
    timer.After(Mail.DELAY, function() step(r) end)
  else
    finish(r, nil)
  end
end

function Mail.start()
  if run then return end
  local _, totals = readInbox()
  run = { start = totals, repeats = 0, skip = {} }
  label()
  step(run)
end

function Mail.stop() finish(run, nil) end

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
    return
  end
  -- switched on with the mailbox open: the button shows at once
  local inbox = rawget(_G, "InboxFrame")
  if inbox and type(inbox.IsVisible) == "function" and inbox:IsVisible() then Mail.onEvent("MAIL_SHOW") end
end

ns.Modules.define({
  id = ID, label = "Open all mail", tooltip = "Adds an Open all button to the mailbox that takes all gold and items.",
  kind = "misc", group = "mail", defaultEnabled = false,
  onToggle = function() Mail.refresh() end,
})

ns.QoL.Mail = Mail

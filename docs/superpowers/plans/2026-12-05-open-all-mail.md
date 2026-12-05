# Open all mail Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An "Open all mail" switch (off by default) in a "Mail" fold-out; with it on, an "Open all" button on the inbox takes all gold and items, one take per short pause, until done or bags are full.

**Architecture:** A pure rule in `Core/QoLMailRules.lua` picks the next take from a list of letters; `QoL/Mail.lua` reads the inbox into that list, owns the button and the run (one take, then `C_Timer.After(DELAY)`, then read again). `UI/Settings.lua` adds a `groupSection` for group `"mail"`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-open-all-mail-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` (missing call = do nothing).
- Off by default; label "Open all mail" plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- The game's own button template (`UIPanelButtonTemplate`); no new art.
- Cash-on-delivery letters are never touched.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.

## Review Focus

- Bags full mid-run: the run stops with "Bags full" and does not loop.
- A cash-on-delivery letter between two normal ones: skipped, the next one emptied.
- Mailbox closed or switch turned off mid-run: no further take is made when the pending timer fires.
- A take that does not change the inbox (server slow / refused): the run does not spin forever (a cap on takes per run without progress).
- Switch off: no button shown, no events.

---

### Task 1: Mail rule

**Files:**
- Create: `AnotherHUD/Core/QoLMailRules.lua` (toc after `Core/QoLQuestRules.lua`)
- Test: `tests/test_qol_mail_rules.lua`

**Interfaces:**
- Produces: `QoLMailRules.nextTake(letters, freeSlots) -> { kind = "money", index = i } | { kind = "item", index = i, slot = a } | { stop = "done" | "bags" }`; `letters` = `{ { money = n, cod = n, items = { a1, a2, ... } } }` in inbox order.

- [ ] **Step 1: Write the failing tests:** money before items of the same letter; first item slot next; a cod > 0 letter skipped (the next letter's money taken); items with `freeSlots == 0` -> `{ stop = "bags" }`, but money still taken with 0 free slots; empty list / nil -> `{ stop = "done" }`; text-only letters (money 0, no items) skipped.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (file missing).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat: open all mail rule`.

### Task 2: Open all mail module

**Files:**
- Create: `AnotherHUD/QoL/Mail.lua` (toc after `QoL/Quests.lua`)
- Modify: `AnotherHUD/Core/Core.lua` (refresh), `AnotherHUD/EditMode/Checklist.lua` (leave out group `"mail"`), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_mail.lua`, `tests/test_checklist.lua`

**Interfaces:**
- Consumes: `QoLMailRules.nextTake`.
- Produces: module `qolmail` (label "Open all mail", tooltip "Adds an Open all button to the mailbox that takes all gold and items.", `kind = "misc"`, `group = "mail"`, `defaultEnabled = false`); `ns.QoL.Mail.refresh()`, `Mail.start()`, `Mail.stop()`, `Mail.DELAY` (0.3 s).

Client reads: `GetInboxNumItems()`, `GetInboxHeaderInfo(i)` (5th money, 6th CODAmount, 8th itemCount), `GetInboxItem(i, a)` (a non-nil name means an item; `ATTACHMENTS_MAX_RECEIVE` or 16 slots), `TakeInboxMoney(i)`, `TakeInboxItem(i, a)`, `C_Container.GetContainerNumFreeSlots(bag)` for bags 0 to `NUM_BAG_SLOTS` / `NUM_TOTAL_EQUIPPED_BAG_SLOTS`, `C_Timer.After`, `GetMoneyString`. Events `MAIL_SHOW` (create / show the button), `MAIL_CLOSED` (stop).

Run: `start` resets totals and takes one step; a step reads the inbox, asks `nextTake`, takes it (adding money / one item to the totals), then `C_Timer.After(DELAY, step)` if still running; a stop result ends the run and says `"Mail: took %s and %d items"` (plus `" – bags full"` for bags) when anything was taken, `"Mail: nothing to take"` otherwise. A step after `stop` (closed, switch off, Stop click) does nothing. Without progress for 10 steps in a row (same take again) the run stops.

Button: `CreateFrame("Button", "AnotherHUDOpenAllMail", InboxFrame, "UIPanelButtonTemplate")`, BOTTOMLEFT of `InboxFrame`, text "Open all" / "Stop" while running; OnClick toggles start / stop; shown only while the switch is on.

- [ ] **Step 1: Write the failing tests** (fake inbox with letters whose money / items the fake Take calls remove; fake `C_Timer.After` from `fakes.client` runs at once): defaults off, group, label; switched on, `MAIL_SHOW` creates the button with "Open all"; a click empties two letters (money then items), chat line with the total; cod letter untouched; full bags stop with the bags line; `MAIL_CLOSED` mid-run stops (a fake Take that closes the mailbox: later letters untouched); a Take that removes nothing stops after the cap; switch off hides the button; missing `GetInboxNumItems` no error; checklist leaves out group mail.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement**, with the `UNVERIFIED (check in client)` header naming the calls, events, `InboxFrame` and the pause. German: "Open all mail" = "Alle Post öffnen", "Open all" = "Alles nehmen", "Stop" = "Stopp", the chat lines.
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: open all mail`.

### Task 3: Mail fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Locales/deDE.lua` ("Mail" = "Post"); Test `tests/test_settings.lua`.

- [ ] **Step 1: Write the failing tests:** add `qolmail` to `npcNs`; page order `{ NPC shortcuts, Looting, Quests, Mail, Windows }` (section, fallback and register header tests; fold-out count 5); `pageOf("qolmail") == "qol"`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement:** `groupSection(..., "mail", "Mail")` after Quests; `pageOf` sorts group `"mail"` into "qol".
- [ ] **Step 4: Run** tests and luacheck — Expected: pass.
- [ ] **Step 5: Commit** `feat: Mail section on the Quality of life page`.

### Task 4: Docs

`README.md` (Open all mail section), `docs/DEVELOPMENT.md` (two layout rows, page text, a paragraph), `docs/CHECKLIST.md` (client checks incl. the pause), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: open all mail`.

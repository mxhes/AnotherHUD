# Quick quests Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two Quality of life switches, "Accept quests" and "Hand in quests" (off by default), in a "Quests" fold-out, that skip the quest windows at NPCs.

**Architecture:** Pure rules in `Core/QoLQuestRules.lua` pick the next quest and the reward; `QoL/Quests.lua` holds both modules and one event frame (like `QoL/Loot.lua`); `UI/Settings.lua` adds a `groupSection` for group `"quests"`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-quick-quests-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` (missing call = do nothing).
- Off by default; labels at most 24 characters plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.
- Never pick a reward when there are two or more; never complete a quest that asks for gold; Shift held does nothing.

## Review Focus

- Shift held at any step: nothing selected, accepted, completed or taken.
- Hand in off, accept on: finished quests are not selected; an unfinished active quest is never selected.
- A trivial quest at an NPC with accept on: skipped (and the NPC's other non-trivial quest picked).
- `QUEST_GREETING` NPCs (older list API by index) work as `GOSSIP_SHOW` ones.
- Both switches off: no event registered; firing events does nothing.

---

### Task 1: Quest rules

**Files:**
- Create: `AnotherHUD/Core/QoLQuestRules.lua` (toc after `Core/QoLLootRules.lua`)
- Test: `tests/test_qol_quest_rules.lua`

**Interfaces:**
- Produces:
  - `QoLQuestRules.pick(active, available, opts) -> { kind = "active"|"available", id = <questID or index> } | nil`; `active` = `{ { id, isComplete } }`, `available` = `{ { id, isTrivial } }`, `opts` = `{ accept = bool, turnin = bool, shift = bool }`. Order: first complete active (turnin), then first non-trivial available (accept); nil with Shift.
  - `QoLQuestRules.reward(numChoices) -> 0 | 1 | nil` (0 for 0 / nil, 1 for 1, nil for 2+).
  - `QoLQuestRules.canComplete(completable, money) -> bool` (completable and `(money or 0) == 0`).

- [ ] **Step 1: Write the failing tests:** pick returns the complete active one before an available one; skips incomplete active; with turnin off ignores complete active and picks available; skips trivial, picks the next; nil with shift; nil with both opts off; nil on empty / nil lists. `reward(nil)==0, reward(0)==0, reward(1)==1, reward(3)==nil`. `canComplete(true,0)==true, (true,nil)==true, (true,50)==false, (false,0)==false`.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (file missing).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat: quick quest rules`.

### Task 2: Quick quests modules

**Files:**
- Create: `AnotherHUD/QoL/Quests.lua` (toc after `QoL/Loot.lua`)
- Modify: `AnotherHUD/Core/Core.lua` (refresh), `AnotherHUD/EditMode/Checklist.lua` (leave out group `"quests"`), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_quests.lua`, `tests/test_checklist.lua`

**Interfaces:**
- Consumes: Task 1 rules.
- Produces: modules `qolaccept` (label "Accept quests", tooltip "Accepts quests from NPCs, grey ones not. Hold Shift to read them.") and `qolturnin` (label "Hand in quests", tooltip "Hands in finished quests; with several rewards you choose. Hold Shift to skip."), both `kind = "misc"`, `group = "quests"`, `defaultEnabled = false`; `ns.QoL.Quests.refresh()`.

Events (one frame, registered only while either switch is on):
- `GOSSIP_SHOW`: lists from `C_GossipInfo.GetActiveQuests()` (`questID`, `isComplete`) and `GetAvailableQuests()` (`questID`, `isTrivial`); `SelectActiveQuest(id)` / `SelectAvailableQuest(id)`.
- `QUEST_GREETING`: lists by index from `GetNumActiveQuests` + `GetActiveTitle(i)` (2nd return isComplete) and `GetNumAvailableQuests` + `GetAvailableQuestInfo(i)` (1st return isTrivial); global `SelectActiveQuest(i)` / `SelectAvailableQuest(i)`.
- `QUEST_DETAIL`: accept on, no Shift -> `AcceptQuest()`.
- `QUEST_PROGRESS`: turnin on, no Shift, `canComplete(IsQuestCompletable(), GetQuestMoneyToGet())` -> `CompleteQuest()`.
- `QUEST_COMPLETE`: turnin on, no Shift, `reward(GetNumQuestChoices())` non-nil -> `GetQuestReward(i)`.

- [ ] **Step 1: Write the failing tests** (fakes for every call above recording calls; harness as `tests/test_qol_loot.lua`): defaults off, group, labels; off: no event does anything; GOSSIP_SHOW with accept on selects the non-trivial available quest; with turnin on selects the complete active one; QUEST_GREETING path selects by index; QUEST_DETAIL accepts only with accept on; QUEST_PROGRESS completes only when completable and no money; QUEST_COMPLETE takes 1 with one choice, 0 with none, nothing with two; Shift blocks each event; missing `C_GossipInfo` no error; checklist leaves out group quests.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement**; `UNVERIFIED (check in client)` header comment naming the events and calls. German: "Accept quests" = "Quests annehmen", "Hand in quests" = "Quests abgeben", tooltips translated.
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: quick quests`.

### Task 3: Quests fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Locales/deDE.lua` ("Quests" = "Quests"); Test `tests/test_settings.lua`.

- [ ] **Step 1: Write the failing tests:** add `qolaccept` to `npcNs`; page order `{ NPC shortcuts, Looting, Quests, Windows }` (section, fallback header and register header tests; fold-out count 4); `pageOf("qolaccept") == "qol"`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement:** `groupSection(..., "quests", "Quests")` after Looting; `pageOf` sorts group `"quests"` into "qol".
- [ ] **Step 4: Run** tests and luacheck — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: Quests section on the Quality of life page`.

### Task 4: Docs

`README.md` (Quick quests section), `docs/DEVELOPMENT.md` (two layout rows, page text, a Quick quests paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (Quick quests line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: quick quests`.

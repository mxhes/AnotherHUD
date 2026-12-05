# Quieter error text Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One Quality of life switch, "Quieter error text" (off by default), in an "Errors" fold-out; known spam error lines are not shown on screen.

**Architecture:** Pure rule in `Core/QoLErrorRules.lua`; `QoL/Errors.lua` takes `UI_ERROR_MESSAGE` over from `UIErrorsFrame` while on and forwards what is not spam; `UI/Settings.lua` adds a `groupSection` for group `"errors"`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-quieter-errors-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` (missing call or frame = do nothing, no error).
- Off by default; label at most 24 characters in en and de plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Only the red on-screen text; chat and sounds untouched; messages not on the list always show.
- No Blizzard function replaced, no Blizzard table written.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.

## Review Focus

- Switch off: Blizzard's `UI_ERROR_MESSAGE` stays registered, nothing is forwarded twice.
- Switch on then off: Blizzard's event is registered again (no lost errors).
- A message not on the list is forwarded; a nil / non-string message is not (no error).
- Spam list built with some globals missing: no error, the others still match.
- `UIErrorsFrame` missing: no error.

---

### Task 1: Error rule

**Files:** Create `AnotherHUD/Core/QoLErrorRules.lua` (toc after `Core/QoLRequestRules.lua` or `Core/QoLQuestRules.lua` if absent); Test `tests/test_qol_error_rules.lua`.

**Interfaces:** Produces `QoLErrorRules.NAMES` (list of global names), `QoLErrorRules.spamList(globals) -> { [text] = true }` (`globals` a table name -> value; non-string values skipped), `QoLErrorRules.isSpam(message, list) -> boolean` (false for non-string).

- [ ] **Step 1: Write the failing tests:** `spamList` keeps only string globals named in `NAMES`; missing names skipped; `isSpam("Not enough rage", list)` true, `isSpam("Inventory is full", list)` false, `isSpam(nil, list)` false, non-table list false.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (file missing).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat: error spam rule`.

### Task 2: Errors module

**Files:** Create `AnotherHUD/QoL/Errors.lua` (toc after `QoL/Quests.lua`); Modify `AnotherHUD/Core/Core.lua` (refresh), `AnotherHUD/EditMode/Checklist.lua` (leave out group `"errors"`), `AnotherHUD/Locales/deDE.lua`; Test `tests/test_qol_errors.lua`, `tests/test_checklist.lua`.

**Interfaces:** Consumes `QoLErrorRules`. Produces module `qolerrors` (label "Quieter error text", `kind = "misc"`, `group = "errors"`, `defaultEnabled = false`), `ns.QoL.Errors.refresh()`, `Errors.onEvent(event, errorType, message)`.

- [ ] **Step 1: Write the failing tests** (fakes: `UIErrorsFrame` as plain table with `RegisterEvent`, `UnregisterEvent`, `AddMessage` recorders): defined off, group, label; switch on unregisters Blizzard's event and registers ours; switch off registers Blizzard's again and unregisters ours; spam message not forwarded; other message forwarded with `AddMessage(message, 1, 0.1, 0.1)`; nil message ignored; missing `UIErrorsFrame`: no error; checklist leaves out group errors.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** with the `UNVERIFIED (check in client)` header; German label "Weniger Fehlertext" (18).
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: quieter error text`.

### Task 3: Errors fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`; Test `tests/test_settings.lua`.

- [ ] **Step 1: Write the failing tests:** page order `{ NPC shortcuts, Looting, Quests, Errors, Windows }` (section, fallback, register header tests; fold-out count 5); `pageOf("qolerrors") == "qol"`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement:** `groupSection(..., "errors", "Errors")` after Quests; `pageOf` sorts group `"errors"` into "qol"; German "Errors" = "Fehler".
- [ ] **Step 4: Run** tests and luacheck — Expected: pass.
- [ ] **Step 5: Commit** `feat: Errors section on the Quality of life page`.

### Task 4: Docs

`README.md` section, `docs/DEVELOPMENT.md` (two layout rows, page text, a paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: quieter error text`.

# Accept summons Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One Quality of life switch, "Accept summons" (off by default), that accepts a group member's summon 5 seconds after it arrives, not in combat.

**Architecture:** Pure rule in `Core/QoLSummonRules.lua`; `QoL/Summons.lua` listens to `CONFIRM_SUMMON` / `CONFIRM_SUMMON_CANCELLED` while on and accepts through one timer per summon; the switch sits in the existing "Requests" fold-out.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-accept-summons-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` (missing call = do nothing, no error).
- Off by default; label at most 24 characters in en and de plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Delay is 5 seconds. Only summons from the player's party or raid; never in combat; a cancelled or stale summon is never accepted.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.

## Review Focus

- A summon from a stranger: not accepted, no chat line.
- In combat when the 5 seconds end: not accepted, popup left.
- `CONFIRM_SUMMON_CANCELLED` before the timer: nothing accepted.
- Two summons in a row: only the latest timer accepts (run counter).
- Switch turned off during the delay: nothing accepted.
- `C_SummonInfo` or `C_Timer` missing: no error.

---

### Task 1: Summon rule

**Files:** Create `AnotherHUD/Core/QoLSummonRules.lua` (toc after `Core/QoLRequestRules.lua`); Test `tests/test_qol_summon_rules.lua`.

**Interfaces:** Produces `QoLSummonRules.DELAY = 5`, `QoLSummonRules.shouldAccept(summoner, inGroup, inCombat, timeLeft) -> boolean`.

- [ ] **Step 1: Write the failing tests:** `("Gina", true, false, 30) == true`; `("Gina", true, false, nil) == true`; not in group false; in combat false; `timeLeft == 0` false; negative false; nil / empty / non-string summoner false; `DELAY == 5`.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: pass.
- [ ] **Step 5: Commit** `feat: summon rule`.

### Task 2: Summons module

**Files:** Create `AnotherHUD/QoL/Summons.lua` (toc after `QoL/Requests.lua`); Modify `AnotherHUD/Core/Core.lua` (refresh), `AnotherHUD/Locales/deDE.lua`; Test `tests/test_qol_summons.lua`.

**Interfaces:** Consumes `QoLSummonRules`. Produces module `qolsummon` (label "Accept summons", `kind = "misc"`, `group = "requests"`, `defaultEnabled = false`), `ns.QoL.Summons.refresh()`, `Summons.onEvent(event)`.

- [ ] **Step 1: Write the failing tests** (fakes: `C_SummonInfo` with the three calls, `C_Timer.After` capturing the callback, `UnitInParty`, `UnitInRaid`, `InCombatLockdown`, `StaticPopup_Hide`, `print` capture): defined off, group, label; off: nothing; stranger: no timer, no line; group member: one timer of 5 s and the "in 5 seconds" line, firing it calls `ConfirmSummon` and says "Accepted"; combat at fire: nothing; cancelled event before fire: nothing; two summons: first timer does nothing, second accepts; switched off during delay: nothing; missing `C_Timer` / `C_SummonInfo`: no error.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** with the `UNVERIFIED (check in client)` header; German "Accept summons" = "Beschwörungen annehmen" (22).
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: accept summons`.

### Task 3: Docs

`README.md` section, `docs/DEVELOPMENT.md` (two layout rows, a paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line removed), `CLAUDE.md` status. The fold-out itself needs no change (group `requests` exists).

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: accept summons`.

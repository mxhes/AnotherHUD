# Clean screenshots Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A switch that hides the UI while a screenshot is taken and shows it again afterwards.

**Architecture:** Pure decision in `Core/QoLShotRules.lua`; client events and `UIParent` show / hide in `QoL/Screenshot.lua`; a "Screenshots" fold-out in `UI/Settings.lua`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-clean-screenshots-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` and called in a pcall; a missing call or event does nothing.
- Off by default (`defaultEnabled = false`); label at most 24 characters plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Never shows `UIParent` unless we hid it; never hides in combat.
- New files in the `.toc` (rules after `Core/QoLCameraRules.lua`, module after `QoL/Camera.lua`) and the layout table in `docs/DEVELOPMENT.md`.
- Unconfirmed client facts get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.

## Review Focus

- UI already hidden (Alt+Z) when the shot starts: not touched, not shown afterwards.
- A shot in combat: no hide, no error.
- Success event never arrives: the 3 s fallback shows the UI; a stale fallback after a second shot does not show the UI early.
- Switch turned off while the UI is hidden by us: the UI comes back.
- `SCREENSHOT_FAILED` shows the UI too; two starts in a row hide once.

---

### Task 1: Shot rules

**Files:** Create `AnotherHUD/Core/QoLShotRules.lua`; Test `tests/test_qol_shot_rules.lua`; Modify `AnotherHUD/AnotherHUD.toc`.

**Interfaces:** Produces `ns.QoLShotRules.onStarted(state) -> "hide" | nil` and `ns.QoLShotRules.onDone(state) -> "show" | nil` with `state = { visible = bool, inCombat = bool, hidByUs = bool }`.

- [ ] **Step 1: Write the failing tests:** onStarted: visible, not in combat, not hidByUs gives "hide"; in combat nil; not visible nil; already hidByUs nil; a missing / non-table state nil. onDone: hidByUs gives "show", else nil; non-table nil.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement** both functions; add the file to the `.toc`.
- [ ] **Step 4: Run** — Expected: pass.
- [ ] **Step 5: Commit** `feat: clean screenshots rules`.

### Task 2: Screenshot module

**Files:** Create `AnotherHUD/QoL/Screenshot.lua`; Modify `AnotherHUD/Core/Core.lua`, `AnotherHUD/EditMode/Checklist.lua`, `AnotherHUD/AnotherHUD.toc`, `AnotherHUD/Locales/deDE.lua`; Test `tests/test_qol_screenshot.lua`.

**Interfaces:** Consumes Task 1. Produces switch `qolshot` (`kind = "misc"`, `group = "screenshots"`, `defaultEnabled = false`) and `ns.QoL.Screenshot.refresh()` (called from `Core.init` and the switch's `onToggle`), `ns.QoL.Screenshot.onEvent(event)`.

- [ ] **Step 1: Write the failing tests** (fake `UIParent` with `Hide` / `Show` / `IsShown`, `InCombatLockdown`, a fake `C_Timer.After` that records the callback; the switch turned on through `ns.EditMode.Checklist.toggle`): the Review Focus cases above, one test each; defined off by default in group screenshots and not in the Edit Mode checklist; events registered only while on; throwing `Hide` raises nothing.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** as in the spec; `UNVERIFIED (check in client)` comment listing the events and calls; add `"screenshots"` to the group exclusion in `Checklist.entries`; call `refresh` from `Core.init`; add to the `.toc`.
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` (add read globals if needed) — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: hide the UI while taking a screenshot`.

### Task 3: Options page fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Locales/deDE.lua`; Test `tests/test_settings.lua`.

**Interfaces:** Consumes Task 2. Produces a "Screenshots" fold-out (`groupSection(api, types, category, layout, "screenshots", "Screenshots")`) after `cameraSection`, before Windows; `Settings.pageOf("qolshot")` is `"qol"`.

- [ ] **Step 1: Write the failing tests:** header / section order gains "Screenshots" before "Windows" (fold-out count 12), the box is hidden until the section is expanded, the box toggles the module; `pageOf` sorts `qolshot` into qol; update the existing order lists.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** the fold-out, add `group == "screenshots"` to `pageOf`, German texts ("Screenshots" = "Screenshots", the switch label "Hide UI for screenshots" = "UI bei Screenshots ausblenden").
- [ ] **Step 4: Run** — Expected: pass, luacheck clean.
- [ ] **Step 5: Commit** `feat: Screenshots fold-out on the Quality of life page`.

### Task 4: Docs

`README.md` (player guide), `docs/DEVELOPMENT.md` (layout rows for both new files, a paragraph, `pageOf` group list, fold-out wording), `docs/CHECKLIST.md` (client checks, UNVERIFIED events), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (remove the item), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: pass.
- [ ] **Step 2: Commit** `docs: clean screenshots`.

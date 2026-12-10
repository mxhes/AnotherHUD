# First-run setup wizard Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A four-step first-run setup window that opens once per fresh install and can be re-run from the options window, the minimap menu and `/ahud setup`.

**Architecture:** Pure `Core/SetupRules.lua` (steps, parts, helpers, when to open) plus account state `ns.db.setup`; client `UI/SetupWizard.lua` drawn with a kit exposed by `UI/OptionsWindow.lua`. Entry points route to the wizard.

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), plain-Lua test harness (`lua tests/run.lua`), `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-10-setup-wizard-design.md` (art: `docs/mockups/14-setup-wizard.html`, approved 2026-12-10). Branch is cut from `feat/options-window` (PR 61).

## Global Constraints

- Window `AnotherHUDSetup` 560 x 380, title bar 26, footer 40, DIALOG strata; looks from `Theme.optionsLook`; steps exactly: skin, parts, helpers, done.
- Skin cards: Modern, Classic, Forge, Slate, Blizzard (`Theme.skinChoices`). Parts: Unit frames, Resource and XP bars, Action bars, Minimap. Helpers: Thank buffs (`qolthanks`), Fast loot (`qolfastloot`), Sell junk (`qoljunk`), Auto repair (`qolrepair`), Accept quests (`qolaccept`), Quieter error text (`qolerrors`). (`qolthanks` exists once PR 60 is merged; a missing module is skipped.)
- Existing users (saved data before this version) never get it automatically; fresh install does; Skip, Esc and Finish all set `done = true`.
- Never opens in combat; every choice applies at once; no client calls at load; Lua 5.1; new `L[...]` texts in `Locales/deDE.lua`, labels 24 characters at most; unconfirmed client API gets `UNVERIFIED (check in client)` and a `docs/CHECKLIST.md` line; new `.lua` files in the `.toc` and `docs/DEVELOPMENT.md`.

## Review Focus

- Existing install with saved data: wizard never opens by itself.
- Login in combat: waits, opens once after combat, not twice.
- `/reload` on step 3: reopens on step 3; after Finish or Skip never again.
- Turning a part off then Back / Next: the boxes show the real state (re-read on every step).
- Picking a skin repaints the wizard and the options window; Esc with the wizard and the options window both open closes the right one without losing `done`.
- A listed helper or part module missing: skipped, no error.

---

### Task 1: Rules and account state

**Files:**
- Create: `AnotherHUD/Core/SetupRules.lua`, `tests/test_setup_rules.lua`
- Modify: `AnotherHUD/Core/DB.lua`, `tests/test_db.lua`, `AnotherHUD/AnotherHUD.toc` (after `Core/OptionsPages.lua`)

**Interfaces:**
- Produces: `ns.SetupRules.STEPS`, `.PARTS` (`{ id, label, tooltip, modules }`, `modules` a list of ids or, for `actionbars`, the string `"bars"` resolved by the wizard), `.HELPERS` (list of module ids), `.stepAfter(step) -> step|nil`, `.stepBefore(step) -> step|nil` (1-based numbers; nil past the ends), `.shouldOpen(setup, inCombat) -> boolean` (false when `setup` is not a table, `done == true` or in combat); `ns.db.setup = { done, step }`.

- [ ] **Step 1: Write failing tests.** Rules: `STEPS` order; `stepAfter(1) == 2`, `stepAfter(4) == nil`, `stepBefore(1) == nil`, `stepBefore(2) == 1`; `shouldOpen({ done = false }, false) == true`, `({ done = true }, false)`, `({ done = false }, true)` and `(nil, false)` are false; `PARTS` ids frames, bars, actionbars, minimap with the module lists above; `HELPERS` as in Global Constraints. DB: `DB.init(nil, nil)` gives `setup = { done = false, step = 1 }`; `DB.init({ profiles = {...} }, nil)` (saved data) gives `done = true`; a saved `setup` table is kept as is; `step` outside 1..4 is reset to 1.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** `SetupRules` and the `setup` default in `DB.init` (decide fresh versus existing before the defaults are filled in).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: setup rules and account state`.

### Task 2: Drawing kit, Setup page, footer button, menu entry

**Files:**
- Modify: `AnotherHUD/UI/OptionsWindow.lua`, `AnotherHUD/Core/OptionsPages.lua`, `AnotherHUD/UI/MinimapButton.lua`, `tests/test_options_window.lua`, `tests/test_options_pages.lua`, `tests/test_minimap_button.lua`

**Interfaces:**
- Produces: `OptionsWindow.kit = { flat(parent, fillName, edgeName), text(parent, size, colorName, bold, justify), line(parent, colorName), makeButton(parent, label, width, onClick, row), look = function() -> look }`; `OptionsWindow.refresh()` repaints every registered piece even when the options window was never built (and sets `look`); the page `setup` (id `"setup"`, label "Setup", before `about`) with a text row and a button row `id = "setup-run"` whose `click` calls `ns.UI.SetupWizard.open(1)`; a footer button "Run setup again" next to Edit Mode; the minimap menu choices become Open options, Edit Mode, Run setup again, Hide this button (pick `"setup"` -> `SetupWizard.open(1)`).
- Consumes: `ns.UI.SetupWizard.open` (Task 3; guarded by `if ns.UI.SetupWizard`).

- [ ] **Step 1: Write failing tests** (adapt the page-order, nav-count and menu-choices expectations): pages are General, Action bars, Quality of life, Profiles, Setup, About; the Setup page's button row calls `SetupWizard.open(1)` (fake); the footer button exists and calls the same; menu choices as above and `"setup"` opens the wizard; `OptionsWindow.refresh()` with no window repaints without error; `kit.text(...)` and `kit.flat(...)` return frames before the window exists.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new and changed tests FAIL.
- [ ] **Step 3: Implement** the kit export (no new drawing code, expose what exists), the page, the footer button, the menu entry.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: setup entry points in the options window`.

### Task 3: The wizard window

**Files:**
- Create: `AnotherHUD/UI/SetupWizard.lua`, `tests/test_setup_wizard.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (after `UI/MinimapButton.lua`)

**Interfaces:**
- Consumes: `OptionsWindow.kit`, `ns.SetupRules`, `ns.UI.Settings` (`setAll`, `current`, `bars`, `toggleBar`), `ns.EditMode.Checklist.toggle`, `ns.Modules`.
- Produces: `SetupWizard.open(step?)` (builds once, shows `step` or `ns.db.setup.step`), `.close()`, `.isShown()`, `.step()`, `.next()`, `.back()`, `.skip()`, `.finish()`; test hooks `.frame()`, `.card(skin)`, `.box(id)`, `.reset()`.

- [ ] **Step 1: Write failing tests** (fake client like `test_options_window.lua`): `open()` shows step 1 and stores `db.setup.step`; `next()` / `back()` move and clamp (Back disabled on 1); skin card click calls `Settings.setAll("skin", label)` and marks that card; parts step: a box is checked when any of its modules is on, clicking turns every module of the part off or on (unit frames via `Checklist.toggle`), a missing module is skipped; helper boxes toggle their module (a missing one is skipped); boxes re-read on every step show (change a module behind the wizard, `back()` then `next()`, the box follows); last step says "Type /reload to apply" only after a part that needs a reload was switched off; `finish()` and `skip()` set `done = true`, close the window and a later `open()` still works; Esc (the frame's `OnHide` while not done and not via finish) counts as skip; skin change repaints (`_bgColor` of the frame follows the Blizzard look).
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** `SetupWizard` per spec and mockup 14: skin cards (disc + two bar pieces tinted per skin, selected card gets the accent edge), option rows (box, bold title, hint line), dots, Back / Next / Finish, "Skip setup" at the top right, Edit Mode button on the last step (`OptionsWindow.openEditMode`); frame in `UISpecialFrames`.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: first-run setup wizard`.

### Task 4: Auto-open and `/ahud setup`

**Files:**
- Modify: `AnotherHUD/UI/SetupWizard.lua`, `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Core/Core.lua`, `tests/test_setup_wizard.lua`, `tests/test_settings.lua`

**Interfaces:**
- Produces: `SetupWizard.maybeOpen()` (opens when `SetupRules.shouldOpen(ns.db.setup, inCombat)`; in combat it queues `ns.Combat.after("setup", maybeOpen)` once); `Settings.setupCommand()`; `/ahud setup` runs it.

- [ ] **Step 1: Write failing tests**: fresh `db.setup` -> `maybeOpen()` opens on step 1; `done = true` -> nothing; in combat -> nothing now, one queued call, runs after combat and opens once even if `maybeOpen()` is called twice; saved `step = 3` reopens on step 3; `/ahud setup` opens step 1 even when done; `Core.init` calls `maybeOpen` guarded and a throwing wizard does not stop init.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** `maybeOpen`, `setupCommand`, the slash word and the `Core.init` call (inside `pcall`, after the minimap button).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: open the setup on first run, /ahud setup`.

### Task 5: Texts and docs

**Files:**
- Modify: `AnotherHUD/Locales/deDE.lua`, `README.md`, `CHANGELOG.md`, `docs/DEVELOPMENT.md` (two layout rows, a Setup section), `docs/CHECKLIST.md` (first-login flow on a fresh account, combat wait, `/reload` resume, Skip / Esc / Finish, parts off then `/reload`, skin repaint, Setup page / footer / menu / `/ahud setup`, existing install never prompts), `docs/mockups/APPROVED.md` (section 14), `CLAUDE.md` status line

- [ ] **Step 1:** German text for every new string (steps, descriptions, buttons, menu entry, Setup page text); README "First-run setup" section in plain language; changelog bullet; DEVELOPMENT, CHECKLIST, APPROVED, CLAUDE as listed.
- [ ] **Step 2: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 3: Commit** `docs: first-run setup wizard`.

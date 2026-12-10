# Options window and minimap button Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace AnotherHUD's Blizzard Settings page with its own skinned options window, opened by a minimap button and `/ahud`.

**Architecture:** A pure page model (`Core/OptionsPages.lua`) describes pages, fold-out sections and rows as data, fed by the helpers that live in `UI/Settings.lua` today. A client-only window (`UI/OptionsWindow.lua`) draws the model with widgets adapted from AnotherLedger. `UI/Settings.lua` shrinks to helpers, slash commands, routing and a one-button Blizzard stub page. A separate `UI/MinimapButton.lua` opens the window.

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), plain-Lua test harness (`lua tests/run.lua`), `luacheck AnotherHUD`. Source to adapt: `D:\GitRepos\AnotherLedger\AnotherLedger\UI\OptionsPanel.lua`, `UI\Widgets.lua`, `UI\Minimap.lua`, `Theme.lua` (same author; may be copied).

**Spec:** `docs/superpowers/specs/2026-12-10-options-window-design.md` (art: `docs/mockups/13-options-window.html`, approved 2026-12-10).

## Global Constraints

- Window: 660 x 420, title bar 26 px, nav 128 px wide, nav item 24 px, 2 px accent bar, footer 34 px; Modern colors = Polaris (`panel 1c2234`, `edge 3a4566`, `inset 161b2a`, `button 232a40`, `buttonEdge 2e3650`, sky `80d1ff`, gold `e6ba66`, hint `9aa8bd`, divider `2e3650`); Blizzard skin: panel `1b1510`, edge `6b5a33`, gold `ffd100`, button `3a2a14`, button edge `8a6d2f`, hint `b9a97f`, divider `4a3b1f`.
- Pages in order: General, Action bars, Quality of life, Profiles, About. No Setup page, no "Run setup again" (part 3).
- Minimap button: 31 px, frame name `AnotherHUDMinimapButton`, icon A, rim padding 5, default angle 225, option `minimapButton` default true, angle in `ns.db.minimapAngle`; tooltip lines "Left click: options", "Right click: menu", "Drag: move the button"; menu entries "Open options", "Edit Mode", "Hide this button".
- Window follows the active skin: `Blizzard` -> Blizzard look, every other skin -> Modern look.
- No client calls at load; client globals read inside functions; Lua 5.1; no secret-value arithmetic; every new `L[...]` text in `Locales/deDE.lua`, labels 24 characters at most.
- Unconfirmed client API: `UNVERIFIED (check in client)` comment plus a `docs/CHECKLIST.md` line.
- New `.lua` file: `.toc` line (before `Core/Core.lua` for pure files, after `UI/Settings.lua` for UI files) and the layout table in `docs/DEVELOPMENT.md`.

## Review Focus

- Every option the old page had is still reachable: a test lists every module with `qol`, `group`, bar, window or tooltip / camera / graphics option and finds it in exactly one section.
- Opening for an unknown id, before login finished, or with no skin set: General page, no error.
- Window opened or toggled in combat: no taint (no secure frames touched), works.
- Changing the skin or profile while the window is open: it repaints or closes, never shows stale colors or values.
- Minimap button with the minimap hidden, square or round, or before `Minimap` exists: no error; dragging at the exact center (dx = dy = 0) does not divide by zero.
- Hiding the button then `/ahud minimap`: it returns at its saved angle.

---

### Task 1: Page model

**Files:**
- Create: `AnotherHUD/Core/OptionsPages.lua`, `tests/test_options_pages.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (after `Core/QoLGraphicsRules.lua`), `AnotherHUD/UI/Settings.lua` (move the Tooltip / Camera / Graphics row tables and `pageOf` here; Settings keeps thin wrappers)

**Interfaces:**
- Produces: `ns.OptionsPages.pages() -> { { id, label, sections = { { id, label, fold = boolean, rows = { row... } } } } }` in page order General, Action bars, Quality of life, Profiles, About; `ns.OptionsPages.pageOf(idOrPageName) -> "general"|"bars"|"qol"|"profiles"|"about"` (unknown or nil -> `"general"`; same mapping as today's `Settings.pageOf`, profiles and about by name only); row = `{ type = "checkbox"|"dropdown"|"button"|"text", id, label, tooltip, get = function() end, set = function(v) end, choices = function() -> { {value, label}... } end (dropdown), click = function() end (button), text (text) }`.
- Consumes: existing `Settings.current/setAll/skinChoices/qolGroups/groupModules/bars/toggleBar/qolWindows`, `Settings.pickProfile/profileChoices`, `ns.Modules`, `ns.Options`, `ns.EditMode.Checklist.toggle`, `ns.QoLCameraRules`, `ns.QoLGraphicsRules`, `ns.DB`.

- [ ] **Step 1: Write failing tests** in `tests/test_options_pages.lua` (fakes as in `tests/test_settings.lua`): page ids and order exactly General, Action bars, Quality of life, Profiles, About; General has the Skin, Font, Outline dropdowns and Text shadow checkbox, and `get` / `set` round trip through `Settings.current` / `setAll`; Action bars has one checkbox per `Settings.bars()` module (default true) plus a Rings button whose `click` opens `ns.UI.RingSetup.open`; Quality of life: plain switches first, then fold-out sections in order NPC shortcuts, Looting, Quests, Mail, Items, Requests, Errors, Tooltip, Camera, Screenshots, Graphics, Windows, `fold = true`; a checkbox `set` calls `ns.EditMode.Checklist.toggle(id, v)`; Tooltip rows (4, default true) and Camera / Graphics rows read and write `ns.Options`; Windows section lists the `qolwindows` switch then one checkbox per window calling `ns.QoL.Windows.setChecked`; Profiles page: profile dropdown (`get` = `DB.chosenProfile()`, `set` = `Settings.pickProfile`) and two buttons; a coverage test: every module with `qol == true` or a QoL `group` appears exactly once across sections; `pageOf` cases ported from the old `pageOf` tests (module ids, page names, nil, unknown).
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL (module missing).
- [ ] **Step 3: Implement** `OptionsPages` as above, building rows from the Settings helpers (labels and tooltips are the same English keys the Blizzard builders use, so `L` and German text already exist); move the `TOOLTIP_BOXES`, camera, graphics row tables from `UI/Settings.lua` into the model and have `Settings` keep only what the helpers need.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: new tests PASS, everything else still PASS (old page tests still pass: the Blizzard builders are not removed yet).
- [ ] **Step 5: Commit** `feat: options page model`.

### Task 2: Window frame, nav, page, fold-outs, checkbox and text rows

**Files:**
- Create: `AnotherHUD/UI/OptionsWindow.lua`, `tests/test_options_window.lua`
- Modify: `AnotherHUD/Core/Theme.lua` (`Theme.options` sizes and the Modern and Blizzard window palettes per Global Constraints, plus `Theme.optionsLook(skinId) -> palette`), `tests/test_theme.lua`, `AnotherHUD/AnotherHUD.toc` (after `UI/Settings.lua`)

**Interfaces:**
- Consumes: `ns.OptionsPages.pages()`, `ns.OptionsPages.pageOf`, `ns.Theme.optionsLook`.
- Produces: `ns.UI.OptionsWindow.open(pageOrModuleId?)`, `.toggle()`, `.close()`, `.isShown() -> boolean`, `.refresh()` (re-reads every row, repaints for the current skin), `.select(pageId)`; frame global `AnotherHUDOptions` in `UISpecialFrames`; position in `ns.db.optionsPosition = { point, x, y }`.

- [ ] **Step 1: Write failing tests**: `Theme.optionsLook("Blizzard")` returns the Blizzard palette and any other skin id (`"Modern"`, `"Slate"`, nil) the Modern one; with a fake client: `open()` builds the frame once and shows General; `open("qolsummon")`-style module ids select Quality of life and open its fold-out; `open("nonsense")` shows General without error; nav has five items and `select` switches the visible page; clicking a fold header toggles its rows; the first section of a page starts open, the rest closed; a checkbox row shows `get()` and a click calls `set(not value)`; `refresh()` re-reads (change the value behind `get`, refresh, the box follows); `toggle()` closes an open window; the frame is in `UISpecialFrames`; opening in combat works (fake `InCombatLockdown` true); dragging saves `ns.db.optionsPosition`, reopening restores it.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** the window by adapting `OptionsPanel.lua` and `Widgets.lua` from AnotherLedger (frame, nav with accent bar, `Panel.populate`-style layout, checkbox, text, line widgets), sized and colored from `Theme.options` / `optionsLook`; page content in a `ScrollFrame`; fold header = arrow + label button. Mark the widget templates and `UISpecialFrames` use `UNVERIFIED` where AnotherLedger does not already prove them on Forever.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS, no warnings.
- [ ] **Step 5: Commit** `feat: options window shell`.

### Task 3: Dropdown and button rows, repaint on skin and profile change

**Files:**
- Modify: `AnotherHUD/UI/OptionsWindow.lua`, `tests/test_options_window.lua`

**Interfaces:**
- Consumes: Task 2 window and row model; `ns.Look` / skin change entry point (find how `Settings.setAll("skin", v)` notifies modules and hook there; the window listens, no polling).

- [ ] **Step 1: Write failing tests**: a dropdown row shows the label of `get()`, opens a choice list from `choices()` (copy AnotherLedger's `openChoiceMenu` idea: a small popup list frame), picking a value calls `set(value)` and updates the shown text; the Profile dropdown lists `DB.profileNames()`; a button row calls `click`; `Settings.setAll("skin", "Blizzard")` while the window is open repaints with the Blizzard palette (and back to Modern for `"Slate"`); picking a profile refreshes the rows.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** the `dropdown` and `button` widgets and the repaint hook; the popup list closes on pick, on Esc and when the window closes.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: options window dropdowns and buttons`.

### Task 4: Route Settings to the window, Blizzard stub, remove the old page

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua` (delete `generalPage`, `barsPage`, `qolPage`, the section and initializer builders, `subPage`, the fold-out template use; `open(id)` -> `ns.UI.OptionsWindow.open(id)`; `register()` -> canvas stub; keep helpers, profile dialogs, `barsCommand`, `profileCommand`, `registerSlash`), `AnotherHUD/UI/SettingsSection.xml` (delete) and its `.toc` line, `tests/test_settings.lua` (delete the tests of the removed builders; keep helper, command and dialog tests), `AnotherHUD/EditMode/System.lua` only if its call needs adapting

**Interfaces:**
- Consumes: `ns.UI.OptionsWindow.open(pageOrModuleId?)`.
- Produces: `Settings.open(id)` (same signature, opens the window), `Settings.register()` (canvas category "AnotherHUD" with one "Open AnotherHUD options" button; failure is a no-op).

- [ ] **Step 1: Write failing tests** (in `tests/test_settings.lua`): `Settings.open("qolsummon")` and `Settings.open("bars")` call `OptionsWindow.open` with that id; `/ahud` opens with none, `/abars` with `"bars"`, `/abars rings` still opens the ring setup, `/ahud profile ...` commands unchanged; `register()` with a fake `Settings` API calls `RegisterCanvasLayoutCategory` once and `RegisterAddOnCategory`, its button click calls `OptionsWindow.open`; without the API nothing breaks; Edit Mode's panel Settings button path still reaches `Settings.open`.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** the shrink; canvas stub pattern from AnotherLedger `UI/OptionsPanel.lua` `buildPage` / `registerPage`. Remove every test that only exercised a deleted builder (their behavior is covered by Task 1 model tests).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS, no unused-code warnings.
- [ ] **Step 5: Commit** `refactor: options live in the new window`.

### Task 5: Minimap button

**Files:**
- Create: `AnotherHUD/UI/MinimapButton.lua`, `tests/test_minimap_button.lua`
- Modify: `AnotherHUD/Core/MinimapRules.lua` (`isAddonButton` returns false for names starting `AnotherHUD`), `tests/test_minimap_rules.lua`, `AnotherHUD/UI/Settings.lua` (`/ahud minimap` word), `AnotherHUD/Core/Core.lua` (build the button at init), `AnotherHUD/Core/DB.lua` default `minimapButton = true` if defaults live there, `AnotherHUD/Media/Icons/` (icon A textures or a drawn-from-primitives helper, whichever matches how `Media/` art is made; run `tools/` generators if used), `AnotherHUD/AnotherHUD.toc` (after `UI/OptionsWindow.lua`)

**Interfaces:**
- Produces: `ns.UI.MinimapButton.offset(angle, radius) -> x, y`; `.angleOf(dx, dy) -> degrees 0..360` (0 at dx = dy = 0); `.refresh()` (create / place / show / hide by the `minimapButton` option); `.setShown(boolean)`; `.openMenu()`.

- [ ] **Step 1: Write failing tests**: port AnotherLedger's `offset` and `angleOf` tests (0 deg = right, counter-clockwise, `angleOf(0, 0) == 0`); `isAddonButton("Button", "AnotherHUDMinimapButton", true) == false` while `"LibDBIcon10_X"` stays true; with a fake client: `refresh()` creates the button once, 31 px, named `AnotherHUDMinimapButton`, placed at `ns.db.minimapAngle` (default 225) on the minimap rim; hidden when `minimapButton` is false; left click toggles the window, right click opens the menu with Open options / Edit Mode / Hide this button (Open options calls `OptionsWindow.open`, Hide sets the option false and hides the button); dragging updates `minimapAngle`; `/ahud minimap` toggles the option; no error when `Minimap` is nil.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** by adapting `AnotherLedger/UI/Minimap.lua`; own popup menu frame styled per mockup 13 (menu 170 px wide, 22 px rows, hover `80d1ff` at 14 % fill); icon A (sky-blue ring, gold center, green and blue bars) tinted from `Theme.optionsLook`.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: minimap button`.

### Task 6: Texts and docs

**Files:**
- Modify: `AnotherHUD/Locales/deDE.lua`, `README.md`, `CHANGELOG.md`, `docs/DEVELOPMENT.md` (layout rows for the four new files, an "Options window" section, remove the old Blizzard-page description of `UI/Settings.lua`), `docs/CHECKLIST.md` (the `UNVERIFIED` list from the spec plus: every old option present, skin change repaints, Esc closes, button on round and square minimap, container leaves the button, `/ahud minimap`), `CLAUDE.md` status line

- [ ] **Step 1:** German text for every new string (About page text, button, menu entries, tooltips, "Open AnotherHUD options"); README: options window and minimap button in plain player language (no API names); CHANGELOG bullets; DEVELOPMENT and CHECKLIST as listed.
- [ ] **Step 2: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS (the locale coverage test must be green).
- [ ] **Step 3: Commit** `docs: options window and minimap button`.

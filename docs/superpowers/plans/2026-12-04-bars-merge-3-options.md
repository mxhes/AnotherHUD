# Bars merge, Plan 3: options page with sub-pages Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** AnotherHUD's options page (Options > AddOns > AnotherHUD) gets Blizzard Settings sub-pages: General, Action bars (a box per bar, the Rings... button) and Quality of life (the switches and the Windows list); `/abars` opens the Action bars page.

**Architecture:** `UI/Settings.lua` builds three categories: the AnotherHUD category (General) and two subcategories made with `Settings.RegisterVerticalLayoutSubcategory`. If that call is missing or fails on Forever (UNVERIFIED, never tried in the client), every section goes onto the main page under its own header, exactly as the Quality of life and Windows sections do today, so nothing is lost. The page-building helpers take the category explicitly instead of the module-level `building` upvalue. `Settings.open(id)` maps the module that asked (a bar, a QoL box, anything else) to a page. The per-bar switch is `Settings.toggleBar(id, on)`, ported from AnotherBars' page (create and register at once when turned on; a /reload line when turned off).

**Tech Stack:** Lua 5.1, plain-Lua tests (`lua tests/run.lua`), luacheck. Blizzard's Settings API (`Settings.RegisterVerticalLayoutCategory`, `RegisterVerticalLayoutSubcategory`, `RegisterProxySetting`, `CreateDropdown`, `CreateCheckbox`, `CreateSettingsButtonInitializer`).

**Spec:** `docs/superpowers/specs/2026-12-04-bars-merge-design.md` (sections "Decided with the player" and "Options page"); earlier plans `2026-12-04-bars-merge-1-core.md` and `-2-bars.md` (its "Result" section lists the carry-overs this plan takes).

## Global Constraints

- Lua 5.1 only; `lua tests/run.lua` and `luacheck AnotherHUD` pass after every task. Client rules from `CLAUDE.md` (combat lockdown: creating bars goes through `ns.Combat.after`; texts through `ns.L` with the German text in `Locales/deDE.lua`; option labels at most 24 characters with a tooltip).
- Pages (spec): **AnotherHUD** (General): Skin, Font, Outline, Text shadow for every unit frame and every bar. **Action bars**: on / off per bar (Bars 1-8, Stance, Pet Bar, Totem bar), the Rings... button. **Quality of life**: today's switches and the Windows list.
- One Skin for everything; switching into or out of the Blizzard skin needs a /reload for the bars (already done by `ActionBars/Style.lua`; the page's skin tooltip says so).
- `/abars` (and `/anotherbars`) stay as aliases that open the Action bars page; their subcommands `version`, `fade` and `rings` keep working. `/ahud` and `/anotherhud` keep opening the page (General).
- Edit Mode unchanged: each bar keeps its own panel.
- A Blizzard Settings API call that has not been checked on Forever gets an `UNVERIFIED (check in client)` comment and a line in `docs/CHECKLIST.md`.
- Edit Lua with the Write / Edit tools; scripted edits via Python (backslashes survive). Commits `feat:` / `fix:` / `test:` / `docs:` with a short body and the trailer the session gives you. Branch `feat/bars-merge`.

## Review Focus

1. No sub-page API (`RegisterVerticalLayoutSubcategory` missing, or it throws): the Action bars and Quality of life sections still appear on the main page and `open` still opens it (test in Task 1).
2. `open(id)` for an unknown id, nil or a page name before `register` ran does nothing and never errors (test in Task 1).
3. The Rings... button API throwing (it asserted for the Windows reset button on 2026-12-04) must not stop the rest of the page from building (test in Task 2).
4. Turning a bar on twice, or on after it was created at login, creates and attaches it once (test in Task 2).
5. A bar module turned off on the page stays off after a /reload and is not created at login (covered by `test_barmodules` / `test_glue` from Plan 2; the page test checks the saved flag and the reload line).
6. `/abars` with an unknown subcommand or none prints / opens something sensible and never errors when `Skin.Fade` or `UI.RingSetup` are not loaded (test in Task 3).

---

### Task 1: Categories, sub-pages and `open(id)`

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua` (`register`, `open`, helper signatures)
- Test: `tests/test_settings.lua`
- Modify: `docs/DEVELOPMENT.md` (options page), `docs/CHECKLIST.md`

**Interfaces:**
- Consumes: Blizzard `Settings` API as above; `Modules.get(id)` (`spec.group`, `spec.qol`, `spec.parent`).
- Produces (for Task 2 and 3):
  - `Settings.pageOf(id: string|nil) -> "general" | "bars" | "qol"`: `"bars"` when the module has `group == "actionbars"`; `"qol"` when the module has `qol == true` or its id starts with `qol:`; else `"general"` (nil, unknown id included). Also accepts a page name as is (`"bars"` → `"bars"`).
  - `Settings.open(id|page)`: opens `categories[pageOf(id)]`, falling back to the general category; does nothing before `register` or without the API.
  - `Settings.register()` builds `categories = { general = <category>, bars = <sub or general>, qol = <sub or general> }`. Each page is filled by a local builder taking `(api, types, category, layout)`; `Settings.register` calls them in this order: general (skin, font, outline, shadow), then `barsPage` (empty here, Task 2 fills it), then `qolPage` (the existing `qolSection` and `windowsSection`). When there is no subcategory, `bars` and `qol` pages are built onto the main category after the General controls, each behind its header (`L["Action bars"]`, `L["Quality of life"]`; the Windows header stays).
  - Subcategory creation: `api.RegisterVerticalLayoutSubcategory(parentCategory, L["Action bars"])` / `L["Quality of life"]` returns `subcategory, layout`; wrapped in `pcall`; any failure or a missing function means "no subcategory" for that page. `api.RegisterAddOnCategory` is called once for the parent (a subcategory needs no registration of its own; UNVERIFIED on Forever).

- [ ] **Step 1: Write the failing tests** in `tests/test_settings.lua` (extend the `api` fake used by the existing `register` tests with `RegisterVerticalLayoutSubcategory = function(parent, name) ... return { GetID = function() return <n> end }, layout end` recording `(parent, name)`):
  - `pageOf`: `"bar1"`, `"totem"`, `"bagbar"` (define stand-ins with `group = "actionbars"`) → `"bars"`; `"qolsystems"` (`qol = true`) and `"qol:chat"` → `"qol"`; `"player"`, `"nonsense"`, nil → `"general"`; `"bars"` → `"bars"`.
  - With the subcategory API present: two subcategories were made with names `"Action bars"` and `"Quality of life"` under the main category; the QoL checkboxes and the Windows checkboxes were registered on the QoL subcategory (the fake's `RegisterProxySetting` records which category it got); the General controls on the main one; `open("bar1")` opens the bars subcategory's ID, `open("qolsystems")` the QoL one, `open("player")` / `open()` the main one.
  - Review Focus 1: with `RegisterVerticalLayoutSubcategory = nil`, and again with it throwing, all QoL controls land on the main category with the headers `"Quality of life"` (and `"Windows"`), and `open("bar1")` opens the main category's ID.
  - Review Focus 2: `open("nonsense")` and `open(nil)` before `register` do nothing; `open` with no `OpenToCategory` does nothing.
  - The existing tests keep passing with their expectations unchanged except where they read the QoL controls' category (the main page's `order` list of settings stays `{ "ANOTHERHUD_SKIN", "ANOTHERHUD_FONT", "ANOTHERHUD_OUTLINE", "ANOTHERHUD_SHADOW" }` for the General controls).
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL (no `pageOf`, QoL on the main category), the rest pass.
- [ ] **Step 3: Implement** `Settings.pageOf`, `categories`, the page builders and `Settings.open(id|page)` in `UI/Settings.lua`; replace the `building` upvalue by the explicit `category` argument in `dropdown`, `qolSection` and `windowsSection` (the existing `register` failure test, "a register that fails half way leaves open() without a category", must still pass: `categories` is only published after the whole build). Add `UNVERIFIED (check in client)` comments for `RegisterVerticalLayoutSubcategory` and its layout return.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Docs and commit.** `docs/DEVELOPMENT.md`: the options page now has General / Action bars / Quality of life, the subcategory call and its fallback, `pageOf`. `docs/CHECKLIST.md`: client checks (the sub-pages appear under AnotherHUD in Options > AddOns and are searchable; each opens from its Edit Mode panel's Settings button; with the call missing everything is on the main page). Commit `feat: the options page gets sub-pages`.

### Task 2: The Action bars page

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua` (`barsPage`, `Settings.bars`, `Settings.toggleBar`), `AnotherHUD/EditMode/System.lua` (the Settings button passes the module id), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_settings.lua`, `tests/test_totembar.lua`, `tests/test_system.lua`
- Modify: `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `README.md` (Action bars section: where the boxes are)

**Interfaces:**
- Consumes: `Settings.pageOf`, the page builder hook from Task 1; `Modules.setEnabled(id, on) -> needsReload`; `EditMode.Glue.registerAll()`; `EditMode.System.attachAll()`; `Combat.after`.
- Produces:
  - `Settings.bars() -> { { id, label, tooltip }, ... }`: the modules with `group == "actionbars"` and `kind == "bar"`, in define order (ids `bar1`..`bar8`, `stance`, `petbar`, `totem`; the micro menu, bag bar and rings are `kind = "misc"` and not listed).
  - `Settings.toggleBar(id: string, on: boolean) -> needsReload: boolean`: turning on: `Modules.setEnabled(id, true)`, then for a spec with `defaultPosition` `ns.EditMode.Glue.registerAll()`, else for a spec with `create` `ns.Combat.after("create:" .. id, function() if not spec.frame then spec.create(spec) end end)`, then `ns.EditMode.System.attachAll()` (attaches the settings to the bar's Blizzard panel once; it skips attached modules), returns false. Turning off: returns `ns.Modules.setEnabled(id, false)`. In both cases when it returns true the setter says `L["Type /reload to apply"]`.
  - Page content (inside `barsPage`): one checkbox per `Settings.bars()` entry (variable `"ANOTHERHUD_BAR_" .. id:upper()`, label `L[spec.label]`, default true, tooltip `L["Turns this bar's look on or off"]`, getter `ns.Modules.isEnabled(id)`, setter `Settings.toggleBar`), then the Rings... button: `CreateSettingsButtonInitializer(L["Rings"], L["Rings..."], function() if ns.UI.RingSetup then ns.UI.RingSetup.open() end end, L["Opens the radial menu setup"], true)` added with `layout:AddInitializer`, the whole thing inside `pcall` (UNVERIFIED on Forever: AnotherBars' page used this 5-argument form and it worked; AnotherHUD's Windows page found the same function asserting on 2026-12-04, so the pcall keeps the page building if it throws). The setting labels are at most 24 characters.
  - `EditMode/System.lua`'s Settings button calls `ns.UI.Settings.open(spec.id)` (it called `open()` with no id, so a bar's panel opened the General page).
  - German entries are already merged from AnotherBars (`"Rings"`, `"Rings..."`, `"Opens the radial menu setup"`, `"Turns this bar's look on or off"`); `"Action bars"` gets `"Aktionsleisten"`, and the tooltips of the General page (Skin, Font, Outline, Text shadow) say "of all frames and bars" with German texts (`"Border and decoration style of all frames and bars."` etc.; keep each key and its German text in step, and say in the Skin tooltip that Blizzard needs a /reload for the bars).

- [ ] **Step 1: Write the failing tests:**
  - `Settings.bars()` lists exactly `bar1`..`bar8`, `stance`, `petbar`, `totem` in order when the Plan 2 bar files are loaded (load them through `h.toc()` as `test_barmodules` does), and not `micromenu`, `bagbar`, `rings`.
  - `register` with the sub-page API: the bars subcategory got one boolean setting per bar, default true, label ≤ 24 characters, getter `isEnabled`; the button initializer was added with 5 arguments and its click calls `ns.UI.RingSetup.open` once.
  - `toggleBar("bar2", false)`: saved `enabled == false`, returns true (Blizzard frames are hidden) and the setter says the /reload line; `toggleBar("bar2", true)` returns false, creates the bar once even when called twice and when it already exists (Review Focus 4), and `System.attachAll` ran. `toggleBar("totem", true)` registers the totem frame with Glue (the two totem tests of `tests/test_totembar.lua` that went through `Checklist.toggle` switch to `Settings.toggleBar`, as Plan 2 recorded).
  - Review Focus 3: a `CreateSettingsButtonInitializer` that throws: `register` still finishes, the bars' checkboxes exist and `open` works.
  - `tests/test_system.lua`: the Settings button of a Blizzard panel calls `ns.UI.Settings.open` with the module's id.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** as under Interfaces. Reuse AnotherBars' `Settings.toggle` (`D:\GitRepos\AnotherBars\AnotherBars\UI\Settings.lua`) as the starting point; `toggleBar` adds the `attachAll` call and the `not spec.frame` guard.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Docs and commit.** `README.md` Action bars section: the options page's "Action bars" page has one box per bar and the Rings... button. `docs/CHECKLIST.md`: client checks (each box turns its bar on / off, off asks for /reload, on works at once and the bar's Edit Mode panel gets its settings; the Rings... button opens the setup window or, if the game refuses the button, `/abars rings` does; first ring can be created again). `docs/DEVELOPMENT.md`. Commit `feat: the Action bars page, with a box per bar and Rings`.

### Task 3: `/abars`, `/anotherbars` and the old subcommands

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua` (`registerSlash`, `Settings.barsCommand`), `AnotherHUD/Skin/Fade.lua` (comment), `.luacheckrc` (`SLASH_ANOTHERBARS1`, `SLASH_ANOTHERBARS2` if luacheck asks, `C_AddOns` already read through `_G`)
- Test: `tests/test_settings.lua`, `tests/test_ringsetup.lua`
- Modify: `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `README.md`, `docs/BACKLOG.md` (nothing to add: AnotherBars' rings-in-combat idea is added in Plan 4)

**Interfaces:**
- Consumes: `Settings.open("bars")` (Task 1), `ns.UI.RingSetup.open()`, `ns.Skin.Fade.report() -> { string }`, `ns.Util.say`.
- Produces:
  - `Settings.barsCommand(msg: string|nil)`: the text after `/abars` split into a first word (lowercased) and the rest. `""` → `Settings.open("bars")`. `"rings"` → `ns.UI.RingSetup.open()` when loaded. `"fade"` → `ns.Util.say(line)` for each line of `ns.Skin.Fade.report()` when loaded. `"version"` and any other word → `ns.Util.say("version " .. v)` with `v` from `C_AddOns.GetAddOnMetadata("AnotherHUD", "Version")` (a string, else `"dev"`; read through `_G.C_AddOns`, nothing at file load). Never errors when `ns.UI.RingSetup`, `ns.Skin` or `ns.Skin.Fade` is missing.
  - `Settings.registerSlash()` registers both commands: `SLASH_ANOTHERHUD1/2 = "/ahud", "/anotherhud"` with `SlashCmdList.ANOTHERHUD` as today, and `SLASH_ANOTHERBARS1/2 = "/abars", "/anotherbars"` with `SlashCmdList.ANOTHERBARS = function(msg) Settings.barsCommand(msg) end`. Without `SlashCmdList` it does nothing (existing test "without Blizzard's Settings API nothing breaks").

- [ ] **Step 1: Write the failing tests:**
  - `registerSlash` sets the four slash globals and both list entries; `list.ANOTHERBARS("")` opens the bars page once (replace `Settings.open` by a counter that records its argument: `"bars"`); `list.ANOTHERHUD("")` still opens the general page.
  - `barsCommand("rings")` calls `RingSetup.open` once (re-adds AnotherBars' dropped test "/abars rings opens the setup", `tests/test_ringsetup.lua`, from `D:\GitRepos\AnotherBars\tests\test_ringsetup.lua` ~241-248, rewritten to the new entry point).
  - `barsCommand("fade")` says one line per report line (stub `ns.Skin.Fade.report` returning two lines); with `ns.Skin` nil it says nothing and does not error.
  - Review Focus 6: `barsCommand("version")`, `barsCommand("unknown stuff")` and `barsCommand(nil)` say / open as described; with `C_AddOns` missing the version line says `"version dev"`.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** as under Interfaces; fix the comment in `Skin/Fade.lua:117` (the command exists now: `/abars fade`).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Docs and commit.** `README.md`: the slash commands (`/ahud` opens the options page, `/abars` the Action bars page, `/abars rings` the ring setup). `docs/DEVELOPMENT.md`: the commands. `docs/CHECKLIST.md`: `/abars`, `/abars rings`, `/abars fade` in the client. Commit `feat: /abars opens the Action bars page`.

---

**Left for Plan 4:** the one-time copy of the player's AnotherBars data, the README port and the CLAUDE.md / README statements that AnotherBars is a separate addon, the AnotherBars repo marked retired, `docs/BACKLOG.md` (rings in combat).

**Calls made in this plan (for the player):**
- Every section stays reachable even when the game has no sub-page call: they then sit on the main page under headers, as the Quality of life section does today.
- The Action bars page lists Bars 1-8, Stance, Pet Bar and the Totem bar; the micro menu, bag bar and rings keep their on / off in their own Edit Mode settings or none, as in AnotherBars.
- The Rings... button is tried once; if the game refuses the call the page still builds and `/abars rings` opens the same window.

# Bars merge, Plan 2: the bars move in Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** AnotherBars' bar code (Action Bars 1-8, Stance, Pet Bar, totem bar, rings, micro menu / bag bar options, proc glow, fading, padding) runs inside AnotherHUD on AnotherHUD's core. It draws in the General skin and fonts, and its look in every skin is unchanged from AnotherBars v0.1.0.

**Architecture:** AnotherBars' files are copied in by a scripted migration with a fixed rename table (below). AnotherHUD's core learns three rules for modules on Blizzard's own panels (`spec.system`): Glue does not register them as its own frames, QoL Hide does not apply to them, and Core.init creates them. `Look` is rewritten so the bars read the General skin and fonts, cached until the options page changes them. A small `ActionBars/Style.lua` restyles the bars when the page's Skin or font options change; switching into or out of the native Blizzard skin needs a /reload, as in AnotherBars. The options page itself (sub-pages, per-bar on / off, Rings..., /abars) is Plan 3; the copy of old saved data is Plan 4.

**Tech Stack:** Lua 5.1, plain-Lua tests (`lua tests/run.lua`), luacheck, Python 3 for the one-off migration script (scratchpad, not committed).

**Spec:** `docs/superpowers/specs/2026-12-04-bars-merge-design.md` (Plan 1, done: `docs/superpowers/plans/2026-12-04-bars-merge-1-core.md`)

## Global Constraints

- Lua 5.1 only; `lua tests/run.lua` and `luacheck AnotherHUD` pass after every task. Secret values, combat lockdown and taint rules from `CLAUDE.md`.
- Source: `D:\GitRepos\AnotherBars` at `main` (v0.1.0 plus docs). Copy, never edit, AnotherBars itself.
- No look change: bars as in AnotherBars v0.1.0 for every skin at default font options; unit frames unchanged.
- The bars never fall back to Classic: an unknown or missing skin means `Theme.skinOrder[1]` (Modern).
- Edit Lua with the Write / Edit tools; scripted edits via Python (backslashes survive). Commits `feat:` / `refactor:` / `test:` / `docs:` with a short body and the Co-Authored-By line. Branch `feat/bars-merge`.

### Rename table (used by the migration in Tasks 3-5)

| AnotherBars | AnotherHUD |
|---|---|
| `Interface\\AddOns\\AnotherBars\\` | `Interface\\AddOns\\AnotherHUD\\` |
| global names `"AnotherBarsRingLauncher"`, `"AnotherBarsTotemBar"`, `"AnotherBarsCooldown"`, `"AnotherBarsRingSlot"`, `"AnotherBarsTotemSlot"`, `"AnotherBarsRingButton"`, `"AnotherBarsRingPicker"`, `"AnotherBarsRingSetup"` | same with `AnotherHUD` |
| `Core/Bars.lua`, `ns.Bars` (the list of Blizzard bars) | `Core/BarList.lua`, `ns.BarList` (AnotherHUD's `ns.Bars` already holds `Segments`) |
| `Bars/<X>.lua` (ActionBar, Common, Stance, Pet, Totem, Blizzard, Rings) | `ActionBars/<X>.lua` |
| module id `pet` (Pet Bar) | `petbar` (AnotherHUD's Pet unit frame is `pet`); every other id stays: `bar1`..`bar8`, `stance`, `totem`, `rings`, `micromenu`, `bagbar` |
| `system = { index = "<key>" }` | `system = { name = "ActionBar", index = "<key>", indexEnum = "EditModeActionBarSystemIndices" }` (AnotherHUD's `EditMode/System.lua` reads this form; `{ name = ... }` specs stay) |
| `Theme.textures.glow` / `T.textures.glow` (proc glow) | `Theme.textures.halo` |
| L key `"AnotherBars: Rings"` | `"AnotherHUD: Rings"` (and its German line) |
| test paths `"Bars/..."`, `"Core/Bars.lua"`, test file `test_bars.lua` | `"ActionBars/..."`, `"Core/BarList.lua"`, `test_barlist.lua` |

Not copied: AnotherBars' `Core/` files AnotherHUD already has (Combat, Core, DB, Locale, Modules, Options, Theme, Util), `EditMode/*`, `UI/Settings.lua` (Plan 3), `Boot.lua`, `embeds.xml`, `Libs/`, `Media/` (Plan 1), and the tests of those (`test_combat`, `test_db`, `test_glue`, `test_modules`, `test_options`, `test_panel`, `test_settings`, `test_snap`, `test_system`, `test_theme`, `test_toc`, `test_fakes`): what they pin that AnotherHUD lacks is re-tested in Task 2.

## Review Focus

1. Changing a unit frame's skin in its own Edit Mode panel must not half-restyle the bars (some buttons in the new skin after a Blizzard relayout, the rest in the old): the bars keep their cached skin until the options page changes it (test in Task 3).
2. Picking Blizzard on the page and then the old skin again before a /reload must unpin and leave the bars as they are, without a /reload line (test in Task 6).
3. A bar module turned off in the profile is not created at login and gets no settings on its Blizzard panel (test in Task 2).
4. The bars' texts keep Blizzard's own shadow when Text shadow is off: our font call touches the shadow only when it is on (test in Task 3).
5. A font change in combat must not touch secure frames: the restyle goes through `Combat.after` (test in Task 6).

---

### Task 1: One set of test fakes

**Files:**
- Modify: `tests/fakes.lua` (union with `D:\GitRepos\AnotherBars\tests\fakes.lua`)
- Test: `tests/test_fakes.lua`

**Interfaces:**
- Produces (for every ported bar test): AnotherBars' fake methods and helpers that AnotherHUD's fakes lack (`SetAtlas` → `_atlas`, `SetFontObject` → `_fontObject`, `AddMaskTexture` → `_masks`, `SetFrameStrata`, `SetRotation`, `SetDesaturated`, `GetTop`, `GetEffectiveScale`, `GetCenter`, `IsMouseOver`, `RegisterForClicks` → `_clicks`, `RegisterForDrag` → `_drag`, `GetNumPoints`, `ClearAllPoints` → empties `_points`, `fakes.input(...)` with `INPUT_GLOBALS`), with these conflicts settled for AnotherHUD's existing tests:
  - `SetPoint` is still recorded in `calls` and also kept in `_points` (same point replaced).
  - `GetPoint(i)`: with an index, `_points[i]`; with none, the last `SetPoint`'s arguments (AnotherHUD's behavior).
  - Backdrop colors keep AnotherHUD's names `_bgColor` / `_borderColor`; ported bar tests that read `_backdropColor` / `_backdropBorder` are rewritten to them (Task 4).
  - `SetFont` keeps AnotherHUD's `_refuse` and `false` return; `CreateFrame(_, name, parent)` keeps the parent.

- [ ] **Step 1: Write the failing tests** in `tests/test_fakes.lua`: `GetPoint(1)` answers the first anchor after two `SetPoint`s with different points while `GetPoint()` answers the last call; `ClearAllPoints` makes `GetNumPoints()` 0; `SetAtlas("x")` keeps `_atlas == "x"`; `fakes.input` is a function and its handle's `setTime(5)` makes `GetTime()` 5.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL, the rest pass.
- [ ] **Step 3: Merge the fakes** as listed (copy AnotherBars' code for the missing parts with its comments).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass (685+), 0 warnings.
- [ ] **Step 5: Commit** `test: fakes for the action bar tests`.

### Task 2: Core rules for modules on Blizzard's panels, rings storage

**Files:**
- Modify: `AnotherHUD/EditMode/Glue.lua` (`registerAll`), `AnotherHUD/Core/Modules.lua` (`canHide`, header comment: `system`, `group`), `AnotherHUD/Core/Core.lua` (`init`), `AnotherHUD/EditMode/Checklist.lua` (`entries`), `AnotherHUD/Core/DB.lua` (defaults, header comment), `.luacheckrc`
- Test: `tests/test_glue.lua`, `tests/test_modules.lua`, `tests/test_checklist.lua`, `tests/test_db.lua`, `tests/test_units.lua` (it already runs `Core.init`)

**Interfaces:**
- Produces:
  - `Glue.registerAll` skips every spec with `spec.system` (Blizzard's panel owns those; AnotherBars' `ownFrame` rule).
  - `Modules.canHide(spec)` is false for a spec with `spec.system` (no QoL Hide on a Blizzard bar panel).
  - `Core.init`, after `System.attachAll()`: every enabled spec with `spec.system` and a `create` gets `ns.Combat.after("create:" .. id, function() spec.create(spec) end)`; then, when `ns.Skin and ns.Skin.Procs`, `ns.Combat.after("procs", ns.Skin.Procs.start)`. (QoL system children have no `create`, so nothing changes for them.)
  - `Checklist.entries()` leaves out specs with `group == "actionbars"` (their on / off is the Action bars page, Plan 3).
  - `DB.defaults.rings = {}`; `DB.init` keeps a non-table `rings` from breaking (replaced by `{}`), as AnotherBars did. Comment: `rings[charName] = { list = { ring, ... } }` (Core/RingStore.lua).
  - `.luacheckrc` `read_globals` gains AnotherBars' extra globals except its own saved variables and slash names: `C_Container`, `C_Item`, `C_MountJournal`, `C_Spell`, `C_SpellBook`, `C_ToyBox`, `ClearCursor`, `ClearOverrideBindings`, `CreateFont`, `GetBindingAction`, `GetBindingName`, `GetCursorInfo`, `GetRealmName`, `GetTotemInfo`, `IsSpellKnown`, `PlayerHasToy`, `SetOverrideBindingClick`, `StaticPopup_Show` (only those luacheck asks for by Task 5's end; add here the ones Task 2's code needs, the rest with their files).

- [ ] **Step 1: Write the failing tests:**
  - `test_glue`: a spec with `system = { name = "ActionBar" }` and a `create` is enabled; after `Glue.registerAll(fakeLem)` its `create` did not run and `fakeLem` got no `AddFrame` for it.
  - `test_modules`: `canHide({ id = "bar1", frame = {}, system = { name = "ActionBar" } })` is false; `canHide({ id = "player", frame = {} })` stays true.
  - Core.init: with a system spec `bar1` (create counts calls) and `bar2` disabled in the profile, after `Core.init()` out of combat `bar1` created once, `bar2` not (Review Focus 3).
  - `test_checklist`: a spec with `group = "actionbars"` is not in `entries()`.
  - `test_db`: `DB.init(nil, nil)` gives `rings == {}`; `DB.init({ rings = 5 }, nil).rings` is `{}`; saved rings are kept.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** as under Interfaces.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Update `docs/DEVELOPMENT.md`** (module fields `system` / `group`, the three rules, `rings` in saved state) **and commit** `feat: core rules for modules on Blizzard's panels`.

### Task 3: Pure bar core and Look on the General skin and fonts

**Files:**
- Create (migrated from AnotherBars `Core/`): `AnotherHUD/Core/Art.lua`, `BarList.lua` (from `Bars.lua`), `Fade.lua`, `Grid.lua`, `Layout.lua`, `Reactive.lua`, `RingCatalog.lua`, `RingSlot.lua`, `RingStore.lua`, `Rings.lua`, `Totems.lua`, `Look.lua`
- Create (migrated tests): `tests/test_art.lua`, `test_barlist.lua`, `test_fade.lua`, `test_grid.lua`, `test_layout.lua`, `test_reactive.lua`, `test_ringcatalog.lua`, `test_ringslot.lua`, `test_ringstore.lua`, `test_rings.lua`, `test_totems.lua`, `test_look.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (these files after `Core/Fonts.lua` and before the first file that reads them; `Look.lua` after `Theme.lua` and `Fonts.lua`)
- Scratch (not committed): `<scratchpad>/migrate_bars.py`: copies a list of files from AnotherBars to AnotherHUD paths and applies the rename table. Tasks 4 and 5 run it on their own file lists.

**Interfaces:**
- Consumes: `Theme.barSkin(id)` (Plan 1), `Fonts.style(skin, face, outline, shadow)`, `UI.Settings.current(key)`.
- Produces (`Core/Look.lua`; every other function of AnotherBars' Look is kept as is):
  - `Look.wantedId() -> string`: the skin id the options page shows: `ns.UI.Settings.current("skin")` when `ns.UI.Settings` is loaded, else `ns.DB.profile().skin`; a label ("Modern") or id ("modern") both map to the id (lowercase); unknown or nil → `Theme.skinOrder[1]`.
  - `Look.skin() -> table`: `Theme.barSkin(id)` of the pinned id, else of the cached id; the cache is set from `wantedId()` on the first call and only changed by `Look.refresh()`.
  - `Look.refresh()`: re-reads `wantedId()` and the font options into the cache (Style calls it, Task 6).
  - `Look.pin(id|nil)`: as in AnotherBars.
  - `Look.style() -> table`: `ns.Fonts.style(Look.skin(), face, outline, shadow)` with face / outline / shadow from `UI.Settings.current("fontFace" | "fontOutline" | "fontShadow")` (cached like the skin; nil when Settings is not loaded → the skin font, Thin, no shadow).
  - `Look.font() -> string`: `Look.style().file`.
  - `Look.setFont(fs, size)`: `fs:SetFont(style.file, size, style.flags)`, the fallback file when that returns false (as `Fonts.apply`); sets shadow offset 1, -1 and color 0, 0, 0, 1 only when `style.shadow` is true, and otherwise leaves the font string's shadow alone (Blizzard's hotkey keeps its own).
  - `Look.fontKey() -> string`: one string per (skin id, font file, flags), for naming created font objects (Task 4's cooldown font).

- [ ] **Step 1: Write `migrate_bars.py`** (file list in, rename table applied, `\\` preserved, prints each file written) **and run it on this task's files.** The migrated tests are the failing tests of this task where they read the new Look (next step); the rest should pass as soon as the files load.
- [ ] **Step 2: Rewrite `tests/test_look.lua`'s skin tests for the new rules:** "skin comes from the profile, Classic when unknown" becomes: profile skin `"Classic"` (label) and `"classic"` (id) both give `Look.skin().id == "classic"`; unknown or nil gives `"modern"`; Blizzard gives `native == true` and `border == "native"`. Add: after the first `Look.skin()`, changing the profile skin does not change `Look.skin()` until `Look.refresh()` (Review Focus 1); `Look.pin("classic")` wins over the cache; `Look.setFont` on a font string with no font options set uses the skin's font and `"OUTLINE"` and leaves `_shadow` nil (Review Focus 4); with `fontShadow` true it sets the shadow; with `fontFace` set to a registered font name the file is that font's; a refused file falls back. (Load `Core/Fonts.lua` in these tests; stub `ns.UI.Settings.current` where a test needs page values.)
- [ ] **Step 3: Run** `lua tests/run.lua`. Expected: the Look tests above FAIL (old Look), the other migrated tests pass.
- [ ] **Step 4: Rewrite `Core/Look.lua`** as under Interfaces; keep AnotherBars' comments where the rule is unchanged.
- [ ] **Step 5: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 6: Commit** `feat: the action bars' pure core, Look on the General skin and fonts`.

### Task 4: The skin

**Files:**
- Create (migrated): `AnotherHUD/Skin/Art.lua`, `Autocast.lua`, `BarFrame.lua`, `Base.lua`, `Blizzard.lua`, `Button.lua`, `Draw.lua`, `Fade.lua`, `Glow.lua`, `ProcFlipbook.lua`, `Procs.lua`, `RingView.lua`, `TotemSlot.lua`
- Create (migrated tests): `tests/test_autocast.lua`, `test_barframe.lua`, `test_blizzard.lua`, `test_buttons.lua`, `test_procs.lua`, `test_ringview.lua`, `test_skin_art.lua`, `test_skin_fade.lua`, `test_totemslot.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (Skin files in AnotherBars' order, after the Task 3 files)

**Interfaces:**
- Consumes: `Look.setFont(fs, size)`, `Look.fontKey()`, `Look.font()` (Task 3); `Theme.textures.halo` (Plan 1).
- Produces: every `fs:SetFont(ns.Look.font(), size, "OUTLINE")` in the migrated Skin and UI files becomes `ns.Look.setFont(fs, size)`. `Skin/Draw.lua`'s cooldown font object is named `"AnotherHUDCooldown" .. size .. ns.Look.fontKey()` (it was `.. (plain and "" or skin.id)`): a font change makes a new object. Keep `plain` for the leather-and-game-font case, so that object stays Blizzard's own (read Draw.lua's comment and keep the rule).

- [ ] **Step 1: Run the migration** on this task's files, then replace the `SetFont` calls and the Draw.lua name as above; rewrite `_backdropColor` / `_backdropBorder` reads in the migrated tests to `_bgColor` / `_borderColor` (Task 1).
- [ ] **Step 2: Add the failing test** in `tests/test_buttons.lua`: with `fontFace` set to a second registered font, a skinned button's hotkey `_font[1]` is that font's file and its flags are `"OUTLINE"`; and in a Draw test: two different `fontKey`s give two different cooldown font object names.
- [ ] **Step 3: Run** `lua tests/run.lua`. Expected: only the two new tests FAIL if the replacement is not done yet; otherwise all pass. If a migrated test fails, find the cause (systematic-debugging); a fakes gap goes into `tests/fakes.lua` with a test in `test_fakes.lua`.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings (add the read_globals these files need).
- [ ] **Step 5: Commit** `feat: the action buttons' skin in AnotherHUD`.

### Task 5: Bar modules, rings windows, locale

**Files:**
- Create (migrated): `AnotherHUD/ActionBars/Common.lua`, `ActionBar.lua`, `Stance.lua`, `Pet.lua`, `Totem.lua`, `Blizzard.lua`, `Rings.lua`; `AnotherHUD/UI/RingButtons.lua`, `UI/RingPicker.lua`, `UI/RingSetup.lua`
- Create (migrated tests): `tests/test_barmodules.lua`, `test_blizzardbars.lua`, `test_ringbuttons.lua`, `test_ringmodule.lua`, `test_ringsetup.lua`, `test_totembar.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (ActionBars after Skin; UI ring files after `UI/Settings.lua`; all before `Core/Core.lua`), `AnotherHUD/Locales/deDE.lua` (AnotherBars' German entries under a `-- Action bars` comment; keys AnotherHUD already has keep AnotherHUD's text, so "Skin" → "Design" and "Text" → "Texte" on the bar panels; `"AnotherHUD: Rings"`), `tests/test_toc.lua` if it lists files, `.luacheckrc`
- Modify: `docs/DEVELOPMENT.md` (layout table: every new file; the rename table's id and global name changes), `docs/CHECKLIST.md` (client checks, all `UNVERIFIED` under the new names: each bar skinned in all five skins, padding 0 frame, fading, proc glow and Blizzard flipbook, pet autocast, totem bar box in Edit Mode, rings open / keys / setup window / picker, micro menu and bag bar Hide / Opacity, the bars' panels show no QoL Hide and the Edit Mode checklist shows no bar rows)

**Interfaces:**
- Consumes: Tasks 2-4.
- Produces: every bar module spec carries `group = "actionbars"` (set in `Common.define`, `Totem.lua`, `Blizzard.lua`'s `define`, `Rings.lua`); ids per the rename table; `system` specs in the new form. Plan 3's Action bars page lists modules by `group == "actionbars"` with `kind == "bar"` for the on / off boxes, as AnotherBars' page did with `kind == "bar"`.

- [ ] **Step 1: Run the migration** on this task's files (ids, systems, globals, L key per the rename table).
- [ ] **Step 2: Add the failing tests** in `tests/test_barmodules.lua`: the Pet Bar's module id is `petbar` and `ns.Modules.get("pet")` is not the Pet Bar; `bar1`'s spec has `system == { name = "ActionBar", index = "MainBar", indexEnum = "EditModeActionBarSystemIndices" }` and `group == "actionbars"`; every module defined by the ActionBars files has `group == "actionbars"`; and loading the whole `.toc` (`h.toc()`) defines both `pet` (unit frame) and `petbar` without a define error.
- [ ] **Step 3: Run** `lua tests/run.lua`. Expected: the new tests FAIL until the spec changes are in; migrated tests pass.
- [ ] **Step 4: Finish the spec changes; run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Update the docs** listed above **and commit** `feat: the action bars, totem bar and rings in AnotherHUD`.

### Task 6: Restyle on a page change

**Files:**
- Create: `AnotherHUD/ActionBars/Style.lua` (+ `.toc` after the other ActionBars files)
- Modify: `AnotherHUD/UI/Settings.lua` (`setAll`)
- Test: `tests/test_actionbars_style.lua`, `tests/test_settings.lua`
- Modify: `docs/DEVELOPMENT.md` (skin and fonts of the bars), `docs/CHECKLIST.md` (switching skins and fonts on the page restyles the bars; into / out of Blizzard asks for /reload)

**Interfaces:**
- Consumes: `Look.refresh`, `Look.pin`, `Look.skin`, `Look.wantedId` (Task 3); the relayout functions AnotherBars' `UI/Settings.setSkin` called (`Skin.Button.relayoutAll`, `Skin.Autocast.relayoutAll`, `Skin.TotemSlot.relayoutAll`, `UI.RingButtons.relayoutAll`, `UI.RingSetup.widgets.restyle`, `BarModules.Common.layoutAll`).
- Produces:
  - `ns.ActionBars.Style.changed(key) -> needsReload:boolean` for `key` in `skin`, `fontFace`, `fontOutline`, `fontShadow` (other keys: false, nothing done).
    - `skin`: `drawn = Look.skin()`; `Look.refresh()`; `wanted = Theme.barSkin(Look.wantedId())`. If `drawn.native ~= wanted.native` (true / nil compared as booleans): `Look.pin(drawn.id)`, `ns.Util.say(L["Type /reload to apply"])`, return true. Else `Look.pin(nil)` and restyle; return false.
    - font keys: `Look.refresh()` and restyle; return false.
    - restyle = `ns.Combat.after("bars:restyle", fn)` running the relayout list above (each guarded by existence), then `BarModules.Common.layoutAll()` (the edge width sets the padding-0 step).
  - `UI.Settings.setAll(key, value)`: after storing, calls `ns.ActionBars.Style.changed(key)` when `ns.ActionBars and ns.ActionBars.Style` exist (the Blizzard bar texture follow-up stays as it is).

- [ ] **Step 1: Write the failing tests** in `tests/test_actionbars_style.lua` (stub the relayout functions as counters; `ns.Combat.after` from `Core/Combat.lua` with the fakes' combat flag):
  - Modern → Classic: no reload, relayout ran once, `Look.skin().id == "classic"`.
  - Modern → Blizzard: returns true, one say line, `Look.skin().id == "modern"` (pinned), no relayout.
  - Modern → Blizzard → Modern: second call returns false, no say line, `Look.skin().id == "modern"`, pin cleared (Review Focus 2).
  - Blizzard → Classic at load in Blizzard: reload true, pinned Blizzard.
  - `fontFace` change in combat: no relayout until `PLAYER_REGEN_ENABLED`, then once (Review Focus 5).
  - `"barTexture"`: returns false, nothing ran.
  - In `tests/test_settings.lua`: `Settings.setAll("skin", "Classic")` calls `Style.changed("skin")` once.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: FAIL (no Style).
- [ ] **Step 3: Implement** `ActionBars/Style.lua` and the `setAll` call.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Update the docs** listed above **and commit** `feat: the action bars follow the page's skin and fonts`.

---

**Calls made in this plan (for the player):**
- Bar modules are not on the Edit Mode checklist; their on / off is the Action bars page (Plan 3).
- A unit frame's own skin or font change in Edit Mode does not move the bars; only the options page does (or a /reload when the Player frame's skin was the one shown).
- German "Skin" / "Text" on the bar panels become AnotherHUD's "Design" / "Texte".
- After this plan, until Plan 3: the bars are on with no page to turn one off, and `/abars` does not exist. Plan 3 adds both; the branch ships as one release.

---

## Result (built 2026-12-04)

All six tasks built, reviewed task by task, then one whole-branch review and one fix wave; 1014 tests, luacheck clean. Nothing was run in the client (checks are in `docs/CHECKLIST.md`).

Rulings that shape later plans:
- The bars in the native Blizzard skin keep Blizzard's own fonts (Button native path, ring number font, totem slot font): the General Font / Outline / Text shadow do not reach them there (AnotherBars v0.1.0 look kept).
- `UI/RingSetup.lua` (a settings window) keeps its raw `SetFont(..., "")` calls.
- `Glue.addFrame` / `removeFrame` were ported from AnotherBars (ring buttons need them); `Modules.canHide` is false for `group == "actionbars"`; `fakes.client` answers `GetTotemInfo`.
- Font options reach the bars through `Look.refreshFonts()` (never re-reads the skin); a skin change uses `Look.refresh()` and the pin / reload rule in `ActionBars/Style.lua`.

Carry-overs for Plan 3 (options page):
- Re-add the test "/abars rings opens the setup" (AnotherBars `tests/test_ringsetup.lua` ~241-248).
- The two totem toggle tests (`tests/test_totembar.lua` ~167-178) go through `Checklist.toggle`; switch them to the Action bars page's toggle.
- Until the page exists a player cannot create a first ring (the setup opens only from an empty ring's hint) and cannot turn a bar off.
- The Action bars page lists modules by `group == "actionbars"` with `kind == "bar"` for on / off boxes.

Carry-overs for Plan 4: `CLAUDE.md` (lines 3, 5, 32) and `README.md` line 3 still call AnotherBars a separate addon; `docs/BACKLOG.md` gets AnotherBars' rings-in-combat idea.

Deferred minors (none blocks): fakes `GetPoint()` after `ClearAllPoints`; no test for the `procs` queueing or a `spec.frame` guard in `Core.init`; `Look.setFont` repeats `Fonts.apply`'s fallback lines; `Look.pin` takes ids only; test cleanup leaks keyed cooldown font names between tests; `Style` tests miss the `layoutAll` deferral, the 5 relayout calls on the back-switch and `setAll("skin", "Blizzard")` ordering; the missing-getter fallback in `Look.setFont` is untested; `Look.refresh()` runs at once in combat (draw-time colour readers may mix palettes until combat ends).

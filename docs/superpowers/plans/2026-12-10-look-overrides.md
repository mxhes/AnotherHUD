# Look overrides Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Four look rows (Bar texture, Border, Background, Background opacity) in the options window and every frame's Edit Mode panel; frame pick > global rows > skin.

**Architecture:** A pure resolver `Core/LookRules.lua` lays a frame's pick, then the profile's global rows, over a skin table; the two skin lookups every frame uses (`Units.Base.skinOf`, `Look.skin`) call it. The options window renders the rows from `Core/OptionsPages.lua` (with a new slider row type).

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), plain-Lua test harness (`lua tests/run.lua`), `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-10-look-overrides-design.md` (art: `docs/mockups/15-look-overrides.html`, approved 2026-12-10).

## Global Constraints

- Values exactly: Bar texture `Follow skin` / `Smooth` / `Flat` / `Gloss` / `Blizzard`; Border `Follow skin` / `Rounded` / `Round` / `Bevel` / `Thin` / `None`; Background `Follow skin` / `Flat dark` / `Stone` / `None`; opacity 10..100 step 5, default 100. A frame's first value is `Follow look` instead of `Follow skin`.
- Precedence: frame pick > global row > skin. Defaults change no existing look. Opacity multiplies the fill alpha only.
- Border ids on the skin table: `rounded`, `round`, `bevel`, `thin`, `none` (`Look.edgeWidth("none") == 0`). Flat dark fill = { 0.063, 0.071, 0.086 }; Stone = `Theme.textures.rock`.
- Secret values untouched; no client calls at file load; Lua 5.1; new texts through `ns.L` with `Locales/deDE.lua`; option labels at most 24 characters with a tooltip; new `.lua` file in the `.toc` and `docs/DEVELOPMENT.md`; unconfirmed client APIs `UNVERIFIED (check in client)` plus `docs/CHECKLIST.md`.

## Review Focus

- A profile with no `look` table and existing saved `barTexture` values (Smooth, Blizzard) renders exactly as before.
- Changing the global border or background while frames sit on different skins: each frame keeps its own skin's colours and fonts, only the overridden part changes.
- Opacity 10 % on every skin, including Blizzard's stone art; borders, bars and text stay solid.
- Border `None` and Background `None` on each frame type (unit frame, cast bar, resource / XP bar, minimap, container, tooltip, action bars): no error, nothing draws at the edge, layout offsets use width 0.
- Picking the Blizzard skin no longer pins every frame's bar texture; going back to Modern shows Smooth again; a frame with its own pick keeps it.
- Reset to skin clears only the four global rows.

---

### Task 1: Resolver and derived palette

**Files:**
- Create: `AnotherHUD/Core/LookRules.lua`, `tests/test_look_rules.lua`
- Modify: `AnotherHUD/Core/Theme.lua` (`colorsOf`), `tests/test_theme.lua`, `AnotherHUD/AnotherHUD.toc` (after `Core/Theme.lua`'s dependents: after `Core/Look.lua`'s predecessor is fine, but before `Core/Look.lua`), `docs/DEVELOPMENT.md` layout row

**Interfaces:**
- Produces: `ns.LookRules.FOLLOW_SKIN`, `.FOLLOW`, `.textures`, `.borders`, `.backgrounds` (choice lists, first entry `Follow skin`), `.OPACITY = { min = 10, max = 100, step = 5 }`, `.defaults() -> { barTexture = "Follow skin", border = "Follow skin", background = "Follow skin", opacity = 100 }`, `.global() -> table` (`ns.DB.profile().look` filled with defaults; defaults when no profile), `.resolve(skin, frame) -> skin` where `frame` is nil or `{ barTexture, border, background, opacity }` (frame values `Follow look`, nil or opacity 100 follow), identity when nothing overrides, cached per combination, `.textureOf(frame, skin) -> name`, `.controls(d) -> { four controls }` writing defaults into `d` (`barTexture = "Follow look"`, `border = "Follow look"`, `background = "Follow look"`, `opacity = 100`; keys `barTexture`, `border`, `background`, `opacity`; opacity a slider with `OPACITY`); `Theme.colorsOf(skin)` returns a cached derived palette when `skin.fillColor` or `skin.fillAlpha` is set.

- [ ] **Step 1: Write failing tests.** `resolve(skin, nil)` with no global overrides returns `skin` itself (`rawequal`); global `border = "Bevel"` gives a skin with `border == "bevel"` and everything else unchanged, the original untouched; frame `border = "Thin"` beats global `Bevel`; frame `Follow look` falls to the global; `None` border gives `"none"`; background `Flat dark` -> `fillColor` { 0.063, 0.071, 0.086 } and `panelArt == false`; `Stone` -> `panelArt == Theme.textures.rock`; `None` -> `fillAlpha == 0`, `panelArt == false`; opacity 50 global -> `fillAlpha == 0.5`; frame opacity 100 follows, 70 wins; the same inputs return the same table (`rawequal`); `textureOf`: frame `Gloss` wins, `Follow look` + global `Flat` -> `Flat`, both follow -> `skin.barTexture`, then `"Smooth"`; `controls(d)` sets the four defaults and the opacity slider limits. Theme: `colorsOf` of a skin with `fillColor` returns a palette whose `panelTint` rgb is that colour and other fields equal the base palette's; with `fillAlpha = 0.5` the alpha halves; the same skin returns the same table twice; a skin without either returns the plain palette.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** `LookRules` (pure; `ns.DB` read only inside `global()`) and the `Theme.colorsOf` derivation (copy the palette, replace `panelTint` / scale `panelArtTint` alpha, cache by palette and the two fields).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: look rules`.

### Task 2: Wire the resolver into the skin lookups

**Files:**
- Modify: `AnotherHUD/Units/Base.lua` (`skinOf`, `Base.textureOf`, the two `opt(frame, "barTexture")` uses), `AnotherHUD/Core/Look.lua` (`Look.skin`), `AnotherHUD/Bars/Resource.lua:231`, `AnotherHUD/Bars/Tracking.lua` (texture reads, default), `AnotherHUD/Units/Settings.lua` (controls and default), `AnotherHUD/Bars/Tracking.lua` / `AnotherHUD/Map/Minimap.lua` (controls), `AnotherHUD/UI/Settings.lua` (`choicesOf`, Blizzard skin pick), tests: `tests/test_units_base.lua` (or the file holding `skinOf` tests), `tests/test_look.lua`, `tests/test_settings.lua`, `tests/test_tracking*.lua`

**Interfaces:**
- Consumes: `LookRules.resolve`, `.textureOf`, `.controls`.
- Produces: `Units.Base.skinOf(frame)` returns the resolved skin (frame options read through `opt(frame, key)`); `Units.Base.textureOf(frame)`; `Look.skin()` resolved with the global rows only; every module with a Skin control also has the four controls from `LookRules.controls(d)` in the same section (units, XP bar, minimap, resource bar via its player frame); the Blizzard skin pick no longer calls `setAll("barTexture", ...)`.

- [ ] **Step 1: Write failing tests.** A unit frame with option `border = "Bevel"` has `skinOf(frame).border == "bevel"` while a frame without it keeps its skin's; global `look.border = "Thin"` affects a frame at `Follow look` and not one at `Round`; `Base.textureOf` frame pick / global / skin (`Blizzard` skin -> `Blizzard`); `Look.skin().border` follows the global row; saved `barTexture = "Smooth"` and `"Blizzard"` stay explicit; `setAll("skin", "Blizzard")` writes no `barTexture` to frames and a frame at `Follow look` reads `Blizzard` through the skin, back on Modern it reads `Smooth`; every module with a Skin control lists the four new controls once; `Look.edgeWidth("none") == 0`.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** the wiring: `skinOf` builds `{ barTexture, border, background, opacity }` from the frame's options and calls `LookRules.resolve`; the bar layout calls pass `Base.textureOf(frame)`; `Look.skin()` resolves the barSkin result; replace the per-module `barTexture` dropdowns and defaults with `LookRules.controls(d)` (keeping the Skin control where it is); remove the Blizzard branch in `Settings.setAll`; `Settings.choicesOf("barTexture")` keeps `Theme.barTextureChoices` for the old callers.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: frames and bars follow the look rows`.

### Task 3: Global state, setLook / resetLook, repaint

**Files:**
- Modify: `AnotherHUD/Core/DB.lua` (profile default `look`), `AnotherHUD/UI/Settings.lua`, `AnotherHUD/ActionBars/Style.lua` (or the file holding `Style.changed`), `tests/test_db.lua`, `tests/test_settings.lua`, `tests/test_action_bars_style.lua` (or the matching file)

**Interfaces:**
- Produces: `Settings.look(key) -> value` (global value, default `Follow skin` / 100), `Settings.setLook(key, value) -> boolean` (validates against the `LookRules` lists and `OPACITY`; stores `ns.DB.profile().look[key]`; re-applies every module via `Combat.after` and `spec.apply`; calls `ns.ActionBars.Style.changed("look")` when present; `OptionsWindow.refresh`), `Settings.resetLook()` (clears the four rows, same repaint).

- [ ] **Step 1: Write failing tests.** An unknown value returns false and stores nothing; a valid one is stored in `profile.look`, a frame's `apply` ran, `Style.changed` got `"look"`; opacity 47 rounds to 45 and 5 clamps to 10; `resetLook` restores the defaults and leaves frames' own options alone; a new profile has no `look` table until a row is set and `Settings.look` still answers the defaults; profile switch reads that profile's rows.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** `Settings.look`, `setLook`, `resetLook` and the action bar restyle on key `"look"` (re-skin buttons and panels from `Look.skin()`; no `/reload`).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: setLook and resetLook`.

### Task 4: Options window rows (slider included)

**Files:**
- Modify: `AnotherHUD/Core/OptionsPages.lua`, `AnotherHUD/UI/OptionsWindow.lua`, `AnotherHUD/Core/Theme.lua` (`Theme.options` slider sizes), `tests/test_options_pages.lua`, `tests/test_options_window.lua`

**Interfaces:**
- Produces: row type `slider` (`{ type = "slider", id, label, tooltip, min, max, step, get, set }`) drawn by `MAKE.slider` (label left, a track with a thumb in the control column, the value as `NN%` to its right, left-drag and wheel set it, clicking the track jumps); the General page section `look` ("Frame look") after the text rows with dropdown rows `look:barTexture`, `look:border`, `look:background` (choices from `LookRules`, get / set through `Settings.look` / `setLook`), the slider `look:opacity` (10..100 step 5), and a button `look-reset` "Reset to skin" calling `Settings.resetLook`.

- [ ] **Step 1: Write failing tests.** General page lists the section and rows in this order; dropdown choices equal the spec lists; slider row get / set round-trip through `Settings`; `W.widget("look:opacity")` exists after `W.open()`, a drag to the end of the track sets 100 and to the start 10, the wheel moves one step, the value text shows `NN%`; `refresh()` re-reads after `setLook`; the reset button restores `Follow skin` everywhere and 100; the row labels are at most 24 characters.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** the section and `MAKE.slider` (the kit's `flat` / `text` / `line`, repaint with the look).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 5: Commit** `feat: frame look rows in the options window`.

### Task 5: Texts and docs

**Files:**
- Modify: `AnotherHUD/Locales/deDE.lua`, `README.md`, `CHANGELOG.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `docs/BACKLOG.md`, `docs/mockups/APPROVED.md` (section 15), `CLAUDE.md` status line

- [ ] **Step 1:** German text for every new string (section, row labels and tooltips, every value, "Reset to skin", `NN%`-free); README "Frame look" paragraph in plain language (precedence in one sentence); changelog bullet under `## Unreleased`; DEVELOPMENT (layout row for `Core/LookRules.lua`, a "Look overrides" section, `profile.look` in saved state); CHECKLIST (slider widget, 10 % opacity on every skin, Stone on Modern, None border / background on every frame type, container and tooltip follow the global rows, action bars restyle without reload, Blizzard pick no longer pins bar textures); BACKLOG (accent colour, bar colours, scale and text size, icon edge style, look presets, per-bar rows on the action bars); APPROVED section 15; CLAUDE status.
- [ ] **Step 2: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: PASS.
- [ ] **Step 3: Commit** `docs: look overrides`.

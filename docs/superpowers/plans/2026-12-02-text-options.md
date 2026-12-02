# Text options Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Font, Outline and Text shadow options per frame (Edit Mode) and for all frames at once (options page).

**Architecture:** A new `Core/Fonts.lua` owns the font list (built in the client, filled into one shared table), the pure style rule (`Fonts.style`) and the one client helper that sets a font string (`Fonts.apply`). Every `SetFont(..., "OUTLINE")` today goes through `Fonts.apply` with a style the module builds from its options. The options page generalizes `setSkin` to any key.

**Tech Stack:** Lua 5.1, WoW Forever client, LibEditMode 19 (dropdown `values` may be a function, `height` gives a scroll list: `Libs/LibEditMode/widgets/dropdown.lua:53-69`).

**Spec:** `docs/superpowers/specs/2026-12-02-text-options-design.md`

## Global Constraints

- Defaults keep today's look: `fontFace = "Skin font"`, `fontOutline = "Thin"`, `fontShadow = false`.
- Option keys: `fontFace`, `fontOutline`, `fontShadow`. Outline values `{ "None", "Thin", "Thick" }` → flags `""`, `"OUTLINE"`, `"THICKOUTLINE"`.
- Labels: "Font", "Outline", "Text shadow" (deDE "Schriftart", "Kontur", "Textschatten"); "Skin font" (deDE "Schrift des Skins"), "None"/"Thin"/"Thick" (deDE "Keine"/"Dünn"/"Dick"). Tooltips in English with German in `Locales/deDE.lua`.
- Shadow on: offset (1, -1), color (0, 0, 0, 1). Off: offset (0, 0), color (0, 0, 0, 0).
- A font the client refuses (`SetFont` returns false) or a saved name no longer in the list falls back to the skin font.
- Lua 5.1; `lua tests/run.lua` and `luacheck AnotherHUD` clean after every task. Client calls only inside functions.
- No Bold option; tooltip untouched.

## Review Focus

- A profile saved with a LibSharedMedia font whose addon is gone: reads as "Skin font", no error (Task 2 test).
- LibSharedMedia fonts registered after our ADDON_LOADED: list refreshed at PLAYER_LOGIN and frames re-applied (Task 5 test).
- Two names for one file (game font object pointing at Friz Quadrata): listed once (Task 1 test).
- Options page with frames that differ: shows the last page pick, else the first frame's (Task 5 test).
- Texts created before layout (fakes error on SetText before SetFont): creation still sets a font (Task 3 keeps the create-time SetFont through `Fonts.apply` with the default style).

---

### Task 1: Core/Fonts.lua (list, style, apply)

**Files:**
- Create: `AnotherHUD/Core/Fonts.lua` (after `Core/Theme.lua` in `AnotherHUD.toc`)
- Modify: `tests/fakes.lua` (FontString `SetShadowOffset` / `SetShadowColor` store `_shadow = { x, y, r, g, b, a }`; `SetFont` returns true unless `file` is in a fake `refusedFonts` set)
- Test: `tests/test_fonts.lua`; `docs/DEVELOPMENT.md` layout table

**Interfaces:**
- Produces:
  - `Fonts.SKIN = "Skin font"`; `Fonts.outlineChoices = { "None", "Thin", "Thick" }`; `Fonts.FLAGS = { None = "", Thin = "OUTLINE", Thick = "THICKOUTLINE" }`
  - `Fonts.names` (array, shared and filled in place; starts as `{ "Skin font", "Inter", "Inter SemiBold", "Friz Quadrata", "Arial Narrow", "Skurri", "Morpheus" }`), `Fonts.files` (name → file)
  - `Fonts.build(gameFiles, lsm) -> names, files` (pure): `gameFiles` an array of font file paths from game font objects, `lsm` a name → file table or nil. Order: Skin font, built-ins, game files not already listed (named through AnotherLedger's `FILE_NAMES` table, else the file's base name), LSM names sorted, skipping a file already listed.
  - `Fonts.refresh() -> changed:boolean` (client): reads `GetFont()` of AnotherLedger's `GAME_FONT_OBJECTS` and `LibStub("LibSharedMedia-3.0", true):HashTable("font")`, calls `build`, rewrites `Fonts.names` / `Fonts.files` in place.
  - `Fonts.style(skin, face, outline, shadow) -> { file, fallback, flags, shadow }` (pure): `fallback = ns.Theme.fontOf(skin)`; `file = Fonts.files[face]` or fallback; `flags = Fonts.FLAGS[outline]` or `"OUTLINE"`; `shadow = shadow == true`. Nil args give today's look.
  - `Fonts.apply(fs, style, size)`: `style` nil → `Fonts.style(nil)`; `SetFont(file, size, flags)`, on `== false` retry with `fallback`; then the shadow per Global Constraints.

Copy from AnotherLedger `UI/Fonts.lua` (same author): `BUILT_IN`, `GAME_FONT_OBJECTS`, `FILE_NAMES`, the LibStub lookup.

- [ ] **Step 1: Write failing tests** in `tests/test_fonts.lua`:
  - `style defaults are today's look`: `Fonts.style(T.skins.modern)` → `{ file = Inter-Regular path, fallback = same, flags = "OUTLINE", shadow = false }`; `Fonts.style(T.skins.forge).file == "Fonts\\FRIZQT__.TTF"`.
  - `style picks font, outline, shadow`: `Fonts.style(T.skins.modern, "Arial Narrow", "Thick", true)` → file `"Fonts\\ARIALN.TTF"`, flags `"THICKOUTLINE"`, shadow true; `"None"` → `""`; unknown face → fallback.
  - `build orders and dedupes`: `build({ "Fonts\\FRIZQT__.TTF", "Fonts\\2002.TTF" }, { Zed = "a.ttf", Alpha = "Fonts\\ARIALN.TTF", Beta = "b.ttf" })` → names end `..., "Morpheus", "2002", "Beta", "Zed"` (Friz and Arial not repeated).
  - `apply sets font and shadow`: fake fs; `Fonts.apply(fs, Fonts.style(T.skins.modern, nil, "None", true), 12)` → `fs._font == { inter, 12, "" }`, `fs._shadow == { 1, -1, 0, 0, 0, 1 }`; with shadow false → `{ 0, 0, 0, 0, 0, 0 }`.
  - `apply falls back when the client refuses`: `refusedFonts["b.ttf"]` set, style with file `b.ttf` → `fs._font[1] == fallback`.
- [ ] **Step 2:** `lua tests/run.lua` → new tests FAIL (Fonts missing).
- [ ] **Step 3:** Implement `Core/Fonts.lua`, `.toc` line, fakes, DEVELOPMENT layout row. `Fonts.refresh` and the `GetFont` / LibStub calls get `UNVERIFIED (check in client)`; add `read_globals` (`LibStub`) to `.luacheckrc` if missing.
- [ ] **Step 4:** `lua tests/run.lua` and `luacheck AnotherHUD` → all pass, 0 warnings.
- [ ] **Step 5:** Commit `feat: font list and text style helper`.

### Task 2: The three controls in every module with text

**Files:**
- Modify: `AnotherHUD/Core/Fonts.lua` (controls builder), `AnotherHUD/Units/Settings.lua` (Text builder), `AnotherHUD/Bars/Tracking.lua` (Text section), `AnotherHUD/Map/Minimap.lua` (Look section), `AnotherHUD/EditMode/Panel.lua` (`dropdownValues`), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_fonts.lua`, `tests/test_unit_settings.lua`, `tests/test_panel.lua`, `tests/test_options.lua`

**Interfaces:**
- Consumes: `Fonts.names`, `Fonts.outlineChoices`, `Fonts.SKIN`.
- Produces: `Fonts.controls(d) -> { fontFace dropdown, fontOutline dropdown, fontShadow checkbox }`, writes `d.fontFace, d.fontOutline, d.fontShadow = "Skin font", "Thin", false`. The fontFace control's `values` IS `Fonts.names` (not a copy) and has `live = true`.
- Panel: a `live` dropdown passes `values` as a function building `{ text, value }` from the current list on each open, plus `height = 300` (scroll).

- [ ] **Step 1: Failing tests:**
  - unit settings: a module built with `{ "Text" }` has controls `fontFace`, `fontOutline`, `fontShadow` right after `fontSize`, defaults as above; Tracking's Text section ends with them; Minimap's Look section ends with them.
  - options: saved `fontFace = "Gone Font"` → `Options.get` returns `"Skin font"`; `Options.set(id, "fontFace", "Arial Narrow")` accepted; after a name is appended to `Fonts.names` in place, `Options.set` with it is accepted.
  - panel: the fontFace setting's `values` is a function; calling it after `Fonts.names` grew returns the new entry; `height == 300`; other dropdowns still get a table.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement; labels / tooltips per Global Constraints ("Font of the texts on the frame.", "Dark edge around the letters.", "A soft shadow under the texts."), German in deDE.
- [ ] **Step 4:** Tests + luacheck pass.
- [ ] **Step 5:** Commit `feat: font, outline and shadow settings per frame`.

### Task 3: Unit frame parts use the style

**Files:**
- Modify: `AnotherHUD/Units/Base.lua` (layout ~564-605: build style once, pass `text = style` to ring, bars, cast, auras; export `Base.textStyleOf(frame)`), `Units/Parts/Bars.lua` (:26, :108), `Units/Parts/Ring.lua` (:61, :106), `Units/Parts/CastBar.lua` (:33, :205-206), `Units/Parts/Auras.lua` (:57, :88-89, `placeIcon` takes the style instead of a font file; :127, :292 pass `self.text`)
- Test: `tests/test_unit_parts.lua`, `tests/test_unit_cast.lua`, `tests/test_unit_base.lua`

**Interfaces:**
- Consumes: `Fonts.style`, `Fonts.apply`.
- Produces: `Base.textStyleOf(frame) -> style` = `Fonts.style(skinOf(frame), opt(frame,"fontFace"), opt(frame,"fontOutline"), opt(frame,"fontShadow"))`. Part `layout` opts take `text` (style); missing → `Fonts.style(skin)`. Create-time font strings call `Fonts.apply(fs, nil, size)`.

- [ ] **Step 1: Failing tests:** a Target frame with `fontOutline = "Thick"`, `fontShadow = true`, `fontFace = "Arial Narrow"` after layout: name, health, power texts, level badge, cast name / time, an aura sample's time and count all have `_font[1] == "Fonts\\ARIALN.TTF"`, `_font[3] == "THICKOUTLINE"`, `_shadow[1] == 1`. Default frame: `_font[3] == "OUTLINE"`, `_shadow` alpha 0. Existing `test_unit_cast.lua:175` still passes.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Replace each `SetFont` site; no other behaviour change.
- [ ] **Step 4:** Tests + luacheck pass; `grep -rn '"OUTLINE"' AnotherHUD/Units` → none.
- [ ] **Step 5:** Commit `feat: unit frame texts follow the text options`.

### Task 4: Resource, XP / Reputation, minimap texts

**Files:**
- Modify: `AnotherHUD/Bars/Segments.lua` (:33, :132; `layout` opts take `text`), `Bars/Resource.lua` (:224 passes `text = ns.Units.Base.textStyleOf(pframe)`), `Bars/Tracking.lua` (:251, :312; style from its own options), `Map/Minimap.lua` (:240-246, :286; style from its options; `c:place(x, y, skin, style)` at :449), `Map/Container.lua` (:54, :75 `place(x, y, skin, style)` stores `self.text`, :283)
- Test: `tests/test_segments.lua`, `tests/test_resource.lua`, `tests/test_tracking.lua`, `tests/test_minimap.lua`, `tests/test_minimap_container.lua`

**Interfaces:**
- Consumes: `Fonts.style`, `Fonts.apply`, `Base.textStyleOf`.

- [ ] **Step 1: Failing tests:** Player `fontOutline = "None"` → resource timer `_font[3] == ""`; Tracking `fontShadow = true` → row text `_shadow[1] == 1`; Minimap `fontFace = "Morpheus"` → zone, clock, coords and container empty text `_font[1] == "Fonts\\MORPHEUS.ttf"`.
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Tests + luacheck pass; `grep -rn '"OUTLINE"' AnotherHUD --include=*.lua | grep -v Libs` → only `Core/Fonts.lua`.
- [ ] **Step 5:** Commit `feat: bar and minimap texts follow the text options`.

### Task 5: Options page and start-up

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Core/Core.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_settings.lua`, `tests/test_modules.lua` (or a new core test if Core has none)

**Interfaces:**
- Produces: `Settings.current(key)` / `Settings.setAll(key, value) -> boolean` generalizing `currentSkin` / `setSkin` (kept as wrappers): modules are those whose `defaults[key] ~= nil`; the page pick is remembered in `ns.DB.profile()[key]`; values checked against the control's values (dropdown) or `type(value) == "boolean"` (checkbox). `Settings.register()` adds `ANOTHERHUD_FONT` (dropdown over `Fonts.names`, label "Font"), `ANOTHERHUD_OUTLINE` (dropdown over `Fonts.outlineChoices`), `ANOTHERHUD_SHADOW` (`api.CreateCheckbox`, `types.Boolean`), tooltips ending "of all frames." as Skin's does.
- Core: `Fonts.refresh()` first thing in `Core.init` (before register); a PLAYER_LOGIN handler calls `Fonts.refresh()` and, when it returns true, runs `spec.apply(spec)` for each module whose defaults have `fontFace`.

- [ ] **Step 1: Failing tests:** `setAll("fontOutline", "Thick")` sets every module with that default and returns true; `setAll("fontOutline", "Bold")` false; `setAll("fontShadow", true)` sets all; `setAll("fontFace", "Nope")` false; `current("fontFace")` after one frame changed in Edit Mode returns the last page pick, with none the first module's value; skin tests unchanged. PLAYER_LOGIN with a list that grew re-applies the font modules (count applies).
- [ ] **Step 2:** Run → FAIL.
- [ ] **Step 3:** Implement. `CreateCheckbox` / `VarType.Boolean` on Forever: `UNVERIFIED (check in client)` + CHECKLIST line.
- [ ] **Step 4:** Tests + luacheck pass.
- [ ] **Step 5:** Commit `feat: text options for all frames on the options page`.

### Task 6: Docs

**Files:** `README.md` (text options for players), `docs/DEVELOPMENT.md` (Fonts module, `text` style opt in parts, live dropdowns), `docs/CHECKLIST.md` (font list in client, LibSharedMedia fonts, refused font fallback, shadow look, options page checkbox, Edit Mode scroll list), `CHANGELOG.md` (one bullet), `CLAUDE.md` status line.

- [ ] **Step 1:** Write the doc changes.
- [ ] **Step 2:** `lua tests/run.lua` (CHECKLIST / toc tests) pass.
- [ ] **Step 3:** Commit `docs: text options`.

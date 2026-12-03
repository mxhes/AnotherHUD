# Modern Skin (AnotherHUD) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A fourth skin, Modern, in AnotherHUD: Polaris colors, Inter, a 1 px rounded edge and 2 px rings, picked per frame like the other skins.

**Architecture:** Each `Theme.skins` entry names a palette and a font. Pure lookups `Theme.colorsOf(skin)`, `Theme.fontOf(skin)` and `Theme.ringShades(skin)` replace direct reads of `Theme.colors` / `Theme.fonts.file` / border-derived ring shades in every skinned part. A one-time profile migration keeps old profiles on Classic while Modern becomes the default.

**Tech Stack:** Lua 5.1 (WoW Forever, Interface 16001), plain-Lua tests (`lua tests/run.lua`), luacheck.

**Spec:** `docs/superpowers/specs/2026-11-29-modern-skin-design.md`; approved art `docs/mockups/8-modern.html`, `docs/mockups/APPROVED.md` §8. AnotherBars gets its own plan after this one lands.

## Global Constraints

- Polaris (hex): panelTint `1c2234`, panelBorder `3a4566`, gold `e6ba66`, goldLine `5f6f99`, divider `2e3650`, hint `9aa8bd`, buttonFill `232a40`, buttonEdge `2e3650`, buttonEdgeHover `80d1ff`, inputFill `161b2a`, tipTitle `e6ba66`, tipLabel `ccbd9e`; every other key as leather.
- Modern: border `rounded` (Ledger's `Rounded.tga`, backdrop edge 8, inset 1, edge width 1), ring shades `{ 1, 1 }`, buttons `flat`, lines `plain`, font `Interface\\AddOns\\AnotherHUD\\Media\\Fonts\\Inter-Regular.ttf`.
- Classic / Forge / Slate: palette `leather` (today's `Theme.colors`, the same table), font `Fonts\\FRIZQT__.TTF`. Their look must not change.
- Unchanged by any skin: `Theme.unitColors`, `resourceColors`, `trackingColors`, `minimapZoneColors`, bar textures.
- Skin choices in every Skin dropdown, in this order: `Modern`, `Classic`, `Forge`, `Slate`. Default `Modern`; profiles saved before this change keep `Classic` where they had no skin stored.
- Lua 5.1 code; secret values never touched by arithmetic; secure frames only out of combat (existing `ns.Combat.after` paths); texts via `ns.L`.
- Each commit: `lua tests/run.lua` passes and `luacheck AnotherHUD` is clean.
- Branch `feat/modern-skin` off `main`; one pull request at the end.

## Review Focus

1. A frame switched Modern -> Classic (or back) at runtime repaints everything (panel, ring, badges, role, dividers, cast icon edge, fonts); no Polaris color survives on a Classic frame. Tests in Tasks 2 and 3.
2. `Theme.setColor` on a leather key changes leather only; the Polaris palette is its own table. Test in Task 1.
3. Round minimap in Modern: the map mask inset equals the 2 px ring, not the 1 px panel edge. Test in Task 3.
4. Migration: an old profile with no stored skin reads Classic; one that stored `Forge` stays Forge; a profile made after the upgrade reads Modern; running init twice changes nothing. Tests in Task 4.
5. Elite / rare-elite rings and badges on a Modern frame use the Polaris amber, normal rings the Polaris border. Test in Task 2.

---

### Task 1: Theme palettes, fonts and the Modern skin

**Files:**
- Modify: `AnotherHUD/Core/Theme.lua`, `AnotherHUD/Core/UnitLayout.lua:9-13`
- Create: `AnotherHUD/Media/Skins/Rounded.tga`, `AnotherHUD/Media/Fonts/Inter-Regular.ttf`, `AnotherHUD/Media/Fonts/Inter-SemiBold.ttf`, `AnotherHUD/Media/Fonts/Inter-LICENSE.txt` (copied from `D:\GitRepos\AnotherLedger\AnotherLedger\Media\Skins` and `...\Media\Fonts`)
- Test: `tests/test_theme.lua`, `tests/test_unit_layout.lua`
- Also: commit the approved spec, mockup page and kit changes (`docs/superpowers/specs/2026-11-29-modern-skin-design.md`, this plan, `docs/mockups/*`) in this task's commit.

**Interfaces:**
- Produces:
  - `Theme.palettes.leather` (== `Theme.colors`, same table), `Theme.palettes.polaris` (own table, all keys of leather).
  - `Theme.fontFiles = { game = "Fonts\\FRIZQT__.TTF", inter = ".../Inter-Regular.ttf", interSemiBold = ".../Inter-SemiBold.ttf" }`; `Theme.fonts.file` stays `fontFiles.game`.
  - `Theme.skins.modern = { id = "modern", label = "Modern", border = "rounded", ringShades = { 1, 1 }, buttons = "flat", lines = "plain", listBox = false, palette = "polaris", font = Theme.fontFiles.inter }`; classic / forge / slate gain `palette = "leather"`, `font = Theme.fontFiles.game`.
  - `Theme.skinOrder = { "modern", "classic", "forge", "slate" }`; `Theme.skinChoices = { "Modern", "Classic", "Forge", "Slate" }` (the dropdown values); `Theme.skinParts.border` gains `"rounded"`.
  - `Theme.colorsOf(skin) -> table` (palette of the skin; leather for nil / unknown).
  - `Theme.fontOf(skin) -> string` (skin.font; game font for nil / missing).
  - `Theme.ringShades(skin) -> { number }` (skin.ringShades if set; `Theme.ringRoundShades` for border `round`; else the `edgeRects` shades; nil skin = Classic).
  - `Theme.textures.skinRounded`; `Theme.sizes.roundedEdge = 8`, `Theme.sizes.roundedInset = 1`; `Theme.backdropSpec("rounded")` uses them (as Ledger's `Theme.lua:653-657`); `Theme.edgeRects("rounded")` returns `{}`.
  - `UnitLayout.edgeWidth("rounded") == 1`.

- [ ] **Step 1: Write the failing tests** in `tests/test_theme.lua` (replace "theme has the three skins" with four):

```lua
h.test("theme has four skins, Modern first", function()
  local Theme = load().Theme
  h.eq(Theme.skinOrder, { "modern", "classic", "forge", "slate" })
  h.eq(Theme.skinChoices, { "Modern", "Classic", "Forge", "Slate" })
  h.eq(Theme.skins.modern.border, "rounded")
  h.eq(Theme.skins.modern.lines, "plain")
  h.eq(Theme.skins.modern.buttons, "flat")
end)

h.test("colorsOf: Polaris for Modern, leather otherwise", function()
  local Theme = load().Theme
  h.eq(Theme.colorToHex(Theme.colorsOf(Theme.skins.modern).panelTint), "1c2234")
  h.eq(Theme.colorToHex(Theme.colorsOf(Theme.skins.modern).panelBorder), "3a4566")
  h.eq(Theme.colorToHex(Theme.colorsOf(Theme.skins.modern).gold), "e6ba66")
  h.eq(Theme.colorToHex(Theme.colorsOf(Theme.skins.modern).buttonEdgeHover), "80d1ff")
  h.eq(rawequal(Theme.colorsOf(Theme.skins.classic), Theme.colors), true) -- same table
  h.eq(rawequal(Theme.colorsOf(nil), Theme.colors), true)
  h.eq(rawequal(Theme.colorsOf({ palette = "nope" }), Theme.colors), true)
  for k in pairs(Theme.colors) do h.eq(type(Theme.colorsOf(Theme.skins.modern)[k]), "table", k) end
end)

h.test("setColor changes leather only", function()
  local Theme = load().Theme
  Theme.setColor("panelTint", "ff0000")
  h.eq(Theme.colorToHex(Theme.colorsOf(Theme.skins.modern).panelTint), "1c2234")
end)

h.test("fontOf and ringShades", function()
  local Theme = load().Theme
  h.eq(Theme.fontOf(Theme.skins.modern), "Interface\\AddOns\\AnotherHUD\\Media\\Fonts\\Inter-Regular.ttf")
  h.eq(Theme.fontOf(Theme.skins.forge), "Fonts\\FRIZQT__.TTF")
  h.eq(Theme.fontOf(nil), "Fonts\\FRIZQT__.TTF")
  h.eq(Theme.ringShades(Theme.skins.modern), { 1, 1 })
  h.eq(Theme.ringShades(Theme.skins.classic), Theme.ringRoundShades)
  h.eq(Theme.ringShades(Theme.skins.slate), { 0.2, 1 })
  h.eq(Theme.ringShades(nil), Theme.ringRoundShades)
end)

h.test("rounded border: Ledger's strip, one line wide", function()
  local Theme = load().Theme
  local b = Theme.backdropSpec("rounded")
  h.eq(b.edgeFile, Theme.textures.skinRounded)
  h.eq(b.edgeSize, 8)
  h.eq(b.insets.left, 1)
  h.eq(#Theme.edgeRects("rounded"), 0)
end)

h.test("Polaris texts read on the Polaris panel", function()
  local Theme = load().Theme
  local c = Theme.colorsOf(Theme.skins.modern)
  local p = c.panelTint
  for _, k in ipairs({ "ink", "gold", "hint" }) do
    h.eq(Theme.contrast(c[k][1], c[k][2], c[k][3], p[1], p[2], p[3]) >= 4.5, true, k)
  end
end)
```

In `tests/test_unit_layout.lua`: `h.eq(UnitLayout.edgeWidth("rounded"), 1)`.

- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: the new tests FAIL (`skinOrder` mismatch, `colorsOf` nil).
- [ ] **Step 3: Implement** the Interfaces above in `Core/Theme.lua` (Polaris built as a copy of leather with the Global Constraints overrides, via `hexToRGB`) and the `rounded` case in `UnitLayout.edgeWidth`; copy the media files. Update the Theme file's header comment ("color presets left out" -> palettes per skin).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass, no warnings.
- [ ] **Step 5: Commit** `feat: Modern skin theme (Polaris palette, Inter, rounded edge)` (plus the docs / mockups listed above).

---

### Task 2: Unit frame parts follow the skin's palette and font

**Files:**
- Modify: `AnotherHUD/Units/Parts/Panel.lua`, `Ring.lua`, `Role.lua`, `Bars.lua`, `CastBar.lua`, `Auras.lua`; `AnotherHUD/Core/UnitColor.lua:50-57`; `AnotherHUD/Units/Base.lua:199-270, 549-575`
- Test: `tests/test_panel.lua`, `tests/test_unit_parts.lua`, `tests/test_unit_rules.lua`, `tests/test_unit_cast.lua`

**Interfaces:**
- Consumes: `Theme.colorsOf`, `Theme.fontOf`, `Theme.ringShades` (Task 1).
- Produces:
  - `UnitColor.ring(classification, colors) -> ringColor, badgeColor`; `colors` defaults to `Theme.colors`; elite / worldboss `colors.gold`, rare-elite badge `colors.gold`, normal `colors.panelBorder`, rare `Theme.unitColors.rare`.
  - `Ring.shadesOf(skin)` (now takes the skin table, delegates to `Theme.ringShades`); Badge and Role call it with the skin.
  - Parts keep the skin from their last `layout` (`self.skin`) and paint with `Theme.colorsOf(self.skin)` / `Theme.fontOf(self.skin)`: Panel (fill, border), Ring (badge fill, level number gold, default ring color, level font), Role (fill, line color), Bars (divider via `lineColors(lines, colors.goldLine, colors.panelTint)`, texts font), CastBar (icon edge, texts font), Auras (buff edge, time / count font; `Auras:layout(opts)` gains `opts.skin`).
  - Base passes `ns.UnitColor.ring(class, ns.Theme.colorsOf(skinOf(frame)))` and `skin = skin` to `frame.auras:layout`.

- [ ] **Step 1: Write the failing tests** (with the existing fakes; texture fakes record `SetVertexColor`, backdrop fakes record colors, font strings record `SetFont`):
  - `test_panel.lua` "Modern panel: Polaris fill and border, rounded strip": `Panel:layout({ skin = Theme.skins.modern })` -> backdrop edge file `skinRounded`, backdrop color `1c2234`, border color `3a4566`; then `layout({ skin = Theme.skins.classic })` -> leather `panelTint` / `panelBorder`, tooltip edge (Review Focus 1).
  - `test_unit_parts.lua` "Modern ring: two lines, amber level, Inter": `Ring:layout(L, { skin = modern })` shows 2 line discs, badge fill `1c2234`, level text color `e6ba66`, level font Inter; relayout with Classic -> 4 lines, leather fill, game font.
  - `test_unit_parts.lua` "Modern role badge and bar divider": Role lines 2 tinted from `3a4566`, fill `1c2234`; Bars divider color = `Theme.lineColors("plain", polaris.goldLine, polaris.panelTint)`, bar texts font Inter.
  - `test_unit_cast.lua` "Modern cast bar": icon edge `3a4566`, name / time font Inter.
  - `test_unit_rules.lua` "ring colors from the given palette": `UnitColor.ring("elite", polaris)` -> `polaris.gold, polaris.gold`; `("rareelite", polaris)` -> `unitColors.rare, polaris.gold`; `(nil, polaris)` -> `polaris.panelBorder` twice; `("elite")` -> leather gold (Review Focus 5).
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the Interfaces above; `Ring:setColors(nil)` falls back to the current skin's `panelBorder`.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass.
- [ ] **Step 5: Commit** `feat: unit frames paint with their skin's colors and font`.

---

### Task 3: Resource, XP / Reputation and minimap follow the skin

**Files:**
- Modify: `AnotherHUD/Bars/Segments.lua`, `AnotherHUD/Bars/Tracking.lua`, `AnotherHUD/Map/Badge.lua`, `AnotherHUD/Map/Corner.lua`, `AnotherHUD/Map/Container.lua`, `AnotherHUD/Map/Minimap.lua:233-293, 478-491`
- Test: `tests/test_segments.lua`, `tests/test_tracking.lua`, `tests/test_minimap_badge.lua`, `tests/test_minimap_container.lua`, `tests/test_minimap.lua`

**Interfaces:**
- Consumes: Task 1 lookups; `Ring.shadesOf(skin)` (Task 2).
- Produces:
  - Segments / Tracking: dividers from the skin palette's `goldLine` / `panelTint`; timer and row texts in `Theme.fontOf(skin)`.
  - `Badge:layout(size, skin)`: lines from `Ring.shadesOf(skin)` in `colorsOf(skin).panelBorder`, fill `panelTint`, icon default and glow `gold` of the palette. Corner and Container pass their skin (already do).
  - Minimap: zone / clock / coordinate texts in `fontOf(skin)` (colors unchanged: zone PvP color, clock `ink`, coords `coords`); `spec.edge` on Round = `#Theme.ringShades(skin)`, on Square = `UnitLayout.edgeWidth(skin.border)`.

- [ ] **Step 1: Write the failing tests:**
  - `test_segments.lua` "Modern dividers and font": dividers tinted `Theme.lineColors("plain", polaris.goldLine, polaris.panelTint)`, timer font Inter; Classic again -> gold lines, game font.
  - `test_tracking.lua` "Modern rows": row text font Inter, divider Polaris plain.
  - `test_minimap_badge.lua` "Modern badge": 2 lines from `3a4566`, fill `1c2234`, icon `e6ba66`.
  - `test_minimap.lua` "Round Modern map insets by the ring": with skin Modern and shape Round, `spec.edge == 2`; Square Modern `== 1` (Review Focus 3); zone text font Inter.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement** the Interfaces above.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass.
- [ ] **Step 5: Commit** `feat: resource, XP and minimap follow the Modern skin`.

---

### Task 4: Modern in the Skin choices, default for new profiles

**Files:**
- Modify: `AnotherHUD/Units/Settings.lua:67-71`, `AnotherHUD/Bars/Tracking.lua:380-393`, `AnotherHUD/Map/Minimap.lua:568-576`, `AnotherHUD/Core/DB.lua`, `AnotherHUD/Core/Core.lua:8-10`
- Test: `tests/test_db.lua`, `tests/test_unit_settings.lua`, `tests/test_tracking.lua`, `tests/test_minimap.lua`

**Interfaces:**
- Consumes: `Theme.skinChoices` (Task 1), `Modules.list()`.
- Produces:
  - Every Skin dropdown: values `ns.Theme.skinChoices`, default `"Modern"`.
  - `DB.defaults.version = 2`. `DB.keepClassic(db, ids)`: for each profile in `db.profiles`, for each id in `ids`, sets `modules[id].skin = "Classic"` when nil (creating `modules[id]`), then `db.version = 2`; does nothing when `db.version >= 2`.
  - `Core.init`: after `DB.init`, calls `ns.DB.keepClassic(ns.db, ids)` with the ids of `Modules.list()` whose `defaults.skin ~= nil`.

- [ ] **Step 1: Write the failing tests** in `tests/test_db.lua`:

```lua
h.test("keepClassic: old profiles keep Classic, chosen skins stay", function()
  local DB = load().DB
  local db = DB.init({ version = 1, profiles = { Default = { modules = { target = { skin = "Forge" } } } } }, nil)
  DB.keepClassic(db, { "player", "target", "minimap" })
  h.eq(db.profiles.Default.modules.player.skin, "Classic")
  h.eq(db.profiles.Default.modules.target.skin, "Forge")
  h.eq(db.profiles.Default.modules.minimap.skin, "Classic")
  h.eq(db.version, 2)
end)

h.test("keepClassic: a new install and a second run change nothing", function()
  local DB = load().DB
  local db = DB.init(nil, nil)
  h.eq(db.version, 2)
  DB.keepClassic(db, { "player" })
  h.eq(db.profiles.Default.modules.player, nil)
  local old = DB.init({ version = 1, profiles = { Default = { modules = {} } } }, nil)
  DB.keepClassic(old, { "player" })
  old.profiles.Default.modules.player.skin = "Modern"
  DB.keepClassic(old, { "player" })
  h.eq(old.profiles.Default.modules.player.skin, "Modern")
end)
```

  In `test_unit_settings.lua`, `test_tracking.lua`, `test_minimap.lua`: the Skin control's values equal `Theme.skinChoices` and the default is `"Modern"`; `Options.get(id, "skin")` on an empty profile is `"Modern"`; a profile created after migration (new name) reads `"Modern"` (Review Focus 4).
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement** the Interfaces above; the DB header comment notes version 2 and the migration.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass.
- [ ] **Step 5: Commit** `feat: Modern skin choice, default for new profiles`.

---

### Task 5: Docs and client checks

**Files:**
- Modify: `README.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `CHANGELOG.md`, `CLAUDE.md` (status line), `Locales/deDE.lua` only if a new player-visible string appeared (the label "Modern" is the same in German).

- [ ] **Step 1:** README: the four skins with Modern described in player words (navy look with the font of AnotherLedger's Modern skin, default for new profiles, older profiles keep their look). No paths, API names or pixel sizes.
- [ ] **Step 2:** DEVELOPMENT: palettes per skin, `colorsOf` / `fontOf` / `ringShades`, the rule "parts paint from their skin, never from `Theme.colors` directly", DB version 2 and `keepClassic`, the new media files and Inter's license.
- [ ] **Step 3:** CHECKLIST (client): the Rounded edge on unit frames, cast bar, resource and XP bars and the minimap at UI scale 1 and 0.64; Inter on all frame texts (FontString with an addon .ttf); 2 px rings on portrait, badges, role and round minimap (mask meets the ring); a Modern Player next to a Classic Target; an old profile keeps Classic after the update. Add an `UNVERIFIED (check in client)` comment where `SetFont` first uses the Inter file.
- [ ] **Step 4:** CHANGELOG: one bullet, "New Modern skin (navy, flat, AnotherLedger's look); new profiles start with it."
- [ ] **Step 5: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass.
- [ ] **Step 6: Commit** `docs: Modern skin`; open the pull request with `gh pr create` (body ends with the Claude Code line).

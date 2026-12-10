# Setup skin preview Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Step 1 of the setup window shows each skin as a small unit frame in that skin and a larger preview of the picked skin (Player frame with cast bar, Target frame, three action buttons, minimap corner); step 3's option rows no longer overflow.

**Architecture:** A pure `Theme.skinPreview(label)` returns the real skin table, its palette and bar texture; `UI/SetupWizard.lua` draws mini frames from it with the existing `Units.Parts.Panel` (same border code as the real frames), so the preview is the real skin, not a lookalike.

**Tech Stack:** Lua 5.1, plain-Lua tests (`lua tests/run.lua`), `luacheck AnotherHUD`.

**Spec:** mockup `docs/mockups/16-setup-skin-preview.html` (approved 2026-12-10; this plan is the design: small change, no separate spec). The step 3 row-height fix is already committed (`rowHeightTall = 66`). Branch `fix/setup-wizard-layout`.

## Global Constraints

- Art is exactly mockup 16: five cards (Modern, Classic, Forge, Slate, Blizzard), each a mini frame (border, ring, health bar green, power bar blue) plus the label; below, one preview panel of the picked skin: Player frame (name, value, health, power) with a cast bar, Target frame (red health), three buttons, minimap corner (round for Round-border skins, rounded square for Modern).
- Window stays 560 x 380; everything fits in the 314 px body; the note line under the preview stays one line.
- The preview follows `Settings.current("skin")`; clicking a card still calls `Settings.setAll("skin", label)`.
- Client calls only inside functions; Lua 5.1; new `L[...]` texts in `Locales/deDE.lua`; the skin tables and palettes are read, never changed.
- Update README (one sentence), CHANGELOG (`## Unreleased`), DEVELOPMENT, CHECKLIST, `docs/mockups/APPROVED.md` section 16 in the same change.

## Review Focus

- A skin label that is unknown (nil, "Foo"): preview falls back to Modern, no error.
- Picking cards fast: the preview always shows the last pick; no leftover frames or textures piling up (the panel is built once and repainted).
- Blizzard (stone art, ring art) and a skin with `border = "none"` (look rows) draw without error.
- Step 1 revisited with Back: preview shows the current skin, not the first one.

---

### Task 1: `Theme.skinPreview`

**Files:**
- Modify: `AnotherHUD/Core/Theme.lua` (after `Theme.skinSwatches`)
- Test: `tests/test_theme.lua`

**Interfaces:**
- Produces: `Theme.skinPreview(label: string|nil) -> { skin, colors, texture, round }`: `skin` = `Theme.skins[id]` (Modern when label unknown/nil, ids lower-case of the label), `colors = Theme.colorsOf(skin)`, `texture` = `Theme.barTextures[skin.barTexture or "Smooth"]`, `round` = `skin.border == "round"` (map and ring shape). Also `Theme.setup.preview = { height = 104, frameW = 170, frameH = 44, cardFrameH = 30 }`.

- [ ] **Step 1: Write the failing tests** in `tests/test_theme.lua`: `skinPreview("Blizzard")` has `skin.id == "blizzard"`, `texture.file` equal to `Theme.barTextures.Blizzard.file`, `round == true`; `skinPreview("Modern").round == false`; `skinPreview("Slate").texture == Theme.barTextures.Smooth`; `skinPreview(nil).skin.id == "modern"` and `skinPreview("Foo").skin.id == "modern"`; `colors.panelTint` is a 4-number table for every label in `Theme.skinChoices`.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (`skinPreview` is nil).
- [ ] **Step 3: Implement** `Theme.skinPreview` and `Theme.setup.preview` as specified above.
- [ ] **Step 4: Run** `lua tests/run.lua` — Expected: all pass.
- [ ] **Step 5: Commit** `feat: Theme.skinPreview`.

### Task 2: Mini frames and the preview panel in the wizard

**Files:**
- Modify: `AnotherHUD/UI/SetupWizard.lua` (`buildSkin`), `AnotherHUD/AnotherHUD.toc` only if `Units/Parts/Panel.lua` is not before `UI/SetupWizard.lua` (it is: line 92 vs 138)
- Test: `tests/test_setup_wizard.lua` (add `Units/Parts/Panel.lua` to `FILES`)

**Interfaces:**
- Consumes: `Theme.skinPreview` (Task 1); `ns.Units.Parts.Panel.create(parent)` and `:layout{ skin }` (parent frame must be a plain frame; it fills it).
- Produces: `local function miniFrame(parent, preview, w, h, withText)` building one frame (Panel layout, a disc ring on the left tinted `colors.panelBorder`, a health bar rect and a power bar rect with `preview.texture.file`, colours as the mockup; `withText` adds name and value fonts); `rec.preview` is the panel frame; `Wiz.preview()` returns `{ frame, skin }` for tests, where `skin` is the label last painted.

- [ ] **Step 1: Write the failing tests** in `tests/test_setup_wizard.lua`: after `W.open()` the preview panel exists and `W.preview().skin == "Modern"`; clicking card "Blizzard" gives `W.preview().skin == "Blizzard"`; clicking cards Slate, Forge, Modern in a row gives `"Modern"` and the number of children of the preview panel is unchanged from the first paint (no piling up); `W.back()`/`W.next()` round trip keeps the preview skin equal to `S.current("skin")`; a card for each of the five labels has a mini frame (`W.card(label).mini ~= nil`).
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (no preview).
- [ ] **Step 3: Implement** in `buildSkin`: replace each card's swatch block by `rec.mini = miniFrame(card, preview, cardW - 10, cardHeight-24, false)` (the card keeps the label below; `Theme.setup.cardHeight` becomes 62); replace the grey note box by one preview panel built once at `y = 84 + cardHeight + 10` (`Theme.setup.preview.height`) holding Player mini frame + a cast bar rect, Target mini frame, three button squares (skin border via the same Panel code, 26 px) and the map corner (56 px, round art `Theme.textures.disc` tinted `colors.panelBorder` for `preview.round`, else square with `panelBorder` edge); a function `paintPreview(label)` re-lays-out those pieces for `Theme.skinPreview(label)` and is called by `rec.refresh()` of the selected card, so every refresh repaints it from `Settings.current("skin")`. Keep the one-line hint (`Your unit frames and bars change as you click a card, so you see the result right away.`) in `hint` colour under the panel.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: skin preview in the setup`.

### Task 3: Docs

**Files:** `AnotherHUD/Locales/deDE.lua` (only if a new `L[...]` text was added), `README.md` (setup paragraph: one sentence "Step 1 shows each skin as a small unit frame and a preview of the one you picked"), `CHANGELOG.md` (`## Unreleased`: "Setup: skin cards show a real mini frame and a preview of the picked skin; the helper rows no longer overflow."), `docs/DEVELOPMENT.md` (`Theme.skinPreview`, preview built from `Units.Parts.Panel`), `docs/CHECKLIST.md` (client checks: each skin card and the preview look like the skin on the real frames; Blizzard stone and ring; Modern round vs square map; step 3 rows fit in German too; clicking cards fast), `docs/mockups/APPROVED.md` (§16).

- [ ] **Step 1: Edit the files** as listed.
- [ ] **Step 2: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 3: Commit** `docs: setup skin preview`.

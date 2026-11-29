# Modern skin (AnotherHUD and AnotherBars)

Approved look 2026-11-29: `docs/mockups/8-modern.html`, rules in
`docs/mockups/APPROVED.md` §8.

## Intent

AnotherLedger's Modern skin (flat, Polaris navy / amber / sky blue, Inter) as
a skin choice in AnotherHUD and AnotherBars, so the suite looks like one set.

## Goals

- A fourth skin, **Modern**, next to Classic / Forge / Slate in both addons.
- Modern brings its shapes **and** its colors and font: Polaris panel /
  border / line / amber / accent colors and Inter.
- Default for new profiles; existing profiles keep the skins they have.

## Non-goals

- No color presets, no Font option, no separate color pickers (approach 3
  below was not picked).
- Health, power, class, reaction, cast, debuff, resource and XP / reputation
  colors do not change with the skin.
- Ledger-only parts (pill tabs, zebra rows, chips) are not ported: unit
  frames and buttons have nothing they would attach to.
- AnotherHUD's settings window and the movable tooltip keep their current
  look.

## Anti-goals

- A Modern frame must not change the look of a Classic frame beside it.
- No arithmetic on secret values; nothing new on secure frames in combat.

## Approaches

1. **Each skin carries its colors and font (picked).** A skin entry names its
   palette and font; parts that draw panels, rings, badges, dividers and
   level / cooldown texts take colors and font from the skin they are given.
   Keeps AnotherHUD's per-frame skin pick.
2. One global switch: Modern swaps all colors and the font addon-wide and
   AnotherHUD's skin becomes one setting. Simpler, but drops the per-frame
   pick.
3. Separate Colors and Font options next to Skin (as in Ledger), Modern
   filling them in. Most flexible, most new options; not needed.

## The look (approved)

- Polaris: panel `#1c2234`, border `#3a4566`, amber `#e6ba66` (level
  numbers, elite ring, cooldown time, active edge, proc glow), line
  `#5f6f99`, hint `#9aa8bd`, button fill `#232a40`, input fill `#161b2a`,
  hover accent `#80d1ff`. Values from Ledger's `polaris` preset.
- Panels and buttons: Ledger's **Rounded** border: one 1 px line, 4 px round
  corners (Ledger `Media/Skins/Rounded.tga`, backdrop edge 8, inset 1).
- Rings (portrait, level / role / corner / calendar badges, round minimap,
  container buttons): **2 px**, two 1 px lines in the border color.
- Dividers: the Plain style.
- Buttons (AnotherBars): Flat shading; hover lights the edge with the accent
  plus a faint accent fill.
- Font: Inter (Regular; SemiBold shipped for later), copied from Ledger with
  its license; outline kept.

## Design

### Both addons

- `Theme.palettes = { leather = {...today's colors}, polaris = {...} }`.
  `Theme.skins.modern = { id, label = "Modern", border = "rounded",
  ring = "rounded2" (or a ring shade list), buttons = "flat", lines =
  "plain", palette = "polaris", font = <Inter file> }`; the other skins get
  `palette = "leather"` and the game font. `Theme.skinOrder` gains
  `"modern"`.
- `Theme.colorsOf(skin)` and `Theme.fontOf(skin)` (pure) return the skin's
  palette and font file; missing / unknown skin -> leather and the game font.
- `Theme.backdropSpec("rounded")` and `edgeRects("rounded")` as in Ledger;
  the edge width of Rounded is 1, the Modern ring width 2.
- New files: `Media/Skins/Rounded.tga`, `Media/Fonts/Inter-*.ttf` and the
  license (copied from AnotherLedger; same author).
- Tests pin the Polaris values, the fallbacks and the text contrast of the
  Polaris colors (like `test_theme.lua` does for leather).

### AnotherHUD (first pull request)

- The Skin dropdowns (unit frames, XP / Reputation, Minimap) gain Modern.
- Every part that reads `Theme.colors` or `Theme.fonts.file` for a skinned
  thing reads the frame's skin instead: Panel, Ring, Badge, Role, Segments,
  Tracking, Minimap, Container, CastBar, Bars, Auras (buff edge),
  UnitColor (normal / elite ring).
- Default Modern for new profiles; profiles that existed before keep
  Classic where they relied on the old default (a one-time profile
  migration, or the builder's equivalent).
- Docs: README (the new skin), DEVELOPMENT (palettes, skin font), CHECKLIST
  (rounded edge and Inter in the client), CHANGELOG, `Locales/deDE.lua` for
  "Modern" if the label is translated.

### AnotherBars (second pull request, its own repo)

- The profile Skin gains Modern; `Look.edges` uses the skin's palette and
  the accent on hover; the active edge, cooldown time and proc glow use the
  palette's amber; button texts and the radial menu use the skin's font and
  palette.
- Its mockup kit gets the same Modern skin (copy of AnotherHUD's
  `docs/mockups/kit.js` changes) and `APPROVED.md` points to this look.
- Same default rule and docs as AnotherHUD.

## Left to the builder

- Exact names and shape of the palette / font lookups; how each part gets
  its skin (most already receive `skin` in `layout`).
- The migration mechanism for "existing profiles keep Classic".
- Whether the Modern ring is a `ring` field or a shade list; the round
  minimap's mask inset for a 2 px ring.
- Which client facts need an `UNVERIFIED (check in client)` note (custom
  font files on FontStrings, the Rounded strip on small panels).

# Look overrides: Bar texture, Border, Background, Background opacity (design)

Art approved 2026-12-10: `docs/mockups/15-look-overrides.html`.

## Intent
Make the UI easy to customize: four "all frames" rows in the options window (Bar texture, Border, Background, Background opacity) that sit on top of the skin, and the same four rows in every frame's Edit Mode panel, where a frame's own pick wins.

## Goals
- Precedence: a frame's own Edit Mode pick > the global Frame look rows > the skin. Every row defaults to "Follow skin" (global) or "Follow look" (frame), so no existing look changes.
- Global rows reach everything that draws a skin: unit frames, resource / XP bars, minimap and badges, container, tooltip and the action bars.
- Values: Bar texture Follow skin / Smooth / Flat / Gloss / Blizzard; Border Follow skin / Rounded / Round / Bevel / Thin / None; Background Follow skin / Flat dark / Stone / None; Background opacity 10..100 % (step 5, fill only).
- General page: a "Frame look" section after the text rows with the four rows and a "Reset to skin" button. Edit Mode panels: the four rows next to Skin (the frame's first value is "Follow look"; its opacity slider at 100 follows, see Design).

## Non-goals
- Per-bar rows on the action bars (the global rows reach them; their own panels keep Opacity / Padding). Backlog.
- Accent colour, bar colours, scale / text size, icon edge style, look presets: `docs/BACKLOG.md`.
- No new art files: Rounded / Round / Bevel / Thin, the stone and the bar textures already exist.

## Approaches
1. **Global override resolved at the skin lookup, plus per-frame options (chosen).** One pure resolver lays frame pick, then global row, over the skin table; the two lookups every frame already uses (`Units.Base.skinOf`, `Look.skin`) call it, so all drawing code stays as it is.
2. Per-frame options only plus an "all" row (the Skin / Font pattern): touches every panel and cannot reach the tooltip, container or action bars. Rejected.
3. Replace skins by composable parts: bigger change, no migration path. Rejected.

## Design
- `Core/LookRules.lua` (pure): `FOLLOW_SKIN = "Follow skin"`, `FOLLOW = "Follow look"`; choices lists (`textures`, `borders`, `backgrounds`); `OPACITY = { min = 10, max = 100, step = 5 }`; `global()` reads `ns.DB.profile().look` (`{ barTexture, border, background, opacity }`, defaults Follow skin / 100); `resolve(skin, frame)` returns a skin table with `border`, `panelArt`, `fillColor`, `fillAlpha`, `barTexture` overridden (frame value first, then the global one, then the skin's own); returns the same table when nothing overrides, else a cached table per (skin, border, background, opacity, texture); `textureOf(frame, skin)` the bar texture name (frame value, global, `skin.barTexture`, "Smooth"); `controls(d)` the four Edit Mode controls with their defaults written into `d`.
- Frame opacity: the frame's slider default is 100 meaning "Follow look"; a frame value other than 100 wins (a frame that needs an explicit 100 over a global 60 uses Follow look off the global row; a documented limit).
- Border values map to `skin.border`: rounded, round, bevel, thin, none (none has no edge lines and width 0). Background: Flat dark = `fillColor` { 0.063, 0.071, 0.086 }, `panelArt = false`; Stone = `panelArt = Theme.textures.rock`; None = `fillAlpha = 0`, `panelArt = false`. Opacity multiplies the fill alpha (and the panel art tint's); borders, bars and text stay solid.
- `Theme.colorsOf(skin)` returns a derived palette (cached) when the skin has `fillColor` / `fillAlpha`: `panelTint` (and `panelArtTint`) recoloured / scaled.
- `Look.skin()` (bars, action bars) resolves with the global rows only; `Units.Base.skinOf(frame)` resolves with the frame's options too; the Resource, XP, Minimap and Container code already call `Base.skinOf`.
- Bar texture: the units' and the XP bar's `barTexture` default becomes "Follow look"; the Blizzard skin no longer writes `barTexture` to every frame (the skin's own `barTexture` is what "Follow look" resolves to). Saved explicit values stay as they are.
- `Settings.setLook(key, value)` / `Settings.resetLook()` store in `profile.look`, re-apply every module (`Combat.after`), call `ActionBars.Style.changed("look")`, `OptionsWindow.refresh`. A new `slider` row type in `Core/OptionsPages.lua` + `UI/OptionsWindow.lua`.

## Calls I made (change if wrong)
- Action bars get the global rows only (no per-bar panel rows) this round.
- A frame's opacity of 100 means "follow".
- The Blizzard skin pick stops pinning every frame's bar texture.

## Verification
- Pure tests for `LookRules` (precedence, caching, identity when nothing overrides, each value); wiring tests for `skinOf`, `Look.skin`, `Theme.colorsOf`; options page and slider tests; Settings tests (`setLook`, `resetLook`, Blizzard pick).
- `UNVERIFIED (check in client)`: the slider widget, derived panel colours at 10 % opacity, Stone on non-Blizzard skins, None border / background on every frame type, the container and tooltip following the global rows.

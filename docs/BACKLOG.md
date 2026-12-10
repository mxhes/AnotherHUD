# AnotherHUD backlog

Ideas not built yet.

- Look overrides, next rows (2026-12-10, after the first four): accent colour (rings, highlights, hover), bar colours (health, power, cast; class colour on or off), one scale / text size slider for all frames, icon edge style for the action bar buttons and aura icons, named look presets (save and load a whole look), per-bar look rows on the action bars.

- Edit Mode grid snap: find a readable API for Blizzard's grid spacing; until then our frames don't snap to the grid (`opts.grid = nil` in `EditMode/Glue.lua`).
- Quality of life: more Graphics settings (fog, sharpening, latency, the HDR brightness overrides, a raid variant); the first five are built.
- Quality of life ideas (2026-12-05, from player wishlists; each decided case by case, design first):
  - Release spirit in battlegrounds by itself (check in client).
  - Item level on gear: character and inspect panes, bags when no bag addon is in charge.
  - Durability warning: small figure that turns yellow / red.
  - Coordinates on the world map (player and cursor).
  - Chat tidy: class-colored names, copyable links, hidden chat buttons.
  - AFK screen: slow camera spin with name, clock, time played (mockup first).
- Radial menu in combat: rings that open and work in combat too, through restricted secure snippets (approach C in `docs/superpowers/specs/2026-11-29-radial-menu-design.md` of the old AnotherBars repo).

 (Not on Forever, so left out: Rogue charged combo points, Evoker empowered casts, anything for pet battles.)

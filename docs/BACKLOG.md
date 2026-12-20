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

## UI ideas from the 2026-12-20 review

- Tapped mobs: grey health bar on unit frames.
- Incoming heal and absorb overlays on the health bars.
- Raid target icon on unit frames.
- Party status icons (ready check, resurrect, summon, phased) and a threat edge.
- Vehicle swap on the Player frame (show the vehicle while in one).
- Whole-pixel resource segment widths.
- XP / reputation bar: hover tooltip with the exact numbers.
- Player cast bar: latency shade at the end of the bar.
- Options window: draggable scroll thumb; hide while Edit Mode is open; a "Reload now" button on the Profiles page and on setup step 4; hide (not dim) Back on setup step 1.
- Minimap button: square-aware placement on a Square map.
- Addon container: tooltips with the addon's name.
- Action bars page: a link to Edit Mode per bar.
- Ring setup: a "Press a key (Esc cancels)" hint, and the same close glyph as the options window.
- Edit Mode toggle box in the active skin's colors (mockup first).
- Ring slots with the same Modern icon placement as the buttons (mockup first).

## Code ideas

- Coalesce the proc glow updates (`Skin/Procs.lua`) into one pass per frame.
- One shared window shell and one widget kit for `UI/OptionsWindow.lua`, `UI/SetupWizard.lua` and `UI/RingSetup.lua`.
- A shared QoL event-frame helper, and a CVar module helper for Camera and Graphics.
- Build the Quality of life page rows from the module settings instead of repeating labels in `Core/OptionsPages.lua`.
- Cache `LookRules.global` between look changes.
- One shared Map save / restore helper for `Map/Corner.lua`, `Map/Container.lua` and `Map/Minimap.lua`.

# AnotherHUD backlog

Ideas not built yet.

- Edit Mode grid snap: find a readable API for Blizzard's grid spacing; until then our frames don't snap to the grid (`opts.grid = nil` in `EditMode/Glue.lua`).
- Quality of life: Graphics options (own QoL plan, design first).
- Quality of life ideas (2026-12-05, from player wishlists; each decided case by case, design first):
  - Quick quests: accept and hand in by itself, pick the reward when there is only one; Shift skips once.
  - Skip single gossip: pick an NPC's only option (never one that costs gold).
  - Auto-type DELETE when destroying an item.
  - Decline duels and guild invites silently (friends and guild excepted).
  - Release spirit in battlegrounds by itself (check in client).
  - Accept summons after a short delay (the call may be protected: check in client first).
  - Open all mail: one button takes gold and items.
  - Item level on gear: character and inspect panes, bags when no bag addon is in charge.
  - Durability warning: small figure that turns yellow / red.
  - Richer tooltips: class colors, guild rank, target of the unit, optional item / spell ID.
  - Coordinates on the world map (player and cursor).
  - Chat tidy: class-colored names, copyable links, hidden chat buttons.
  - Camera: further max zoom out, gentler follow (game settings).
  - Clean screenshots: UI hidden while taking one.
  - AFK screen: slow camera spin with name, clock, time played (mockup first).
  - Quieter error text: hide resource spam in combat, keep the rest.
  - Copy game settings to alts (auto-loot, camera, ...).
- Radial menu in combat: rings that open and work in combat too, through restricted secure snippets (approach C in `docs/superpowers/specs/2026-11-29-radial-menu-design.md` of the old AnotherBars repo).

 (Not on Forever, so left out: Rogue charged combo points, Evoker empowered casts, anything for pet battles.)

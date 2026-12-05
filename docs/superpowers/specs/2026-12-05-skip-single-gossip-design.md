# Skip single gossip – design

**Why:** many NPCs open a window with one option and nothing else; the
player wants it picked. Picked from the 2026-12-05 quality of life list
(`docs/BACKLOG.md`); the player chose "any NPC with one option" over
service NPCs only.

## What the player gets

A switch "Skip single gossip" (off by default) in the existing "NPC
shortcuts" fold-out on the Quality of life page.

- When the NPC window opens with exactly one selectable option and no quest
  to accept or hand in, that option is picked at once. A greyed-out or
  locked option is not selectable.
- Shift held while talking: the window shows as usual.
- Once per conversation: if the picked option leads to another window with
  one option, the player gets that window. A conversation ends when the NPC
  window closes.
- Instant bank / Instant flight map keep working; a banker with one option
  is picked once, by them.
- Gold costs still show the game's own confirmation.
- NPCs with quests are left to Quick quests and the normal window.

## Approaches

- **Picked:** any NPC with exactly one selectable option, once per
  conversation.
- Only service NPCs (vendor, trainer, innkeeper by icon): safer but misses
  many NPCs and needs each icon checked in the client; not picked.
- Follow chains of single options to the end: risks a loop; not picked.

## How (builder's calls)

- Built into `QoL/Gossip.lua` (`group = "npc"`, `kind = "misc"`,
  `defaultEnabled = false`, id `qolsingle`): after the bank / flight map
  rules found nothing to pick, the new rule runs; one `SelectOption` per
  `GOSSIP_SHOW`, so no double pick.
- Plain rule in `Core/QoLNpcRules.lua` (tested): `pickSingle(options,
  numQuests, shift, used)` returns the one selectable option's
  `gossipOptionID`, or nil with zero or two or more selectable options, a
  quest at the NPC, Shift, or `used` (already skipped in this
  conversation). Selectable: status 0 (or no status given).
- `used` is set when an option is picked and cleared on `GOSSIP_CLOSED`;
  that event is registered with `GOSSIP_SHOW` while a switch is on.
- UNVERIFIED (check in client): the option's `status` field, `GOSSIP_CLOSED`;
  a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

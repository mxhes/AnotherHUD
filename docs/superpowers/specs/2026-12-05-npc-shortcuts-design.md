# NPC shortcuts (Quality of life) – design

**Why:** fewer clicks at NPCs the player visits all the time: banker, flight
master, vendor.

## What the player gets

Four switches on the Quality of life options page under a new heading
**NPC shortcuts**, each on its own, all **off by default**:

- **Instant bank**: talking to a banker opens the bank, no chat window.
- **Instant flight map**: talking to any flight master opens the flight map,
  no chat window.
- **Sell junk**: when a vendor window opens, every grey item in the bags is
  sold; one chat line with the gold earned.
- **Auto repair**: when a vendor can repair, everything is repaired; guild
  money first when the guild allows it and has enough, else own gold; one
  chat line with the cost and who paid (or "not enough gold").

Instant bank / flight map skip the chat only when the NPC has **no quests**
for the player (none to pick up, none to hand in). Holding **Shift** while
talking always shows the normal chat window.

## Non-goals

No vendor buying, no junk list of the player's own, no confirmation popups,
nothing in Edit Mode, no other NPC kinds (innkeeper, trainer, ...).

## Approaches (picked: A)

- **A (picked):** four separate switches under their own heading, kept out
  of the Edit Mode on/off box.
- B: one master switch with four ticks below (like Windows): two clicks for
  nothing shared.
- C: four plain QoL switches without a heading: they would also show in the
  Edit Mode on/off box, where they mean nothing.

## How (builder's calls, marked as such)

- Four modules (`qolbank`, `qoltaxi`, `qoljunk`, `qolrepair`), `kind = "misc"`,
  `defaultEnabled = false`, `group = "npc"`; the options page lists the `npc`
  group under its own header; the Edit Mode checklist leaves the group out.
- `Core/QoLNpcRules.lua` (pure, tested): which gossip option to pick (by the
  option's icon: banker / taxi, locale-free), whether to skip (no quests,
  no Shift, exactly one such option), which bag items are junk (grey, has a
  sell value), who pays the repair.
- `QoL/Gossip.lua` (GOSSIP_SHOW) and `QoL/Merchant.lua` (MERCHANT_SHOW:
  repair first, then sell junk). Client APIs not yet seen on Forever get
  `UNVERIFIED (check in client)` and a CHECKLIST line, notably guild-bank
  repair.
- Gold in chat lines via the client's money string; texts through `ns.L`
  with German.

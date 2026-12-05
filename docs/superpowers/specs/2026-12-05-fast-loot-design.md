# Fast loot – design

**Why:** looting goes through the loot window first, even with auto-loot on;
the player wants loot in the bags at once (fewer waits, no window flicker).
Picked from the 2026-12-05 quality of life list; the rest went to
`docs/BACKLOG.md`.

## What the player gets

- A switch "Fast loot" (off by default) in a new fold-out section "Looting"
  on the Quality of life page, first row there; later loot options join it.
- With it on and the game's auto-loot in effect (the auto-loot setting,
  Shift swapping it as the game does), every slot is taken the moment the
  loot is ready.
- Left to Blizzard: bind-on-pickup confirmations, loot rolls, and whatever
  does not fit in full bags (the loot window shows the rest as today).
- With auto-loot not in effect, nothing changes.

## Approaches

- **Picked:** take every slot when the loot is ready, following the game's
  auto-loot; the loot window itself untouched.
- Also hide the loot window during the grab: only if the window still
  flickers in the client; a later step, client-checked first.
- Loot everything always, ignoring the game's setting: rejected, the game's
  switch and Shift stay in charge.
- Under NPC shortcuts: rejected, looting is not about NPCs.

## How (builder's calls)

- Built like the NPC shortcuts (`QoL/Merchant.lua`): one module
  (`kind = "misc"`, `defaultEnabled = false`, a group for the new section),
  one event frame created on first switch-on, listening only while on; no
  client calls at load.
- Auto-loot in effect = the auto-loot setting XOR the auto-loot modifier
  held (both read from the client); the rule is plain Lua in `Core/` and
  tested.
- The section is a fold-out like NPC shortcuts in `UI/Settings.lua`.
- Not repeated per loot event: one pass over the slots per event.
- UNVERIFIED (check in client): the loot event, the slot calls and the
  auto-loot reads on Forever; a line in `docs/CHECKLIST.md`.
- Texts through `ns.L` with German in `Locales/deDE.lua`; README,
  DEVELOPMENT, CHANGELOG updated.

# Quieter error text – design

**Why:** the red error lines in the middle of the screen ("Not enough
rage", "Ability is not ready yet", "Out of range") flood the view in combat
and say nothing the action bar does not already show. Picked from the
2026-12-05 quality of life list (`docs/BACKLOG.md`). The player chose the
fixed spam list.

## What the player gets

A "Errors" fold-out on the Quality of life page with one switch, **Quieter
error text**, off by default.

- Hidden: the red on-screen text for not enough resource (rage, energy,
  mana, ...), ability / spell not ready, out of range, not facing the
  target, no target.
- Everything else still shows as usual (stunned, inventory full, can't do
  that now, ...).
- Chat is not touched; the error voice still plays for the lines that stay
  (a kept line goes through `UIErrorsFrame:TryDisplayMessage`); hidden lines
  are silent.

## Approaches

- **Picked:** fixed spam list, one switch.
- Per-kind switches: more options to keep and translate; not picked.
- Hide all errors in combat: loses useful lines; not picked.

## How (builder's calls)

- Module `qolerrors`, `kind = "misc"`, `group = "errors"`,
  `defaultEnabled = false`, no Edit Mode frame, no reload; the Edit Mode
  checklist leaves the group out; `pageOf` sorts it into "qol"; the fold-out
  uses `groupSection`, placed after Quests.
- Plain rule in `Core/QoLErrorRules.lua` (tested): `isSpam(message, list)`
  is true when `message` equals one entry of `list`; `spamList(globals)` builds
  the list from the game's own message texts (`ERR_OUT_OF_RAGE`,
  `ERR_OUT_OF_ENERGY`, `ERR_OUT_OF_MANA`, `ERR_OUT_OF_FOCUS`,
  `ERR_OUT_OF_RUNIC_POWER`, `ERR_OUT_OF_FURY`, `ERR_OUT_OF_RANGE`,
  `ERR_OUT_OF_HEALTH`... as far as they exist, `SPELL_FAILED_NOT_READY`,
  `SPELL_FAILED_UNIT_NOT_INFRONT`, `SPELL_FAILED_BAD_TARGETS`,
  `SPELL_FAILED_OUT_OF_RANGE`, `ERR_GENERIC_NO_TARGET`,
  `ERR_ATTACK_PLAYER_TARGET_REQUIRED`...); a global that is missing or not a
  string is skipped. Texts are matched on the translated text, so every
  client language works.
- `QoL/Errors.lua`: while on, `UIErrorsFrame:UnregisterEvent("UI_ERROR_MESSAGE")`
  and an own frame gets the event instead; a message that is not spam is
  passed to `UIErrorsFrame:AddMessage(message, 1, 0.1, 0.1)`. While off, the
  own frame is unregistered and Blizzard's event is registered again. Event
  arguments `(errorType, message)`; read through `rawget`; a missing frame or
  call does nothing. No Blizzard function replaced, no Blizzard table written.
- UNVERIFIED (check in client): the event and its arguments on Forever, the
  global message names, whether `UIErrorsFrame` takes the event
  unregistered / registered again, the color of an unfiltered message; a
  `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

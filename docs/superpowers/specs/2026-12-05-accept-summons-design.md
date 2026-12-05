# Accept summons – design

**Why:** a summon from a group member needs a click on a popup; with the
player busy or away it times out. Picked from the 2026-12-05 quality of
life list (`docs/BACKLOG.md`). The player chose a 5 second delay.

## What the player gets

A switch **Accept summons**, off by default, in the "Requests" fold-out of
the Quality of life page (group `requests`, added by Decline duels and
guild invites).

- A summon from someone in the player's party or raid is accepted 5 seconds
  after it arrives. Chat lines: "Accepting summon from X in 5 seconds" and
  "Accepted summon from X".
- The 5 seconds are the window to act by hand: clicking Accept or Decline,
  or the summon ending, cancels the automatic accept.
- Not accepted: a summon from someone outside the group, and any summon
  when the player is in combat at the end of the delay (the popup stays).

## Approaches

- **Picked:** accept after a delay, group only, not in combat.
- Accept at once: no time to cancel; not picked.
- Also check the destination: the client may not report it; dropped.

## How (builder's calls)

- Module `qolsummon`, `kind = "misc"`, `group = "requests"`,
  `defaultEnabled = false`; no Edit Mode frame; checklist already leaves
  group `requests` out; `pageOf` sorts group `requests` into "qol".
- Plain rule in `Core/QoLSummonRules.lua` (tested):
  `shouldAccept(summoner, inGroup, inCombat, timeLeft)` is true for a
  non-empty string summoner who is in the group, with no combat and a
  `timeLeft` that is a number greater than 0 (or nil = unknown, accept).
  `QoLSummonRules.DELAY = 5`.
- `QoL/Summons.lua`: one event frame listening only while on (`CONFIRM_SUMMON`,
  `CONFIRM_SUMMON_CANCELLED`). On `CONFIRM_SUMMON`: summoner from
  `C_SummonInfo.GetSummonConfirmSummoner()`, in-group via `UnitInParty` /
  `UnitInRaid` on that name (`Ambiguate` not used), one `C_Timer.After(5, fn)`
  per summon with a run counter so a stale timer or a cancelled summon does
  nothing; at the end re-check the rule (`InCombatLockdown()`,
  `C_SummonInfo.GetSummonConfirmTimeLeft()`) and call
  `C_SummonInfo.ConfirmSummon()`, then hide `CONFIRM_SUMMON` popup with
  `StaticPopup_Hide("CONFIRM_SUMMON")` if needed. All calls read through
  `rawget`; a missing call does nothing.
- If `ConfirmSummon` turns out to be protected on Forever the module cannot
  work: stop and tell the player, no workaround.
- UNVERIFIED (check in client): `CONFIRM_SUMMON`, `CONFIRM_SUMMON_CANCELLED`,
  the three `C_SummonInfo` calls, `ConfirmSummon()` from addon code, whether
  the popup closes itself, `UnitInParty`/`UnitInRaid` with the summoner's
  name; a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.
- Branch note: cut from `feat/decline-requests` (needs its Requests
  fold-out); merge #46 first.

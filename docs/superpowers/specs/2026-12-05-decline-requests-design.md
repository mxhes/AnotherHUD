# Decline duels and guild invites – design

**Why:** duel requests and guild invites from strangers are noise; the
player wants them declined without the popup. Picked from the 2026-12-05
quality of life list (`docs/BACKLOG.md`). The player chose two switches.

## What the player gets

A "Requests" fold-out on the Quality of life page with two switches, both
off by default:

- **Decline duels:** a duel request is declined at once, without the popup.
- **Decline guild invites:** a guild invite is declined at once.
- A request from a friend or a member of the player's own guild is never
  declined; the popup shows as usual.
- A chat line each time: "Declined a duel from Xyz" / "Declined a guild
  invite from Xyz (Guildname)".
- Not covered: group invites, trade requests, everything else.

## Approaches

- **Picked:** two switches, with a chat line and the friend / guild
  exception.
- One switch "Decline requests": all or nothing; not picked.
- Silent declining: a vanished request confuses; not picked.

## How (builder's calls)

- Two modules like the other QoL switches (`kind = "misc"`, `defaultEnabled
  = false`, group `"requests"`, ids `qolduel`, `qolguild`), kept out of the
  Edit Mode checklist; `pageOf` sorts the group into "qol"; the fold-out
  uses `groupSection`.
- Plain rule in `Core/` (tested): `declineRequest(name, isFriend,
  isGuildMember)` is true for a name that is neither; a missing name is
  declined only when no information is available either way (not declined:
  unknown requests are left to the player).
- `QoL/Requests.lua`: one event frame listening only while a switch is on.
  `DUEL_REQUESTED(name)` -> `CancelDuel()`; `GUILD_INVITE_REQUEST(inviter,
  guildName)` -> `DeclineGuild()`. Friends: `C_FriendList.GetFriendInfo(name)`
  returns info; guild members: the guild roster by name
  (`GetNumGuildMembers`, `GetGuildRosterInfo`), read only when in a guild.
  Battle.net friends not on the character friend list may not count.
- The invite popup may stay open after `DeclineGuild()`; if it does, hide it
  with `StaticPopup_Hide("GUILD_INVITE")`.
- UNVERIFIED (check in client): the two events and their arguments,
  `CancelDuel`, `DeclineGuild`, `C_FriendList.GetFriendInfo`, the guild
  roster calls, whether the popups close themselves; a `docs/CHECKLIST.md`
  block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

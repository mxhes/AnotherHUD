# Quick quests – design

**Why:** talking to quest givers costs several clicks per quest; the player
wants it skipped. Picked from the 2026-12-05 quality of life list
(`docs/BACKLOG.md`).

## What the player gets

A "Quests" fold-out on the Quality of life page (after Looting) with two
switches, both off by default:

- **Accept quests:** a quest an NPC offers is accepted without the quest
  window. Grey (trivial, low-level) quests are skipped; daily and repeatable
  quests are accepted like others.
- **Hand in quests:** a finished quest is handed in at once; with one reward
  or none it is taken; with two or more the reward window stays for the
  player. Unfinished quests are not touched.
- **Shift** held while talking to the NPC skips both, for that NPC window.
- Several quests at one NPC: handled one after another (the game reopens the
  NPC window after each); then the normal window shows the rest.
- Left to the player: quests shared by a party member (escort prompts) and
  any quest that asks for gold to hand in.

## Approaches

- **Picked:** two switches (accept / hand in), the player's choice: handing
  in is nearly always wanted, accepting not everywhere.
- One switch "Quick quests": all or nothing; not picked.

## How (builder's calls)

- Two modules like the NPC shortcuts (`kind = "misc"`, `defaultEnabled =
  false`, group `"quests"`): `qolaccept`, `qolturnin`; kept out of the Edit
  Mode checklist; `pageOf` sorts the group into "qol"; the fold-out uses the
  Looting helper (`groupSection`).
- Plain rules in `Core/` (tested): which quest to pick next from the NPC's
  lists (finished active quests first when hand in is on, then non-trivial
  available ones when accept is on; nothing with Shift), and which reward
  index to take (0 with no choice, 1 with one, nil with two or more).
- Events: the NPC window with quests (`GOSSIP_SHOW` through `C_GossipInfo`,
  and the older `QUEST_GREETING` list), `QUEST_DETAIL` (accept),
  `QUEST_PROGRESS` (complete when completable and no gold asked),
  `QUEST_COMPLETE` (take the reward per the rule). One event frame, created
  on first switch-on, listening only while a switch is on.
- Instant bank / flight map already step aside when the NPC has quests, so
  no ordering between the two files is needed.
- UNVERIFIED (check in client): the quest events and calls on Forever,
  whether the trivial flag is given; a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

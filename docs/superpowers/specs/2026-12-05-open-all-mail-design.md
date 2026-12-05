# Open all mail – design

**Why:** emptying the inbox means opening every letter and clicking every
attachment; the player wants one click. Picked from the 2026-12-05 quality
of life list (`docs/BACKLOG.md`).

## What the player gets

- A switch "Open all mail" (off by default) in a new fold-out "Mail" on the
  Quality of life page (after Quests); later mail options join it.
- With it on, the inbox shows a button "Open all" at its bottom left, in the
  game's own button style (no new art). It moves with the mail window.
- One click goes through the letters from the top: the gold first, then each
  item, with a short pause between takes (the game needs it). While running
  the button reads "Stop"; a click stops.
- It stops by itself when nothing is left or the bags are full; the chat
  then says what it took ("Mail: took 12g 30s and 5 items"; "Bags full"
  added when that stopped it).
- Left alone: cash-on-delivery letters and letters with only text. The game
  removes an emptied letter without text by itself, as today.

## Approaches

- **Picked:** a button, the player's choice: the mailbox is also opened to
  send or read, and an automatic grab could fill the bags at a bad moment.
- Automatic on opening the mailbox (Shift skips): not picked.
- A button in our own skin: new art, mockups first; not wanted now.

## How (builder's calls)

- One module like the NPC shortcuts (`kind = "misc"`, `defaultEnabled =
  false`, group `"mail"`), kept out of the Edit Mode checklist; `pageOf` sorts
  the group into "qol"; the fold-out uses `groupSection`.
- Plain rule in `Core/` (tested): from the inbox read as a list of letters
  (money, cash on delivery, attachment slots holding an item) and the free
  bag slots, the next take (money of letter i, item a of letter i), or stop
  with "done" / "bags". Cash-on-delivery letters are skipped.
- The button is created on the first mailbox opening with the switch on (a
  child of the inbox frame, the game's panel button template), shown only
  while the switch is on. Each take is followed by a short timer before the
  next read of the inbox; closing the mailbox or turning the switch off stops
  the run.
- UNVERIFIED (check in client): the mail events, inbox calls (header info,
  take money / item, item info), free bag slots, the inbox frame name and the
  pause needed between takes; a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

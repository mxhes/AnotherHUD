# Auto-type DELETE – design

**Why:** destroying a good item makes the game ask for the word DELETE to be
typed; the player wants the box filled. Picked from the 2026-12-05 quality
of life list (`docs/BACKLOG.md`). The player chose "fill in only": the
Delete button is still clicked by hand, because destroying an item cannot be
undone.

## What the player gets

- A switch "Auto-type DELETE" (off by default) in a new fold-out "Items" on
  the Quality of life page (after Mail); later item options (item level,
  durability) join it.
- With it on, when the game shows the confirmation for destroying a good
  item or a quest item, the box is filled with the word the game expects (in
  the game's language) and the Delete button is usable.
- The player clicks Delete.
- Left alone: junk and common items (only "Are you sure?", no typing) and
  every other popup.

## Approaches

- **Picked:** fill in only.
- Fill in and click Delete: no clicks, but one mis-click destroys an item
  for good; not picked.
- Replace the popup with our own: far more code and taint risk; not picked.

## How (builder's calls)

- One module like the other QoL switches (`kind = "misc"`, `defaultEnabled =
  false`, group `"items"`, id `qolautodelete`), kept out of the Edit Mode
  checklist; `pageOf` sorts the group into "qol"; the fold-out uses
  `groupSection`.
- Plain rule in `Core/` (tested): `isTypedDelete(which)` is true for the
  game's two typing-confirmation popups (`DELETE_GOOD_ITEM`,
  `DELETE_GOOD_QUEST_ITEM`).
- `QoL/Items.lua` waits for the popup with a `hooksecurefunc` on
  `StaticPopup_Show`, installed once on the first switch-on (never removed;
  the hook does nothing while the switch is off). When `isTypedDelete(which)`,
  it finds the shown popup's edit box and sets its text to the game's
  confirm word. Nothing is written into Blizzard's tables.
- UNVERIFIED (check in client): the popup names, `StaticPopup_Visible(which)`
  to find the frame, the edit box field, `DELETE_ITEM_CONFIRM_STRING`, and
  that setting the text enables the Delete button; a `docs/CHECKLIST.md`
  block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

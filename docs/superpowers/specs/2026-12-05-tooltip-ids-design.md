# Richer tooltips, part 2 (guild rank, item / spell IDs) – design

**Why:** the rest of the backlog item "Richer tooltips" (`docs/BACKLOG.md`):
a player's guild rank, and the ID of an item or spell for players who look
things up. Class colors and target are built (2026-12-05).

## What the player gets

Two more checkboxes in the Tooltip fold-out of the Quality of life page and in
the Unit info section of the Tooltip's Edit Mode panel. Like Class colors and
Show target they work with the Tooltip module's move / scale part off.

- **Show guild rank** (on by default): on a player's tooltip the guild line
  `<Guild>` becomes `<Guild> - Rank`.
- **Show item / spell IDs** (off by default): item and spell tooltips get a dim
  line `ID 12345` at the bottom.

## Approaches

- **Picked:** two options on the existing Tooltip module, same hook place as
  the unit info.
- A separate "Tooltip extras" module: more registry glue for two options; not
  picked.
- Guild rank as its own line at the bottom: safest, but reads worse than the
  rank next to the guild; not picked unless the client check shows the guild
  line cannot be rewritten.

## How (builder's calls)

- `Core/TooltipRules.lua` (pure, tested): `guildLine(guild, rank)` returns
  `"<Guild> - Rank"`, nil when either is not a non-empty string;
  `idLine(id)` returns `"ID 12345"` (through `ns.L`'s `ID %d` format is not
  needed: the text is language-neutral) for a positive whole number, else nil.
- `Misc/Tooltip.lua`:
  - defaults `guildRank = true`, `showIds = false`; two checkboxes in the
    "Unit info" settings section (labels at most 24 characters).
  - Guild rank: inside `unitInfo`, for a player. `GetGuildInfo(unit)` gives
    guild name and rank name; both go through `Util.plainString` (a secret
    value is dropped unread). The tooltip's second line (`GameTooltipTextLeft2`)
    is rewritten with `SetText` only when its current text, read through
    `plainString`, equals `"<" .. guild .. ">"`; otherwise nothing changes.
  - IDs: `TooltipDataProcessor.AddTooltipPostCall` for `Enum.TooltipDataType.Item`
    and `.Spell` (both must exist; else no IDs). The handler reads `data.id`
    through `Util.plain`, and adds the dim line with `AddLine` then `Show()`.
    Run in a pcall like `onUnit`.
  - The unit option gate in `unitInfo` is widened to include `guildRank`.
- UNVERIFIED (check in client): `GetGuildInfo(unit)` returning guild and rank,
  the guild line being `GameTooltipTextLeft2` with the text `<Guild>`,
  `SetText` on it keeping the tooltip's width, the `Item` / `Spell` data types
  and `data.id`; a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line removed.

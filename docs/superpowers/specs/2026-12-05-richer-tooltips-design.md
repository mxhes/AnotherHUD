# Richer tooltips (class colors, target) – design

**Why:** the unit tooltip says little at a glance: whose class a player is
and who a mob is attacking. Picked from the 2026-12-05 quality of life
list (`docs/BACKLOG.md`: "Richer tooltips"); the player chose class colors
and the target of the unit. Guild rank and item / spell IDs stay in the
backlog.

## What the player gets

A "Unit info" section on the Tooltip's Edit Mode panel with two checkboxes,
both off by default; they apply only while the Tooltip module is on (like its
Scale and Position).

- **Class colors:** the name line of a player's tooltip gets their class
  color. Non-players are left alone.
- **Show target:** a line "Targeting: X" at the bottom of a unit tooltip when
  the unit has a target; "Targeting: you" in a warm color when it is the
  player.

## Approaches

- **Picked:** two checkboxes in the existing Tooltip module's panel.
- A module of its own: more registry and Edit Mode glue for two options; not
  picked.
- Always on: changes the look for everyone; not picked.

## How (builder's calls)

- `Misc/Tooltip.lua`: defaults `classColor = false`, `showTarget = false`; a
  `{ section = "Unit info", controls = { checkbox classColor, checkbox
  showTarget } }` after Size; labels at most 24 characters.
- `Core/TooltipRules.lua` (pure, tested): `classColor(classFile, colors)`
  returns `r, g, b` from `colors[classFile]` or nil for a missing /
  non-string class file or a color that is not a table with numeric r, g, b;
  `targetLine(targetName, isPlayer, L)` returns text and a color kind:
  nil for no / empty name, `"Targeting: you"` with kind `"you"` when
  `isPlayer`, else `"Targeting: <name>"` with kind `"other"`.
- Hook: `hooksecurefunc` once on the first `create`; prefers
  `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, fn)`
  when both exist, else `GameTooltip:HookScript("OnTooltipSetUnit", fn)`.
  The handler returns at once unless the Tooltip module is on and one of the
  options is on; it gets the unit through `GameTooltip:GetUnit()` (second
  return), colors `GameTooltipTextLeft1` with `SetTextColor` (class color:
  `UnitIsPlayer(unit)` and `UnitClass(unit)` second return, class file, and
  `RAID_CLASS_COLORS`), and adds the target with `AddLine` then `Show()`
  (`UnitName(unit .. "target")`, `UnitIsUnit(unit .. "target", "player")`).
  Names and class files are only passed to widgets, never compared or used in
  arithmetic (secret values); calls read through `rawget`; a missing call
  does nothing.
- UNVERIFIED (check in client): which of the two hooks Forever has,
  `GameTooltip:GetUnit()` returning a token in the hook, `UnitClass` second
  return, `RAID_CLASS_COLORS`, the added line staying after the tooltip
  resizes; a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line reduced to guild rank and item /
  spell IDs.

## Update (2026-12-05, after the first client check)

The player found no options page entry and no effect by default. Changed: both options are **on by default**, they no longer depend on the Tooltip module's own switch (the hook is installed from `Core.init`), and the Quality of life page has a "Tooltip" fold-out (after Errors, before Windows) with Class colors and Show target, next to the Edit Mode panel's Unit info section.

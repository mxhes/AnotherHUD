# Richer tooltips, part 2 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Guild rank on a player's guild line, and an optional ID line on item and spell tooltips.

**Architecture:** Two pure rules in `Core/TooltipRules.lua`; the guild rewrite inside `unitInfo` and an ID post-call in `Misc/Tooltip.lua`; two options in the module's Unit info section and on the Quality of life Tooltip fold-out.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-tooltip-ids-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` / `fn()`; a missing call does nothing.
- Defaults `guildRank = true`, `showIds = false`; labels at most 24 characters in en and de plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua` (CRLF).
- Secret values: guild name, rank, line text and ids are read only through `Util.plain` / `plainString`; a secret value is dropped, never compared.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.

## Review Focus

- Guild line text differs from `<Guild>` (other addon, other language): not rewritten.
- Player without a guild: nothing changes.
- Non-player unit with Guild rank on: nothing changes.
- Item / spell data without an id, or an id that is not a positive whole number: no line.
- `TooltipDataProcessor` or an enum entry missing: no error, no IDs.
- Both options off: tooltips untouched.

---

### Task 1: Rules

**Files:** Modify `AnotherHUD/Core/TooltipRules.lua`; Test `tests/test_tooltip_rules.lua`.

**Interfaces:** Produces `TooltipRules.guildLine(guild, rank) -> "<Guild> - Rank" | nil` and `TooltipRules.idLine(id) -> "ID 12345" | nil`.

- [ ] **Step 1: Write the failing tests:** guildLine("Nova", "Officer") == "<Nova> - Officer"; nil for nil / "" / non-string guild or rank; idLine(12345) == "ID 12345"; nil for 0, -1, 1.5, "7", nil.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement** both functions.
- [ ] **Step 4: Run** — Expected: pass.
- [ ] **Step 5: Commit** `feat: tooltip guild and id rules`.

### Task 2: Options and hooks

**Files:** Modify `AnotherHUD/Misc/Tooltip.lua`, `AnotherHUD/UI/Settings.lua` (`TOOLTIP_BOXES`), `AnotherHUD/Locales/deDE.lua`; Test `tests/test_tooltip.lua`, `tests/test_settings.lua`.

**Interfaces:** Consumes Task 1. Produces defaults `guildRank`, `showIds`; `Tooltip.onId(tip, data)`.

- [ ] **Step 1: Write the failing tests** (fakes as in the existing unit tests, plus `GetGuildInfo`, `GameTooltipTextLeft2` with `GetText` / `SetText`): defaults (guildRank true, showIds false); guild line rewritten for a player; unchanged for a non-player, no guild, a differing line text, a missing `GetGuildInfo`; both unit options off and guildRank off: nothing; `onId` adds a line for a valid id when showIds is on and nothing when off, for a missing id, for a non-integer; the settings test sees four checkboxes in the Tooltip fold-out; the module's settings list has both new checkboxes.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** with the `UNVERIFIED (check in client)` comments; labels "Show guild rank" / "Gildenrang anzeigen", "Show item / spell IDs" / "Item- und Zauber-IDs" (24 characters at most), tooltips in both languages; hook the Item and Spell types next to `hookUnit`.
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: guild rank and item / spell IDs in tooltips`.

### Task 3: Docs

`README.md` (Tooltip section), `docs/DEVELOPMENT.md` (TooltipRules / Tooltip rows), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (remove the Richer tooltips line), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: tooltip guild rank and IDs`.

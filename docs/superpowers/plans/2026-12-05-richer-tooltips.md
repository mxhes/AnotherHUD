# Richer tooltips (class colors, target) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two checkboxes in the Tooltip's Edit Mode panel: class colors on a player's name line, and a "Targeting: X" line on unit tooltips.

**Architecture:** Pure rules in `Core/TooltipRules.lua`; a unit-tooltip hook in `Misc/Tooltip.lua`; the options in the module's `settings`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-richer-tooltips-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` or guarded (a missing call: nothing happens, no error).
- Both options off by default; labels at most 24 characters in en and de plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Secret values: names and class files are only passed to widgets (`SetTextColor`, `AddLine`), never compared or used in arithmetic.
- The Tooltip module off: no extra lines, no recoloring.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.

## Review Focus

- Both options off: the tooltip is untouched.
- A non-player unit with Class colors on: name line not recolored.
- A unit with no target (empty name): no line.
- Target is the player: "Targeting: you".
- Neither unit hook available, or `GetUnit()` returns nil: no error.
- Module off with the options on: nothing added.

---

### Task 1: Tooltip rules

**Files:** Modify `AnotherHUD/Core/TooltipRules.lua`; Test `tests/test_tooltiprules.lua` (the existing rules test file).

**Interfaces:** Produces `TooltipRules.classColor(classFile, colors) -> r, g, b | nil` and `TooltipRules.targetLine(targetName, isPlayer, L) -> text, kind | nil` (`kind` is `"you"` or `"other"`; `L` a table with the two texts through string keys `"Targeting: you"` and `"Targeting: %s"`).

- [ ] **Step 1: Write the failing tests:** classColor returns the three numbers for a known class, nil for a missing class, a non-string class file, and a color without numbers; targetLine: nil for nil / "" / non-string name; ("Bob", false) gives "Targeting: Bob", "other"; (anything, true) gives "Targeting: you", "you".
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: pass.
- [ ] **Step 5: Commit** `feat: tooltip class color and target rules`.

### Task 2: Unit info options and hook

**Files:** Modify `AnotherHUD/Misc/Tooltip.lua`, `AnotherHUD/Locales/deDE.lua`; Test `tests/test_tooltip.lua` (existing Tooltip test file; add cases).

**Interfaces:** Consumes Task 1. Produces defaults `classColor`, `showTarget`; `Tooltip.onUnit(tip)` (the handler, reachable from tests).

- [ ] **Step 1: Write the failing tests** (fake `GameTooltip` with `GetUnit`, `AddLine`, `Show`, line 1 `GameTooltipTextLeft1` with `SetTextColor`; fakes `UnitIsPlayer`, `UnitClass`, `UnitName`, `UnitIsUnit`, `RAID_CLASS_COLORS`): defaults off; both off: nothing; Class colors on a player recolors line 1; a non-player not; Show target adds the line, "you" variant for the player; no target adds nothing; module off adds nothing; `GetUnit` returning nil or missing calls: no error; the settings list has the "Unit info" section with both checkboxes.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** with the `UNVERIFIED (check in client)` comment; labels "Class colors" / "Farben nach Klasse" and "Show target" / "Ziel anzeigen".
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: class colors and target in the unit tooltip`.

### Task 3: Docs

`README.md` (Tooltip section), `docs/DEVELOPMENT.md` (TooltipRules / Tooltip rows), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line reduced to guild rank and item / spell IDs), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: richer tooltips`.

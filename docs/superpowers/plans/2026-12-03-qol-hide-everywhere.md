# QoL Plan 2: Hide on every Edit Mode frame Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A **Hide** checkbox on every frame in Edit Mode, windows excepted: on every Blizzard Edit Mode frame (found from Blizzard's own list of Edit Mode frames, skipping the ones AnotherHUD or AnotherBars manage) and on AnotherHUD's own frames, behind the one QoL switch, now labelled **Hide in Edit Mode**.

**Architecture:** A pure discovery function (`Core/QoLDiscover.lua`) turns Blizzard's registered Edit Mode frames into QoL entries. A frame with a catalog line keeps that entry (id, `also`, `protected`, tip), and the exclusion rules drop frames that are ours or AnotherBars'. `QoL/QoL.lua` defines a child module per discovered entry at login and on the first `PLAYER_ENTERING_WORLD`, then attaches it with Plan 1's `EditMode/System.lua`. Plan 1's hide engine (`QoL/Systems.lua`) hides it. Hide rows use LibEditMode's `hidden` function, so they disappear live when the switch is off, which removes the `/reload`. For AnotherHUD's own frames, `Modules.isShown(id)` (enabled and not hidden outside Edit Mode) replaces `isEnabled` at each visibility gate, and `EditMode/Panel.lua` appends a Hide row to their panels.

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), LibEditMode, the repo's test harness (`lua tests/run.lua`) and luacheck.

**Spec:** `docs/superpowers/specs/2026-12-03-qol-frames-design.md`, section "Hide on every Edit Mode frame" (plus Plan 1's group A sections, which this builds on).

## Global Constraints

- Lua 5.1 only (no `goto`, `//`, `table.unpack`, integer-only APIs).
- Client calls only inside functions, never at file load.
- No taint: never write fields on Blizzard frames or tables (Blizzard's list of Edit Mode frames is **read only**), never replace Blizzard functions; `hooksecurefunc`, method calls and our own frames only. Per-frame state lives in our own tables.
- Nothing touches a protected frame in combat: `ns.Combat.after`. AnotherHUD's secure unit frames show / hide only out of combat.
- A switch that is off installs no hooks. The switch stays off by default and keeps its id `qolsystems`, so saved settings carry over.
- **No Hide on windows.**
- Option labels at most 24 characters, texts through `ns.L` with German in `Locales/deDE.lua`.
- Every client fact not yet confirmed: `UNVERIFIED (check in client)` comment plus a line in `docs/CHECKLIST.md`.
- Branch `feat/qol-hide-everywhere` (off `feat/qol-edit-mode-frames`). Commits `feat:` / `fix:` / `docs:`, one-line summary + short body, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **A unit frame Hide ticked in combat:** nothing secure changes until combat ends. Then the frame hides once, with no error and no blocked action.
2. **A hidden own frame in Edit Mode:** its sample shows and it stays selectable. It hides again on exit, and the Hide row is still there to untick.
3. **The switch turned off while own frames or Blizzard frames are hidden:** every one shows again at once (secure ones after combat), and the Hide rows disappear from the panels without `/reload`.
4. **Blizzard's list is missing or unreadable on Forever:** no error, and the catalog's 10 entries still work exactly as in Plan 1.
5. **Excluded frames:** AnotherHUD's replaced unit frames, cast bar, minimap, XP bar and tooltip, plus AnotherBars' action bars, micro menu and bag bar, never get a Hide row. Blizzard's Raid Frames (not replaced) do.

---

### Task 1: Discovery (pure)

**Files:**
- Create: `AnotherHUD/Core/QoLDiscover.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (after `Core/QoLCatalog.lua`), `docs/DEVELOPMENT.md` (layout row)
- Test: `tests/test_qol_discover.lua`

**Interfaces:**
- Produces: `ns.QoLDiscover.entries(systemFrames, enum, catalog, isExcluded) -> list of entries`, where:
  - `systemFrames` is a list of frame-like tables with `system` (number), `systemIndex` (number|nil), `GetName()` and optional `GetSystemName()`.
  - `enum` is the client's `Enum` table.
  - `catalog` is `ns.QoLCatalog.byGroup("systems")`.
  - `isExcluded(systemKey, indexKey) -> boolean`.
  - Returns entries in the Plan 1 shape (`id`, `group = "systems"`, `label`, `frames`, `frame` = the table itself, `system` = key name, `index` / `indexEnum` when the system has indices, `protected`, `also`, `dockedChat`, `tip`).
- Produces: `ns.QoLDiscover.EXCLUDE`, a list of `{ system = key, index = key|nil, when = "always" | <module id> | "castbar" }`.

Rules:
- Reverse-map `system` through `enum.EditModeSystem` to its key name. Map `systemIndex` through the system's index Enum: `INDEX_ENUM[systemKey]` = `EditModeUnitFrameSystemIndices` for `UnitFrame`, `EditModeAuraFrameSystemIndices` for `AuraFrame`, `EditModeActionBarSystemIndices` for `ActionBar`. Other systems have no index Enum, so they pass the raw `systemIndex` through as `index` with no `indexEnum`.
- A frame whose name is in a catalog entry's `frames[1]` takes that catalog entry, with `frame` added.
- Any other frame gets:
  - `id = "sys_" .. systemKey:lower() .. (indexKey and ("_" .. indexKey:lower()) or "")`
  - `label` = `GetSystemName()` (pcall), else the system key
  - `tip = "Hides this frame outside Edit Mode"`
  - `protected = false`
- Frames whose `system` has no key, and frames `isExcluded` drops, are skipped. Duplicate ids are kept once.
- `EXCLUDE` (all **UNVERIFIED (check in client)**):
  - `ActionBar` (any index), `MicroMenu`, `Bags`, `HudTooltip`: always.
  - `UnitFrame`: `Player` -> `player`, `Target` -> `target`, `Focus` -> `focus`, `Pet` -> `pet`, `Party` -> `party`, `Boss` -> `boss`. These are excluded only while that AnotherHUD module is enabled.
  - `CastBar` -> `castbar`: excluded while `player` is enabled and its `castBar` option is true.
  - `Minimap` -> `minimap`, `StatusTrackingBar` -> `tracking`.

- [ ] **Step 1: Write the failing tests**
  - `maps a registered frame to an entry with system and index keys`: a frame with `system = 3`, `systemIndex = 1` and enum `{ EditModeSystem = { AuraFrame = 3 }, EditModeAuraFrameSystemIndices = { BuffFrame = 1 } }` gives `system = "AuraFrame"`, `index = "BuffFrame"` and `indexEnum = "EditModeAuraFrameSystemIndices"`.
  - `a frame with a catalog line keeps the catalog entry`: `BuffFrame` gives `id = "buffs"` plus the catalog `tip`.
  - `an unknown frame gets a generic entry`: `id = "sys_damagemeter"`, label from `GetSystemName`, tip `"Hides this frame outside Edit Mode"`.
  - `excluded systems are skipped`: ActionBar and MicroMenu are skipped, Raid UnitFrame is kept, Player UnitFrame is skipped when `isExcluded` says so.
  - `unknown system numbers and duplicates are skipped`.
- [ ] **Step 2: Run and see them fail** (`lua tests/run.lua`).
- [ ] **Step 3: Implement** `Core/QoLDiscover.lua`; add it to `.toc` and the layout table.
- [ ] **Step 4: Run tests + luacheck**: all pass, 0 warnings.
- [ ] **Step 5: Commit**: `feat: discover Blizzard's Edit Mode frames for QoL Hide`

### Task 2: Discovered frames get Hide; live rows; switch renamed

**Files:**
- Modify: `AnotherHUD/QoL/QoL.lua`, `AnotherHUD/QoL/Systems.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol.lua`

**Interfaces:**
- Consumes: `ns.QoLDiscover.entries`, `ns.QoLDiscover.EXCLUDE`, Plan 1's `System.attachAll()`, `Systems.refresh(entry)`, `Systems.refreshAll()`, the PLAYER_ENTERING_WORLD / ADDON_LOADED watcher in `Systems.lua`.
- Produces:
  - `ns.QoL.discover() -> count of new child modules`. It reads `EditModeManagerFrame.registeredSystemFrames` **read-only** (**UNVERIFIED (check in client)**; when the field is missing or not a table, it falls back to the catalog entries as in Plan 1). It defines a `qol:<id>` child module for each entry not yet defined, using the Plan 1 child shape. It then calls `System.attachAll()` and `Systems.refreshAll()`. It runs from `Core.init` and the watcher's first `PLAYER_ENTERING_WORLD`, only while `qolsystems` is on, and from `onToggle(on = true)`.
  - `isExcluded` wired to `EXCLUDE` with `ns.Modules.isEnabled` / `ns.Options.get`.
  - The `Systems` engine iterates the defined child modules' entries, not `QoLCatalog.byGroup` alone. It uses `entry.frame` when set, else the names.
  - Every child's Hide control gets `hidden = function() return not ns.Modules.isEnabled("qolsystems") end`. **UNVERIFIED (check in client)**: `hidden` works on Blizzard system panels as it does on our own.
  - `qolsystems.needsReload` is removed (rows hide live, and off already gives frames back), so `Modules.setEnabled` answers false for it.
  - The group label becomes `"Hide in Edit Mode"`, German `"Rahmen ausblenden"`. Its tooltip becomes `"Adds a Hide checkbox to the frames in Edit Mode"`, German to match. Remove the old German key `"Edit Mode frames"` if no code uses it.

- [ ] **Step 1: Write the failing tests**
  - `discover defines a child per registered frame and attaches it`: a fake `EditModeManagerFrame.registeredSystemFrames` holds BuffFrame (catalog), a Damage Meter frame and an ActionBar frame. After `discover()`, `qol:buffs` and `qol:sys_damagemeter` exist and are attached, and there's no ActionBar child.
  - `discover falls back to the catalog without the list`: no `EditModeManagerFrame` gives the 10 catalog children.
  - `discover twice defines nothing new` (returns 0).
  - `a discovered frame hides like a catalog one` (parked under `AnotherHUDQoLHidden`).
  - `Hide rows hide when the switch is off`: a child setting's `hidden()` is false when on and true when off.
  - `turning the switch off needs no reload`: `Checklist.toggle("qolsystems", false)` returns false after attaching.
  - `the switch is labelled Hide in Edit Mode`.
  - `the Player UnitFrame is skipped while AnotherHUD's player module is on, kept when off`.
- [ ] **Step 2: Run and see them fail.**
- [ ] **Step 3: Implement**; update the Plan 1 tests that expect the reload or the old label.
- [ ] **Step 4: Run tests + luacheck**: all pass.
- [ ] **Step 5: Commit**: `feat: Hide on every Blizzard Edit Mode frame`

### Task 3: Hide on AnotherHUD's own frames

**Files:**
- Modify: `AnotherHUD/Core/Modules.lua` (`isShown`), `AnotherHUD/EditMode/Panel.lua` (Hide row), `AnotherHUD/QoL/QoL.lua` (`onToggle` re-applies own frames), and the visibility gates:
  - `AnotherHUD/Units/Base.lua:84` (`enabled(frame)`)
  - `AnotherHUD/Units/Group.lua` (lines 126 / 144 / 185 / 216: visibility uses only)
  - `AnotherHUD/Units/PlayerCastBar.lua:15`
  - `AnotherHUD/Bars/Resource.lua:50`
  - `AnotherHUD/Bars/Tracking.lua:197` / `315`
  - `AnotherHUD/Map/Minimap.lua` (show / hide of our map frame only)
- Test: `tests/test_modules.lua`, `tests/test_panel.lua`, `tests/test_units.lua` (extend "every module's `apply` honors `isEnabled`"), `tests/test_minimap.lua`, `tests/test_tracking.lua`

**Interfaces:**
- Produces:
  - `ns.Modules.isShown(id) -> boolean` = `isEnabled(id)` and not (`isEnabled("qolsystems")` and `ns.Options.get(id, "hide") == true` and not `ns.EditMode.Glue.inEditMode()`). Guard the `Glue` lookup.
  - `Panel.build(spec, types)` appends, for an eligible module (has a frame registered with Glue, `id ~= "tooltip"`, not a `qol:` child), a section `"Quality of life"` with a checkbox `{ key = "hide", label = "Hide", tooltip = "Hides this frame outside Edit Mode; it stays here to select" }`. The section and the checkbox carry `hidden = function() return not ns.Modules.isEnabled("qolsystems") end`.
  - `qolsystems.onToggle` also runs `spec.apply(spec)` for every eligible own module whose `hide` is true (through `Combat.after("qolown:" .. id)`).

Rules:
- At each gate, replace `isEnabled` with `isShown` **only where it decides whether the frame is visible or receives updates**. Keep `isEnabled` where it decides registration, hooks or ownership: for example Minimap's `GetMinimapShape`, its SetParent / SetPoint guards and container handling, and Tracking's hiding of Blizzard's bars.
- A hidden own frame hides Blizzard's counterpart exactly as when shown.
- Secure frames change only out of combat, through the existing `Combat.after` paths.
- Edit Mode: `isShown` is true while Edit Mode is open, so samples show. The modules' existing `onEditMode` re-applies on exit.

- [ ] **Step 1: Write the failing tests**
  - `isShown follows enabled, hide, the switch and Edit Mode` (each combination).
  - `own panels get a Hide row hidden while the switch is off`. Tooltip and `qol:` children get none.
  - Extend the `test_units.lua` loop: for every defined module with a frame, with `hide = true` and the switch on, `apply` leaves the frame hidden. With the switch off it's shown.
  - `a hidden unit frame in combat changes after combat` (`setCombat(true)`, `Options.set("target", "hide", true)` -> still shown; `PLAYER_REGEN_ENABLED` -> hidden).
  - `the minimap hides and shows its frame; GetMinimapShape is unchanged while hidden`.
  - `turning the switch off shows hidden own frames again`.
- [ ] **Step 2: Run and see them fail.**
- [ ] **Step 3: Implement** with German texts ("Hide" exists; add the new tooltip). Mark the secure-frame hide path `UNVERIFIED (check in client)` where it's new.
- [ ] **Step 4: Run tests + luacheck**: all pass.
- [ ] **Step 5: Commit**: `feat: Hide on AnotherHUD's own Edit Mode frames`

### Task 4: Docs

**Files:** `README.md` (Quality of life section: the switch "Hide in Edit Mode"; every frame in Edit Mode gets Hide, except the ones AnotherHUD or AnotherBars handle themselves; AnotherHUD's own frames too, which stay selectable in Edit Mode; turning the switch off brings everything back, no `/reload`; no API or frame names), `CHANGELOG.md` (rewrite the Unreleased bullet), `docs/DEVELOPMENT.md` (QoL section: discovery, exclusions, `isShown`, live rows), `docs/CHECKLIST.md` (one line per UNVERIFIED item from Tasks 1-3: Blizzard's list readable, the exclusion keys, `hidden` on Blizzard panels, a hidden secure unit frame in and out of combat, a hidden minimap, a few discovered frames such as Damage Meter, Cooldown Manager, Raid Frames and Status Bar 2).

- [ ] **Step 1: Write the docs.**
- [ ] **Step 2: Run** `lua tests/run.lua` and `luacheck AnotherHUD`.
- [ ] **Step 3: Commit**: `docs: QoL Hide on every Edit Mode frame`
- [ ] **Step 4: Client check (the player)**: sync, `/reload`, and go through the new CHECKLIST lines.

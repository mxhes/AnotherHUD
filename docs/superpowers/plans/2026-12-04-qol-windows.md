# QoL Windows (group C) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new QoL switch **Windows** (`qolwindows`, off by default) lets the player move Blizzard's windows (Character, Bags, vendor, ...) two ways: with an Edit Mode box, and by dragging the real window by its title bar. Both save to the same spot. Windows get no Hide.

**Architecture:** Windows reuse the group B engine (`QoL/Screen.lua`: placeholder, anchor to it once moved, re-anchor on Blizzard's `SetPoint`, give back on Reset, scale). One catalog line per window (`group = "windows"`) becomes a child module `qol:<id>` of `qolwindows` that is **off until its "Move in Edit Mode" checkbox is ticked** (`defaultEnabled = false`). `QoL/Windows.lua` adds what windows need on top: the cascade start spot, the drag handle over the title bar, the options page checkbox list and **Reset all windows**. Work happens in two phases: Character and Bags first, then a **client spike checkpoint**, then the other windows.

**Tech Stack:** Lua 5.1 WoW addon (Interface 16001, WoW Forever), LibEditMode, Blizzard Settings API, `lua tests/run.lua` with fakes in `tests/fakes.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-03-qol-frames-design.md` (sections "Group C engine", "Agreed frame list" C, "Hide on every Edit Mode frame": windows get no Hide, "Order of work" 4).

## Global Constraints

- No taint: nothing writes fields into Blizzard frames or tables or replaces Blizzard functions; `hooksecurefunc`, method calls on the frames, and our own frames and tables only. Never touch `UIPanelWindows`.
- Nothing that touches a **protected** frame (position, scale, size of a frame it is anchored to) runs in combat (`ns.Combat.after`); protection is `entry.protected or frame:IsProtected()` at that moment. In combat a drag doesn't start.
- A switch that is off installs **no hooks** and creates no frames; turning it on or off needs no `/reload`. Installing the update changes nothing on screen until the player turns it on.
- Windows get **no Hide** ("a hidden window could not be used").
- Option labels at most 24 characters, every `ns.L` text has German in `Locales/deDE.lua`; user-facing text plain English, no em dashes.
- Every client fact not confirmed gets `UNVERIFIED (check in client)` in the code and a line in `docs/CHECKLIST.md`.
- Pure code in `Core/` loads with `h.load` and makes no client calls.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Rulings (from the spec's "Left to the builder")

- **How Blizzard's placement is caught:** only the existing per-frame `SetPoint` hook of `Screen.lua`. Blizzard's panel manager and the bag layout place windows through `SetPoint`, and an anchor survives hide and show, so no panel-manager or `OnShow` hook is added. The spike confirms it; if it fails there, Task 3 adds the missing hook.
- **Blizzard's slots:** we never touch slot data. A moved window may leave an empty slot gap (the next window opens beside it): the accepted limit from the spec, named in the README.
- **Bags:** one entry with `frames = { "ContainerFrameCombinedBags", "ContainerFrame1" }` and `pickShown = true`: the one that is shown is used, else the first that exists.

## Review Focus

1. A window that is not open (or whose Blizzard addon isn't loaded) when the box is moved: it opens at the box later. Test in Task 1.
2. A checked window that was never moved keeps Blizzard's own placement; its box sits at its cascade spot. Test in Task 1.
3. Dragging in combat does nothing; dragging after combat works and ticks the checkbox. Test in Task 2.
4. Unticking a window gives it back to Blizzard's placement and keeps its saved spot for a later tick. Test in Task 1.
5. Reset all windows clears every window's spot in the active layout only, and the windows go back to Blizzard's placement. Test in Task 2.

---

## File Structure

- Create `AnotherHUD/Core/QoLWindowRules.lua` (pure): cascade spot, drop spot.
- Create `AnotherHUD/QoL/Windows.lua`: the switch's work, drag handles, refresh.
- Modify `AnotherHUD/Core/QoLCatalog.lua` (window entries), `AnotherHUD/QoL/QoL.lua` (define `qolwindows` and children), `AnotherHUD/QoL/Screen.lua` (default spot from `spec.cascade`, `pickShown`), `AnotherHUD/EditMode/Glue.lua` (`setPosition`, `forget`), `AnotherHUD/UI/Settings.lua` (Windows list and Reset all windows), `AnotherHUD/AnotherHUD.toc`, `AnotherHUD/Locales/deDE.lua`.
- Tests: `tests/test_qol_window_rules.lua`, `tests/test_qol_windows.lua` (new), `tests/test_qol_catalog.lua`, `tests/test_glue.lua`, `tests/test_settings.lua`.

---

## Phase 1: Character and Bags

### Task 1: The Windows switch, boxes and moving

**Files:**
- Create: `AnotherHUD/Core/QoLWindowRules.lua`, `AnotherHUD/QoL/Windows.lua` (toc: rules after `Core/QoLScreenRules.lua`; `QoL/Windows.lua` after `QoL/Screen.lua`, before `QoL/QoL.lua`)
- Modify: `AnotherHUD/Core/QoLCatalog.lua`, `AnotherHUD/QoL/QoL.lua`, `AnotherHUD/QoL/Screen.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_window_rules.lua`, `tests/test_qol_windows.lua`, `tests/test_qol_catalog.lua`

**Interfaces:**
- Produces: catalog entries `{ id, group = "windows", label, frames, pickShown?, protected, size = { w, h }, tip }`.
- Produces: `ns.QoLWindowRules.cascade(i) -> { point = "CENTER", x = (i - 1) * 24, y = -(i - 1) * 24 }` (i = the window's place in `byGroup("windows")`, 1-based).
- Produces: module `qolwindows` (`label = "Windows"`, `kind = "misc"`, `qol = true`, `defaultEnabled = false`, `tooltip = "Lets you move Blizzard's windows in Edit Mode and by dragging their title bar"`, German label "Fenster"); child modules `qol:<id>` with `parent = "qolwindows"`, `defaultEnabled = false`, `entry`, `cascade = QoLWindowRules.cascade(i)`, `defaults = { scale = 100 }`, `settings` = section "Frame" with only the `scale` slider (as group B), `create = Screen.create`, `apply = Screen.apply`, `onEditMode` (as group B, without `Systems.setEditMode`), `onPosition = Screen.apply`.
- Produces: `ns.QoL.Windows.refreshAll()` (applies every `qolwindows` child that has a placeholder, errors reported per child) and `Windows.setChecked(id, on)` (stores the child's enabled flag with `Modules.setEnabled`, then `Glue.registerAll()` when on, then applies that child).
- Produces in `Screen.lua`: `Screen.create` takes the default spot from `spec.cascade` when the spec has one (else as today); `Screen.frameOf(entry)` with `entry.pickShown` returns the first frame that exists and is shown, else the first that exists.

- [ ] **Step 1: Write the failing tests**

`tests/test_qol_catalog.lua`:
```lua
-- "window entries: character then bags, valid, no tip says hide"
local ids = {}
for _, e in ipairs(ns.QoLCatalog.byGroup("windows")) do assert(ns.QoLCatalog.validate(e)); ids[#ids + 1] = e.id end
h.eq(table.concat(ids, ","), "character,bags")
```
`tests/test_qol_window_rules.lua`: `cascade(1)` is CENTER 0, 0; `cascade(3)` is CENTER 48, -48.

`tests/test_qol_windows.lua` (same `with` / FILES pattern as `tests/test_qol_screen.lua`, plus `Core/QoLWindowRules.lua` and `QoL/Windows.lua`; fake `CharacterFrame`, `ContainerFrameCombinedBags`, `ContainerFrame1`):
```lua
-- "switch off: no box, no hook, nothing on the windows"
-- "switch on, nothing ticked: no box; the windows keep Blizzard's placement"
-- "ticking Character makes its box (AnotherHUDQoLCharacter) at the window's size, at cascade(1), shown only in Edit Mode"
-- "ticked and never moved: CharacterFrame keeps its own points (Review Focus 2)"
-- "moved box: CharacterFrame is anchored CENTER to its box; Blizzard's own SetPoint puts it back on the box"
-- "a window that doesn't exist yet when moved is anchored once it appears (ADDON_LOADED) (Review Focus 1)"
-- "unticking gives the window back and keeps its saved spot; ticking again anchors it there (Review Focus 4)"
-- "bags: with ContainerFrameCombinedBags shown it is the one moved; with only ContainerFrame1 shown, that one"
-- "the child panel has Scale and no Hide"
-- "Character's box and its window wait for combat's end when CharacterFrame is protected"
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `lua tests/run.lua`
Expected: the new cases FAIL.

- [ ] **Step 3: Implement**

Catalog (`UNVERIFIED (check in client)` on every name):

| id | label | frames | size | tip |
| --- | --- | --- | --- | --- |
| character | Character | CharacterFrame | 340 x 425 | Moves the character window |
| bags | Bags | ContainerFrameCombinedBags, ContainerFrame1 (`pickShown = true`) | 380 x 420 | Moves your bags |

Both `protected = false`. `validate` accepts `pickShown` only as a boolean.

`QoL/QoL.lua`: define `qolwindows` after `qolscreen`. Its `onToggle(_, on)`: `Glue.registerAll()` when on, then `Windows.refreshAll()`, and print `L["Reopen Edit Mode to move it"]` when turned on while Edit Mode is open (as group B). Children from `byGroup("windows")`.

`Windows.lua` watcher: an event frame of ours, registered only while `qolwindows` is on, running `Windows.refreshAll()` on every Blizzard_* `ADDON_LOADED`. Windows children are not in `Systems.GROUPS`: they are never parked.

- [ ] **Step 4: Run the tests to see them pass**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD tests
git commit -m "feat: QoL windows switch with Edit Mode boxes (Character, Bags)"
```

---

### Task 2: Dragging, the options list and Reset all windows

**Files:**
- Modify: `AnotherHUD/QoL/Windows.lua`, `AnotherHUD/EditMode/Glue.lua`, `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Core/QoLWindowRules.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_windows.lua`, `tests/test_glue.lua`, `tests/test_settings.lua`, `tests/test_qol_window_rules.lua`

**Interfaces:**
- Consumes: Task 1's children, `Windows.setChecked`, `Screen.frameOf`.
- Produces: `Glue.setPosition(spec, pos)`: saves `pos` for the active layout, places the spec's frame there (Combat.after "pos:" .. id, as today) and calls its `onPosition`; `Glue.forget(spec)`: deletes the spec's saved spot in the active layout, places its frame at its default and calls `onPosition`.
- Produces: `ns.QoLWindowRules.dropPosition(rect, parentW, parentH) -> { point = "CENTER", x, y }` (the window's centre relative to the parent's centre, whole pixels; nil for a missing rect).
- Produces: `Windows.resetAll()` (every `qolwindows` child: `Glue.forget(spec)`).
- Produces in `Settings.lua`: under the Quality of life section, a **Windows** header, one checkbox per window labelled with its window name (tooltip `L["Move in Edit Mode"]`, getter the child's own saved flag (`ns.DB.profile().modules["qol:<id>"].enabled == true`, so it reads ticked even while the switch is off), setter `Windows.setChecked`), then a **Reset all windows** button.

- [ ] **Step 1: Write the failing tests**

```lua
-- test_glue: "setPosition saves for the active layout, places the frame and calls onPosition"
-- test_glue: "forget deletes only the active layout's spot and calls onPosition"
-- test_qol_window_rules: dropPosition of a 200x100 rect at left 700, bottom 400 on 1600x900 -> CENTER 0, 0
-- test_qol_windows:
--   "switch on: each existing window gets a drag handle (ours, a child of the window) over its title bar"
--   "dragging the title bar moves the window (SetMovable, StartMoving, StopMovingOrSizing, SetUserPlaced(false))"
--   "the drop saves the window's spot for the active layout, ticks its checkbox and anchors it to its box"
--   "in combat a drag does not start (no StartMoving) (Review Focus 3)"
--   "switch off: the handles are hidden and ignore the mouse"
--   "Reset all windows clears every window's spot in the active layout only; windows go back to Blizzard (Review Focus 5)"
-- test_settings: "the Windows list has one checkbox per window and a Reset all windows button; the checkbox ticks the child"
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `lua tests/run.lua`
Expected: the new cases FAIL.

- [ ] **Step 3: Implement**

- Drag handle: a `Frame` of ours created with the window as parent (`CreateFrame("Frame", nil, window)`) when the switch is on and the window exists; anchored `TOPLEFT` 0, 0 and `TOPRIGHT` -30, 0 (leaves the close button free), height 24; `EnableMouse(true)` while the switch is on. Its own `OnMouseDown(LeftButton)`: nothing in combat (`InCombatLockdown()`), else `window:SetMovable(true)` and `window:StartMoving()`. `OnMouseUp`: `window:StopMovingOrSizing()`, `window:SetUserPlaced(false)`, then the drop spot (`dropPosition` of the window's rect in UIParent units, as `Screen.lua` computes rects), `Windows.setChecked(id, true)` and `Glue.setPosition(spec, spot)`. These method calls on Blizzard's window are what moving needs; nothing else is set on it. UNVERIFIED (check in client): `SetMovable` / `StartMoving` on the window work out of combat without taint, and `SetUserPlaced(false)` keeps the client's layout cache out of it.
- Settings: the header maker as for the Quality of life header; the button through the global `CreateSettingsButtonInitializer(L["Reset all windows"], L["Reset"], Windows.resetAll, L["Puts every window back where Blizzard places it."])` when it exists (UNVERIFIED); without it, no button.
- German: "Move in Edit Mode" = "Im Bearbeitungsmodus bewegen", "Reset all windows" = "Alle Fenster zurücksetzen", the tooltip and "Reset" as fits (24 characters for labels).

- [ ] **Step 4: Run the tests to see them pass**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD tests
git commit -m "feat: drag QoL windows by their title bar, window list and reset"
```

---

### Spike checkpoint (the player, in the client)

Sync the addon to the client. The player checks, with the Windows switch on and Character and Bags ticked:
- the boxes show at the windows' size; moving a box moves the window when it opens, and it stays there after Blizzard places it (open Character and Bags together, open a vendor, reload);
- dragging each window by its title bar works out of combat, does nothing in combat, ticks its checkbox and moves its box;
- separate bags and combined bags both follow;
- no blocked action in combat, no taint (`/console taintLog 1`);
- whether a moved window leaves an empty slot (the next window opens beside a gap).

**If any of this fails, stop and come back to the player** with what failed before Task 3. If it holds, go on.

---

## Phase 2: The other windows

### Task 3: The rest of the windows

**Files:**
- Modify: `AnotherHUD/Core/QoLCatalog.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_catalog.lua`, `tests/test_qol_windows.lua`

**Interfaces:**
- Consumes: everything from Tasks 1-2 unchanged.

- [ ] **Step 1: Write the failing test**

The window ids in this order: `character,bags,spellbook,talents,professions,collections,groupfinder,achievements,worldmap,bank,mail,vendor,trainer,gossip,quest,auction,friends,guild,calendar,gamemenu`; every entry valid with a German label and tip.

- [ ] **Step 2: Run it to see it fail**

Run: `lua tests/run.lua`
Expected: the order test FAILS.

- [ ] **Step 3: Add the entries**

Retail names, each `UNVERIFIED (check in client)`; `frames` lists alternatives first-found: spellbook `PlayerSpellsFrame`, `SpellBookFrame`; talents `PlayerSpellsFrame`, `ClassTalentFrame`, `PlayerTalentFrame` (if spellbook and talents resolve to the same frame on Forever, keep only spellbook and say so in the report); professions `ProfessionsFrame`, `TradeSkillFrame`; collections `CollectionsJournal`; group finder `PVEFrame`; achievements `AchievementFrame`; world map `WorldMapFrame` (windowed map only: tip says so); bank `BankFrame`; mail `MailFrame`; vendor `MerchantFrame`; trainer `ClassTrainerFrame`; gossip `GossipFrame`; quest `QuestFrame`; auction `AuctionHouseFrame`, `AuctionFrame`; friends `FriendsFrame`; guild `CommunitiesFrame`, `GuildFrame`; calendar `CalendarFrame`; game menu `GameMenuFrame`. Sizes: the window's usual retail size, rounded to 10. Tips: "Moves the <window> window" in plain words. Load-on-demand windows (talents, professions, collections, achievements, auction, guild, calendar, trainer) are picked up by Task 1's `ADDON_LOADED` watcher.

If the spike showed a window needs a panel-manager hook, add it here, guarded (installed only on a window's first anchoring), and test it.

- [ ] **Step 4: Run the tests to see them pass**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD tests
git commit -m "feat: QoL windows for every agreed Blizzard window"
```

---

### Task 4: Docs and the client check list

**Files:**
- Modify: `README.md`, `CHANGELOG.md` (one bullet under `## Unreleased`), `docs/DEVELOPMENT.md` (QoL section and file table: `Core/QoLWindowRules.lua`, `QoL/Windows.lua`, `Glue.setPosition` / `forget`, `pickShown`, `spec.cascade`), `docs/CHECKLIST.md`, the spec's "Order of work" 4 ("Built (Plan 4)", with the spike's outcome).

- [ ] **Step 1: Write the docs**

README: the **Windows** switch (off by default, no reload); tick windows in the options list; move with the Edit Mode box or by dragging the title bar (not in combat); Scale; Reset Position and Reset all windows; untick gives the window back and keeps its spot; no Hide on windows; the empty-slot limit if the spike saw it.

CHECKLIST: one open line per window frame name (or one line listing them); each window stays at its spot after Blizzard places it; dragging; scale; reset; separate and combined bags; taint log; the spike lines that passed marked checked with the date.

- [ ] **Step 2: Check**

Run: `lua tests/run.lua`
Expected: all pass.

- [ ] **Step 3: Commit**

```bash
git add README.md CHANGELOG.md docs
git commit -m "docs: QoL windows"
```

Then the player's client check of the other windows (`docs/CHECKLIST.md`).

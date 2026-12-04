# QoL Screen Elements (group B) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A new QoL switch **Screen elements** (`qolscreen`, off by default) gives Blizzard frames that Edit Mode leaves out (raid manager, vehicle seat, zone text, errors, alerts, ...) an Edit Mode box of ours, from which they can be moved, scaled and hidden.

**Architecture:** One catalog line per frame (`group = "screen"`) becomes a child module `qol:<id>` of `qolscreen`, whose own frame is a placeholder (`AnotherHUDQoL<Id>`) registered through `EditMode/Glue.lua` like the tooltip anchor. `QoL/Screen.lua` anchors Blizzard's frame to the placeholder once it is moved (and hands it back on Reset Position), sets its scale, and hides it with the Plan 1 parking engine (`QoL/Systems.lua`, generalized to both groups). Pure math in `Core/QoLScreenRules.lua`.

**Tech Stack:** Lua 5.1 WoW addon (Interface 16001, WoW Forever), LibEditMode, test harness `lua tests/run.lua` with fakes in `tests/fakes.lua`, lint `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-03-qol-frames-design.md` (sections "Agreed frame list" B, "Group B engine", "Saved state", "Hide on every Edit Mode frame" last bullet).

## Global Constraints

- No taint: nothing writes fields into Blizzard frames or tables or replaces Blizzard functions; `hooksecurefunc`, method calls on the frames, and our own frames and tables only.
- Nothing that touches a **protected** frame (position, parent, scale, visibility) runs in combat (`ns.Combat.after`); protection is `entry.protected or frame:IsProtected()` at the moment of the change. Frames that are not protected may be re-anchored and hidden in combat.
- "Always gone" holds in combat too (the parking engine).
- A switch that is off installs **no hooks**; turning it on or off needs no `/reload`.
- Installing the update changes nothing on screen until the player turns the switch on.
- Option labels at most 24 characters, every `ns.L` text has German in `Locales/deDE.lua`; user-facing text plain English, no em dashes.
- Every client fact not confirmed gets `UNVERIFIED (check in client)` in the code and a line in `docs/CHECKLIST.md`.
- Pure code in `Core/` loads with `h.load` and makes no client calls; client calls only inside functions.
- Commits end with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. A catalog frame that doesn't exist on Forever (name differs): nothing errors, no hook goes in, the placeholder still shows in Edit Mode, and the frame is picked up once it appears (Blizzard_* `ADDON_LOADED`). Test in Task 2 and Task 3.
2. Blizzard re-anchors a moved frame (its own `SetPoint`): it goes back onto our placeholder, once, with no recursion from our own `SetPoint`. Test in Task 3.
3. Reset Position (or a layout without a saved spot) hands the frame back to exactly the points and scale Blizzard had. Test in Task 3.
4. Moving or scaling the raid manager (protected) in combat waits for combat's end. Test in Task 3.
5. Turning `qolscreen` off with frames moved, scaled and hidden gives every frame back at once, hides the placeholders, and Hide in group A still works on its own. Test in Task 3 (move, scale) and Task 2 (hide).

---

## File Structure

- Create `AnotherHUD/Core/QoLScreenRules.lua` (pure): default placeholder spot from a frame's rect, placeholder size, scale clamp.
- Modify `AnotherHUD/Core/QoLCatalog.lua`: the `screen` entries.
- Modify `AnotherHUD/QoL/Systems.lua`: park entries of both `qolsystems` and `qolscreen` children.
- Create `AnotherHUD/QoL/Screen.lua`: placeholders, anchoring, scale.
- Modify `AnotherHUD/QoL/QoL.lua`: define `qolscreen` and its children.
- Modify `AnotherHUD/EditMode/Glue.lua`: `spec.onPosition` callback and `Glue.isMoved(spec)`.
- Modify `AnotherHUD/AnotherHUD.toc`, `AnotherHUD/Locales/deDE.lua`.
- Tests: `tests/test_qol_screen_rules.lua`, `tests/test_qol_screen.lua` (new), `tests/test_qol_catalog.lua`, `tests/test_qol.lua`, `tests/test_glue.lua`.
- Docs (Task 4): `README.md`, `CHANGELOG.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, the spec's "Order of work" line 3.

---

### Task 1: Screen catalog and pure rules

**Files:**
- Create: `AnotherHUD/Core/QoLScreenRules.lua`
- Modify: `AnotherHUD/Core/QoLCatalog.lua` (append entries after `durability`), `AnotherHUD/AnotherHUD.toc` (after `Core/QoLDiscover.lua`), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_screen_rules.lua` (new), `tests/test_qol_catalog.lua`

**Interfaces:**
- Produces: `QoLCatalog.byGroup("screen")`, entries `{ id, group = "screen", label, frames, also?, protected, size = { w, h }, pos? = { point, x, y }, tip }`.
- Produces: `ns.QoLScreenRules.defaultPosition(rect, parentW, parentH, fallback) -> { point = "CENTER", x, y }` where `rect = { left, bottom, width, height }` or nil; `QoLScreenRules.size(frameW, frameH, entrySize) -> w, h`; `QoLScreenRules.scale(percent) -> number` (clamped to 50..150, 100 when not a number, divided by 100).

- [ ] **Step 1: Write the failing tests**

`tests/test_qol_catalog.lua`, new cases:
```lua
-- "screen entries are valid and in the agreed order"
local ids = {}
for _, e in ipairs(ns.QoLCatalog.byGroup("screen")) do
  assert(ns.QoLCatalog.validate(e)); ids[#ids + 1] = e.id
end
h.eq(table.concat(ids, ","),
  "raidmanager,vehicleseat,zonetext,errors,topcenter,alerts,readycheck,rolepoll,bntoast,gmticket")
-- "only the raid manager is marked protected"
-- "ready check and role poll tips warn that a hidden popup can't be answered"
--   (tip contains "can't answer")
-- "validate rejects a screen entry whose pos has no point string"
```
Every label and tip must have a German text (the existing translation test covers new entries once they are in the catalog; check it does).

`tests/test_qol_screen_rules.lua`:
```lua
-- defaultPosition: rect centred at (700, 400) on a 1600x900 parent -> CENTER, x = -100, y = -50
h.eq(R.defaultPosition({ left = 600, bottom = 350, width = 200, height = 100 }, 1600, 900).x, -100)
-- nil rect -> the fallback; nil fallback -> { point = "CENTER", x = 0, y = 0 }
-- a rect with zero width -> fallback
-- size: frame 300x40 -> 300, 40; frame 0x0 or nil -> entry size
-- scale: 100 -> 1; 40 -> 0.5; 200 -> 1.5; "x" -> 1
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `lua tests/run.lua`
Expected: the new cases FAIL (no screen entries, no module `QoLScreenRules`).

- [ ] **Step 3: Add the entries and the rules**

Catalog entries, in this order, with these exact ids, labels and frames (Blizzard's retail names; `UNVERIFIED (check in client)` on every entry except the raid manager, which was seen with `/fstack` on 2026-12-03), `protected = false` unless stated, `size` the placeholder size:

| id | label | frames | also | size | notes |
| --- | --- | --- | --- | --- | --- |
| raidmanager | Raid manager | CompactRaidFrameManager | | 200 x 140 | `protected = true` |
| vehicleseat | Vehicle seat | VehicleSeatIndicator | | 128 x 128 | |
| zonetext | Zone text | ZoneTextFrame | SubZoneTextFrame | 500 x 100 | |
| errors | Error messages | UIErrorsFrame | | 512 x 60 | |
| topcenter | Top center widgets | UIWidgetTopCenterContainerFrame | | 300 x 60 | |
| alerts | Alerts | AlertFrame | | 300 x 100 | |
| readycheck | Ready check | ReadyCheckFrame | | 320 x 100 | |
| rolepoll | Role poll | RolePollPopup | | 300 x 150 | |
| bntoast | Battle.net toasts | BNToastFrame | | 300 x 60 | |
| gmticket | GM ticket | TicketStatusFrame | | 200 x 40 | |

Tips (exact): raid manager "Moves or hides the raid and party manager (markers, Leave Party)"; vehicle seat "Moves or hides the vehicle seat display"; zone text "Moves or hides the zone and subzone text"; errors "Moves or hides the red error and yellow info messages"; top center "Moves or hides the widgets at the top of the screen (capture bars, scores)"; alerts "Moves or hides achievement and loot alerts"; ready check "Moves or hides the ready check; while hidden you can't answer it"; role poll "Moves or hides the role poll; while hidden you can't answer it"; Battle.net "Moves or hides Battle.net friend alerts"; GM ticket "Moves or hides the GM ticket status".

`validate`: a `screen`/`windows` entry may have `pos`, which must then be a table with a string `point` and numeric `x`, `y`. Loss of control stays out of group B: it is an Edit Mode system on Forever (spec, client list 2026-12-03), so group A's discovery covers it.

- [ ] **Step 4: Run the tests to see them pass**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD/Core AnotherHUD/AnotherHUD.toc AnotherHUD/Locales/deDE.lua tests
git commit -m "feat: QoL screen element catalog and placeholder rules"
```

---

### Task 2: The `qolscreen` switch, placeholders and Hide

**Files:**
- Create: `AnotherHUD/QoL/Screen.lua` (toc: between `QoL/Systems.lua` and `QoL/QoL.lua`)
- Modify: `AnotherHUD/QoL/QoL.lua`, `AnotherHUD/QoL/Systems.lua`, `AnotherHUD/Locales/deDE.lua`, `AnotherHUD/AnotherHUD.toc`
- Test: `tests/test_qol_screen.lua` (new; same `with` / FILES pattern as `tests/test_qol.lua`, plus `Core/QoLScreenRules.lua` and `QoL/Screen.lua`), `tests/test_qol.lua`

**Interfaces:**
- Consumes: Task 1's entries and rules; `Systems.refresh(entry)`, `Systems.setEditMode(active)`.
- Produces: module `qolscreen` (`label = "Screen elements"`, `kind = "misc"`, `qol = true`, `defaultEnabled = false`, `tooltip = "Adds Edit Mode boxes to move and hide frames Edit Mode leaves out"`, German label "Bildschirmelemente"); child modules `qol:<id>` with `parent = "qolscreen"`, `entry`, `defaults = { hide = false, scale = 100 }`, `create`, `apply`, `onEditMode`, `settings` (section "Frame": checkbox `hide` "Hide" with the entry's tip; slider `scale` "Scale", tooltip "Size of the frame, in percent.", 50..150 step 5).
- Produces: `ns.QoL.Screen.create(spec)`, `Screen.apply(spec)`, `Screen.refreshAll()`, `Screen.frameOf(entry) -> frame|nil` (first of `entry.frames` that exists).
- Produces: `Systems.GROUPS = { "qolsystems", "qolscreen" }`; `Systems.refreshAll()` refreshes the children of both; its event watcher is on while either group is on; on a Blizzard_* `ADDON_LOADED` it runs `QoL.discover` only while `qolsystems` is on and `ns.QoL.Screen.refreshAll()` while `qolscreen` is on.

- [ ] **Step 1: Write the failing tests**

In `tests/test_qol_screen.lua` (fake `CompactRaidFrameManager`, `ZoneTextFrame`, `SubZoneTextFrame`, `UIErrorsFrame` exist; the other catalog frames are missing):
```lua
-- "the switch is off by default; no placeholder, no hook"
--   after Glue.registerAll(fakeLem): no frame named AnotherHUDQoLRaidmanager; Systems.hooked() == false
-- "switch on: each child gets a placeholder on UIParent, registered with the library, hidden outside Edit Mode"
--   Checklist.toggle("qolscreen", true) -> _G.AnotherHUDQoLZonetext exists, lem has it, IsShown() == false
--   size = the live frame's size when it has one, else the catalog size
--   spec.defaultPosition = QoLScreenRules.defaultPosition(the Blizzard frame's rect, UIParent size)
-- "a child whose Blizzard frame is missing still gets a placeholder (catalog size, CENTER) and no error"
-- "in Edit Mode the placeholder shows its label; with Hide on, the label ends in (hidden)"
--   label text == L["Zone text"] .. " " .. L["(hidden)"] after Options.set("qol:zonetext", "hide", true)
-- "Hide parks the frame and its also-frames outside Edit Mode and gives them back in Edit Mode"
--   ZoneTextFrame and SubZoneTextFrame parked; enter Edit Mode -> both back on UIParent
-- "Hide works with Hide in Edit Mode (qolsystems) off"
-- "Hide on the raid manager waits for combat's end"
-- "switch off gives hidden frames back and hides the placeholders"
-- "a Blizzard_* ADDON_LOADED while only qolscreen is on refreshes screen entries and does not discover"
```
In `tests/test_qol.lua`: the existing group A cases still pass with `Systems.GROUPS`; add "qolsystems off and qolscreen off: the watcher registers nothing".

- [ ] **Step 2: Run the tests to see them fail**

Run: `lua tests/run.lua`
Expected: the new cases FAIL (no `qolscreen`).

- [ ] **Step 3: Implement**

- `QoL/QoL.lua`: define `qolscreen` after `qolsystems`. `onToggle(_, on)`: `ns.EditMode.Glue.registerAll()` when on (creates and registers the children through `create`), then `Screen.refreshAll()`. No `needsReload`. Children are defined at load from `QoLCatalog.byGroup("screen")`.
- Child `create(spec)` = `Screen.create(spec)`: a `Frame` named `"AnotherHUDQoL" .. Id` (id with its first letter upper-cased) on `UIParent`, `EnableMouse(false)`, size from `QoLScreenRules.size`, a dim background texture and a centred label font string in AnotherHUD's existing Edit Mode sample look (`ns.Theme`; no new art), and `spec.defaultPosition` set from the Blizzard frame's rect (`GetLeft`, `GetBottom`, `GetWidth`, `GetHeight`, converted to `UIParent` units with the frame's effective scale divided by `UIParent`'s) or else the entry's `pos`, before Glue registers it. The spot is read once, at create (before we ever anchor the frame).
- `apply(spec)` = `Screen.apply(spec)`: placeholder shown only while `Glue.inEditMode()` and the child is enabled; label text with " (hidden)" (`L["(hidden)"]`, German "(ausgeblendet)") while Hide is on; then `Systems.refresh(spec.entry)`.
- `onEditMode(spec, active)`: `Systems.setEditMode(active)` then `Screen.apply(spec)`.
- `Systems.lua`: `wantHidden` and `framesOf` already work per entry; replace the single `GROUP` with `Systems.GROUPS` in `refreshAll` and `watch`, and make `onEvent` do what the Interfaces block says. Keep every existing behaviour of group A.
- `Screen.refreshAll()`: `apply` every `qolscreen` child that has a placeholder; a failing child is reported (`geterrorhandler`) and does not stop the others.

- [ ] **Step 4: Run the tests to see them pass**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD tests
git commit -m "feat: QoL screen elements switch with Edit Mode boxes and Hide"
```

---

### Task 3: Move and scale

**Files:**
- Modify: `AnotherHUD/EditMode/Glue.lua`, `AnotherHUD/QoL/Screen.lua`
- Test: `tests/test_glue.lua`, `tests/test_qol_screen.lua`

**Interfaces:**
- Consumes: Task 2's children and `Screen.apply`.
- Produces: `Glue.isMoved(spec) -> boolean`: the active layout has a saved position for `spec.id` that is not `spec.defaultPosition`. Produces the optional module callback `spec.onPosition(spec)`, which Glue calls (in a `pcall`, errors to `geterrorhandler`) after `onMove` saved a position and after a `layout` change placed the frames.

- [ ] **Step 1: Write the failing tests**

`tests/test_glue.lua`:
```lua
-- "isMoved: false with no saved spot, true after a move, false after Reset Position (default saved)"
-- "onPosition is called after a move and after a layout change; an error in it does not stop the others"
```
`tests/test_qol_screen.lua`:
```lua
-- "not moved: Blizzard's frame keeps its own points and no SetPoint hook goes in"
-- "moved: the frame is anchored CENTER to CENTER on its placeholder"
-- "Blizzard's own SetPoint on a moved frame puts it back on the placeholder (once, no recursion)"
-- "Reset Position gives back exactly the points the frame had before the first move"
-- "a layout without a saved spot gives the frame back; switching back anchors it again"
-- "scale 150 sets the frame's scale to 1.5; back to 100 restores the scale it had"
-- "the raid manager (protected) moves and scales only after combat; UIErrorsFrame moves at once in combat"
-- "a frame that appears later (ADDON_LOADED) is anchored to its moved placeholder"
-- "switch off: moved and scaled frames get their points and scale back; hooks stay but do nothing"
```

- [ ] **Step 2: Run the tests to see them fail**

Run: `lua tests/run.lua`
Expected: the new cases FAIL.

- [ ] **Step 3: Implement**

- `Glue.lua`: `Glue.isMoved` and the `onPosition` calls as in the Interfaces block. Nothing changes for modules without `onPosition`.
- `Screen.lua`, per entry, in our own tables keyed by frame (never fields on Blizzard's frame):
  - `want moved` = the child is enabled and `Glue.isMoved(spec)`. Then, before the first anchoring, record the frame's points (`GetNumPoints` / `GetPoint(i)`) and scale; anchor with `ClearAllPoints` + `SetPoint("CENTER", placeholder, "CENTER", 0, 0)` inside a busy guard; install one `hooksecurefunc(frame, "SetPoint", ...)` per frame (first anchoring only), which re-anchors when the guard is off and the entry still wants moved (the minimap's pattern in `Map/Minimap.lua`).
  - Not wanted moved but anchored by us: restore the recorded points and drop them.
  - Scale: `QoLScreenRules.scale(Options.get(id, "scale"))` while enabled and not 100 (record the original scale first); back to the original when 100 or off.
  - The placeholder's own scale stays 1 and its size follows the frame size times the scale.
  - Protected (`entry.protected` or `frame:IsProtected()`): the whole change runs in `ns.Combat.after("qolscreen:" .. id, ...)`; others at once.
  - `spec.onPosition = function(spec) Screen.apply(spec) end`; `Screen.apply` runs move and scale before Hide.

- [ ] **Step 4: Run the tests to see them pass**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD tests
git commit -m "feat: move and scale QoL screen elements from Edit Mode"
```

---

### Task 4: Docs and the client check list

**Files:**
- Modify: `README.md`, `CHANGELOG.md` (one bullet under `## Unreleased`), `docs/DEVELOPMENT.md` (QoL section and file table: `Core/QoLScreenRules.lua`, `QoL/Screen.lua`, `Glue.isMoved` / `onPosition`, `Systems.GROUPS`), `docs/CHECKLIST.md`, `docs/superpowers/specs/2026-12-03-qol-frames-design.md` (Order of work 3: "Built (Plan 3)"; group B list: Loss of control is group A)

- [ ] **Step 1: Write the docs**

README: the **Screen elements** switch (off by default, no reload), the ten frames by label, what Hide, Scale and Reset Position do, that the ready check and role poll can't be answered while hidden, that the raid manager only changes out of combat.

CHECKLIST (open lines): each catalog frame name exists on Forever (one line listing the nine UNVERIFIED names); placeholder spot matches where Blizzard draws the frame; moving each frame holds after Blizzard moves it (zone change, vehicle, alerts firing, ready check); the raid manager moved in and out of combat, its buttons still work; scale; Reset Position; hide; switch off gives everything back; taint log with move and hide in combat.

- [ ] **Step 2: Check**

Run: `lua tests/run.lua`
Expected: all pass (docs only).

- [ ] **Step 3: Commit**

```bash
git add README.md CHANGELOG.md docs
git commit -m "docs: QoL screen elements"
```

Then the player's client check (`docs/CHECKLIST.md`).

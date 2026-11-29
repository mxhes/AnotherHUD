# Detached Bars Hide in Vehicles Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** The detached cast bar and resource bar holders show and hide with the Player frame's visibility condition.

**Architecture:**

- `Base.followPlayer(holder, on)` in `Units/Base.lua` sets the holder's visibility. Callers run it inside their own `Combat.after`.
  - It first unregisters the holder's `"visibility"` driver.
  - When `on` and Edit Mode is closed, it registers `UnitState.visibility("player", Options.get("player", "showInVehicle"))`.
  - Otherwise it shows the holder when `on` and hides it when not.
- `PlayerCastBar` apply and Resource apply call it in place of their `holder:Show()` / `holder:Hide()`.
- `PlayerCastBar` gains `onEditMode` (re-apply).
- Resource's `onEditMode` re-applies the holder through the same helper.

**Tech Stack:** Lua 5.1, plain-Lua tests with fakes (`client.drivers[frame]`), luacheck.

**Spec:** `docs/superpowers/specs/2026-11-29-detached-vehicle-design.md`

## Global Constraints

- Lua 5.1, luacheck clean.
- Holder changes stay inside `ns.Combat.after`, as they are now.
- Docs:
  - README: one line in the Player section about detached bars following "Show in vehicle";
  - DEVELOPMENT: the holders paragraph;
  - CHANGELOG: one bullet;
  - CHECKLIST: a client line;
  - BACKLOG: remove the item.

## Review Focus

1. Edit Mode opened while in a vehicle with the option off: the holder shows and can be moved. When Edit Mode closes, it hides again.
2. Detach turned off: no driver is left on the holder (a driver would show it again).
3. The Player module off: the holders are hidden with no driver.

### Task 1: Holders follow the Player's visibility

**Files:**
- Modify: `AnotherHUD/Units/Base.lua`, `AnotherHUD/Units/PlayerCastBar.lua`, `AnotherHUD/Bars/Resource.lua`, and the docs listed above.
- Tests: `tests/test_units.lua`, `tests/test_resource.lua`.

- [ ] **Step 1: Write the failing tests.**
  - `"the detached cast bar follows the Player's visibility"` (test_units):
    - `castDetach` on: `client.drivers[holder].cond == UnitState.visibility("player", true)`;
    - `showInVehicle` false: the condition contains `[vehicleui] hide`;
    - Edit Mode enter: there is no driver and the holder is shown; exit: the driver is back;
    - `castDetach` off: there is no driver and the holder is hidden;
    - Player off: there is no driver.
  - `"the detached resource bar follows the Player's visibility"` (test_resource): the same checks with `resourceDetach`.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the helper and the calls.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, no warnings.
- [ ] **Step 5: Commit** `feat: detached bars hide in vehicles like the Player frame`.

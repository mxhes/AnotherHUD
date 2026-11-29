# Turned-off Unit Frames Stop Their Events Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** A unit frame or group holder that is turned off has no events registered. Turned on again, it has exactly the events it had before.

**Architecture:** `Units/Base.lua` keeps the event options on the frame (`frame.eventOpts`) and gains `listen(frame)` / `quiet(frame)`:

- `turnOff` calls `quiet`;
- `applyFrame` on calls `listen`, which also sets `frame.combat` from `InCombatLockdown()`;
- `Units/Group.lua` does the same for its holder in `holderState`.

**Tech Stack:** Lua 5.1, plain-Lua tests with fakes (`lua tests/run.lua`), luacheck.

**Spec:** `docs/superpowers/specs/2026-11-29-unit-events-off-design.md`

## Global Constraints

- Lua 5.1, luacheck clean.
- Event (un)registering runs at once, in combat too (not protected).
- Docs: DEVELOPMENT (the turn-off paragraph) and the CHANGELOG bullet. The README is not touched (nothing visible).

## Review Focus

1. **On, off, on in Edit Mode:** a slot hidden and shown again while Edit Mode is open still gets its events after Edit Mode closes.
2. **Turned on in combat:** the fade uses the real combat state at once.
3. **Group holder:** its roster event is back after the module is on again, and the members re-order on a roster change.

### Task 1: Events off while turned off

**Files:** modify `AnotherHUD/Units/Base.lua`, `AnotherHUD/Units/Group.lua`, `docs/DEVELOPMENT.md`, `CHANGELOG.md`, `CLAUDE.md` (status, if it lists the item). Test: `tests/test_unit_events.lua` (new).

- [ ] **Step 1: Write the failing tests.** Each one starts the addon from the `.toc` like the module tests do.
  - `"a unit frame turned off has no events, on again the same ones"`:
    - record the target frame's `_events` keys;
    - `Checklist.toggle("target", false)` leaves `next(frame._events) == nil`;
    - `toggle("target", true)` gives the same set again.
  - `"an off frame ignores its events"`: with target off, firing `UNIT_HEALTH` leaves the frame's update uncalled (count `Base.update` calls).
  - `"turned on in combat it fades with the real combat state"`: off, then `setCombat(true)`, then on; `frame.combat == true`.
  - `"a hidden party slot has no events"`: with the Show Player option off, member 1 has no events; on again it has them.
  - `"the party holder drops its roster events while off"`:
    - toggle party off and `GROUP_ROSTER_UPDATE` is not in the holder's `_events`;
    - toggle it on and the event is back.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** `listen` / `quiet` in Base and the holder switch in Group.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, no warnings.
- [ ] **Step 5: Commit** `feat: turned-off unit frames stop their events`.

# Clean screenshots – design

**Why:** hiding the UI for a screenshot takes Alt+Z and remembering to bring it
back. Picked from the 2026-12-05 quality of life list (`docs/BACKLOG.md`:
"Clean screenshots"); the player asked for the design.

## What the player gets

A switch "Hide UI for screenshots" in a new "Screenshots" fold-out on the
Quality of life page (after Camera, before Windows), off by default. While on,
pressing the screenshot key hides the whole interface for the shot and shows it
again as soon as the shot is saved or has failed.

## Approaches

- **Picked:** hide `UIParent` on `SCREENSHOT_STARTED`, show it on
  `SCREENSHOT_SUCCEEDED` / `SCREENSHOT_FAILED`. One frame, no per-frame work;
  every frame of ours and Blizzard's hangs under `UIParent`.
- A hook on `Screenshot()`: runs after the call, too late to hide. Not picked.
- Hiding frames one by one: a list to keep up and restore. Not picked.

## How (builder's calls)

- `Core/QoLShotRules.lua` (pure, tested): `Rules.onStarted(state)` and
  `Rules.onDone(state)` over a state `{ visible, inCombat, hidByUs }`:
  returns `"hide"` (UI visible, not in combat, not already hidden by us),
  `"show"` (we hid it) or nil. Anything else does nothing (the UI was already
  hidden by Alt+Z: never shown by us).
- `QoL/Screenshot.lua` (client): switch `qolshot`, `kind = "misc"`,
  `group = "screenshots"`, `defaultEnabled = false`. One event frame created on
  the first switch-on, registering the three events only while on. On start:
  `Rules.onStarted`; on `"hide"` call `UIParent:Hide()`, remember `hidByUs`, and
  start a 3 s `C_Timer.After` fallback that restores. On done or the fallback:
  `Rules.onDone`; on `"show"` call `UIParent:Show()`. Everything in a pcall;
  a missing call does nothing. Switching off while hidden shows the UI.
- Combat: `UIParent:Hide()` is blocked in combat; a shot in combat is taken
  as it is (no hide, no error).
- `UI/Settings.lua`: a fold-out via `groupSection(..., "screenshots", "Screenshots")`
  (one checkbox); `Checklist.entries` and `Settings.pageOf` know the group.
- Texts through `ns.L`, German in `Locales/deDE.lua`.

## Not included

A hotkey of its own; hiding only part of the UI; keeping the chat.

## Unverified on Forever (check in client)

`SCREENSHOT_STARTED` / `SCREENSHOT_SUCCEEDED` / `SCREENSHOT_FAILED` exist and
fire before the shot is taken; the shot misses the hidden UI; `UIParent:Hide()`
and `Show()` from addon code out of combat. If the hide is too late there is no
cheap fix: the feature is dropped.

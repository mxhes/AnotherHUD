# Camera (max zoom out, follow style, reduced motion) – design

**Why:** the game's camera limits zoom out further than many players want and
its follow behavior and motion effects bother some. Picked from the
2026-12-05 quality of life list (`docs/BACKLOG.md`: "Camera"); the player
chose all three: zoom out, follow style, reduced camera motion.

## What the player gets

A "Camera" fold-out on the Quality of life page (after Tooltip, before
Windows) with three rows. Each is off / "Game default" until the player
changes it; the addon then sets the game's setting at login.

- **Max zoom out:** a dropdown, Game default / Far / Farther / Farthest (factors 5 / 6 / 8, above Forever's own default of 4, reported by the player; whether larger values are accepted is unverified)
  (`cameraDistanceMaxZoomFactor`).
- **Camera follow:** a dropdown, Game default / Smart / Always / Never
  (`cameraSmoothStyle`).
- **Reduce camera motion:** a checkbox (`cameraBobbing` off, the yaw / pitch
  smooth speeds calmer).

Going back to "Game default" / unticked restores the value the game had before
the addon first changed it (saved account-wide in `ns.db.cameraSaved`, like the game settings themselves).

## Approaches

- **Picked:** one module-less feature: a pure rules file plus a small client
  file that reads and writes CVars; rows on the options page read and write
  `Options` of a `camera` module (`kind = "misc"`, no frame, no Edit Mode box).
- A slider for the zoom: needs Settings slider options not used anywhere in the
  addon yet; steps in a dropdown reuse the proven dropdown path. Not picked.
- A CVar applied on every frame / event: needless; once at login and on change.

## How (builder's calls)

- `Core/QoLCameraRules.lua` (pure, tested): the value tables (`ZOOM`, `FOLLOW`,
  `CALM`), `Rules.plan(options) -> { cvar = value | nil }` (nil: leave /
  restore), `Rules.zoomChoices()`, `Rules.followChoices()` for the dropdowns.
  Unknown option values fall back to the default.
- `QoL/Camera.lua` (client): `Camera.refresh()` reads `GetCVar`, saves the
  game's value under `ns.db.cameraSaved[cvar]` the first time it
  changes one, applies `plan` with `SetCVar` in a pcall, restores a saved value
  when a row goes back to default. A CVar `GetCVar` does not know is skipped.
  Called from `Core.init`, on `PLAYER_ENTERING_WORLD` (Blizzard may reset them)
  and after an option changes (`apply` of the module).
- `UI/Settings.lua`: `cameraSection` after `tooltipSection`: two dropdowns and
  one checkbox through proxy settings (as the Tooltip fold-out).
- Texts through `ns.L`; German in `Locales/deDE.lua`.
- Not in combat concerns: CVars are not protected (UNVERIFIED on Forever).

## Not included

Per-character values; zoom hotkeys; a slider.

## Unverified on Forever (check in client)

`cameraDistanceMaxZoomFactor`, `cameraSmoothStyle` (its values 0-4), the motion
CVars' names and calm values; whether the game resets them at login or when its
own options change.

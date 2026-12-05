# Graphics (extra game settings) – design

**Why:** the game has settings that its own graphics window does not show:
HDR strength, grass density, a view distance that goes further, the bloom
glow. Players change them with `/console` lines and forget the old value.
Picked from the 2026-12-05 quality of life list (`docs/BACKLOG.md`: "Graphics
options"); the player wants individual settings, not presets, and not the ones
Blizzard's window already has. The first version: HDR, grass density, view
distance, bloom. Fog, sharpening and latency settings come later.

## What the player gets

A "Graphics" fold-out on the Quality of life page (after Screenshots, before
Windows). Every row starts at "Game default" (or unticked): the addon touches
nothing until a row is changed. Rows:

| Row | Kind | Game setting | Choices |
|---|---|---|---|
| HDR output | checkbox | `HDROutput` | 1 when ticked |
| HDR strength | dropdown | `HDRFactor` | Game default / Soft 1.0 / Medium 1.3 / Strong 1.6 / Full 2.0 |
| Grass density | dropdown | `groundEffectDensity` | Game default / Light 48 / Medium 80 / Dense 128 / Maximum 256 |
| View distance | dropdown | `graphicsViewDistance` | Game default / 5 / 7 / 9 |
| Bloom | dropdown | `bloomEnable`, `bloomUserMult` | Game default / Off / Soft (0.5) / Strong (1.5) |

Going back to "Game default" (or unticking) restores the value the game had
before the addon first changed it. The tooltip of HDR output says it needs HDR
switched on in Windows and a monitor that supports it.

## Approaches

- **Picked:** the Camera pattern: a pure rules file (`plan(options)` ->
  `{ cvar = text }`), a client file that saves the game's value the first time
  a row changes it, applies the plan with `SetCVar` in a pcall and restores on
  default, applied at `PLAYER_ENTERING_WORLD` and after an option changes. The
  save / apply / restore code is shared with Camera (extracted, see below).
- Presets (Performance / Quality): not wanted; the player asked for individual
  settings.
- A free text box for any CVar: too easy to break the game; not picked.

## How (builder's calls)

- `Core/QoLGraphicsRules.lua` (pure, tested): the value tables, `CVARS` (every
  game setting a plan can set), `plan(options)` for options
  `{ hdr = bool, hdrFactor, grass, distance, bloom }` (unknown values = default,
  nothing asked), and `*Choices()` for the dropdowns (default first, labels as
  English texts through `ns.L`).
- Shared helper: move the save / restore loop out of `QoL/Camera.lua` into
  `Core/CVarApply.lua` (`CVarApply.apply(plan, cvars, savedTable, client)`,
  pure over injected `get` / `set`), tested on its own; `QoL/Camera.lua` uses
  it with `ns.db.cameraSaved` and its tests must still pass unchanged.
  Graphics keeps its own table `ns.db.graphicsSaved`.
- `QoL/Graphics.lua` (client): module `graphics`, `kind = "misc"`,
  `group = "graphics"`, no frame, defaults per row, `settings` with dropdown
  controls (so `Options.set` validates the values), `apply` = refresh; an event
  frame for `PLAYER_ENTERING_WORLD` created from `Graphics.listen()` (called
  from `Core.init`); a `SetCVar` in combat waits (`ns.Combat.after`).
- `UI/Settings.lua`: `graphicsSection` after `groupSection(..., "screenshots")`
  built like `cameraSection` (generalize its dropdown helper); `Checklist.entries`
  and `Settings.pageOf` know `group = "graphics"`.
- Texts through `ns.L`; German in `Locales/deDE.lua`; labels at most 24
  characters.
- Docs: README (player words, no CVar names), `docs/DEVELOPMENT.md`
  (layout rows, paragraph), `docs/CHECKLIST.md`, `CHANGELOG.md`,
  `docs/BACKLOG.md` (the graphics line shrinks to the later settings),
  `CLAUDE.md` status.

## Not included

Presets; fog, sharpening, latency and `useHDR*Brightness` settings; a per-raid
variant; a reset-all button (each row restores itself).

## Unverified on Forever (check in client)

Sources are community guides and the Classic CVar list, not the client:
`HDROutput` (0 / 1, default 0), `HDRFactor` (default 2.0, useful range 1.0 to
2.0), `groundEffectDensity` (values up to 256), `graphicsViewDistance` (0 to 9),
`bloomEnable` / `bloomUserMult`. Each is read with `GetCVar`; a missing one is
skipped. Open questions for the client: does each take effect at once or after
a restart / loading screen, does the game reset any at login, does
`graphicsViewDistance` really reach beyond the graphics window's slider.

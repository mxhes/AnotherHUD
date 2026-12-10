# First-run setup wizard (design)

Part 3 of 3 (parts 1 and 2: thanks emote PR 60, options window and minimap button PR 61).
Art approved 2026-12-10: `docs/mockups/14-setup-wizard.html`.

## Intent
A new player gets a short guided setup after the first install: pick a look, choose which parts AnotherHUD draws, switch on the helpful shortcuts, learn where Edit Mode and the options window are.

## Goals
- Four steps as in the mockup: Skin (five cards, applies at once), What AnotherHUD draws (Unit frames, Resource and XP bars, Action bars, Minimap), Small helpers (Thank buffs, Fast loot, Sell junk, Auto repair, Accept quests, Quieter error text), Done (Edit Mode, minimap button / `/ahud`, Run setup again).
- Opens by itself once per account at the first login after a fresh install; Back / Next, Skip setup (counts as done), Finish. Not in combat: it waits for the end of combat.
- Every choice applies as it is made (same calls as the options window). The step is remembered, so a `/reload` mid-way reopens on that step.
- Re-run: a "Setup" page in the options window (text and a "Run setup..." button), a "Run setup again" footer button there, an entry in the minimap button menu, `/ahud setup`.
- The wizard follows the skin (Modern look, Blizzard look on the Blizzard skin) and repaints when the skin changes.

## Non-goals / anti-goals
- Existing users (saved data from before) never see it by itself.
- No new options; no copying from AnotherBars; no profile picking.
- Must not block play: never opens in combat, closes with Esc like the options window (counts as Skip).

## Approaches
1. **Own window built from the options window's drawing kit (chosen).** `UI/SetupWizard.lua` reuses `OptionsWindow.kit` (flat frames, texts, buttons, paint registry), pure `Core/SetupRules.lua` holds steps, parts and helper lists.
2. A mode of the options window (wizard pages inside it): couples two windows with different sizes and lifecycles. Rejected.
3. Blizzard-style tutorial pop-ups: no layout control. Rejected.

## Design
- `Core/SetupRules.lua` (pure): `STEPS = { "skin", "parts", "helpers", "done" }`, `PARTS` (`frames`: player, target, targettarget, focus, pet, party, boss; `bars`: resource, tracking; `actionbars`: the `Settings.bars()` modules; `minimap`: minimap), `HELPERS` = qolthanks, qolfastloot, qoljunk, qolrepair, qolaccept, qolerrors; `stepAfter(step)`, `stepBefore(step)`, `shouldOpen(setup, inCombat)`.
- Account state `ns.db.setup = { done = boolean, step = number }`. `DB.init`: no setup table and saved data existed -> `done = true`; fresh install (no saved data) -> `done = false, step = 1`.
- `UI/SetupWizard.lua`: window `AnotherHUDSetup` (560 x 380, DIALOG strata, movable, Esc = Skip), skin cards drawn from disc and bar pieces, option rows (box, title, description). `open(step?)`, `close()`, `maybeOpen()`. A part's box is checked when any of its modules is on; clicking turns all on or off through `Checklist.toggle` (action bars through `Settings.toggleBar`); a part turned off that needs a reload makes the last step say "Type /reload to apply". Helpers go through `Checklist.toggle`. The skin card calls `Settings.setAll("skin", label)`.
- Entry points: `Core.init` calls `maybeOpen` (waits with `ns.Combat.after`); `/ahud setup`; `OptionsPages` gets a "Setup" page before "About"; `OptionsWindow` footer gets "Run setup again"; the minimap menu gets "Run setup again".
- `OptionsWindow` exposes `kit` (flat, text, line, makeButton, look, repaint registration) and `refresh()` repaints even when the options window was never built.

## Calls I made (change if wrong)
- Closing with Esc counts as Skip.
- "Existing user" means any saved data before this version.
- The Setup page is a normal page with one button, not a nav action.

## Verification
- Tests: SetupRules (steps, shouldOpen), DB first-run versus existing data, wizard wiring with fakes (steps, Back / Next, apply per step, resume, Skip / Finish set done, combat waits, repaint on skin), entry points (`/ahud setup`, page, footer, menu).
- `UNVERIFIED (check in client)`: wizard layout and cards, Esc handling for a second special frame, first-login flow on a fresh account, `PLAYER_REGEN_ENABLED` wait.

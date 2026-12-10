# Options window and minimap button (design)

Part 2 of 3 (part 1: thanks emote, PR 60; part 3: onboarding wizard, own spec).
Art approved 2026-12-10: `docs/mockups/13-options-window.html` (icon A, window, menu).

## Intent
AnotherHUD gets its own options window, like AnotherLedger's, opened by a minimap button and `/ahud`. It replaces the options page in Blizzard's Settings panel, which is built row by row against Blizzard's Settings API and cannot be restyled or extended (no onboarding hook, no skin).

## Goals
- One standalone, movable window in the active skin: Modern (Polaris) or Blizzard look, per the approved mockup; Esc closes it.
- Pages: General, Action bars, Quality of life, Profiles, About. Fold-out sections inside a page (NPC shortcuts, Looting, Quests, Mail, Items, Requests, Errors, Tooltip, Camera, Screenshots, Graphics, Windows).
- Every option on today's Blizzard page is reachable and works the same (same getters, setters, `/reload` hints, profile dialogs, Rings button).
- Minimap button (icon A): left click opens or closes the window, right click a small menu (Open options, Edit Mode, Hide this button), drag around the rim, angle saved per account, switch `minimapButton` (on by default), `/ahud minimap` toggles it.
- The Blizzard Settings entry shrinks to one page with an "Open AnotherHUD options" button.

## Non-goals / anti-goals
- No onboarding, no Setup page, no "Run setup again" button or menu entry (part 3 adds them).
- No new options, no changed defaults, no rewrite of the Edit Mode panels.
- Must not leave two option UIs that can drift apart: the window is the only place option rows are defined.
- No client calls at file load; pure code stays in `Core/` and tested.

## Approaches
1. **Registry-driven (chosen).** A pure `Core/OptionsPages.lua` describes pages, sections and rows as data (`checkbox`, `dropdown`, `button`, `text`, each with label, tooltip, `get`, `set`, choices); a client-only renderer draws them. Rows come from the sources the Blizzard page uses today (`Settings.qolGroups/groupModules/bars/qolWindows`, the profile helpers, the Tooltip / Camera / Graphics row tables), moved out of `UI/Settings.lua` into the model.
2. Copy AnotherLedger's `Options.lua` and re-declare every option in it: duplicates definitions, drifts. Rejected.
3. Keep the Blizzard page and only add a button: does not give a skinned window or a place for onboarding. Rejected.

## Design
- `Core/OptionsPages.lua` (pure): `pages()` -> ordered `{ id, label, sections = { { id, label, fold, rows } } }`; `pageOf(id)` (module id or page name -> page id, replaces `Settings.pageOf`); row constructors. Rows read and write through `ns.Modules`, `ns.Options`, `ns.EditMode.Checklist.toggle`, `ns.DB`, exactly as the Blizzard builders do now.
- `UI/OptionsWindow.lua` (client): frame `AnotherHUDOptions` (`BackdropTemplate`, in `UISpecialFrames`), title bar with version, nav list (2 px accent bar on the chosen page), scrollable page with fold-out sections, footer (Edit Mode button, `/ahud` hint). Widgets (checkbox, dropdown, button, nav item, line) copied and adapted from AnotherLedger's `UI/OptionsPanel.lua` and `UI/Widgets.lua`; colors, sizes and fonts from `Core/Theme.lua` (a `Theme.options` block; the Blizzard skin variant from the Blizzard palette). Position saved in `ns.db`. `Window.open(pageOrModuleId)`, `Window.toggle()`, `Window.refresh()` (re-reads every row; called when a skin or profile changes).
- `UI/Settings.lua` shrinks: `open(id)` routes to the window; `register()` makes a canvas page "AnotherHUD" with the button (canvas pattern as AnotherLedger's `buildPage`); `barsCommand`, `profileCommand`, `registerSlash`, the profile dialogs and the pure helpers (`current`, `setAll`, `skinChoices`, `qolGroups`, `groupModules`, `bars`, `toggleBar`, `qolWindows`) stay. `/ahud` opens the window, `/abars` its Action bars page, `/ahud minimap` toggles the button.
- `UI/MinimapButton.lua` (client) with pure helpers `offset(angle, radius)` and `angleOf(dx, dy)` ported from AnotherLedger's `UI/Minimap.lua` (+ their tests): 31 px round button, icon A drawn from textures in `Media/` (ring, gold center, two bars) tinted per skin, hover edge sky blue, tooltip lines per mockup, drag with `GetCursorPosition`, own small popup menu frame (no dependency on a client menu API). Angle in `ns.db.minimapAngle`; option `minimapButton` in `ns.db`, default true; button on the Minimap's rim even when `Map/Container.lua` collects addon buttons (the container must skip `AnotherHUDMinimapButton`).
- Texts through `ns.L`, German in `Locales/deDE.lua`; labels 24 characters at most.

## Calls I made (change if wrong)
- The window follows the active skin: Blizzard skin gets the Blizzard look, every other skin the Modern look.
- Popup menu is our own frame, not Blizzard's menu API.
- Setup page, "Run setup again" and its menu entry arrive with part 3.
- Page content is scrollable; fold-outs start closed except the first section of a page.
- The old Blizzard page code is deleted, not kept behind a flag.

## Verification
- Tests: `OptionsPages` (page and section order, every module group appears exactly once, `pageOf` for module ids, row get / set round trip with fakes), button geometry (`offset`, `angleOf`), `Settings.open` routing and slash commands, window wiring with fakes (builds, nav switch, fold, toggle, refresh), container skips the button; existing `test_settings.lua` updated.
- `UNVERIFIED (check in client)`, listed in `docs/CHECKLIST.md`: widget templates in `UICheckButtonTemplate` / scroll frame on Forever (AnotherLedger already uses them), `RegisterCanvasLayoutCategory` on Forever, Esc closes via `UISpecialFrames`, drag math with the round / square minimap, button not swallowed by the container, every option of the old page present and working.
- Docs: README (player guide), `docs/DEVELOPMENT.md` (layout table, window and model sections), CHECKLIST, CHANGELOG, `docs/mockups/APPROVED.md` (done).

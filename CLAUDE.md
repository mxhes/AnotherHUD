# AnotherHUD

WoW **Forever** (retail engine, Interface 16001) addon in Lua 5.1: replaces the unit frames (Player, Target, Target of Target, Focus, Pet, Party, Boss, Cast Bar) and adds a class resource bar and XP / Reputation and the minimap, plugged into Blizzard's **Edit Mode**. Part of the player's own UI suite with **AnotherLedger** (`D:\GitRepos\AnotherLedger`). The minimap (decided 2026-11-28) and the action bars (Action Bars 1-8, Stance, Pet Bar, totem bar, radial menu rings) are part of AnotherHUD, not addons of their own: **AnotherBars** (`D:\GitRepos\AnotherBars`) was merged in on 2026-12-04 and is retired. The bars re-skin Blizzard's own action buttons; Blizzard keeps the secure logic. The addon folder is `AnotherHUD/` inside the repo.

**Status** (2026-12-20):
- **Released:** v0.3.0 is the latest (see below). v0.2.0 on CurseForge (project 1821061, tag `v0.2.0`, 2026-12-10): unit frames (Player with cast bar, Target, Target of Target, Focus, Pet, Party, Boss), class resource bar, XP / Reputation bar, minimap (ring, zone, clock, calendar, coordinates, corner buttons, addon container), movable tooltip, the merged action bars (AnotherBars is retired; its settings are copied in once by `Core/BarsCopy.lua`), Quality of life helpers, own options window with minimap button, first-run setup, profiles and Frame look overrides. v0.1.0 was the first release (2026-12-03).
- **v0.3.0** (2026-12-20, tag `v0.3.0`): Graphite skin (mockup 17), the default for new profiles since 2026-12-12 (older profiles keep Modern, DB version 3); setup skin preview (mockup 16); fixes from the 2026-12-20 review. The next release gets its own `CHANGELOG.md` entry on top.
- **Skins:** Graphite (default for new profiles), Modern, Classic, Forge, Slate, Blizzard (`Theme.skinChoices`).
- **Open client checks** live in `docs/CHECKLIST.md`; ideas not built yet in `docs/BACKLOG.md`. The build history per feature is in `CHANGELOG.md` and `docs/superpowers/` (specs and plans, not kept in sync).
- Blizzard's raid frames are used.

Docs:
- `README.md`: player guide (keep it free of texture paths, API names and pixel sizes).
- `docs/DEVELOPMENT.md`: code layout, module registry, Edit Mode glue, secret values, taint rules, saved state, packaging.
- `docs/CHECKLIST.md`: what still has to be confirmed in the client, and release steps.
- `docs/BACKLOG.md`: ideas not built yet.
- `docs/superpowers/`: design specs and plans per feature (history, not kept in sync).

## Working with the player

- **Artwork: mockups first.** Any new or changed art (portrait ring, bar textures, borders, button skins, icons, colors of a new skin) is shown as a mockup and built only after the player approves it. Wait for the answer; don't build "in the meantime".
- **Ask questions.** When a request leaves something open that changes what gets built, ask (one question at a time, with your recommendation) instead of guessing.
- **Other addons are not a source or an inspiration.** Only the player's own addons (AnotherLedger and the rest of the suite) may be copied and adapted. Other installed addons may be read for basic client facts only (how a hook or API call works, whether an API exists), never for design, features, code or art.
- **AnotherLedger is a source.** Its tooling, `Theme.lua`, fonts, skins, widgets, test harness and conventions may be copied and adapted (same author).
- Never put tokens or passwords in files, commits or chat.

## Commands

- Tests: `lua tests/run.lua` from the repo root (plain Lua, no client; exit 1 on failure). Run after every change; all must pass. Local `lua` is 5.4; GitHub Actions also runs 5.1, so write 5.1 code (no `goto`, `//`, `table.unpack`, integer-only APIs).
- Lint: `luacheck AnotherHUD` (`.luacheckrc`; CI fails on any warning). A WoW API the code starts to read goes in its `read_globals`.
- No build step: the client loads files in `.toc` order. Without `Libs/` (packager-fetched, git-ignored) everything but the Edit Mode part works.
- Remote: GitHub `origin` (https://github.com/mxhes/AnotherHUD, public), branch `main`; changes go in through pull requests (`gh`). GitHub only: the project left GitLab on 2026-11-25; don't use GitLab or `glab`. Commits are `feat:` / `fix:` / `refactor:` / `docs:` style, one-line summary plus a short body.

## Architecture (details in `docs/DEVELOPMENT.md`)

- **Modules.** Every replaced frame or feature is one `ns.Modules.define{...}` in its own file (`Units/`, `Bars/` for the resource and XP / Reputation bars, `ActionBars/`, `Map/`, `Misc/`, `QoL/`). Its `settings` list feeds both the Edit Mode panel and the options window (`Core/OptionsPages.lua`, drawn by `UI/OptionsWindow.lua`). UI and Edit Mode code never name a module. New frame = new file + `.toc` line.
- **Unit frames are ours** (`SecureUnitButtonTemplate`; Party and Boss as fixed member frames in a holder (`Units/Group.lua`)); Blizzard's are hidden. The action bars (`ActionBars/`) are ours too, but they re-skin Blizzard's own action buttons; Blizzard keeps the secure logic.
- **Edit Mode** goes through LibEditMode (unmodified, packager external) plus `EditMode/` glue: settings panels, snapping, checklist toggles. Positions per Edit Mode layout; look settings per profile.
- **Pure vs client code** as in AnotherLedger: files in `Core/` are plain Lua and tested with `h.load`; client calls only inside functions, never at file load.
- **Look** lives in `Core/Theme.lua` (colors, fonts, sizes, textures); change it there, not in UI files.

## Conventions and gotchas

- **Secret values**: never do arithmetic, comparisons or `tostring` math on health, power or cast values from the client; pass them to widgets (`SetValue`, `SetText`, curve / color APIs). Tests use fakes that throw on arithmetic to catch this.
- **Combat lockdown**: nothing that touches a secure frame (create, show / hide, anchor, size, attributes) runs in combat; queue it with `ns.Combat.after(fn)` until `PLAYER_REGEN_ENABLED`.
- **Taint**: never write to Blizzard tables or call Blizzard functions that aren't safe from addon code; use `hooksecurefunc` and own frames. Hide Blizzard frames by reparenting to a hidden frame out of combat.
- **Options**: a default in the module's `defaults`, a short `label` (24 characters at most) and a `tooltip`. Read with `Options.get`.
- **Texts** go through `ns.L` (English text as key); add the German text to `Locales/deDE.lua`.
- An unconfirmed client API gets an `UNVERIFIED (check in client)` comment and a line in `docs/CHECKLIST.md`; say in your report it was not run in the client.
- New `.lua` file: add it to the `.toc` and the layout table in `docs/DEVELOPMENT.md`.
- Update the docs in the same change: player-visible behavior in `README.md`, internals in `docs/DEVELOPMENT.md`, client checks in `docs/CHECKLIST.md`. Changelog entries are short (one bullet per player-visible change).
- **Editing on Windows:** edit Lua with the Write / Edit tools; heredocs and `sed` strip backslashes (`Interface\\AddOns\\...`). For scripted multi-file edits write a Python file and run it.

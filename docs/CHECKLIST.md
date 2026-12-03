# AnotherHUD checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

Quality of life (Edit Mode frames): every entry's frame name, Edit Mode
system key, Hide row and Hide checked in the client (2026-12-03). Still open:

- [ ] Chat, docked windows (`GeneralDockManager.DOCKED_CHAT_FRAMES`, else the chat frame's `isDocked` flag, `NUM_CHAT_WINDOWS`; `QoL/Systems.lua`): hide Chat with the Combat Log tab selected: chat area empty; a floating chat window stays.
- [ ] Objective tracker with a quest item tracked (the frame is protected then), hidden, enter combat, open / close Edit Mode: no "blocked" message (`QoL/Systems.lua`, run-time `IsProtected`).
- [ ] A load-on-demand frame (e.g. the talking head) hidden after login is parked once its `Blizzard_*` addon loads (`QoL/Systems.lua`, `ADDON_LOADED` / first `PLAYER_ENTERING_WORLD`).
- [ ] Turning the group on while Edit Mode is open: do the Hide rows show on an already selected panel? (If not, a "reopen Edit Mode" hint may be needed; `QoL/QoL.lua`.)
- [ ] The options page has a section header API for "Quality of life" (`UI/Settings.lua`); without it the checkbox still shows, no header.
- [ ] No taint: `/console taintLog 1`, switch the group on, hide and un-hide entries in and out of combat, open Edit Mode; the log names no AnotherHUD line.

## Release steps

1. `main` is green: `lua tests/run.lua` passes locally and the `test` jobs
   (Lua 5.1 and 5.4) and the `lint` job pass in GitHub Actions.
2. The open checks above are done in the client, or knowingly left for a
   later release.
3. `## Interface:` in `AnotherHUD/AnotherHUD.toc` matches the client
   (`/dump select(4, GetBuildInfo())`, 16001 today).
4. Run the CI workflow by hand on `main` (Actions > CI > Run workflow): the `package-dry-run` job's log lists one
   `AnotherHUD/` folder with the `.toc`, the code and `Libs/` (LibStub,
   CallbackHandler-1.0, LibEditMode), and no `docs/`,
   `tests/` or `CLAUDE.md`.
5. Add the version's entry on top of `CHANGELOG.md` (merged into `main`):
   the packager sends it to CurseForge as the release notes. Keep it short
   and precise: one bullet per player-visible change, one or two lines
   each, about ten bullets at most, small fixes together in one "Fixes:"
   bullet; no internals (refactors, tests, caches), no option details or
   reasons (those go in `README.md`).
6. Tag `main` with the version as a maintainer (`git tag -a v0.1.0 -m ...`,
   then `git push origin v0.1.0`). The tag's workflow run gets the repository secret `CF_API_KEY` (the CurseForge API token, set under Settings > Secrets and variables > Actions). The `package` job builds
   the zip (the `.toc` version comes from the tag), uploads it to CurseForge
   (project 1821061, `## X-Curse-Project-ID` in the `.toc`) and keeps it as the run's artifact for 30 days.
7. Check the `package` job log: `CurseForge ID: 1821061 [token set]` near the
   top and `Uploading ... Success!` before `Packaging complete.`; then the file
   on CurseForge shows the changelog and the game version (the packager maps
   `## Interface: 16001` to `1.60.1`). Without `[token set]` the upload is
   skipped silently. After adding a missing secret, re-run the tag's workflow run (Actions, the run, Re-run all jobs).

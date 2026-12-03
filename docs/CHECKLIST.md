# AnotherHUD checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

Quality of life ("Hide in Edit Mode"): the Blizzard frames from the first version were checked in the client (2026-12-03). Hide on every Edit Mode frame is not checked yet:

- [ ] Blizzard's Edit Mode list is read: with the switch on, Hide shows on Damage Meter, Cooldown Manager, Raid Frames, Status Bar 2 and other frames outside the first list (`QoL.discover`, `Core/QoLDiscover.lua`).
- [ ] The exclusion keys match the client: no Hide on action bars, micro menu, bags or HUD tooltip; none on Player/Target/Focus/Pet/Party/Boss, cast bar, minimap or status tracking bar while the matching AnotherHUD module is on (`QoLDiscover.EXCLUDE`).
- [ ] Hide on a party and a raid unit frame works (for party, AnotherHUD's Party module must be off, since Blizzard's party frame is excluded while it is on; or use a raid frame) in and out of combat, and untick brings it back.
- [ ] Hiding AnotherHUD's minimap works, and it is still selectable in Edit Mode.
- [ ] The "Quality of life" header shows on our own Edit Mode panels with the switch on and goes away with it off.
- [ ] Turning the switch on and off gives every frame back with no `/reload`; Edit Mode shows hidden frames so they can be selected and un-hidden.
- [ ] No taint: `/console taintLog 1`, switch on, hide and un-hide frames in and out of combat, open Edit Mode; the log names no AnotherHUD line.
- [ ] The options page shows the "Quality of life" header (`UI/Settings.lua`).
- [ ] Turning the switch on while Edit Mode is open: do the Hide rows show on an already selected panel? (If not, a "reopen Edit Mode" hint may be needed; `QoL/QoL.lua`.)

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

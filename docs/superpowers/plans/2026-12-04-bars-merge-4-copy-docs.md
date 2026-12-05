# Bars merge, Plan 4: one-time data copy, docs, AnotherBars retired Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** The player's saved AnotherBars data (bar settings, totem bar positions, rings) moves into AnotherHUD once, the docs say AnotherBars is part of AnotherHUD, and the AnotherBars repo is marked retired.

**Architecture:** A pure module `Core/BarsCopy.lua` copies from the `AnotherBarsDB` / `AnotherBarsCharDB` tables into `ns.db` / `ns.chardb`; `Core.init` calls it once, right after `DB.init` and before any module creates a frame. AnotherHUD's own values always win. A flag `barsCopied` in the account DB stops a second copy. The `.toc` lists AnotherBars under `OptionalDeps` so the client loads (and fills `AnotherBarsDB` of) AnotherBars first when it is enabled.

**Tech Stack:** Lua 5.1, plain-Lua tests (`lua tests/run.lua`), luacheck, Markdown docs, git.

**Spec:** `docs/superpowers/specs/2026-12-04-bars-merge-design.md` (sections "One-time copy of the player's AnotherBars data", "Docs and release"); earlier plans `2026-12-04-bars-merge-1-core.md` to `-3-options.md` (Plan 2's "Result" lists the carry-overs this plan takes).

## Global Constraints

- Lua 5.1 only; `lua tests/run.lua` and `luacheck AnotherHUD` pass after every task (0 warnings; a new global read goes in `.luacheckrc`).
- Saved variables are per addon: `AnotherBarsDB` exists only while AnotherBars is enabled (and loads before AnotherHUD only through `OptionalDeps`). The copy runs in a session with both enabled; with AnotherBars disabled it does nothing and leaves `barsCopied` unset.
- What is copied: every profile's bar module settings (old ids mapped: `pet` becomes `petbar`; `bar1`..`bar8`, `stance`, `totem`, `rings`, `micromenu`, `bagbar` keep their ids), the totem bar and other positions per Edit Mode layout (same id mapping), and `rings[charName]`. What is not: the skin (AnotherHUD's wins), `lastLayout`, `version`, `profile.skin`.
- AnotherHUD's own values win over copied ones (fill only what is missing, deeply, `ns.Util.merge`). The old tables are never modified or deleted.
- One chat line, English key with German in `Locales/deDE.lua`: "AnotherBars settings copied: disable AnotherBars and /reload" (24-character limit is for option labels only, not chat lines).
- Docs in the same change: player-visible in `README.md` (no texture paths, API names or pixel sizes), internals in `docs/DEVELOPMENT.md`, client checks in `docs/CHECKLIST.md`, one short bullet per change in `CHANGELOG.md`.
- No push, no tag, no PR, no CurseForge action: the four plans ship as one release the player triggers. The AnotherBars repo gets a local commit only.
- Edit Lua and Markdown with the Write / Edit tools (backslashes survive); commits `feat:` / `fix:` / `docs:` / `test:` with a short body and the trailer the session gives you.

## Review Focus

1. A second login, with `barsCopied` set, copies nothing and prints nothing (test in Task 1).
2. AnotherBars disabled (`AnotherBarsDB` nil), or a non-table, or `profiles` / `modules` / `positions` / `rings` of the wrong type or holding non-table entries: no error, nothing half-copied that breaks AnotherHUD's own tables; a nil `AnotherBarsDB` leaves `barsCopied` unset so enabling both later still copies (Task 1).
3. AnotherHUD already has a value for the same key (a bar's `padding`, a position, a ring list for the same character): the HUD value stays (Task 1).
4. The Pet Bar's saved settings and position land under `petbar`, never under `pet` (that is the Pet unit frame) (Task 1).
5. A character whose AnotherBars profile name differs from its AnotherHUD profile name still gets its bar settings: they also fill the missing bar settings of its active AnotherHUD profile (Task 1; see the ruling below).
6. The copy runs before the bar modules are created in `Core.init`, so a copied `enabled = false` keeps that bar off at once (Task 1).
7. The docs no longer call AnotherBars a separate or installable addon, and nothing in AnotherHUD's docs promises the copy happens with AnotherBars disabled (Task 2).

**Rulings made in this plan (the player may change them):**
- Both addons name profiles; copying "every profile" maps by name (AnotherBars profile `X` fills AnotherHUD profile `X`, created if missing). AnotherBars' per-character active profile (`AnotherBarsCharDB.profile`) cannot be read for other characters, so for the logged-in character the copy also fills the missing bar settings of its active AnotherHUD profile from its AnotherBars active profile. Other characters on a different profile name are not covered; they get the settings of the profile they use (a profile name match) or the defaults.
- A chat line is printed only when something was copied (an empty `AnotherBarsDB` just sets the flag).

---

### Task 1: The one-time copy

**Files:**
- Create: `AnotherHUD/Core/BarsCopy.lua`, `tests/test_barscopy.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (new file after `Core/DB.lua`; `## OptionalDeps:` gains `AnotherBars` first), `AnotherHUD/Core/Core.lua` (`Core.init`), `AnotherHUD/Core/DB.lua` (comment and default for `barsCopied`), `AnotherHUD/Locales/deDE.lua`, `docs/DEVELOPMENT.md` (layout table, saved state, load order), `docs/CHECKLIST.md`
- Test: `tests/test_barscopy.lua`, `tests/test_core.lua` (or the file that tests `Core.init`; use whichever exists)

**Interfaces:**
- Consumes: `ns.Util.merge(dst, defaults)`, `ns.Util.copy`, `ns.DB.DEFAULT_PROFILE`, `ns.L`, `ns.Util.say`.
- Produces: `BarsCopy.ID_MAP: table` = `{ pet = "petbar" }` (any id not in it maps to itself). `BarsCopy.run(db, chardb, barsDb, barsChar) -> copied: boolean`: `db` / `chardb` are `ns.db` / `ns.chardb`; `barsDb` / `barsChar` are the globals `AnotherBarsDB` / `AnotherBarsCharDB` (either may be nil or a non-table). Behavior: returns false and changes nothing when `db.barsCopied` is set or `barsDb` is not a table; otherwise copies as described under Global Constraints, sets `db.barsCopied = true`, and returns true when at least one module setting, position or ring list was copied (false for an empty `barsDb`, flag still set). Never raises on malformed input (wrong types are skipped silently). `Core.init` calls `BarsCopy.run(ns.db, ns.chardb, rawget(_G, "AnotherBarsDB"), rawget(_G, "AnotherBarsCharDB"))` after `ns.DB.keepClassic` and before `ns.Fonts.refresh()`, and says the chat line when it returns true.

- [ ] **Step 1: Write the failing tests** in `tests/test_barscopy.lua` (load `Core/Util.lua`, `Core/DB.lua`, `Core/BarsCopy.lua` with `h.load`; build small `db` tables by hand):
  - copies `profiles.Default.modules.bar1 = { padding = 4 }` and `bar2 = { enabled = false }` into the HUD `Default` profile, creates a HUD profile `Raid` for an AnotherBars profile `Raid`, sets `barsCopied`, returns true;
  - Review Focus 4: `modules.pet = { padding = 2 }` and `positions.Modern.pet = { "TOP", 1, 2 }` land as `petbar`; no `pet` key is created in the HUD tables (a HUD `modules.pet` unit-frame setting stays untouched);
  - Review Focus 3: a HUD `modules.bar1.padding = 8` stays 8 while a missing `modules.bar1.hotkey` is filled; a HUD position `positions.Modern.totem` stays; a HUD `rings["Wren"].list` of the same character stays while another character's ring list is added;
  - the skin is not copied: `profile.skin = "classic"` in AnotherBars does not touch a HUD profile's `skin`; `lastLayout` and `version` are not copied;
  - Review Focus 5: `chardb.profile = "Default"`, `barsChar.profile = "Raid"`: the HUD `Default` profile gains the missing bar settings of AnotherBars' `Raid` profile (without overwriting its own);
  - Review Focus 1: the second `run` with `barsCopied` set returns false and changes nothing (deep-compare the HUD tables before / after);
  - Review Focus 2: `run(db, chardb, nil, nil)` returns false and leaves `barsCopied` nil; `barsDb = "x"`, `{ profiles = 5 }`, `{ profiles = { Default = 5 } }`, `{ profiles = { Default = { modules = { bar1 = 7 } } } }`, `{ positions = { Modern = 3 } }`, `{ rings = { Wren = "x" } }` never raise; an empty table `{}` returns false with the flag set;
  - copied tables are copies, not shared references (mutating the HUD table leaves `barsDb` unchanged).
  - In the `Core.init` test file: with `AnotherBarsDB` global set, `Core.init` has copied before the first module `create` ran (Review Focus 6; record the order with a fake module), and says the chat line once (stub `ns.Util.say`).
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL (no `BarsCopy`).
- [ ] **Step 3: Implement** `AnotherHUD/Core/BarsCopy.lua` (`ns.BarsCopy = BarsCopy`; pure, no client calls at file load), wire `Core.init`, add the `.toc` line and `OptionalDeps`, add `barsCopied = nil` documentation (a comment only; do not add a default, the key must stay unset until the copy ran) in `Core/DB.lua`, and the German text for the chat line in `Locales/deDE.lua`. Approach: build the module id map once; copy each AnotherBars profile's `modules[id]` with `Util.merge(hudModules[mapped], Util.copy(src))`; positions the same per layout name; rings per character name with `Util.merge`; ignore anything whose type is not table.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, 0 warnings.
- [ ] **Step 5: Docs and commit.** `docs/DEVELOPMENT.md`: layout row for `Core/BarsCopy.lua`, a "One-time copy" paragraph under saved state (what is copied, the id map, the flag, why `OptionalDeps`). `docs/CHECKLIST.md`: client checks (with AnotherBars and AnotherHUD both enabled and `AnotherBarsDB` filled, the first login prints the line, bars keep their padding, fade, totem position and the rings; the second login prints nothing; disable AnotherBars, /reload, nothing changes; AnotherBars disabled from the start: no line, no error). Commit `feat: copy the AnotherBars settings into AnotherHUD once`.

### Task 2: Docs and release notes

**Files:**
- Modify: `CLAUDE.md`, `README.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `docs/BACKLOG.md`, `CHANGELOG.md`
- Possibly modify: stale comments naming "Plan 3" (see step 1)

**Interfaces:**
- Consumes: the final names from Plans 1-3 and Task 1 (the options page's three pages, `/abars`, `Core/BarsCopy.lua`).
- Produces: documentation only; the behavior description for the player lives in `README.md`.

- [ ] **Step 1: Find what is stale.** Run `grep -rn "AnotherBars" CLAUDE.md README.md docs/*.md AnotherHUD` and `grep -rn "Plan 3\|arrives with\|until the page" AnotherHUD docs/DEVELOPMENT.md docs/CHECKLIST.md` (history under `docs/superpowers/` is not edited). Read each hit and decide: keep (history, a code origin note such as "moved in from AnotherBars") or rewrite.
- [ ] **Step 2: Edit.**
  - `CLAUDE.md`: line 3 (AnotherBars is part of AnotherHUD since 2026-12-04, retired; the action bars, stance, pet bar and totem bar are ours now, remove "AnotherHUD does not touch Blizzard's action bars"), the Status paragraph (add: bars merged into AnotherHUD 2026-12-04, Plans 1-4 built, release pending, client checks open in `docs/CHECKLIST.md`), and the architecture bullets that say the action bars are not ours (line 32: unit frames are ours, the bars re-skin Blizzard's own action buttons; Blizzard keeps the secure logic). Keep the "Working with the player" rules unchanged.
  - `README.md`: line 3 (part of a small suite with AnotherLedger; AnotherBars is gone), the Action bars section (the three options pages, the per-bar boxes, `/abars`, the one-time copy: "If you used AnotherBars, turn it off: AnotherHUD copies its settings once on the first login with both on, then disable AnotherBars and /reload"), nothing about texture paths or sizes.
  - `docs/DEVELOPMENT.md` and `docs/CHECKLIST.md`: fix the stale lines found in step 1; the CHECKLIST release steps mention one combined release and that the AnotherBars CurseForge project is the player's to delete or keep.
  - `docs/BACKLOG.md`: add AnotherBars' idea: "Radial menu in combat: rings that open and work in combat too, through restricted secure snippets (approach C in `docs/superpowers/specs/2026-11-29-radial-menu-design.md` of the old AnotherBars repo)"; drop the "empty for now" wording in `CLAUDE.md`'s docs list accordingly.
  - `CHANGELOG.md` Unreleased: keep the existing Action bars bullet; add one bullet for the options sub-pages and `/abars`, one for the one-time copy of AnotherBars settings; remove nothing else.
- [ ] **Step 3: Check.** `lua tests/run.lua` and `luacheck AnotherHUD` pass (no code changed except comments); `grep -n "separate addon\|does not touch Blizzard's action bars" CLAUDE.md README.md docs/*.md` returns nothing (Review Focus 7).
- [ ] **Step 4: Commit** `docs: AnotherBars is part of AnotherHUD`.

### Task 3: AnotherBars repo marked retired (local commit only)

**Files (in `D:\GitRepos\AnotherBars`, a separate repo):**
- Modify: `README.md`, `CLAUDE.md`, `docs/BACKLOG.md`

**Interfaces:** none (documentation in another repository).

- [ ] **Step 1: Edit** `D:\GitRepos\AnotherBars\README.md`: a short block at the very top: "**Retired 2026-12-04.** AnotherBars is now part of AnotherHUD (https://github.com/mxhes/AnotherHUD). Install AnotherHUD instead; it copies your AnotherBars settings once." `CLAUDE.md`: a first-paragraph status line that the addon is retired and merged into AnotherHUD (history stays below, no further changes planned, do not start work here). `docs/BACKLOG.md`: its single entry points at AnotherHUD's `docs/BACKLOG.md`.
- [ ] **Step 2: Commit locally** in the AnotherBars repo (`git -C D:\GitRepos\AnotherBars ...`): `docs: retired, part of AnotherHUD now`. Do not push, tag or touch the CurseForge project; check `git -C D:\GitRepos\AnotherBars status` is clean afterwards and say in the report that the branch / remote were left as they were.
- [ ] **Step 3: Memory.** Nothing to change: `another-suite.md` and `suite-core-scrapped.md` already record the merge (2026-12-04).

---

**Left after this plan (for the player):** the in-client checks in `docs/CHECKLIST.md` (sub-pages, the copy, every bar feature under the new names), the release itself (tag, CurseForge), pushing the AnotherBars retirement commit, and deleting or keeping the AnotherBars CurseForge project.

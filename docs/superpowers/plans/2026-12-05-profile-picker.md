# Profile picker Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A "Profiles" fold-out on the General options page: choose this character's profile, create one as a copy, delete one.

**Architecture:** Pure rules in `Core/ProfileRules.lua`; profile operations in `Core/DB.lua`; the fold-out, buttons and popups in `UI/Settings.lua`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-profile-picker-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` or guarded (a missing call: the section shows less, no error).
- Texts through `ns.L`, German in `Locales/deDE.lua`; labels at most 24 characters.
- A profile switch needs a /reload (said in chat); nothing re-applies live.
- "Default" is never deleted; the active profile is never deleted; names 1 to 24 characters, unique ignoring case.
- Edit Mode positions and rings are not copied or touched.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.

## Review Focus

- A new profile is an independent copy: changing it never changes the source (deep copy).
- Deleting a profile another character uses: that character falls back to Default at login (`DB.init`), no error.
- Name edge cases: spaces only, 25 characters, "default" vs "Default", non-string.
- Switching to a missing profile does nothing.
- The fold-out and buttons with `CreateButton` missing: no error.

---

### Task 1: Profile rules and operations

**Files:** Create `AnotherHUD/Core/ProfileRules.lua` (toc after `Core/DB.lua`); Modify `AnotherHUD/Core/DB.lua`; Test `tests/test_profile_rules.lua`, `tests/test_db.lua` (or the existing DB test file).

**Interfaces:** Produces `ProfileRules.MAX = 24`, `ProfileRules.validName(name, existing) -> trimmed|nil, reason` (`existing` a list of names), `ProfileRules.canDelete(name, active) -> boolean`; `DB.profileNames() -> list` (Default first, rest sorted), `DB.setProfile(name) -> boolean`, `DB.copyProfile(newName) -> boolean`, `DB.deleteProfile(name) -> boolean`.

- [ ] **Step 1: Write the failing tests:** validName trims, rejects empty / spaces only / 25 characters / duplicate ignoring case / non-string, accepts 24; canDelete false for Default, the active one, nil; true otherwise. DB: profileNames order; setProfile to an existing profile sets `ns.chardb.profile`, to a missing one false and unchanged; copyProfile makes an independent deep copy (change the copy's module setting, source unchanged), switches the character to it, false for a taken name; deleteProfile removes, false for Default / active / missing.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL.
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: pass; `luacheck AnotherHUD` 0 warnings.
- [ ] **Step 5: Commit** `feat: profile rules and operations`.

### Task 2: Profiles fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Locales/deDE.lua`; Test `tests/test_settings.lua`.

**Interfaces:** Consumes Task 1. Produces `Settings.profileChoices()` (the names for the dropdown), `Settings.pickProfile(name)`, `Settings.newProfile(name)`, `Settings.removeProfile(name)` (each returns the chat line text or nil and false; they set `ns.chardb.profile` through `DB`), popups `ANOTHERHUD_PROFILE_NEW` / `ANOTHERHUD_PROFILE_DELETE`, `profilesSection` on `generalPage` (dropdown, "New profile" and "Delete profile" buttons).

- [ ] **Step 1: Write the failing tests:** `profileChoices` lists names; `pickProfile` switches and says "type /reload"; `newProfile` with a bad name leaves everything unchanged and says why; `removeProfile` refuses Default and the active profile; the General page registers a "Profiles" header and the dropdown; with `CreateButton` missing no error and the dropdown still shows.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement** with the `UNVERIFIED (check in client)` comment; German "Profiles" = "Profile", "New profile" = "Neues Profil", "Delete profile" = "Profil löschen".
- [ ] **Step 4: Run** tests and luacheck — Expected: pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: Profiles section on the General page`.

### Task 3: Docs

`README.md` (Profiles section), `docs/DEVELOPMENT.md` (layout row, Saved state paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` ("Copy game settings to alts" line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: profile picker`.

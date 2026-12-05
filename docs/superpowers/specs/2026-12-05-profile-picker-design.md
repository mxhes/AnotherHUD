# Profile picker – design

**Why:** AnotherHUD keeps its settings (skin, fonts, per-frame and bar
options, the Quality of life switches) in account-wide profiles, and each
character remembers one (`ns.chardb.profile`), but no page lets the player
choose, create or delete a profile, so every character uses "Default". The
player wants alts able to look different. This replaces the backlog idea
"Copy settings to alts" (decided 2026-12-05: the player picked the profile
picker over copying game settings).

## What the player gets

A "Profiles" fold-out on the General options page:

- **Active profile:** a dropdown of all profiles. Picking one marks it for this
  character's next load (`chardb.pending`; the running profile stays until then,
  so nothing mixes). The change needs a /reload:
  the page says "Type /reload to apply" as it does for the Blizzard skin.
- **New profile:** a button; a popup asks for a name and creates the profile
  as a copy of the current one; it becomes this character's profile (with
  the /reload note).
- **Delete profile:** a button; a confirmation first. Not offered for
  "Default" nor for the profile this character uses. Other characters that
  used it fall back to "Default" at their next login (the confirmation says
  so).
- Not part of a profile: Edit Mode positions (per Edit Mode layout) and
  rings (per character).
- Names: 1 to 24 characters, no duplicate (compared ignoring case).

## Approaches

- **Picked:** profile picker with new (copy of current) and delete; a
  /reload applies a switch.
- Switch live without a reload: every frame, bar and QoL switch would have
  to re-apply; risky; not picked.
- Copy game settings between characters: dropped by the player.

## How (builder's calls)

- `Core/ProfileRules.lua` (pure, tested): `validName(name, existing)` returns
  the trimmed name or nil, reason (empty, longer than 24, duplicate ignoring
  case); `canDelete(name, active)` false for `DB.DEFAULT_PROFILE`, the
  active profile, non-strings.
- `Core/DB.lua` (tested): `DB.profileNames()` sorted, Default first;
  `DB.setProfile(name)` sets `ns.chardb.profile` when the profile exists;
  `DB.copyProfile(newName)` deep-copies the active profile (`ns.Util` has a
  copy helper or write one) under `newName`, false when the name is taken;
  `DB.deleteProfile(name)` removes it when `ProfileRules.canDelete`.
  A character whose saved profile is gone already falls back to Default in
  `DB.init`.
- `UI/Settings.lua`: a `profilesSection` on `generalPage` as a fold-out
  (the existing `section` / fallback pattern); dropdown through the
  existing `dropdown` helper pattern with a custom getter / setter; two
  buttons through `api.CreateButton` (guarded; missing = section shows the
  dropdown only); popups `ANOTHERHUD_PROFILE_NEW` (edit box) and
  `ANOTHERHUD_PROFILE_DELETE` (confirm) in `StaticPopupDialogs`, texts
  through `ns.L`; a chat line "Profile X: type /reload to apply".
- UNVERIFIED (check in client): a button initializer in the Settings
  panel, the name popup's edit box (`hasEditBox`), the dropdown listing the
  profiles, a /reload after a switch loading the chosen profile cleanly;
  a `docs/CHECKLIST.md` block.
- Texts through `ns.L`, German in `Locales/deDE.lua`; README, DEVELOPMENT,
  CHANGELOG updated; the backlog line "Copy game settings to alts" removed.

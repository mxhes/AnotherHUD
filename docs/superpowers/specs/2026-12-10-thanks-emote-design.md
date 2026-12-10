# Thanks emote (design)

Part 1 of 3 (then: options window + minimap button, onboarding wizard; each has its own spec).

## Intent
When another player buffs the player in the open world, AnotherHUD does `/thanks` for them. A small social courtesy, automatic, no setup.

## Goals
- Thank a friendly player who puts a helpful aura on the player.
- Only in the open world: not in a dungeon, raid, scenario, arena or battleground.
- Never spam: one thank-you per buffer per 60 seconds.
- A switch on the Quality of life page (`qolthanks`, label "Thank buffs", on by default).

## Non-goals / anti-goals
- No chat text, no whisper, no sound: the emote only.
- No thanks for own buffs, pets, NPCs, or auras that merely refresh or arrive with a full update (login, zoning).
- Must never break in combat or on secret values: if the buffer cannot be read safely, do nothing.

## Approaches
1. **Event `UNIT_AURA` (player) + pure rule (chosen).** Same shape as Accept summons: `Core/QoLThanksRules.lua` (pure, tested) and `QoL/Thanks.lua` (event frame, listens only while on).
2. Poll auras on a timer: wasteful, misses short buffs. Rejected.
3. Combat log: restricted for addons on retail engine, secret-prone. Rejected.

## Design
- `QoLThanksRules.shouldThank(buffer, isOtherPlayer, isFriendly, instanceType, inCombat, lastAt, now)`
  - false unless `buffer` is a non-empty string, `isOtherPlayer` and `isFriendly`
  - false when `instanceType` is not `"none"` (party, raid, pvp, arena, scenario) — `nil` counts as unknown, no thanks
  - false in combat
  - false when `now - lastAt < COOLDOWN` (60 s)
- `QoL/Thanks.lua`: on `UNIT_AURA` with `updateInfo` and not `isFullUpdate`, walk `addedAuras`; for a helpful aura read `sourceUnit` (guarded with `pcall`, secret or nil = skip), resolve name, check `UnitIsPlayer`, not `UnitIsUnit(source, "player")`, `UnitIsFriend`; ask the rule; then `DoEmote("THANK", name)`. Remember `lastAt[name]`. One event frame, created on first switch-on.
- Module: `ns.Modules.define{ id = "qolthanks", kind = "misc", group = "requests", defaultEnabled = true }`; German text in `Locales/deDE.lua`.

## My calls (change if wrong)
- Arena and scenario count as "not the open world" like dungeons and battlegrounds.
- Sits in the existing "Requests" fold-out for now; the new options window may regroup it.
- 60 s cooldown per buffer name, not global.

## Verification
- Tests: rule table (every false path) and wiring test with fakes (like `test_qol_summons.lua`), plus toc test line.
- `UNVERIFIED (check in client)`, listed in `docs/CHECKLIST.md`: `UNIT_AURA` `updateInfo.addedAuras` fields (`isHelpful`, `sourceUnit`) readable out of combat on Forever, `DoEmote("THANK", name)` allowed from addon code, `IsInInstance()` returning `"none"` in the open world.
- Docs: README (player guide), `docs/DEVELOPMENT.md` (layout table), CHECKLIST, CHANGELOG entry.

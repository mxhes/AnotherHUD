# Thanks emote Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Do `/thanks` automatically when another player buffs the player in the open world.

**Architecture:** A pure rule file (`Core/QoLThanksRules.lua`) decides; `QoL/Thanks.lua` listens to `UNIT_AURA` while the switch is on and performs the emote. Same shape as Accept summons (`Core/QoLSummonRules.lua`, `QoL/Summons.lua`).

**Tech Stack:** Lua 5.1, WoW Forever client (Interface 16001), plain-Lua test harness (`lua tests/run.lua`), `luacheck`.

**Spec:** `docs/superpowers/specs/2026-12-10-thanks-emote-design.md`

## Global Constraints

- Module id `qolthanks`, label `"Thank buffs"` (24 characters at most), `kind = "misc"`, `group = "requests"`, `defaultEnabled = true`.
- Cooldown 60 s per buffer name; open world only (`IsInInstance()` second return value `"none"`); never in combat.
- No arithmetic or comparison on client values that may be secret; read the aura source inside `pcall`, skip on any failure.
- No client calls at file load; client globals read via `rawget(_G, name)` inside functions.
- Lua 5.1 code; German text for every new `L[...]` string in `Locales/deDE.lua`.
- Unconfirmed client APIs carry an `UNVERIFIED (check in client)` comment and a `docs/CHECKLIST.md` line.

## Review Focus

- Aura update with `isFullUpdate` (login, zoning): no thanks.
- Own buffs and pet or NPC buffs: no thanks.
- A buff refreshing or several buffs from one player in one update: one emote only.
- `sourceUnit` nil or unreadable (secret): nothing happens, no error.
- Switch off: no listener, no thanks; switch on after being off: works again.

---

### Task 1: Pure rule

**Files:**
- Create: `AnotherHUD/Core/QoLThanksRules.lua`
- Create: `tests/test_qol_thanks_rules.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (after `Core/QoLSummonRules.lua`), `tests/test_toc.lua` if it lists files

**Interfaces:**
- Produces: `ns.QoLThanksRules.COOLDOWN` (60) and `ns.QoLThanksRules.shouldThank(buffer, isOtherPlayer, isFriendly, instanceType, inCombat, lastAt, now) -> boolean` (`lastAt` nil = never thanked).

- [ ] **Step 1: Write failing tests** in `tests/test_qol_thanks_rules.lua` (same `h.load` shape as `test_qol_summon_rules.lua`): `COOLDOWN` is 60; `shouldThank("Gina", true, true, "none", false, nil, 1000)` is true; each of these is false: buffer nil / `""` / non-string, `isOtherPlayer` false, `isFriendly` false, `instanceType` in `party raid pvp arena scenario` and nil, `inCombat` true; cooldown: `lastAt = 950, now = 1000` false, `lastAt = 940, now = 1000` true (exactly 60 s passed).
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL (module missing).
- [ ] **Step 3: Implement** `QoLThanksRules` as specified above; assign `ns.QoLThanksRules`.
- [ ] **Step 4: Run** `lua tests/run.lua` — Expected: all PASS.
- [ ] **Step 5: Commit** `feat: thanks emote rule`.

### Task 2: Event hook and module

**Files:**
- Create: `AnotherHUD/QoL/Thanks.lua`
- Create: `tests/test_qol_thanks.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (`QoL/Thanks.lua` after `QoL/Summons.lua`), `.luacheckrc` (`read_globals`: `IsInInstance`, `DoEmote`, `UnitIsFriend`, `GetTime`, any other not yet listed)

**Interfaces:**
- Consumes: `ns.QoLThanksRules.shouldThank`, `ns.Modules.define`, `ns.Modules.isEnabled`.
- Produces: `ns.QoL.Thanks.onEvent(event, unit, updateInfo)` and `ns.QoL.Thanks.refresh()`; module `qolthanks`.

- [ ] **Step 1: Write failing tests** in `tests/test_qol_thanks.lua`, modelled on `test_qol_summons.lua` (fake client with `IsInInstance`, `UnitIsPlayer`, `UnitIsFriend`, `UnitIsUnit`, `UnitName`, `InCombatLockdown`, `GetTime`, `DoEmote` recording to `s.calls`). Cases: defined `on` by default in group `requests` with label `"Thank buffs"`; a helpful aura from a friendly other player in an open-world `addedAuras` list → `DoEmote("THANK", "Gina")`; second buff 10 s later → no second emote; 61 s later → thanked again; two auras from one player in one update → one emote; `isFullUpdate` → none; `instance` party → none; own aura (`UnitIsUnit(source, "player")`) → none; non-player source → none; harmful aura → none; `sourceUnit` nil → none; accessing `sourceUnit` throws (fake) → none, no error; combat → none; switch off → `client.fire("UNIT_AURA", ...)` does nothing; off then on again works.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: new tests FAIL.
- [ ] **Step 3: Implement** `QoL/Thanks.lua` per the spec's Design section and the Summons pattern: one event frame created at first switch-on, `RegisterUnitEvent("UNIT_AURA", "player")` inside `pcall` (fall back to `RegisterEvent`, with the handler ignoring other units), `refresh()` registers or unregisters by `ns.Modules.isEnabled("qolthanks")`, `lastAt[name]` table, `ns.Modules.define{...}` with tooltip `"Says thanks with an emote when another player buffs you in the open world."`. Include the `UNVERIFIED` comment (fields of `updateInfo.addedAuras`, `DoEmote("THANK", name)` from addon code, `IsInInstance()` value).
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all PASS, no warnings.
- [ ] **Step 5: Commit** `feat: thanks emote for buffs`.

### Task 3: Texts and docs

**Files:**
- Modify: `AnotherHUD/Locales/deDE.lua`, `README.md`, `CHANGELOG.md` (Unreleased bullet), `docs/DEVELOPMENT.md` (layout table rows for both files, plus a short section like the Accept summons one), `docs/CHECKLIST.md` (client checks: buffed by another player outside an instance gets one `/thanks`; none in a dungeon or battleground; none for own or pet buffs; cooldown; no error in combat; `DoEmote` allowed; switch off stops it)

- [ ] **Step 1:** Add German strings for label and tooltip (`"Danke für Buffs"` fits 24 characters; check against `L` length rules) and the README line in the Requests description (no API names).
- [ ] **Step 2:** Update CHANGELOG, DEVELOPMENT, CHECKLIST as listed.
- [ ] **Step 3: Run** `lua tests/run.lua` and `luacheck AnotherHUD` — Expected: all PASS, no warnings (a locale test may check key coverage).
- [ ] **Step 4: Commit** `docs: thanks emote`.

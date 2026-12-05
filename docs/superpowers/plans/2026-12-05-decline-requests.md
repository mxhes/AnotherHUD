# Decline duels and guild invites Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Two Quality of life switches, "Decline duels" and "Decline guild invites" (off by default), in a "Requests" fold-out; a request is declined with a chat line unless it comes from a friend or a member of the player's guild.

**Architecture:** A pure rule `declineRequest` in `Core/QoLRequestRules.lua`; `QoL/Requests.lua` holds both modules and one event frame (like `QoL/Quests.lua`); `UI/Settings.lua` adds a `groupSection` for group `"requests"`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-decline-requests-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` (missing call = do nothing, no error).
- Off by default; labels at most 24 characters in en and de plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Never decline a request from a friend or a guild member; never decline a request whose sender name is unknown.
- Only duels and guild invites; nothing else.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.

## Review Focus

- A friend dueling with Decline duels on: not declined, no chat line.
- A guild member's guild invite (the inviter is in the player's guild) with Decline guild invites on: not declined.
- Unknown inviter (nil or empty name): not declined.
- Only Decline duels on: `GUILD_INVITE_REQUEST` does nothing, and the other way round.
- Both switches off: the events are not registered.
- Player not in a guild: the guild roster calls are not made (and a stranger is declined).

---

### Task 1: Request rule

**Files:**
- Create: `AnotherHUD/Core/QoLRequestRules.lua` (toc after `Core/QoLQuestRules.lua`)
- Test: `tests/test_qol_request_rules.lua`

**Interfaces:**
- Produces: `QoLRequestRules.declineRequest(name, isFriend, isGuildMember) -> boolean`

- [ ] **Step 1: Write the failing tests:** `("Xyz", false, false) == true`; `("Xyz", true, false) == false`; `("Xyz", false, true) == false`; `(nil, false, false) == false`; `("", false, false) == false`; non-string name false.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (file missing).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat: request decline rule`.

### Task 2: Requests module

**Files:**
- Create: `AnotherHUD/QoL/Requests.lua` (toc after `QoL/Quests.lua`)
- Modify: `AnotherHUD/Core/Core.lua` (refresh), `AnotherHUD/EditMode/Checklist.lua` (leave out group `"requests"`), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_requests.lua`, `tests/test_checklist.lua`

**Interfaces:**
- Consumes: `QoLRequestRules.declineRequest`.
- Produces: modules `qolduel` (label "Decline duels", tooltip "Declines duel requests, except from friends and your guild.") and `qolguild` (label "Decline guild invites", tooltip "Declines guild invites, except from friends and your guild."), both `kind = "misc"`, `group = "requests"`, `defaultEnabled = false`; `ns.QoL.Requests.refresh()`, `Requests.onEvent(event, ...)`.

Events (one frame, each registered only while its switch is on):
- `DUEL_REQUESTED(name)`: when `qolduel` is on and the rule says decline, `CancelDuel()` and the chat line `"Declined a duel from %s"`.
- `GUILD_INVITE_REQUEST(inviter, guildName)`: when `qolguild` is on and the rule says decline, `DeclineGuild()`, then `StaticPopup_Hide("GUILD_INVITE")` if it exists, and the chat line `"Declined a guild invite from %s (%s)"`.
- Friend: `C_FriendList.GetFriendInfo(name)` returns a table (non-nil). Guild member: `IsInGuild()` true and one of `GetGuildRosterInfo(i)` (first return, the name, `Ambiguate` not needed) for `i = 1..GetNumGuildMembers()` equals the name; not looked up when not in a guild.

- [ ] **Step 1: Write the failing tests** (fakes: `CancelDuel`, `DeclineGuild`, `StaticPopup_Hide`, `C_FriendList.GetFriendInfo`, `IsInGuild`, `GetNumGuildMembers`, `GetGuildRosterInfo`, `print` capture): defined off, group, labels; switch off: nothing; duel from a stranger declined with the chat line; duel from a friend, from a guild member, with nil name: not declined; guild invite declined with line and popup hidden; guild invite with only Decline duels on: nothing and `GUILD_INVITE_REQUEST` not handled; not in a guild: roster not read; missing calls: no error; checklist leaves out group requests.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement**, with the `UNVERIFIED (check in client)` header. German: "Decline duels" = "Duelle ablehnen", "Decline guild invites" = "Gildeneinladungen ablehnen" is 26 characters, so use "Gildeneinl. ablehnen" (20); the chat lines and tooltips translated; "Requests" = "Anfragen".
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: decline duels and guild invites`.

### Task 3: Requests fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`; Test `tests/test_settings.lua`.

- [ ] **Step 1: Write the failing tests:** add `qolduel` to `npcNs`; page order `{ NPC shortcuts, Looting, Quests, Requests, Windows }` (section, fallback and register header tests; fold-out count 5); `pageOf("qolduel") == "qol"`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement:** `groupSection(..., "requests", "Requests")` after Quests; `pageOf` sorts group `"requests"` into "qol".
- [ ] **Step 4: Run** tests and luacheck — Expected: pass.
- [ ] **Step 5: Commit** `feat: Requests section on the Quality of life page`.

### Task 4: Docs

`README.md` (Decline duels and guild invites section), `docs/DEVELOPMENT.md` (two layout rows, page text, a paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: decline requests`.

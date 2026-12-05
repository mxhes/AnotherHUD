# Skip single gossip Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A "Skip single gossip" switch (off by default) in the NPC shortcuts fold-out that picks the one selectable option of an NPC window, once per conversation.

**Architecture:** A pure rule `pickSingle` in `Core/QoLNpcRules.lua`; `QoL/Gossip.lua` gets the module `qolsingle`, a per-conversation `used` flag cleared on `GOSSIP_CLOSED`, and runs the new rule after the bank / flight map rules found nothing. No settings code: the fold-out already lists the `npc` group.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-skip-single-gossip-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` as in `QoL/Gossip.lua`.
- Off by default; label at most 24 characters plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua`.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and a `docs/CHECKLIST.md` line.
- Never pick with Shift held, with a quest at the NPC, with two or more selectable options, or twice in one conversation; one `SelectOption` per `GOSSIP_SHOW`.

## Review Focus

- A banker with one option and both Instant bank and Skip single on: selected once, not twice.
- One selectable option next to a locked one (status other than 0): the selectable one is picked.
- Only a locked option: nothing picked.
- Conversation chain: the second `GOSSIP_SHOW` without `GOSSIP_CLOSED` picks nothing; after `GOSSIP_CLOSED` it picks again.
- All switches off: `GOSSIP_SHOW` and `GOSSIP_CLOSED` not registered.

---

### Task 1: Single option rule

**Files:**
- Modify: `AnotherHUD/Core/QoLNpcRules.lua`
- Test: `tests/test_qol_npc_rules.lua`

**Interfaces:**
- Produces: `QoLNpcRules.pickSingle(options, numQuests, shift, used) -> gossipOptionID | nil`

- [ ] **Step 1: Write the failing tests:** one option -> its id; one selectable (status 0 or no status) next to a locked one (status 2) -> the selectable id; only a locked option -> nil; two selectable -> nil; `numQuests` 1 -> nil; `shift` true -> nil; `used` true -> nil; nil / empty options -> nil.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (`pickSingle` missing).
- [ ] **Step 3: Implement** `pickSingle`.
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat: single option rule`.

### Task 2: Skip single gossip module

**Files:**
- Modify: `AnotherHUD/QoL/Gossip.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_npc.lua`

**Interfaces:**
- Consumes: `pickSingle`.
- Produces: module `qolsingle` (label "Skip single gossip", tooltip "Picks the only option of an NPC window. Hold Shift for the chat.", `kind = "misc"`, `group = "npc"`, `defaultEnabled = false`); `GOSSIP_CLOSED` handled by the same frame.

- [ ] **Step 1: Write the failing tests** (extend the `gossip(state)` fake with `GOSSIP_CLOSED` fired through `client.fire`): defined off, group npc, label; off: nothing selected; on, one option -> selected; on, two options -> none; a locked option beside it ignored; Shift -> none; a quest at the NPC -> none; second `GOSSIP_SHOW` without close -> none, after `GOSSIP_CLOSED` -> picked again; Instant bank and Skip single both on at a banker with one option -> selected exactly once; with only Skip single on, `GOSSIP_CLOSED` is registered and with all off it is not.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement:** `anyOn` includes `qolsingle`; after the `KINDS` loop finds nothing, if `qolsingle` is on call `pickSingle(options, quests, shift, used)`, then set `used = true` and `SelectOption`; `GOSSIP_CLOSED` clears `used`; `refresh` registers / unregisters both events; define the module with the German texts "Skip single gossip" = "Einzelne Option überspringen" and its tooltip; add an `UNVERIFIED (check in client)` comment for the option `status` field and `GOSSIP_CLOSED`.
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: skip single gossip`.

### Task 3: Docs

`README.md` (a bullet in the NPC shortcuts section; "Four switches" becomes five), `docs/DEVELOPMENT.md` (the `QoLNpcRules` and `QoL/Gossip.lua` rows and the NPC shortcuts paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: skip single gossip`.

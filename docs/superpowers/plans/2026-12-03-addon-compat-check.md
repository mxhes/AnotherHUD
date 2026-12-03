# Other-addon compatibility check Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add an "Other addons" client checklist to AnotherHUD, AnotherBars and AnotherLedger for a pre-release check.

**Architecture:** Docs only. One new checklist section per repo's `docs/CHECKLIST.md`, one branch and one pull request per
repo. No code, no `.toc`, no README or CHANGELOG change (nothing player-visible changes).

**Tech Stack:** Markdown; `gh` for pull requests.

**Spec:** `docs/superpowers/specs/2026-12-03-addon-compat-check-design.md` (AnotherHUD repo)

## Global Constraints

- The addons on the list: Polestar, Mastercraft, OpenMap, TradeSkillMaster, Details!, Plater, Spoken, Deadly Boss Mods, BetterBags, Questie.
- Lines are unchecked `- [ ]` items in the repo's existing checklist style (what to do, what should happen), ending with an empty `Results:` list.
- Other addons are named only as things to test against; no design, feature or code taken from them.
- No code changes; `lua tests/run.lua` and `luacheck <addon folder>` must still pass (sanity, nothing should change).
- Branch `docs/addon-compat-checklist` per repo; commit `docs: other-addon compatibility checklist` with a short body; PR to `main`; turn on Auto-fix after opening.

## Review Focus

- Polestar's XP marks: the line must say they are expected to be missing on our XP bar, so a "missing" result is a known gap, not a surprise.
- Minimap shape: Round and Square each checked with all addons loaded (other addons also define `GetMinimapShape`).
- In combat: every bar line that touches secure frames (BetterBags open, action bars) says "in combat".
- TradeSkillMaster both ways: its own auction house window and with it switched to Blizzard's.
- A full session with every listed addon on ends with BugSack empty and no own-addon lines in `taint.log`.

---

### Task 1: AnotherHUD checklist

**Files:**
- Modify: `D:\GitRepos\AnotherHUD\docs\CHECKLIST.md` (new `## Other addons (pre-release)` section between the `## Open checks` list and `## Modern skin`)
- Also commit: the spec and this plan (`docs/superpowers/specs/...`, `docs/superpowers/plans/...`)

- [ ] **Step 1:** Write the section, one intro line ("All ten addons on, one session; then each line.") and these items:
  minimap pins (Questie, Polestar, OpenMap) on Round and Square, staying put while zooming and moving;
  Round / Square shape stays ours with all addons loaded (`/dump GetMinimapShape()`);
  each listed addon's minimap button reachable in the addon container (DBM, Details!, Plater, Spoken, TSM, Questie, Polestar, Mastercraft, OpenMap where they have one);
  Polestar quest-XP marks on our XP bar (expected missing; note it);
  Mastercraft fishing mode: our frames and minimap hide / come back with it, or stay usable;
  DBM boss fight: Boss frames, Target cast bar, DBM timers don't overlap our frames by default;
  Plater personal bar and our Player frame together, no doubled cast bar;
  movable tooltip with Questie / TSM / Polestar lines (size, spot, pin to cursor);
  Spoken's window next to our frames; Details! window drag over our frames;
  session ends with BugSack empty and no `AnotherHUD` lines in `taint.log`.
- [ ] **Step 2:** Run `lua tests/run.lua` and `luacheck AnotherHUD`; expected: all pass, 0 warnings.
- [ ] **Step 3:** Branch, commit, push, `gh pr create`, turn on Auto-fix.

### Task 2: AnotherBars checklist

**Files:**
- Modify: `D:\GitRepos\AnotherBars\docs\CHECKLIST.md` (new `### Other addons (pre-release)` first under `## Open checks`)

- [ ] **Step 1:** Write the section with these items:
  Action Bars 1-8, Stance, Pet and totem bars in combat with all ten addons on (casts, cooldowns, procs, keybinds);
  BetterBags opened and closed in combat, no blocked-action message;
  bag bar Hide bar and Opacity with BetterBags: hidden bar stays hidden, B / bag keys still open BetterBags;
  Mastercraft fishing mode: the bars hide / come back with it or stay usable, no error;
  DBM boss fight and Plater nameplates: bars and radial menu work;
  session ends with BugSack empty and no `AnotherBars` lines in `taint.log`.
- [ ] **Step 2:** Run `lua tests/run.lua` and `luacheck AnotherBars`; expected: all pass, 0 warnings.
- [ ] **Step 3:** Branch, commit, push, `gh pr create`, turn on Auto-fix.

### Task 3: AnotherLedger checklist

**Files:**
- Modify: `D:\GitRepos\LootLedger\docs\CHECKLIST.md` (replace "None: everything up to the Blizzard skin is confirmed in the client." with a line pointing to a new `### Other addons (pre-release)` under `## Open checks`)

- [ ] **Step 1:** Write the section with these items:
  scan button with TradeSkillMaster's auction house window, and with TSM switched to Blizzard's (button shows, scan runs);
  TSM as price source: values in the Ledger match TSM's tooltip;
  sales and expired auctions through TSM mailing land in the Trade tab;
  looting with Questie and Polestar on: every item counted once;
  item tooltip lines next to TSM's, Questie's and Polestar's (no doubled lines);
  Ledger minimap button in AnotherHUD's addon container and with AnotherHUD off;
  session ends with BugSack empty and no `AnotherLedger` lines in `taint.log`.
- [ ] **Step 2:** Run `lua tests/run.lua` and `luacheck AnotherLedger`; expected: all pass, 0 warnings.
- [ ] **Step 3:** Branch, commit, push, `gh pr create`, turn on Auto-fix.

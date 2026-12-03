# Other-addon compatibility check (pre-release)

## Why

Before a release, the player wants the suite (AnotherHUD, AnotherBars, AnotherLedger) confirmed to work next to the addons
they play with: Polestar, Mastercraft, OpenMap, TradeSkillMaster, Details!, Plater, Spoken, Deadly Boss Mods,
BetterBags, Questie. No breakage has been seen in the client so far (BugSack empty, 2026-12-03).

## Goals, non-goals

- Goal: one "Other addons" section in each repo's `docs/CHECKLIST.md`, one line per thing to confirm in the client.
- Goal: whatever fails in the client gets its own fix, one pull request per fix, after the run.
- Non-goal: code changes before the client run; an in-game compat report command.
- Anti-goal: copying or building on another addon's design or features (other addons are read for client facts only).

## Approaches

1. **Checklist, then fix only what fails** (picked): cheap, builds nothing blind; fixes come from what the player sees.
2. Checklist plus fixing the likely gaps now (Polestar XP marks, minimap shape): untestable until the client, and
   building on Polestar's feature works against the own-addons rule.
3. Checklist plus a `/ahud compat` report: a new feature right before a release.

## Where the addons overlap (recon, client facts only)

- **Minimap** (AnotherHUD): Questie and Polestar pins, OpenMap, Mastercraft, and minimap buttons (LibDBIcon) of DBM,
  Details!, Plater, Spoken, TradeSkillMaster, Questie. Several of them also define or read `GetMinimapShape`; ours is
  defined only when nobody else did.
- **XP bar** (AnotherHUD): Polestar marks quest XP on Blizzard's status tracking bars, which AnotherHUD hides.
- **Mastercraft fishing mode** hides UI and keeps `MinimapCluster`; our frames are not Blizzard's.
- **Action bars** (AnotherBars): Mastercraft watches action bar tables for taint; no addon on the list replaces bars.
- **Bags** (BetterBags, Polestar, Mastercraft): they use Blizzard's bags; BetterBags also uses `BagsBar`, which
  AnotherBars can hide or fade (Hide bar / Opacity on the micro menu and bag bar).
- **Auction house, mail, tooltips** (AnotherLedger): TradeSkillMaster replaces the auction house window that the Ledger
  scan button hangs on; TSM is also a Ledger price source; item tooltips get lines from TSM, Questie, Polestar and Ledger.
- **Plater, Details!, DBM, Spoken**: nothing touching our frames beyond minimap buttons and tooltips.

## The checklist lines (per repo)

- AnotherHUD: Questie / Polestar / OpenMap pins on Round and Square, zoom keeps them placed; every listed addon's
  minimap button reachable (addon container); Round / Square shape still ours with all addons loaded; Polestar XP marks
  (expected missing: note it); Mastercraft fishing mode hides and restores our frames sensibly; DBM boss fight with
  our Boss frames and cast bar; Plater personal bar next to our Player frame; tooltip spot with Questie / TSM lines;
  no errors in BugSack and no AnotherHUD lines in `taint.log` after a session with all addons.
- AnotherBars: action bars, stance, pet, totem bars in combat with all addons loaded; Mastercraft fishing mode;
  BetterBags open in combat; bag bar Hide bar / Opacity with BetterBags (bag keys still open BetterBags); no taint lines.
- AnotherLedger: scan button with TSM's auction house UI (and with TSM switched to Blizzard's); TSM price source values;
  looting with Questie / Polestar loot handling; mail with TSM mailing; tooltip lines next to TSM's; minimap button.

## Left to the builder

Exact wording of each line; where the section sits in each checklist (before release steps).

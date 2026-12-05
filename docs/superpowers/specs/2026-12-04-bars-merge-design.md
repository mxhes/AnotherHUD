# AnotherBars into AnotherHUD: design

Date: 2026-12-04. Status: approach A picked; design for the player's
approval.

## Intent and why

The player wants **one download**: install AnotherHUD and get the whole HUD,
action bars included. AnotherBars (Action Bars 1-8, Stance, Pet, totem bar,
radial menu rings, micro menu and bag bar options, proc glow, fading,
padding) moves into AnotherHUD and is retired. AnotherHUD's options page is
split into Blizzard Settings sub-pages ("tabs").

This replaces the 2026-11-28 decision that the suite's addons stay
stand-alone, for AnotherBars only. AnotherLedger stays its own addon.

The CurseForge releases are not public yet and the player is the only user,
so there is no public migration to manage (no stub release, no
both-installed guard).

## Goals

- Everything AnotherBars does today works inside AnotherHUD, with the same
  look in every skin and the same Edit Mode panels.
- One core: one Theme, Modules, Options, DB, Combat, Util, Edit Mode glue,
  test harness. No second copy that can drift.
- The player's own bar settings, totem bar position and rings come along
  (one-time copy, below).
- The options page becomes AnotherHUD with sub-pages.
- The action bars are on by default, also for a fresh AnotherHUD install.

## Non-goals

- No new bar features (AnotherBars' backlog item, rings in combat, moves to
  `docs/BACKLOG.md` unchanged).
- No own options window with tabs, no new art.
- No "Unit frames" or "Minimap" sub-page yet: their options live in Edit
  Mode; a page is added when there is something to put on it.
- No hand-over stub release of AnotherBars, no guard for both addons
  installed (the player disables AnotherBars).
- AnotherLedger is not touched.

## Anti-goals (a failure even if it works)

- The player loses their rings or bar settings.
- Two Themes / two module registries living on inside AnotherHUD.
- A look change in any skin: the bars must look exactly as in AnotherBars
  v0.1.0 (approved art, AnotherBars `docs/mockups/APPROVED.md` §4-§10), the
  unit frames as in AnotherHUD v0.1.0.

## Constraints

- Lua 5.1, secret values, combat lockdown and taint rules as in
  `CLAUDE.md`. All tests and luacheck pass after every step.
- Saved variables are per addon: `AnotherBarsDB` is only loaded while
  AnotherBars is enabled. The one-time copy runs in a session with both
  addons enabled.
- Module ids collide: both addons have `pet` (AnotherHUD's Pet unit frame,
  AnotherBars' Pet Bar). The Pet Bar gets a new id (proposed `petbar`);
  `bar1`..`bar8`, `stance`, `totem`, `rings`, `micromenu`, `bagbar` stay.
  The copy maps old ids to new ones.
- Global frame names `AnotherBars*` (ring launchers, ring slots, ring
  buttons, totem slots, totem bar) become `AnotherHUD*`. Ring keys are
  override bindings set from saved ring data, so no keybind is lost.
- Media: Inter and `Rounded.tga` already exist in AnotherHUD; Glow, Rings,
  Shapes (`Disc.tga` also exists in `Media/Units`) move in; texture paths
  change from `AnotherBars` to `AnotherHUD`.

## Approaches considered

- **A. Bars onto AnotherHUD's core (picked).** Bar code moves in and uses
  AnotherHUD's Modules / Options / DB / Theme; those grow what the bars
  need. One core, drift ends. Biggest one-time job. Picked because the why
  is one addon kept in one place.
- **B. Two cores in one folder.** AnotherBars files under their own
  namespace with their own Theme / Modules / DB, glue keeps Skin and Font in
  step. Fastest, but keeps two drifting copies inside one addon.
- **C. Bundle two folders in one download.** One zip, still two option
  pages, two saved variables, two cores. Ruled out: no single options page.

## Decided with the player

- AnotherBars is retired (not kept alongside); no stub release.
- Options: Blizzard Settings sub-pages, no own window.
- Pages:
  - **AnotherHUD** (General): Skin, Font, Outline, Text shadow, for every
    unit frame and every bar.
  - **Action bars**: on / off per bar (Bars 1-8, Stance, Pet Bar, Totem
    bar, as AnotherBars' page has them today), the Rings... button.
  - **Quality of life**: today's switches and the Windows list.
- One Skin for everything. Switching into or out of the Blizzard skin still
  needs a /reload for the bars (AnotherBars' pin); the page says so.
- `/abars` (and `/anotherbars`) stay as aliases that open the Action bars
  page; their subcommands (`version`, `fade`, `rings`) keep working.
- Edit Mode unchanged: each bar keeps its own panel (padding, fading, ...).
- Action bars on by default.

## The design

### Skin and fonts of the bars (my calls)

- AnotherHUD keeps a skin per unit frame (`skin` option, Edit Mode);
  `profile.skin` is only the value last picked on the page. The bars have
  no skin option of their own: they draw in `Settings.current("skin")`, the
  skin the General page shows (the picked one, else the Player frame's).
  They never fall back to Classic on their own. The bars' `Look.skin()`
  reads this, keeping AnotherBars' pin for a native-skin switch.
- Skin ids match in both addons but the entries do not (the `blizzard`
  entry: AnotherBars has `native = true, border = "native", buttons =
  "flat"`, its palette built with `derive(..., {panelTint})`; AnotherHUD
  has `border = "round", buttons = "bronze"`, `palette(..., {panelArtTint})`).
  The bars keep their own skin entries and palettes under bar keys of the
  merged Theme (e.g. `Theme.barSkins`), so neither side's look changes.
  Folding them into one table is later work, only with the look unchanged.
- The bars have no Font / Outline / Shadow controls in Edit Mode. Their
  texts (hotkey, count, macro, cooldown, ring and totem texts) follow
  `Settings.current("fontFace" | "fontOutline" | "fontShadow")` through
  `ns.Fonts`. Defaults give the v0.1.0 look (the skin's font).

### Core merge (AnotherHUD's files win and grow what the bars need)

- **Modules**: add AnotherBars' `system = { index | name }` field (settings
  on Blizzard's own Edit Mode panels via `EditMode/System`). Kinds stay
  `unit | bar | misc`; the resource and XP bars are already `bar`, so the
  action bar modules get a marker the Action bars page lists by (proposed
  `group = "actionbars"`).
- **Theme**: AnotherHUD's Theme is the base; AnotherBars' parts that are
  missing come in (button `buttons` / `lines` parts, glow and badge sizes,
  `ringWedge`, `pressed`, `glow` colors, its skin entries as above). A key
  both define with different values gets a bar key; no unit frame value
  changes.
- **Look** (the bars' skin rules) moves in as is, apart from where it reads
  the skin.
- **DB**: one `AnotherHUDDB`; profiles gain the bar modules' settings, the
  account level gains `rings[charName]`, and a flag `barsCopied` (its own
  field, not the version number, so a fresh install still copies).
- **EditMode**: AnotherHUD's Glue / Panel / Snap; its `System.lua` merged
  with AnotherBars' (attach to the Blizzard action bar, Micro Menu and Bags
  panels; AnotherHUD's QoL already leaves those systems out).
- **Combat, Locale**: identical. **Util**: union. German texts from
  AnotherBars' `deDE.lua` merged in.

### Moving the bars

AnotherBars' `Bars/` (ActionBar, Common, Stance, Pet, Totem, Blizzard,
Rings), `Skin/`, `UI/RingButtons, RingPicker, RingSetup` and bar-only
`Core/` files (Art, Bars, Fade, Grid, Layout, Reactive, RingCatalog,
RingSlot, RingStore, Rings, Totems, Look) move in. AnotherHUD already has
`Bars/` (Resource, Segments, Tracking), so the action bar modules go into a
folder of their own (proposed `ActionBars/`). Their tests move into
`tests/`, renamed where names clash. `.toc`, the layout table in
`docs/DEVELOPMENT.md` and `.luacheckrc` `read_globals` are updated.

### Options page

`UI/Settings.lua` registers the AnotherHUD category (General) and two
sub-categories, Action bars and Quality of life
(`Settings.RegisterVerticalLayoutSubcategory`, UNVERIFIED on Forever: a
client check). The Edit Mode panels' Settings button opens the page of the
module asking (a bar opens Action bars, a QoL box Quality of life, the rest
General).

### One-time copy of the player's AnotherBars data

On load, when `AnotherBarsDB` is a table and `barsCopied` is unset:
copy every profile's bar module settings (old ids mapped), totem bar
positions per Edit Mode layout and `rings`; set `barsCopied`; print one
line ("AnotherBars settings copied: disable AnotherBars and /reload"). The
AnotherBars skin is not copied: AnotherHUD's skin wins. AnotherHUD's own
values win over copied ones. While AnotherBars is still enabled in that
session both addons skin the bars; the player disables it and reloads.

### Docs and release

README gets the bars' player guide (from AnotherBars' README); CHANGELOG
one entry; CHECKLIST the client checks (sub-pages, the copy, every bar
feature once under the new names). AnotherBars repo: README and CLAUDE.md
say it is now part of AnotherHUD; the AnotherBars CurseForge project is
the player's to delete or keep. AnotherHUD's CLAUDE.md and the suite
memory: AnotherBars is part of AnotherHUD. All four plans ship as one
AnotherHUD release.

### Order of work (one plan each)

1. Core merge (Theme, Modules, DB, System, Util, Locale) with tests, no bar
   code yet; unit frames look the same.
2. Bars moved in, ids / globals / paths renamed, their tests passing.
3. Settings sub-pages and the /abars aliases.
4. One-time copy, docs, AnotherBars repo marked retired.

## Left to the builder

- Exact names of new Theme keys, the bar skin table and the action bar
  folder.
- How tests are split / renamed.
- The text of the chat lines (English key, German in `deDE.lua`).

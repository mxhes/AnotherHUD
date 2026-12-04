# Quality of life: move and hide Blizzard frames and windows (design)

## Intent

The player wants a quality-of-life part ("AnotherQoL") with options that make playing easier. It lives
**inside AnotherHUD** (decided 2026-12-03: it can't run without AnotherHUD's options anyway, so no separate
addon, repo, cross-addon API or second CurseForge release). The first and most important piece, in the
player's words: "moveable and more importantly hidable frames all in editmode", and "windows too".

Today Blizzard's Edit Mode moves some HUD frames but can hide almost none, leaves many screen elements out
entirely, and never handles windows (Character, bags, vendor, ...): Blizzard places those itself.

## Goals

- **Hide** any frame on the agreed list with one checkbox. Hidden means **always gone** (no conditions).
- **Move** the screen elements Edit Mode leaves out, in Edit Mode.
- **Move windows** both ways: as placeholders in Edit Mode, and by dragging the real window by its title bar
  at any time. Both save to the same spot.
- Everything is set from Edit Mode, as the rest of AnotherHUD.
- QoL can be turned on and off in AnotherHUD's options (and the Edit Mode toggle box).

## Non-goals

- Graphics options, fast loot and other QoL ideas: later, each its own plan (they go to `docs/BACKLOG.md`).
- Conditional hiding (in combat, on mouseover, fading): the player picked "always gone".
- Frames AnotherHUD or AnotherBars already own: unit frames, minimap, tooltip, XP / reputation bar, action
  bars, stance / pet / totem bar, micro menu, bag bar. They're in Edit Mode through those modules already.
- Restyling any Blizzard frame or window (no skin): art would need a mockup first.
- Picking arbitrary frames with the mouse (approach 3 below).

## Anti-goals

- **No taint, no blocked actions.** Nothing writes into Blizzard tables or replaces Blizzard functions;
  `hooksecurefunc`, method calls on the frames, and our own frames only. Nothing that touches a
  **protected** frame (position, parent, visibility) runs in combat (`ns.Combat.after`); frames that are not
  protected may be hidden and re-anchored in combat (AnotherHUD's rule is about secure frames). The catalog
  marks protected entries (`protected = true`, checked in the client).
- **"Always gone" holds in combat too.** A frame that pops up mostly in combat (talking head, errors,
  loss of control, alerts, zone text) must not show for the whole fight and vanish after it.
- A feature that is off installs **no hooks**.
- Installing the update changes nothing on screen until the player turns something on.

## Constraints

- WoW Forever (retail engine, Interface 16001), Lua 5.1, AnotherHUD's conventions (`CLAUDE.md`): pure code
  in `Core/` tested with `h.load`, client calls only inside functions, `ns.L` texts with German, option
  labels at most 24 characters, `UNVERIFIED (check in client)` + `docs/CHECKLIST.md` line for every client
  fact not yet confirmed.
- Frame names on Forever may differ from retail; every catalog entry is confirmed in the client before it
  ships (an entry whose frame doesn't exist is skipped silently).
- No WoW addon can remove a hook: turning a whole group off after its hooks are in asks for `/reload`.

## Approaches

1. **Chosen: a frame catalog plus three engines.** One data file lists every frame (group, Blizzard frame
   name, label); one engine per group does the work. Adding a frame later is one catalog line, the catalog
   is plain Lua and fully testable, and the Edit Mode toggle box gets three rows, not forty.
2. One module file per frame (AnotherHUD's unit frame pattern): about 40 near-identical files and 40 rows in
   the toggle box. Only worth it when frames differ a lot; these don't.
3. Grab whatever frame is under the mouse: most flexible, but runs into protected frames and taint
   unpredictably and can't be checked in the client ahead of time; the list is agreed anyway.

The player picked 1.

## Design

### The three groups and their toggles

Three new modules (kind `misc`), each one row in the Edit Mode toggle box (`EditMode/Checklist.lua`) and one
checkbox in a new **Quality of life** section on the AnotherHUD options page (`UI/Settings.lua`, /ahud):

| id | label | what it does |
| --- | --- | --- |
| `qolsystems` | Edit Mode frames | a **Hide** checkbox on Blizzard's own Edit Mode panels (group A) |
| `qolscreen` | Screen elements | our Edit Mode boxes to move and hide frames Edit Mode leaves out (group B) |
| `qolwindows` | Windows | placeholders in Edit Mode plus dragging the real window (group C) |

All three are **off by default** (my call: nothing changes, and no hooks go in, until the player turns one
on). That needs a per-module default in `Modules.isEnabled` (today a module without a saved flag counts as
on), e.g. `spec.defaultEnabled = false`. Off -> on works at once. On -> off says "Type /reload to apply"
once the group's hooks are in: `Modules.setEnabled` today reports a reload only for modules with both a
`blizzard` list and a frame, so the group modules get their own reload flag (e.g. `spec.needsReload()`).

### Catalog (`Core/QoLCatalog.lua`, pure)

One entry per frame, in display order:

```lua
{ id = "durability", group = "screen", label = "Durability",
  frames = { "DurabilityFrame" },            -- first one that exists is used
  addon = nil,                               -- Blizzard load-on-demand addon that creates it, if any
  size = { 60, 75 },                         -- placeholder size when the frame isn't there yet
  tip = "..." }                              -- tooltip for its Hide checkbox / panel
```

Group A entries carry `system = "<Enum.EditModeSystem key>"` (and `index` where the system has several,
e.g. Buffs / Debuffs) instead of a placeholder size. Tests check: unique ids, a known group, at least one
frame name, labels at most 24 characters and translated, group A has a system, group B / C have a size.

Each entry becomes a **child module** at load (`parent = "qolsystems" | "qolscreen" | "qolwindows"`,
id `qol:<entry id>`). That way the existing machinery works unchanged: children are off with their parent
and not listed in the toggle box (`Modules.isEnabled` / `Checklist.entries`), positions are saved per Edit
Mode layout by `EditMode/Glue.lua` under the child id, and the child's `settings` feed its Edit Mode panel
(`EditMode/Panel.lua`). Options are per profile, positions per Edit Mode layout, as everywhere else.

### Agreed frame list (checked in the client per entry)

- **A, Edit Mode frames (Hide on Blizzard's panel):** Buffs, Debuffs, Objective tracker, Chat frame, Talking
  head, Encounter bar, Extra action button / zone ability, Vehicle leave button, Loot window (if Forever has
  it in Edit Mode).
- **B, Screen elements (our box: move + hide):** Vehicle seat indicator, Zone and subzone
  text (incl. the big area text), Error and info messages, Top-center widgets (capture bars, PvP scores,
  world-event bars), Alerts (achievement and loot toasts), Ready check / role poll
  popups, Battle.net toasts, GM ticket button, **Raid / party manager** (`CompactRaidFrameManager`, the
  "Party" panel with raid markers and Leave Party; added 2026-12-03 from the client, `/fstack`; it holds
  secure buttons, so it is moved and hidden out of combat only).
- **C, Windows (placeholder + drag):** Character, Spellbook, Talents, Professions, Collections, Group Finder,
  Achievements, Quest log / World map (windowed map only), Bags, Bank, Mail, Vendor, Trainer, Gossip / quest
  dialog, Auction House, Friends / Guild, Calendar, Game menu.

If Forever already has a group B frame in Edit Mode (retail has Durability and the Vehicle seat indicator as
Edit Mode systems), it moves to group A: a catalog change only. The Ready check and role poll tips warn that
a hidden popup can't be answered.

Seen in the client's Edit Mode list (2026-12-03): Equipment Durability and Loot Window are Edit Mode systems
on Forever (group A, as built); Vehicle seat is not in the list, so it moves to group B in Plan 2. Edit Mode
also lists Loss of Control, Raid Warnings, Group Finder, Damage Meter, Duration Bars, Swing Timer and Status
Bar 2: candidates for a group A catalog line each (Loss of control then leaves group B). Loss of control is group A: it is an Edit Mode frame on Forever, so "Hide in Edit Mode" covers it.

### Group A engine (`QoL/Systems.lua`): Hide on Blizzard's panels

Generalizes AnotherBars' micro menu / bag bar code (`AnotherBars/Bars/Blizzard.lua`, checked in the client
without taint) and copies its `EditMode/System.lua` (`LibEditMode:AddSystemSettings` on Blizzard's panel by
`Enum.EditModeSystem` key, plus a Settings button).

- Each entry's panel gets one checkbox **Hide** (tooltip from the catalog), default off.
- Hidden (my call, from the builder check): the frame is **parked under a hidden parent of ours** (out of
  combat, once), so whatever Blizzard shows later, also in combat, stays invisible; a `SetParent` hook parks
  it again if Blizzard re-parents it. Frames that are not protected may additionally be hidden at once in
  combat through a `hooksecurefunc(frame, "Show")`. In Edit Mode the frame goes back to its own parent so
  it can still be selected and un-hidden (client check: Edit Mode selection survives the re-parenting; if it
  doesn't, fall back to AnotherBars' Show hook + alpha 0 for that entry).
- Un-hiding is live (no reload): only a frame we parked goes back, to the parent it had.
- Blizzard keeps moving these frames; we never touch their position.

### Group B engine (`QoL/Screen.lua`): our box, move and hide

- Per entry, our own placeholder frame on `UIParent` (named `AnotherHUDQoL<Id>`), registered with
  LibEditMode through `EditMode/Glue.lua` like the tooltip anchor (`Misc/Tooltip.lua`): shown only while
  Edit Mode is open, a dim box with the frame's name; **"(hidden)"** after the name when Hide is on. The look
  is the tooltip anchor's existing one (no new art, so no mockup).
- Default position: where Blizzard puts the frame (read once from the frame, else a catalog default).
  Not moved = Blizzard's own position is left alone; the placeholder sits there.
- Moved: Blizzard's frame is anchored to our placeholder (`ClearAllPoints` + `SetPoint` out of combat),
  and re-anchored after Blizzard moves it again (`hooksecurefunc` on its `SetPoint`, guarded against our own
  calls, as the minimap does in `Map/Minimap.lua`). Reset Position in the panel hands it back to Blizzard.
- Re-anchoring after Blizzard moves a frame that is not protected happens at once, also in combat;
  protected ones wait for combat's end.
- Panel settings: **Hide** (as group A: hidden parent) and **Scale** (50-150 %, default 100).
- Frames created later (load-on-demand addons, alert subframes) are picked up on `ADDON_LOADED` / first
  show.

### Group C engine (`QoL/Windows.lua`): windows

- **Which windows (player's pick, 2026-12-03): a checkbox list.** The Windows section of the options page
  lists every window with a checkbox **Move in Edit Mode** (default off). Only checked windows get a
  placeholder and a saved spot. Dragging the real window by its title bar ticks its checkbox automatically.
  Unchecking hands the window back to Blizzard's placement (its saved spot is kept for a re-check; my call).
  So each window child module is enabled only when its parent is on **and** it is checked.
- **Placeholders:** per checked window, a placeholder as in group B, at the window's real size (read from
  the frame when it exists, else the catalog size; a window from a load-on-demand Blizzard addon uses the
  catalog size until the addon loads). A checked window that was never moved starts at a cascade spot
  (screen center, shifted per window so they don't stack; my call), which is also what Reset Position
  returns the placeholder to; the window itself goes back to Blizzard's placement until moved again.
- **Not moved:** Blizzard's panel placement (left / center slots that push each other) is untouched.
- **Moved:** after Blizzard shows or places the window (`hooksecurefunc` on the panel manager's position
  update and the window's `OnShow`), we anchor it to its saved spot: at once for windows that are not
  protected (most), after combat for protected ones. A moved window may overlap another window.
- **Blizzard's slots:** the goal is that a moved window neither pushes nor is pushed. Re-anchoring alone may
  leave it counted in its Blizzard slot (the next window opens beside an empty gap). The spike tries to take
  it out of the slot system cleanly (e.g. the frame's panel-layout attributes, never `UIPanelWindows`); if
  that taints, the gap is an accepted limit (my call), named in the spike report and the README.
- **Dragging the real window:** a plain left-drag on the window's title bar, any time, no modifier. Done
  with an invisible drag handle of ours over the title bar (so nothing is set on Blizzard's frame beyond
  what moving needs). The drop saves to the active Edit Mode layout's spot, the same place a placeholder
  drag saves. In combat a drag doesn't start (the handle ignores it); the player can drag again after.
- **Panel settings:** **Scale** (50-150 %, default 100) and Reset Position (back to Blizzard's placement).
  A **Reset all windows** button on the `qolwindows` options section clears every window's spot in the
  active layout.
- **Bags** are one entry: the combined bag, or with separate bags the backpack's anchor; the other bags stack
  from it as Blizzard stacks them.

### Saved state

No new tables: positions in `db.positions[layout]["qol:<id>"]` (Glue), options (hide, scale) under the
profile's `modules["qol:<id>"]` (Options), group toggles under `modules["qolsystems" | ...].enabled`.

### Files

New: `Core/QoLCatalog.lua` (pure), `QoL/QoL.lua` (defines the three group modules and the child modules from
the catalog), `QoL/Systems.lua`, `QoL/Screen.lua`, `QoL/Windows.lua`, `EditMode/System.lua` (copied from
AnotherBars), tests `tests/test_qol_catalog.lua`, `tests/test_qol.lua` (wiring against fake frames). Changed:
`.toc`, `UI/Settings.lua` (Quality of life section), `Locales/deDE.lua`, `README.md`, `docs/DEVELOPMENT.md`,
`docs/CHECKLIST.md`, `docs/BACKLOG.md` (graphics options, fast loot), `.luacheckrc` (new read globals).

### Hide on every Edit Mode frame (added 2026-12-03, after Plan 1's client check)

The player asked for a **Hide** checkbox on **all** frames in Edit Mode, windows excepted ("No Hide on
windows": a hidden window could not be used).

- **Every Blizzard Edit Mode frame.** Instead of a catalog line per frame, the `qolsystems` group discovers
  Blizzard's own registered Edit Mode frames (read-only: the Edit Mode manager's list of system frames with
  their system and index; never written to) and attaches Hide to each, with the Plan 1 engine (hidden parent,
  run-time protection, give-back in Edit Mode). New systems in later patches get Hide without an update.
  - Skipped: systems AnotherHUD or AnotherBars replace or manage (unit frames AnotherHUD replaces, action
    bars, stance / pet / possess bars, micro menu, bag bar) and the tooltip (AnotherHUD's own).
  - The catalog stays for per-frame extras only (Chat's `also` buttons and docked tabs, `protected`, tips);
    a discovered frame with no catalog line gets a generic tip ("Hides this frame outside Edit Mode").
  - UNVERIFIED (check in client): the manager's list is readable on Forever. Fallback: catalog lines for the
    frames the player names (the Edit Mode list seen in the client: Loss of Control, Raid Warnings, Group
    Finder, Damage Meter, Duration Bars, Swing Timer, Status Bar 2, Cooldown Manager, External Defensives,
    Party / Raid Frames, Cast Bar, Personal Resource Display, Totem Bar, HUD Tooltip ...).
- **AnotherHUD's own frames** (unit frames, cast bar, resource bar, XP / Reputation, minimap; not the
  tooltip anchor, which draws nothing): a **Hide** checkbox in their own Edit Mode panel. Hidden = our frame stays
  ours and stays in Edit Mode (a dim, selectable box), invisible outside Edit Mode, Blizzard's frame stays
  hidden. Different from unticking the module in the AnotherHUD box, which turns the frame off. Secure unit
  frames hide through their visibility driver / parking out of combat only. Part of the `qolsystems` group
  (my call: one switch for "Hide in Edit Mode"); renamed in the box and on the options page to
  **Hide in Edit Mode** (label within 24 characters, German to match).
- **Windows** (group C) get **no** Hide.
- **Screen elements** (group B) keep their Hide as designed.

### Order of work (separate plans)

1. **Group A** (smallest; proven AnotherBars pattern) together with the catalog, the three toggles and the
   options section. Built and checked in the client (2026-12-03).
2. **Hide on every Edit Mode frame** (section above).
3. **Group B.** Built (Plan 3); the client check is in `docs/CHECKLIST.md`.
4. **Group C**, starting with a client spike on two windows (Character and Bags): does re-anchoring after
   Blizzard's placement hold, does the drag handle work, no taint, no blocked actions in combat. If the spike
   fails, come back to the player before building the rest.
   Built (Plan 4). The player checked Character and Bags in the client on 2026-12-04 (boxes, drag, bags, reset,
   combat, no taint errors); no panel manager hook was needed. The other 17 windows' frame names are
   unverified (`docs/CHECKLIST.md`). "Reset all windows" is a button on each window's Edit Mode panel, not on
   the options page.

## Calls I made (the player can overrule)

- All three groups off by default.
- Window drag is a plain left-drag on the title bar, no modifier.
- Scale slider for group B and C frames; a Reset all windows button.
- Hiding is reversible live (Show hook), not the unit frames' permanent `Base.hideBlizzard` (that one
  unregisters events and needs a reload to undo).
- Placeholders reuse the tooltip anchor's look, so no mockup round.
- Bags move as one entry.
- Hiding parks the frame under a hidden parent so it stays hidden in combat; frames that are not protected
  may be hidden and re-anchored in combat.
- If taking a moved window out of Blizzard's slots taints, the empty slot gap is an accepted limit.
- Unchecking a window keeps its saved spot; never-moved checked windows start cascaded from screen center.

## Left to the builder

- Exact Forever frame names, `Enum.EditModeSystem` keys and which entries are group A vs B (client checks).
- How a moved group B frame is kept on our anchor (which hooks), within the taint rules above.
- How the window engine detects Blizzard's placement on Forever (panel manager hooks vs `OnShow`), decided by
  the spike.
- German texts.

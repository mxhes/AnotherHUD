# Hide the portrait: design

Approved mockup: `docs/mockups/9-no-portrait.html` (APPROVED.md section 9, 2026-12-02).

## Intent

The player wants to turn the portrait off per unit frame, for a flatter,
bar-only look, without losing what the portrait carries today (level,
elite / rare mark, Party role and leader). They also want to show or hide
those pieces on their own.

## Goals

- **Show portrait** checkbox on every unit frame module: Player, Target,
  Target of Target, Focus, Pet, Party, Boss. On by default, so nothing
  changes for existing profiles.
- Portrait off: no ring (shadow, ring lines, portrait), the health / power
  bars span the frame inside its edge (as the mockup kit's `layout: 'none'`).
  The attached resource bar follows the wider bar column (it already reads
  `L.bars`, `Core/Resource.lua` `Resource.attached`). The Portrait scale
  slider stays but has no effect while the portrait is off.
- What sat on the ring moves onto the bars when the portrait is off:
  - **Level** in front of the name, same font and size as the name: normal
    in the skin's `hint` color; elite / world boss amber (`colors.gold`)
    with an amber "+"; rare in `unitColors.rare`; rare elite rare color with
    an amber "+"; unknown level "??" in amber. Only frames that have a level
    badge today: Player, Target, Focus, Boss.
  - **Role** (Party): the role glyph (same textures, no badge disc) in front
    of the name, about the text height.
  - **Leader crown** (Party): on the frame's top edge above the start of the
    name.
- New show / hide checkboxes, per frame, working with or without the
  portrait:
  - **Show level** (Player, Target, Focus, Boss): with the portrait on it
    hides the level badge; off, the level before the name.
  - **Show role icon** and **Show leader crown** (Party): with the portrait
    on they hide the role badge / crown on the ring; off, the glyph before
    the name / the crown on the top edge.
- Edit Mode samples follow all of this.

## Non-goals

- No level added to Pet, Target of Target or Party (they have no badge now).
- No new art: the glyphs, crown, colors and fonts exist already.
- No change to the portrait-on look.

## Constraints

- Secret values: the name and the level may be secret. They go to widgets
  untouched (`SetText`, `SetFormattedText` with `UnitText.level`); never
  joined with string math. The classification is read only when plain (as
  `UnitColor.ring` does); a secret one counts as normal.
- Layout runs out of combat (`ns.Combat.after`), like every frame layout.
- Options: defaults in the shared settings builder (`Units/Settings.lua`),
  labels at most 24 characters, tooltips, German texts in `Locales/deDE.lua`.

## Approaches

1. **One layout switch (picked).** `UnitLayout.frame` takes `portrait =
   false` and returns no `L.ring`, bars from edge to edge, and the new text
   spots (`L.level`, `L.roleGlyph`, crown on the top edge). Ring, Role and
   Bars read `L` as today and hide what is missing. One pure, tested place
   decides the geometry; the resource bar, auras and cast bar follow for free.
2. **Hide the ring part only.** Leave the geometry and just hide the ring:
   leaves an empty gap where the portrait was; the player wants the bars
   to fill the frame. Dropped.
3. **A separate "bars only" frame style.** A second layout family per
   module: more code and settings for the same result. Dropped.

## Settings placement (my call)

- Show portrait: the Size section, above Portrait scale (they belong
  together).
- Show level, Show role icon, Show leader crown: the Text section.
- The settings builder gets two new switches in `parts`: `level = true`
  (Player, Target, Focus, Boss) next to the existing `portrait` and
  `roles`.

## Left to the builder

- How the level and role glyph sit before the name (separate font string /
  texture anchored before the name is the safe choice, given secret names),
  including the mirrored frames (Target, Focus, Boss: "82+ Hogger" ends at
  the right edge).
- Name width when a level / glyph takes room in front of it.
- Exact crown offset on the top edge per skin edge width.

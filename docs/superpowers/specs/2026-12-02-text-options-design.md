# Text options (font, outline, shadow): design

## Intent

The player wants more control over how the texts on AnotherHUD's frames
look: the font, the outline and a shadow. Set once for all frames on the
AnotherHUD options page, and per frame in Edit Mode. No bold option.

## Goals

- Three new options on every frame module that draws text:
  - **Font**: "Skin font" (default: follows the frame's skin, as today:
    Inter for Modern, the game font for the others), then Inter,
    Inter SemiBold, the game fonts the client has (Friz Quadrata, Arial
    Narrow, Skurri, Morpheus, ...), then fonts other addons registered with
    LibSharedMedia when one is loaded (we do not ship it).
  - **Outline**: None / Thin / Thick. Default Thin (today's look).
  - **Text shadow**: checkbox, 1 px down right in black. Default off.
- Defaults keep today's look exactly; existing profiles see no change.
- Covered texts: unit frame name / health / power texts, level badge and
  inline level, aura timers and stack counts, cast bar name and time
  (target / focus / boss and the Player cast bar module), class resource
  timers, XP / Reputation texts, minimap zone, clock, coordinates and the
  addon container's empty text. Not covered: the tooltip (Blizzard's).
- **Options page** (Options > AddOns > AnotherHUD, /ahud): Font, Outline and
  Text shadow next to Skin. Each one writes every frame at once, like Skin
  does today ("page sets every frame"). The page shows the common value; when
  frames differ, the last value picked on the page.
- **Edit Mode**: the same three per frame, in the frame's Text section (the
  minimap, which has no Text section, gets them in Look). A frame changed in
  Edit Mode keeps its pick until the page is used again.
- Edit Mode samples follow the options.

## Non-goals

- No bold option (scrapped by the player).
- No shadow color / offset options, no per-text (name vs. value) fonts.
- No new art; no font files added (Inter is shipped already).

## Approaches

1. **One style helper (picked).** `Theme.textStyle(opts)` (pure) turns a
   frame's options into `{ file, flags, shadow }`; a small client helper
   `Theme.applyFont(fs, style, size)` does `SetFont` (falling back to the
   skin font when the client refuses a file) and the shadow. Every place that
   calls `SetFont(..., "OUTLINE")` today goes through it. One tested place
   decides; a new text gets the options by using the helper.
2. **Font objects (`CreateFont`) per frame.** Fewer calls per text, but every
   size needs its own font object and the sizes differ per frame and part.
   More moving parts for no visible gain. Dropped.
3. **Only the options page, one global style.** Simplest, but the player
   wants per-frame control in Edit Mode. Dropped.

## Settings placement (my call)

- Unit frames: the shared Text section (`Units/Settings.lua`), after Text
  size. The Player's class resource timers and the Player cast bar follow
  their module's own options.
- XP / Reputation: its Text section. Minimap: its Look section.
- Labels: "Font", "Outline", "Text shadow" (German: "Schriftart",
  "Kontur", "Textschatten").
- Options page values stored like the skin: `profile.fontFace`,
  `profile.fontOutline`, `profile.fontShadow` remember the last page pick.

## Constraints

- Secret values are untouched: only `SetFont` / shadow calls change, not the
  texts.
- Changing an option re-applies the module (`Options.set`), out of combat as
  today.
- The font list is built in the client (game font objects, LibSharedMedia via
  `LibStub` when present); the pure part (list order, names, the style) is
  tested. LibSharedMedia's `HashTable("font")` and font files of other
  addons: UNVERIFIED in the Forever client, CHECKLIST line.
- A saved font that no longer exists (an addon removed) falls back to the
  skin font.

## Left to the builder

- Copying AnotherLedger's font list and `Fonts.flags` / `Fonts.shadowOf`
  (same author, allowed) and trimming them to what AnotherHUD needs.
- Which module files carry the three defaults (unit frames through the
  shared builder; Tracking, Minimap, PlayerCastBar on their own).

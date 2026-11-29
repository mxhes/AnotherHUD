# Movable game tooltip (design)

## Intent

The player asked: "the game tooltip needs to be movable and an option to pin it to the cursor". Blizzard's
Edit Mode has no tooltip entry, so the default tooltip spot (bottom right) can't be moved today.

## Goals

- Move the default tooltip spot in Edit Mode, saved per Edit Mode layout like every other AnotherHUD frame.
- A **Pin to cursor** checkbox (off by default): every tooltip that uses Blizzard's default anchor follows
  the mouse instead (world units, unit frames, bags, buffs, ... alike).
- **Cursor offset X / Y** sliders (-100 to 100, defaults 16 / 4) for the pinned tooltip.
- A **Scale** slider (50-150 %, default 100).

## Non-goals

- No restyle (border, background, health bar): art, goes to `docs/BACKLOG.md` as "Tooltip skin", mockup first.
- Tooltips an addon or Blizzard anchors itself (not through the default anchor) are left alone.
- No world-units-only cursor mode (the player picked "everything").

## Anti-goals

- No taint: Blizzard's functions are never replaced; only `hooksecurefunc`.

## Approaches

1. **Chosen:** a module with an Edit Mode placeholder frame plus `hooksecurefunc("GameTooltip_SetDefaultAnchor", ...)`
   that re-anchors the tooltip after Blizzard placed it.
2. Replacing `GameTooltip_SetDefaultAnchor`: taints Blizzard's UI. Ruled out.
3. Re-anchoring in `GameTooltip`'s OnShow: also grabs tooltips anchored on purpose. Ruled out.

## Design

- New module `tooltip` (kind `misc`, label "Tooltip") in `AnotherHUD/Misc/Tooltip.lua`; the pure rules
  (which anchor, which offsets) in `Core/TooltipRules.lua`, tested with `h.load`.
- Frame `AnotherHUDTooltipAnchor`, child of UIParent, about tooltip size, shown only while Edit Mode is open
  (a dim box with the label "Tooltip"). Default position `BOTTOMRIGHT`, near Blizzard's spot.
- Hook: `tooltip:ClearAllPoints()` then
  - pin off: `tooltip:SetPoint(p, anchor, p)` where `p` is the anchor's current point (the one LibEditMode
    saved, by screen third), so the tooltip grows away from the nearest edge;
  - pin on: `tooltip:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", x, y)`.
  Only for `GameTooltip` itself; module off: hook does nothing.
- Scale: `GameTooltip:SetScale(scale / 100)` on apply (not protected, fine in combat).
- No Blizzard frame is hidden (`blizzard` stays nil), so turning the module off needs no /reload; off
  restores scale 1.

## Left to the builder

- Exact placeholder size and default offsets; text/locale strings; checklist lines for the unverified
  Forever bits (`GameTooltip_SetDefaultAnchor` exists, `ANCHOR_CURSOR_RIGHT` with offsets).

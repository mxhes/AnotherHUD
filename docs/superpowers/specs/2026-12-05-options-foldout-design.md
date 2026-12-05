# Options window: sub-pages per area, fold-out sections inside – design

**Why:** the options pages felt overwhelming (Quality of life had 26 rows)
and will grow (graphics options and more). The NPC shortcuts are Quality of
life options, so they have to be found under Quality of life, not on a page
of their own.

## What the player gets

- Sub-pages only for broad areas: Action bars and Quality of life today,
  Unit frames and others when they get options in this window.
- Inside a page, groups are fold-out sections, closed each time the window
  opens:

```
AnotherHUD          Skin, Font, Outline, Text shadow      (as today)
  Action bars       11 bars, Rings...                     (as today)
  Quality of life
      Hide in Edit Mode   [x]
      Screen elements     [x]
    > NPC shortcuts       Instant bank, Instant flight map, Sell junk, Auto repair
    > Windows             Windows (on/off), then the 19 windows
```

- The Windows on/off switch moves into the Windows section, first.
- A page of its own shows no heading repeating its title.
- /ahud, /abars, open-the-module's-page links and saved choices stay.

## Approaches

- Sub-pages for every group (first proposal): NPC shortcuts would not sit
  under Quality of life; rejected by the player.
- Long lists behind a button (own window): settings one click away in a
  window unlike the game's; not picked.
- **Picked:** sub-pages per area plus fold-out sections, one shared helper.

## How (builder's calls)

- `UI/Settings.lua` gets a section helper: Blizzard's
  `CreateSettingsExpandableSectionInitializer(title)` added to the layout;
  each checkbox initializer of the section gets
  `AddShownPredicate(function() return section.data.expanded end)`.
  UNVERIFIED (check in client) on Forever: when the maker is missing or
  throws, the section is a plain header with its rows always shown (today's
  look). Not remembered between openings (the game does not, and a saved
  flag adds little).
- Without the sub-page call the Quality of life page goes onto the main
  page under its header, as today.
- No unit frames page yet: nothing of theirs lives in this window.

# Approved mockups

The art the player approved, per mockup page in this folder. Open a page via a
local web server from this folder (for example `python -m http.server`), as
the pages load `kit.js`, `kit.css` and `units.js`. Colors and skin rules come
from AnotherLedger's `Theme.lua` (`Theme.colors`, `Theme.edgeRects`,
`Theme.skinScales`); every part is drawn in all four skins (Classic, Forge,
Slate, Gilded) and tinted with the theme colors.

**Gilded is removed** (2026-11-28): the player dropped the skin from every
Another addon. `kit.js` no longer offers it in the skin picker; the Gilded
parts below (studs, 6 px border, dotted lines) are history, not approved
art.

Shared rules (all mockups):

- **Panel**: `panelTint` (0.15, 0.10, 0.06) fill; border = the skin's
  `edgeRects` lines in `panelBorder` (0.55, 0.42, 0.24) shades (Classic: the
  soft round tooltip edge, ~4 px; Forge bevel 5 px; Slate thin 2 px; Gilded
  6 px plus 10 px corner studs).
- **Ring** (portrait and round badges): the same border lines bent into a
  circle, outside in; Gilded adds four 9 px studs at 45 / 135 / 225 / 315 deg.
- **Dividers** (between health and power, beside a cast icon): the skin's
  Lines pick in `goldLine` (gold / groove / plain / dotted).
- **Texts**: game font (FRIZQT) with outline; level numbers in `gold`.

## 1. Player frame (`1-player.html`)

- Variant: **B, overhanging ring**.
- Frame 200 x 60, power bar 15 high, 1 px divider line between health and
  power; bars inset by the skin's border width + 1 px.
- Portrait ring: diameter 125% of the frame height (75 px at 60) times
  Portrait Scale, centered on the frame's left part (center x = 32% of the
  diameter); bars start 2 px right of the ring. Gilded: frame studs only on
  the corners the ring doesn't cover.
- Level on an 18 px round badge (ring lines, panel fill, gold 10 pt number)
  at the ring's lower right.
- Texts: name left and health value right on the health bar (about 11 pt at
  60 high), power value right on the power bar (10 pt).
- Cast bar: 200 x 18, 8 px under the frame (14 px under the ring); spell icon as its own
  18 x 18 square left of the bar (2 px border-colored edge), bar panel to the
  right with spell name left, time right, a bright spark at the fill end.
  Colors: cast (1, 0.74, 0.12), channel (0.35, 0.75, 0.35), interrupted
  (0.85, 0.2, 0.15) full bar with "Interrupted", uninterruptible grey
  (0.6, 0.6, 0.62) with a shield over the icon.
- Bar texture default: **Smooth** (top 125% lighter, mid the color, bottom
  72%); Flat and Gloss stay choosable. Bar background: the bar color at 18%.
- Health: class color (option on); off = green (0.16, 0.62, 0.22).

## 2. Target, Focus, Target of Target, Pet (`2-target.html`)

- Variant: **A, Target mirrored** (portrait on the right). Its cast bar sits
  under it (8 px gap, icon left as on the Player), debuffs under the cast bar
  growing away from the portrait side, Target of Target under the debuffs on
  the portrait side.
- Target 200 x 60, power 15, cast bar 200 x 18 (same rules as the Player).
- Debuff icons 22 px, 2 px gap; 2 px edge in the game's debuff type color
  (magic 0.2/0.6/1, curse 0.6/0/1, poison 0/0.6/0, disease 0.6/0.4/0, none
  0.8/0/0); buffs 1 px `panelBorder` edge; other players' auras desaturated;
  time centered at the bottom, stacks top right (about 42% of the icon size).
  Changed 2026-12-02 (approved by the player): the time sits just inside the
  icon's bottom edge instead of hanging below it, so the aura rows' clip does
  not cut it.
- Classification on the ring tint: normal `panelBorder`; elite `gold`
  (1, 0.82, 0); rare silver (0.78, 0.78, 0.81); rare elite silver ring with
  a gold-ringed level badge.
- Health: NPCs in reaction colors (hostile 0.85/0.2/0.15, neutral
  0.95/0.82/0.2, friendly 0.25/0.75/0.25), players in class color.
- Focus 160 x 40, power 8, 14 px level badge, 10 pt name + health %.
- Target of Target 120 x 26, no power bar, name only (10 pt), ring without
  level badge; Gilded studs only on rings of 40 px and up.
- Pet 120 x 34, power 6, name + health % (10 pt), no level badge.

## 3. Party and Boss frames (`3-party-boss.html`)

- Party variant: **A, small rings**. Vertical, 5 frames (player included),
  8 px gap; frame 160 x 40, power 5; ring = the Player rule at 92% Portrait
  Scale (46 px); no level badge.
- Role icon: our own glyphs (tank: blue shield, healer: green cross, damage:
  silver sword with red hilt) on a 15 px round badge (ring lines, panel fill)
  at the ring's lower left. Leader: gold crown (12 px) on top of the ring.
- Auras: 20 px icons, 2 px gap, 6 px right of the frame, vertically centered;
  debuffs first, then my buffs (same icon rules as mockup 2).
- States: out of range = whole frame at 55% opacity; dead = grey bar
  (0.35, 0.35, 0.35), "Dead" in grey text, empty power; offline = grey bar
  (0.3, 0.3, 0.3), "Offline"; dispellable debuff = 2 px edge plus 8 px glow
  around the frame in the debuff type color.
- Boss: 180 x 42, power 6, mirrored like the Target, gold (elite) ring,
  14 px "??" level badge, 74 px apart, cast bar 180 x 16 under each (icon
  left), my debuffs 22 px to the left of the frame growing leftward.

## 4. Action buttons and proc glow (`4-buttons.html`)

- Edge variant: **A, skin border**: the frames' border lines around the icon
  (Classic soft round 3 px with 4 px corner radius, Forge bevel 5 px, Slate
  2 px, Gilded 6 px plus 7 px corner studs), `panelTint` behind. Icon cropped
  to fill the inside.
- Buttons pick shading inside the edge: Bronze = 1 px dark line
  (`panelBorder` x 0.3) plus a faint warm top light; Raised = 1 px light
  top / left (`panelBorder` x 1.9) and dark bottom / right (x 0.25); Flat =
  nothing.
- States: hover = edge lines in `goldLine` plus a 16% warm overlay; pressed =
  icon at 70% brightness; active / toggled = 2 px `gold` inner edge with a
  soft gold inner glow; empty slot = panel at 75% with a dark inner shadow.
- Tints: out of range red (0.8, 0.1, 0.1) multiplied on the icon and the
  hotkey in red; no mana blue (0.5, 0.5, 1); unusable grey (desaturated,
  ~55% brightness). Cooldown: 72% black swipe, time centered in `gold` 15 pt.
- Texts (at 40 px): hotkey top right 10 pt white; count / charges bottom
  right 12 pt; macro name bottom center 9 pt cream (0.93, 0.87, 0.72).
- Proc glow: **1, Gold pulse**: a halo 5 px outside the button (2 px
  `goldLine` line, 10 px outer glow at 75%, 8 px inner glow at 60%) that
  breathes between 55% and 100% opacity and 100-106% size, 1.1 s per cycle.

## 5. Class resources and totem bar (`5-resources.html`)

- Resource variant: **B, segmented bar** (the player's choice; Claude had
  suggested round gems). One panel in the skin border, split into equal
  segments by 1 px dividers in the skin's Lines pick; each segment a Smooth
  bar in the resource color, background the color at 18%.
- Attached under the Player frame: 4 px under it, starting right of the
  portrait ring and as wide as the health / power column (136 x 18 at the
  default Player size); the Player cast bar moves down below it. Detached
  default: 200 x 20.
- Partial points (recharging runes, shard fragments, regenerating essence)
  fill left to right at 55% of the color, with the seconds left (9 pt)
  centered on the segment.
- Colors: combo points (0.95, 0.35, 0.2), holy power (1, 0.82, 0.25), runes
  (0.85, 0.2, 0.25; frost / unholy specs may use 0.3/0.7/1 and 0.4/0.85/0.3),
  soul shards (0.62, 0.35, 0.95), chi (0.45, 0.95, 0.75), arcane charges
  (0.45, 0.55, 1), essence (0.35, 0.85, 0.8).
- Totem bar: **as shown**. Four 32 px slots, 4 px apart, in the approved
  action button look (skin border); time left in `gold` 11 pt at the bottom of
  the icon; a 3 px `goldLine` bar under each slot that drains with the time
  left; an empty slot is a faint panel (50%) with a dim 1 px edge.

## 6. Honor row (`6-honor.html`)

- Approved 2026-11-28: **A, orange-red** (1, 0.24, 0), over crimson and
  bronze.
- With "Show honor" on, honor is a third row under XP and reputation on the
  XP / Reputation bar, built like the other rows (same panel, row height,
  the skin's Lines pick between rows, text centered on mouse-over), text
  "Honor level 12  1,240 / 4,000 (31%)".

## 7. Minimap (`7-minimap.html`)

- Approved 2026-11-28: **as shown**, both shapes (a Shape setting: Square
  or Round), no zoom buttons (the mouse wheel zooms, a setting).
- Map 180 x 180. Square: the map fills the skin panel inset by the border.
  Round: the map masked to a circle with the skin ring (portrait ring look).
- Zone name above the map (12 pt, the zone's PvP color); clock (11 pt) and a
  calendar badge below it; coordinates (10 pt, light grey, off by default)
  under them.
- Buttons as 20 px round badges in the level badge look (ring lines, panel
  fill, gold symbol): mail top left and dungeon queue top right (only when
  needed), addon container bottom left, tracking bottom right; inside the
  corners on Square, on the rim on Round.
- Container: a click opens a skinned panel left of the map with the addon
  buttons as 26 px round buttons with the ring, 4 per row, 4 px apart.

## 8. Modern skin (`8-modern.html`)

- Approved 2026-11-29: **as shown**, for AnotherHUD and AnotherBars, with
  the **2 px ring**.
- AnotherLedger's Modern skin: its colors are the Polaris preset (panel
  `#1c2234`, border `#3a4566`, amber `#e6ba66` for level numbers, elite rings
  and the cooldown time, line `#5f6f99`, hover accent `#80d1ff`); the Inter
  font for every frame text (outline kept on bars).
- Panels and buttons: one 1 px edge in the border color with 4 px round
  corners (Ledger's Rounded edge); dividers in the Plain style.
- Rings (portrait, level / role / corner badges, round minimap, container
  buttons): two 1 px lines in the border color (2 px).
- Buttons: Flat shading; hover lights the edge sky blue (accent) with a
  faint sky blue fill; active edge and proc glow in amber.
- Unchanged: health, power, class, reaction, cast, debuff, resource and XP /
  reputation colors.
- Each skin carries its colors and font: Classic, Forge and Slate keep the
  leather colors and the game font. In AnotherHUD each frame follows its own
  skin pick.

## 9. Frames without a portrait (`9-no-portrait.html`)

- Approved 2026-12-02: **as shown**.
- Every unit frame has its own "Show portrait" checkbox (on by default).
  Off: no ring, the health / power bars fill the frame; the attached
  resource bar follows the wider bar column.
- The level goes in front of the name: normal in the plain text color,
  elite amber with a "+", rare silver, rare elite silver with an amber "+",
  boss "??" in amber. Only frames that have a level badge today (Player,
  Target, Focus, Boss); Pet, Target of Target and Party get none.
- Party: the role glyph (no badge disc) in front of the name; the leader
  crown on the frame's top edge above the name.
- Show / hide checkboxes per frame for the level (Show level) and on Party
  the role icon and leader crown, with or without the portrait.

## 10. Blizzard skin (`10-blizzard.html`)

- Approved 2026-12-02: **as shown**, with the decisions below. A new skin
  "Blizzard" (same name, palette and fonts in AnotherBars and AnotherLedger).
- Palette: body `#1a1612` (over the game's stone texture, tinted), bronze
  edge `#8c6b3e`, gold lines `#c9a24a`, labels and level numbers `#e6c35c`,
  highlight `#ffd100`. Health, power, class, reaction, cast, debuff, resource
  and XP / reputation colors unchanged.
- Fonts: Friz Quadrata (`FRIZQT__`) for names and labels, Arial Narrow
  (`ARIALN`) for numbers (health / power values, timers, counts).
- Layout: ours (sizes, mirroring, every setting), drawn with the game's
  parts, not the game's fixed classic frame art.
- Panels: the gold-trimmed tooltip edge on dark stone. Cast bars: the same
  gold edge, with the game's spark.
- Rings (portrait, level / role / corner badges, container buttons): the
  game's gold round button ring; elite a brighter gold, rare silver; no
  elite dragon. Role icons: the game's role icons.
- Bar texture: "Blizzard" (the game's status bar) is a fourth choice;
  picking the Blizzard skin on the options page sets it on every frame
  (still changeable per frame).
- Class resource bar: our segments in the gold edge (the game has none).
  XP / Reputation: the game's XP fill and 20 pips.
- Minimap: Round in the game's thick bronze minimap ring; Square in the gold
  edge (the game has none). Zone name and clock as plain text, no plates.
  Corner buttons: game icons (letter, eye, tracking, bag, pocket watch) in
  the gold ring.
- Our own art stays as the fallback where a game file turns out missing in
  the client: aura borders (colored edge), leader crown, uninterruptible
  shield.
- Unchanged: the tooltip, the options page and the Edit Mode panels are the
  game's own in every skin. Modern stays the default of new profiles.

## 11. Modern button edge above the icon (`11-button-edge.html`)

Approved 2026-12-05.

- Modern action buttons and totem slots: the 1 px Rounded edge is drawn
  above the icon; the icon reaches the button's outer edge, under the line,
  its corners cut by a rounded mask (`Media/Skins/RoundedMask.tga`, drawn by
  `tools/render_masks.py`). No strip of the fill can show between icon and
  edge at any UI scale.
- The hover edge (sky blue) is that same edge, above the icon too. Cooldown
  swipe, hotkey, count and macro text stay where they were. Other skins
  are unchanged.

## 12. Equipped item frame (`12-equipped.html`)

Approved 2026-12-05: choice 2.

- An equipped item on a bar (a trinket): the button's own edge turns green
  (#4fd96b) and a soft green glow fades 4 px inward from it (55 % at the
  edge). Drawn by AnotherHUD, so it lines up at any scale and follows the
  skin's corners; Blizzard's green art is hidden.
- Hover keeps priority: under the mouse the edge is sky blue (Modern) or
  the skin's hover color, the glow stays. Classic and Slate: the same green
  on their own edge lines. Blizzard skin: Blizzard's own art, unchanged.

## 13. Options window and minimap button (`13-options-window.html`)

Approved 2026-12-10: icon A, window and menu as shown.

- Options window: AnotherLedger's layout (title bar with version, category
  list on the left with a 2 px sky-blue bar on the chosen page, fold-out
  sections, footer buttons "Run setup again" and "Edit Mode"). Pages: General,
  Action bars, Quality of life, Profiles, then Setup and About. Modern uses
  the Polaris palette; the Blizzard skin version uses the game's gold and
  brown.
- Minimap button: 31 px round, icon A (a small unit frame: a sky-blue ring
  with a gold center and two bars, green and blue). Left click opens or
  closes the window, right click opens the menu (Open options, Edit Mode,
  Run setup again, Hide this button), drag moves it around the rim.

## 14. First-run setup (`14-setup-wizard.html`)

Approved 2026-12-10: four steps in the options window's look (Modern, or
Blizzard on the Blizzard skin), 560 x 380, Back / Next / Skip setup, a dot
per step.

- Step 1 Skin: five cards (Modern, Classic, Forge, Slate, Blizzard); a click
  applies the skin at once and the window repaints.
- Step 2 What AnotherHUD draws: Unit frames, Resource and XP bars, Action
  bars, Minimap (all on).
- Step 3 Small helpers: Thank buffs (on), Fast loot, Sell junk, Auto repair,
  Accept quests, Quieter error text (off).
- Step 4 Done: Edit Mode, the minimap button or /ahud, Run setup again; an
  Edit Mode button next to Finish.

## 15. Look overrides (`15-look-overrides.html`)

Approved 2026-12-10: four rows (Bar texture, Border, Background,
Background opacity) in a "Frame look" section of the General page and in the
Look section of every Edit Mode panel.

- Global values: Follow skin first; Bar texture Smooth, Flat, Gloss,
  Blizzard; Border Rounded, Round, Bevel, Thin, None; Background Flat dark,
  Stone, None; opacity 10 to 100 percent (fill only). "Reset to skin" button.
- A frame's own pick wins over the global rows, which win over the skin; its
  first value is Follow look.

## 16. Setup skin preview (`16-setup-skin-preview.html`)

Approved 2026-12-10: step 1 of the setup. Each skin card shows a mini unit
frame in that skin (border, ring, green health and blue power bar); below
the cards a preview of the picked skin (Player frame with cast bar, Target
frame, three buttons, minimap corner). Step 3's option rows are taller.

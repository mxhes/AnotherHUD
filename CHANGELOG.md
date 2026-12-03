# AnotherHUD

## Unreleased

- Fix: unit frame and cast bar bars now sit flush against the frame border, with no thin gap between them.
- New Blizzard skin: the game's own look (gold-trimmed edge on dark stone, the game's gold rings, bar texture, role icons, minimap icons and round minimap ring, narrow number font); picking it on the options page also sets the Blizzard bar texture.
- New bar texture: Blizzard (the game's own bar).
- Text options: Font, Outline and Text shadow for all frames on the options page, and per frame in Edit Mode.
- Fix: aura timers on unit frames were cut off at the bottom; they now sit inside the icon.
- Edit Mode panels: click a section title to fold it open or shut; panels start with only the first section open and remember the rest.
- Unit frames: "Show portrait" per frame; without it the bars fill the frame and the level, role icon and leader crown move onto the bar. New "Show level", "Show role icon" and "Show leader crown" options.
- Options page (game Options > AddOns > AnotherHUD, or /ahud): a Skin dropdown that gives every frame the same skin at once.
- New Modern skin (flat navy look with amber accents and a modern font, as in AnotherLedger); new profiles start with it, existing profiles keep their skins.
- Tooltip: move the game tooltip in Edit Mode, pin it to the mouse cursor with adjustable offsets, and scale it.
- Fix: the frame rate no longer drops while moving with quest or route addons whose markers sit on the minimap.
- Player frame with portrait ring, health and power, auras and a cast bar; the cast bar can be detached and moved on its own.
- Target and Target of Target frames, with cast bar and auras on the Target.
- Focus frame.
- Pet frame.
- Party frames (you and party1-4) with role badge, leader crown, dispel glow, range fade and sort by role; hidden in raids.
- Boss frames with cast bars and your debuffs.
- Class resource bar under the Player frame (combo points, holy power, runes, soul shards, chi, arcane charges, essence); it can be detached and moved on its own.
- Dead and offline units show a grey bar and grey text on every unit frame.
- XP / Reputation bar at the bottom of the screen: XP with rested XP and the watched faction's reputation, numbers on mouse-over; replaces Blizzard's bars.
- XP / Reputation bar: "Show honor" adds an honor bar (off by default).
- XP / Reputation bar: clicking the reputation or honor bar opens the reputation or PvP pane (out of combat).
- Minimap in an AnotherHUD frame, square or round, with mouse wheel zoom (first step: Blizzard's mail, tracking, clock, calendar and zone name are hidden for now).
- Minimap: round maps in the skin ring; zone name, clock, calendar button (glows with an invite) and coordinates (off by default) around the map, each one a setting.
- Minimap: mail, the group finder eye and tracking sit on the map's corners in the badge look, each one a setting.
- The detached cast bar and resource bar hide in vehicles with the Player frame ("Show in vehicle" off).
- Unit frames turned off (and hidden party slots) no longer do any work in the background.
- Minimap: the addons' minimap buttons gather behind a button in the map's bottom left corner (the Addon buttons setting).
- Closing Edit Mode no longer shows a Lua warning from Blizzard's XP bar.
- All of them move and resize in Edit Mode and replace Blizzard's frames.
- A frame turned off in the Edit Mode box goes away at once and stays off.
- Gilded skin removed; Gilded settings become Classic.

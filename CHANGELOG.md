# AnotherHUD

## Unreleased

- New Graphite skin (charcoal and gold, AnotherLedger's look) and the default for new profiles; profiles you had before keep Modern.
- Setup: the skin cards show a mini frame in their skin and a preview of the picked skin; the helper rows no longer overflow.
- Thank buffs no longer thanks party and raid members (their group auras came back on every range change).
- Options window: Escape also closes an open dropdown list; lists stay on screen at the screen edge.
- Profiles: the Profile row updates right after New profile or Delete profile; the delete box takes the name in any case.
- Minimap: the button stays on the rim when the Map size changes; turning the minimap off in combat leaves no empty spot.
- Setup: picking the Blizzard skin shows the /reload note at the end; hiding the interface (Alt-Z) no longer counts as Skip.
- Unit frames: a party member who comes into view out of range fades at once; changing target during "Interrupted" hides the cast bar.
- Open all mail: the button shows at once when switched on at an open mailbox.
- Fewer updates: power changes update each frame once instead of twice; the minimap clock and the options sliders do less work per frame.

## v0.2.0

AnotherBars is now part of AnotherHUD (disable AnotherBars and /reload; its settings are copied in once).

- The Quality of life page has five fold-outs (NPCs and mail, Loot and items, Requests and messages, Interface, Game settings) instead of twelve; the old groups are small headings inside.
- Frame look: four rows on the General page (Bar texture, Border, Background, Background opacity) restyle every frame, bar, the minimap, the tooltip and the action bars on top of the skin; each frame's Edit Mode panel has the same rows and its own pick wins. Picking the Blizzard skin no longer sets the bar texture on every frame; frames follow the skin until you pick one.
- Action bars: Action Bars 1-8, Stance, Pet, totem bar and the radial menu rings follow the AnotherHUD skin and fonts; an equipped item gets a green edge with a soft glow.
- Options window of its own (minimap button, `/ahud`, or Edit Mode's Settings button) with General, Action bars, Quality of life, Profiles, Setup and About pages; it follows the skin. Each character can pick a profile there (`/ahud profile`).
- Minimap button on the rim (left click: options, right click: menu, drag to move; `/ahud minimap` hides it); it goes into the addon container when that is on.
- First-run setup after a fresh install: pick a skin, what AnotherHUD draws and a few helpers. Run it again from the Setup page, the minimap menu or `/ahud setup`.
- Quality of life (all off by default unless noted): Thank buffs (on), Hide in Edit Mode, movable Screen elements and Windows, NPC shortcuts (instant bank and flight map, skip single gossip, sell junk, auto repair), Fast loot, Accept / Hand in quests, Open all mail, Auto-type DELETE, Decline duels and guild invites, Accept summons, Quieter error text, Hide UI for screenshots.
- Camera and Graphics fold-outs: Camera follow, Reduce camera motion, HDR output and strength, Grass density, View distance and Bloom; default restores the game's own value.
- Tooltip: class colors, a Targeting line and guild rank (on by default); item / spell IDs (off by default).
- Fixes: no dark strip between icon and edge on Modern action bars.

## v0.1.0

First release.

- Unit frames for Player, Target, Target of Target, Focus, Pet, Party and Boss, with portrait ring, auras and cast bars; they replace Blizzard's frames and move and resize in Edit Mode.
- Party frames with role badge, leader crown, dispel glow, range fade and sort by role; hidden in raids.
- Class resource bar under the Player frame (combo points, holy power, runes, soul shards and more); it and the cast bar can be detached.
- XP / Reputation bar with rested XP, an optional honor bar, and a click to open the reputation or PvP pane.
- Minimap in its own frame, square or round, with wheel zoom, zone name, clock, calendar, coordinates, and mail, group finder and tracking on the corners.
- Minimap buttons of other addons gather behind one button in the map's corner.
- Five skins: Modern (default for new profiles), Blizzard (the game's own look), Classic, Forge and Slate; the options page (/ahud) gives every frame the same skin.
- Per frame: show or hide the portrait, level, role icon and leader crown; Font, Outline and Text shadow for all frames or per frame.
- Edit Mode panels with foldable sections.
- Movable game tooltip: its own Edit Mode spot, pin to cursor, scale.

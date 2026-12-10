# AnotherHUD

## Unreleased

- Setup: a four-step first-run setup (skin, what AnotherHUD draws, a few helpers, closing note) opens once after a fresh install; Skip and Esc end it too. Run it again from the options window (Setup page, footer button), the minimap button's menu or `/ahud setup`.
- Options: AnotherHUD has its own options window (minimap button, `/ahud`, or the Settings button in Edit Mode) with pages General, Action bars, Quality of life, Profiles and About; it follows the skin (Blizzard look on the Blizzard skin, Modern look otherwise). The game's Options window keeps a single AnotherHUD page with a button that opens it.
- Minimap: a button on the rim opens the options window (left click), a menu (right click) or moves around the rim (drag); `/ahud minimap` hides or shows it. With the addon container on, it goes into the container with the other addon buttons.
- Quality of life: Thank buffs (on by default, "Requests" fold-out) does the thank emote when another player buffs you in the open world; not in instances, arenas or battlegrounds, not in combat, once a minute per player.
- Tooltip: Show guild rank (on by default) turns a player's `<Guild>` line into `<Guild> - Rank`; Show item / spell IDs (off by default) adds a dim ID line to item and spell tooltips.
- Quality of life: a "Hide in Edit Mode" switch (off by default) adds a Hide checkbox to every frame in Edit Mode, Blizzard's and AnotherHUD's own. Turning it off needs no reload.
- Quality of life: a "Screen elements" switch (off by default) gives ten frames Edit Mode leaves out (raid manager, vehicle seat, zone text, error messages, top center widgets, alerts, ready check, role poll, Battle.net toasts, GM ticket) an Edit Mode box to move, scale and hide them.
- Quality of life: a "Windows" switch (off by default, no reload) lets you move nineteen Blizzard windows (Character, Bags, Spellbook (with talents), World map, Bank, Mail and more) in Edit Mode or by dragging the title bar, with Scale, Reset Position and Reset all windows. Only Character and Bags are checked in the client so far.
- Quality of life: NPC shortcuts (each off by default): Instant bank and Instant flight map skip the chat window (not when the NPC has a quest; hold Shift for the chat), Sell junk sells grey items at vendors, Auto repair repairs there with guild money first.
- Quality of life: Skip single gossip (off by default, with the NPC shortcuts) picks the only option of an NPC window; not with a quest at the NPC, once per conversation, Shift for the chat.
- Quality of life: Fast loot (off by default) takes all loot at once while auto-loot is on.
- Quality of life: Accept quests and Hand in quests (each off by default) skip the quest windows at NPCs; grey quests, quests shared by a party member and reward choices are left alone, Shift skips.
- Quality of life: Open all mail (off by default) adds an Open all button to the mailbox that takes all gold and items; cash-on-delivery letters are left alone.
- Quality of life: Auto-type DELETE (off by default) fills in the word the game asks for when you destroy a good item; you still click Delete.
- Quality of life: Decline duels and Decline guild invites (each off by default) decline requests from strangers with a chat line; friends and your guild get through.
- Quality of life: Quieter error text (off by default) hides spam error lines (not enough resource, ability not ready, out of range, not facing, no target) from the red on-screen text; other errors still show.
- Quality of life: a Camera fold-out (everything at the game's default until you change it): Camera follow (smart / always / never) and Reduce camera motion; going back to default restores the game's own value.
- Quality of life: a Graphics fold-out (everything at the game's default until you change it): HDR output, HDR strength, Grass density, View distance and Bloom (game settings beyond the usual graphics window); going back to default restores the game's own value.
- Quality of life: Hide UI for screenshots (off by default, "Screenshots" fold-out) hides the interface windows and bars while a screenshot is taken and shows them again right after; not in combat or in Edit Mode, name plates stay.
- Tooltip: two new Unit info options (on by default, a "Tooltip" fold-out on the Quality of life page and in the Tooltip's Edit Mode panel): Class colors colors a player's name by class, Show target adds a "Targeting:" line.
- Profiles: the General options page lets each character pick its profile, create one as a copy of the current one and delete others (`/reload` applies a switch; `/ahud profile` does it in chat).
- Quality of life: Accept summons (off by default) accepts a summon from your group after 5 seconds, not in combat.
- Action bars: AnotherBars' bars (Action Bars 1-8, Stance, Pet, totem bar, radial menu rings, micro menu and bag bar options) are now part of AnotherHUD and follow its skin and fonts.
- Action bars (Modern): the edge is drawn above the icon, so no dark strip shows between icon and edge at any UI scale.
- Action bars: an equipped item on a bar (a trinket) gets a green edge with a soft inner glow that lines up with the button; it replaces Blizzard's green frame, which sat out of line.
- The options page (/ahud) has three pages: General, Action bars and Quality of life; /abars opens the Action bars page, /abars rings the ring setup. On the Quality of life page, NPC shortcuts and Windows are fold-out sections.
- If you used AnotherBars, AnotherHUD copies its saved settings (bar settings, positions, rings) once on the first login with both on; then turn AnotherBars off and /reload.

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

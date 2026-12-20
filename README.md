# AnotherHUD

AnotherHUD replaces the default unit frames of WoW Forever with its own, and plugs them into Blizzard's Edit Mode so you can move and size them the usual way. It also skins the action bars, and it is part of a small suite of addons together with AnotherLedger.

## Unit frames

AnotherHUD draws seven unit frames and hides Blizzard's in their place. Turn single frames off in the AnotherHUD box to the right of the Edit Mode window: the frame goes away at once and stays away until you turn it back on. Getting Blizzard's frame back in its place needs a /reload.

| Frame | Shows | Replaces |
| --- | --- | --- |
| Player | portrait ring, health and power bars with texts, buffs and debuffs, cast bar | Blizzard's Player frame and cast bar |
| Target | the same for your target, with the cast bar and the auras that matter to you | Blizzard's Target frame |
| Target of Target | a compact frame for your target's target | Blizzard's Target of Target |
| Focus | like Target, for your focus | Blizzard's Focus frame |
| Pet | the pet's health, power and auras | Blizzard's Pet frame |
| Party | you and your party members in one block, each with a role badge, a crown for the leader, a glow when a debuff you can dispel is on them, and a faded look when they are out of range | Blizzard's party frames |
| Boss | the bosses of an encounter, mirrored, each with its cast bar and your debuffs on it | Blizzard's boss frames |

Party shows while you are in a party and hides in a raid; Boss shows while a boss encounter has boss units. In Edit Mode both show sample frames so you can place the whole block. Someone who joins your party in a fight appears in the next free place and is sorted when combat ends.

Dead and offline units show a grey bar and grey text on every unit frame (Target, Focus, Target of Target and Pet included).

Target, Target of Target and Focus only show while you have that unit, and Pet only while you have a pet; right click opens the unit menu, and hovering shows the tooltip.

Move every frame in Edit Mode: with Edit Mode open each one shows sample data, so you can place it without a target. Click a frame to open its settings panel. Click a section title to fold it open or shut; the panel only shows the open sections and remembers which ones you had open (at first only Size). The sections are:

- **Group** (Party and Boss): how the frames are stacked (vertical or horizontal), which way new frames are added and the gap between them; stacked horizontally, each party member's auras sit under its frame instead of beside it; Party also has Sort by role (tanks, then healers, then damage) and Show player.
- **Size**: width and height, Show portrait, portrait scale and power bar height.
- **Text**: what the name, health and power texts show, Show level (Player, Target, Focus, Boss), Show role icon and Show leader crown (Party), and the text size.
- **Look**: skin, class colors, bar texture, border, background and background opacity (see Frame look under Options).
- **Behaviour**: whether the frame also shows in a vehicle.
- **Cast Bar**: show it, its size, the spell icon, and (Player only) Detach cast bar.
- **Resource Bar** (Player only): show it, Detach resource bar, its size when detached, and the recharge timers.
- **Auras**: buffs, debuffs, icon size, rows, and only your own auras.
- **Fading**: opacity out of combat and showing fully on mouseover.

Every frame can hide its portrait (Show portrait in the Size section). The health and power bars then fill the whole frame, and what sat on the portrait moves onto the bar: the level stands in front of the name (amber with a "+" for elites, silver for rares, "??" for bosses), and on Party the role icon stands in front of the name and the leader's crown sits on the frame's top edge. The resource bar under the Player frame gets as wide as the frame. Show level, Show role icon and Show leader crown turn those pieces off, with or without the portrait.

Not every frame has every section; a section only appears where it makes sense. The Player's cast bar can be detached ("Detach cast bar" in the Cast Bar section) and then moves as its own frame, "Player Cast Bar". Left off, it hangs under the Player frame. Detached, the cast bar and the resource bar show and hide with the Player frame: with "Show in vehicle" off they go away in a vehicle too.

### Skins

The skins: **Graphite** (flat charcoal with gold accents and a clean modern font, the look of AnotherLedger's Graphite skin), **Modern** (flat and navy with amber accents and a clean modern font, the look of AnotherLedger's Modern skin), **Classic** (dark leather with a soft round bronze edge), **Forge** (a heavier bevelled edge), **Slate** (a thin plain edge) and **Blizzard** (the game's own look: a gold-trimmed edge on dark stone, the game's gold ring around portraits and badges, the game's bar texture, role icons and leader crown, game icons on the minimap buttons, the game's bronze ring around a round minimap, and numbers in the game's narrow number font). Each frame has its own pick, so frames in different skins can sit side by side. New profiles start with Graphite (since 2026-12-12); profiles you had before keep the skins they had.

## Class resources

The Player frame brings a class resource bar: combo points (Rogue, and Druid in Cat Form), holy power (Paladin), runes in the color of your spec (Death Knight), soul shards with the next shard filling up (Warlock), chi (Windwalker Monk), arcane charges (Arcane Mage) and essence (Evoker). Classes and specs without one of these get no bar. It sits right under the Player frame, next to the portrait, and the cast bar and auras move down to make room. Turn on "Detach resource bar" in the Resource Bar section to move it as its own frame, "Player Resource Bar", with its own width and height. Recharging runes and the regenerating essence show the seconds left on their segment; turn that off with "Show recharge timers". In Edit Mode the bar shows a sample.

## XP and reputation

A bar at the bottom of the screen shows your experience while you can still gain XP (not at the level cap, not with XP gain turned off), with your rested XP as a lighter band ahead of it, and the reputation of the faction you watch in its standing's color. With both, XP is on top. Watch a faction in the reputation pane and its bar appears at once; reach the level cap and the XP bar goes away. With nothing to show the bar hides. Turn on "Show honor" in the Behaviour section for a third bar under them with your honor and honor level. Out of combat, a click on the reputation bar opens the reputation pane and a click on the honor bar opens the PvP pane.

The numbers (level, XP and percent, rested XP; faction, standing and progress; honor level and honor) show while the mouse is over the bar; "Show text" in the Text section makes them show always or never. In Edit Mode the bar shows a sample of both, so you can move it, and its panel sets the width, bar height, text size, skin, bar texture, which bars to show and the fading. It replaces Blizzard's experience and reputation bars; turned off in the AnotherHUD box, Blizzard's come back after a /reload.

## Minimap

The minimap sits in an AnotherHUD frame at the top right of the screen, in the same skin as the unit frames. "Shape" in the Look section makes it square (inside the skin's border) or round, and "Map size" sets its size. The mouse wheel over the map zooms in and out; turn "Mouse wheel zoom" off in the Behaviour section and the wheel does nothing there. Move it in Edit Mode like the other frames.

Round maps sit in the skin's ring, like the portraits. Around the map: the zone name above it, colored like Blizzard's (sanctuary, friendly, contested, hostile), opens the world map on a click; the clock below it follows Blizzard's clock settings (local or realm time, 24-hour) and opens Blizzard's clock on a click; the calendar button next to it opens the calendar and glows while an invite is waiting; coordinates below the clock are off by default. Each one is a setting in the Elements section. Clicks do nothing in combat. On the map's corners, in the same round badge look: the mail sign top left when you have mail, the group finder eye top right while you are queued, and the tracking button bottom right. They work like Blizzard's (their menus and tooltips included); on a round map they sit on the rim. Each one is a setting in the Elements section; with "Group finder" off the eye goes back to Blizzard's own place and look, so the queue stays reachable. The button in the bottom left corner gathers the minimap buttons of your other addons: a click opens them in a panel beside the map (on the right when the map sits at the left screen edge), a click on one of them, on the button again or anywhere else closes it. They are sorted by name and can't be dragged while they are in there. It is the "Addon buttons" setting in Elements; turned off, the buttons sit around the map as before. Turned off in the AnotherHUD box, Blizzard's minimap comes back after a /reload.

## Action bars

AnotherHUD skins the action bars: Action Bars 1-8, the Stance Bar, the Pet Bar, the totem bar, the radial menu rings, and the Hide and Opacity options of the micro menu and bag bar. Their settings sit on Blizzard's own bar panels in Edit Mode (the totem bar is a frame of its own there). The bars follow the Skin, Font, Outline and Text shadow on the General page of the options window; in the Blizzard skin they keep Blizzard's own fonts. Switching the bars into or out of the Blizzard skin needs a /reload. The Action bars page of the options window has one box per bar (Action Bars 1-8, Stance Bar, Pet Bar, totem bar) and a Rings... button that opens the radial menu setup; /abars opens the page and /abars rings the setup. A box turns that bar's look on or off: turned on it works at once and its Edit Mode panel gets its settings; turned off, Blizzard's own bar comes back after a /reload. If you used AnotherBars before, it is part of AnotherHUD now: AnotherHUD copies its saved settings (bar settings, positions and rings) once, on the first login with both addons on, and says so in the chat. Then turn AnotherBars off and /reload; both would draw the same bars. What AnotherHUD already has is kept, and AnotherBars' own data stays untouched. With AnotherBars off from the start nothing is copied, until you turn both on together once.

## Options

AnotherHUD has its own options window. Open it with the minimap button, /ahud (or /anotherhud) or the Settings button in a frame's Edit Mode panel; the AnotherHUD page in the game's Options window (under AddOns) has a button for it. The window has six pages in a list on the left (General, Action bars, Quality of life, Profiles, Setup, About) and an Edit Mode and a Run setup again button at the bottom. Longer groups inside a page are fold-out sections: click the heading to open them (they start closed each time). It follows your skin: the Blizzard skin gets the game's gold and brown, Graphite the charcoal and gold look, every other skin the Modern look. Drag it by its title; Esc closes it. /abars (or /anotherbars) opens its Action bars page, /abars rings the ring setup. The General page's Skin dropdown gives every frame the same skin at once; picking Blizzard there also gives every frame the Blizzard bar texture (each frame can still pick another one in Edit Mode). Afterwards each frame can still get a skin of its own in Edit Mode; the dropdown then shows the skin you picked there last.

The General page also has the text options for all frames: Font, Outline (None, Thin or Thick) and Text shadow. Each one sets every frame at once, like Skin. "Skin font" (the default) follows each frame's skin. The Font list holds AnotherHUD's fonts, the game's fonts and fonts other addons share. The same three options sit in each frame's Edit Mode panel (in the Text section; the minimap's are in Look), so a frame can get its own; it keeps it until you use the page again. A font that is no longer there (its addon removed) falls back to the skin font.

### First-run setup

After a fresh install a short setup opens by itself, once: pick a look (Graphite, Modern, Classic, Forge, Slate or Blizzard, each shown as a small frame plus a preview of the one you picked; your frames change as you click), choose which parts AnotherHUD draws (unit frames, resource and XP bars, action bars, minimap), switch on a few helpers (thanks for buffs, fast loot, sell junk, auto repair, accept quests, quieter error text), and learn where Edit Mode and the options window are. Every choice applies at once and can be changed later. Skip setup, Esc and Finish all end it. Turning a part off needs a /reload, which the last step reminds you of. Run it again from the Setup page or the Run setup again button of the options window, from the minimap button's menu, or with `/ahud setup`. Players who had AnotherHUD before the setup existed are not asked.

### Frame look

Under Skin, Font and Outline the General page has a Frame look section with four rows that sit on top of the skin and reach every frame, bar, the minimap, the tooltip and the action bars: Bar texture (Smooth, Flat, Gloss, Blizzard), Border (Rounded, Round, Bevel, Thin, None), Background (Flat dark, Stone, None) and Background opacity (10 to 100 percent; only the fill, borders, bars and texts stay solid). Each starts at Follow skin, so nothing changes until you pick. A frame's own panel in Edit Mode has the same four rows under Look; a pick there wins over the Frame look for that frame, and Follow look hands it back. Reset to skin sets the four rows back. The Blizzard action bars keep Blizzard's own button art whatever the Border says.

### Minimap button

A small round button on the minimap rim (a tiny unit frame). Left click opens or closes the options window, right click opens a menu (Open options, Edit Mode, Run setup again, Hide this button), and you can drag it around the rim. `/ahud minimap` hides or shows it again. With the addon container on, the button sits in the container with the other addon buttons.

### Profiles

The Profiles page of the options window lets you manage profiles. A profile holds the look and options of the frames, bars and Quality of life switches. Every character starts on "Default" and each remembers its own pick, so an alt can look different. Pick a profile in the dropdown, create one with "New profile..." (a copy of the profile you use now; you give it a name of up to 24 characters), or remove one you are not using with "Delete profile...". After a switch type /reload. Edit Mode positions and rings are not part of a profile. `/ahud profile` lists the profiles; `/ahud profile use <name>`, `new <name>` and `delete <name>` do the same in chat. "Default" and the profile in use cannot be deleted; a character whose profile was deleted falls back to "Default".

## Tooltip

The game tooltip that pops up at its usual spot (over units in the world, unit frames, bags, buffs and most buttons) can be moved: in Edit Mode drag the "Tooltip" frame where you want it. The tooltip grows away from the nearest screen edge, so near the top left it opens downwards and to the right. Turn on "Pin to cursor" and it follows the mouse instead; "Cursor offset X" and "Cursor offset Y" set how far right of and above the pointer it sits. "Scale" makes it smaller or bigger. Tooltips that an addon or Blizzard place somewhere on purpose (next to a talent, for example) stay where they are. Turned off in the AnotherHUD box, the tooltip goes back to Blizzard's spot and size at once.

Four more tooltip options, **on by default** except the last and independent of the move / scale part (they work with the Tooltip switched off): the Quality of life page has them under "Tooltip" in the "Interface" fold-out, and the Tooltip's Edit Mode panel a "Unit info" section. **Class colors** colors a player's name in the tooltip by their class, and **Show target** adds a line with the unit's target ("Targeting: you" when it is you). **Show guild rank** turns a player's `<Guild>` line into `<Guild> - Rank`, and **Show item / spell IDs** (off by default) adds a dim "ID 12345" line to item and spell tooltips.

## Quality of life

All switches sit on the Quality of life page of the options window. The page starts with two switches; the rest sit in five fold-outs (NPCs and mail, Loot and items, Requests and messages, Interface, Game settings), each with small headings inside.

| Switch | Where | Default | What it does |
| --- | --- | --- | --- |
| Hide in Edit Mode | top of the page | off | a Hide checkbox for every frame in Edit Mode |
| Screen elements | top of the page | off | moves, scales and hides ten frames Edit Mode leaves out |
| Instant bank, Instant flight map, Skip single gossip, Sell junk, Auto repair | NPCs and mail > NPC shortcuts | off | skip the NPC's chat window; sell grey items and repair at vendors |
| Accept quests, Hand in quests | NPCs and mail > Quests | off | accept and hand in quests without the quest window |
| Open all mail | NPCs and mail > Mail | off | an Open all button on the inbox |
| Fast loot | Loot and items > Looting | off | all loot into your bags at once |
| Auto-type DELETE | Loot and items > Items | off | fills in the word when you destroy a good item |
| Decline duels, Decline guild invites | Requests and messages > Requests | off | declines them without a popup |
| Accept summons | Requests and messages > Requests | off | accepts a summon from your group after 5 seconds |
| Thank buffs | Requests and messages > Requests | on | thanks players who buff you in the open world |
| Quieter error text | Requests and messages > Errors | off | hides red error lines the action bar already shows |
| Class colors, Show target, Show guild rank, Show item / spell IDs | Interface > Tooltip | on (IDs off) | more facts in the tooltip |
| Windows (and one box per window) | Interface > Windows | off | moves nineteen Blizzard windows |
| Hide UI for screenshots | Interface > Screenshots | off | clean screenshots |
| Camera follow, Reduce camera motion | Game settings > Camera | game default | camera settings |
| HDR output, HDR strength, Grass density, View distance, Bloom | Game settings > Graphics | game default | extra graphics settings |

### Hide in Edit Mode

The "Hide in Edit Mode" switch in the AnotherHUD box to the right of the Edit Mode window (and at the top of the Quality of life page) is off by default. Turned on, every frame in Edit Mode gets a Hide checkbox in an AnotherHUD section. That covers Blizzard's frames (buffs, debuffs, objective tracker, chat, damage meter, cooldown manager, raid frames, status bars and more) and AnotherHUD's own frames, such as the minimap and the resource bar. Frames that AnotherHUD replaces are left out of Blizzard's list, because their replacement has its own Hide. The action bars, micro menu, bags and Blizzard's tooltip frame are never touched. Windows get no Hide.

A hidden frame is gone for good: in combat too, and also when the game moves it. Frames the game guards in a fight wait for the fight's end when you change them. Hiding the chat also hides the chat tabs docked with it (such as the combat log); a chat window you pulled out on its own stays. Edit Mode shows a hidden frame again so you can select it and untick Hide; unticking brings it back at once. Turning the switch off gives every frame back at once, with no /reload.

Good to know:

- Whether a Blizzard frame is handed over to an AnotherHUD module is decided at login and when you turn the switch on. If you turn an AnotherHUD module on later, use /reload to hand that Blizzard frame over.
- After you turn the switch off, only the Settings button stays on Blizzard's panels until a /reload.
- Hiding the Player frame does not hide a detached cast bar or resource bar. Each has its own Hide. The resource bar's Hide works only while it is detached.

### Screen elements

The **Screen elements** switch (off by default, same two places, no reload) gives ten more Blizzard frames an Edit Mode box of ours, because Edit Mode leaves them out: Raid manager, Vehicle seat, Zone text, Error messages, Top center widgets, Alerts, Ready check, Role poll, Battle.net toasts and GM ticket. The boxes show only in Edit Mode, labelled with the frame's name, and "(hidden)" is added while Hide is on. If you turn the switch on while Edit Mode is open, the chat says "Reopen Edit Mode to move it"; the boxes can be moved after you reopen it.

- Move: drag the box. The game's frame is anchored to it and stays there when the game moves it again. Reset Position hands the frame back to the game's own spot. A layout without a saved spot uses the game's spot.
- Scale: 50 to 150 percent. The zone text's subzone line is scaled along but not moved on its own; it follows the zone text if the game anchors it there.
- Hide: works on its own, also with "Hide in Edit Mode" off. Hidden frames still show in Edit Mode so you can select them.
- The raid manager (and its box) only changes out of combat.
- While Ready check or Role poll is hidden, you can't answer it.
- Loss of control is not in this list: Edit Mode has it, so "Hide in Edit Mode" covers it.

### Windows

The **Windows** switch (off by default, same two places, no reload) lets you move nineteen Blizzard windows: Character, Bags, Spellbook (with talents), Professions, Collections, Group finder, Achievements, World map, Bank, Mail, Vendor, Trainer, Gossip, Quest, Auction house, Friends, Guild, Calendar and Game menu. The options window lists them under "Windows" in the "Interface" fold-out of the Quality of life page (the Windows switch first), one checkbox each; tick the ones you want to move (hover a checkbox: "Move in Edit Mode"). A ticked window gets a box in Edit Mode, which starts at its own spot on the screen (each window a little down and right of the one before) and not where the game draws the window.

- Move: drag the box in Edit Mode, or drag the window by its title bar (not in combat; the close button is left free). Dropping a window by its title bar ticks it and saves its spot. The game's window is anchored to the box and stays there when the game places it again. In combat the drop is saved when combat ends.
- Scale: 50 to 150 percent.
- Reset Position puts that window back where the game draws it. Reset all windows is a button on every window's Edit Mode panel (after Settings); it does that for every window in the current layout, and the ticks stay.
- Unticking gives the window back to the game at once and keeps its saved spot; ticking it again brings the spot back.
- Windows have no Hide.
- The bags are one entry (the combined bag or the separate bags, whichever is shown). The world map moves while it is windowed; a maximized map is left alone.
- Checked in the client so far: Character and Bags. The other seventeen windows' frame names are not checked yet, so a window may not move; the Spellbook entry tries the new combined spellbook and talents window first. Whether the world map is really left alone while maximized is not checked yet either.

### NPC shortcuts

Five switches under "NPC shortcuts" in the "NPCs and mail" fold-out of the Quality of life page, each on its own and off by default:

- **Instant bank**: talking to a banker opens the bank right away, without the chat window.
- **Instant flight map**: talking to a flight master opens the flight map right away.
- **Skip single gossip**: when an NPC's window offers exactly one option (and no quest), that option is picked right away. A greyed-out option does not count. It acts once per conversation, so a chain of single options stops after the first. Hold Shift to read an NPC's window first, for example before a teleport or a scripted event.
- **Sell junk**: when a vendor window opens, every grey item in your bags is sold, and the chat says how much it brought.
- **Auto repair**: when a vendor can repair, everything is repaired. Your guild pays when it allows you to and has enough; otherwise your own gold. The chat says the cost and who paid, or that you don't have enough gold.

The bank, flight map and single-option shortcuts never skip the chat window when the NPC has a quest for you (to pick up or to hand in). Hold Shift while you talk to the NPC to get the chat window anyway. At a vendor, repairing comes first, then selling.

### Fast loot

A switch under "Looting" in the "Loot and items" fold-out of the Quality of life page, off by default. While the game's auto-loot is on, all loot goes into your bags at once instead of through the loot window. Holding Shift swaps auto-loot as usual, so with Shift held nothing changes. Items you must confirm (bind on pickup), loot rolls and whatever does not fit into full bags stay in the loot window as before.

### Quick quests

Two switches under "Quests" in the "NPCs and mail" fold-out of the Quality of life page, each off by default:

- **Accept quests**: a quest an NPC offers is accepted without the quest window. Grey (low-level) quests are skipped, also when the NPC opens the quest straight away. A quest started from an item in your bags is accepted too.
- **Hand in quests**: a finished quest is handed in at once. If it gives one reward or none, that is taken; with two or more rewards the window stays open so you choose. A quest that asks for gold is left to you.

At an NPC with several quests they are handled one after another. Hold Shift while you talk to the NPC to read the quest windows as usual. Quests shared by a party member are left to you.

### Open all mail

A switch under "Mail" in the "NPCs and mail" fold-out of the Quality of life page, off by default. With it on, the mailbox inbox gets an "Open all" button. One click takes the gold and items from your letters, one after another with a short pause; while it runs the button reads "Stop". It stops by itself when the inbox is empty or your bags are full, and the chat says what it took. An item the game won't give you (a unique item you already have) is passed over. Cash-on-delivery letters are left to you. The game shows at most 50 letters at a time; with more, open the mailbox again for the rest.

### Auto-type DELETE

A switch under "Items" in the "Loot and items" fold-out of the Quality of life page, off by default. When you destroy a good item or quest item, the game asks you to type a word before it lets you delete. With the switch on, the box is filled in for you. You still click Delete yourself. Junk and common items, which only ask "Are you sure?", are not touched.

### Decline duels and guild invites

Two switches under "Requests" in the "Requests and messages" fold-out of the Quality of life page, each off by default:

- **Decline duels**: a duel request is declined at once, without the popup.
- **Decline guild invites**: a guild invite is declined at once.

A request from a friend or from a member of your own guild is never declined; you get the popup as usual. Each decline leaves one line in the chat ("Declined a duel from ..."). Group invites and trade requests are not touched.

### Quieter error text

A switch under "Errors" in the "Requests and messages" fold-out of the Quality of life page, off by default. It hides the red error lines in the middle of the screen that only repeat what the action bar shows: not enough rage, energy or mana, ability not ready, out of range, not facing the target, no target. All other errors still show. Chat is not touched, and the error voice still plays for the lines that stay (hidden lines are silent). Turning it off needs no reload.

### Accept summons

A switch under "Requests" in the "Requests and messages" fold-out of the Quality of life page, off by default. When someone in your party or raid summons you, the summon is accepted 5 seconds later; a chat line tells you when it starts and when it is done. In those 5 seconds you can accept or decline yourself. A summon from someone outside your group is never accepted, and nothing is accepted while you are in combat (the popup stays).

### Thank buffs

A switch under "Requests" in the "Requests and messages" fold-out of the Quality of life page, on by default. When another player puts a buff on you in the open world, you say thanks with the thank emote. It stays quiet in dungeons, raids, arenas and battlegrounds and while you are in combat, never thanks your own buffs or members of your party or raid, and thanks the same player at most once a minute.

### Camera

Two rows under "Camera" in the "Game settings" fold-out of the Quality of life page that both start at the game's own setting: **Camera follow** (how the camera follows you while you move: smart, always or never) and **Reduce camera motion** (no camera bobbing, gentler turning). Setting a row back to "Game default" (or unticking the box) gives you the value the game had before. The settings are applied when you log in and after every loading screen. (There is no zoom option: the game already allows its maximum zoom out.)

### Hide UI for screenshots

A switch under "Screenshots" in the "Interface" fold-out of the Quality of life page, off by default. While it is on, pressing the screenshot key hides the interface windows and bars for the shot and shows them again right after (a few seconds at most). Name plates and floating combat text are not hidden. Nothing is hidden in combat or while Edit Mode is open, an interface you hid yourself with Alt+Z stays hidden, and if combat starts before it comes back, it returns when the fight ends.

### Graphics

Extra graphics settings under "Graphics" in the "Game settings" fold-out of the Quality of life page. Some of them may overlap with sliders in Blizzard's own graphics window; while a row here is changed, it wins over the game's slider at the next loading screen. Every row starts at "Game default" (or unticked): the addon changes nothing until you do. **HDR output** turns the game's HDR picture on (HDR must be switched on in Windows and your monitor must support it), **HDR strength** sets how bright HDR lights get, **Grass density** how much grass and small clutter is drawn, **View distance** how far the world is drawn and **Bloom** how strong the glow around bright lights is. Setting a row back to "Game default" (or unticking it) gives you the value the game had before. The settings are applied when you log in and after every loading screen. A setting the game does not have is skipped, and a few may need a loading screen or a restart to show.

## Known gaps

- Totems and the extra power bar of some fights are not shown while the AnotherHUD Player frame is on. For totems, use the totem bar (see Action bars).

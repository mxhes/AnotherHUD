# AnotherHUD checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

- Edit Mode snapping (`EditMode/Glue.lua`): `EditModeManagerFrame:IsSnapEnabled()`
  exists on Forever and turning Blizzard's Snap off stops our snapping.
- Edit Mode grid: find a readable API for Blizzard's grid spacing; until
  then our frames don't snap to the grid (`opts.grid = nil` in `EditMode/Glue.lua`).
- Edit Mode panel: the section titles show as Expander rows with the packaged
  LibEditMode (else Divider rows, else the disabled-checkbox fallback); our
  Settings button sits next to the library's own Reset Settings / Reset Position.
- Edit Mode: nudging a snapped frame with the arrow keys moves it off the
  snap line (a nudge is saved unsnapped, `EditMode/Glue.lua`); a drag near a
  line still snaps.
- Edit Mode layouts: rename a layout with a moved frame, the frame stays
  put under the new name; delete a layout, no Lua error.

## Other addons (pre-release)

One session with all of these on, next to AnotherBars and AnotherLedger: Polestar, Mastercraft, OpenMap, TradeSkillMaster, Details!, Plater, Spoken, Deadly Boss Mods, BetterBags, Questie. Then each line.

- [ ] Minimap pins of Questie, Polestar and OpenMap on the Round and on the Square minimap: they sit at the right spot, stay put while zooming with the wheel, and move with the map while walking and riding.
- [ ] The minimap shape stays ours with all addons loaded: Round and Square each draw as picked, and `/dump GetMinimapShape()` answers `ROUND` / `SQUARE` to match (other addons define it too; ours is set only when nobody else did).
- [ ] Every listed addon that has a minimap button (DBM, Details!, Plater, Spoken, TradeSkillMaster, Questie, Polestar, Mastercraft, OpenMap) is reachable in the addon container; clicking it opens that addon.
- [ ] Polestar's quest-XP marks: expected missing on our XP bar (they belong to Blizzard's bar, which AnotherHUD hides). Note what you see; it is a known gap, not a failure of this check.
- [ ] Mastercraft fishing mode: when it hides the UI, our unit frames, bars and minimap hide with it or stay usable; leaving it brings everything back; no Lua error.
- [ ] A Deadly Boss Mods boss fight (or a dungeon boss): Boss frames, Target cast bar and DBM's timer bars all show; DBM's default spots don't cover our frames.
- [ ] Plater's personal bar and our Player frame together: no doubled cast bar or resource bar unless both are turned on; Plater nameplates unaffected by our Target / Focus frames.
- [ ] The movable tooltip with lines from Questie, TradeSkillMaster and Polestar: it grows to fit, keeps its Edit Mode spot, and Pin to cursor still follows the mouse.
- [ ] Spoken's window and a Details! window next to our frames: dragging them over our frames works, no frame steals clicks from the other.
- [ ] After the session: BugSack empty, and no `AnotherHUD` lines in `Logs\taint.log` (written on logout / `/reload`).

Results:

## Modern skin

Checked in the client 2026-11-29.

- [x] The Rounded edge (`Media/Skins/Rounded.tga` as a backdrop edge file) draws a thin line with round corners on the unit frames, cast bars, resource bar, XP / Reputation bar, square minimap and the addon container, at UI scale 1 and 0.64; no square fill corners poke out.
- [x] Inter (`Theme.fontFiles.inter`, an addon .ttf on `FontString:SetFont`) shows on every frame text: names, values, level badges, cast texts, aura timers, resource timers, XP rows, zone, clock and coordinates.
- [x] 2 px rings on portraits, level / role / corner / calendar badges and container buttons; on a round Modern minimap the map circle meets the ring.
- [x] A Modern Player next to a Classic Target: navy vs leather, Inter vs the game font; switching a frame's skin in Edit Mode repaints it at once (no leftover colors).
- [x] An elite target on a Modern frame: amber ring and level badge.
- [x] Updating with old saved variables: every frame keeps its look (Classic, or the skin picked before); a new profile starts with Modern.

## Aura timers inside the icon

Checked in the client 2026-12-02.

- [x] Player, Target, Focus, Pet, Party and Boss auras in the world (not Edit Mode): the time ("25 m", "8") sits whole inside the bottom of each icon, nothing cut off; with more auras than the rows hold, no sliver of a hidden row shows.

Results:

- 2026-12-02, **pass** (run by the player): works.

## Foldable Edit Mode panels

Checked in the client 2026-12-02.

- [x] Every AnotherHUD frame's Edit Mode panel shows its section titles with Blizzard's fold arrow; the first time only the first section (Size on unit frames) is open.
- [x] Clicking a title opens / closes that section and the panel shrinks / grows to fit at once (`hidden` rows and `RefreshWidgets` -> `Layout` in LibEditMode); no gap or overlap left behind.
- [x] Switching to another frame's panel and back, and after a `/reload`, the panel opens the way it was left.
- [x] Reset Settings resets the values but leaves open sections open; the Settings button still shows; no Lua error.

Results:

- 2026-12-02, **pass** (run by the player): works.

## Frames without a portrait

Checked in the client 2026-12-02.

- [x] Show portrait off on each of the seven frames (Player, Target, Target of Target, Focus, Pet, Party, Boss) in each skin: no ring, badge or portrait leftovers; the health / power bars fill the frame inside its edge; back on, the frame looks as before.
- [x] The level in front of the name: a normal mob in the soft text color, an elite "82+" in amber, a rare in silver, a rare elite silver with an amber "+", a boss "??" in amber; mirrored frames (Target, Focus, Boss) end "82+ Hogger" at the right edge.
- [x] In an instance (secret names and levels) the name shows with the level in front of it and no Lua error (`Bars:drawName`: `SetFormattedText` with a secret `%s` after color codes and a `|T` escape).
- [x] With the portrait on and off, in an instance (secret names), names and health texts keep updating with no Lua error (`Bars:drawName` passes the name on untested).
- [x] Party without portraits: the role icon in front of the name at text height, the crown on the top edge above the leader's name; a role change and a leader change update both.
- [x] Show level, Show role icon and Show leader crown hide their piece with the portrait on (badge, role badge, crown on the ring) and off (before the name, on the edge); Show name off with Show level on shows the level alone.
- [x] The attached resource bar under a Player without portrait is as wide as the frame; the cast bar and auras sit under it as before.
- [x] Toggling these in Edit Mode redraws the sample at once; no Lua error in and out of combat.

Results:

- 2026-12-02, **pass** (run by the player): works.

## Bars flush with the border

Checked in the client 2026-12-03. Unit frame and cast bar bars now start right at the border (no 1 px fill
strip). In each skin (Modern, Classic, Forge, Slate, Blizzard), look at the
Player, Target, Target of Target, a party frame and a cast bar:

- [x] No gap between border and bars on any side; the bars do not cover the border line.
- [x] With the portrait on, the gap between ring and bars is unchanged.

Results:

- 2026-12-03, **pass** (run by the player): works.

## Blizzard skin

Checked in the client 2026-12-03 (paths, coords and inner shares are tuned
in `Core/Theme.lua`). Pick Blizzard on the options page, then look at:

- [x] The game files load (no green / missing squares): `FrameGeneral\UI-Background-Rock`, `Minimap\MiniMap-TrackingBorder`, `Minimap\UI-Minimap-Background`, `Minimap\UI-Minimap-Border`, `TargetingFrame\UI-StatusBar`, `CastingBar\UI-CastingBar-Spark`, `LFGFrame\UI-LFG-ICON-PORTRAITROLES`, `GroupFrame\UI-Group-LeaderIcon`, the icons `INV_Letter_15`, `INV_Misc_Eye_01`, `Ability_Tracking`, `INV_Misc_Bag_08`, `INV_Misc_PocketWatch_01`. If the leader icon is missing, set `Theme.textures.leaderIcon` back to our crown.
- [x] The stone under panels is dark enough (`panelArtTint` in the Blizzard palette) and the edge reads bronze / gold.
- [x] The button ring sits round and centred on portraits, level, role and corner badges and container buttons, the portrait fills its inside (`Theme.ringArts.button` coords `0, 0.59, 0, 0.59`, inner `0.64` are estimates); elite gold, rare silver, normal dimmed gold.
- [x] Round minimap: the bronze ring is round and centred and the map fills its inside (`Theme.ringArts.map` coords and inner `0.88` are estimates).
- [x] Role icons show the right cell per role (`Theme.roleCoords`); game icons on the minimap badges are round and fill the ring.
- [x] Numbers (health, power, cast time, aura timers, resource timers, clock, coordinates) in Arial Narrow; names in Friz Quadrata.
- [x] Picking Blizzard on the options page sets every frame's Bar texture to Blizzard; a frame changed in Edit Mode keeps its own; the XP / Reputation rows show 20 parts.
- [x] Other skins look exactly as before.

Results:

- 2026-12-03, **pass** (run by the player): works.

## Text options

Checked in the client 2026-12-02.

- [x] Edit Mode: a unit frame's Text section shows Font, Outline and Text shadow after Text size; the minimap has them in Look, XP / Reputation in Text. The Font list scrolls and lists Skin font, Inter, Inter SemiBold, Friz Quadrata, Arial Narrow, Skurri, Morpheus and the game fonts the client has (`Fonts.refresh`: `GetFont` on the game font objects).
- [x] With an addon that ships LibSharedMedia fonts: they are in the list (`LibStub("LibSharedMedia-3.0", true):HashTable("font")`), also the ones it registers after AnotherHUD loaded (read again at PLAYER_LOGIN).
- [x] Picking a font, Thick / None outline and Text shadow repaints names, values, level, cast bar, aura timers and stacks, resource timers, XP rows, zone, clock, coordinates and the addon container text; the default (Skin font, Thin, no shadow) looks exactly as before.
- [x] A font file the client can't load draws in the skin font (`SetFont` returns false), no Lua error.
- [x] Options page: Font and Outline dropdowns and the Text shadow checkbox (`Settings.CreateCheckbox`, `Settings.VarType.Boolean` on Forever) next to Skin; each sets every frame; a frame changed in Edit Mode afterwards keeps its pick.

Results:

- 2026-12-02, **pass** (run by the player): works.

## Options page

Checked in the client 2026-12-02.

- [x] Options > AddOns lists "AnotherHUD"; its page shows a Skin dropdown with Modern, Classic, Forge and Slate (`UI/Settings.lua`: `Settings.RegisterVerticalLayoutCategory`, `RegisterProxySetting`, `CreateDropdown`, `RegisterAddOnCategory` on Forever).
- [x] Picking a skin there repaints every frame at once (out of combat; in combat after it ends); reopening the page shows the pick.
- [x] /ahud and /anotherhud open the page (`Settings.OpenToCategory`); so does the Settings button in a frame's Edit Mode panel.
- [x] A frame changed in Edit Mode afterwards keeps its own skin; no Lua error with the page open while Edit Mode changes a skin.

Results:

- 2026-12-02, **pass** (run by the player): works.

## Movable tooltip

- [x] Edit Mode shows a "Tooltip" frame near the bottom right; drag it, close Edit Mode: hovering a mob, a player, a unit frame, a bag item and a buff shows the tooltip at the new spot; after a `/reload` it is still there.
- [x] Dragged to the top left, the tooltip opens downwards and to the right of the spot; at the top right, downwards and to the left.
- [x] Pin to cursor on: the tooltip sits right of and above the mouse and follows it; Cursor offset X / Y move it; no lines go missing (unit names, item stats).
- [x] Scale 50 / 150 makes the tooltip smaller / bigger; turned off in the AnotherHUD box the tooltip goes back to Blizzard's spot and size without a `/reload`.
- [x] Outside Edit Mode the anchor frame blocks no clicks (click the world under where it sits).
- [x] No taint: open and close the spellbook, talents, the world map and Edit Mode in and out of combat; `/console taintLog 1` shows nothing from AnotherHUD.

Results:

- 2026-11-29, **pass** (run by the player): everything works.

## Minimap container leaves map pins alone

Seen 2026-11-29: the frame rate dropped while moving and AnotherHUD's CPU time climbed by seconds per second; the container took map pins (named buttons of quest and route addons on the minimap) in and fought their addon every frame.

- [x] Walking and riding with Questie and Polestar on: the frame rate stays as with AnotherHUD off; AnotherHUD's CPU time (Titan Performance or `C_AddOnProfiler`) no longer climbs while moving.
- [x] Quest and route pins stay on the minimap and move with it; the addon container still holds the LibDBIcon buttons (AnotherLedger, Details, ...) and other buttons with the usual minimap button border.

Results:

- 2026-11-29, **pass** (run by the player): the frame rate stays up while moving.

## Unit frames (Plan 3)

Other unit frame addons off for this test. Run with the Player, Target, Target of
Target, Focus and Pet frames; a dummy and a group are enough.

Frames and Edit Mode:

- The five frames show at their default positions; in Edit Mode each shows
  with sample data (no target needed) and drags; positions differ per layout.
- Leaving Edit Mode with no target hides Target, Target of Target and Focus.
- Panel (Player): sections Size, Text, Look, Behaviour, Cast Bar, Auras,
  Fading show (foldable Expander rows with the packaged LibEditMode), our Settings
  button sits next to Reset Settings / Reset Position.
- The panel's `BackdropTemplate` child (`Units/Parts/Panel.lua`) shows the
  Round edge and fill.
- Detach cast bar on puts the Player cast bar on its own Edit Mode frame
  ("Player Cast Bar") that drags; off, that frame can't be selected
  (`Units/PlayerCastBar.lua`) and the bar hangs under the Player frame.
- Right click (`*type2 = "togglemenu"`) opens the unit menu, also with the
  gamepad UI; the tooltip shows on hover and another addon's tooltip is not
  hidden on leave (`GameTooltip:IsOwned`).
- Target of Target follows its unit within 0.2 s and shows the new unit's
  name right on a target change (`PLAYER_TARGET_CHANGED`, `OnShow` update).
- A frame turned off in the AnotherHUD box hides at once, stays hidden after
  leaving and reopening Edit Mode and on unit changes, and comes back (with
  its values, or its sample in Edit Mode) when turned on; Player off also
  hides a detached cast bar.
- Expected, not a bug: with the Player frame on, the totem bar is gone with
  `PlayerFrame` (it comes with the suite's action bar addon); class
  resources are on AnotherHUD's resource bar (Plan 5).
- The state driver (`[petbattle] hide; [vehicleui] hide; [@unit,exists] show;
  hide`) hides the frames in pet battles and, with Show in vehicle off, in
  vehicles.

Colors, bars and texts:

- `C_ClassColor.GetClassColor(classFile)` returns a color with `GetRGB`;
  `PowerBarColor[token]` holds `r, g, b` for every power token
  (`Core/UnitColor.lua`).
- `SetFormattedText` takes secret health, power and level arguments
  (`Units/Parts/Bars.lua`, `Ring.lua`); health and power texts show in a
  fight against a dummy and in a group with no Lua error.
- `UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)` and
  `UnitPowerPercent(unit, type, false, CurveConstants.ScaleTo100)` give the
  percent texts 0-100 (`Units/Base.lua`).
- `AbbreviateNumbers` accepts secret health / power values (Player health
  text 'Value', `Units/Base.lua`).

Portrait ring:

- A `MaskTexture` with the Disc file (`CLAMPTOBLACKADDITIVE`) clips the
  portrait to a circle; `SetPortraitTexture(tex, unit, true)` draws for units
  with secret identity (instances) without an error (`Units/Parts/Ring.lua`).

Cast bar (`Units/Parts/CastBar.lua`):

- `StatusBar:SetTimerDuration` takes the secret duration from
  `UnitCastingDuration` / `UnitChannelDuration` (cast fills, channel
  empties).
- `C_DurationUtil.CreateDurationTextBinding` shows the time with one decimal
  (`C_StringUtil.CreateNumericRuleFormatter`); its `Disable` / `Enable` keep
  the Edit Mode sample's "0.9".
- The Edit Mode sample (a static 62% texture over the hidden timed fill,
  after `ClearTimerDuration` when it exists) shows right after a real cast,
  and the next real cast fills normally again.
- `SetAlphaFromBoolean` with a secret `notInterruptible` shows the shield and
  the grey overlay only on uninterruptible casts (a dungeon boss); the grey
  overlay and the spark follow the fill texture.
- A kicked channel shows "Interrupted" (`UNIT_SPELLCAST_CHANNEL_STOP` with
  `interruptedBy`).
- `UnitCastingInfo` / `UnitChannelInfo` return no values at all when the unit
  is idle (`select("#", ...) == 0`).
- `INTERRUPTED` (or `CHANNEL_STOP` with `interruptedBy`) arrives before the
  cast's `STOP`, so the bar holds on "Interrupted" instead of hiding.

Auras (`Units/Parts/Auras.lua`):

- `Blizzard_AuraContainer` loads and
  `CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")`
  works when created at login.
- Auras show after /reload in combat and after toggling a frame on
  (containers made after login may be refused).
- The `HARMFUL|!PLAYER` / `HELPFUL|!PLAYER` filters show only other players'
  / NPCs' auras.
- `SetIcon`, `SetDurationCooldown`, `SetApplicationCount`, `SetDurationText`
  and `AddDispelTypeTexture` (Border style) work on the container's buttons;
  the dispel border colors match the approved type colors
  (`Theme.unitColors.debuff`).
- `SetDesaturated` on an icon of the others' groups sticks.
- The flow layout setters (`SetFlowLayoutAxis`, `...AnchorPoint`,
  `...GrowthDirection`, `...MaximumLineSize`, `...Padding`) and
  `AnchorUtil.FlowDirection` grow away from the portrait.
- Each kind's clip frame (`SetClipsChildren(true)`) cuts icons past the Aura
  rows setting, and since mine come first only other players' auras are cut;
  buffs sit under the debuffs (none of the debuffs' space when Debuffs is
  off).

Hiding Blizzard's frames (`Units/Base.lua`):

- Blizzard's Player, Target, Focus, Pet and cast bar never reappear: not
  after a vehicle, a pet battle, an Edit Mode layout switch or the
  lock-to-player toggle (the `SetParent` hook parks the cast bar again).
- Blizzard's Target of Target goes away with `TargetFrame`.
- Blizzard's party frames (`PartyFrame`, `CompactPartyFrame`) and boss frames (`BossTargetFrameContainer`) stay hidden.
- Raid-style party frames turned on mid-session stay hidden: `CompactPartyFrame_Generate` exists and may be hooked, and the holder's re-hide on `GROUP_ROSTER_UPDATE` / `PLAYER_ENTERING_WORLD` catches a `CompactPartyFrame` built after login (`Units/Group.lua`).
- The Boss block re-orders when a boss appears or leaves: `INSTANCE_ENCOUNTER_ENGAGE_UNIT` fires for boss units (`orderEvents`).

Group frames (Plan 4):

- `AuraContainer:AddAuraSlot(key, filter, { initializeFrame })` works and the `HARMFUL|RAID` filter returns the debuffs I can dispel (`Units/Parts/Dispel.lua`).
- `AddDispelTypeTexture` with `PreserveAsset` tints our white glow by debuff type; `SetTextureSliceMargins` on a texture is accepted.
- The dispel slot button covers the frame inside the client's flow layout (hover / click targets the member).
- Closing Edit Mode in combat gives no error from the dispel `AuraContainer` Show / Hide (it runs outside `Combat.after`).
- The role badge and the leader crown draw above the portrait ring and the glow draws above the panel (frame levels).
- `UnitInRange` answers (inRange, checked) with a secret pair in restricted contexts and `SetAlphaFromBoolean` takes it; a member beyond about 40 yards fades (`Units/Base.lua`).
- `UnitGroupRolesAssigned` / `UnitIsGroupLeader` exist and answer plain or secret values without an error (`Units/Parts/Role.lua`).
- The `[group:raid]` / `[@raid1,exists]` state driver on the plain holder frame with secure children hides Party in a raid and shows it in a party (`Units/Group.lua`).
- The Boss holder is hidden with no boss (`[@boss1,exists]` ... `[@boss5,exists]` driver) and shows when an encounter starts; Edit Mode still shows it.
- `INSTANCE_ENCOUNTER_ENGAGE_UNIT` / `UNIT_TARGETABLE_CHANGED` fire when boss units appear or change (the `orderEvents` line above covers the first).
- Hiding `PartyFrame`, `CompactPartyFrame` and `BossTargetFrameContainer` leaves no taint, and they don't reappear after a layout switch or the "raid-style party frames" toggle.
- Play checks: join and leave a party; a raid hides the Party block; role and leader changes update the badge and crown; someone going offline or dying shows grey, also on Target, Focus, Target of Target and Pet; a unit dies and is rezzed with no other event: the bar turns grey and back; a member out of range at about 40 yards fades; a dispellable debuff on a member glows; a boss encounter shows the Boss frames with casts and my debuffs; Sort by role after a fight in which someone joined re-sorts when combat ends.

Combat and taint:

- Dummy fight with `/console taintLog 1`: no AnotherHUD lines, no
  "Interface action failed" / blocked message; target and menu clicks work in
  combat.
- Hiding `PlayerFrame`, `TargetFrame`, `FocusFrame`, `PetFrame` and
  `PlayerCastingBarFrame` (events off, reparent to a hidden frame, re-hide on
  `Show`) leaves no AnotherHUD lines in the taint log.
- `/reload` in combat: the frames come back with no Lua error.

Results:

- 2026-11-22, first run by the player (other unit frame addons off): the
  frames work, no Lua errors and no blocked / forbidden action messages.
  The items above were not checked one by one and the taint log was not
  captured, so they stay open until a closer pass.
- 2026-11-22, Plan 4 (Party and Boss) run by the player: "all works".
  The Plan 4 items were not reported one by one, so they stay open until a
  closer pass.

## Plan 5: resource bar

Client APIs (`Bars/Resource.lua`, `UNVERIFIED (check in client)`):

- `GetSpecialization()` answers the 1-based spec index.
- `GetRuneCooldown(i)` answers start, duration, ready in `GetTime()`
  seconds (no Lua error when any of them is secret).
- `RUNE_POWER_UPDATE` fires when a rune starts or ends recharging.
- `UnitPartialPower("player", Enum.PowerType.Essence)` answers the next
  essence's progress 0..1000 and `GetPowerRegenForPowerType` (first return)
  the essence per second: the regenerating segment fills and its seconds
  count down.
- `UnitPower("player", Enum.PowerType.SoulShards, true)` answers the
  unmodified fragments and `UnitPowerDisplayMod` the fragments per shard
  (10): the next shard fills (Destruction shows fractions).
- `GetTime()` is plain while runes recharge in combat.
- The bar's `Show` / `Hide` in combat (Druid Cat Form) while parented to
  the Player frame: no blocked action message.
- The segments draw above their panel after the bar is reparented to the
  Player frame or the holder (frame levels follow the new parent).
- LibEditMode does not show or select the holder while it is hidden
  (Detach resource bar off).

In the client:

- Each class's bar: Rogue and Druid combo points, Paladin holy power,
  Death Knight runes (Blood red, Frost blue, Unholy green, recharging ones
  last with their seconds), Warlock soul shards, Windwalker chi, Arcane
  charges, Evoker essence; no bar for other classes and specs; a spec
  change adds or removes it.
- Druid Cat Form in combat: the bar shows in Cat Form and hides out of
  it; the cast bar under the Player frame does not move.
- Attached, the bar sits 4 px under the Player frame, right of the ring,
  and the cast bar and auras sit under it; Detach resource bar moves it
  onto its own Edit Mode frame ("Player Resource Bar") and the cast bar
  moves back up.
- Segment edges and dividers look sharp at the default and other sizes
  (slot widths can be fractional pixels).
- A talent that raises the combo point maximum adds segments
  (`UNIT_MAXPOWER`).
- The Encounter Bar still shows in a fight that uses it.

Results:

- 2026-11-25, run by the player: everything that can be checked on WoW
  Forever works. Forever has no Death Knights, Demon Hunters or Monks, so
  the runes (and their API lines above) and Windwalker chi cannot be
  checked there. Forever has no Evokers either (said 2026-11-28), so the
  essence lines cannot be checked; that code stays, tested only in `tests/test_resource.lua`.

## Plan 6: XP / reputation bar

Client APIs (`Core/Tracking.lua`, `Bars/Tracking.lua`, `UNVERIFIED (check in client)`):

- `UnitXP("player")` / `UnitXPMax("player")` answer the level's XP and its
  maximum; `GetXPExhaustion()` the rested XP (nil when not rested).
- `IsPlayerAtEffectiveMaxLevel()` is true at the level cap (also a trial or
  expansion cap); `IsXPUserDisabled()` is true with XP gain turned off.
- `C_Reputation.GetWatchedFactionData()` answers `name`, `reaction`,
  `currentReactionThreshold`, `nextReactionThreshold`, `currentStanding`
  (nil or no name when nothing is watched); else `GetWatchedFactionInfo()`
  answers name, reaction, min, max, value.
- `FACTION_BAR_COLORS[reaction]` has `r`, `g`, `b` (else the Theme copy).
- `BreakUpLargeNumbers` groups thousands in the client language.
- `PLAYER_XP_UPDATE` (unit event, player), `UPDATE_EXHAUSTION`,
  `PLAYER_LEVEL_UP`, `ENABLE_XP_GAIN`, `DISABLE_XP_GAIN`, `UPDATE_FACTION`
  fire for what they say.
- Blizzard's bars live in `StatusTrackingBarManager` (its children
  `MainStatusTrackingBarContainer` and `SecondaryStatusTrackingBarContainer`
  hide with it; only the manager is re-parented). Closing Edit Mode (also
  with Escape) gives no Lua warning from `StatusTrackingManager.lua`
  (confirmed in the client 2026-11-28).

In the client:

- The XP bar and the rested band fill to the right values (compare with
  the character pane); the rested band shows ahead of the XP fill.
- At the level cap (or with XP gain turned off) the XP bar goes and the
  reputation bar moves up; after a level-up the level in the text is right.
- Watching a faction in the reputation pane shows its bar at once;
  unwatching hides it. Renown / friendship factions show plain values.
- Blizzard's experience and reputation bars are gone (also after a level
  up and a zone change), and come back after /reload with the module off.
- Opening and closing Edit Mode, switching or resetting a layout, and
  saving: no Lua error and no blocked-action message with Blizzard's XP /
  reputation bars hidden; Blizzard's action bars keep their place.
- Edit Mode moves the frame, its panel works (every setting changes the
  bar) and the sample shows both rows.
- Texts show on mouse-over only (default), the mouse-over does not block
  clicks around the bar, the divider looks sharp between the two bars.
- Honor (`Bars/Tracking.lua`, UNVERIFIED): `UnitHonor` / `UnitHonorMax("player")`
  answer the honor toward the next honor level and its maximum,
  `UnitHonorLevel("player")` the honor level; `HONOR_XP_UPDATE` and
  `HONOR_LEVEL_UPDATE` fire when they change. With Show honor on, the honor
  bar matches the PvP pane, and three bars look right (two dividers) in
  every skin.
- Click to open (UNVERIFIED): out of combat a left click on the reputation
  bar opens the reputation pane (`ToggleCharacter("ReputationFrame")`), on
  the honor bar the PvP pane (`TogglePVPUI()`), on the XP bar nothing;
  `GetCursorPosition()` divided by the frame's effective scale matches
  `GetTop()` (the right bar opens at every UI scale); no taint line and no
  blocked-action message; a click in combat or in Edit Mode does nothing.

Results:

- 2026-11-26, run by the player: everything that can be checked on WoW
  Forever works. Forever has no renown, friendship or paragon factions, so
  the "Renown / friendship factions" line above cannot be checked there.

## Detached bars hide in vehicles

- With the Player's "Show in vehicle" off and both bars detached, enter a
  vehicle: the Player frame, the cast bar and the resource bar go away
  together and come back on leaving it (a state driver on the plain
  holder frames, `Base.followPlayer`). With the option on they stay.
- In Edit Mode both detached bars show and can be moved; after closing
  Edit Mode they follow the Player again.

Results: 2026-11-29, **pass** (run by the player).

## Turned-off unit frames stop their events

- Untick Target, then tick it again: its health, power, name and cast bar
  still update (the secure unit button template has no events of its own
  that turning off would drop). The same goes for Party with Show Player off
  and then on, and for the Party module off and on (the members re-order
  after a roster change).

Results: 2026-11-29, **pass** (run by the player).

## Minimap spike (gate)

The hard gate of the minimap (spec `docs/superpowers/specs/2026-11-28-minimap-design.md`):
any taint or blocked action from AnotherHUD here stops the minimap work
until it is rethought. Record the result here (date, pass / fail, what was seen).

Client APIs (`Core/MinimapRules.lua`, `Map/Minimap.lua`, `UNVERIFIED (check in client)`):

- `Minimap` can be re-parented, anchored and sized from addon code out of
  combat without taint, and keeps drawing, pinging and tracking in our frame.
- `Minimap:SetMaskTexture` with `Interface\Buttons\WHITE8x8` gives a square
  map, with the atlas `ui-hud-minimap-frame-generic-mask` a round one.
- `Minimap:GetZoom`, `SetZoom` and `GetZoomLevels` (levels 0 .. levels - 1);
  `OnMouseWheel` on `Minimap` fires over the map. Whether Blizzard's
  `Minimap` has its own `OnMouseWheel` (then that one zooms and ours only
  turns it on or off): the wheel zooms one step per notch, not two.
- Blizzard's minimap cluster is `MinimapCluster`; hiding it after the map
  moved out leaves the map working.
- The map (strata LOW) draws above our skin panel.
- Blizzard's ring around the map (`MinimapCompassTexture` and its underlay),
  the zoom buttons, the expansion button and the event button don't show on
  our map; the wheel still zooms (Blizzard's handler clicks the invisible
  zoom buttons).
- Square stays square after login and after a /reload (Blizzard re-sets its
  round mask; our `SetMaskTexture` hook puts ours back). Round looks round
  with Blizzard's `ui-hud-minimap-frame-generic-mask` (`Textures\MinimapMask`
  gave a broken, faint map on Forever, 2026-11-28).
- First run 2026-11-28: the map moved into our frame, but was round with
  Blizzard's ring around it (mask re-set by Blizzard, ring on
  `MinimapBackdrop`); fixed. Second run 2026-11-28: square, no Blizzard
  ring, looks right. Third run 2026-11-28: Round broken (fixed: Blizzard's
  round mask atlas); the AnotherHUD box was hidden under the action bar
  overlays (fixed: now right of the Edit Mode window). The group finder
  eye works but hangs below left of our map, where Blizzard anchors it
  (its badge spot top right comes in Plan 3). The taint steps
  below are still open.
- Libraries placing minimap buttons read the global `GetMinimapShape()`.
- `IsLoggedIn()` exists.

In the client (`/console taintLog 1`, then check `Logs\taint.log` and the chat
for blocked-action messages after each step):

- After /reload the map shows in the AnotherHUD frame, top right, square,
  with the skin border; Blizzard's cluster art, zone text and clock are gone.
- Shape Round: the map is round; back to Square: square again. Both look
  right at the edge (no black corners, no bleeding past the border).
- The map pings on a click, shows the player arrow, nodes and quest blips.
- The wheel zooms in and out over the map and stops at both ends; with
  Mouse wheel zoom off it does nothing.
- Map size slider: the map grows and shrinks with the frame.
- Open and close Edit Mode, move the frame, switch layouts and reset one:
  the map stays in our frame, no taint line.
- Enter and leave combat (also /reload in combat): no error, the map stays.
- Change zones (a portal, an instance) and /reload: the map stays in place.
- Queue for a dungeon from the group finder and accept the queue: no
  blocked action, no taint line from AnotherHUD.
- Turn Minimap off in the AnotherHUD box and /reload: Blizzard's minimap
  is back where it was, working; turn it on and /reload: ours is back.

Results: 2026-11-28, **pass**. After the fixes above: square and round
masks right, no Blizzard ring, wheel zooms, map stays in our frame through
Edit Mode, layout switches, combat, zoning and /reload; no taint line and no
blocked action (also queueing from the group finder); turned off, Blizzard's
minimap comes back after /reload. The gate is open: Plan 2 may start.

## Minimap Plan 2 (ring and elements)

Client APIs (`Map/Minimap.lua`, `UNVERIFIED (check in client)`):

- `GetMinimapZoneText()` answers the name the minimap shows;
  `C_PvP.GetZonePVPInfo()` (or `GetZonePVPInfo()`) the PvP type first.
- `ZONE_CHANGED`, `ZONE_CHANGED_INDOORS`, `ZONE_CHANGED_NEW_AREA` fire on
  zone changes, `CALENDAR_UPDATE_PENDING_INVITES` when invites change.
- The CVars `timeMgrUseLocalTime` / `timeMgrUseMilitaryTime` via
  `GetCVarBool`; `GetGameTime()` answers realm hour and minute.
- `C_Map.GetBestMapForUnit("player")` and
  `C_Map.GetPlayerMapPosition(id, "player"):GetXY()` (nil in instances).
- `C_Calendar.GetNumPendingInvites()`.
- `ToggleWorldMap()`, `ToggleCalendar()` and, after
  `C_AddOns.LoadAddOn("Blizzard_TimeManager")`, `TimeManager_Toggle()` open
  their panels from addon code without taint.

In game:

- Zone name and its color in a sanctuary, a friendly, a contested and a
  hostile zone; it changes on entering a subzone.
- The clock matches Blizzard's clock with local time on and off, and with
  24-hour on and off.
- The calendar button opens the calendar and glows with a pending invite.
- Coordinates (turned on) match the world map's and are empty in an
  instance.
- The round ring looks like the mockup in all three skins, and the round
  map (our disc as mask, `Minimap:SetMaskTexture` with an addon texture
  file) fills the ring evenly. First run 2026-11-28: with Blizzard's atlas
  the map circle sat smaller and off-centre in the ring; switched to our
  disc. Second run: off right after login, even after closing Edit Mode
  (the client reset the mask without our hook); ours now goes back on at
  `PLAYER_ENTERING_WORLD` and a frame later. Check: even right after login
  and after /reload.
- Clicks on the zone name, clock and calendar do nothing in combat; no
  taint line, no blocked action.
- Each Elements setting hides its element at once.

Results: 2026-11-29, **pass**. After the two mask fixes above: the round
map fills the ring evenly right after login and /reload; zone name and
colors, clock in all Blizzard settings, calendar, coordinates, the ring in
all three skins, the Elements settings and the combat guard all as
expected; no taint line, no blocked action.

## Minimap Plan 3 (mail, queue and tracking corners)

Client APIs (`Map/Minimap.lua`, `Map/Corner.lua`, `UNVERIFIED (check in client)`):

- Mail is `MinimapCluster.IndicatorFrame.MailFrame` (art `MailIcon`),
  shown by Blizzard only with unread mail.
- Tracking is `MinimapCluster.Tracking` (art `Background`, its `Button`'s
  `StateTexture` / `AddTexture`; the `Button` opens the tracking menu).
- The group finder eye is `QueueStatusButton` (art `Eye`, `Highlight`),
  shown only while queued; Blizzard re-anchors it (`UpdateDefaultAnchor`)
  and our `SetPoint` hook puts it back.
- `GetNumPoints` / `GetPoint`, `SetParent` on texture regions and
  `hooksecurefunc` on these frames' `SetParent` / `SetPoint`.

In game:

- New mail: the mail sign shows top left, its tooltip lists the senders;
  it goes away once the mail is read.
- The tracking button (bottom right) opens Blizzard's tracking menu and a
  choice there works.
- Queue for a dungeon: the eye shows top right; its tooltip and menu
  work; leaving the queue from its menu works; accepting a dungeon works;
  no blocked action, no taint line.
- Edit Mode open / close and a layout switch keep all three on the
  corners; on Round they sit on the rim in all three skins.
- Each setting: Mail and Tracking hide; Group finder off puts the eye
  back to Blizzard's place and look.
- Minimap off in the AnotherHUD box and /reload: Blizzard's buttons are
  back.
- The eye stays a Blizzard Edit Mode frame: dragging it in Edit Mode, saving
  and switching layouts snaps it back to our corner (its Edit Mode position
  is ignored while the corner is on); with `/console taintLog 1`, queue and
  accept a dungeon in combat: no AnotherHUD line in the taint log.
- With Group finder off (or the module off) the eye shows at Blizzard's
  place when queued.
- Mail arriving / read gives no Lua error (Blizzard's mail frame calls
  its parent's `Layout`).
- The tracking menu opens fully on screen from the bottom-right corner;
  where a game rule hides tracking, ours stays visible (we `Show` it).
- The eye's badge is 20 px on screen (an Edit Mode scale on it would
  change that).

Results: 2026-11-29, **pass**. Mail sign, tooltip and reading mail
without a Lua error; the tracking menu; the eye while queued (tooltip,
menu, leaving, accepting a dungeon); Edit Mode, layout switch and the
round rim in all skins; each setting; module off and /reload gives
Blizzard's buttons back; no blocked action, no taint line.

## Minimap Plan 4 (addon container)

Client APIs (`Map/Minimap.lua`, `Map/Container.lua`, `Core/MinimapRules.lua`,
`UNVERIFIED (check in client)`):

- `GetChildren` on `Minimap`, `MinimapBackdrop` and `UIParent`;
  `GetObjectType`, `GetName`, `GetPoint`, `GetRegions` and `GetTexture` on
  addon buttons (the border / background file IDs 136430 / 136467).
- LibDBIcon: `LibStub("LibDBIcon-1.0", true).objects`, its buttons'
  `border` / `background` fields, `RegisterCallback` for
  `LibDBIcon_IconCreated`.
- `hooksecurefunc` and `HookScript` on other addons' buttons.
- LibDBIcon pins its buttons (MEDIUM strata, level 8, fixed);
  `IsFixedFrameStrata` / `IsFixedFrameLevel` and `SetFixedFrameStrata` /
  `SetFixedFrameLevel` let us lift them above the panel and pin them back.
- LibDBIcon's mouseover fade is the `fadeOut` animation group;
  `HookScript("OnPlay")` on it works.
- `IsProtected` answers true for secure addon buttons (those stay on the
  map); `SetClampedToScreen` keeps the panel on screen.
- The click catcher (a full-screen `DIALOG` button) takes a click anywhere
  else; `AddonCompartmentFrame` exists and stays hidden.

In game:

- The bottom-left badge opens a panel left of the map with every addon
  minimap button (AnotherLedger's included) on a ring, by name, 4 per row,
  without the gold border.
- Clicks, right-clicks and tooltips of those buttons work; a click on one,
  a second badge click and a click elsewhere each close the panel.
- Dragging a button in the panel does nothing.
- An addon button set to show only on mouseover is visible in the panel.
- An addon that hides its button (its own setting): it leaves the panel.
- Move the map to the left screen edge in Edit Mode: the panel opens to
  the right.
- Round shape, all three skins, /reload: the badge on the rim, the buttons
  still gathered.
- Addon buttons off: the buttons sit around the map again and can be
  dragged; on again: back in the panel. Same with the minimap module off
  and /reload.
- No Lua error, no taint line, Blizzard's addon compartment button hidden.

Results: 2026-11-29, **pass**. All addon buttons (AnotherLedger's included)
in the panel by name without the gold border; clicks, tooltips and the three
ways to close; no dragging; mouseover buttons visible; the panel opens right
at the left screen edge; Round, all skins and /reload; Addon buttons off and
the module off give the buttons back; no Lua error, no taint line, the
compartment button hidden.

## Edit Mode spike (Plan 1, Task 7)

Setup first: link the addon and copy the libraries as in
`docs/DEVELOPMENT.md` (Setup, "Spike check"). Results go here (date,
pass / fail, what was seen). The spike's test frame is gone since Plan 3: run
these checks with the Player frame, whose panel has the sections Size, Text,
Look, Behaviour, Cast Bar, Auras and Fading. The Action Bar 1 setting was
removed on 2026-11-25 (action bars moved to their own addon); its items
below are history.

- **First:** the library loaded: `/dump LibStub and LibStub("LibEditMode", true) ~= nil`
  prints `true`. Library source: the CI `package-dry-run` job artifact (its
  zip holds `AnotherHUD/Libs/...`) or https://github.com/p3lim-wow/LibEditMode
  copied into `AnotherHUD/Libs/LibEditMode/`; its entry file `embed.xml`
  (at the repo root upstream) is what `embeds.xml` loads. If this prints
  `false`, nothing below can pass.
- The Player frame shows in Edit Mode, drags, snaps to screen and
  AnotherHUD frames, and its panel opens next to it with our Settings button
  and the library's reset buttons; positions differ per layout. (Grid and
  Blizzard-frame snap are not built yet, see above.)
- Checklist checkbox appears under Blizzard's list and toggles the Player
  frame (`EditMode/Checklist.lua`: `EditModeManagerFrame:HookScript("OnShow")`,
  a `BackdropTemplate` box on `UIParent` anchored under the window,
  `UICheckButtonTemplate` rows).
- "AnotherHUD look" checkbox appears in Action Bar 1's Edit Mode panel
  (`EditMode/SystemSettings.lua`: `LibEditMode:AddSystemSettings` with
  `Enum.EditModeSystem.ActionBar` and
  `Enum.EditModeActionBarSystemIndices.MainBar`); clicking it prints
  "AnotherHUD look: on / off".
- **Taint:** after opening Edit Mode, changing both, saving and leaving:
  `/reload`-free combat on a target dummy, cast from Action Bar 1, open the
  spellbook and talents in combat — no "Interface action failed" / blocked
  message; `/console taintLog 1` log shows no AnotherHUD lines. If taint
  lines point at `Checklist`, report it: the fallback moves the module
  toggles to the Settings window.
- With Edit Mode open, start a fight (target dummy) and change the Player's Width: no
  error, the size applies when combat ends.
- Reset Settings (the library's button) returns the Player's settings to
  their defaults with no Lua error.
- `BackdropTemplate` on the checklist box draws the round edge.
- Turn the Player frame off, /reload, open Edit Mode, turn it on: it appears
  and the chat says "Reopen Edit Mode to move it"; after closing and
  reopening Edit Mode it is selectable and drags, with no taint lines.
- The checklist box shows under the Edit Mode window and hides with it.

Results:

- 2026-11-21, first run (LibEditMode MINOR 19 from the `package-dry-run`
  artifact, another UI addon still enabled):
  - **Fail, fixed:** the library check printed `true`, but AnotherHUD fell
    back to "no LibEditMode": `Glue.lib()` expected `LibStub` to be a
    function, while the real one is a callable table. Fixed by looking it up
    with `LibStub:GetLibrary`.
  - **Pass after the fix:** the test frame is selectable and draggable in
    Edit Mode with its panel; the layout callback works (`lastLayout` saved
    as the active layout); the "AnotherHUD look" setting on Action Bar 1
    stores its value; BugGrabber recorded no AnotherHUD errors.
  - **Pass (by sight only):** combat on a target dummy with Action Bar 1
    after using the checklist and the Action Bar 1 setting showed no
    "Interface action failed" / blocked message. The taint log was not
    captured (`taintLog` was not on), so "no AnotherHUD lines in the taint
    log" is still open.
  - Still open: everything else in the list above (snapping, per-layout
    positions after a drag, Reset Settings, combat Width change, the
    checklist box and toggle details, rename / delete).
- [ ] LibEditMode fires "enter" / "exit" when Edit Mode opens / closes and
  `lem:IsInEditMode()` exists (Glue.inEditMode and `spec.onEditMode`).

## Release steps

1. `main` is green: `lua tests/run.lua` passes locally and the `test` jobs
   (Lua 5.1 and 5.4) and the `lint` job pass in GitHub Actions.
2. The open checks above are done in the client, or knowingly left for a
   later release.
3. `## Interface:` in `AnotherHUD/AnotherHUD.toc` matches the client
   (`/dump select(4, GetBuildInfo())`, 16001 today).
4. Run the CI workflow by hand on `main` (Actions > CI > Run workflow): the `package-dry-run` job's log lists one
   `AnotherHUD/` folder with the `.toc`, the code and `Libs/` (LibStub,
   CallbackHandler-1.0, LibEditMode), and no `docs/`,
   `tests/` or `CLAUDE.md`.
5. Add the version's entry on top of `CHANGELOG.md` (merged into `main`):
   the packager sends it to CurseForge as the release notes. Keep it short
   and precise: one bullet per player-visible change, one or two lines
   each, about ten bullets at most, small fixes together in one "Fixes:"
   bullet; no internals (refactors, tests, caches), no option details or
   reasons (those go in `README.md`).
6. Tag `main` with the version as a maintainer (`git tag -a v0.1.0 -m ...`,
   then `git push origin v0.1.0`). The tag's workflow run gets the repository secret `CF_API_KEY` (the CurseForge API token, set under Settings > Secrets and variables > Actions). The `package` job builds
   the zip (the `.toc` version comes from the tag), uploads it to CurseForge
   (`## X-Curse-Project-ID` in the `.toc`, once the project exists) and keeps it as the run's artifact for 30 days.
7. Check the `package` job log: `CurseForge ID: <project id> [token set]` near the
   top and `Uploading ... Success!` before `Packaging complete.`; then the file
   on CurseForge shows the changelog and the game version (the packager maps
   `## Interface: 16001` to `1.60.1`). Without `[token set]` the upload is
   skipped silently. After adding a missing secret, re-run the tag's workflow run (Actions, the run, Re-run all jobs).

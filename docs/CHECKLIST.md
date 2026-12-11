# AnotherHUD checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

Graphite skin (mockup 17), built 2026-12-12, not run in the client yet:

- [ ] Graphite is the default on a fresh install; a profile saved before keeps Modern (check a profile with no skin stored).
- [ ] Graphite on unit frames, bars, minimap, action bars, tooltip and the options window: charcoal panel, gold accents, Inter; matches AnotherLedger's Graphite.
- [ ] Setup step 1 shows six skin cards; "Graphite" fits its card.

Setup skin preview (mockup 16), built 2026-12-10, not run in the client yet:

- [ ] Step 1: each skin card shows a mini frame with that skin's border, ring and bar texture; the larger preview (Player frame with cast bar, Target frame, three buttons, map corner) follows the picked card and matches the real frames.
- [ ] Blizzard card and preview: stone-dark fill, gold ring, the game's bar texture; Modern: rounded border, square map corner.
- [ ] Clicking cards quickly never leaves a stale preview; Back to step 1 shows the current skin.
- [ ] Step 3: every option row fits its hint line, in English and German.

Look overrides (`Core/LookRules.lua`, mockup 15), built 2026-12-10, not run in the client yet:

- [ ] The Frame look rows sit under the text rows of the General page; the slider drags, clicks and takes the wheel (`GetCursorPosition` with the rail's scale); the value shows as a percent.
- [ ] Each Border value (Rounded, Round, Bevel, Thin, None) changes unit frames, cast bars, XP bar, resource bar, minimap, container, tooltip and action bars; None leaves no gap or error and the layout offsets follow.
- [ ] Each Background value (Flat dark, Stone, None) fills panels as in mockup 15; Stone on Modern uses the game's stone with its dark tint; opacity 10 % on every skin, including the Blizzard stone, keeps borders, bars and texts solid.
- [ ] Bar texture follows on the unit frames, cast bars, XP bar and resource bar; the Blizzard skin shows its bar texture without pinning; back on Modern the bars are Smooth again; a frame with its own pick keeps it.
- [ ] A frame's Edit Mode Look section (Bar texture, Border, Background, Background opacity): its pick wins over the Frame look; Follow look hands it back; the minimap panel has no Bar texture.
- [ ] The action bars restyle at once (no /reload) when a row changes; the Blizzard skin's native button art keeps its edge.
- [ ] Reset to skin clears the four rows and leaves each frame's own picks alone.

First-run setup (`UI/SetupWizard.lua`, mockup 14), built 2026-12-10, not run in the client yet:

- [ ] A fresh account (no `AnotherHUDDB`) opens the setup at the first login; an account with saved data does not; `/ahud setup` and the Setup page / footer button / minimap menu entry open it on step 1.
- [ ] The window looks as in mockup 14 on Modern and on Blizzard (cards, rows, dots, buttons); picking a skin card changes the frames at once and repaints the wizard and the options window.
- [ ] Step 2: each part's box matches reality; turning a part off hides its frames (unit frames and minimap live; action bars and Blizzard-hiding modules say /reload); the last step shows the /reload line only then.
- [ ] Step 3: each helper switches its option (same state as the Quality of life page).
- [ ] Skip setup, Esc and Finish end it and it does not come back at the next login; a /reload on step 3 reopens on step 3.
- [ ] Logging in in combat waits for the end of combat; the Edit Mode button on the last step opens Edit Mode; Esc with the options window also open does not error.

Options window and minimap button (`UI/OptionsWindow.lua`, `Core/OptionsPages.lua`, `UI/MinimapButton.lua`, mockup 13), built 2026-12-10, not run in the client yet:

- [ ] `/ahud`, the minimap button (left click) and an Edit Mode panel's Settings button open the window; Esc closes it; it can be dragged and reopens where it was left.
- [ ] The window draws as in mockup 13: nav list with the accent bar, fold-out headers with an arrow that turns, checkboxes two to a line, thin scroll thumb, wheel scrolling (BackdropTemplate, ScrollFrame, UISpecialFrames, the ChatFrame expand arrow rotated).
- [ ] Every option of the old page is there and works: Skin / Font / Outline / Text shadow, an Action bar switch (with the /reload line), the Rings button, every Quality of life switch and fold-out (five folds: NPCs and mail, Loot and items, Requests and messages, Interface, Game settings; each with small headings for the old groups; `/ahud` on a module id opens its fold), Profiles (pick, New, Delete popups).
- [ ] A dropdown opens a list under it; a long one (Font) scrolls; a click picks and closes; a click elsewhere closes it.
- [ ] Changing the skin with the window open repaints it (Blizzard look on the Blizzard skin, Modern otherwise) and the minimap button.
- [ ] The window opens in combat (nothing secure is touched); the Edit Mode button says it cannot open in combat; out of combat it opens Edit Mode (`ShowUIPanel(EditModeManagerFrame)` without taint).
- [ ] Options > AddOns > AnotherHUD shows one page with "Open AnotherHUD options" (`RegisterCanvasLayoutCategory`); the button opens the window.
- [ ] With the addon container on, the button is collected into it like the other addon buttons (scaled to the container's button size, right click menu still opens, left click toggles the window); with the container off it sits on the rim.
- [ ] The minimap button sits on the rim of the round and the square minimap at the saved angle, drags around the rim, shows the tooltip, and right click opens the menu below it; "Hide this button" hides it and `/ahud minimap` brings it back.

One-time copy of the AnotherBars settings (`Core/BarsCopy.lua`), not run in the client yet:

- [ ] With AnotherBars and AnotherHUD both enabled and `AnotherBarsDB` filled, the first login prints "AnotherBars settings copied: disable AnotherBars and /reload". Check the bars only after disabling AnotherBars and /reload (in the copy session both addons draw the bars, so looking at them there means nothing): they keep their padding, fade, totem bar position and the rings.
- [ ] In the copy session with both addons on there is no Lua error (BugSack, or `/console scriptErrors 1`).
- [ ] The second login prints nothing.
- [ ] Disable AnotherBars, /reload: nothing changes (settings, positions, rings stay).
- [ ] AnotherBars disabled from the start: no line, no error; enabling both later still copies once.

Options window fold-out sections (the old Blizzard-page template): replaced by the own window below.

Action bars, equipped item frame (APPROVED.md 12) and Modern edge above the icon
(APPROVED.md 11): all checked in the client (2026-12-05).

Quality of life ("Hide in Edit Mode"): all checked in the client (2026-12-03 and 2026-12-04):

- [x] Blizzard's Edit Mode list is read: with the switch on, Hide shows on Damage Meter, Cooldown Manager, Raid Frames, Status Bar 2 and other frames outside the first list (`QoL.discover`, `Core/QoLDiscover.lua`).
- [x] The exclusion keys match the client: no Hide on action bars, micro menu, bags or HUD tooltip; none on Player/Target/Focus/Pet/Party/Boss, cast bar, minimap or status tracking bar while the matching AnotherHUD module is on (`QoLDiscover.EXCLUDE`).
- [x] Hide on a party and a raid unit frame works (for party, AnotherHUD's Party module must be off, since Blizzard's party frame is excluded while it is on; or use a raid frame) in and out of combat, and untick brings it back.
- [x] Hiding AnotherHUD's minimap works, and it is still selectable in Edit Mode.
- [x] The "Quality of life" header shows on our own Edit Mode panels with the switch on and goes away with it off.
- [x] Turning the switch on and off gives every frame back with no `/reload`; Edit Mode shows hidden frames so they can be selected and un-hidden.
- [x] No taint: `/console taintLog 1`, switch on, hide and un-hide frames in and out of combat, open Edit Mode; the log names no AnotherHUD line.
- [x] The options page shows the "Quality of life" header (`UI/Settings.lua`).
- [x] Turning the switch on while Edit Mode is open: do the Hide rows show on an already selected panel? (If not, a "reopen Edit Mode" hint may be needed; `QoL/QoL.lua`.)

Quality of life ("Screen elements"): all checked in the client (2026-12-04):

- [x] Each catalog frame name exists on Forever: VehicleSeatIndicator, ZoneTextFrame, SubZoneTextFrame, UIErrorsFrame, UIWidgetTopCenterContainerFrame, AlertFrame, ReadyCheckFrame, RolePollPopup, BNToastFrame, TicketStatusFrame (`QoLCatalog`; CompactRaidFrameManager is seen).
- [x] The placeholder's first spot matches where Blizzard draws the frame (`QoLScreenRules.defaultPosition`), and its size is right (the catalog sizes are placeholders).
- [x] Moving each frame holds after Blizzard moves it: zone change, vehicle, alerts firing, ready check.
- [x] SubZoneTextFrame follows the moved zone text.
- [x] Frames Blizzard keeps placing (AlertFrame, top center widgets, TicketStatusFrame) stay on their box.
- [x] A Blizzard ClearAllPoints-only move does not leave a frame lost.
- [x] The raid manager moved in and out of combat; its buttons still work.
- [x] Scale (50 to 150) works on each frame.
- [x] Reset Position gives the frame back to Blizzard's spot.
- [x] The raid manager collapses and expands correctly while moved; there's no empty panel left on its box.
- [x] Reset or switch-off right after Blizzard repositioned a moved frame puts it back where Blizzard draws it now. Known limit: we restore the points recorded before the first move.
- [x] Hide works, with "Hide in Edit Mode" off too, and hidden frames still show in Edit Mode.
- [x] LibEditMode leaves a disabled placeholder hidden on Edit Mode enter.
- [x] Turning the switch off gives every frame back, with no reload.
- [x] Turning the switch on while Edit Mode is open prints "Reopen Edit Mode to move it", and the boxes work after reopening.
- [x] Taint log (`/console taintLog 1`) with the raid manager moved, scaled and hidden, in and out of combat, and with move and hide in combat on the other frames: no AnotherHUD line.

Quality of life ("Windows"): Character and Bags checked in the client (2026-12-04); the rest is open:

- [x] Character and Bags: the player's spike test (Edit Mode boxes, moving by the title bar, combined and separate bags, reset, combat) passed in the client (2026-12-04).
- [x] No taint reported on Character and Bags in that test (2026-12-04). No panel manager hook was needed.
- [ ] Each remaining frame name exists on Forever: PlayerSpellsFrame (Spellbook, which also holds talents; else SpellBookFrame), ProfessionsFrame (else TradeSkillFrame), CollectionsJournal, PVEFrame, AchievementFrame, WorldMapFrame, BankFrame, MailFrame, MerchantFrame, ClassTrainerFrame, GossipFrame, QuestFrame, AuctionHouseFrame (else AuctionFrame), FriendsFrame, CommunitiesFrame (else GuildFrame), CalendarFrame, GameMenuFrame (`QoLCatalog`, `-- UNVERIFIED` on each entry; the sizes are placeholders).
- [ ] Each of those windows opens at its box's spot (and stays there after Blizzard places it again), also the load-on-demand ones whose addon loads late (`Windows.lua` watcher on `Blizzard_*` `ADDON_LOADED`).
- [ ] Each of those windows drags by its title bar (the close button stays free), the drop keeps it where it was dropped, and the box follows.
- [ ] Scale, Reset Position and Reset all windows (also on Character and Bags), and a drop that ends in combat; unticking gives the window back and keeps its spot.
- [ ] The spellbook window also holds talents (PlayerSpellsFrame): moving it moves both; check that the Talents tab sits in the same window.
- [ ] The world map moves while windowed and is left alone while maximized (`WorldMapFrame:IsMaximized()` exists and is true then; no drag, no anchoring, the box takes it again when windowed).
- [ ] Taint log with several windows ticked and moved, in and out of combat, including a protected window opened in combat: no AnotherHUD line.

Action bars (bars merge, Plan 2: AnotherBars' code under AnotherHUD's names). AnotherBars v0.1.0 checked all of this in the client; UNVERIFIED again under the new names and core:

- [ ] Every bar (Action Bars 1-8, Stance, Pet Bar, totem bar) is skinned in all five skins (General Skin on the options page; switching into or out of Blizzard needs a /reload), and looks as in AnotherBars v0.1.0.
- [ ] Own padding, padding 0 (one bar frame; in Blizzard edge to edge without a frame) and Hide Blizzard art on each bar, also after Edit Mode and a zone change.
- [ ] Fading: Opacity out of combat and Full on mouse-over on each bar and the totem bar; full in combat and in Edit Mode.
- [ ] Proc glow (our halo in the drawn skins, Blizzard's flipbook in Blizzard) on reactive spells and proc buffs.
- [ ] Pet autocast badge on the Pet Bar (`petbar`): on / off follows the pet's autocast.
- [ ] Totem bar: its box shows and moves in Edit Mode with sample totems (`AnotherHUDTotemBar`), Blizzard's TotemFrame stays hidden, right-click destroys a totem, a totem dropped in combat shows at once.
- [ ] Rings: a ring's key opens it (hold and tap), the aimed slot is used, a key in combat only prints the message; the setup window (`AnotherHUDRingSetup`: new ring, key capture, slots, copy from another character, the `ANOTHERHUD_RINGS_*` popups) and the picker (mounts, toys, items, spells) work; the on-screen ring buttons move in Edit Mode (`Glue.addFrame`). The setup opens from the Action bars page's Rings... button, or via `/abars rings` if the button is missing; a ring button's Edit Mode Settings button opens the Action bars page.
- [ ] Micro menu and bag bar: Hide bar and Opacity on their Blizzard panels; shown fully in Edit Mode; key bindings still work while hidden.
- [ ] The bars' Edit Mode panels (Blizzard's bar panels and the totem bar's) show no Quality of life Hide row, and the Edit Mode checklist box lists no bar rows.
- [ ] Bar settings on Blizzard's panels (`System.attachAll`, ActionBar with `EditModeActionBarSystemIndices`, MicroMenu, Bags) show on each panel and their Settings button opens the options page.
- [ ] UNVERIFIED (check in client): `Settings.RegisterVerticalLayoutSubcategory(parent, name)` on Forever (`UI/Settings.lua` `subPage`): "Action bars" and "Quality of life" appear under AnotherHUD in Options > AddOns, are searchable, and each actually OPENS (not only appears; `OpenToCategory` with a sub-page id is unverified) from its Edit Mode panel's Settings button and from /abars (an action bar's panel opens Action bars, a QoL panel Quality of life, others General); /ahud opens General. With the call missing or failing, everything is on the main page (the Quality of life and Windows headers stay).
- [ ] UNVERIFIED (check in client): the Action bars page (`UI/Settings.lua` `barsPage`): each bar's box turns it off (asks for /reload, Blizzard's bar returns after it) and on (works at once, the bar's Edit Mode panel gets its settings, no duplicate bar after on / off / on); the Rings... button (5-argument `CreateSettingsButtonInitializer`) opens the ring setup window, or, if the game refuses the button (the page still builds, only the button is missing), `/abars rings` does (Task 3); the first ring can be created again from the setup. The General page's tooltips say "of all frames and bars".
- [ ] UNVERIFIED (check in client): `/abars` and `/anotherbars` open the Action bars page; `/abars rings` opens the ring setup window; `/abars fade` prints the fade report lines; `/abars version` (or any other word) prints the version; `/ahud` still opens the General page.
- [ ] UNVERIFIED (check in client): `FontString:GetShadowOffset` / `GetShadowColor` exist and answer on Forever (`Core/Look.lua` `rememberShadow`): Text shadow on, then off, takes the shadow off the ring counts, ring buttons, totem times and button texts at once, and Blizzard's hotkey keeps its own shadow.
- [ ] The cooldown countdown font: Text shadow on the options page reaches it (`Look.setFont` calls `SetShadowOffset` on the `CreateFont` object made by `Skin/Draw.lua` `cooldownFont`).
- [ ] In the Blizzard skin the bars keep Blizzard's own fonts (as AnotherBars v0.1.0): the General Font, Outline and Text shadow change nothing on the bar texts there (by design; other skins follow them).
- [ ] German client: the bar panels' Button shading dropdown says "Design" for its Skin value and in its tooltip, and the Text section reads "Texte" (AnotherHUD's words win over AnotherBars' "Skin" / "Text").
- [ ] Switching Skin, Font, Outline and Text shadow on the options page restyles at once the bars, the ring buttons, the totem bar and the cooldown texts (also after a fight when changed in combat); no reload between Modern, Classic, Forge and Slate.
- [ ] Switching into or out of Blizzard prints "Type /reload to apply" and leaves the bars as drawn until the /reload; switching back to the drawn skin before reloading needs no reload.
- [ ] Bars in the Blizzard skin keep Blizzard's fonts when Font / Outline / Text shadow change.
- [ ] Taint log (`/console taintLog 1`) with the bars skinned, padded and faded, a ring used, in and out of combat: no AnotherHUD line.

NPC shortcuts (`QoL/Gossip.lua`, `QoL/Merchant.lua`, `Core/QoLNpcRules.lua`): all checked in the client (2026-12-05).

Skip single gossip (`qolsingle` in `QoL/Gossip.lua`, `QoLNpcRules.pickSingle`): all checked in the client (2026-12-05).

Fast loot (`QoL/Loot.lua`, `Core/QoLLootRules.lua`, Looting section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Quick quests (`QoL/Quests.lua`, `Core/QoLQuestRules.lua`, Quests section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Open all mail (`QoL/Mail.lua`, `Core/QoLMailRules.lua`, Mail section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Auto-type DELETE (`QoL/Items.lua`, `Core/QoLItemRules.lua`, Items section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Decline duels and guild invites (`QoL/Requests.lua`, `Core/QoLRequestRules.lua`, Requests section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Quieter error text (`QoL/Errors.lua`, `Core/QoLErrorRules.lua`, Errors section in `UI/Settings.lua`): all checked in the client (2026-12-05).

- [ ] "Ability is not ready yet" (`ERR_ABILITY_COOLDOWN`, added 2026-12-05 after the player saw it still showing), "Spell is not ready yet" and "Item is not ready yet" are hidden too; other errors still show.

Accept summons (`QoL/Summons.lua`, `Core/QoLSummonRules.lua`, in the Requests section of `UI/Settings.lua`): all checked in the client (2026-12-05).

Thank buffs (`QoL/Thanks.lua`, `Core/QoLThanksRules.lua`, Requests section): built 2026-12-10, not run in the client yet.

- [ ] Another player buffs you in the open world: you do the thank emote once (chat shows "You thank <name>."), no Lua error.
- [ ] Same player buffs again within a minute: no second emote; after a minute: thanked again.
- [ ] No emote in a dungeon, raid, arena or battleground (`IsInInstance()` is not `"none"`), nor in combat.
- [ ] No emote for your own buffs, your pet's or an NPC's; none at login or after a loading screen.
- [ ] `UNIT_AURA` `updateInfo.addedAuras` entries carry `isHelpful` and `sourceUnit` out of combat, and `DoEmote("THANK", name)` is allowed from addon code (no taint message).
- [ ] Switch off in Requests: no more emotes, no reload needed; on again: works.

Profiles (`Core/ProfileRules.lua`, `Core/DB.lua`, Profiles section in `UI/Settings.lua`):

- [ ] The "Profiles" fold-out on the General page opens and shows the Profile dropdown listing "Default" and any others.
- [ ] "New profile..." and "Delete profile..." buttons show (`CreateSettingsButtonInitializer` 5-argument form; it asserted on the Windows page, so the buttons may be missing: `/ahud profile` is the fallback) and their popups (`StaticPopupDialogs` with `hasEditBox`, the box as `editBox` / `EditBox`) take a name and Enter.
- [ ] New profile: copies the current look, switches this character to it and says to /reload; after /reload the look is the copy's, and changing it leaves "Default" alone.
- [ ] Picking another profile in the dropdown changes nothing until /reload (the look stays, edits go to the running profile); after /reload that profile's look loads and the dropdown shows it. The dropdown shows the pick before the reload.
- [ ] A second character on "Default" keeps it while the first uses another profile.
- [ ] Delete: refuses "Default" and the profile in use; a deleted profile used by another character falls back to "Default" at its next login.
- [ ] `/ahud profile`, `use`, `new`, `delete` work in chat; `/ahud` alone still opens the page.

Richer tooltips (`Misc/Tooltip.lua` Unit info, `Core/TooltipRules.lua`):

- [ ] The Tooltip's Edit Mode panel shows a "Unit info" section with Class colors, Show target and Show guild rank ticked and Show item / spell IDs unticked on a fresh profile; the Quality of life page has a "Tooltip" fold-out (after Errors) with the same four boxes, and ticking one there changes the Edit Mode panel too.
- [ ] Class colors: a player's name in the tooltip takes their class color; a creature's name stays as it is. Which hook runs on Forever (`TooltipDataProcessor.AddTooltipPostCall` or `OnTooltipSetUnit`), `GameTooltip:GetUnit()` giving a unit token, `UnitClass`'s second return, `RAID_CLASS_COLORS`.
- [ ] Show target: a mob attacking someone shows "Targeting: name"; one attacking you shows "Targeting: you" in a warm color; a unit without a target adds no line. The line stays after the tooltip resizes (`AddDoubleLine`, `Show`).
- [ ] Hovering a fighting mob or player for several seconds: exactly one "Targeting:" line, never two (the post call runs again when the tooltip refreshes).
- [ ] Show guild rank: a guilded player's second line reads `<Guild> - Rank` (UNVERIFIED: `GetGuildInfo(unit)` giving guild and rank, the guild line being `GameTooltipTextLeft2` with exactly `<Guild>`, `SetText` keeping the tooltip's width); an unguilded player and a creature are unchanged.
- [ ] Show item / spell IDs (off by default): with it ticked, item and spell tooltips end in a dim "ID n" line (buff tooltips are not covered); only with `TooltipDataProcessor`: on the `OnTooltipSetUnit` fallback there is no ID line, once per hover (UNVERIFIED: `Enum.TooltipDataType.Item` / `.Spell` post calls and `data.id` on Forever); off, no line. The Quality of life fold-out and the Edit Mode panel show the same four boxes.
- [ ] Both options off: the tooltip is as before. The Tooltip module off (Edit Mode checklist) leaves the unit options working; with the options off too, the tooltip is Blizzard's.
- [ ] No error or taint line when mousing over units in combat, in a raid and on secret units (names that are secret values).

Camera (`QoL/Camera.lua`, `Core/QoLCameraRules.lua`):

- [ ] The Quality of life page has a "Camera" fold-out (after Tooltip, before Windows) with Camera follow and Reduce camera motion, all at the game's default on a fresh profile; it is not in the Edit Mode checklist.
- [ ] Camera follow: Smart / Always / Never change how the camera follows while moving (`cameraSmoothStyle` 1 / 2 / 0 is UNVERIFIED on Forever); back to default restores it.
- [ ] Reduce camera motion: bobbing is off and turning is gentler (`cameraBobbing`, `cameraYawSmoothSpeed`, `cameraPitchSmoothSpeed`; the calm values 0 / 90 / 90 are UNVERIFIED); unticking restores the old values.
- [ ] After a /reload, a relog and opening the game's own camera options, the settings are still ours (`PLAYER_ENTERING_WORLD` re-applies them; the game's own values are only read then, after its synced settings are in: going back to default must give the value you had before, also on a second PC); a missing CVar leaves no error.

Clean screenshots (`QoL/Screenshot.lua`, `Core/QoLShotRules.lua`):

- [ ] The Quality of life page has a "Screenshots" fold-out (after Camera, before Windows) with "Hide UI for screenshots", off by default; it is not in the Edit Mode checklist.
- [ ] Switch on, press the screenshot key out of combat: the UI disappears for the shot and returns right after; the saved picture has no UI (UNVERIFIED: `SCREENSHOT_STARTED` / `SCREENSHOT_SUCCEEDED` / `SCREENSHOT_FAILED` exist on Forever and fire before the picture is taken; `UIParent:Hide()` / `Show()` from addon code).
- [ ] In combat: the shot is taken with the UI, nothing breaks. A fight starting right after a shot (before the UI is back): the UI returns when the fight ends, no "blocked" popup.
- [ ] With Edit Mode open: the shot keeps the UI and Edit Mode stays open. After shots, with `/console taintLog 1`, no blocked action in a fight (hiding `UIParent` from addon code might taint).
- [ ] Name plates and floating combat text still show in the shot (they are not under the UI).
- [ ] Hide the UI with Alt+Z first, then take a shot: the UI stays hidden afterwards.
- [ ] A hidden UI never stays hidden (the 3 s fallback); switching the option off while it is hidden brings it back.

Graphics (`QoL/Graphics.lua`, `Core/QoLGraphicsRules.lua`, `Core/CVarApply.lua`):

- [ ] The Quality of life page has a "Graphics" fold-out (after Screenshots, before Windows) with HDR output, HDR strength, Grass density, View distance and Bloom, all at the game's default on a fresh profile; it is not in the Edit Mode checklist.
- [ ] Each game setting exists on Forever and takes effect (UNVERIFIED: `HDROutput`, `HDRFactor`, `groundEffectDensity`, `graphicsViewDistance`, `bloomEnable`, `bloomUserMult`; `/dump GetCVar("name")` before and after, and whether a loading screen or a restart is needed).
- [ ] Grass density 256 and View distance 9 really reach beyond what the game's own graphics window allows (or are clamped back, as the camera zoom was).
- [ ] HDR output on a monitor with HDR switched on in Windows: the picture changes; HDR strength changes the brightness; unticking returns to the old picture.
- [ ] HDR output with a monitor that has no HDR: the game may force it back to 0, so it is set again at every loading screen; check there is no flicker or stall at loading screens, and untick it if there is.
- [ ] Do Grass density and View distance overlap with the game's own graphics window (Ground Clutter, View Distance sliders)? If so, a row here is overwritten at the next loading screen when the game's slider is moved; note it in the README or drop the row.
- [ ] Back to "Game default": the old value returns (also after a /reload); the game resetting a setting at login is corrected at the first loading screen.
- [ ] A setting Forever does not have leaves no error.

## Release steps

1. `main` is green: `lua tests/run.lua` passes locally and the `test` jobs
   (Lua 5.1 and 5.4) and the `lint` job pass in GitHub Actions.
2. The open checks above are done in the client, or knowingly left for a
   later release. The bars merge ships as one combined release (Plans 1-4);
   the old AnotherBars CurseForge project is the player's to delete or keep
   (nothing here touches it).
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
   (project 1821061, `## X-Curse-Project-ID` in the `.toc`) and keeps it as the run's artifact for 30 days.
7. Check the `package` job log: `CurseForge ID: 1821061 [token set]` near the
   top and `Uploading ... Success!` before `Packaging complete.`; then the file
   on CurseForge shows the changelog and the game version (the packager maps
   `## Interface: 16001` to `1.60.1`). Without `[token set]` the upload is
   skipped silently. After adding a missing secret, re-run the tag's workflow run (Actions, the run, Re-run all jobs).

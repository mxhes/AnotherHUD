# AnotherHUD checklist

What still has to be confirmed in the Forever client, and the release steps.

Code that relies on an unconfirmed client API carries an
`UNVERIFIED (check in client)` comment; add a line here whenever you add one,
and remove both once it is confirmed.

## Open checks

One-time copy of the AnotherBars settings (`Core/BarsCopy.lua`), not run in the client yet:

- [ ] With AnotherBars and AnotherHUD both enabled and `AnotherBarsDB` filled, the first login prints "AnotherBars settings copied: disable AnotherBars and /reload". Check the bars only after disabling AnotherBars and /reload (in the copy session both addons draw the bars, so looking at them there means nothing): they keep their padding, fade, totem bar position and the rings.
- [ ] In the copy session with both addons on there is no Lua error (BugSack, or `/console scriptErrors 1`).
- [ ] The second login prints nothing.
- [ ] Disable AnotherBars, /reload: nothing changes (settings, positions, rings stay).
- [ ] AnotherBars disabled from the start: no line, no error; enabling both later still copies once.

Options window fold-out sections (`UI/Settings.lua` `section`, `UI/SettingsSection.xml`): all checked in the client (2026-12-05).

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

Skip single gossip (`qolsingle` in `QoL/Gossip.lua`, `QoLNpcRules.pickSingle`):

- [ ] Shows in the NPC shortcuts fold-out; an NPC with one option (an innkeeper, a trainer) is picked at once.
- [ ] A locked / greyed-out option beside one selectable option: the selectable one is picked (`C_GossipInfo.GetOptions` `status`, 0 selectable).
- [ ] A conversation chain: only the first single option is picked, also when `GOSSIP_CLOSED` fires between pages (its `interactionIsContinuing` argument); after the conversation ends the next NPC is picked again.
- [ ] An NPC Blizzard already picks for (`selectOptionWhenOnlyOption`) or that wants its window (`C_GossipInfo.ForceGossip`) is not picked twice; the option is selected once.
- [ ] Shift held and an NPC with a quest: the window shows as usual.
- [ ] An option that costs gold still asks the game's own confirmation.

Fast loot (`QoL/Loot.lua`, `Core/QoLLootRules.lua`, Looting section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Quick quests (`QoL/Quests.lua`, `Core/QoLQuestRules.lua`, Quests section in `UI/Settings.lua`): all checked in the client (2026-12-05).

Open all mail (`QoL/Mail.lua`, `Core/QoLMailRules.lua`, Mail section in `UI/Settings.lua`):

- [ ] The "Mail" fold-out shows Open all mail; with it on the inbox shows "Open all" at its bottom left, not over other buttons (`MAIL_SHOW`, `InboxFrame`, `UIPanelButtonTemplate`).
- [ ] A click empties several letters, gold then items, and says the total (`GetInboxNumItems`, `GetInboxHeaderInfo`, `GetInboxItem`, `TakeInboxMoney`, `TakeInboxItem`); no "busy" errors with 0.3 s between takes.
- [ ] A cash-on-delivery letter stays; full bags stop the run with "bags full" (`C_Container.GetContainerNumFreeSlots`).
- [ ] Stop mid-run and closing the mailbox mid-run stop it (`MAIL_CLOSED`).
- [ ] With Windows on, the button moves with the mail window.
- [ ] Does Forever's inbox already show Blizzard's own "Open All" button (`OpenAllMail`, retail since Legion)? If so, ours doubles it: decide with the player (hide ours, or drop the feature).
- [ ] A unique item already owned is passed over and the next letters are emptied; auction letters that delete themselves do not stop the run.

Auto-type DELETE (`QoL/Items.lua`, `Core/QoLItemRules.lua`, Items section in `UI/Settings.lua`):

- [ ] The "Items" fold-out shows Auto-type DELETE and opens and closes.
- [ ] Destroying a good (rare or better) item: the box is filled with the word and the Delete button is usable without typing (popup `DELETE_GOOD_ITEM`, `StaticPopup_Visible`, the box as `EditBox` / `editBox` / `StaticPopup1EditBox`, `DELETE_ITEM_CONFIRM_STRING`); you click Delete.
- [ ] Pressing Enter after the fill does not delete (the box lost the cursor, `ClearFocus`); only a click on Delete does.
- [ ] A good quest item (`DELETE_GOOD_QUEST_ITEM`) the same.
- [ ] A common or grey item (plain "Are you sure?") is untouched; other popups too.
- [ ] Turned off: the box stays empty (no reload needed).

Decline duels and guild invites (`QoL/Requests.lua`, `Core/QoLRequestRules.lua`, Requests section in `UI/Settings.lua`):

- [ ] The "Requests" fold-out shows both switches and opens and closes.
- [ ] A duel request from a stranger (`DUEL_REQUESTED`, `CancelDuel`) is declined, the popup goes away, one chat line says who.
- [ ] A duel request from a friend (`C_FriendList.GetFriendInfo`) and from a guild member (`IsInGuild`, `GetNumGuildMembers`, `GetGuildRosterInfo`) shows the popup as usual. Does a Battle.net friend's character count as a friend?
- [ ] A guild invite from a stranger (`GUILD_INVITE_REQUEST`, `DeclineGuild`) is declined, the popup closes (else `StaticPopup_Hide("GUILD_INVITE")` is needed), one chat line says who and the guild.
- [ ] Each switch handles only its own request; turned off, requests show as usual (no reload).
- [ ] Guild roster names: do they carry a realm tag on Forever (`GetGuildRosterInfo`)? A guild member is still not declined (names compared without it).
- [ ] The roster loads after login (`C_GuildInfo.GuildRoster`, `GUILD_ROSTER_UPDATE`); right after login a guild member is not declined.
- [ ] After `DeclineGuild()` the `GuildInviteFrame` closes; after `CancelDuel()` the duel popup closes (`StaticPopup_Hide("DUEL_REQUESTED")`).

Quieter error text (`QoL/Errors.lua`, `Core/QoLErrorRules.lua`, Errors section in `UI/Settings.lua`):

- [ ] The "Errors" fold-out shows Quieter error text and opens and closes.
- [ ] With it on, "Not enough rage / energy / mana", "Ability is not ready yet" and "Out of range" no longer show on screen; other errors (inventory full, stunned) still do, in red.
- [ ] `UI_ERROR_MESSAGE(errorType, message)` has those arguments on Forever; which of `QoLErrorRules.NAMES` exist as globals (a missing one only means that line is not hidden).
- [ ] Turned off: all errors show again at once, no reload (`UIErrorsFrame:RegisterEvent` after `UnregisterEvent`).
- [ ] No taint message appears in combat after turning it on and off.
- [ ] A kept error still plays its voice line (inventory full) and a repeated error replaces its line instead of stacking (`UIErrorsFrame:TryDisplayMessage` exists on Forever, else the `AddMessage` fallback with the error type as id).

Accept summons (`QoL/Summons.lua`, `Core/QoLSummonRules.lua`, in the Requests section of `UI/Settings.lua`):

- [ ] The "Requests" fold-out shows Accept summons.
- [ ] A summon from a party member (`CONFIRM_SUMMON`, `C_SummonInfo.GetSummonConfirmSummoner`): a chat line says it is accepted in 5 seconds, then `C_SummonInfo.ConfirmSummon()` accepts it. **Is `ConfirmSummon()` blocked as protected on Forever? If so the module cannot work: drop it.**
- [ ] Clicking Accept or Decline yourself within the 5 seconds: nothing happens afterwards (Forever has no `CONFIRM_SUMMON_CANCELLED`: the same summon must still be pending when the 5 seconds end, `GetSummonConfirmSummoner`).
- [ ] A summon from a stranger, and one while in combat: not accepted, the popup stays.
- [ ] The popup closes after the accept (else `StaticPopup_Hide("CONFIRM_SUMMON")` is needed); `UnitInParty` / `UnitInRaid` work with the summoner's name (does `GetSummonConfirmSummoner` return a realm tag? the bare name is tried too); accepting by hand within the 5 seconds ends the automatic accept (no "Accepted" line); `GetSummonConfirmTimeLeft` exists.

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

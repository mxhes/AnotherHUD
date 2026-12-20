# AnotherHUD development

Status: v0.2.0 is released (tag `v0.2.0`): unit frames (Player with cast
bar, Target, Target of Target, Focus, Pet, Party, Boss), the class resource
bar, the XP / Reputation bar, the minimap, the movable tooltip, the action
bars merged in from AnotherBars (`ActionBars/`, `Skin/`, `UI/Ring*.lua`),
the Quality of life switches, the own options window with its minimap
button, the first-run setup and the look overrides. Six skins; Graphite is
the default for new profiles since 2026-12-12. What still needs a client
check is in `docs/CHECKLIST.md`, ideas in `docs/BACKLOG.md`. The design and
its reasons are in `docs/superpowers/specs/2026-11-21-anotherhud-design.md`.

## Setup

- Repo: https://github.com/mxhes/AnotherHUD (`main`, changes through pull
  requests).
- Client: WoW Forever, `C:\Program Files (x86)\World of Warcraft\_forever_\`.
  For testing in game, link the addon folder into `Interface\AddOns`:
  `New-Item -ItemType Junction -Path "<WoW>\_forever_\Interface\AddOns\AnotherHUD" -Target "D:\GitRepos\AnotherHUD\AnotherHUD"`.
- `Libs/` is fetched by the packager (`.pkgmeta` externals). For a local copy
  with Edit Mode, run the packager dry run once or copy LibStub,
  CallbackHandler-1.0 and LibEditMode into `AnotherHUD/Libs/` (git-ignored).
- Tools: Lua 5.4 (local), luacheck, gh.

**Spike check (Edit Mode, Plan 1 Task 7).** Run once by the player, in
PowerShell; nothing here is done by the build.

1. Close the game. Link the addon (WoW folder as above):
   `New-Item -ItemType Junction -Path "C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\AnotherHUD" -Target "D:\GitRepos\AnotherHUD\AnotherHUD"`
   (if the folder exists from an installed release, move it away first).
2. Libraries: create `D:\GitRepos\AnotherHUD\AnotherHUD\Libs\` and put in it
   `LibStub\LibStub.lua`, `CallbackHandler-1.0\` (with
   `CallbackHandler-1.0.xml`) and `LibEditMode\` (with `embed.xml`), the
   paths `embeds.xml` loads. Easiest source: the artifact of the CI
   `package-dry-run` job (its zip holds `AnotherHUD/Libs/...`; copy that
   `Libs` folder over). Or copy https://github.com/p3lim-wow/LibEditMode
   (the whole repo; `embed.xml` sits at its root, checked against upstream)
   into `AnotherHUD\Libs\LibEditMode\`, plus LibStub and CallbackHandler-1.0
   from their own releases. Never from another addon's copy (it may be modified).
3. Start the game, enable AnotherHUD in the AddOns list, log in. First check
   the library loaded: `/dump LibStub and LibStub("LibEditMode", true) ~= nil`
   must print `true` (else the files are not where `embeds.xml` looks; fix
   step 2 before going on). Then `/console taintLog 1` and `/reload` once
   so logging starts clean.
4. Run the open checks in `docs/CHECKLIST.md`. The taint log is
   `C:\Program Files (x86)\World of Warcraft\_forever_\Logs\taint.log` (written on logout / `/reload`): search it
   for `AnotherHUD`.
5. Write the results under the check in `docs/CHECKLIST.md`. If the checklist
   taints, the fallback from the design applies: module toggles live only
   in the Settings window; note it here.
6. `/console taintLog 0` when done.

## Code layout

| Folder / file | What it holds |
| --- | --- |
| `AnotherHUD.toc` | load order |
| `embeds.xml` | LibStub, CallbackHandler, LibEditMode |
| `Core/Util.lua`, `Core/Locale.lua`, `Locales/deDE.lua` | helpers, texts |
| `Core/Theme.lua` | colors, fonts, sizes, textures, skins (from AnotherLedger); palettes per skin (`Theme.palettes.leather` is `Theme.colors`, `polaris` the Modern colors, `graphite` the Graphite colors), `Theme.colorsOf(skin)`, `Theme.fontOf(skin)`, `Theme.ringShades(skin)`, `Theme.skinChoices` (the Skin dropdown values) |
| `Core/Fonts.lua` | text options: the Font list (`Fonts.names`, one shared table filled in place by `Fonts.refresh`: Skin font, Inter, game fonts, LibSharedMedia fonts when loaded), `Fonts.style(skin, face, outline, shadow)` (pure) and `Fonts.apply(fs, style, size)`, which every text on our frames goes through |
| `Core/ProfileRules.lua` | pure rules of the profile picker: `MAX` (24), `validName(name, existing)` (trimmed name, or nil and "empty" / "long" / "taken", ignoring case), `canDelete(name, active)` (not Default, not the active one) |
| `Core/DB.lua`, `Core/Options.lua` | saved state, settings, profiles |
| `Core/BarsCopy.lua` | the one-time copy of the AnotherBars saved settings into ours (`BarsCopy.run`, `BarsCopy.ID_MAP`); pure, called by `Core.init`; loads right after `Core/DB.lua` |
| `Core/Modules.lua` | module registry; `Modules.QOL_GROUPS` (the Quality of life switch groups without an Edit Mode frame: a new such group goes here) and `Modules.optionsOnly(spec)` (children, action bars and those groups; the Edit Mode checklist leaves them out, `OptionsPages.pageOf` sorts the groups into "qol") |
| `Core/Combat.lua` | combat-lockdown queue |
| `Core/UnitText.lua`, `Core/UnitColor.lua`, `Core/UnitState.lua` | pure unit frame rules: bar / level texts, health / ring / power / cast colors, fading, visibility conditions |
| `Core/UnitLayout.lua` | pure unit frame geometry from the approved mockups: ring, bars, badge, aura rows; without the portrait bars edge to edge and the inline level / role spots |
| `Core/GroupLayout.lua` | pure group rules: member order, block offsets, holder visibility conditions |
| `Core/Resource.lua` | pure class resource rules: the resource of a class / spec (`forPlayer`), Druid Cat Form (`active`), segment count, rune order, the regenerating essence segment, timer text, the attached box under the Player frame and the space it keeps |
| `Core/Tracking.lua` | pure XP / reputation rules: the XP bar's range, rested end and text (`xp`, `xpText`), the honor row (`honor`, `honorText`), the row a click hits (`rowAt`), the watched faction's range and text in both client shapes (`reputation`), standing names, number grouping, reaction colors (`reactionColor`, a copy) |
| `Core/MinimapRules.lua` | pure minimap rules: the mask texture of a Shape (`mask`), the `GetMinimapShape` answer (`shapeName`), the mouse wheel zoom step within the zoom levels (`zoom`), the clock text in 24 h / 12 h (`clockText`), the coordinate text (`coordText`), the zone name color of a PvP type (`zoneColor`, a copy of `Theme.minimapZoneColors`) |
| `Core/TooltipRules.lua` | pure tooltip rules (also `classColor(classFile, colors)`, `targetKind(hasTarget, isPlayer)`, booleans only because names may be secret, `guildLine(guild, rank)` and `idLine(id)`): where the default-anchored tooltip goes (`anchor`: the cursor with offsets, or the anchor frame's point) and the Scale factor (`scale`, clamped to 0.5..1.5) |
| `Core/QoLCatalog.lua` | pure catalog of the Blizzard frames the Quality of life part handles: group A ("systems") frames are hidden, group B ("screen") frames are moved, scaled and hidden, group C ("windows") windows are moved and scaled (`entries`, `validate`, `byGroup`); frame names and Enum keys are retail's, unverified on Forever |
| `Core/QoLScreenRules.lua` | pure rules for the screen elements: `defaultPosition` (whole-pixel offset from the screen centre, so Reset Position in the same session matches it exactly), `size`, `scale` (50 to 150 percent) |
| `Core/QoLWindowRules.lua` | pure rules for the QoL windows: `cascade(i)` (the start spot of the i-th window: CENTER, 24 px down and right per step, so the boxes don't sit on each other) and `dropPosition(rect, parentW, parentH)` (a dropped window's centre as a whole-pixel offset from the parent's centre; nil for no rect) |
| `Core/QoLLootRules.lua` | pure rule of Fast loot: `autoLootOn(eventArg, setting, modifier)` (a boolean `LOOT_READY` argument wins, else the auto-loot setting XOR the modifier held) |
| `Core/QoLErrorRules.lua` | pure rule of Quieter error text: `NAMES` (the game's message globals), `spamList(globals)` (set of the texts found), `isSpam(message, list)` |
| `Core/QoLQuestRules.lua` | pure rules of Quick quests: `pick(active, available, opts)` (a finished active quest first with `turnin`, then the first non-trivial available one with `accept`; nil with `shift`; returns `{ kind, id }`), `reward(numChoices)` (0 / 1 / nil for two or more), `canComplete(completable, money)` (completable and no gold asked), `acceptDetail(info)` (false for `trivial`, `shared` or `autoAccept`) |
| `Core/QoLNpcRules.lua` | pure rules of the NPC shortcuts: `ICONS` (gossip option icon file IDs for bank / taxi, checked on Forever), `pickOption(options, kind, numQuests, shift)` (the one option with the kind's icon; nil with Shift, any quest, or zero / two matches), `pickSingle(options, numQuests, shift, used)` (the one option with status 0 or none; nil with Shift, any quest, `used`, or zero / two selectable), `isJunk(info)` (grey, sells for something, not locked), `repairPayer(cost, money, guild)` (`"guild"` when allowed and both withdraw limit and guild bank cover it, else `"own"` / `"poor"`; nil with nothing to repair) |
| `Core/QoLMailRules.lua` | pure rule of Open all mail: `key(take)`, `nextTake(letters, freeSlots, skip)` (takes in `skip` passed over; a letter's gold before its items, cash-on-delivery letters skipped; with no free slot gold still, else `{ stop = "bags" }`; `{ stop = "done" }` when nothing is left) |
| `Core/QoLItemRules.lua` | pure rule of Auto-type DELETE: `isTypedDelete(which)` (true for the popups `DELETE_GOOD_ITEM` and `DELETE_GOOD_QUEST_ITEM`, which ask for a typed word) |
| `Core/QoLThanksRules.lua` | pure rule of Thank buffs: `COOLDOWN` (60 s) and `shouldThank(buffer, isOtherPlayer, isFriendly, instanceType, inCombat, lastAt, now)` (known buffer, another friendly player, `instanceType == "none"`, no combat, not thanked within the cooldown) |
| `Core/QoLSummonRules.lua` | pure rule of Accept summons: `DELAY` (5 s) and `shouldAccept(summoner, inGroup, inCombat, timeLeft)` (known summoner in the group, no combat, summon not over) |
| `Core/QoLCameraRules.lua` | pure rule of Camera: `CVARS` (every game setting a plan can set), `plan({ follow, calm })` (`{ [cvar] = text }`, unknown values = default), `followChoices()` (`{ value, label }`, default first) |
| `Core/QoLShotRules.lua` | pure rule of Clean screenshots: `onStarted(state)` (`"hide"` for a shown UI out of combat that we have not hidden) and `onDone(state)` (`"show"` only for a UI we hid), `state = { visible, inCombat, hidByUs }` |
| `Core/OptionsPages.lua` | the options window as data: `pages()` (General, Action bars, Quality of life, Profiles, Setup, About; each `{ id, label, sections = { { id, label, fold, rows } } }`, a row `{ type = checkbox / dropdown / slider / button / text, id, label, tooltip, get, set, choices, click }`, module switches carry `module = id`), `pageOf(id)` (module id or page name -> page id), `sectionOf(id)` (page and section holding a module's switch); `qolPage()` builds the Quality of life page: the plain `qol = true` switches first (no header), then five fold-outs (`npcmail` NPCs and mail, `lootitems` Loot and items, `requests` Requests and messages, `interface` Interface, `game` Game settings), each a list of `text` heading rows (NPC shortcuts, Quests, Mail; Looting, Items; Requests, Errors; Tooltip, Windows, Screenshots; Camera, Graphics) followed by their rows (module switches by `group`, the tooltip boxes, the `qolwindows` switch and window ticks, the Camera and Graphics option rows); the rows call the `UI/Settings.lua` helpers, `ns.Modules`, `ns.Options` and the Edit Mode checklist |
| `Core/SetupRules.lua` | pure rules of the first-run setup: `STEPS` (skin, parts, helpers, done), `PARTS` (frames, bars, actionbars with `modules = "bars"` resolved through `Settings.bars()`, minimap), `HELPERS` (qolthanks, qolfastloot, qoljunk, qolrepair, qolaccept, qolerrors), `stepAfter` / `stepBefore`, `shouldOpen(setup, inCombat)` |
| `Core/QoLGraphicsRules.lua` | pure rules of Graphics: `CVARS`, `plan({ hdr, hdrFactor, grass, distance, bloom })` (`{ [cvar] = text }`, unknown values = default) and the `hdrFactorChoices()` / `grassChoices()` / `distanceChoices()` / `bloomChoices()` lists (`{ value, label }`, default first) |
| `Core/CVarApply.lua` | the save / apply / restore loop shared by Camera and Graphics: `CVarApply.apply(plan, names, owner, key, get, set)` saves the game's value in `owner[key][name]` the first time a name is changed (never while a value equals the wanted one, as text or number), sets it, and restores and clears it when the plan no longer asks; a `get` that returns nil skips the name; `get` / `set` run in a pcall; a restore the game refuses keeps the saved value |
| `Core/QoLRequestRules.lua` | pure rule of Decline duels / Decline guild invites: `declineRequest(name, isFriend, isGuildMember)` (true for a known sender who is neither; false for friends, guild members and a nil / empty / non-string name) |
| `Core/QoLDiscover.lua` | pure: turns Blizzard's registered Edit Mode frames into catalog-shaped entries (`entries(frames, enum, catalog, isExcluded)`) plus the `EXCLUDE` rule list; everything comes in as arguments |
| `Core/LookRules.lua` | the look overrides (pure but for `global()`): `FOLLOW_SKIN` / `FOLLOW`, choice lists `textures` / `borders` / `backgrounds`, `OPACITY`, `defaults()`, `global()` (the active profile's `look`), `resolve(skin, frame)` (frame pick > global row > skin; the skin itself when nothing overrides, else one cached table per combination; sets `border`, `barTexture`, `fillColor`, `fillAlpha`, `panelArt`; a native skin keeps its border), `textureOf(frame, skin)`, `controls(d)` (the four Edit Mode controls and their defaults) |
| `Core/Look.lua` | the action bars' look (pure): the skin they draw in (`wantedId`: the options page's Skin, else the profile's, Graphite when unknown; cached until `refresh`, `pin` until a /reload; `Theme.barSkin`), their text style (`style`, `setFont`, `fontKey`: the page's Font, Outline and Text shadow), edge lines, shading, icon tints, text sizes |
| `Core/BarList.lua` | pure list of Blizzard's action bars (`bar1`..`bar8`, `stance`, `petbar`): frame, button prefix, count, Edit Mode system key (`ns.BarList`) |
| `Core/Art.lua` | pure list of Blizzard's bar art that Hide Blizzard art hides |
| `Core/Grid.lua` | pure padding math for Blizzard's bars (button offsets, gaps) |
| `Core/Layout.lua` | our padding on Blizzard's bars: hooks their layout and re-anchors the buttons out of combat |
| `Core/Fade.lua` | pure bar fading: the alpha a bar wants and how fast it gets there |
| `Core/Reactive.lua` | pure list of reactive spells per class and when they glow |
| `Core/Totems.lua` | pure totem bar rules: slot geometry, drain bar |
| `Core/Rings.lua` | pure radial menu rules: slot geometry, aiming, keeping the ring on screen, editing a ring's slots |
| `Core/RingSlot.lua` | what one radial menu slot (mount, toy, item, spell) does and shows; client calls nil-checked at call time |
| `Core/RingStore.lua` | saved radial menu rings per character (`ns.db.rings`) |
| `Core/RingCatalog.lua` | the radial menu picker's lists of the player's mounts, toys, items and spells |
| `Core/Core.lua` | `Core.init`: saved state, then Edit Mode registration, settings on Blizzard's panels (`System.attachAll`) and the QoL frames (with the switch on `QoL.discover`, which refreshes them; with it off nothing runs), then each QoL helper's `refresh` from the `QOL_REFRESH` list and the Camera / Graphics `listen` |
| `Skin/Blizzard.lua` | every Blizzard name the button skin uses (regions, update functions to hook) in one place; a missing name does nothing |
| `Skin/Draw.lua` | drawing helpers for our overlay frames (tinted lines, 1 px rectangles, gradient strips) and `cooldownFont(size)`: the gold countdown font object, named with `Look.fontKey()` so a font change makes a new one |
| `Skin/Glow.lua` | the proc glow: one halo picture (`Theme.textures.halo`) cut into nine parts, breathing in brightness |
| `Skin/ProcFlipbook.lua` | the Blizzard skin's proc glow: Blizzard's own loop flipbook on a frame of ours |
| `Skin/Base.lua` | the shared base of the button look: panel fill, edge lines, shading (buttons and totem slots); Modern: the Rounded edge on its own frame above the icon and `placeIcon` (icon under it, cut by `RoundedMask`) |
| `Skin/Button.lua` | the action button look on a Blizzard button: our own frames over it, the texts through `Look.setFont`, hooks in a weak table; an equipped item (`IsEquippedAction`) gets the green edge (`Look.edgeColor`) and inner glow, Blizzard's `<button>Border` is hidden after every Show / SetAlpha |
| `Skin/Autocast.lua` | the pet autocast badge: ring lines, panel fill, breathing dot |
| `Skin/TotemSlot.lua` | one totem slot: a secure button that destroys its totem on right-click, time left and drain bar |
| `Skin/RingView.lua` | one radial menu ring on screen: slots on a circle, centre badge, aimed slot name and wedge |
| `Skin/Art.lua` | Hide Blizzard art: the regions of `Core/Art.lua` go to alpha 0 out of combat and back |
| `Skin/BarFrame.lua` | padding 0: one skin panel wraps the whole bar, 1 px dividers between the icons |
| `Skin/Fade.lua` | fading: one driver frame per bar animates the bar frame's alpha (`Core/Fade.lua` decides) |
| `Skin/Procs.lua` | which skinned buttons show the proc glow (reactive spells, proc buffs, the game's events) |
| `ActionBars/Common.lua` | `ns.BarModules.Common`: one module per Blizzard bar (`Common.define(id, extra, overrides)`, on Blizzard's ActionBar panel through `spec.system`): Look, Text and Fading settings, the button skin on each button, Hide Blizzard art, own padding (`Common.layout`, `layoutAll`) and fading |
| `ActionBars/ActionBar.lua`, `ActionBars/Stance.lua`, `ActionBars/Pet.lua` | `bar1`..`bar8`, `stance` (own padding off by default, refresh after Blizzard's stance update), `petbar` (the Pet Bar; autocast badge on each button) |
| `ActionBars/Totem.lua` | `totem`: the totem bar, our own Edit Mode frame (`AnotherHUDTotemBar`) with four secure slots; parks `TotemFrame` |
| `ActionBars/Blizzard.lua` | `micromenu`, `bagbar`: Hide bar and Opacity on Blizzard's Micro Menu and Bags panels; Blizzard's frames, not restyled |
| `ActionBars/Rings.lua` | `rings`: the radial menu rings: one hidden secure launcher per ring (`AnotherHUDRingLauncher<uid>`) on the ring's key, one ring view, hold / tap, out of combat only |
| `ActionBars/Style.lua` | `ns.ActionBars.Style.changed(key)`: the bars follow the options page (Skin, Font, Outline, Text shadow) |
| `EditMode/Glue.lua` | registers modules with LibEditMode, positions per layout; `addFrame(id, frame, label, defaultPosition)` / `removeFrame(id)` for frames that are not modules (the on-screen ring buttons: no settings panel) |
| `EditMode/Panel.lua` | builds a module's settings sections for the Edit Mode panel |
| `EditMode/Snap.lua` | snapping to grid, screen and frames |
| `EditMode/Checklist.lua` | module toggles in the Edit Mode window |
| `EditMode/System.lua` | settings on Blizzard's own Edit Mode panels: `attachAll()` puts each enabled module with `spec.system = { name, index, indexEnum }` on its panel (idempotent, returns the count), `attached(id)`; enter / exit reach `onEditMode` |
| `Units/Settings.lua` | shared settings sections (`Settings.build(parts, defaults)`) the unit modules pick from |
| `Units/Parts/Panel.lua`, `Units/Parts/Ring.lua`, `Units/Parts/Bars.lua` | drawn unit frame parts: panel fill and skin border, portrait ring and level badge, health / power bars with divider and texts (`create(parent)`, `part:layout(L, opts)`) |
| `Units/Parts/CastBar.lua` | unit cast bar: icon, panel, client-timed `StatusBar`, spark, name / time (client duration binding), shield and grey overlay from `notInterruptible`, interrupted hold; `create(parent, unit)`, `cast:update(event, ...)` for `CastBar.EVENTS`, `cast:layout(opts)`, `cast:sample(on)` |
| `Units/Parts/Auras.lua` | unit aura rows: two client `AuraContainer`s (`CustomAuraContainerTemplate`), debuffs and buffs under them, each in a clip frame sized to its rows, mine first then others (desaturated, off with Only Mine), styled buttons; own placeholder icons in Edit Mode (also without the template); `available` false without the template; `create(parent, unit, mode)` (mode `"line"` for group frames: one container, debuffs then my buffs only, one line), `auras:layout(opts)`, `auras:sample(on)` |
| `Units/Parts/Role.lua` | group frames: role badge (disc stack in the skin's line shades, panel fill, glyph at 72%) at the ring's lower left and the leader crown above the ring; a secret role or leader flag hides them; `create(parent)`, `role:layout(L, opts)`, `role:setRole(r)`, `role:setLeader(b)`, `role:setUnit(unit)` |
| `Units/Parts/Dispel.lua` | group frames: dispellable-debuff glow, a 9-slice texture reaching `glow` px outside the frame; live one is an `AuraContainer` slot (raid dispel filter) whose button carries the glow texture tinted by `AddDispelTypeTexture`; `available` false without the template; `create(parent, unit)`, `dispel:layout()`, `dispel:sample(colorOrNil)` |
| `Units/Base.lua` | unit frame base: `SecureUnitButtonTemplate` button with the parts, unit events (power through `UNIT_POWER_FREQUENT` only; `UNIT_POWER_UPDATE` fires for the same change), Edit Mode sample, fading (also on OnShow, so a new unit gets its range fade at once), hiding Blizzard frames (`Base.create(spec, o)`, `Base.apply(spec)`, `Base.update(frame)`, `Base.editMode(spec, active)`, `Base.anchorCast(frame, holder)`, `Base.reserveBelow(frame, px)`, `Base.hideBlizzard(names)`) |
| `Units/Define.lua` | `ns.Units.define(o)`: the shared unit module shape (settings from `Units/Settings.lua`, create / apply / onEditMode through `Units/Base.lua`) |
| `Units/Group.lua` | `ns.Units.defineGroup(o)`: the shared group module shape (Party, Boss): a plain holder frame (the Edit Mode frame) with member unit buttons at fixed tokens, their order (existing first, by role; index order in Edit Mode), anchors and holder size out of combat, the holder's visibility driver, the range ticker |
| `Units/Player.lua`, `Units/Target.lua`, `Units/TargetTarget.lua`, `Units/Focus.lua`, `Units/Pet.lua` | one unit module each (`ns.Units.define{...}`) |
| `Units/PlayerCastBar.lua` | `playercast`: the detached player cast bar's holder (child of `player`) |
| `Units/Party.lua` | the party block (`defineGroup`): player + party1-4, line auras, role badge, dispel glow, range fade, Sort by Role / Show Player; hides `PartyFrame`, `CompactPartyFrame` |
| `Units/Boss.lua` | the boss block (`defineGroup`): boss1-5, mirrored, attached cast bars, my debuffs on the left; re-orders on `INSTANCE_ENCOUNTER_ENGAGE_UNIT` (`orderEvents`); hides `BossTargetFrameContainer` |
| `Bars/Segments.lua` | segmented bar widget: one panel in the skin border split into equal slots by skin-line dividers; per slot a background, a partial and a full `StatusBar` and a timer text (`Segments.create(parent)`, `seg:layout(o)`, `setPoints`, `setFragments`, `setPartial`, `setSlot`, `clearPartials`; `Segments.paintDivider(d, groove, lines, colors)`, the skin-line divider painter (colors: the skin's palette) the XP / Reputation bar shares) |
| `Bars/Resource.lua` | `resource`: the class resource bar (`AnotherHUDResourceBar`, a `Segments`) and its detached holder (`AnotherHUDResourceBarHolder`, child of `player`) |
| `Bars/Tracking.lua` | `tracking`: the XP / Reputation bar (`AnotherHUDTrackingBar` on `UIParent`): panel, XP row (bar over the rested band), reputation row, honor row (Show honor), dividers, texts, click to open the reputation / PvP pane; hides Blizzard's status tracking bars |
| `Map/Badge.lua` | `ns.Map.Badge`: a small round minimap button in the level badge look (skin line discs, panel fill, gold icon, optional gold glow); `Badge.create(parent)`, `badge:layout(size, skin)`, `setIcon(file)`, `setGlow(on)` |
| `Map/Corner.lua` | `ns.Map.Corner`: one of Blizzard's minimap buttons taken onto a map corner in the badge look (Blizzard's frame stays the clickable part, its art in a hidden frame, a Badge drawn as its child); `Corner.new(def)`, `corner:take(parent, relTo, x, y, skin)`, `stash()`, `release()`; all state in the corner object |
| `Map/Container.lua` | `ns.Map.Container`: the addon container (a badge on the map's bottom left corner, a skinned panel beside the map with the addons' minimap buttons on rings, 4 per row, alphabetical, a full-screen click catcher); `Container.new(def)`, `place(x, y, skin)`, `hide()`, `scan()`, `releaseAll()`, `layout()`, `open()` / `close()` / `toggle()`; each button collected once per frame and given back with its parent, anchors, size, art and drag scripts |
| `Map/Minimap.lua` | `minimap`: the minimap frame (`AnotherHUDMinimap` on `UIParent`) holding Blizzard's `Minimap` (re-parented, masked by Shape, wheel zoom), the skin panel for Square, the skin ring for Round, the zone name, clock, calendar badge and coordinates, the mail / queue / tracking corners, the addon container, `GetMinimapShape`; hides `MinimapCluster` |
| `Misc/Tooltip.lua` | `tooltip`: the tooltip anchor frame (`AnotherHUDTooltipAnchor` on `UIParent`, draws nothing), the `GameTooltip_SetDefaultAnchor` hook (anchor frame or cursor), the tooltip's scale and the unit-tooltip hook for Unit info (`ns.Tooltip.onUnit`); hides nothing |
| `QoL/Systems.lua` | Quality of life group A engine: parks a catalog entry's frames (and its `also` frames) under our hidden `AnotherHUDQoLHidden` while its Hide is on, outside Edit Mode, and gives back only what it parked; one `SetParent` hooksecurefunc per parked frame re-parks after Blizzard re-parents; entries protected by the catalog or by `IsProtected()` at that moment wait for combat's end; Chat also parks the docked chat windows; frame level given back; a watcher on the first `PLAYER_ENTERING_WORLD` and on `Blizzard_*` `ADDON_LOADED` stays on while either switch is on; it runs `QoL.discover` (which refreshes) only while "Hide in Edit Mode" (`qolsystems`) is on, and `Screen.refreshAll` while "Screen elements" (`qolscreen`) is on (`refresh`, `refreshAll`, `setEditMode`, `isParked`, `hooked`) |
| `QoL/Screen.lua` | Quality of life group B engine: one Edit Mode box (placeholder) per "screen" catalog entry, anchors the Blizzard frame to it (and scales it), hides it on its own, one SetPoint hook puts it back when Blizzard moves it; `onPosition` runs after a position change; protected entries (raid manager) change only out of combat |
| `QoL/Windows.lua` | Quality of life group C engine (`qolwindows`): the watcher (`Blizzard_*` `ADDON_LOADED` while the switch is on), the title bar drag handles, `refreshAll`, `setChecked(id, on)`, `resetAll`, `isDragging(window)`, `handleOf(window)`; box, move and scale are `QoL/Screen.lua`'s |
| `QoL/Gossip.lua` | NPC shortcuts Instant bank (`qolbank`), Instant flight map (`qoltaxi`) and Skip single gossip (`qolsingle`), `group = "npc"`, off by default: on `GOSSIP_SHOW` selects the one banker / flight master option (`QoLNpcRules.pickOption`; not with Shift or a quest at the NPC), else with `qolsingle` the one selectable option (`QoLNpcRules.pickSingle`, once per conversation: `used` is cleared on `GOSSIP_CLOSED`, which the frame listens to as well); one event frame, created on first switch-on, listens only while a switch is on (`refresh`, called by `Core.init` and the switches; `onShow`) |
| `QoL/Merchant.lua` | NPC shortcuts Sell junk (`qoljunk`) and Auto repair (`qolrepair`), `group = "npc"`, off by default: on `MERCHANT_SHOW` repairs first (`QoLNpcRules.repairPayer`: `RepairAllItems(true)` for the guild, else own gold, else the "Not enough gold" line), then sells every `isJunk` bag item (bags 0 to `NUM_TOTAL_EQUIPPED_BAG_SLOTS` / `NUM_BAG_SLOTS`) and says the total (sell price x stack); one event frame as in `QoL/Gossip.lua` (`refresh`, `onShow`) |
| `QoL/Loot.lua` | Fast loot (`qolfastloot`), `group = "loot"`, off by default: on `LOOT_READY` while `QoLLootRules.autoLootOn` says auto-loot is in effect, `LootSlot` for every slot from `GetNumLootItems()` down to 1; client calls read through `rawget`, missing ones do nothing; one event frame as in `QoL/Merchant.lua` (`refresh`, `onReady`) |
| `QoL/Quests.lua` | Quick quests Accept quests (`qolaccept`) and Hand in quests (`qolturnin`), `group = "quests"`, off by default: `GOSSIP_SHOW` (`C_GossipInfo` lists by questID) and `QUEST_GREETING` (older lists by index) select `QoLQuestRules.pick`; `QUEST_DETAIL` -> `AcceptQuest` when `acceptDetail` (not trivial, not shared by a player, not auto-accept), `QUEST_PROGRESS` -> `CompleteQuest` when `canComplete`, `QUEST_COMPLETE` -> `GetQuestReward(reward(...))`; nothing with Shift; client calls through `rawget`, missing ones do nothing; one event frame as in `QoL/Loot.lua` (`refresh`, `onEvent`) |
| `QoL/Mail.lua` | Open all mail (`qolmail`), `group = "mail"`, off by default: on `MAIL_SHOW` creates once and shows the `AnotherHUDOpenAllMail` button (`UIPanelButtonTemplate`, child of `InboxFrame`, bottom left); a click runs `start` / `stop`: read the inbox into letters, take `QoLMailRules.nextTake`, `C_Timer.After(Mail.DELAY = 0.3)`, repeat; ends on done / bags (chat line: inbox gold and items before minus after), a take repeated 10 times with the inbox unchanged is skipped for the run (" – some could not be taken"; each run is its own table, so a stopped run's pending timer does nothing; free slots count bags 0 to `NUM_BAG_SLOTS`, not the reagent bag), Stop, `MAIL_CLOSED` or the switch off (button hidden) |
| `QoL/Requests.lua` | Decline duels (`qolduel`) and Decline guild invites (`qolguild`), `group = "requests"`, off by default: `DUEL_REQUESTED(name)` -> `CancelDuel()`, `GUILD_INVITE_REQUEST(inviter, guildName)` -> `DeclineGuild()` and `StaticPopup_Hide("GUILD_INVITE")`, each only while its own switch is on and `QoLRequestRules.declineRequest` says so (friend: `C_FriendList.GetFriendInfo(name)`; guild member: roster scan only while `IsInGuild()`); one chat line per decline; one event frame as in `QoL/Quests.lua`, each event registered per switch (`refresh`, `onEvent`) |
| `QoL/Thanks.lua` | Thank buffs (`qolthanks`), `group = "requests"`, on by default: one frame registers `UNIT_AURA` for `player` only while on; each aura of `updateInfo.addedAuras` (full updates ignored) is read inside a `pcall` through `Util.plainString`, asked of the rule, and answered with `DoEmote("THANK", name)`; party and raid members (`UnitInParty` / `UnitInRaid`) are never thanked, as group auras come back on every range change; `lastAt[name]` holds the cooldown; calls read through `rawget`, missing ones do nothing |
| `QoL/Summons.lua` | Accept summons (`qolsummon`), `group = "requests"`, off by default: `CONFIRM_SUMMON` starts one `C_Timer.After(5)` that, if the run counter is unchanged (a cancel, another summon or the switch going off bumps it), re-checks the rule and calls `C_SummonInfo.ConfirmSummon()`, hides the `CONFIRM_SUMMON` popup and says so; events registered only while on; calls read through `rawget`, missing ones do nothing |
| `QoL/QoL.lua` | the three `qol = true` switches, each off by default with no `/reload`: `qolsystems` ("Hide in Edit Mode", group A) with one child `qol:<id>` per "systems" catalog entry and a Hide checkbox on Blizzard's own panel (`spec.system`), plus live rows for every discovered Blizzard frame (`QoL.discover`) and AnotherHUD's own frames (`QoL.refreshOwn`); `qolscreen` ("Screen elements", group B) with one child per "screen" entry; `qolwindows` ("Windows", group C) with one child per "windows" entry |
| `QoL/Items.lua` | Auto-type DELETE (`qolautodelete`), `group = "items"`, off by default: one `hooksecurefunc("StaticPopup_Show")` installed on the first switch-on (never removed; `onShow` does nothing while the switch is off) fills the shown popup's edit box (`StaticPopup_Visible(which)` gives the frame name; box as `EditBox` / `editBox` / `<name>EditBox`) with `DELETE_ITEM_CONFIRM_STRING` when `QoLItemRules.isTypedDelete(which)`; never clicks the button; calls read through `rawget`, missing ones do nothing |
| `QoL/Errors.lua` | Quieter error text (`qolerrors`), `group = "errors"`, off by default: while on, `UIErrorsFrame` gives up `UI_ERROR_MESSAGE` (`UnregisterEvent`) to an own frame that passes every line not on the spam list to `UIErrorsFrame:TryDisplayMessage(errorType, message, r, g, b)` in a pcall (keeps the error voice), else to `AddMessage(message, 1, 0.1, 0.1, 1, errorType)`; off gives the event back (`RegisterEvent`); the spam list is built from the game's message globals on switch-on; a missing frame or call does nothing |
| `QoL/Camera.lua` | Camera (`camera`, `kind = "misc"`, `group = "camera"`: no frame, no Edit Mode box): `Camera.refresh()` builds the plan from the two rows (Camera follow, Reduce camera motion) and calls `CVarApply.apply` with `ns.db.cameraSaved` (account-wide, like the CVars): the game's value is saved the first time a row changes it and restored when the row goes back to default, a CVar the game does not know is skipped; `Camera.listen()` (from `Core.init`) registers `PLAYER_ENTERING_WORLD`, where the rows are first applied (the game's synced settings are in by then), then again after every loading screen and from the module's `apply`; a restore the game refuses keeps the saved value for the next try; a value that already equals the wanted one (as text or number) is never saved as the game's |
| `QoL/Screenshot.lua` | Clean screenshots (`qolshot`), `group = "screenshots"`, off by default: while on, `SCREENSHOT_STARTED` hides `UIParent` (when the rule says so; not in combat or with Edit Mode open), `SCREENSHOT_SUCCEEDED` / `SCREENSHOT_FAILED` or a 3 s `C_Timer.After` fallback (run counter: a stale timer does nothing) show it again (in combat the Show goes through `ns.Combat.after`, and `hidByUs` stays set until it ran); one event frame created on the first switch-on, events registered only while on; switching off gives the UI back |
| `QoL/Graphics.lua` | Graphics (`graphics`, `kind = "misc"`, `group = "graphics"`: no frame, no Edit Mode box, `settings` with dropdown controls so `Options.set` validates): `Graphics.refresh()` builds the plan from the five options and calls `CVarApply.apply` with `ns.db.graphicsSaved` inside `ns.Combat.after("graphics:apply", ...)`; `Graphics.listen()` (from `Core.init`) registers `PLAYER_ENTERING_WORLD`, where the rows are first applied and again after every loading screen; also the module's `apply` |
| `UI/Settings.lua` | options helpers and entry points: `skinChoices` / `current(key)` / `setAll(key, value)` (the look options of every frame; `setAll` also refreshes an open options window and the minimap button), `qolGroups` / `groupModules(group)` / `qolWindows` / `bars` / `toggleBar(id, on)`, the profile functions (`pickProfile`, `newProfile`, `removeProfile`, `profileCommand`, `showProfileDialog(which)` with the `ANOTHERHUD_PROFILE_NEW` / `_DELETE` popups), `version()`, `pageOf` (-> `OptionsPages.pageOf`), `open(id)` (routes to `OptionsWindow.open`), `register()` (a canvas page "AnotherHUD" in Blizzard's Settings panel with an "Open AnotherHUD options" button, `Settings.stub`; a missing or failing `RegisterCanvasLayoutCategory` does nothing), `minimapCommand()` and the slash commands: `/ahud` and `/anotherhud` open the window, `/ahud profile ...`, `/ahud minimap`, `/ahud setup` (`setupCommand`), `/abars` its Action bars page (`barsCommand`: `rings`, `fade`, `version`) |
| `UI/OptionsWindow.lua` | the options window `AnotherHUDOptions` (660 x 420, movable, in `UISpecialFrames`, position `db.optionsPosition = { x, y }` from the screen center): nav list, scrolling page (wheel, thin thumb), fold-out section headers (closed at first; `open(moduleId)` opens the section that holds its switch), rows drawn from `OptionsPages` by `MAKE.checkbox / dropdown / button / text` (checkboxes two to a line), the choice popup `openChoices(anchor, choices, current, onPick)` (flat list, click-away catcher, wheel after 12 rows); `open(target)`, `close`, `toggle`, `select(pageId)`, `refresh()` (re-reads every row and repaints; called by `Settings.setAll` and `pickProfile`), `openEditMode()` (not in combat); look from `Theme.optionsLook(skin)` (Blizzard skin -> Blizzard colors, Graphite -> Graphite colors, else Modern), sizes `Theme.options`; adapted from AnotherLedger's `UI/OptionsPanel.lua`; test hooks `widget(rowId)`, `page(id)`, `popup()`, `reset()` |
| `UI/SetupWizard.lua` | the first-run setup window `AnotherHUDSetup` (560 x 380, `Theme.setup`, in `UISpecialFrames`): bodies per step built once from `OptionsWindow.kit` (flat frames, texts, buttons, `paint`, `panel`), so it repaints with the skin; skin cards (`Theme.skinSwatches`) call `Settings.setAll("skin", ...)`, part rows switch every module of the part through `Checklist.toggle` (action bars through `Settings.toggleBar`), helper rows one module; a row re-reads its state on every step; modules that are not defined are left out; `open(step?)`, `next`, `back`, `skip`, `finish`, `close`, `maybeOpen()` (`Combat.after("setup")`), Esc / any hide counts as Skip; the last step names /reload after a part that needed one was switched off; test hooks `step`, `frame`, `card`, `box`, `reloadNote`, `editButton`, `reset` |
| `UI/MinimapButton.lua` | the minimap button `AnotherHUDMinimapButton` (31 px, parent `Minimap`, icon A drawn from `Media/Units/Disc` and `WHITE8X8` pieces, tinted by `Theme.optionsLook`): pure `offset(angle, radius)` and `angleOf(dx, dy)`; left click `OptionsWindow.toggle`, right click the choice popup (Open options, Edit Mode, Run setup again, Hide this button), drag via `OnUpdate`; `refresh()` builds / places / shows by `db.minimapButton` (default true), `setShown(on)`, `repaint()` after a skin change; angle in `db.minimapAngle` (default 225); `MinimapRules.isAddonButton` takes the name `AnotherHUDMinimapButton` (every other `AnotherHUD...` frame stays out), so the container collects it like any addon button: `place` leaves the spot alone while its parent is not the minimap, and `fit` (on `OnSizeChanged`) scales every piece to the container's button size (26 px) |
| `UI/RingButtons.lua` | the optional on-screen ring buttons (`AnotherHUDRingButton<uid>`, plain buttons), placed in Edit Mode through `Glue.addFrame` |
| `UI/RingSetup.lua` | the radial menu's setup window (`AnotherHUDRingSetup`): rings, name, key capture, slots, copy from another character; popups `ANOTHERHUD_RINGS_DELETE` / `_COPY` / `_KEY` |
| `UI/RingPicker.lua` | the setup window's picker (`AnotherHUDRingPicker`): mounts, toys, items, spells |
| `Media/Skins/Rounded.tga` | the Modern skin's backdrop edge strip (1 px line, 4 px round corners), copied from AnotherLedger |
| `Media/Skins/RoundedMask.tga` | the Modern icon mask (`Theme.textures.iconMaskRounded`): a 45 px button with 3 px round corners, under the edge; `tools/render_masks.py` |
| `Media/Fonts/Inter-*.ttf`, `Inter-LICENSE.txt` | Inter (Regular used, SemiBold shipped), the Modern skin's font, copied from AnotherLedger with its license (SIL OFL) |
| `Media/Units/*.tga` | unit frame art (Disc, BarSmooth, BarGloss, Spark, Shield, RoleTank, RoleHealer, RoleDamage, Crown, Glow, Calendar, Mail, Queue, Tracking, Container); generated, see below |
| `Media/Glow/Halo.tga` | the action buttons' proc glow (`Theme.textures.halo`), from AnotherBars; `tools/render_glow.py` |
| `Media/Rings/*.tga` | radial menu band, line and aim wedges 1-12 (`Theme.textures.ringBand` / `ringLine`, `Theme.ringWedge(n)`), from AnotherBars; `tools/render_rings.py` |
| `Boot.lua` | last: `Core.init` on `ADDON_LOADED` |

`tools/render_units.py` (repo root, not packaged) draws the `Media/Units`
textures: `python tools/render_units.py` (plain Python 3, no libraries)
rewrites the TGA files; commit them. The bar gradients are grey and
normalized to their brightest stop; `Theme.barColor` multiplies the bar color
by `Theme.barTextures[name].tint` to compensate. `tools/render_glow.py` and
`tools/render_rings.py` (from AnotherBars) draw `Media/Glow` and
`Media/Rings` the same way.

## Extending: modules

```lua
ns.Modules.define{
  id = "player", label = "Player", kind = "unit",
  defaults = { width = 200, height = 60, portraitScale = 100, powerHeight = 15 },
  settings = {               -- sections, drawn by Edit Mode panel and Settings window
    { section = "Size", controls = {
      { key = "width",  type = "slider", label = "Width", min = 80, max = 400, step = 1 },
      ...
    }},
  },
  blizzard = { "PlayerFrame" },   -- hidden while the module is on
  create = function(mod) ... end, -- once, out of combat
  apply  = function(mod, key, value) ... end, -- redraw from settings (queued in combat)
  parent = "player",              -- optional: a child module (see below)
  onEditMode = function(mod, active) ... end, -- optional: Edit Mode opened / closed
}
```

Labels and section names are English keys, not `L[...]`: they are
translated where they are drawn (`EditMode/Panel.lua`,
`EditMode/Checklist.lua`, `EditMode/Glue.lua`). Add the German text to
`Locales/deDE.lua`.

`apply(spec, key, value)`: `key` / `value` say what changed and are
informational only; `apply` must redraw the whole module from its settings,
because the combat queue keeps only the last call per module (earlier
changes made in combat arrive folded into that one call).

`parent`: a child module (e.g. the detached Player cast bar's holder).
`Modules.isEnabled(child)` is false while the parent is off (an unknown
parent id counts as enabled); the Edit Mode checklist does not list
children. `onEditMode(spec, active)`: `EditMode/Glue.lua` calls it for every
registered module when LibEditMode fires `"enter"` (true) / `"exit"` (false)
and once right after a module registers while Edit Mode is open; errors are
reported through the error handler so one module cannot stop the others.
`Glue.inEditMode()` gives the tracked state (false without the library).

A new replaced frame is a new file with one `Modules.define` and a `.toc`
line; nothing else names it.

## How things work

**Edit Mode.** `Boot.lua` calls `Core.init` on the addon's `ADDON_LOADED`:
`DB.init` on the saved variables, then `EditMode/Glue.registerAll`. For every
enabled module it creates the frame if needed (`spec.create`, queued with
`Combat.after("create:" .. id)`), then hands it to LibEditMode: `AddFrame`
with our move callback and `spec.defaultPosition`, `AddFrameSettings` with
the rows `EditMode/Panel.build` makes from `spec.settings` (one Expander row
per section: a closed section's rows hide through their `hidden` function and
the dialog re-lays itself out; the fold state is `db.panelOpen[id][section]`,
account-wide, the first section open until set, and a library reset leaves it
alone; a Divider row when the library has no Expander type, a disabled line
when it has neither; every setter goes through `Options.set`), and one Settings button (the library's
dialog brings its own Reset Settings, which calls every row's setter with
its default, and Reset Position, which calls our move callback with the
default position). Positions live in
`db.positions[layoutName][id] = { point, x, y }`; the library's `layout`
callback places every frame for the new layout, or at its default position
when that layout has none saved; on `rename` the layout's positions (and
`db.lastLayout`) move to the new name, on `delete` they are dropped. The
move callback snaps our own frames (`EditMode/Snap.lua`,
`Theme.sizes.snapDistance` px, to the screen edges and centre lines and to
the other AnotherHUD frames; no grid snap yet, see `docs/BACKLOG.md`) and
saves; the default position (the library's own Reset Position) and an
arrow-key nudge (at most 10 px on one axis, none on the other, against the
saved position) are saved unsnapped, so a nudge can leave a snap line.
For a spec with `onPosition` (the QoL screen elements) Reset Position
deletes the saved spot for that layout instead of saving the default, so
`Glue.isMoved(spec)` means "the active layout has a saved spot for
`spec.id`" and a default that shifts between sessions never counts as moved.
Every reposition goes through `Combat.after("pos:" .. id)` and
anchors to the frame's parent (as the library does).
Without LibEditMode the frames go to their positions in the last layout
seen (`db.lastLayout`) or their defaults, and nothing else happens.

With LibEditMode, `Core.init` then attaches the checklist toggles (no taint,
checked in the client). `EditMode/Checklist.lua` hooks
`EditModeManagerFrame` with `HookScript("OnShow")` and `HookScript("OnHide")`
(no writes into Blizzard tables or frames); on the first show it builds a
small box on `UIParent` (strata DIALOG), anchored to the right of the window, with one checkbox per
module (`Checklist.entries()`: define order, `Modules.isEnabled`); the box
shows (re-reading the checks) and hides with the window. A click runs
`Checklist.toggle`: `Modules.setEnabled`, then the module's `apply` (which
must honor `Modules.isEnabled`; a module without `apply` is shown / hidden
with `Combat.after("show:" .. id)`) or, for a module that was off at login,
`Glue.registerAll` creates it and prints "Reopen Edit Mode to move it" (the
library makes it selectable from the next open); a module that hides
Blizzard frames prints a `/reload` hint.
Settings on Blizzard's own Edit Mode panels go through `spec.system` and
`EditMode/System.lua` (`AddSystemSettings`, works in the client): the action
bars on Blizzard's ActionBar panels, the micro menu and bag bar on the
MicroMenu and Bags panels, and the QoL Hide rows.
Old saved data may still hold `profile.spike`; nothing reads it.

Modules on Blizzard's panels (bars merge): a spec with `system = { name, ... }`
is owned by Blizzard's Edit Mode panel. `Glue.registerAll` skips it (no
`AddFrame`, no own position), `Modules.canHide` is false for it and for every
`group = "actionbars"` module (no QoL Hide, also not on the totem bar),
and `Core.init`, after `System.attachAll()`, creates every enabled one that has
a `create` through `Combat.after("create:<id>")`, then starts
`ns.Skin.Procs` (when present) through `Combat.after("procs")`. A spec with
`group = "actionbars"` is left out of `Checklist.entries()` (the Action bars
page switches those). Saved state gains `db.rings[charName] = { list = { ring,
... } }` (Core/RingStore.lua); a non-table `rings` is replaced by `{}`.

**Action bar modules** (`ActionBars/`, from AnotherBars v0.1.0): every spec
has `group = "actionbars"`; `kind = "bar"` for Action Bars 1-8, Stance, Pet
Bar and the totem bar (the on / off boxes of the Action bars page),
`kind = "misc"` for `rings`, `micromenu`, `bagbar`. None has a `skin`
default (the options page's Skin scans those): the bars read the General
skin and fonts through `Core/Look.lua`. Bar 1-8, Stance and Pet Bar sit on
Blizzard's panels, `system = { name = "ActionBar", index = <key>, indexEnum
= "EditModeActionBarSystemIndices" }`; the micro menu and bag bar have
`system = { name = "MicroMenu" }` / `{ name = "Bags" }`. The totem bar is
our own Edit Mode frame (Glue); `rings` has no frame (Glue runs its
`create`). The bars turn off with a /reload: their `apply` restyles only.
**How the bars follow the page.** `Core/Look.lua` caches the skin id and the
font options (read on first use and by `Look.refresh()`), so a unit frame's
own Skin setting never restyles half the bars. `UI.Settings.setAll(key,
value)` calls `ns.ActionBars.Style.changed(key)` after storing the value and
re-applying the modules. For `skin` it compares the skin the bars are drawn
in (`Look.skin()`, taken before the refresh) with the page's
(`Look.wantedId()` after it): into or out of a native skin (Blizzard) the
bars stay as drawn (`Look.pin(drawn.id)`), the line "Type /reload to apply"
is said and `changed` returns true; otherwise the pin is cleared and
everything is restyled (`Combat.after("bars:restyle")`: button, autocast,
totem slot, ring button and ring setup relayouts, then
`BarModules.Common.layoutAll()` for the padding-0 step). The three font keys
refresh only the font options (`Look.refreshFonts()`: the cached skin stays,
since the page's skin value may be a unit frame's own) and restyle;
`Core.watchFonts` calls `changed("fontFace")` too when the font list grows at
PLAYER_LOGIN. `Look.setFont` remembers a font string's own shadow (weak
table) the first time it sets the Text shadow and gives it back when Text
shadow is off. In the Blizzard skin the bar texts keep Blizzard's own fonts.

Names changed in the move (AnotherBars -> AnotherHUD):

| AnotherBars | AnotherHUD |
| --- | --- |
| `Bars/<X>.lua` | `ActionBars/<X>.lua` |
| `Core/Bars.lua`, `ns.Bars` | `Core/BarList.lua`, `ns.BarList` |
| module id `pet` (Pet Bar) | `petbar` (`pet` is the Pet unit frame) |
| `system = { index = <key> }` | `system = { name = "ActionBar", index = <key>, indexEnum = "EditModeActionBarSystemIndices" }` |
| global names `AnotherBars<Name>` (RingLauncher, TotemBar, Cooldown, RingSlot, TotemSlot, RingButton, RingPicker, RingSetup) | `AnotherHUD<Name>` |
| popups `ANOTHERBARS_RINGS_*` | `ANOTHERHUD_RINGS_*` |
| `Theme.textures.glow` | `Theme.textures.halo` |
| L key `AnotherBars: Rings` | `AnotherHUD: Rings` |

**Unit frames.** A unit module's `create` calls `Units/Base.create(spec, o)`
(`o = { unit, name, mirror, castBar, auras, badge }`): a
`SecureUnitButtonTemplate` button on `UIParent` (`unit`, `*type1 = "target"`,
`*type2 = "togglemenu"`, `RegisterForClicks("AnyUp")`, queued with
`Combat.after`) holding the parts as children (Panel, Ring, Bars, and
`frame.cast` / `frame.auras` when asked for, else `false`). Every field Base
keeps on the frame is set at create (`false` for "none"). Events: the unit
events with `RegisterUnitEvent`, the cast events (to `cast:update`), the
unit's change event (`PLAYER_TARGET_CHANGED`, `PLAYER_FOCUS_CHANGED`,
`UNIT_TARGET` of `target`, `UNIT_PET` of `player`), `PLAYER_ENTERING_WORLD`,
and `PLAYER_REGEN_DISABLED` / `_ENABLED` for fading. `targettarget` gets no
unit events: it refreshes every 0.2 s from `OnUpdate` while shown (values
only while `UnitGUID` stays the same; a new or secret GUID and
`UNIT_TARGET` / `PLAYER_TARGET_CHANGED` update everything). Every unit
frame also runs a full `Base.update` from `HookScript("OnShow")`. Health /
power events update only values and texts; the others (and the change
events) also colors, portrait and level. A death, rez or disconnect arrives
with `UNIT_HEALTH`: `Base.update` keeps the plain flags of the last update
(`frame.deadState` / `frame.offlineState`) and repaints the bar colors when
one changed, also on a values-only update. `Base.update` passes every client
value through untouched (`UnitHealthPercent` / `UnitPowerPercent` with
`CurveConstants.ScaleTo100` for the percent texts; without that API the
text mode falls back, "Percent" to "None" and "Value + Percent" to
"Value"); only the dead /
connected flags, the power token, reaction and classification are read, and
only when plain. Without the portrait the level and role glyph go in front of
the name (`UnitText.levelPrefix`, `UnitText.roleGlyph` into
`Bars:setPrefix`): the name font string draws prefix and name in one
`SetFormattedText`, so a secret name and level are never joined in Lua; with
Show name off it shows the prefix alone. The level and classification of the
last full update stay on the frame (`levelArg`, `classArg`, passed through
untouched) for the redraw on a role event. `Base.apply(spec)` reads the options and, in one
`Combat.after("unit:" .. id)`, sizes the frame, lays out the parts
(`UnitLayout.frame`: the bars start at the skin's edge width, flush against
the border like the cast, resource and XP bars; Show portrait off passes `portrait = false`: no
`L.ring` / `L.badge` / `L.role`, bars from edge to edge, `L.inlineLevel` /
`L.roleGlyph` and the crown on the top edge; Show level / Show role icon /
Show leader crown drop `badge` / `role` / `crown`), places the cast bar `L.below` px under the frame
(left-aligned, mirrored right-aligned; `Base.anchorCast(frame, holder)` moves
it onto a detached holder) and the auras under it (`auraBelowCast` between)
or `L.below` under the frame, and sets the state driver
(`UnitState.visibility`). The opacity (`UnitState.alpha`) is set right away:
`SetAlpha` is not protected. In Edit Mode (`Base.editMode`, a module's
`onEditMode`) the driver goes, the frame shows a plain sample (health 72%,
power 55%, the unit's label or the player's name, the cast bar and aura
samples) at full opacity; on close the driver comes back and `Base.update`
runs (and a running cast is picked up). A module turned off
(`Modules.isEnabled` false) makes `Base.apply` and `Base.editMode` only
drop the sample, unregister the driver and hide the frame (queued under
`unit:<id>` and `unit:<id>:edit`); turned on again while Edit Mode is
open, `Base.apply` starts the sample. A frame turned off (module off or its
group slot off) also drops all its events at once (`quiet`,
`UnregisterAllEvents`; not protected, so in combat too); turned on, `listen`
registers the same ones again from `frame.eventOpts` and reads the combat
state it missed. A group holder (`Units/Group.lua`) drops and regains its
roster / encounter events with its module the same way. The detached cast bar holder is off
while the Player is off. Detached, the cast bar and resource bar holders
follow the Player frame's visibility (`Base.followPlayer`: the Player's
`UnitState.visibility("player", showInVehicle)` as their state driver while
Edit Mode is closed; in Edit Mode shown without a driver; attached or off,
hidden without one). `Base.hideBlizzard(names)` hides
each Blizzard frame once it exists, out of combat: `UnregisterAllEvents` on
it and its child bars (`healthbar`, `manabar`, `spellbar`, `totFrame`,
`powerBarAlt`), reparent to one hidden frame of ours (made on first use),
a `hooksecurefunc(frame, "Show", ...)` that hides it again (a protected
frame in combat: queued), and a `SetParent` hook that parks it again
(queued in combat). A name whose frame is missing is tried again by the
next call.

**Unit modules.** Each unit file is one `ns.Units.define{...}`
(`Units/Define.lua`): id, label, unit, global frame name, `mirror`,
`castBar`, `auras`, `badge`, `parts` (the `Units.Settings.build` sections and
flags), `defaults` (overrides), `blizzard`, `defaultPosition`, optional
`apply`. It calls `ns.Modules.define{ kind = "unit" }` with `create` =
`Base.create` + apply + `Base.hideBlizzard`, `apply` = `Base.apply`,
`onEditMode` = `Base.editMode`.

| id | frame | unit | sections | overrides | hides |
| --- | --- | --- | --- | --- | --- |
| `player` | `AnotherHUDPlayerFrame` | player, badge 18 | Size (portrait, power), Text, Look, Behaviour, Cast Bar (detach), Resource Bar, Auras, Fading | none | `PlayerFrame`, `PlayerCastingBarFrame` |
| `playercast` | `AnotherHUDPlayerCastBarHolder` | (holder, child of `player`) | none | none | none |
| `resource` (kind `bar`) | `AnotherHUDResourceBarHolder` | (holder, child of `player`; `Bars/Resource.lua`) | none | none | none |
| `target` | `AnotherHUDTargetFrame` | target, mirrored, badge 18 | as Player, Cast Bar without detach | health Percent, power None | `TargetFrame` |
| `targettarget` | `AnotherHUDTargetTargetFrame` | targettarget, mirrored | Size (portrait), Text, Look, Fading | 120 x 26, 10 pt, health None | none (inside `TargetFrame`) |
| `focus` | `AnotherHUDFocusFrame` | focus, badge 14 | as Target | 160 x 40, power 8, 10 pt, health Percent, power None | `FocusFrame` |
| `pet` | `AnotherHUDPetFrame` | pet | Size (portrait, power), Text, Look, Auras, Fading | 120 x 34, power 6, 10 pt, health Percent, power None | `PetFrame` |
| `tracking` (kind `bar`) | `AnotherHUDTrackingBar` | (plain frame; `Bars/Tracking.lua`, loaded after `Units/Boss.lua`) | Size, Text, Look, Behaviour, Fading (own controls) | none | `StatusTrackingBarManager` (its two bar containers stay its children: Blizzard calls their `GetParent():CheckForLayoutChange()` when Edit Mode closes) |
| `minimap` (kind `misc`) | `AnotherHUDMinimap` | (plain frame; `Map/Minimap.lua`, loaded after `Bars/Tracking.lua`) | Size, Look (Skin, Shape), Elements (Zone name, Clock, Calendar, Coordinates, Mail, Group finder, Tracking, Addon buttons), Behaviour (Mouse wheel zoom) | 180 x 180, Square, all elements on but Coordinates, wheel zoom on | `MinimapCluster` |
| `tooltip` (kind `misc`) | `AnotherHUDTooltipAnchor` | (plain frame, 200 x 80; `Misc/Tooltip.lua`, loaded after `Map/Minimap.lua`) | Position (Pin to cursor, Cursor offset X / Y), Size (Scale), Unit info (Class colors, Show target, Show guild rank, Show item / spell IDs) | pin off, offsets 16 / 4, scale 100, all but Show item / spell IDs on | none |

`targettarget` has no `blizzard` list (nil, not `{}`), so turning it off
needs no `/reload`. The detached cast bar: `playercast` is a plain frame on
`UIParent`, sized to the Player's Cast bar width / height, placed by Edit
Mode like any module. With Show cast bar and Detach cast bar on,
`Base.anchorCast(playerFrame, holder)` parents the bar to it and the holder
is shown (empty outside Edit Mode, the bar is its only content); otherwise
the holder is hidden (Edit Mode can't select it) and the bar hangs under
the Player frame. The Player's `apply` re-runs `playercast`'s apply (or,
before the holder exists, anchors the bar under the frame); the holder's
own create applies the Player's state once it exists. Size and visibility
go through `Combat.after("unit:playercast")`, the move through
`Base.anchorCast`, so both change together after combat.

**Resource bar.** `Bars/Resource.lua` defines `resource` (kind `bar`,
child of `player`, no settings of its own: the Player's Resource Bar
section). Its Edit Mode frame is the holder `AnotherHUDResourceBarHolder`,
built like the cast bar holder; the bar `AnotherHUDResourceBar` is a plain
frame holding a `Bars/Segments` widget (`spec.bar`, `spec.seg`). The
resource (`spec.def`) is `Resource.forPlayer(class, GetSpecialization())`,
recomputed on `PLAYER_ENTERING_WORLD` and `PLAYER_SPECIALIZATION_CHANGED`.
It is on with the module enabled, Show resource bar and a resource for the
class / spec. Apply, in one `Combat.after("bar:resource")`: attached, the
bar is parented to the Player frame at `Resource.attached(frame.L)`
(right of the ring, as wide as the bars; the whole frame width without a
portrait; `gap` px under the frame) and the
holder hidden; detached, the holder is sized and shown and the bar fills
it; off, both hide. The segments are laid out there too (the Player's skin
and bar texture, the resource color, `Resource.count` of `UnitPowerMax`).
Then `Base.reserveBelow(playerFrame, Resource.reserve(h))` (0 when
detached or off) makes the Player's cast bar and auras keep that space,
queued under `unit:player:cast`. The Player's `apply` runs `Base.apply`,
then the resource apply, then the cast holder's, so the reserved space is
set before the cast bar is placed. The bar's own `Show` / `Hide` runs at
once, also in combat (Druid Cat Form: `Resource.active` on the power token
from `UnitPowerType`, on `UNIT_DISPLAYPOWER` / `UPDATE_SHAPESHIFT_FORM`);
the reserved space does not follow it. Values: whole points and soul shard
fragments go to the widget untouched (they may be secret); rune
cooldowns, partial essence, the regeneration rate and
`UnitPowerDisplayMod` are read only when plain (a secret rune start /
duration / ready becomes nil and the rune shows empty, an unreadable
essence clears the partial). While a rune recharges or essence
regenerates, an `OnUpdate` on the bar refreshes every
`Theme.sizes.resource.tick` s and removes itself when nothing recharges.
`UNIT_MAXPOWER` re-runs apply when the segment count changes. In Edit Mode
the bar shows three points (and, for runes / essence, the fourth segment
at 55% with "2"), also while the resource is inactive.

**Minimap.** `Map/Minimap.lua` defines `minimap` (kind `misc`, listed in
the checklist). The frame `AnotherHUDMinimap` (strata LOW) is a plain frame
on `UIParent`, `size x size`, holding the skin panel (shown for Square) and the skin ring
(`ns.Units.Parts.Ring` at the frame's level, portrait hidden, shown for
Round). Blizzard's `Minimap` is re-parented into it,
anchored `TOPLEFT` at the skin's edge width and sized `size - 2 * edge`,
always through `Combat.after("minimap:map")`; its first parent, anchors and
size are kept in `spec.original`. `hooksecurefunc` on `Minimap:SetParent` /
`SetPoint` re-queue the move when Blizzard (or another addon) moves it
(`spec.placing` guards our own calls); `PLAYER_ENTERING_WORLD` and Edit
Mode open / close re-queue it too. The mask (`MinimapRules.mask`, under
`"minimap:mask"`) is `Interface\Buttons\WHITE8x8` for Square and
our disc texture (`Theme.textures.disc`, the one the skin ring is drawn with) for Round, so the map circle meets the ring (Blizzard's round mask atlas `ui-hud-minimap-frame-generic-mask` gave a smaller, off-centre circle; it is only put back as `MinimapRules.BLIZZARD_MASK` when the module turns off); a hook on `Minimap:SetMaskTexture` puts
ours back when Blizzard sets its own (Forever's
`MinimapCluster:UpdateMinimapConfig` does, after login and on closing Edit
Mode). The client also resets it at login without that hook firing, so
`PLAYER_ENTERING_WORLD` (and a frame later, `C_Timer.After(0)`) and Edit
Mode open / close put ours back too. Blizzard's art and
buttons that travel with the map (children of `Minimap` and
`MinimapBackdrop`): the ring `MinimapCompassTexture` /
`MinimapCompassTextureUnderlay` and `Minimap.ZoomIn` / `ZoomOut` /
`ZoomHitArea` go to alpha 0 without mouse (Blizzard's own wheel handler
clicks the zoom buttons), `ExpansionLandingPageMinimapButton` and
`MinimapBackdrop.ExternalEventURLButton` are hidden with `Show` /
`SetShown` hooks. The wheel (`OnMouseWheel` on `Minimap`)
steps `SetZoom` through `MinimapRules.zoom`. `MinimapCluster` is hidden with
`Base.hideBlizzard` after the map moved out (queued in that order in
combat). `GetMinimapShape` is defined at `PLAYER_LOGIN` (or at create when
already logged in) only when it is nil; it answers `"SQUARE"` / `"ROUND"`
from the Shape setting on every call, `"ROUND"` while the module is off.

The elements live on `spec.elements`, a frame over the map (frame level
+ 10): `spec.zone` (anchored `BOTTOM` to the frame's `TOP`), `spec.clock`
and `spec.calendar` (a `Map/Badge.lua` badge) below the map, `spec.coords`
under them; offsets and font sizes are `Theme.sizes.minimap` and do not
scale with Map size. `spec.zoneButton` / `spec.clockButton` cover their
texts; clicks open `ToggleWorldMap`, `TimeManager_Toggle` (after loading
`Blizzard_TimeManager`) and `ToggleCalendar`, out of combat only. The zone
updates on the `ZONE_CHANGED*` events, the badge glow on
`CALENDAR_UPDATE_PENDING_INVITES`. Clock and coordinates share one
`OnUpdate` on `spec.elements` (clock every `clockTick` s, coordinates
every `coordTick` s), set only while the module is on and one of the two
shows. The client values pass `Util.plainString` / plain-number checks
before `MinimapRules.clockText` / `coordText` / `zoneColor` see them.

The corners (`spec.corners.mail` / `queue` / `tracking`, one `Map/Corner.lua`
each) take Blizzard's own buttons: `MinimapCluster.IndicatorFrame.MailFrame`,
`QueueStatusButton` (its own Edit Mode system on Forever; pinned to our
corner by the player's choice, 2026-11-29) and `MinimapCluster.Tracking`
(shown by us while taken). `placeCorners` (under `"minimap:corners"`)
puts each on `spec.elements`, centred at `MinimapRules.corner(slot,
shape, size)` from the frame's TOPLEFT (Square: 16 px in; Round:
`size * roundCorner`, on the rim), 20 px; Blizzard's art regions go into
`Corner.hidden` and a Badge is drawn as a child of Blizzard's frame, so it
shows and hides with it (mail with mail, the eye while queued). Hooks on
each frame's `SetParent` / `SetPoint` re-queue `placeCorners` (the eye's
`UpdateDefaultAnchor` and the cluster's re-layouts move them). An option
off: mail and tracking into `Corner.hidden`, the eye back to Blizzard
(`release`). Module off: all three back.

The addon container (`spec.container`, `Map/Container.lua`) sits in the
bottom-left slot (`"container"`). `placeContainer` (under
`"minimap:container"`) places its badge and scans, or with Addon buttons
off (or the module off) gives every button back (`releaseAll`). Sources
(`containerSources`): children of `Minimap` and `MinimapBackdrop`,
`UIParent` children whose first anchor is `Minimap`, and LibDBIcon's
`objects`; `MinimapRules.isAddonButton` (a Button or CheckButton with a
name, not `Minimap...`, not `AnotherHUD...`, not in `BLIZZARD_BUTTONS`,
and either named `LibDBIcon10_...` or wearing the minimap button art,
`isButtonArt`) picks the ones taken; map pins (Questie, route addons:
named buttons without that art, moved every frame while walking) are left
alone, as taking them fought their addon each frame; anything else stays where its addon put it. Scans:
`PLAYER_ENTERING_WORLD`, `containerRescan` seconds later, LibDBIcon's
`LibDBIcon_IconCreated` (registered once at `PLAYER_ENTERING_WORLD`) and
every open out of combat. A taken button keeps its icon; its minimap
border / background (`isButtonArt`, LibDBIcon's `border` / `background`)
goes into `Container.hidden`, its drag scripts are cleared, it is 26 px on
a ring Badge in `MinimapRules.grid` (alphabetical, hidden ones skipped) and
kept at alpha 1 (LibDBIcon's `fadeOut` animation is stopped). Its strata and
level go to `DIALOG` above the panel even when the addon pinned them
(LibDBIcon's fixed MEDIUM / 8), and are pinned back the same way; release
restores them. Protected buttons are never taken (they would make the panel
protected in combat). The panel is clamped to the screen; the side check
uses the map's left edge in UIParent units. Hooks on its `SetPoint` / `SetParent` / `Show` / `Hide`
re-queue the layout (`"minimap:containerLayout"`). The panel and a
full-screen click catcher are `DIALOG` strata frames on `UIParent`; the
panel opens left of the map, right when `MinimapRules.panelSide` says the
screen edge is too close. `AddonCompartmentFrame` is kept hidden.
Turned off live, the map goes back to `spec.original` with the round mask;
the cluster stays hidden until /reload (as the checklist says). Off at
login, nothing is built and nothing of Blizzard's is touched.

**XP / Reputation bar.** `Bars/Tracking.lua` defines `tracking` (kind
`bar`, no parent, listed in the checklist). Own bars, not Blizzard's
re-skinned: the frame `AnotherHUDTrackingBar` is a plain frame on
`UIParent` (the Edit Mode frame) holding the skin's panel
(`Units/Parts/Panel`), up to three rows (`spec.xp`, `spec.rep`, `spec.honor`:
`bg` texture, `bar` StatusBar, `text`; XP also a `rested` StatusBar under
its fill) and a divider in the skin's Lines pick under every row but the last (`spec.divider` / `spec.groove`, `spec.divider2` / `spec.groove2`). Apply sizes the frame to
`width x (rows * height + (rows - 1) * gap + 2 * edge)`, lays the rows out
(XP, reputation, honor) and shows the frame only with a row; nothing in it is secure,
so it runs at once, also in combat. Values: `Tracking.xp` of `UnitXP`,
`UnitXPMax`, `GetXPExhaustion`, `UnitLevel`, `IsPlayerAtEffectiveMaxLevel`,
`IsXPUserDisabled` (no XP row without `UnitXP` / `UnitXPMax`) and
`Tracking.reputation` of `C_Reputation.GetWatchedFactionData()` or, without
it, `GetWatchedFactionInfo()`, and with Show honor (`showHonor`, off by default) `Tracking.honor` of `UnitHonor`, `UnitHonorMax`, `UnitHonorLevel` (no honor row without `UnitHonor` / `UnitHonorMax`; events `HONOR_XP_UPDATE`, `HONOR_LEVEL_UPDATE`). Secret values: XP and reputation numbers
only go into `SetMinMaxValues` / `SetValue`; the rules read them only when
plain, so a secret XP leaves the text `""` and the rested band hidden. A
change in which rows show (level cap, a faction watched, Show XP / Show
reputation) re-runs apply; otherwise events only set the values. Texts:
`Hover` shows them while the mouse is over the frame (`OnEnter` /
`OnLeave`) or in Edit Mode, `Always` / `Never`. Fading through
`UnitState.alpha` with `PLAYER_REGEN_DISABLED` / `_ENABLED`. Edit Mode
shows a sample of both rows (XP 600 / 1,000 with rested to 800, Sample
Faction halfway through Friendly, honor level 12 at 1,240 / 4,000 with Show honor) and the frame. Click: `OnMouseUp` with the left button, out of combat and outside Edit Mode, finds the row with `Tracking.rowAt` from `GetCursorPosition()` / `GetEffectiveScale()` against `GetTop()` and the last layout's rows (`spec.rowKeys`, `spec.rowEdge`); the reputation row calls `ToggleCharacter("ReputationFrame")`, the honor row `TogglePVPUI()`, each only when it exists.

**Group modules (Party, Boss).** `ns.Units.defineGroup{...}` (`Units/Group.lua`) builds
one module of several unit frames. The module's frame is a plain holder
frame on `UIParent` (`o.name`): it is the Edit Mode frame, and the member
frames are children anchored to it, so LibEditMode moves, snaps and saves
the block as one. `spec.members[i]` are `Base.create` frames with
`member = true`, `key = id .. ":" .. i` and one unit token each (`party`:
player, party1-4; `boss`: boss1-5). Members take part in `Base.apply` like
any unit frame but are not modules of their own; their combat keys are
`unit:<id>:<i>` (size, layout, driver), `unit:<id>:<i>:edit`,
`unit:<id>:<i>:cast` (cast bar placement) and `unit:<id>:<i>:init` (secure
attributes at create). The group's own keys are `group:<id>` (the holder's
visibility driver: `o.visibility()`, `GroupLayout.partyVisibility` hides
it with `[group:raid]`; unregistered and shown in Edit Mode, hidden when
the module is off) and `group:<id>:order` (`place`: which slots exist, the
order from `GroupLayout.order`, anchors from `GroupLayout.offsets`, the
holder size). `place` runs on `GROUP_ROSTER_UPDATE`, `PLAYER_ENTERING_WORLD`,
`PLAYER_ROLES_ASSIGNED` (with `roles`) and every event in `o.orderEvents`
(Boss passes `INSTANCE_ENCOUNTER_ENGAGE_UNIT`, since bosses fire neither
roster event). `GroupLayout.bossVisibility` shows the Boss holder only while
a `boss1`-`boss5` unit exists, so the empty block is no invisible snap
target. Only groups with `o.roster` (Party) give their members
`GROUP_ROSTER_UPDATE` for a full update. Blizzard builds `CompactPartyFrame`
late (raid-style party frames turned on), so the holder calls
`Base.hideBlizzard(o.blizzard)` again on `GROUP_ROSTER_UPDATE` and
`PLAYER_ENTERING_WORLD` (hidden frames are skipped) and hooks every function
in `o.blizzardHooks` (Party: `CompactPartyFrame_Generate`) to do the same.
`o.auraSide` places the aura line beside each member in Vertical
orientation; in Horizontal the group's apply sets each member's
`frame.auraSide` to `false` before `Base.applyFrame`, so the auras sit
`L.below` under each frame (the block height stays the frame height).
`UnitExists` and `UnitGroupRolesAssigned` answers are only read when plain
(`GroupLayout` skips secrets). Range has no event: with `o.range` the holder
`OnUpdate` calls `Base.fade` on every shown member each
`Theme.sizes.unit.rangeTick` seconds.

*Fixed frames instead of `SecureGroupHeaderTemplate`.* The member frames are
created once at login at fixed unit tokens and positioned by us, instead of
a secure group header that creates and sorts its children itself. That keeps
every frame's parts (cast bar, auras, role badge) ours and the same code as
the single unit frames, and makes Edit Mode samples trivial. The cost:
anchors are protected, so nothing can be re-ordered in combat. Someone who
joins mid-fight shows in the next slot (their token) wherever that slot
happens to sit, and the block is re-sorted by role when combat ends
(`Combat.after` runs `group:<id>:order` on `PLAYER_REGEN_ENABLED`).

**Tooltip.** `Misc/Tooltip.lua` defines `tooltip` (kind `misc`, listed in
the checklist). Its frame `AnotherHUDTooltipAnchor` is empty: LibEditMode's
selection draws the box and the name in Edit Mode; it stays shown (an anchor
on a hidden frame is avoided) with the mouse off. `hooksecurefunc` on
`GameTooltip_SetDefaultAnchor(tip, parent)` runs after Blizzard's code, and
only for `GameTooltip` while the module is on: with Pin to cursor it calls
`tip:SetOwner(parent, "ANCHOR_CURSOR_RIGHT", x, y)`, else it re-anchors
`tip` to the frame by the frame's own point (the one LibEditMode chose by
screen third), so the tooltip grows away from the nearest edge. `apply` sets
`GameTooltip:SetScale` (Scale / 100; 1 when off). No Blizzard function is
replaced and nothing is hidden, so off needs no `/reload`.

**Tooltip unit info.** The Tooltip's "Unit info" section (`classColor`, `showTarget`, both on by default, also boxes under "Tooltip" in the "Interface" fold-out of the Quality of life page, `TOOLTIP_BOXES` in `Core/OptionsPages.lua`) works through one hook on the unit tooltip, installed by `ns.Tooltip.hook()` from `Core.init` (so also while the module is off) and again in `create` (guarded): `TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, ...)` when Forever has it, else `GameTooltip:HookScript("OnTooltipSetUnit", ...)`; the handler (`ns.Tooltip.onUnit`, in a pcall) returns unless an option is on; the module's own switch is not consulted. Class color: `GameTooltipTextLeft1:SetTextColor` for a player (`UnitIsPlayer`, `UnitClass`'s second return, `RAID_CLASS_COLORS`); target: `GameTooltip:AddDoubleLine("Targeting:", name)` for `unit .. "target"` (`UnitExists`, `UnitIsUnit(target, "player")` give `targetKind`), then `Show()`. Names and class files only go to widgets. Spec: `docs/superpowers/specs/2026-12-05-richer-tooltips-design.md`.

**Modules honor `isEnabled`.** A module's `apply` (and `onEditMode`) must
honor `Modules.isEnabled(id)`: off means hide, drop the sample and the driver,
nothing shown. A second way to turn frames on and off (Settings window, a
profile switch) relies on this; the test "every module's `apply` honors
`isEnabled`" (`tests/test_units.lua`) pins it for every defined module.

*(Filled in as built.)* Planned topics: secret values and how texts are formatted, member frames, sample data in Edit Mode, skinning
Blizzard action buttons.

## QoL

The Quality of life part has three catalog groups, each behind one
`qol = true` switch: group A (`qolsystems`, "Hide in Edit Mode") hides
Blizzard frames from their own Edit Mode panels, group B (`qolscreen`,
"Screen elements") moves, scales and hides frames Edit Mode leaves out, and
group C (`qolwindows`, "Windows") moves Blizzard windows. Next to them are
plain switches without a frame (NPC shortcuts, Fast loot, ...), described at
the end of this section. Group A's flow: `Core/QoLCatalog.lua` (pure data: one entry per frame with
`id`, `group`, `label`, `frames`, `also`, `dockedChat`, `system`, `index` /
`indexEnum`, `protected`, `tip`; `validate`, `byGroup`) -> child modules in
`QoL/QoL.lua` (group `qolsystems` plus one `qol:<id>` per "systems" entry,
`parent` = the group, `spec.system` naming the Blizzard panel, one `hide`
checkbox) -> two engines: `EditMode/System.lua` puts each enabled child's
settings on Blizzard's own panel (`attachAll`, idempotent, one `pcall` per
module: a module counts as attached only once `AddSystemSettings` went
through; enter / exit reach `onEditMode` of every system module, also
disabled ones, and the engine checks the enabled state), and
`QoL/Systems.lua` hides.

Hiding parks the entry's frames (the first existing of `frames`, plus every
`also` frame, plus with `dockedChat` the docked chat windows `ChatFrame2` ..
`ChatFrame<NUM_CHAT_WINDOWS>`, read from the dock manager's docked list or
the frame's docked flag; floating ones stay) under our own hidden
`AnotherHUDQoLHidden` parent, never with `Hide()` on a Blizzard frame, so
they stay gone when Blizzard shows or re-parents them: one `SetParent`
hooksecurefunc per parked frame parks it again. The engine remembers what it
parked (parent and frame level, in its own tables) and gives back only that;
a give-back that fails keeps that frame parked. An entry is protected when
the catalog says `protected = true` (extra action button, vehicle leave
button) or one of its frames answers `IsProtected()` right now (the
objective tracker with a tracked quest item): then it changes only out of
combat and waits in `Combat.after`. `refreshAll` runs each entry in a
`pcall`. In Edit Mode every frame is given back so it can be selected and
un-hidden; on exit the ones with Hide on are parked again. Un-hiding is live
(`apply` -> `Systems.refresh`). Login safety net: while the group is on, our
own event frame runs `QoL.discover` (idempotent; it refreshes) on the first
`PLAYER_ENTERING_WORLD` and on every `Blizzard_*` `ADDON_LOADED`
(load-on-demand frames get their Hide without `/reload`); its events are
registered by `refreshAll` while the group is on and dropped when it is off.

Discovery: `QoL.discover` reads Blizzard's registered Edit Mode frames
(login, and when the switch is turned on) and `Core/QoLDiscover.lua`
turns them into catalog-shaped entries, one live `qol:<id>` row each. The
`EXCLUDE` list drops frames AnotherHUD replaces. Always: ActionBar,
MicroMenu, Bags, HudTooltip. Only while the matching AnotherHUD module is on:
the Player, Target, Focus, Pet, Party and Boss unit frames, the cast bar,
minimap and status tracking bar (those get Hide on our own frame instead).
Exclusions are decided when the list is read, so turning an AnotherHUD
module on later needs `/reload` to hand its Blizzard frame over. The cast bar
follows the `player` module (enabled, whatever its `castBar` option).

Our own frames: a module spec with `canHide` gets a Hide checkbox on its
Edit Mode panel (`EditMode/Panel.lua`), shown only while the switch is on.
`Modules.isShown(id)` is "enabled and not hidden by the QoL switch"; our
modules use it where they used `isEnabled` to decide what shows, and
`Modules.canHide(spec)` says whether a spec takes part. `QoL.refreshOwn`
re-applies those modules out of combat when the switch flips; a Hide change
goes through `Options.set` -> the module's `apply`.
Windows (not Edit Mode frames) get no Hide. Hidden frames of ours are
still shown in Edit Mode so they can be selected.

The group module uses two registry hooks (`Core/Modules.lua`):
`defaultEnabled = false` (off until the profile turns it on) and `onToggle`
(replaces the checklist's apply / show: on discovers, attaches the panels and
refreshes, off refreshes, which gives every frame back at once). There is no
`needsReload` for the group any more: the Hide rows hide themselves
(`groupOff`, also on the section header) while the switch is off; only the
Settings button stays on Blizzard's panels until `/reload`. Children follow the
group and are not listed in the Edit Mode toggle box; `qol = true` lists the
switch at the top of the Quality of life page (`qolPage` in `Core/OptionsPages.lua`).
Limits: hiding the Player frame does not hide a detached cast bar or resource
bar (each has its own Hide); the resource bar's Hide counts only while it is
detached. Spec: `docs/superpowers/specs/2026-12-03-qol-frames-design.md`.

Screen elements (`qolscreen`, "Screen elements", off by default, `qol = true`, no reload) are group B: one `qol:<id>` child per "screen" catalog entry with Hide, Scale (50 to 150) and a box in Edit Mode. `Systems.GROUPS` lists both switches (`qolsystems`, `qolscreen`); the watcher and `refreshAll` run for either. Hide parks the frame as in group A and works with `qolsystems` off. `Glue.isMoved(spec)` is true when the active layout has a saved spot (without one, Blizzard's spot is used); Reset Position deletes the saved spot (screen children define `onPosition`) and gives the frame back to Blizzard; `spec.onPosition` is called after a position change. The box starts where Blizzard draws the frame (`QoLScreenRules.defaultPosition`). Turning the switch on while Edit Mode is open prints "Reopen Edit Mode to move it". Loss of control is an Edit Mode frame (group A), not here. Frame names and sizes are UNVERIFIED except CompactRaidFrameManager (`docs/CHECKLIST.md`).

NPC shortcuts (`group = "npc"`, `QoL/Gossip.lua`, `QoL/Merchant.lua`, rules in `Core/QoLNpcRules.lua`): five plain switches, `kind = "misc"`, `defaultEnabled = false`, no frame, no reload: `qolbank`, `qoltaxi`, `qolsingle`, `qoljunk`, `qolrepair`. The options window lists them under the "NPC shortcuts" heading of the "NPCs and mail" fold-out (`qolPage` in `Core/OptionsPages.lua`); `pageOf` sorts them into "qol"; the Edit Mode checklist leaves the group out. Each file owns one event frame (`GOSSIP_SHOW` / `MERCHANT_SHOW`) made on the first switch-on and unregistered while both its switches are off; `Core.init` calls both `refresh`. Spec: `docs/superpowers/specs/2026-12-05-npc-shortcuts-design.md`.

Fast loot (`group = "loot"`, `QoL/Loot.lua`, rule in `Core/QoLLootRules.lua`): one plain switch `qolfastloot`, `kind = "misc"`, `defaultEnabled = false`, no frame, no reload, listed under "Looting" in the "Loot and items" fold-out; `pageOf` sorts it into "qol"; the Edit Mode checklist leaves the group out. Spec: `docs/superpowers/specs/2026-12-05-fast-loot-design.md`.

Quick quests (`group = "quests"`, `QoL/Quests.lua`, rules in `Core/QoLQuestRules.lua`): two plain switches `qolaccept` and `qolturnin`, `kind = "misc"`, `defaultEnabled = false`, no frame, no reload, listed under "Quests" in the "NPCs and mail" fold-out; `pageOf` sorts them into "qol"; the Edit Mode checklist leaves the group out. Spec: `docs/superpowers/specs/2026-12-05-quick-quests-design.md`.

Open all mail (`group = "mail"`, `QoL/Mail.lua`, rule in `Core/QoLMailRules.lua`): one plain switch `qolmail`, `kind = "misc"`, `defaultEnabled = false`, no Edit Mode frame, no reload, listed under "Mail" in the "NPCs and mail" fold-out; `pageOf` sorts it into "qol"; the Edit Mode checklist leaves the group out. Spec: `docs/superpowers/specs/2026-12-05-open-all-mail-design.md`.
Auto-type DELETE (`group = "items"`, `QoL/Items.lua`, rule in `Core/QoLItemRules.lua`): one plain switch `qolautodelete`, `kind = "misc"`, `defaultEnabled = false`, no Edit Mode frame, no reload, listed under "Items" in the "Loot and items" fold-out; `pageOf` sorts it into "qol"; the Edit Mode checklist leaves the group out. Spec: `docs/superpowers/specs/2026-12-05-auto-type-delete-design.md`.
Decline duels and guild invites (`group = "requests"`, `QoL/Requests.lua`, rule in `Core/QoLRequestRules.lua`): two plain switches `qolduel` and `qolguild`, `kind = "misc"`, `defaultEnabled = false`, no Edit Mode frame, no reload, listed under "Requests" in the "Requests and messages" fold-out; `pageOf` sorts them into "qol"; the Edit Mode checklist leaves the group out. Spec: `docs/superpowers/specs/2026-12-05-decline-requests-design.md`.
Quieter error text (`group = "errors"`, `QoL/Errors.lua`, rule in `Core/QoLErrorRules.lua`): one plain switch `qolerrors`, `kind = "misc"`, `defaultEnabled = false`, no Edit Mode frame, no reload, listed under "Errors" in the "Requests and messages" fold-out; `pageOf` sorts it into "qol"; the Edit Mode checklist leaves the group out. Spec: `docs/superpowers/specs/2026-12-05-quieter-errors-design.md`.

Graphics (`QoL/Graphics.lua`, rules in `Core/QoLGraphicsRules.lua`, shared loop `Core/CVarApply.lua`): the rows under "Graphics" in the "Game settings" fold-out (`qolPage` in `Core/OptionsPages.lua`): a checkbox (HDR output) and four dropdowns (HDR strength, Grass density, View distance, Bloom) on the `graphics` module's options, all default until changed; `Checklist.entries` and `Settings.pageOf` know `group = "graphics"`. The setting names and values come from community guides, not the client, and are UNVERIFIED. Spec: `docs/superpowers/specs/2026-12-05-graphics-design.md`.

Clean screenshots (`QoL/Screenshot.lua`, rule in `Core/QoLShotRules.lua`): one plain switch `qolshot`, `kind = "misc"`, `defaultEnabled = false`, `group = "screenshots"`, listed under "Screenshots" in the "Interface" fold-out (`qolPage` in `Core/OptionsPages.lua`); `Checklist.entries` and `Settings.pageOf` know the group. Spec: `docs/superpowers/specs/2026-12-05-clean-screenshots-design.md`.

Camera (`QoL/Camera.lua`, rule in `Core/QoLCameraRules.lua`): the rows under "Camera" in the "Game settings" fold-out (`qolPage` in `Core/OptionsPages.lua`): a dropdown (`follow`: smart / always / never) and a checkbox (`calm`); no zoom row, the game clamps `cameraDistanceMaxZoomFactor` at its own default of 4 (checked in the client 2026-12-05) on the `camera` module's options, all default until changed; `Checklist.entries` and `Settings.pageOf` know `group = "camera"`. Spec: `docs/superpowers/specs/2026-12-05-camera-design.md`.

Thank buffs (`QoL/Thanks.lua`, rule in `Core/QoLThanksRules.lua`): one plain switch `qolthanks` under the same "Requests" heading (group `requests`), on by default. Spec: `docs/superpowers/specs/2026-12-10-thanks-emote-design.md`.

Accept summons (`QoL/Summons.lua`, rule in `Core/QoLSummonRules.lua`): one plain switch `qolsummon` under the same "Requests" heading (group `requests`), off by default. Spec: `docs/superpowers/specs/2026-12-05-accept-summons-design.md`.

Windows (`qolwindows`, "Windows", off by default, `qol = true`, no reload) are group C: one `qol:<id>` child per "windows" catalog entry (19), each `defaultEnabled = false`, so only a ticked window has a box. The options window lists them as checkboxes (tooltip "Move in Edit Mode") under "Windows" in the "Interface" fold-out, after the `qolwindows` switch (`qolPage` in `Core/OptionsPages.lua`). No Hide, only Scale (50 to 150); windows are not in `Systems.GROUPS` and are never parked. Chat is not part of this.

- `Core/QoLWindowRules.lua`: `cascade(i)` gives a child's start spot (`spec.cascade`, set in `QoL/QoL.lua` from its place in the "windows" group; `Screen` uses it instead of `QoLScreenRules.defaultPosition`); `dropPosition(rect, w, h)` turns a window's rect into the saved spot.
- Catalog `pickShown`: every one of the entry's `frames` that exists is moved; the pick (first shown, else first that exists) only gives the box its size (bags: combined or separate frames; it is `validate`d as a boolean). The spellbook entry (`PlayerSpellsFrame` first) also covers talents: there is no separate talents entry.
- Catalog `windowedOnly` (the world map; `validate`d as a boolean): `Screen.suspended(entry, frame)` is true while `type(frame.IsMaximized) == "function" and frame:IsMaximized()` (UNVERIFIED, check in client). Then `Screen.place` neither anchors, releases nor scales the frame and the drag handle in `QoL/Windows.lua` does not start a drag. When the map is windowed again, Blizzard's SetPoint re-triggers our hook, which anchors it.
- `QoL/Windows.lua`: `refreshAll` starts or stops the watcher and the drag handles and applies every child that has a box (errors go to the error handler one by one); `setChecked(id, on)` takes the catalog id or the `qol:` id, stores the child's flag, registers its box (`Glue.registerAll`) and applies it; `resetAll` calls `Glue.forget` for every window (active layout only; ticks stay); `isDragging(window)` is true between the drag's start and its drop, and `Screen`'s SetPoint hook leaves the window alone then; `handleOf(window)` is for tests.
- Drag handles: one frame of ours per window frame (each bag frame), child of the window, over its title bar (24 px high, 30 px kept free for the close button), made on refresh and on the watcher's event. Left button, out of combat: `SetMovable(true)` + `StartMoving`; the drop calls `StopMovingOrSizing` and `SetUserPlaced(false)`, ticks the window and saves its spot with `Glue.setPosition`. The window's own `IsMovable()` is remembered at the first drag and restored when the switch goes off. A drop in combat reads the spot at once and saves it with `Combat.after("qolwindrop:<id>")`; stopping a move of a protected window in combat waits for combat's end too.
- `Glue.setPosition(spec, pos)`: saves `pos` as the spec's spot in the active layout, places its frame (through `Combat.after`) and calls `onPosition`; no snap. `Glue.forget(spec)`: deletes the saved spot in the active layout, places the frame at its default and calls `onPosition`. Both are for moves made outside Edit Mode.
- `spec.buttons`: a list of `{ text, click }` that `EditMode/Glue.lua` appends after Settings on the spec's Edit Mode panel. The window children use it for "Reset all windows" (only on the Edit Mode panel, not in the options window). `spec.onPosition` (`Screen.apply` for windows) runs after every position change.
- Nothing is written onto Blizzard's windows; the only calls on one are `SetMovable`, `StartMoving`, `StopMovingOrSizing`, `SetUserPlaced` and reading its rect, plus the `SetPoint` hook and anchoring of `QoL/Screen.lua`.
- Client check (2026-12-04): Character and Bags work (boxes, drag, bags, reset, combat, no taint errors); no panel manager hook was needed. The frame names of the other 17 windows are UNVERIFIED (`docs/CHECKLIST.md`); the spellbook window (`PlayerSpellsFrame`, talents included) and the world map's `IsMaximized` guard need a client check.

## Secret values and taint

- Health, power and cast values may be secret in combat: no arithmetic,
  comparisons or string math on them; hand them to widgets.
- Type guards such as `Util.isNumber` compare what they check (NaN and
  infinity tests): never pass client health, power or cast values through them (they
  are for saved settings and positions only).
- Secure frames change only out of combat (`ns.Combat.after`).
- Never write into Blizzard tables; `hooksecurefunc` only.

## Saved state

Account `setup = { done, step }`: the first-run setup. `DB.init` sets `done = true` when saved data existed before (nobody is asked who already uses AnotherHUD), `false, 1` on a fresh install; `step` outside 1..4 resets to 1. `Core.init` ends with `SetupWizard.maybeOpen()` in a pcall.

- `AnotherHUDDB` (account): profiles (module settings, look), positions per
  Edit Mode layout.
- `AnotherHUDCharDB` (character): chosen profile.
- Account-wide extras in `AnotherHUDDB`: `cameraSaved` / `graphicsSaved`
  (the game's own CVar values while a Camera / Graphics row changes them,
  `Core/CVarApply.lua`), `optionsPosition = { x, y }` (the options window's
  spot from the screen centre), `minimapButton` (shown, default true) and
  `minimapAngle` (degrees on the rim, default 225), `panelOpen[id][section]`
  (Edit Mode panel fold state), `positions` / `lastLayout`, `rings`,
  `barsCopied` and `setup` (below).
- `profile.look`: the Frame look rows (`barTexture`, `border`,
  `background`, `opacity`; `Core/LookRules.lua`), Follow skin when unset.
- Profiles: `DB.profileNames()` (Default first, the rest sorted), `DB.setProfile(name)` and `DB.copyProfile(newName)` (deep copy of the running profile) only PICK a profile for the next load (`chardb.pending`; `DB.chosenProfile()` reads it): the running profile (`chardb.profile`, `DB.profile()`) never changes during a session, so frames, options and later edits stay consistent until the /reload, where `DB.init` applies the pick; `DB.deleteProfile(name)` (not Default, not the running or picked one); `DB.findProfile(name)` matches ignoring case; `DB.init` sets a character's profile back to Default when the saved one no longer exists. The options window's Profiles page (`Core/OptionsPages.lua`; helpers in `UI/Settings.lua`: `profileChoices`, `pickProfile`, `newProfile`, `removeProfile`, `profileCommand`, popups `ANOTHERHUD_PROFILE_NEW` / `ANOTHERHUD_PROFILE_DELETE`) and `/ahud profile ...` call them; a switch is applied by a /reload (nothing re-applies live). Spec: `docs/superpowers/specs/2026-12-05-profile-picker-design.md`.
- `profile.skin`: the last skin picked on the options page; the dropdown
  shows it while the frames' skins differ (else the shared skin).
- `Options.get` reads a saved dropdown value that is no longer one of the
  control's values as the default (a saved `skin = "Gilded"`, a removed
  skin, reads as the default, Graphite).
- `AnotherHUDDB.version` 3 (Graphite skin): Graphite became the default skin.
  `Core.init` runs `DB.keepModern(db, ids)` once on version 1-2 data: each
  profile's `skin` and each module's `skin` that was unset becomes Modern,
  so nobody's look changes.
- `AnotherHUDDB.version` 2 (Modern skin): Modern became the default skin.
  `Core.init` runs `DB.keepClassic(db, ids, Theme.skinChoices)` once on
  version-1 data: in every profile each module with a Skin setting gets
  `skin = "Classic"` where none (or a removed one) was stored, so nobody's
  look changes; then version 2. Saved data without a version counts as 1.
- One-time copy (`Core/BarsCopy.lua`): AnotherBars is part of AnotherHUD, so
  its saved settings move in once. `Core.init` calls `BarsCopy.run(ns.db,
  ns.chardb, AnotherBarsDB, AnotherBarsCharDB)` right after `keepClassic`
  and before any module creates a frame, so a copied `enabled = false`
  keeps that bar off at once. Copied: every profile's `modules[id]` (the
  AnotherBars profile `X` fills our profile `X`, created if missing; the
  logged-in character's active AnotherBars profile also fills the missing
  settings of its active profile here), `positions[layout][id]` and
  `rings[charName]` (a character's ring list only when ours has none, never
  merged into an existing one). The id map is `{ pet = "petbar" }` (our `pet` is the
  Pet unit frame); every other id keeps its name. Our own values win (only
  missing keys are filled, deeply, with copies); skin, `lastLayout` and
  `version` are not copied; the old tables are never changed. The flag
  `db.barsCopied = true` stops a second copy; it is set only when
  `AnotherBarsDB` is a table (an empty one sets it and says nothing), so
  with AnotherBars disabled nothing happens and enabling both later still
  copies. `AnotherBars` is in the `.toc`'s `OptionalDeps` so the client
  loads it (and fills `AnotherBarsDB`) before AnotherHUD; the saved
  variable exists only while AnotherBars is enabled. One chat line
  (`AnotherBars settings copied: disable AnotherBars and /reload`) when
  something was copied.

## Setup skin preview

`Theme.skinPreview(label)` returns the real skin table, its palette and bar texture (Graphite for an unknown label). `UI/SetupWizard.lua` draws a mini frame per skin card and one larger preview panel with `Units.Parts.Panel` (the real border code), built once and repainted from `Settings.current("skin")` whenever a card refreshes. Sizes: `Theme.setup.preview`.

## Look overrides

Bar texture, Border, Background and Background opacity: the global rows live in `profile.look` (`Settings.look / setLook / resetLook`, rows on the General page under "Frame look", a `slider` row type in `UI/OptionsWindow.lua`), a frame's own pick in its module options (`LookRules.controls(d)`, default Follow look; the map has no bar texture, the resource bar follows the Player frame). `Units.Base.skinOf(frame)` and `Look.skin()` call `LookRules.resolve`, so all drawing code reads the result as an ordinary skin; `Base.textureOf(frame)` gives the bar texture. `Theme.colorsOf(skin)` returns a derived palette (cached) for a skin with `fillColor` / `fillAlpha`. `setLook` re-applies every module with a frame and calls `ActionBars.Style.changed("look")`. Saved explicit `barTexture` values stay explicit; the Blizzard skin pick no longer writes `barTexture` to every frame.

## Skins and palettes

A skin (`Theme.skins`) names its border, ring shades, buttons and lines
picks, a palette and a font. Classic, Forge and Slate use the leather
palette (`Theme.colors`) and the game font; Graphite (approved mockup 17, the
default) uses AnotherLedger's Graphite colors with Modern's shape and Inter; Modern (approved mockup 8) uses
Polaris (AnotherLedger's preset of the same name), Inter, the Rounded edge
(1 px) and a 2 px ring. Blizzard (approved mockup 10, the same palette and
fonts in AnotherBars and AnotherLedger) uses the `blizzard` palette, the
game font with `numberFont` (Arial Narrow) for numbers, and these skin
fields the parts read:

- `panelArt`: the backdrop fill file (`Theme.backdropSpec(border, skin)`),
  the game's stone, tinted with the palette's `panelArtTint` (Panel).
- `ringArt`: rings and round badges use one game texture
  (`Theme.ringArtOf(skin, kind)`, `Theme.ringArts.button` / `.map`: file,
  coords, inner share, fill disc) instead of the line discs. `Ring.artRing`
  places it and returns the inner diameter (portrait, badge fill, icon);
  `Ring.artTint` keeps the art's gold for elite, desaturates it for rare,
  dims it for the rest. Ring (portrait, level badge, round minimap with
  `opts.art = "map"`), Role and Map/Badge (corners, calendar, container
  rings) use them. The round minimap's inset is `size * (1 - inner) / 2`.
- `gameIcons`: Badge shows the game icon given to `setIcon(file, gameIcon)`
  (`Theme.gameIcons`, round-masked, untinted); Role shows the game's role
  icons (`Theme.roleCoords`) and leader crown.
- `castSpark`: the cast bar's spark file.
- `barTexture`: `UI.Settings.setAll("skin", ...)` also sets every frame's
  Bar texture to it (`Theme.barTextureChoices` adds Blizzard).
- `xpPips`: the XP / Reputation rows get `count - 1` dark 1 px lines
  (`Theme.pipOffsets`).

Numbers (health / power values, cast time, aura time and stacks, resource
timers, clock, coordinates) go through `Fonts.number(style)`: the picked
font, else the skin's `Theme.numberFontOf(skin)`.

Every skinned part keeps the skin from its last
`layout` and paints from `Theme.colorsOf(skin)` / `Theme.fontOf(skin)`,
never from `Theme.colors` or `Theme.fonts.file` directly, so frames in
different skins sit side by side.

Action bars (merged in from AnotherBars, 2026-12-04): their parts are
`Theme.button`, `Theme.atlas`, `Theme.rings`, `Theme.textures.halo` /
`ringBand` / `ringLine` / `unknownIcon` and `Theme.ringWedge(n)`; every
palette has `glow` and `hoverFill`. The bars draw the Blizzard skin
differently from the unit frames (Blizzard's own button art, a bronze button
edge): `Theme.barSkins` holds what differs, and `Theme.barSkin(id)` returns a
new table, the unit skin with that laid over it (palette `blizzardBars`;
a `false` there takes the unit frames' game art away: `panelArt`, `ringArt`,
`numberFont`, ...).
`Theme.skins` itself stays the unit frames' and does not change.

Texts: every font string goes through `Fonts.apply(fs, style, size)`. A
module builds its style once per layout with `Fonts.style(skin, fontFace,
fontOutline, fontShadow)` from its own options (unit frames:
`Units.Base.textStyleOf(frame)`, also used by the resource bar) and hands it
to the parts as `opts.text`; a part without one uses `Fonts.style(skin)`
(today's look). The three controls come from `Fonts.controls(defaults)`.
The Font control holds `Fonts.names` itself and is `live`: the Edit Mode
panel passes LibEditMode a values function (read on each open, scrolling),
and `Options` checks values against the current list, so fonts found at
PLAYER_LOGIN (`Core.watchFonts`) are accepted and a font that disappeared
reads as Skin font. Unit, resource, XP / reputation and zone
colors don't depend on the skin. The round minimap insets the map by the
ring's line count, the square one by the border's edge width.

## Events

*(Filled in as built.)*

## Tests

`lua tests/run.lua`: plain Lua with fake frames (harness from AnotherLedger).
Fake client values can be marked secret; touching them with arithmetic fails
the test.

## Localization

English (keys) and German (`Locales/deDE.lua`).

## Packaging

BigWigs packager from the repo root (`.pkgmeta`: `package-as: AnotherHUD`,
move-folders, externals for LibStub, CallbackHandler-1.0 and LibEditMode).
GitHub Actions (`.github/workflows/ci.yml`): test (Lua 5.1 + 5.4), lint,
package on `v*` tags, package-dry-run when the workflow is run by hand.

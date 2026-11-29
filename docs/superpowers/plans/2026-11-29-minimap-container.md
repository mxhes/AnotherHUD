# Minimap Plan 4: The Addon Container Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Every addon's minimap button goes into one container badge in the map's bottom-left corner. A click opens a skinned panel beside the map with the buttons in a grid.

**Architecture:**
- **Pure rules** go in `Core/MinimapRules.lua`: which frames count as addon buttons, which textures are minimap button art, the grid layout, and which side the panel opens on.
- **The container part** is `Map/Container.lua`:
  - our own Badge, a skin panel and a full-screen click catcher;
  - it takes each addon button: it remembers the parent, anchors, size, art parents and drag scripts, then puts the button into the panel grid;
  - it gives every button back when the container or the module turns off.
- **`Map/Minimap.lua`** gathers the candidates and scans under `ns.Combat.after("minimap:container")`. Candidates are:
  - children of `Minimap` and `MinimapBackdrop`;
  - `UIParent` children anchored to `Minimap`;
  - LibDBIcon's buttons.
- **Scans** run at `PLAYER_ENTERING_WORLD`, again a moment later, on LibDBIcon's new-button callback, and on every open.

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), plain-Lua tests with fakes (`lua tests/run.lua`), luacheck, `tools/render_units.py` for the glyph TGA.

**Spec:** `docs/superpowers/specs/2026-11-28-minimap-design.md` ("Container", "Which buttons the container takes"); look `docs/mockups/7-minimap.html` variant C (approved, `docs/mockups/APPROVED.md` section 7).

## Global Constraints

**Code rules**
- Lua 5.1 code, luacheck clean. A WoW global the code reads goes in `.luacheckrc` `read_globals`.
- Look values go in `Core/Theme.lua`. Texts go through `ns.L` with German in `Locales/deDE.lua`; labels are at most 24 characters, each with a tooltip.
- Every unconfirmed client API gets an `UNVERIFIED (check in client)` comment and a `docs/CHECKLIST.md` line.
- Docs change in the same change:
  - README is for the player, with no API names;
  - DEVELOPMENT holds internals, including the layout table row for the new file;
  - CHECKLIST holds client checks;
  - CHANGELOG gets one bullet.

**Safety**
- Combat lockdown: collecting, laying out and releasing buttons run through `ns.Combat.after`. Opening and closing the panel only show or hide our own frames, so they work in combat.
- Taint: never write to Blizzard tables. Addon buttons are other addons' frames, not Blizzard's: we may set their scripts and parent. Hide their art by re-parenting it to a hidden frame, never by deleting it.
- No button is lost:
  - a frame the rules don't recognise is left where its addon put it;
  - a released button gets its parent, anchors, size, art and drag scripts back.

**Mockup values** (spec and APPROVED section 7)
- Container badge: 20 px, bottom-left corner at `MinimapRules.corner("container", ...)`, symbol ▦ in gold.
- Panel buttons: 26 px round, each on the skin ring (a Badge with no icon), 4 per row, 4 px apart, panel padding 4 inside the skin edge.
- Grid order: alphabetical by the button's name, stable across re-scans.
- A button its addon hides stays hidden and takes no grid cell.
- Closing: a second click on the badge, a click on one of the panel's buttons, or a click elsewhere (the catcher frame sits just below the panel).
- Blizzard's addon compartment button (`AddonCompartmentFrame`) is hidden. Addons registered only in the compartment are out of scope.

**Calls of mine** (correct if wrong)
- The panel opens left of the map, its bottom right corner 8 px from the map's bottom left. When the map is too close to the screen's left edge for the panel, it opens to the right instead.
- With fewer than 4 buttons the panel is only as wide as they are.
- With none, the panel shows "No addon buttons" at the 4-button width.
- A collected button keeps alpha 1: LibDBIcon's "show on mouseover" fade would make it invisible in the panel.

## Review Focus

1. **An addon re-anchors its button** while it is collected, for example LibDBIcon after a shape change or its own refresh: the button goes back into its grid cell.
2. **The container or the module turns off and on again:** every button is back around the map with its art and dragging, and on again collects each button once (one ring, one set of hooks).
3. **A button appears after login** (an addon that loads late, or a new LibDBIcon icon): it is collected at the next scan or open, and none lands twice.
4. **The map near the screen's left edge:** the panel opens to the right and stays on screen.
5. **A scan or a click in combat:** nothing is moved until combat ends. The panel still opens and closes with the last layout.

---

### Task 1: Rules, theme values and the glyph

**Files:**
- Modify: `AnotherHUD/Core/MinimapRules.lua`, `AnotherHUD/Core/Theme.lua`, `tools/render_units.py`, `docs/DEVELOPMENT.md` (art list)
- Create: `AnotherHUD/Media/Units/Container.tga` (generated)
- Test: `tests/test_minimap_rules.lua`

**Interfaces:**
- Produces:
  - `MinimapRules.isAddonButton(objectType, name) -> bool`: true only when all of these hold:
    - `objectType` is `"Button"` or `"CheckButton"`;
    - `name` is a non-empty plain string;
    - `name` does not start with `minimap` (case-insensitive) or `AnotherHUD`;
    - `name` is not in `MinimapRules.BLIZZARD_BUTTONS` = `GameTimeFrame`, `TimeManagerClockButton`, `QueueStatusButton`, `ExpansionLandingPageMinimapButton`, `GarrisonLandingPageMinimapButton`, `AddonCompartmentFrame`, `GuildInstanceDifficulty`.
  - `MinimapRules.isButtonArt(texture) -> bool`: true for the minimap button border and background in either form:
    - file IDs `136430` (MiniMap-TrackingBorder) and `136467` (UI-Minimap-Background);
    - their paths `Interface\Minimap\MiniMap-TrackingBorder` and `Interface\Minimap\UI-Minimap-Background`, case-insensitive.
  - `MinimapRules.grid(n, edge) -> { w, h, cells }`:
    - `cells[i] = { x, y }` is a button centre in panel pixels from TOPLEFT, row by row;
    - cols = `min(n, 4)`, or 4 when n is 0; rows = `max(1, ceil(n / cols))`;
    - `w = cols * 26 + (cols - 1) * 4 + 2 * (edge + 4)`; `h` the same with rows.
  - `MinimapRules.panelSide(mapLeft, width, gap) -> "LEFT" | "RIGHT"`: `"RIGHT"` when `mapLeft` is a plain number below `width + gap`, otherwise `"LEFT"`.
  - `Theme.sizes.minimap`: `containerButton = 26`, `containerGap = 4`, `containerCols = 4`, `containerPad = 4`, `containerSide = 8`, `containerRescan = 2` (seconds), `containerFont = 10`.
  - `Theme.textures.container = "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Container"`.

- [ ] **Step 1: Write the failing tests** in `tests/test_minimap_rules.lua`:

```lua
h.test("addon button names", function()
  local R = load().MinimapRules
  h.eq(R.isAddonButton("Button", "LibDBIcon10_AnotherLedger"), true)
  h.eq(R.isAddonButton("CheckButton", "SomeAddonButton"), true)
  h.eq(R.isAddonButton("Frame", "LibDBIcon10_X"), false)
  h.eq(R.isAddonButton("Button", nil), false)
  h.eq(R.isAddonButton("Button", ""), false)
  h.eq(R.isAddonButton("Button", "MinimapZoomIn"), false)
  h.eq(R.isAddonButton("Button", "MiniMapTracking"), false)
  h.eq(R.isAddonButton("Button", "GameTimeFrame"), false)
  h.eq(R.isAddonButton("Button", "AddonCompartmentFrame"), false)
  h.eq(R.isAddonButton("Button", "AnotherHUDMinimap"), false)
  h.eq(R.isAddonButton("Button", fakes.secret("X")), false)
end)

h.test("minimap button art", function()
  local R = load().MinimapRules
  h.eq(R.isButtonArt(136430), true)
  h.eq(R.isButtonArt(136467), true)
  h.eq(R.isButtonArt("Interface\\Minimap\\MiniMap-TrackingBorder"), true)
  h.eq(R.isButtonArt("interface\\minimap\\ui-minimap-background"), true)
  h.eq(R.isButtonArt(134400), false)
  h.eq(R.isButtonArt(nil), false)
end)

h.test("container grid", function()
  local R = load().MinimapRules
  local g = R.grid(7, 3)
  h.eq({ g.w, g.h }, { 130, 70 })
  h.eq(g.cells[1], { 20, 20 })
  h.eq(g.cells[4], { 110, 20 })
  h.eq(g.cells[5], { 20, 50 })
  h.eq(#g.cells, 7)
  local two = R.grid(2, 3)
  h.eq({ two.w, two.h }, { 70, 40 })
  local none = R.grid(0, 3)
  h.eq({ none.w, none.h, #none.cells }, { 130, 40, 0 })
end)

h.test("container panel side", function()
  local R = load().MinimapRules
  h.eq(R.panelSide(1600, 130, 8), "LEFT")
  h.eq(R.panelSide(100, 130, 8), "RIGHT")
  h.eq(R.panelSide(nil, 130, 8), "LEFT")
  h.eq(R.panelSide(fakes.secret(100), 130, 8), "LEFT")
end)
```

- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the four new tests FAIL (nil functions), the rest pass.
- [ ] **Step 3: Implement** the four rules and the Theme values. `grid` reads its sizes from `Theme.sizes.minimap`.
- [ ] **Step 4: Add the glyph** as `container()` in `tools/render_units.py`. It is a white 32 x 32 grid (mockup ▦, tinted gold in code), built with `glyph()` on a 24-unit box:
  - a 2 px stroke square `M4 4 H20 V20 H4 Z`;
  - 2 px strokes at x = 9.33 and 14.67 and at y = 9.33 and 14.67, giving a 3 x 3 grid.

  Add it to `images` as `"Container"`, run `python tools/render_units.py`, and view the TGA next to the mockup. Add the art list line to DEVELOPMENT.
- [ ] **Step 5: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, no warnings.
- [ ] **Step 6: Commit** `feat: minimap container rules and glyph`.

### Task 2: The container part

**Files:**
- Create: `AnotherHUD/Map/Container.lua` (`.toc` after `Map/Corner.lua`; DEVELOPMENT layout row)
- Modify: `tests/fakes.lua` as needed:
  - `GetObjectType` (from `_type`, default `"Frame"`);
  - `GetChildren` (from `_children`);
  - `GetRegions` (from `_regions`);
  - `GetTexture` (from `_texture`).
- Test: `tests/test_minimap_container.lua` (new)

**Interfaces:**
- Consumes: Task 1's rules and Theme values; `ns.Map.Badge` (`create`, `layout(size, skin)`, `setIcon`, `button`); `ns.Units.Parts.Panel` (`create(parent)`, `layout({ skin })`, `.frame`); `ns.UnitLayout.edgeWidth(border)`.
- Produces `ns.Map.Container`:
  - `Container.new(def)`, where `def = { parent = frame (the badge's parent), anchor = frame (the map frame), sources = fn() -> { frame, ... } }`.
  - `container:place(x, y, skin)` shows the badge centred on (x, -y) of the anchor's TOPLEFT and keeps the skin for the panel.
  - `container:hide()` closes the panel and hides the badge.
  - `container:scan()` collects every frame from `def.sources()` that passes `isAddonButton(f:GetObjectType(), f:GetName())`, then calls `layout()`.
  - `container:releaseAll()` gives every collected button back.
  - `container:layout()` arranges the grid of collected buttons that are shown.
  - `container:open()`, `:close()`, `:toggle()` and `:isOpen()` -> bool.
  - Fields:
    - `badge`;
    - `panel` (our panel Frame on UIParent, strata `DIALOG`);
    - `catcher` (a full-screen Button on UIParent, strata `DIALOG`, one level below the panel);
    - `empty` (a font string);
    - `taken` (a name -> record map).

**Collecting one button (once per frame):**
1. **Remember** its parent, points, size, the art regions and their parents, and its `OnDragStart` / `OnDragStop` scripts. Art regions are the button's `border` and `background` fields (LibDBIcon's) plus every texture region where `isButtonArt(r:GetTexture())`.
2. **Hook it** with `hooksecurefunc` on `SetPoint` / `SetParent`, `Show` / `Hide` and `SetAlpha`:
   - while collected and not `busy`, a move queues `layout()` through `ns.Combat.after("minimap:container")`;
   - Show / Hide re-lay out the grid;
   - SetAlpha puts alpha back to 1.
3. **Close the panel on its click** with `HookScript("OnClick", close)`.
4. **Take it:** clear both drag scripts, move the art into a hidden frame, parent the button to the panel, size it to 26 and set alpha 1.

**`layout()`:**
- Takes the shown collected buttons, sorted by name, and puts each centred on `grid(n, edge).cells[i]`, with a ring Badge (mouse off, created once per cell, one frame level below the buttons) behind it.
- Sizes the panel to `w, h` and shows `empty` only when `n == 0`.
- Anchors the panel by `panelSide(anchor:GetLeft(), w, containerSide)`:
  - `"LEFT"`: the panel's BOTTOMRIGHT at the anchor's BOTTOMLEFT, x = `-containerSide`;
  - `"RIGHT"`: the panel's BOTTOMLEFT at the anchor's BOTTOMRIGHT, x = `+containerSide`.

**`release` per record:** restores the parent, the points (if any), the size, the art parents and the drag scripts, and leaves the hooks inert (they are not collected).

**`open()`:** when not `InCombatLockdown()`, calls `scan()` first, then shows the catcher and the panel. `close()` hides both.

- [ ] **Step 1: Write the failing tests** in `tests/test_minimap_container.lua`:
  - each test makes a fake parent, an anchor (`_left = 1500`), and a `sources` list of fake buttons;
  - a LibDBIcon-like fake button has `_type = "Button"`, a name, two points on `Minimap`, size 31, `border` / `background` / `icon` regions, and both drag scripts.

  Tests:
  - `"scan collects addon buttons alphabetically into the grid"`: buttons `"B"`, `"A"` and a Frame `"C"`. A and B are parented to the panel at `CENTER`, panel `TOPLEFT`, `20, -20` (A) and `50, -20` (B), size 26; C is untouched.
  - `"collected buttons lose their border and dragging"`: `border:GetParent()` is not the button; `GetScript("OnDragStart") == nil`; alpha 1 after `button:SetAlpha(0)`.
  - `"a hidden button takes no cell and the empty panel says so"`: with B hidden, A is in cell 1 and the panel is sized to `grid(1, edge)`, which is 40 x 40 at edge 3. With all hidden, `empty:IsShown() == true`.
  - `"the addon moving its button puts it back in its cell"`: `A:SetPoint("CENTER", Minimap, "CENTER", 80, 0)` puts it back at cell 1. In combat it waits for `PLAYER_REGEN_ENABLED`.
  - `"releaseAll gives everything back"`: parent, both points, size 31, border parent and both drag scripts are back; a second `scan()` collects again with no second ring and no second OnClick hook. Count the badges created, and that one click calls `close` once.
  - `"open, close, toggle and the catcher"`: `toggle()` opens (panel and catcher shown); a catcher click closes it; a click on a collected button closes it; `toggle()` twice ends closed.
  - `"the panel opens right near the screen's left edge"`: anchor `_left = 50`, so the panel point is `BOTTOMLEFT` to the anchor's `BOTTOMRIGHT`, x 8.
  - `"a scan twice takes each button once"`: two `scan()`s with the same sources give one record per name.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL (`ns.Map.Container` nil).
- [ ] **Step 3: Implement** `Map/Container.lua` as described above, with the `busy` guard the way `Map/Corner.lua` has it. Add the fake methods to `tests/fakes.lua` and the `.toc` line. The `UNVERIFIED` comments cover:
  - `GetObjectType` / `GetChildren` / `GetRegions` / `GetTexture` answers;
  - LibDBIcon's `border` / `background` fields;
  - `HookScript` on other addons' buttons.
- [ ] **Step 4: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, no warnings.
- [ ] **Step 5: Commit** `feat: minimap container part`.

### Task 3: The container on the map

**Files:**
- Modify: `AnotherHUD/Map/Minimap.lua`, `AnotherHUD/Locales/deDE.lua`, `.luacheckrc` (if a new global is read), `README.md`, `CHANGELOG.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `CLAUDE.md` (status line)
- Test: `tests/test_minimap.lua`

**Interfaces:**
- Consumes: `ns.Map.Container` (Task 2), `MinimapRules.corner("container", shape, size)`.
- Produces:
  - the option `showContainer` (default true), an Elements checkbox with label `"Addon buttons"` and tooltip `"Gather the addons' minimap buttons behind the bottom left button of the map."`;
  - German: `"Addon-Knöpfe"` / `"Sammelt die Minimap-Knöpfe der Addons hinter dem Knopf unten links auf der Karte."`;
  - `"No addon buttons"` = `"Keine Addon-Knöpfe"`;
  - `spec.container`.

**Wiring:**
- **`sources()`** returns, de-duplicated:
  - `Minimap:GetChildren()` and `MinimapBackdrop:GetChildren()`;
  - `UIParent:GetChildren()` whose first point is relative to `Minimap`;
  - the values of `LibStub("LibDBIcon-1.0", true).objects`, when that library is there.
- **`placeContainer(spec)`** runs under `Combat.after("minimap:container")`:
  - module on and option on: `place(Rules.corner("container", shape, size), skin)`, then `scan()`;
  - otherwise: `releaseAll()` and `hide()`.
- **Where it is called:** from `apply` (both branches), `onEditMode`, and `PLAYER_ENTERING_WORLD`. The last one also runs it once more `containerRescan` seconds later through `C_Timer.After`.
- **LibDBIcon's callback:** when the library is there, `RegisterCallback(spec.container, "LibDBIcon_IconCreated", ...)` queues `placeContainer`.
- **The compartment:** `keepHidden(_G.AddonCompartmentFrame)` is added to `hideMapArt`.

- [ ] **Step 1: Write the failing tests** in `tests/test_minimap.lua`:
  - extend `withMap` so `opts.addons` lists fake buttons: Minimap children by default, `opts.uiAddons` for `UIParent` children anchored to the map, and `opts.libdbicon` for a LibStub `"LibDBIcon-1.0"` fake with `objects` and a `RegisterCallback` that keeps the handler.

  Tests:
  - `"the container badge sits bottom left and collects the map's addon buttons"`: the badge is centred `CENTER`, `TOPLEFT`, `16, -164`; a Minimap child `"LibDBIcon10_A"` and a UIParent button anchored to `Minimap` are both collected; a Minimap child named `"MinimapZoomIn"` is not.
  - `"Addon buttons off gives the buttons back"`: `showContainer` false puts the buttons back on `Minimap` and hides the badge; true collects them again.
  - `"module off gives the buttons back"` uses `Checklist.toggle("minimap", false)`.
  - `"a new LibDBIcon button is collected"`: add an object and fire the kept callback, and it is collected.
  - `"the compartment button stays hidden"`: a fake `AddonCompartmentFrame:Show()` leaves it hidden.
- [ ] **Step 2: Run** `lua tests/run.lua`. Expected: the new tests FAIL.
- [ ] **Step 3: Implement** the wiring above, the default, the checkbox and the German texts.
- [ ] **Step 4: Update the docs:**
  - **README:** the bottom-left button gathers the addons' minimap buttons. A click opens them beside the map, a click elsewhere closes them. It is a setting, and with it off the buttons sit around the map as before.
  - **CHANGELOG:** one bullet.
  - **DEVELOPMENT:** the module row gets "Addon buttons", plus a container paragraph (sources, scans, what is remembered, the panel side).
  - **CHECKLIST:** a "Minimap Plan 4" section. Client APIs:
    - `GetChildren` / `GetObjectType` / `GetRegions` / `GetTexture`;
    - LibDBIcon `objects` / `LibDBIcon_IconCreated`;
    - `AddonCompartmentFrame`.

    In game:
    - AnotherLedger's and other addons' buttons are in the panel in alphabetical order, with no gold border;
    - clicks and tooltips work;
    - a click on a button, a second badge click and a click elsewhere each close the panel;
    - dragging does nothing;
    - with the map moved to the left screen edge, the panel opens right;
    - Round shape and a /reload;
    - Addon buttons off and the module off put the buttons back around the map, draggable;
    - no Lua error and no taint line.
  - **CLAUDE.md** status: Plan 4 built, client check pending.
- [ ] **Step 5: Run** `lua tests/run.lua` and `luacheck AnotherHUD`. Expected: all pass, no warnings.
- [ ] **Step 6: Commit** `feat: minimap addon container`.

### Task 4: Client check (the player)

The player runs the CHECKLIST "Minimap Plan 4" in-game items. The results go into that section, and the CLAUDE.md status line changes to "checked in the client".

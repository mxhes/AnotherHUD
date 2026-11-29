# Minimap Plan 3: Mail, Queue and Tracking Corners Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Blizzard's mail indicator, tracking button and group finder eye sit on the AnotherHUD map's corners in the badge look, keeping Blizzard's clicks, menus and tooltips.

**Architecture:** One generic part, `Map/Corner.lua`, takes a Blizzard frame: it remembers the frame's parent, anchors and size, re-parents it onto the map's elements frame, centres it on a corner, moves Blizzard's art regions into a hidden frame and draws a `Map/Badge.lua` badge as a child of the Blizzard frame (so the badge shows and hides with it). `Map/Minimap.lua` owns three corners (mail top left, queue top right, tracking bottom right; bottom left stays free for the Plan 4 container), queues every move through `ns.Combat.after("minimap:corners")` and re-queues it from `hooksecurefunc` on the frames' `SetParent` / `SetPoint`.

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), plain-Lua tests with fakes (`lua tests/run.lua`), luacheck, `tools/render_units.py` for glyph TGAs.

**Spec:** `docs/superpowers/specs/2026-11-28-minimap-design.md` ("Mail, tracking, queue", "Calls made after the builder check"); look `docs/mockups/7-minimap.html` (approved, `docs/mockups/APPROVED.md` section 7).

## Global Constraints

- Lua 5.1 code; luacheck clean; a WoW global the code reads goes in `.luacheckrc` `read_globals`.
- Combat lockdown: every re-parent / anchor / size / hide of a Blizzard frame runs through `ns.Combat.after`.
- Taint: never write to Blizzard tables (no fields set on Blizzard frames, no method replacement); `hooksecurefunc` only; hide Blizzard art by re-parenting it to a hidden frame.
- Texts through `ns.L` with German in `Locales/deDE.lua`; labels at most 24 characters, each with a tooltip.
- Look values in `Core/Theme.lua`.
- Every unconfirmed client API: `UNVERIFIED (check in client)` comment and a `docs/CHECKLIST.md` line.
- Docs in the same change (README player-facing without API names, DEVELOPMENT internals, CHECKLIST client checks, CHANGELOG one bullet).
- Player's decision 2026-11-29: the group finder eye (`QueueStatusButton`, its own Blizzard Edit Mode frame on Forever) is pinned to our top-right corner, not left to Blizzard's Edit Mode.
- Mockup values: corner badge diameter 20; square corners inset 16 px from the frame corner; round corners at 22 px for a 180 px map (on the rim; scales with the map size); symbols mail ✉ (gold), queue ◉ (light blue 0.45, 0.85, 1), tracking ⌖ (gold).

## Review Focus

1. Blizzard re-anchors the eye (its `UpdateDefaultAnchor` on Edit Mode / scale changes) or the tracking frame (`ResetFramePoints`): it snaps back to our corner, and in combat only after `PLAYER_REGEN_ENABLED`.
2. Module off, then on again: every Blizzard frame and every art region is back with its first parent, anchors and size; turning on again makes no second badge.
3. Shape or size changed: the corners move (round inset scales with the size), badges keep diameter 20.
4. A Blizzard frame missing on this client (nil `QueueStatusButton`, no `MinimapCluster.Tracking`): no error, that corner stays empty, the others work.
5. An element turned off: mail and tracking go into the hidden frame (Blizzard's later `Show` doesn't bring them back on screen); the eye goes back to Blizzard's place and look.

---

### Task 1: Corner rule, theme values and glyphs

**Files:**
- Modify: `AnotherHUD/Core/MinimapRules.lua`, `AnotherHUD/Core/Theme.lua`, `tools/render_units.py`, `docs/DEVELOPMENT.md` (art list)
- Create: `AnotherHUD/Media/Units/Mail.tga`, `Queue.tga`, `Tracking.tga` (generated)
- Test: `tests/test_minimap_rules.lua`

**Interfaces:**
- Produces: `MinimapRules.corner(slot, shape, size) -> x, y` (frame pixels from the frame's TOPLEFT, y downwards; slot `"mail"` top left, `"queue"` top right, `"container"` bottom left, `"tracking"` bottom right; nil for an unknown slot or a non-plain size); `Theme.sizes.minimap.cornerBadge = 20`, `cornerInset = 16`, `roundCorner = 22 / 180`; `Theme.colors.queue = { 0.45, 0.85, 1, 1 }`; `Theme.textures.mail`, `.queue`, `.tracking` (`Interface\AddOns\AnotherHUD\Media\Units\Mail` etc.).

- [ ] **Step 1: Write the failing test**

```lua
h.test("corner positions", function()
  local R = load().MinimapRules
  h.eq({ R.corner("mail", "Square", 180) }, { 16, 16 })
  h.eq({ R.corner("queue", "Square", 180) }, { 164, 16 })
  h.eq({ R.corner("container", "Square", 240) }, { 16, 224 })
  h.eq({ R.corner("tracking", "Round", 180) }, { 158, 158 })
  h.eq({ R.corner("mail", "Round", 240) }, { 29.333, 29.333 }) -- compare rounded to 3 places
  h.eq(R.corner("nonsense", "Square", 180), nil)
  h.eq(R.corner("mail", "Square", fakes.secret(180)), nil)
end)
```

(Round inset = `size * roundCorner`; the test rounds the round result to 3 decimals.)

- [ ] **Step 2:** Run `lua tests/run.lua`; expected: "corner positions" FAILS (corner is nil).
- [ ] **Step 3:** Implement `MinimapRules.corner` and the Theme values above.
- [ ] **Step 4:** Add `mail()`, `queue()`, `tracking()` to `tools/render_units.py` in the style of `calendar()` (white 32 x 32 glyphs tinted in code): an envelope (outline plus the flap V), a ring with a filled centre (◉), a crosshair circle with four ticks (⌖). Run it; open a preview of the three at 20 px on the badge and compare with the mockup symbols before going on.
- [ ] **Step 5:** `lua tests/run.lua` and `luacheck AnotherHUD` pass.
- [ ] **Step 6: Commit** `feat: minimap corner rule and corner glyphs`.

### Task 2: The corner part

**Files:**
- Create: `AnotherHUD/Map/Corner.lua` (`.toc` after `Map/Badge.lua`, before `Map/Minimap.lua`; DEVELOPMENT layout row)
- Modify: `AnotherHUD/Map/Badge.lua` (icon color)
- Test: `tests/test_minimap_corner.lua`

**Interfaces:**
- Consumes: `ns.Map.Badge` (`create(parent)`, `:layout(size, skin)`, `:setIcon(file)`).
- Produces:
  - `Badge:setIconColor(color)` — the icon tint used by `layout` (default `Theme.colors.gold`).
  - `ns.Map.Corner.new(def) -> corner`, `def = { get = fn() -> frame|nil, art = fn(frame) -> { region, ... }, icon = path, color = tbl|nil, onMoved = fn() }`.
  - `corner:take(parent, relTo, x, y, skin)`: no-op when `get()` is nil. First call remembers the frame's parent, all anchors (`GetNumPoints` / `GetPoint`) and size, hooks the frame's `SetParent` / `SetPoint` (calling `def.onMoved` unless `corner.busy`), creates the badge as a child of the frame with its mouse off. Every call: `SetParent(parent)`, `ClearAllPoints`, `SetPoint("CENTER", relTo, "TOPLEFT", x, -y)`, `SetSize(d, d)` with `d = cornerBadge`, art regions re-parented to `Corner.hidden` (each region's first parent remembered), badge laid out, shown. `corner.busy` is true during its own calls.
  - `corner:stash()`: the frame re-parented to `Corner.hidden` (Blizzard's later `Show` keeps it off screen).
  - `corner:release()`: frame and art back to their remembered parents, anchors and size; badge hidden. No-op before the first `take`.
  - `Corner.hidden`: one hidden frame shared by all corners.

- [ ] **Step 1: Write the failing tests** (`tests/test_minimap_corner.lua`, loading Util, Locale, Theme, Units/Parts/Ring, Map/Badge, Map/Corner with `fakes.client`):
  - "take puts the frame on the corner": after `take(host, host, 16, 16, skin)` the frame's parent is host, last point `{"SetPoint","CENTER",host,"TOPLEFT",16,-16}`, size 20 x 20, each art region's parent is `Corner.hidden`, the badge button's parent is the frame and its mouse is off, the badge icon is `def.icon`.
  - "release gives everything back": parent, the two original anchors, size 32 x 24 and the art parents are the originals; the badge is hidden.
  - "take twice makes one badge" (the frame's child count from the badge does not grow).
  - "Blizzard moving it calls onMoved, our own moves don't": `frame:SetPoint(...)` from outside → onMoved called once; `take` → not called.
  - "stash hides it in the hidden frame": parent is `Corner.hidden`.
  - "no frame, no error": `get` returns nil; `take`, `stash`, `release` do nothing.
  - Badge: "the icon color follows setIconColor" (`_color` of the icon equals `{0.45, 0.85, 1, 1}` after `setIconColor` + `layout`).
- [ ] **Step 2:** Tests fail (module missing).
- [ ] **Step 3:** Implement `Map/Corner.lua` and `Badge:setIconColor`. Anchors are remembered as the full `GetPoint(i)` tuples; size from `GetWidth` / `GetHeight`. Nothing is stored on the Blizzard frame itself (the corner object keeps all state).
- [ ] **Step 4:** Tests and luacheck pass.
- [ ] **Step 5: Commit** `feat: minimap corner part`.

### Task 3: Mail, queue and tracking on the map

**Files:**
- Modify: `AnotherHUD/Map/Minimap.lua`, `AnotherHUD/Locales/deDE.lua`, `.luacheckrc` (`QueueStatusButton`), `README.md`, `CHANGELOG.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `CLAUDE.md` (status)
- Test: `tests/test_minimap.lua`

**Interfaces:**
- Consumes: `MinimapRules.corner`, `ns.Map.Corner`, Theme values from Task 1.
- Produces: `spec.corners = { mail = corner, queue = corner, tracking = corner }`; settings `showMail`, `showQueue`, `showTracking` (default true) in the Elements section.

The three Blizzard frames (from Blizzard's camelot source, `UNVERIFIED (check in client)` on Forever):
- mail: `MinimapCluster.IndicatorFrame.MailFrame`, art `{ MailFrame.MailIcon }`; Blizzard shows it only with unread mail.
- tracking: `MinimapCluster.Tracking`, art `{ Tracking.Background, Tracking.Button.StateTexture, Tracking.Button.AddTexture }`; we `Show()` it while taken (its XML starts hidden).
- queue: `QueueStatusButton` (Edit Mode system "group finder"), art `{ QueueStatusButton.Eye, QueueStatusButton.Highlight }`, icon color `Theme.colors.queue`; Blizzard shows it only while queued.

- [ ] **Step 1: Write the failing tests** (extend `withMap`'s fakes: `cluster.IndicatorFrame.MailFrame` with `MailIcon`, `cluster.Tracking` with `Background` and `Button{StateTexture, AddTexture}`, global `QueueStatusButton` with `Eye`, `Highlight`; all with two anchors and their own size):
  - "mail, queue and tracking sit on the corners": square 180 → mail CENTER at TOPLEFT (16, -16), queue (164, -16), tracking (164, -164), each parented to `spec.elements`, art in `Corner.hidden`.
  - "round corners sit on the rim and follow the size": Round, size 240 → mail at (29.333, -29.333) (rounded), badges still 20 wide.
  - "Blizzard moving the eye puts it back": `QueueStatusButton:SetPoint("CENTER", Minimap, "TOPRIGHT", 0, 0)` → our corner again; in combat → unchanged until `PLAYER_REGEN_ENABLED`.
  - "each corner can be turned off": `showMail` false → mail frame parent `Corner.hidden`; `showTracking` false → same; `showQueue` false → the eye back on its original parent and anchors.
  - "module off gives Blizzard its buttons back, on again takes them once": via `Checklist.toggle`; originals restored; after toggling on, one badge per frame.
  - "a missing Blizzard button leaves its corner empty": no `QueueStatusButton`, no `cluster.Tracking` → no error, mail still placed.
- [ ] **Step 2:** Tests fail.
- [ ] **Step 3:** Implement in `Map/Minimap.lua`: create the three corners in `create` (their `onMoved` re-queues `placeCorners(spec)`); `placeCorners(spec)` under `ns.Combat.after("minimap:corners")`: module off → `release()` all; else per corner by its option `take(spec.elements, spec.frame, MinimapRules.corner(slot, shape, size))` (tracking also `Show()`), off → `stash()` (mail, tracking) or `release()` (queue). Call it from `apply`, `PLAYER_ENTERING_WORLD`, and `onEditMode`. Settings: `checkbox("showMail", "Mail", "Show the mail sign on the map when you have mail.")`, `checkbox("showQueue", "Group finder", "Show the group finder eye on the map's corner while you are queued.")`, `checkbox("showTracking", "Tracking", "Show the tracking button on the map.")`; German: "Post" / "Zeigt das Briefsymbol auf der Karte, wenn du Post hast.", "Gruppensuche" / "Zeigt das Auge der Gruppensuche an der Kartenecke, solange du angemeldet bist.", "Verfolgung" / "Zeigt den Verfolgungsknopf auf der Karte.".
- [ ] **Step 4:** Docs: README Minimap paragraph (mail top left when you have mail, group finder eye top right while queued, tracking bottom right, each a setting; the container comes next), CHANGELOG one bullet, DEVELOPMENT (Corner part, Minimap section: corners, hooks, off behaviour), CHECKLIST "Minimap Plan 3" section (the three frame paths and their art keys; the eye's Edit Mode re-anchor; in game: mail sign appears with new mail and its tooltip works; tracking menu opens and works; queueing shows the eye, its menu and tooltip work, accepting a dungeon works, no blocked action; Edit Mode open / close and a layout switch keep all three on the corners; each setting; module off and /reload gives Blizzard's back), CLAUDE.md status.
- [ ] **Step 5:** Tests and luacheck pass.
- [ ] **Step 6: Commit** `feat: minimap mail, queue and tracking corners`.

### Task 4: Client check (the player)

The CHECKLIST "Minimap Plan 3" section in the game; results written there.

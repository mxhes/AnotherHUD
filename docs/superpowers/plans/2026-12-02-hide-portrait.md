# Hide the Portrait Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A per-frame "Show portrait" checkbox on every unit frame; with it off the bars fill the frame and the level / role / crown move onto the bars; plus per-frame Show level / Show role icon / Show leader crown.

**Architecture:** `UnitLayout.frame` gets `portrait = false` (no `L.ring`, bars edge to edge, inline spots `L.inlineLevel`, `L.roleGlyph`, crown on the top edge) and a separate `crown` switch. Parts read `L` and hide what is missing. The level and role glyph go into the name font string as one `SetFormattedText` (prefix format + `%s` name), so secret names and levels never meet string math, and justification / truncation work in both mirror directions.

**Tech Stack:** Lua 5.1 (WoW Forever, Interface 16001), plain-Lua tests (`lua tests/run.lua`), luacheck.

**Spec:** `docs/superpowers/specs/2026-12-02-hide-portrait-design.md`; mockup `docs/mockups/9-no-portrait.html` (APPROVED.md section 9).

## Global Constraints

- Lua 5.1 code (no `goto`, `//`, `table.unpack`).
- Secret values: name, level, classification, role, leader may be secret. Never compare / concatenate / compute on them; pass to `SetText` / `SetFormattedText`. Classification and role are read only when plain (`Util.isSecret`); secret = normal / no role.
- Secure frame work only inside `ns.Combat.after` (layout already is).
- Options: default in the settings builder, label <= 24 characters, tooltip, German in `Locales/deDE.lua`.
- New defaults are all `true`: existing profiles look unchanged.
- Level only on frames with a badge today (Player, Target, Focus, Boss). No level for Pet, Target of Target, Party.
- Run `lua tests/run.lua` and `luacheck AnotherHUD` after every task; both clean.
- Branch `feat/hide-portrait`; commits `feat:` / `docs:` with the attribution line from the session.

## Review Focus

1. Role or leader changes in a party while the portrait is off: the inline role glyph must update (today `PLAYER_ROLES_ASSIGNED` / `PARTY_LEADER_CHANGED` only refresh the Role part). Test in Task 5.
2. "Show name" off with the portrait off and Show level on: the level must still show (alone, no trailing name). Test in Task 4.
3. Toggling Show portrait in Edit Mode while the sample shows: the sample must redraw with the new prefix and no leftover ring / badge. Test in Task 5.
4. A secret level or secret classification with the portrait off: no Lua error, level passed through, normal color. Test in Task 3 and Task 5.
5. Attached resource bar with the portrait off: spans the full frame width (x 0, w = frame width), not inset on one side. Test in Task 2.

---

### Task 1: Settings for portrait, level, role icon and crown

**Files:**
- Modify: `AnotherHUD/Units/Settings.lua` (Size, Text builders; `Settings.build` opts)
- Modify: `AnotherHUD/Units/Player.lua`, `Target.lua`, `Focus.lua`, `Boss.lua` (`parts`: add `level = true`)
- Modify: `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_unit_settings.lua`

**Interfaces:**
- Produces option keys (read with `Options.get(id, key)`): `showPortrait` (modules with `portrait`), `showLevel` (with `level`), `showRole`, `showLeader` (with `roles`). All default `true`.

- [ ] **Step 1: Write the failing tests**

```lua
h.test("show portrait sits above portrait scale", function()
  local settings, defaults = load().Units.Settings.build({ "Size", portrait = true }, {})
  local keys = {}
  for _, c in ipairs(settings[1].controls) do keys[#keys + 1] = c.key end
  h.eq(keys, { "width", "height", "showPortrait", "portraitScale" })
  h.eq(defaults.showPortrait, true)
end)

h.test("show level only with level, role and crown only with roles", function()
  local S = load().Units.Settings
  local set = keys((S.build({ "Text" }, {})))
  h.eq(set.showLevel, nil); h.eq(set.showRole, nil); h.eq(set.showLeader, nil)
  local settings, defaults = S.build({ "Text", level = true }, {})
  set = keys(settings)
  h.eq(set.showLevel.type, "checkbox"); h.eq(defaults.showLevel, true)
  settings, defaults = S.build({ "Text", "Group", roles = true }, {})
  set = keys(settings)
  h.eq(set.showRole.type, "checkbox"); h.eq(set.showLeader.type, "checkbox")
  h.eq(defaults.showRole, true); h.eq(defaults.showLeader, true)
end)

h.test("new labels fit and are translated", function()
  local ns = load("deDE")
  for _, label in ipairs({ "Show portrait", "Show level", "Show role icon", "Show leader crown" }) do
    h.eq(#label <= 24, true, label)
    h.eq(ns.L[label] ~= label, true, label .. " has German")
  end
end)
```

(Check how the existing tests read `ns.L` for German and match it.)

- [ ] **Step 2: Run** `lua tests/run.lua` and expect these three to FAIL.

- [ ] **Step 3: Implement**

- Size builder, when `opts.portrait`: `d.showPortrait = true` and `checkbox("showPortrait", "Show portrait", "Show the round portrait. Off: the bars fill the frame.")` placed before the `portraitScale` slider.
- Text builder, after `showName`: when `opts.level`: `showLevel` = `checkbox("showLevel", "Show level", "Show the unit's level.")`; when `opts.roles`: `showRole` = `"Show role icon"` / `"Show the role icon (tank, healer, damage)."`, `showLeader` = `"Show leader crown"` / `"Show a crown on the group leader."`.
- `Settings.build`: `opts.level = parts.level`. Update the header comment listing the hash fields.
- `parts` in Player, Target, Focus, Boss: add `level = true`.
- deDE: `"Porträt anzeigen"`, `"Rundes Porträt anzeigen. Aus: die Leisten füllen den Rahmen."`, `"Stufe anzeigen"`, `"Die Stufe der Einheit anzeigen."`, `"Rollensymbol anzeigen"`, `"Das Rollensymbol anzeigen (Tank, Heiler, Schaden)."`, `"Anführerkrone anzeigen"`, `"Eine Krone am Gruppenanführer anzeigen."`.

- [ ] **Step 4: Run** `lua tests/run.lua` (all PASS) and `luacheck AnotherHUD` (clean).

- [ ] **Step 5: Commit** `feat: settings to hide the portrait, level, role icon and crown`.

---

### Task 2: Layout without the ring

**Files:**
- Modify: `AnotherHUD/Core/UnitLayout.lua` (`UnitLayout.frame`)
- Modify: `AnotherHUD/Core/Resource.lua` (`Resource.attached`)
- Modify: `AnotherHUD/Units/Base.lua` (`Base.applyFrame`: pass `crown`)
- Test: `tests/test_unit_layout.lua`, `tests/test_resource_rules.lua`

**Interfaces:**
- `UnitLayout.frame(o)`: new `o.portrait` (`false` = no ring; anything else = as today), new `o.crown` (crown spot; today the crown came with `o.role`). Returns, with `portrait == false`: `L.ring = nil`, `L.badge = nil`, `L.role = nil`, `L.bars = { left = edge + 1, right = w - edge - 1 }`, `L.inlineLevel = true` when `o.badge`, `L.roleGlyph = true` when `o.role`, `L.crown = { size = S.crown, cx = (mirror and w - (edge + 5 + S.crown / 2)) or (edge + 5 + S.crown / 2), top = -round(S.crown / 2) }` when `o.crown`, `L.below` from the same formula with `dia = 0` (that gives 8). With the portrait on, `L.crown` only when `o.crown` (same values as today), `L.inlineLevel` / `L.roleGlyph` nil.
- `Resource.attached(L)`: `x = 0`, `w = L.w` when `L.ring` is nil; otherwise as today.

- [ ] **Step 1: Write the failing tests** (test_unit_layout.lua; update the existing party test to pass `crown = true` where it expects a crown)

```lua
h.test("no portrait: bars edge to edge, inline spots", function()
  local UL = load().UnitLayout
  local L = UL.frame({ w = 200, h = 60, powerH = 15, edge = 4, badge = 18, portrait = false })
  h.eq(L.ring, nil); h.eq(L.badge, nil)
  h.eq(L.bars.left, 5); h.eq(L.bars.right, 195)
  h.eq(L.inlineLevel, true)
  h.eq(L.below, 8)
  L = UL.frame({ w = 200, h = 60, powerH = 15, edge = 4, mirror = true, portrait = false })
  h.eq(L.bars.left, 5); h.eq(L.bars.right, 195)
  h.eq(L.inlineLevel, nil)
end)

h.test("no portrait party: role glyph and crown on the top edge", function()
  local UL = load().UnitLayout
  local L = UL.frame({ w = 160, h = 40, powerH = 5, edge = 4, role = true, crown = true, portrait = false })
  h.eq(L.role, nil); h.eq(L.roleGlyph, true)
  h.eq(L.crown, { size = 12, cx = 4 + 5 + 6, top = -6 })
  L = UL.frame({ w = 160, h = 40, powerH = 5, edge = 4, role = true, portrait = false })
  h.eq(L.crown, nil)
  L = UL.frame({ w = 160, h = 40, powerH = 5, portraitScale = 92, edge = 4, role = true })
  h.eq(L.crown, nil, "crown only with o.crown")
  h.eq(L.roleGlyph, nil)
end)
```

test_resource_rules.lua:

```lua
h.test("attached spans the whole frame without a portrait", function()
  local ns = load()
  local L = ns.UnitLayout.frame({ w = 200, h = 60, powerH = 15, edge = 1, portrait = false })
  h.eq(ns.Resource.attached(L), { x = 0, w = 200, h = 18 })
end)
```

- [ ] **Step 2: Run** `lua tests/run.lua`; expect the new tests (and the updated party test) to FAIL.

- [ ] **Step 3: Implement** the `Interfaces` above in `UnitLayout.frame` and `Resource.attached`; update their header comments (the `o = {...}` list). In `Base.applyFrame` add `crown = frame.role and true or nil` next to `role`, so the crown keeps showing until Task 5 wires the options.

- [ ] **Step 4: Run** tests and luacheck; all PASS / clean.

- [ ] **Step 5: Commit** `feat: unit frame layout without the portrait ring`.

---

### Task 3: Level and role prefix texts

**Files:**
- Modify: `AnotherHUD/Core/UnitText.lua`
- Test: `tests/test_unit_rules.lua`

**Interfaces:**
- `UnitText.levelPrefix(level, classification, colors) -> fmt, args`: `colors` is a palette (`Theme.colorsOf(skin)`, has `gold`, `hint`). Builds on `UnitText.level(level)`. Color: level "??" (no level, <= 0) -> `colors.gold`, no plus; `"elite"` / `"worldboss"` -> gold with `"+"`; `"rare"` -> `Theme.unitColors.rare`; `"rareelite"` -> rare with a gold `"+"`; anything else, nil or secret -> `colors.hint`. Shape: `"|cff" .. hex(col) .. levelFmt .. "|r"` then, for a plus, `"|cff" .. hex(gold) .. "+|r"`, then one space. Use `Theme.colorToHex`.
- `UnitText.roleGlyph(file) -> string`: `"|T" .. file .. ":0|t "`; `""` for nil.

- [ ] **Step 1: Write the failing tests**

```lua
h.test("level prefix colors by classification", function()
  local ns = load()
  local T, UT = ns.Theme, ns.UnitText
  local c = T.colorsOf(T.skins.modern)
  local hex = T.colorToHex
  local fmt, args = UT.levelPrefix(80, "normal", c)
  h.eq(fmt, "|cff" .. hex(c.hint) .. "%d|r "); h.eq(args, { 80 })
  fmt = UT.levelPrefix(82, "elite", c)
  h.eq(fmt, "|cff" .. hex(c.gold) .. "%d|r|cff" .. hex(c.gold) .. "+|r ")
  fmt = UT.levelPrefix(61, "rare", c)
  h.eq(fmt, "|cff" .. hex(T.unitColors.rare) .. "%d|r ")
  fmt = UT.levelPrefix(63, "rareelite", c)
  h.eq(fmt, "|cff" .. hex(T.unitColors.rare) .. "%d|r|cff" .. hex(c.gold) .. "+|r ")
  fmt, args = UT.levelPrefix(-1, "worldboss", c)
  h.eq(fmt, "|cff" .. hex(c.gold) .. "%s|r "); h.eq(args, { "??" })
end)

h.test("level prefix passes secrets through", function()
  local ns = load()
  local c = ns.Theme.colorsOf(ns.Theme.skins.classic)
  local lvl = fakes.secret(1)
  local fmt, args = ns.UnitText.levelPrefix(lvl, fakes.secret(2), c)
  h.eq(fmt, "|cff" .. ns.Theme.colorToHex(c.hint) .. "%d|r ")
  h.eq(rawequal(args[1], lvl), true)
end)

h.test("role glyph escape", function()
  local UT = load().UnitText
  h.eq(UT.roleGlyph("X\\Tank"), "|TX\\Tank:0|t ")
  h.eq(UT.roleGlyph(nil), "")
end)
```

(Match the file's own `load` / `fakes` setup; add `Core/UnitColor.lua` only if needed.)

- [ ] **Step 2: Run** tests; expect FAIL (functions missing).
- [ ] **Step 3: Implement** both functions as in `Interfaces`.
- [ ] **Step 4: Run** tests and luacheck; PASS / clean.
- [ ] **Step 5: Commit** `feat: level and role prefix texts for frames without a portrait`.

---

### Task 4: Parts follow the layout

**Files:**
- Modify: `AnotherHUD/Units/Parts/Ring.lua` (`Ring:layout`)
- Modify: `AnotherHUD/Units/Parts/Bars.lua` (`Bars:layout`, `Bars:setTexts`, new `Bars:setPrefix`)
- Test: `tests/test_unit_parts.lua`

**Interfaces:**
- `Ring:layout(L, opts)`: `L.ring` nil -> `self.frame:Hide()` and return (badge goes with it); else `self.frame:Show()` and as today.
- `Bars:setPrefix(fmt, args)`: stores the prefix (`""` / `{}` clears) and redraws the name. `Bars:setTexts(name, ...)` stores `name` and redraws the name. Redraw: prefix empty -> `name:SetText(name)` (as today); prefix set and Show name on -> `name:SetFormattedText(prefix .. "%s", prefixArgs..., name)`; prefix set and Show name off -> `SetFormattedText(prefix, prefixArgs...)` and the font string stays shown. Show name off and no prefix -> hidden (as today). `Bars:layout` keeps `opts.showName` on self for this.
- Role part needs no change: it already hides the badge without `L.role` and places `L.crown` wherever it is.

- [ ] **Step 1: Write the failing tests**

```lua
h.test("ring hides without L.ring", function()
  withClient(function(ns)
    local ring = ns.Units.Parts.Ring.create(fakes.frame())
    ring:layout(player(ns, { portrait = false }), {})
    h.eq(ring.frame:IsShown(), false)
    ring:layout(player(ns), {})
    h.eq(ring.frame:IsShown(), true)
  end)
end)

h.test("name prefix: level before a secret name, alone without the name", function()
  withClient(function(ns)
    local bars = ns.Units.Parts.Bars.create(fakes.frame())
    bars:layout(player(ns, { portrait = false }), { texture = "Smooth", fontSize = 11, showName = true })
    local name, lvl = fakes.secret(1), fakes.secret(2)
    bars:setPrefix("|cffaaaaaa%d|r ", { lvl })
    bars:setTexts(name, "", {}, "", {})
    h.eq(bars.name._fmt, "|cffaaaaaa%d|r %s")
    h.eq(rawequal(bars.name._args[1], lvl) and rawequal(bars.name._args[2], name), true)
    bars:layout(player(ns, { portrait = false }), { texture = "Smooth", fontSize = 11, showName = false })
    bars:setTexts(name, "", {}, "", {})
    h.eq(bars.name._fmt, "|cffaaaaaa%d|r ")
    h.eq(bars.name:IsShown(), true)
    bars:setPrefix("", {})
    h.eq(bars.name:IsShown(), false)
    bars:layout(player(ns), { texture = "Smooth", fontSize = 11, showName = true })
    bars:setTexts("Boar", "", {}, "", {})
    h.eq(bars.name:GetText(), "Boar")
  end)
end)
```

(Check how `fakes` records `SetFormattedText` (`_fmt`, `_args`) and whether `SetText` clears them; adjust field names to the fake.)

- [ ] **Step 2: Run** tests; expect FAIL.
- [ ] **Step 3: Implement** as in `Interfaces`. Add an `UNVERIFIED (check in client)` comment on the prefixed `SetFormattedText` (a secret `%s` name after a color code / `|T` escape).
- [ ] **Step 4: Run** tests and luacheck; PASS / clean.
- [ ] **Step 5: Commit** `feat: unit frame parts without the portrait`.

---

### Task 5: Wire options into the frames, docs

**Files:**
- Modify: `AnotherHUD/Units/Base.lua` (`Base.applyFrame`, `Base.update`, `memberSample`, `sample`, the `ROLE` event branch)
- Modify: `README.md` (Unit frames), `docs/DEVELOPMENT.md` (unit layout / parts notes), `docs/CHECKLIST.md` (new section), `CHANGELOG.md` (Unreleased)
- Test: `tests/test_unit_base.lua`

**Interfaces:**
- Consumes Task 1 keys, Task 2 `o.portrait` / `o.crown` / `L.inlineLevel` / `L.roleGlyph`, Task 3 `UnitText.levelPrefix` / `roleGlyph`, Task 4 `Bars:setPrefix`.
- `Base.applyFrame`: `UnitLayout.frame{ ..., portrait = opt(frame, "showPortrait") ~= false, badge = (frame.badge and opt(frame, "showLevel") ~= false) and frame.badge or nil, role = frame.role and opt(frame, "showRole") ~= false or nil, crown = frame.role and opt(frame, "showLeader") ~= false or nil }`.
- New local `setPrefix(frame, level, classification)`: builds `UnitText.roleGlyph(L.roleGlyph and frame.role and frame.role.glyphFile)` .. `levelPrefix(...)` (level part only when `L.inlineLevel`), joining the arg lists, and calls `frame.bars:setPrefix`. Called in `Base.update` (full update, after `frame.role:setUnit`; with `""` when the unit is gone), in `memberSample` (`s.level`, `s.classification`), and in `sample` (`UnitLevel("player")`, nil). The palette is `ns.Theme.colorsOf(skinOf(frame))`.
- `ROLE` event branch: after `frame.role:setUnit`, when `frame.L and frame.L.roleGlyph`, call `setPrefix` again with the last level / classification (keep them on the frame from the full update as plain pass-through values, e.g. `frame.levelArg`, `frame.classArg`; never compare them).

- [ ] **Step 1: Write the failing tests**

```lua
h.test("portrait off: no ring, level before the name", function()
  withUnits({}, { target = { exists = true, name = "Hogger", health = 50, healthMax = 100,
    level = 82, classification = "elite" } }, function(ns)
    local frame = make(ns, define(ns, "target", { showPortrait = false }))
    ns.Units.Base.update(frame)
    h.eq(frame.ring.frame:IsShown(), false)
    h.eq(frame.L.bars.left, frame.L.w - frame.L.bars.right)
    h.eq(frame.bars.name._args[1], 82)
    h.eq(frame.bars.name._args[2], "Hogger")
  end)
end)

h.test("show level off hides the badge and the inline level", function()
  withUnits({}, { target = { exists = true, name = "Hogger", health = 50, healthMax = 100, level = 82 } },
    function(ns)
      local frame = make(ns, define(ns, "target", { showLevel = false }))
      ns.Units.Base.update(frame)
      h.eq(frame.ring.badge:IsShown(), false)
      ns.DB.profile().modules.target.showPortrait = false
      ns.Units.Base.applyFrame(frame)
      h.eq(frame.bars.name:GetText(), "Hogger", "plain name, no prefix")
    end)
end)

h.test("portrait off party: role glyph follows role events, crown on the edge", function()
  -- member(...) with role = true, unit party1 role TANK, leader; showPortrait = false.
  -- After update: frame.bars.name._fmt starts with "|T" .. ns.Theme.textures.role.TANK.
  -- Change the fake role to HEALER, fire PLAYER_ROLES_ASSIGNED: the fmt now carries the HEALER file.
  -- frame.role.crown shown; its TOP point at (4 + 5 + 6, 6) for the Classic edge; frame.role.badge hidden.
  -- showLeader = false + applyFrame: crown hidden; showRole = false: no "|T" in the fmt.
end)

h.test("edit mode sample redraws when show portrait flips", function()
  -- define target, editModeFrame(frame, true): ring shown, name without prefix.
  -- set showPortrait = false, applyFrame: ring hidden, name fmt carries the player level.
end)
```

(Write the last two out in full in the file's style; use the existing `member` helper and the fake unit map fields `role` / `leader` as other party tests do.)

- [ ] **Step 2: Run** tests; expect FAIL.
- [ ] **Step 3: Implement** as in `Interfaces`.
- [ ] **Step 4: Run** tests and luacheck; PASS / clean.
- [ ] **Step 5: Docs**
  - `README.md`, Unit frames: one paragraph: every unit frame can hide its portrait in Edit Mode; the bars then fill the frame, the level shows before the name (amber "+" for elites, silver for rares), on Party the role icon before the name and the crown on the top edge; Show level / Show role icon / Show leader crown turn those off. No API names, paths or pixel sizes.
  - `docs/DEVELOPMENT.md`: in the unit layout / parts notes, `o.portrait`, `o.crown`, `L.inlineLevel`, `L.roleGlyph`, the name prefix (`Bars:setPrefix`, one `SetFormattedText`), `Resource.attached` full width without a ring.
  - `docs/CHECKLIST.md`, new section "Frames without a portrait": portrait off on each of the seven frames in each skin, bars fill the frame, no ring leftovers; elite / rare / rare elite / boss levels in the approved colors; a secret name in an instance shows with the level before it (prefixed `SetFormattedText`, UNVERIFIED); party role glyph and crown, role change and leader change update; the three show / hide checkboxes with the portrait on and off; resource bar full width under a Player without portrait; no Lua error toggling in Edit Mode.
  - `CHANGELOG.md` Unreleased: `- Unit frames: "Show portrait" per frame; without it the bars fill the frame and the level, role icon and leader crown move onto the bar. New "Show level", "Show role icon" and "Show leader crown" options.`
  - `CLAUDE.md` Status line: add "Hide portrait option built 2026-12-02, not yet checked in the client."
- [ ] **Step 6: Run** `lua tests/run.lua` (the checklist test reads CHECKLIST.md) and luacheck.
- [ ] **Step 7: Commit** `feat: hide the portrait per unit frame`, then open the PR to `main` with `gh`.

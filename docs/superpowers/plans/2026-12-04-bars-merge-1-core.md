# Bars merge, Plan 1: core merge Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** AnotherHUD's core gains everything AnotherBars' bar code will read from it (Theme parts, bar skin entries, media, `Util.plain`), with the unit frames' look unchanged. No bar code yet.

**Architecture:** AnotherHUD's core files win. A comparison of the two cores (2026-12-04, loading both `Theme.lua` files and walking the tables) found: Combat and Locale are identical. AnotherHUD's Options and Modules are supersets. AnotherHUD's `EditMode/System.lua` already attaches by `{ name, index, indexEnum }`, so Plan 2 rewrites the bar specs' `system = { index = "MainBar" }` as `{ name = "ActionBar", index = "MainBar", indexEnum = "EditModeActionBarSystemIndices" }`, and System needs no change. What is left is Theme (missing bar parts, a different Blizzard skin and palette), media and `Util.plain`. The bars' differing Blizzard skin goes into its own table, `Theme.barSkins`, read through `Theme.barSkin(id)`, so `Theme.skins` (unit frames) stays untouched.

**Tech Stack:** Lua 5.1, plain-Lua test harness (`lua tests/run.lua`), luacheck.

**Spec:** `docs/superpowers/specs/2026-12-04-bars-merge-design.md`

## Global Constraints

- Lua 5.1 only (no `goto`, `//`, `table.unpack`); `lua tests/run.lua` and `luacheck AnotherHUD` pass after every task.
- No unit frame look change: every existing value in `Theme.skins`, `Theme.palettes.*`, `Theme.colors` and `Theme.textures` stays as it is. Only new keys are added.
- The bars' values are AnotherBars v0.1.0's (`D:\GitRepos\AnotherBars\AnotherBars\Core\Theme.lua`), with texture paths `Interface\\AddOns\\AnotherHUD\\...`.
- Edit Lua with the Write / Edit tools (backslashes in paths); scripted edits via a Python file.
- Commits `feat:` / `refactor:` / `docs:`, one-line summary plus a short body, ending with the Co-Authored-By line. Branch `feat/bars-merge`.

## Review Focus

1. A bar skin must not leak into the unit frames: `Theme.barSkin("blizzard")` returns its own table, and changing it must not change `Theme.skins.blizzard` (test in Task 1).
2. An unknown skin id passed to `Theme.barSkin` (a removed skin, nil) gives nil, not an error, so Plan 2's Look can fall back (test in Task 1).
3. `Theme.ringWedge` with nil, 0, 13 or 2.7 slots gives a file that exists (clamped 1..12, floored) (test in Task 1).
4. Added palette keys (`glow`, `hoverFill`) must exist in every palette, so a bar drawn in any skin finds them (test in Task 1).
5. `Util.plain` with a secret value gives nil and never compares it (test in Task 2).

---

### Task 1: Theme bar parts, bar skins and media

**Files:**
- Modify: `AnotherHUD/Core/Theme.lua` (`Theme.textures` ~line 10, `Theme.colors` ~133, palettes ~370-410, after `Theme.skinChoices` ~434)
- Create (copied byte for byte from `D:\GitRepos\AnotherBars\AnotherBars\Media\`): `AnotherHUD/Media/Glow/Halo.tga`, `AnotherHUD/Media/Rings/Band.tga`, `Line.tga`, `Wedge1.tga` .. `Wedge12.tga`
- Create (copied, output path `AnotherBars` → `AnotherHUD` in the docstring and in `os.path.join(root, ...)`): `tools/render_glow.py`, `tools/render_rings.py`
- Modify: `docs/DEVELOPMENT.md` (Theme section: bar parts, `Theme.barSkins` / `barSkin`; media layout: `Media/Glow`, `Media/Rings`)
- Test: `tests/test_theme.lua`

**Interfaces:**
- Produces (for Plan 2's Look / Skin / rings code):
  - `Theme.textures.halo` (the proc glow, `...\\AnotherHUD\\Media\\Glow\\Halo`; AnotherBars called it `textures.glow`, which AnotherHUD already uses for something else), `Theme.textures.ringBand`, `Theme.textures.ringLine` (`...\\Media\\Rings\\Band` / `Line`), `Theme.textures.unknownIcon = 134400`. The bars' `textures.disc` is AnotherHUD's existing `Media/Units/Disc` (same file, md5 checked).
  - `Theme.atlas`, `Theme.button`, `Theme.rings`: copied verbatim from AnotherBars' Theme.
  - `Theme.ringWedge(n) -> string`: `...\\AnotherHUD\\Media\\Rings\\Wedge<n>`, n floored and clamped to 1..12 (nil → 1).
  - `glow` and `hoverFill` in every palette: leather `glow = {1.00, 0.82, 0.20, 1}`, `hoverFill = {1, 0.90, 0.59, 0.16}` (in `Theme.colors`); Polaris hexes `glow = "e6ba66"`, `hoverFill = "80d1ff"`; Blizzard hexes `glow = "ffd100"`, `hoverFill = "ffd100"`. Alpha comes from leather (glow 1, hoverFill 0.16).
  - `Theme.palettes.blizzardBars`: the Blizzard palette with `buttonEdge` from hex `"8c6b3e"` and `panelTint[4] = 0.92` (AnotherBars v0.1.0), everything else as `Theme.palettes.blizzard`.
  - `Theme.barSkins = { blizzard = { native = true, border = "native", buttons = "flat", lines = "plain", ringShades = { 0.35, 1, 1 }, palette = "blizzardBars" } }`: what the bars draw differently from `Theme.skins[id]`.
  - `Theme.barSkin(id) -> table|nil`: a new table each call, a shallow copy of `Theme.skins[id]` with `Theme.barSkins[id]` laid over it; nil for an unknown id.

- [ ] **Step 1: Write the failing tests** in `tests/test_theme.lua`

```lua
h.test("bar parts: textures, wedge, atlas, button, rings", function()
  local Theme = load().Theme
  h.eq(Theme.textures.halo, "Interface\\AddOns\\AnotherHUD\\Media\\Glow\\Halo")
  h.eq(Theme.textures.ringBand, "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Band")
  h.eq(Theme.textures.ringLine, "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Line")
  h.eq(Theme.textures.unknownIcon, 134400)
  h.eq(Theme.textures.glow, "Interface\\AddOns\\AnotherHUD\\Media\\Units\\Glow") -- unit frames' own, unchanged
  h.eq(Theme.ringWedge(5), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge5")
  h.eq(Theme.ringWedge(nil), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge1")
  h.eq(Theme.ringWedge(0), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge1")
  h.eq(Theme.ringWedge(13), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge12")
  h.eq(Theme.ringWedge(2.7), "Interface\\AddOns\\AnotherHUD\\Media\\Rings\\Wedge2")
  h.eq(Theme.atlas.procLoop, "UI-HUD-ActionBar-Proc-Loop-Flipbook")
  h.eq(Theme.button.glow.slice, 24)
  h.eq(Theme.button.procFlipbook.frames, 30)
  h.eq(Theme.rings.maxSlots, 12)
  h.eq(Theme.rings.tapTime, 0.25)
end)

h.test("bar media files exist", function()
  local files = { "Media/Glow/Halo.tga", "Media/Rings/Band.tga", "Media/Rings/Line.tga" }
  for i = 1, 12 do files[#files + 1] = "Media/Rings/Wedge" .. i .. ".tga" end
  for _, path in ipairs(files) do
    local f = io.open("AnotherHUD/" .. path, "rb")
    h.eq(f ~= nil, true, path)
    if f then f:close() end
  end
end)

h.test("every palette has glow and hoverFill", function()
  local Theme = load().Theme
  for name, p in pairs(Theme.palettes) do
    h.eq(type(p.glow), "table", name .. ".glow")
    h.eq(type(p.hoverFill), "table", name .. ".hoverFill")
  end
  h.eq(Theme.colors.glow, { 1.00, 0.82, 0.20, 1 })
  h.eq(Theme.colors.hoverFill, { 1, 0.90, 0.59, 0.16 })
  h.eq(Theme.palettes.polaris.hoverFill[4], 0.16)
end)

h.test("blizzardBars: bronze button edge, 0.92 panel; unit Blizzard palette unchanged", function()
  local Theme = load().Theme
  local r, g, b = Theme.hexToRGB("8c6b3e")
  local bars, units = Theme.palettes.blizzardBars, Theme.palettes.blizzard
  h.eq({ bars.buttonEdge[1], bars.buttonEdge[2], bars.buttonEdge[3] }, { r, g, b })
  h.eq(bars.panelTint[4], 0.92)
  r, g, b = Theme.hexToRGB("c9a24a")
  h.eq({ units.buttonEdge[1], units.buttonEdge[2], units.buttonEdge[3] }, { r, g, b })
  h.eq(units.panelTint[4], 1)
  h.eq(bars.gold, units.gold)
  h.eq(bars ~= units, true)
end)

h.test("barSkin: Blizzard native for the bars, others as the unit skins", function()
  local Theme = load().Theme
  local bz = Theme.barSkin("blizzard")
  h.eq(bz.native, true)
  h.eq(bz.border, "native")
  h.eq(bz.buttons, "flat")
  h.eq(bz.lines, "plain")
  h.eq(bz.ringShades, { 0.35, 1, 1 })
  h.eq(bz.palette, "blizzardBars")
  h.eq(bz.label, "Blizzard")
  h.eq(Theme.skins.blizzard.border, "round")
  h.eq(Theme.skins.blizzard.native, nil)
  bz.border = "changed"
  h.eq(Theme.skins.blizzard.border, "round")
  h.eq(Theme.barSkin("blizzard").border, "native")
  for _, id in ipairs({ "modern", "classic", "forge", "slate" }) do
    local s = Theme.barSkin(id)
    for k, v in pairs(Theme.skins[id]) do h.eq(s[k], v, id .. "." .. k) end
  end
  h.eq(Theme.barSkin("gilded"), nil)
  h.eq(Theme.barSkin(nil), nil)
end)
```

- [ ] **Step 2: Run the tests to verify they fail**

Run: `lua tests/run.lua`
Expected: FAIL in the five new tests (`halo` nil, `barSkin` not a function, missing files).

- [ ] **Step 3: Implement in `AnotherHUD/Core/Theme.lua`, copy the media and the two tools**

Add the keys and functions listed under Interfaces. `glow` and `hoverFill` go into the `POLARIS` and `BLIZZARD` hex tables and into `Theme.colors`. Build `blizzardBars` with the existing `palette()` helper from `BLIZZARD` plus `buttonEdge = "8c6b3e"`, then set its `panelTint[4]` to 0.92. Keep AnotherBars' comments on the copied tables (where they come from, the APPROVED.md sections), with "AnotherBars APPROVED.md" written out. Do not add `"native"` to `Theme.skinParts.border`: `barSkins` is not a skin of the unit frames, and the "every skin picks valid parts" test covers `Theme.skins` only. Copy the media with `cp` (binary) and check the md5 sums match.

- [ ] **Step 4: Run the tests and lint**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all tests pass (the old ones unchanged), 0 warnings.

- [ ] **Step 5: Update `docs/DEVELOPMENT.md`** (Theme: the bar parts and why `barSkins` exists; the media folders) **and commit**

```bash
git add AnotherHUD/Core/Theme.lua AnotherHUD/Media/Glow AnotherHUD/Media/Rings tools/render_glow.py tools/render_rings.py tests/test_theme.lua docs/DEVELOPMENT.md
git commit -m "feat: Theme parts and media for the action bars"
```

### Task 2: `Util.plain`

**Files:**
- Modify: `AnotherHUD/Core/Util.lua` (after `Util.isSecret`)
- Create: `tests/test_util.lua` (no Util test file yet; `tests/run.lua` picks up `test_*.lua` by itself)

**Interfaces:**
- Consumes: `Util.isSecret(v)` (exists).
- Produces: `Util.plain(v) -> v|nil`: `v` unless it is a secret value, then nil. Plan 2's button skin passes range / usable / checked / autocast flags through it before any branch. Comment copied from AnotherBars (`issecretvalue` checked on Forever).

- [ ] **Step 1: Write the failing test**

```lua
local h = ...
local fakes = dofile("tests/fakes.lua")

h.test("Util.plain passes plain values, drops secrets", function()
  fakes.withGlobals({ issecretvalue = fakes.isSecret }, function()
    local ns = h.load({ "Core/Util.lua" })
    h.eq(ns.Util.plain(true), true)
    h.eq(ns.Util.plain(false), false)
    h.eq(ns.Util.plain(nil), nil)
    h.eq(ns.Util.plain(fakes.secret(1)), nil) -- the fake throws on any compare
  end)
end)
```

- [ ] **Step 2: Run it to verify it fails**

Run: `lua tests/run.lua`
Expected: FAIL, `plain` is nil.

- [ ] **Step 3: Implement `Util.plain(v)`** (two lines: `if Util.isSecret(v) then return nil end return v`).

- [ ] **Step 4: Run the tests and lint**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

```bash
git add AnotherHUD/Core/Util.lua tests/
git commit -m "feat: Util.plain for the action bar flags"
```

---

**Left to Plan 2 (on purpose, not here):** the `rings` account table in DB (comes with RingStore); Look reading the General skin and fonts; the bar specs' `system` rewritten to `{ name, index, indexEnum }`; the Pet Bar id `petbar`. No client check comes out of this plan: nothing calls the client.

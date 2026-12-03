# QoL Plan 1: Edit Mode frames (Hide on Blizzard's panels) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A **Hide** checkbox on Blizzard's own Edit Mode panels for the frames Edit Mode already moves (Buffs, Debuffs, Objective tracker, Chat, Talking head, Encounter bar, Extra action button, Vehicle leave button, Loot window, Durability, Vehicle seat), behind a new off-by-default **Edit Mode frames** toggle in the Edit Mode toggle box and on the options page.

**Architecture:** A pure catalog (`Core/QoLCatalog.lua`) lists the frames. `QoL/QoL.lua` defines the group module `qolsystems` and one child module `qol:<id>` per catalog entry. `QoL/Systems.lua` hides a frame by parking it under a hidden parent of ours. `EditMode/System.lua` (copied from AnotherBars) puts each child's settings on Blizzard's panel through `LibEditMode:AddSystemSettings`. Groups B (screen elements) and C (windows) come in Plans 2 and 3. They add catalog lines, group modules and engines; the toggle and options code here is generic over group modules.

**Tech Stack:** Lua 5.1, WoW Forever (Interface 16001), LibEditMode (packager external), the repo's own test harness (`lua tests/run.lua`) and luacheck.

**Spec:** `docs/superpowers/specs/2026-12-03-qol-frames-design.md`

## Global Constraints

- Lua 5.1 only (no `goto`, `//`, `table.unpack`, integer-only APIs); tests run on local Lua 5.4 and CI Lua 5.1.
- Files outside `QoL/`, `EditMode/`, `UI/` that are plain Lua stay plain Lua; client calls only inside functions, never at file load.
- No taint: never write fields on Blizzard frames or tables, never replace Blizzard functions; `hooksecurefunc`, method calls and our own frames only. Per-frame state lives in our own tables keyed by frame.
- Nothing touches a **protected** frame (parent, visibility, position) in combat: `ns.Combat.after(key, fn)`. Frames not marked `protected` may be parked in combat.
- "Always gone" holds in combat: a hidden frame is parked under our hidden parent, so Blizzard showing it does nothing visible.
- A group that is off installs no hooks. QoL groups are **off by default**.
- Option labels at most 24 characters, texts through `ns.L` with German in `Locales/deDE.lua`.
- Every client fact not yet confirmed: `UNVERIFIED (check in client)` comment plus a line in `docs/CHECKLIST.md`.
- Commits: `feat:` / `fix:` / `docs:` style, one-line summary plus short body, ending with `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Work on a feature branch `feat/qol-edit-mode-frames` off `main`.

## Review Focus

1. **Blizzard re-parents a parked frame** (e.g. the objective tracker or chat after a layout change): it must end up parked again, and our own re-parenting must not loop through our own hook.
2. **Edit Mode opens while a frame is hidden:** the frame goes back to its own parent so it can be selected and un-hidden. When Edit Mode closes, it's parked again.
3. **Hide toggled in combat on a protected entry** (Extra action button, Vehicle leave button): nothing happens until combat ends, then it applies once. No error.
4. **The catalog names a frame or `Enum.EditModeSystem` key Forever doesn't have:** that entry is skipped silently. No error, and the other entries still attach.
5. **Group toggled off after its panels were attached:** every parked frame goes back at once (when protected, after combat), and the player is told to `/reload`, because the Hide rows stay on Blizzard's panels until then.

---

### Task 1: Off-by-default modules and a custom toggle path

**Files:**
- Modify: `AnotherHUD/Core/Modules.lua` (`isEnabled`, `setEnabled`, header comment)
- Modify: `AnotherHUD/EditMode/Checklist.lua` (`toggle`)
- Test: `tests/test_modules.lua`, `tests/test_checklist.lua`

**Interfaces:**
- Produces: spec fields `defaultEnabled` (boolean, default true), `needsReload(spec) -> boolean` (optional; when present it alone decides `setEnabled`'s return), `onToggle(spec, on)` (optional; when present `Checklist.toggle` calls it instead of the frame / registerAll branches, then still prints the reload line when needed).

- [ ] **Step 1: Write the failing tests**

```lua
-- tests/test_modules.lua
h.test("defaultEnabled false: off until set, then follows the flag", function()
  local ns = load()
  ns.Modules.define(spec({ defaultEnabled = false }))
  h.eq(ns.Modules.isEnabled("a"), false)
  ns.Modules.setEnabled("a", true)
  h.eq(ns.Modules.isEnabled("a"), true)
  ns.Modules.setEnabled("a", false)
  h.eq(ns.Modules.isEnabled("a"), false)
end)

h.test("a child of an off-by-default parent is off until the parent is on", function()
  local ns = load()
  ns.Modules.define(spec({ id = "g", defaultEnabled = false }))
  ns.Modules.define(spec({ id = "c", parent = "g" }))
  h.eq(ns.Modules.isEnabled("c"), false)
  ns.Modules.setEnabled("g", true)
  h.eq(ns.Modules.isEnabled("c"), true)
end)

h.test("needsReload decides setEnabled's answer when present", function()
  local ns = load()
  local hooked = false
  ns.Modules.define(spec({ needsReload = function() return hooked end }))
  h.eq(ns.Modules.setEnabled("a", false), false)
  hooked = true
  h.eq(ns.Modules.setEnabled("a", false), true)
end)

-- tests/test_checklist.lua
h.test("toggle calls onToggle instead of the frame path", function()
  withClient(function(ns)
    local seen = {}
    define(ns, "q", { create = false, defaultEnabled = false,
      onToggle = function(_, on) seen[#seen + 1] = on end })
    ns.EditMode.Checklist.toggle("q", true)
    ns.EditMode.Checklist.toggle("q", false)
    h.eq(seen, { true, false })
    h.eq(ns.Modules.isEnabled("q"), false)
  end)
end)
```

- [ ] **Step 2: Run them and see them fail**

Run: `lua tests/run.lua`
Expected: FAIL on the four new tests (`isEnabled` answers true; `needsReload` is ignored; `onToggle` is not called).

- [ ] **Step 3: Implement**

`Modules.isEnabled(id)`: a saved `enabled` (true or false) wins; with none, `spec.defaultEnabled ~= false`. The parent rule stays first. `Modules.setEnabled(id, on)`: when `type(spec.needsReload) == "function"`, return `spec.needsReload(spec) and true or false`; otherwise keep today's rule. `Checklist.toggle`: if `type(spec.onToggle) == "function"`, call it and skip the frame / registerAll branches. Document the three fields in the `Modules.lua` header.

- [ ] **Step 4: Run the tests**

Run: `lua tests/run.lua` and `luacheck AnotherHUD`
Expected: all pass, 0 warnings.

- [ ] **Step 5: Commit**

`feat: modules can start off and own their toggle and reload rule`

### Task 2: The QoL catalog

**Files:**
- Create: `AnotherHUD/Core/QoLCatalog.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (after `Core/TooltipRules.lua`)
- Test: `tests/test_qol_catalog.lua`

**Interfaces:**
- Produces: `ns.QoLCatalog.entries` (list, display order); `ns.QoLCatalog.validate(entry) -> ok:boolean, err:string|nil`; `ns.QoLCatalog.byGroup(group) -> list`.
- Entry shape: `{ id = string, group = "systems"|"screen"|"windows", label = string (<= 24), frames = { name, ... } (first that exists is the frame), also = { name, ... }|nil (parked together with it), system = string (Enum.EditModeSystem key, group "systems" only), index = string|nil (key in Enum.EditModeAuraFrameSystemIndices etc.), indexEnum = string|nil (the Enum table name of `index`), protected = boolean, size = { w, h } (groups "screen" / "windows" only), tip = string }`.

Plan 1 lists group `systems` only. All names below are retail's and **UNVERIFIED (check in client)** on Forever:

| id | label | frames (also) | system / index | protected |
| --- | --- | --- | --- | --- |
| buffs | Buffs | BuffFrame | AuraFrame / BuffFrame in EditModeAuraFrameSystemIndices | false |
| debuffs | Debuffs | DebuffFrame | AuraFrame / DebuffFrame | false |
| objectives | Objective tracker | ObjectiveTrackerFrame | ObjectiveTracker | false |
| chat | Chat | ChatFrame1 (GeneralDockManager, ChatFrameMenuButton, ChatFrameChannelButton, QuickJoinToastButton) | ChatFrame | false |
| talkinghead | Talking head | TalkingHeadFrame | TalkingHeadFrame | false |
| encounterbar | Encounter bar | EncounterBar | EncounterBar | false |
| extraability | Extra action button | ExtraAbilityContainer | ExtraAbilities | true |
| vehicleleave | Vehicle leave button | MainMenuBarVehicleLeaveButton | VehicleLeaveButton | true |
| loot | Loot window | LootFrame | LootFrame | false |
| durability | Durability | DurabilityFrame | DurabilityFrame | false |
| vehicleseat | Vehicle seat | VehicleSeatIndicator | VehicleSeatIndicator | false |

Tips (English keys): "Hides your buffs outside Edit Mode", "Hides your debuffs outside Edit Mode", "Hides the quest and objective list outside Edit Mode", "Hides the chat window and its buttons outside Edit Mode; chat still arrives", "Hides the talking head pop-ups", "Hides the encounter bar (boss and event power)", "Hides the extra action button and zone ability", "Hides the leave vehicle button; leave with the key binding", "Hides the loot window; use auto loot", "Hides the durability figure", "Hides the vehicle seat display". (If Forever has no Durability / Vehicle seat Edit Mode system, those two move to group `screen` in Plan 2: a catalog change.)

- [ ] **Step 1: Write the failing tests** (`test_qol_catalog.lua`, loading `Core/Util.lua`, `Core/QoLCatalog.lua`)

```lua
h.test("every entry is valid", function()
  local ns = load()
  for _, e in ipairs(ns.QoLCatalog.entries) do
    local ok, err = ns.QoLCatalog.validate(e)
    h.eq(ok, true, e.id .. ": " .. tostring(err))
  end
end)

h.test("ids are unique", ...)                           -- no id twice
h.test("labels are at most 24 characters", ...)          -- #label <= 24
h.test("validate rejects bad entries", function()
  local V = load().QoLCatalog.validate
  h.eq((V({ id = "x", group = "wat", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = {}, system = "S", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, tip = "t" })), false) -- no system
  h.eq((V({ id = "x", group = "screen", label = "X", frames = { "F" }, tip = "t" })), false)  -- no size
  h.eq((V({ id = "x", group = "systems", label = string.rep("a", 25), frames = { "F" }, system = "S", tip = "t" })), false)
end)
h.test("byGroup keeps order", function()
  local ns = load()
  local s = ns.QoLCatalog.byGroup("systems")
  h.eq(s[1].id, "buffs"); h.eq(s[2].id, "debuffs"); h.eq(#ns.QoLCatalog.byGroup("windows"), 0)
end)
```

- [ ] **Step 2: Run and see them fail** (`lua tests/run.lua`: module missing).
- [ ] **Step 3: Implement `Core/QoLCatalog.lua`** with the table above, `validate` and `byGroup`; add it to the `.toc`.
- [ ] **Step 4: Run the tests and luacheck**: all pass, 0 warnings.
- [ ] **Step 5: Commit**: `feat: QoL frame catalog (Edit Mode frames)`

### Task 3: Blizzard panel settings (`EditMode/System.lua`)

**Files:**
- Create: `AnotherHUD/EditMode/System.lua` (adapted copy of `D:\GitRepos\AnotherBars\AnotherBars\EditMode\System.lua`)
- Modify: `AnotherHUD/AnotherHUD.toc` (after `EditMode/Checklist.lua`)
- Test: `tests/test_system.lua` (adapted from AnotherBars' `tests/test_system.lua`)

**Interfaces:**
- Consumes: `ns.Modules.list()`, `ns.Modules.isEnabled(id)`, `ns.EditMode.Panel.build(spec, types)`.
- Produces: `ns.EditMode.System.attachAll() -> count:number` (attaches every enabled module with `spec.system = { name = <Enum.EditModeSystem key>, index = <key>|nil, indexEnum = <Enum table name>|nil }` and returns how many were attached), `System.attached(id) -> boolean`. It is idempotent: an attached module is never attached twice. Specs with `system` get `onEditMode(spec, active)` from LibEditMode's enter / exit.

Changes against AnotherBars' copy: drop the `Skin.Fade` line and the action bar `index` branch. Resolve `index` through `Enum[spec.system.indexEnum][spec.system.index]` when both are given. Skip an entry whose key resolves to nil. Keep an `attached` set so it's idempotent. The Settings button opens `ns.UI.Settings.open()`.

- [ ] **Step 1: Write the failing tests**: with a fake lem recording `AddSystemSettings` and `ENUM = { EditModeSystem = { AuraFrame = 3, ChatFrame = 7 }, EditModeAuraFrameSystemIndices = { BuffFrame = 1 } }`:
  - `attachAll attaches enabled system modules with their index` (`calls[1].system == 3`, `calls[1].index == 1`)
  - `a missing Enum key is skipped without error` (module with `name = "Nope"`; count excludes it)
  - `attachAll twice attaches once` (second call returns 0, `#lem.calls` unchanged)
  - `disabled modules are not attached`
  - `enter / exit call onEditMode of system modules` (fake lem `RegisterCallback` stores callbacks; fire them; assert seen `{ true, false }`)
  - `without LibEditMode attachAll returns 0`
- [ ] **Step 2: Run and see them fail.**
- [ ] **Step 3: Implement** as above; add to `.toc`; mark the Enum keys `UNVERIFIED (check in client)`.
- [ ] **Step 4: Run tests and luacheck**: all pass.
- [ ] **Step 5: Commit**: `feat: settings on Blizzard's own Edit Mode panels`

### Task 4: Hide engine and the QoL modules

**Files:**
- Create: `AnotherHUD/QoL/Systems.lua`, `AnotherHUD/QoL/QoL.lua`
- Modify: `AnotherHUD/AnotherHUD.toc` (`QoL/Systems.lua`, `QoL/QoL.lua` after `Misc/Tooltip.lua`, before `UI/Settings.lua`), `AnotherHUD/Core/Core.lua` (`Core.init`: after `em.Glue.registerAll()`, `if em.System then em.System.attachAll() end`), `AnotherHUD/Locales/deDE.lua`, `.luacheckrc` (read globals the engine reads, if any new)
- Test: `tests/test_qol.lua`

**Interfaces:**
- Consumes: `ns.QoLCatalog.byGroup("systems")`, `ns.EditMode.System.attachAll()` / `attached(id)`, `ns.Combat.after`, `ns.Options.get`, `ns.Modules.*` incl. Task 1's fields.
- Produces:
  - `ns.QoL.Systems.refresh(entry)` (applies hide / show for one entry from `Options.get("qol:" .. entry.id, "hide")`, the child's enabled state and Edit Mode state)
  - `Systems.refreshAll()`, `Systems.setEditMode(active)`
  - `Systems.isParked(frame) -> boolean`, `Systems.hooked() -> boolean` (any SetParent hook installed)
  - group module `qolsystems` = `{ id = "qolsystems", label = "Edit Mode frames", kind = "misc", qol = true, defaultEnabled = false, tooltip = "Adds a Hide checkbox to Blizzard's own Edit Mode panels", needsReload = <true once System attached anything>, onToggle = <on: System.attachAll() then Systems.refreshAll(); off: Systems.refreshAll()> }`
  - child modules `qol:<id>` = `{ parent = "qolsystems", kind = "misc", label = entry.label, system = { name, index, indexEnum }, entry = entry, defaults = { hide = false }, settings = { { section = "AnotherHUD", controls = { { key = "hide", type = "checkbox", label = "Hide", tooltip = entry.tip } } } }, apply = function(spec) Systems.refresh(spec.entry) end, onEditMode = function(_, active) Systems.setEditMode(active) end }` (`setEditMode` is called once per child; it must be cheap and idempotent)
  - `qol = true` marks group modules for the options page (Task 5).

Engine rules (`QoL/Systems.lua`):
- One hidden parent: `CreateFrame("Frame", "AnotherHUDQoLHidden", UIParent)`, hidden, created on first use.
- **Park** (want hidden = enabled and `hide` and not in Edit Mode): for the frame and every `also` frame that exists, remember `origParent[f] = f:GetParent()` (our table), then `f:SetParent(hidden)`. Install the `SetParent` hook once per frame (`hooksecurefunc(f, "SetParent", ...)`). When Blizzard re-parents a parked frame to anything other than `hidden`, store the new parent as `origParent[f]` and park it again. A `busy[f]` flag guards against reacting to our own calls.
- **Unpark** (want shown): `f:SetParent(origParent[f])`. Only frames we parked are touched.
- Protected entries go through `ns.Combat.after("qol:" .. id, fn)`; others run at once, also in combat.

- [ ] **Step 1: Write the failing tests** (`test_qol.lua`, `fakes.client`, files: Util, Locale, DB, Modules, Combat, Options, QoLCatalog, Panel, System, QoL/Systems, QoL/QoL). Use a two-entry test catalog by replacing `ns.QoLCatalog.entries` before loading `QoL/QoL.lua`, or the real one with fake frames `_G.BuffFrame` / `_G.ExtraAbilityContainer`.
  - `the group is off by default and nothing is hooked` (`isEnabled("qolsystems") == false`, `Systems.hooked() == false`)
  - `hide parks the frame under the hidden parent` (group on, `Options.set("qol:buffs", "hide", true)` -> `BuffFrame:GetParent() == AnotherHUDQoLHidden`, `isParked(BuffFrame)`)
  - `also frames are parked with it` (chat entry: `GeneralDockManager` parked too)
  - `un-hide gives the original parent back` (parent restored to the one before)
  - `Blizzard re-parenting a parked frame parks it again` (`BuffFrame:SetParent(other)` -> parent is hidden again; then un-hide -> parent `other`)
  - `Edit Mode shows hidden frames, exit hides them again` (`Systems.setEditMode(true)` -> original parent; `false` -> hidden)
  - `protected entries wait for combat's end` (`client.setCombat(true)`, hide extraability -> still original parent; `setCombat(false)`, `client.fire("PLAYER_REGEN_ENABLED")` -> parked)
  - `unprotected entries hide in combat` (combat on, hide buffs -> parked at once)
  - `a missing frame is skipped` (no `_G.LootFrame`; hide loot -> no error)
  - `turning the group off unparks and asks for reload once attached` (attach with a fake lem, park buffs, `Checklist.toggle("qolsystems", false)` -> original parent; `setEnabled` answered true)
- [ ] **Step 2: Run and see them fail.**
- [ ] **Step 3: Implement** `QoL/Systems.lua` and `QoL/QoL.lua` as specified; wire `Core.init`; add German texts: "Edit Mode frames" = "Edit-Mode-Rahmen", "Hide" = "Ausblenden", and the eleven labels and tips. Mark frame names and the hidden-parent behaviour in Edit Mode `UNVERIFIED (check in client)`.
- [ ] **Step 4: Run tests and luacheck**: all pass, 0 warnings.
- [ ] **Step 5: Commit**: `feat: hide Edit Mode frames from Blizzard's own panels`

### Task 5: Quality of life section on the options page

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_settings.lua`

**Interfaces:**
- Consumes: modules with `qol = true` (`label`, `tooltip`), `ns.EditMode.Checklist.toggle(id, on)`, `ns.Modules.isEnabled(id)`.
- Produces: `Settings.qolGroups() -> { { id, label, tooltip } }` in define order (pure).

`Settings.register()` adds, after the text options: a section header "Quality of life" (through `api.CreateSettingsListSectionHeaderInitializer` / the layout's `AddInitializer` when they exist, **UNVERIFIED (check in client)**; no header otherwise), then one checkbox per QoL group. Each checkbox is `RegisterProxySetting(category, "ANOTHERHUD_QOL_" .. id:upper(), Boolean, L[label], false, get = isEnabled(id), set = Checklist.toggle(id, v))` with `L[tooltip]`.

- [ ] **Step 1: Write the failing tests**
  - `qolGroups lists QoL group modules only` (define `qolsystems` and a plain module -> `{ { id = "qolsystems", label = "Edit Mode frames", tooltip = ... } }`)
  - `register adds one checkbox per QoL group that toggles the module` (fake `Settings` api recording `RegisterProxySetting` / `CreateCheckbox`; call the stored setter with true -> `isEnabled("qolsystems") == true`)
- [ ] **Step 2: Run and see them fail.**
- [ ] **Step 3: Implement**; German: "Quality of life" = "Komfort".
- [ ] **Step 4: Run tests and luacheck**: all pass.
- [ ] **Step 5: Commit**: `feat: Quality of life section on the options page`

### Task 6: Docs and client check

**Files:**
- Modify: `README.md` (new "Quality of life" section: the toggle, Hide on Edit Mode panels, hidden means gone also in combat, toggling the group off needs `/reload`; no frame names or API names), `docs/DEVELOPMENT.md` (layout table rows for `Core/QoLCatalog.lua`, `EditMode/System.lua`, `QoL/Systems.lua`, `QoL/QoL.lua`; a "QoL" section on catalog -> child modules -> engines, the hidden parent, `defaultEnabled` / `needsReload` / `onToggle`), `docs/CHECKLIST.md` (one line per catalog entry: frame name, Edit Mode system key, Hide works, survives combat and re-parenting, Edit Mode still selects it; options-page header API; no taint with `/console taintLog 1`), `docs/BACKLOG.md` (Graphics options, Fast loot: each "own QoL plan, design first"), `CHANGELOG.md` (new top entry: "Quality of life: hide Blizzard frames from their own Edit Mode panels").

- [ ] **Step 1: Write the docs above.**
- [ ] **Step 2: Run** `lua tests/run.lua` and `luacheck AnotherHUD`: all pass, 0 warnings.
- [ ] **Step 3: Commit**: `docs: QoL Edit Mode frames`
- [ ] **Step 4: Client check (the player).** Sync the addon into the client (`.claude` launch / sync script as in earlier plans). In the game: turn on **Edit Mode frames** in the Edit Mode box, then for each entry tick Hide on its Blizzard panel. Close Edit Mode and check the frame is gone, also during a fight and after `/reload`. Reopen Edit Mode and check it's selectable. Untick it and check it's back. Report the entries that fail. Their names go to Plan 2 (move to group `screen`) or get fixed here.

# NPC shortcuts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Four Quality of life switches (Instant bank, Instant flight map, Sell junk, Auto repair), off by default, under an "NPC shortcuts" heading on the Quality of life options page.

**Architecture:** Pure decisions in `Core/QoLNpcRules.lua` (tested with `h.load`); two client files define the modules and own one lazily created event frame each: `QoL/Gossip.lua` (GOSSIP_SHOW) and `QoL/Merchant.lua` (MERCHANT_SHOW). The modules carry `group = "npc"`; `UI/Settings.lua` lists that group under its own header and `EditMode/Checklist.lua` leaves it out.

**Tech Stack:** Lua 5.1, WoW Forever client API, `tests/run.lua` harness with `tests/fakes.lua`.

**Spec:** `docs/superpowers/specs/2026-12-05-npc-shortcuts-design.md`

## Global Constraints

- All four modules `kind = "misc"`, `defaultEnabled = false`, `group = "npc"`; no frame, no Edit Mode box, no `/reload` to toggle.
- Labels exactly: "Instant bank", "Instant flight map", "Sell junk", "Auto repair" (≤ 24 chars); heading "NPC shortcuts". Every text through `ns.L` with German in `Locales/deDE.lua`.
- No client calls at file load; event frames created on first switch-on.
- Shift held while talking: never skip the chat. Any quest (available or active) at the NPC: never skip.
- At a vendor: repair first, then sell junk.
- Guild money first only when the guild allows it and both the withdraw limit (-1 = unlimited) and the guild bank cover the cost.
- Every unconfirmed client API: `UNVERIFIED (check in client)` comment + a `docs/CHECKLIST.md` line. New globals go in `.luacheckrc` `read_globals`.
- Lua 5.1 only. `lua tests/run.lua` and `luacheck AnotherHUD` clean after every task.

## Review Focus

- Banker who is also an innkeeper (two options, one bank): picks the bank option by icon, not the first option. → Task 1 test "pickOption finds the bank among other options".
- NPC with two options of the same kind: do nothing (ambiguous). → Task 1 test "pickOption does nothing for two matches".
- Grey item with no sell value (`hasNoValue`) or a locked slot: not sold, not counted. → Task 1 test "isJunk".
- Vendor that can't repair, or nothing damaged: no repair, no chat line. → Task 3 test "no repair line when nothing to repair".
- Both switches off after being on: events stop doing anything (a GOSSIP_SHOW after switch-off selects nothing). → Task 2 test "switched off: nothing selected".

---

### Task 1: Pure rules

**Files:**
- Create: `AnotherHUD/Core/QoLNpcRules.lua` (`.toc` after `Core/QoLWindowRules.lua`)
- Test: `tests/test_qol_npc_rules.lua`

**Interfaces:**
- Produces `ns.QoLNpcRules`:
  - `ICONS = { bank = 132050, taxi = 132057 }` (gossip option icon file IDs; UNVERIFIED on Forever)
  - `pickOption(options, kind, numQuests, shift) -> gossipOptionID|nil`: nil when `shift` or `numQuests > 0` or not exactly one option with `icon == ICONS[kind]`.
  - `isJunk(info) -> boolean`: `info` is `C_Container.GetContainerItemInfo`'s table; true when `quality == 0`, not `hasNoValue`, not `isLocked`.
  - `repairPayer(cost, money, guild) -> nil|"guild"|"own"|"poor"`: `guild = { can = bool, withdraw = n, bank = n }`; nil when `cost` is nil or ≤ 0.

- [ ] **Step 1: Write the failing tests**

```lua
local R = load().QoLNpcRules
local bank, taxi = { gossipOptionID = 7, icon = R.ICONS.bank }, { gossipOptionID = 9, icon = R.ICONS.taxi }
local inn = { gossipOptionID = 3, icon = 1 }
-- "pickOption finds the bank among other options"
h.eq(R.pickOption({ inn, bank }, "bank", 0, false), 7)
h.eq(R.pickOption({ taxi }, "taxi", 0, false), 9)
h.eq(R.pickOption({ taxi }, "bank", 0, false), nil)
-- "pickOption skips with quests or Shift"
h.eq(R.pickOption({ bank }, "bank", 1, false), nil)
h.eq(R.pickOption({ bank }, "bank", 0, true), nil)
-- "pickOption does nothing for two matches"
h.eq(R.pickOption({ bank, { gossipOptionID = 8, icon = R.ICONS.bank } }, "bank", 0, false), nil)
h.eq(R.pickOption(nil, "bank", 0, false), nil)
-- "isJunk"
h.eq(R.isJunk({ quality = 0 }), true)
h.eq(R.isJunk({ quality = 1 }), false)
h.eq(R.isJunk({ quality = 0, hasNoValue = true }), false)
h.eq(R.isJunk({ quality = 0, isLocked = true }), false)
h.eq(R.isJunk(nil), false)
-- "repairPayer"
local g = { can = true, withdraw = -1, bank = 500 }
h.eq(R.repairPayer(0, 100, g), nil)
h.eq(R.repairPayer(100, 0, g), "guild")
h.eq(R.repairPayer(100, 200, { can = true, withdraw = 50, bank = 500 }), "own")
h.eq(R.repairPayer(100, 200, { can = true, withdraw = -1, bank = 50 }), "own")
h.eq(R.repairPayer(100, 200, { can = false, withdraw = -1, bank = 500 }), "own")
h.eq(R.repairPayer(100, 50, { can = false }), "poor")
```

- [ ] **Step 2:** `lua tests/run.lua` → FAIL (cannot load `Core/QoLNpcRules.lua`).
- [ ] **Step 3:** Implement `Core/QoLNpcRules.lua`; add the `.toc` line and a layout row in `docs/DEVELOPMENT.md`.
- [ ] **Step 4:** `lua tests/run.lua` and `luacheck AnotherHUD` → all pass, 0 warnings.
- [ ] **Step 5:** Commit `feat: pure rules for the NPC shortcuts`.

### Task 2: Instant bank / flight map

**Files:**
- Create: `AnotherHUD/QoL/Gossip.lua` (`.toc` after `QoL/QoL.lua`)
- Test: `tests/test_qol_npc.lua` (gossip part)
- Modify: `.luacheckrc` (`C_GossipInfo`, `IsShiftKeyDown` if missing), `Locales/deDE.lua`

**Interfaces:**
- Consumes: `ns.QoLNpcRules.pickOption`.
- Produces: modules `qolbank` ("Instant bank", tooltip "Talking to a banker opens the bank. Hold Shift for the chat.") and `qoltaxi` ("Instant flight map", tooltip "Talking to a flight master opens the flight map. Hold Shift for the chat."), both with `onToggle = function() Gossip.refresh() end`; `ns.QoL.Gossip = { refresh = fn, onShow = fn }`.
- `refresh()`: creates the event frame on first need; registers GOSSIP_SHOW while either switch is on, unregisters when both are off.
- `onShow()`: numQuests = `C_GossipInfo.GetNumAvailableQuests() + C_GossipInfo.GetNumActiveQuests()`; options = `C_GossipInfo.GetOptions()`; shift = `IsShiftKeyDown()`; for `bank` (if `qolbank` on) then `taxi` (if `qoltaxi` on): first `pickOption` hit → `C_GossipInfo.SelectOption(id)`, stop.
- `Core.init` (or `onToggle` path at login) calls `Gossip.refresh()` once so saved-on switches work after login.

- [ ] **Step 1: Failing tests** (fake `C_GossipInfo` recording `SelectOption` calls, `IsShiftKeyDown` returning a flag, `client.fire("GOSSIP_SHOW")`):
  - "both switches are defined off by default in group npc": `isEnabled("qolbank") == false`, `get("qoltaxi").group == "npc"`.
  - "switched on: a banker opens the bank": toggle `qolbank` on, options `{ bank }`, fire → selected `{ 7 }`.
  - "the taxi switch does not open the bank": only `qoltaxi` on, options `{ bank }` → selected `{}`.
  - "Shift or a quest shows the chat": shift → `{}`; `GetNumAvailableQuests` 1 → `{}`.
  - "switched off: nothing selected": on, then off, fire → `{}`.
- [ ] **Step 2:** `lua tests/run.lua` → FAIL.
- [ ] **Step 3:** Implement `QoL/Gossip.lua`; wire `Gossip.refresh()` into `Core.init` next to the QoL calls; German labels/tooltips; `.toc`, `.luacheckrc`, DEVELOPMENT layout row. UNVERIFIED comments on the icon IDs, `C_GossipInfo.*` and SelectOption opening bank / taxi on Forever.
- [ ] **Step 4:** tests + luacheck pass.
- [ ] **Step 5:** Commit `feat: instant bank and flight map`.

### Task 3: Sell junk / auto repair

**Files:**
- Create: `AnotherHUD/QoL/Merchant.lua` (`.toc` after `QoL/Gossip.lua`)
- Test: `tests/test_qol_npc.lua` (merchant part)
- Modify: `.luacheckrc`, `Locales/deDE.lua`

**Interfaces:**
- Consumes: `ns.QoLNpcRules.isJunk`, `repairPayer`.
- Produces: modules `qoljunk` ("Sell junk", tooltip "Sells grey items when a vendor window opens.") and `qolrepair` ("Auto repair", tooltip "Repairs at vendors, with guild money first."), `onToggle` → `Merchant.refresh()`; `ns.QoL.Merchant = { refresh = fn, onShow = fn }`. MERCHANT_SHOW registered while either is on.
- `onShow()`: repair first (if `qolrepair` on and `CanMerchantRepair()`): `cost, canRepair = GetRepairAllCost()`; when `canRepair`, payer from `repairPayer(cost, GetMoney(), { can = CanGuildBankRepair and CanGuildBankRepair(), withdraw = GetGuildBankWithdrawMoney(), bank = GetGuildBankMoney() })` (missing guild functions → `can = false`); `"guild"` → `RepairAllItems(true)`, `"own"` → `RepairAllItems()`. Then junk (if `qoljunk` on): bags `0 .. (NUM_TOTAL_EQUIPPED_BAG_SLOTS or NUM_BAG_SLOTS or 4)`, every slot of `C_Container.GetContainerNumSlots(bag)`; `isJunk(info)` → price `(select(11, C_Item.GetItemInfo(info.itemID)) or 0) * (info.stackCount or 1)`, `C_Container.UseContainerItem(bag, slot)`.
- Chat lines (`ns.Util.say`, money via `GetMoneyString(n)`): `L["Repaired for %s"]`, `L["Repaired for %s (guild money)"]`, `L["Not enough gold to repair"]`, `L["Sold junk for %s"]` (only when something was sold).

- [ ] **Step 1: Failing tests** (fake bags, prints captured):
  - "repair pays from the guild when allowed": `RepairAllItems` called with `true`, line "Repaired for 1g (guild money)".
  - "repair falls back to own gold": guild `can = false` → called with nil, "Repaired for 1g".
  - "not enough gold": money 0, guild off → no RepairAllItems, "Not enough gold to repair".
  - "no repair line when nothing to repair": `GetRepairAllCost` → `0, false` → no call, no line; `CanMerchantRepair` false → same.
  - "sells only junk and says the total": bag with grey (price 5, stack 3), grey `hasNoValue`, white → `UseContainerItem` once for the first, line "Sold junk for 15".
  - "repair runs before selling": call order `{ "repair", "sell" }`.
  - "switches off: nothing happens".
- [ ] **Step 2:** `lua tests/run.lua` → FAIL.
- [ ] **Step 3:** Implement `QoL/Merchant.lua`; `Core.init` calls `Merchant.refresh()`; German strings; `.toc`, `.luacheckrc`, DEVELOPMENT row. UNVERIFIED comments on guild-bank repair and selling many items in one frame on Forever.
- [ ] **Step 4:** tests + luacheck pass.
- [ ] **Step 5:** Commit `feat: sell junk and auto repair at vendors`.

### Task 4: Options page, Edit Mode box, docs

**Files:**
- Modify: `AnotherHUD/UI/Settings.lua`, `AnotherHUD/EditMode/Checklist.lua`, `Locales/deDE.lua`, `README.md`, `docs/DEVELOPMENT.md`, `docs/CHECKLIST.md`, `CHANGELOG.md`
- Test: `tests/test_settings.lua`, `tests/test_checklist.lua`

**Interfaces:**
- `Settings.npcShortcuts() -> { { id, label, tooltip } }` (group `npc`, define order).
- Page order on Quality of life: switches section, then header "NPC shortcuts" with one checkbox each (`ANOTHERHUD_QOL_<ID>`, default false, set via `ns.EditMode.Checklist.toggle(id, v)`), then Windows.
- `Settings.pageOf("qolbank") == "qol"` (via `group == "npc"`).
- `Checklist.entries()` leaves out `group == "npc"`.

- [ ] **Step 1: Failing tests:** "npcShortcuts lists the npc group in order"; "register adds the NPC shortcuts header and boxes between the switches and Windows" (headers `{ "Quality of life", "NPC shortcuts", "Windows" }`, box set toggles the module); "pageOf sorts npc modules into qol"; checklist "entries leave out the npc group".
- [ ] **Step 2:** `lua tests/run.lua` → FAIL.
- [ ] **Step 3:** Implement; German "NPC shortcuts"; docs: README Quality of life section (four switches, Shift, quests, guild money, no API names), DEVELOPMENT QoL section (group `npc`, files), CHECKLIST lines (icons pick bank / taxi; Shift and quests show the chat; guild-bank repair; many grey items sold in one go; chat lines' money string), CHANGELOG bullets under the unreleased entry.
- [ ] **Step 4:** tests + luacheck pass.
- [ ] **Step 5:** Commit `feat: NPC shortcuts on the Quality of life page`.

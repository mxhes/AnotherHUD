# Auto-type DELETE Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An "Auto-type DELETE" switch (off by default) in a new "Items" fold-out that fills the game's destroy-item confirmation box with the word it expects; the Delete button is still clicked by hand.

**Architecture:** A pure rule `isTypedDelete(which)` in `Core/QoLItemRules.lua`; `QoL/Items.lua` holds the module and one `hooksecurefunc("StaticPopup_Show", ...)` installed once on the first switch-on, active only while the switch is on; `UI/Settings.lua` adds a `groupSection` for group `"items"`.

**Tech Stack:** Lua 5.1, WoW Forever client API, `lua tests/run.lua`, `luacheck AnotherHUD`.

**Spec:** `docs/superpowers/specs/2026-12-05-auto-type-delete-design.md`

## Global Constraints

- Lua 5.1; no client calls at file load; client globals read through `rawget` (missing call = do nothing, no error).
- Off by default; label "Auto-type DELETE" (16 characters) plus a tooltip; texts through `ns.L`, German in `Locales/deDE.lua` (label at most 24 characters in both languages).
- Taint: only `hooksecurefunc`; nothing written into Blizzard's tables; only `SetText` on the popup's edit box.
- Never click the popup's buttons; only the two typing popups `DELETE_GOOD_ITEM` and `DELETE_GOOD_QUEST_ITEM`.
- Unconfirmed client calls get `UNVERIFIED (check in client)` and `docs/CHECKLIST.md` lines.
- New `.lua` files in `AnotherHUD/AnotherHUD.toc` and the `docs/DEVELOPMENT.md` layout table.

## Review Focus

- Other popups (`DELETE_ITEM`, our own `ANOTHERHUD_*`, `nil`): nothing filled.
- Switch off after the hook is installed: the hook does nothing.
- Missing `StaticPopup_Visible`, edit box or confirm word: no error.
- The hook is installed once however often the switch is toggled.
- The Delete button: filling the box is enough for Blizzard's own text-changed check to enable it (client check).

---

### Task 1: Popup rule

**Files:**
- Create: `AnotherHUD/Core/QoLItemRules.lua` (toc after `Core/QoLMailRules.lua` on this branch: after `Core/QoLNpcRules.lua`)
- Test: `tests/test_qol_item_rules.lua`

**Interfaces:**
- Produces: `QoLItemRules.isTypedDelete(which) -> boolean`

- [ ] **Step 1: Write the failing tests:** true for `"DELETE_GOOD_ITEM"` and `"DELETE_GOOD_QUEST_ITEM"`; false for `"DELETE_ITEM"`, `"DELETE_QUEST_ITEM"`, `"ANOTHERHUD_RINGS_KEY"`, `nil` and a number.
- [ ] **Step 2: Run** `lua tests/run.lua` — Expected: FAIL (file missing).
- [ ] **Step 3: Implement.**
- [ ] **Step 4: Run** — Expected: all pass.
- [ ] **Step 5: Commit** `feat: typed delete popup rule`.

### Task 2: Auto-type DELETE module

**Files:**
- Create: `AnotherHUD/QoL/Items.lua` (toc after `QoL/Gossip.lua` on this branch: after `QoL/Merchant.lua`)
- Modify: `AnotherHUD/Core/Core.lua` (refresh), `AnotherHUD/EditMode/Checklist.lua` (leave out group `"items"`), `AnotherHUD/Locales/deDE.lua`
- Test: `tests/test_qol_items.lua`, `tests/test_checklist.lua`

**Interfaces:**
- Consumes: `QoLItemRules.isTypedDelete`.
- Produces: module `qolautodelete` (label "Auto-type DELETE", tooltip "Fills in the word the game asks for when you destroy a good item. You still click Delete.", `kind = "misc"`, `group = "items"`, `defaultEnabled = false`); `ns.QoL.Items.refresh()`, `Items.onShow(which)`.

Behavior: `refresh` installs once (when on and not yet installed) `hooksecurefunc("StaticPopup_Show", function(which) Items.onShow(which) end)` when `hooksecurefunc` and `StaticPopup_Show` exist. `onShow(which)`: returns unless the switch is on and `isTypedDelete(which)`; the frame is `StaticPopup_Visible(which)` (a frame name string, or nil) looked up with `rawget(_G, name)`; its edit box is `frame.EditBox` or `frame.editBox` or `_G[name .. "EditBox"]`; the word is `DELETE_ITEM_CONFIRM_STRING`; `box:SetText(word)` only when all exist.

- [ ] **Step 1: Write the failing tests** (fakes: `hooksecurefunc` from `fakes.client` wraps `StaticPopup_Show`; fake `StaticPopup_Visible`, a frame with `EditBox` recording `SetText`; `DELETE_ITEM_CONFIRM_STRING = "DELETE"`): defined off, group, label; switched off: showing `DELETE_GOOD_ITEM` fills nothing; on: `DELETE_GOOD_ITEM` and `DELETE_GOOD_QUEST_ITEM` fill "DELETE" (also with the `editBox` / `StaticPopup1EditBox` field variants); `DELETE_ITEM` fills nothing; switched on then off: nothing; toggling on twice installs the hook once (one fill per show); missing `StaticPopup_Visible`, missing word, missing box: no error; checklist leaves out group items.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement**, with the `UNVERIFIED (check in client)` header naming the popup names, `StaticPopup_Visible`, the edit box fields, `DELETE_ITEM_CONFIRM_STRING` and that `SetText` enables Delete. German: "Auto-type DELETE" = "LÖSCHEN eintippen" (17 characters; the game's German word is its own string), tooltip translated.
- [ ] **Step 4: Run** tests and `luacheck AnotherHUD` — Expected: all pass, 0 warnings.
- [ ] **Step 5: Commit** `feat: auto-type DELETE`.

### Task 3: Items fold-out

**Files:** Modify `AnotherHUD/UI/Settings.lua`, `AnotherHUD/Locales/deDE.lua` ("Items" = "Gegenstände"); Test `tests/test_settings.lua`.

- [ ] **Step 1: Write the failing tests:** add `qolautodelete` to `npcNs`; page order `{ NPC shortcuts, Looting, Items, Windows }` on this branch (section, fallback and register header tests; fold-out count 4); `pageOf("qolautodelete") == "qol"`.
- [ ] **Step 2: Run** — Expected: FAIL.
- [ ] **Step 3: Implement:** `groupSection(..., "items", "Items")` after Looting; `pageOf` sorts group `"items"` into "qol".
- [ ] **Step 4: Run** tests and luacheck — Expected: pass.
- [ ] **Step 5: Commit** `feat: Items section on the Quality of life page`.

### Task 4: Docs

`README.md` (Auto-type DELETE section), `docs/DEVELOPMENT.md` (two layout rows, page text, a paragraph), `docs/CHECKLIST.md` (client checks), `CHANGELOG.md` (one bullet), `docs/BACKLOG.md` (line removed), `CLAUDE.md` status.

- [ ] **Step 1:** Update; run `lua tests/run.lua` — Expected: pass.
- [ ] **Step 2: Commit** `docs: auto-type DELETE`.

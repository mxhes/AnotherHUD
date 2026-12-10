local ADDON, ns = ...

-- The options page: an "AnotherHUD" page in Blizzard's own Settings panel
-- (native controls, no art of ours) with the skin and the text options
-- (font, outline, shadow) for all frames, the Quality of life switches and
-- the QoL Windows list (a checkbox per window). Opened by
-- the Edit Mode panels' Settings button (EditMode/Glue.lua) and /ahud.
-- Adapted from AnotherBars UI/Settings.lua. The pure parts (skinChoices,
-- current, setAll) are tested; register / open touch the client.
ns.UI = ns.UI or {}
local Settings = {}

local L = ns.L

-- The Skin dropdown values, in choice order ("Modern", "Classic", ...).
function Settings.skinChoices()
  return ns.Theme.skinChoices
end

-- The ids of the modules with option `key` (a default for it), in define
-- order.
local function holders(key)
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.defaults and spec.defaults[key] ~= nil then out[#out + 1] = spec.id end
  end
  return out
end

-- The page's choices per option: a list of values (dropdown) or "boolean"
-- (checkbox). The Font list is the live one (Fonts.names).
local function choicesOf(key)
  if key == "skin" then return ns.Theme.skinChoices end
  if key == "fontFace" then return ns.Fonts.names end
  if key == "fontOutline" then return ns.Fonts.outlineChoices end
  if key == "fontShadow" then return "boolean" end
  if key == "barTexture" then return ns.Theme.barTextureChoices end
end

-- What the page shows for option `key`: the value every frame has; when they
-- differ, the last value picked on the page, else the first frame's (the
-- Player's).
function Settings.current(key)
  local ids = holders(key)
  local first = ids[1] and ns.Options.get(ids[1], key)
  for i = 2, #ids do
    if ns.Options.get(ids[i], key) ~= first then
      local picked = ns.DB.profile()[key]
      if picked ~= nil then return picked end
      return first
    end
  end
  if first ~= nil then return first end
  local choices = choicesOf(key)
  if choices == "boolean" then return false end
  return choices and choices[1]
end

-- Gives every frame with option `key` the value `value`; each module
-- re-applies itself (out of combat, Options.set). The frames can still be
-- changed one by one in Edit Mode afterwards. False for a value the option
-- does not take.
function Settings.setAll(key, value)
  local choices = choicesOf(key)
  local ok = false
  if choices == "boolean" then
    ok = type(value) == "boolean"
  elseif choices then
    for _, v in ipairs(choices) do
      if v == value then ok = true end
    end
  end
  if not ok then return false end
  ns.DB.profile()[key] = value
  for _, id in ipairs(holders(key)) do ns.Options.set(id, key, value) end
  -- A skin with its own bar texture (Blizzard) sets it on every frame too
  -- (approved mockup 10); still changeable per frame afterwards.
  if key == "skin" then
    for _, skin in pairs(ns.Theme.skins) do
      if skin.label == value and skin.barTexture then Settings.setAll("barTexture", skin.barTexture) end
    end
  end
  -- the action bars restyle (prints the /reload line itself when needed)
  if ns.ActionBars and ns.ActionBars.Style then ns.ActionBars.Style.changed(key) end
  -- an open options window shows the new value (and look)
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.refresh then ns.UI.OptionsWindow.refresh() end
  return true
end

-- The Skin dropdown (kept for the callers and tests of before).
function Settings.currentSkin() return Settings.current("skin") end
function Settings.setSkin(value) return Settings.setAll("skin", value) end

-- Settings.RegisterVerticalLayoutCategory, RegisterProxySetting,
-- CreateDropdown, CreateControlTextContainer, RegisterAddOnCategory and
-- OpenToCategory work on Forever (checked in the client 2026-12-02).
-- A dropdown on the page for option `key` (default `default`), filled from
-- `values` (a list, or the live Font list) on each open.
local function dropdown(api, types, category, var, key, label, tooltip, values, default)
  local setting = api.RegisterProxySetting(category, var, types.String or "string", L[label],
    default, function() return Settings.current(key) end, function(v) Settings.setAll(key, v) end)
  api.CreateDropdown(category, setting, function()
    local c = api.CreateControlTextContainer()
    for _, v in ipairs(values) do c:Add(v, L[v]) end
    return c:GetData()
  end, L[tooltip])
end

-- The QoL group modules (`qol = true`) in define order, for the page.
function Settings.qolGroups()
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.qol then out[#out + 1] = { id = spec.id, label = spec.label, tooltip = spec.tooltip } end
  end
  return out
end

-- A section header on the page.
-- The header maker is a global in Blizzard's UI (not a field of the
-- Settings table: looking it up there showed no header on Forever,
-- 2026-12-03). UNVERIFIED (check in client): the global exists on Forever
-- and draws the header; no header when it or the layout is missing.
local function header(api, layout, text)
  local makeHeader = rawget(_G, "CreateSettingsListSectionHeaderInitializer")
    or api.CreateSettingsListSectionHeaderInitializer
  if type(makeHeader) == "function" and type(layout) == "table" and type(layout.AddInitializer) == "function" then
    layout:AddInitializer(makeHeader(text))
  end
end

-- A fold-out section titled `text`: returns fold(init), which makes a
-- checkbox initializer of the section show only while it is open (closed
-- on every opening of the window). Without Blizzard's maker, or when it
-- fails, the section is a plain header and fold does nothing (every row
-- shown, the look before fold-outs).
-- Seen in the client (2026-12-05): CreateSettingsExpandableSectionInitializer
-- exists on Forever, but its initializer and template leave GetExtent,
-- CalculateHeight and OnExpandedChanged to the user (errors while drawing
-- and on the click), as Blizzard's keybindings page does with a template of
-- its own. Ours: AnotherHUDSettingsSectionTemplate (UI/SettingsSection.xml,
-- inherits SettingsExpandableSectionTemplate) with the mixin below; the
-- initializer answers SECTION_EXTENT. Checked in the client (2026-12-05):
-- the template loads, the arrow turns and the rows fold.
local SECTION_EXTENT = 25
local SECTION_TEMPLATE = "AnotherHUDSettingsSectionTemplate"

-- The section frame's mixin (a global: the XML template names it). Only our
-- own frames of our template get it.
local Section = {}
local function arrow(frame, expanded)
  local right = frame.Button and frame.Button.Right
  if right and right.SetAtlas then
    right:SetAtlas(expanded and "Options_ListExpand_Right_Expanded" or "Options_ListExpand_Right", true)
  end
end
function Section:Init(initializer)
  local base = rawget(_G, "SettingsExpandableSectionMixin")
  if type(base) == "table" and type(base.Init) == "function" then base.Init(self, initializer) end
  arrow(self, type(initializer) == "table" and type(initializer.data) == "table" and initializer.data.expanded == true)
end
function Section:CalculateHeight() return SECTION_EXTENT end
-- After a click: the arrow, then Blizzard's list re-reads every row's shown
-- predicate (SettingsInbound.RepairDisplay, the panel's own public call).
function Section:OnExpandedChanged(expanded)
  arrow(self, expanded)
  local inbound = rawget(_G, "SettingsInbound")
  if type(inbound) == "table" and type(inbound.RepairDisplay) == "function" then inbound.RepairDisplay() end
end
_G.AnotherHUDSettingsSectionMixin = Section

local function section(api, layout, text)
  local make = rawget(_G, "CreateSettingsExpandableSectionInitializer")
  if type(make) == "function" and type(layout) == "table" and type(layout.AddInitializer) == "function" then
    local ok, sec = pcall(make, text)
    if ok and type(sec) == "table" then
      sec.frameTemplate = SECTION_TEMPLATE
      sec.GetExtent = function() return SECTION_EXTENT end
      layout:AddInitializer(sec)
      return function(init)
        if type(init) == "table" and type(init.AddShownPredicate) == "function" then
          init:AddShownPredicate(function() return type(sec.data) == "table" and sec.data.expanded == true end)
        end
      end
    end
  end
  header(api, layout, text)
  return function() end
end

-- One checkbox that turns QoL module `id` on or off (through the Edit Mode
-- checklist's toggle); returns its initializer.
local function moduleBox(api, types, category, id, label, tooltip)
  local setting = api.RegisterProxySetting(category, "ANOTHERHUD_QOL_" .. id:upper(), types.Boolean or "boolean",
    L[label], false, function() return ns.Modules.isEnabled(id) end,
    function(v) ns.EditMode.Checklist.toggle(id, v and true or false) end)
  return api.CreateCheckbox(category, setting, L[tooltip])
end

-- The plain QoL switches at the top of the page (the Windows switch opens
-- its own section). `sub`: the page is its own sub-page (no header
-- repeating its title).
local function qolSection(api, types, category, layout, sub)
  local groups = {}
  for _, g in ipairs(Settings.qolGroups()) do
    if g.id ~= "qolwindows" then groups[#groups + 1] = g end
  end
  if #groups == 0 or type(api.CreateCheckbox) ~= "function" then return end
  if not sub then header(api, layout, L["Quality of life"]) end
  for _, group in ipairs(groups) do
    moduleBox(api, types, category, group.id, group.label, group.tooltip)
  end
end

-- The switches of a group (`spec.group`) in define order.
function Settings.groupModules(group)
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.group == group then out[#out + 1] = { id = spec.id, label = spec.label, tooltip = spec.tooltip } end
  end
  return out
end

-- The NPC shortcuts (`group == "npc"`, QoL/Gossip.lua, QoL/Merchant.lua) in
-- define order.
function Settings.npcShortcuts()
  return Settings.groupModules("npc")
end

-- A group's fold-out titled `title`: one checkbox per switch that turns its
-- module on or off (off by default); nothing when the group is empty.
-- NPC shortcuts ("npc"), Looting ("loot", QoL/Loot.lua) and Quests
-- ("quests", QoL/Quests.lua), Mail ("mail", QoL/Mail.lua), Items ("items", QoL/Items.lua), Requests
-- ("requests", QoL/Requests.lua) and Errors ("errors", QoL/Errors.lua).
local function groupSection(api, types, category, layout, group, title)
  local list = Settings.groupModules(group)
  if #list == 0 or type(api.CreateCheckbox) ~= "function" then return end
  local fold = section(api, layout, L[title])
  for _, item in ipairs(list) do
    fold(moduleBox(api, types, category, item.id, item.label, item.tooltip))
  end
end

-- The "Tooltip" fold-out: Class colors and Show target (options of the
-- Tooltip module, on by default; also in the Tooltip's Edit Mode panel).
-- Nothing when the Tooltip module is not defined.
local TOOLTIP_BOXES = {
  { key = "classColor", label = "Class colors", tooltip = "Colors a player's name in the tooltip by their class." },
  { key = "showTarget", label = "Show target", tooltip = "Adds a line with the unit's target to the tooltip." },
  { key = "guildRank", label = "Show guild rank", tooltip = "Adds the guild rank to a player's guild line." },
  { key = "showIds", label = "Show item / spell IDs", tooltip = "Adds an ID line to item and spell tooltips." },
}
local function tooltipSection(api, types, category, layout)
  if not ns.Modules.get("tooltip") or type(api.CreateCheckbox) ~= "function" then return end
  local fold = section(api, layout, L["Tooltip"])
  for _, box in ipairs(TOOLTIP_BOXES) do
    local key = box.key
    local setting = api.RegisterProxySetting(category, "ANOTHERHUD_TOOLTIP_" .. key:upper(),
      types.Boolean or "boolean", L[box.label], true,
      function() return ns.Options.get("tooltip", key) == true end,
      function(v) ns.Options.set("tooltip", key, v and true or false) end)
    fold(api.CreateCheckbox(category, setting, L[box.tooltip]))
  end
end

-- The "Camera" fold-out: Camera follow (dropdown) and
-- Reduce camera motion (checkbox); options of the `camera` module
-- (QoL/Camera.lua), all at their default until changed. Nothing when the
-- module is not defined.
local function cameraDropdown(api, types, category, fold, key, label, tooltip, choices, module)
  module = module or "camera"
  local setting = api.RegisterProxySetting(category, "ANOTHERHUD_" .. module:upper() .. "_" .. key:upper(),
    types.String or "string", L[label], "default",
    function() return ns.Options.get(module, key) end,
    function(v) ns.Options.set(module, key, v) end)
  fold(api.CreateDropdown(category, setting, function()
    local c = api.CreateControlTextContainer()
    for _, choice in ipairs(choices) do c:Add(choice[1], L[choice[2]]) end
    return c:GetData()
  end, L[tooltip]))
end

local function cameraSection(api, types, category, layout)
  if not ns.Modules.get("camera") or type(api.CreateCheckbox) ~= "function"
    or type(api.CreateDropdown) ~= "function" then return end
  local fold = section(api, layout, L["Camera"])
  cameraDropdown(api, types, category, fold, "follow", "Camera follow",
    "How the camera follows you while you move.", ns.QoLCameraRules.followChoices())
  local setting = api.RegisterProxySetting(category, "ANOTHERHUD_CAMERA_CALM", types.Boolean or "boolean",
    L["Reduce camera motion"], false,
    function() return ns.Options.get("camera", "calm") == true end,
    function(v) ns.Options.set("camera", "calm", v and true or false) end)
  fold(api.CreateCheckbox(category, setting, L["Turns off camera bobbing and makes the camera turn more gently."]))
end

-- The "Graphics" fold-out: HDR output (checkbox) and HDR strength, Grass
-- density, View distance and Bloom (dropdowns); options of the `graphics`
-- module (QoL/Graphics.lua), all at their default until changed. Nothing
-- when the module is not defined.
local function graphicsSection(api, types, category, layout)
  if not ns.Modules.get("graphics") or type(api.CreateCheckbox) ~= "function"
    or type(api.CreateDropdown) ~= "function" then return end
  local R = ns.QoLGraphicsRules
  local fold = section(api, layout, L["Graphics"])
  local setting = api.RegisterProxySetting(category, "ANOTHERHUD_GRAPHICS_HDR", types.Boolean or "boolean",
    L["HDR output"], false,
    function() return ns.Options.get("graphics", "hdr") == true end,
    function(v) ns.Options.set("graphics", "hdr", v and true or false) end)
  fold(api.CreateCheckbox(category, setting, L["Needs HDR switched on in Windows and a monitor that supports it."]))
  local rows = {
    { "hdrFactor", "HDR strength", "How strongly HDR lighting can exceed normal white.", R.hdrFactorChoices() },
    { "grass", "Grass density", "How much grass and small ground clutter is drawn.", R.grassChoices() },
    { "distance", "View distance", "How far terrain and objects are drawn.", R.distanceChoices() },
    { "bloom", "Bloom", "How strong the glow around bright light is.", R.bloomChoices() },
  }
  for _, row in ipairs(rows) do
    cameraDropdown(api, types, category, fold, row[1], row[2], row[3], row[4], "graphics")
  end
end

-- The QoL windows (children `qol:<id>` of `qolwindows`), in define order.
function Settings.qolWindows()
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.parent == "qolwindows" and type(spec.entry) == "table" then
      out[#out + 1] = { id = spec.id, entryId = spec.entry.id, label = spec.label }
    end
  end
  return out
end

-- A window's own tick (its saved flag): ticked even while the switch is off.
local function windowTicked(id)
  local saved = ns.DB.profile().modules[id]
  return type(saved) == "table" and saved.enabled == true
end

-- The "Windows" fold-out under Quality of life: the Windows switch first,
-- then one checkbox per window (QoL/Windows.lua setChecked). Reset all windows is on each window
-- box's Edit Mode panel instead: Forever's CreateSettingsButtonInitializer
-- takes no click handler (checked in the client 2026-12-04, it asserted).
local function windowsSection(api, types, category, layout)
  local windows = Settings.qolWindows()
  local switch = ns.Modules.get("qolwindows")
  if (#windows == 0 and not switch) or type(api.CreateCheckbox) ~= "function" then return end
  local fold = section(api, layout, L["Windows"])
  if switch then fold(moduleBox(api, types, category, switch.id, switch.label, switch.tooltip)) end
  for _, w in ipairs(windows) do
    local id = w.id
    local setting = api.RegisterProxySetting(category, "ANOTHERHUD_QOL_WINDOW_" .. w.entryId:upper(),
      types.Boolean or "boolean", L[w.label], false, function() return windowTicked(id) end,
      function(v) ns.QoL.Windows.setChecked(id, v and true or false) end)
    fold(api.CreateCheckbox(category, setting, L["Move in Edit Mode"]))
  end
end

-- The options page a module id belongs to: "bars" (an action bar module,
-- `group == "actionbars"` or a `ring:` button), "qol" (a QoL module, an NPC shortcut, Fast loot, a quick quest, Open all mail, Auto-type DELETE, a request switch or a `qol:` window) or
-- "general" (everything else, nil and unknown ids too). A page name passes
-- through as is.
function Settings.pageOf(id)
  if id == "general" or id == "bars" or id == "qol" then return id end
  if type(id) ~= "string" then return "general" end
  if string.sub(id, 1, 5) == "ring:" then return "bars" end
  local spec = ns.Modules.get(id)
  if spec and spec.group == "actionbars" then return "bars" end
  if (spec and (spec.qol == true or spec.group == "npc" or spec.group == "loot"
    or spec.group == "quests" or spec.group == "mail" or spec.group == "items"
    or spec.group == "requests" or spec.group == "errors" or spec.group == "camera" or spec.group == "screenshots" or spec.group == "graphics")) or string.sub(id, 1, 4) == "qol:" then
    return "qol"
  end
  return "general"
end

-- General: skin, font, outline, text shadow (all frames).
-- Profiles ------------------------------------------------------------------
-- A profile holds the look and options of the frames, bars and QoL switches
-- (account-wide); each character remembers its own (ns.chardb.profile). A
-- switch needs a /reload; nothing re-applies live.

function Settings.profileChoices() return ns.DB.profileNames() end

-- Makes `name` this character's profile; false for an unknown one. Says to
-- reload unless it already is the one in use.
function Settings.pickProfile(name)
  local before = ns.DB.chosenProfile()
  if not ns.DB.setProfile(name) then return false end
  if name ~= before then ns.Util.say(string.format(L["Profile %s: type /reload to apply"], name)) end
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.refresh then ns.UI.OptionsWindow.refresh() end
  return true
end

-- Creates a profile as a copy of the current one and switches to it; false
-- (and a chat line) for a name that is empty, too long or taken.
function Settings.newProfile(name)
  local clean = ns.ProfileRules.validName(name, ns.DB.profileNames())
  if not clean or not ns.DB.copyProfile(clean) then
    ns.Util.say(L["Not a usable profile name (1 to 24 characters, not taken)"])
    return false
  end
  ns.Util.say(string.format(L["Profile %s: type /reload to apply"], clean))
  return true
end

-- Deletes a profile (not Default, not the one in use, not an unknown one).
function Settings.removeProfile(name)
  if not ns.DB.deleteProfile(name) then
    ns.Util.say(L["Can't delete that profile (Default, the one in use, or unknown)"])
    return false
  end
  ns.Util.say(string.format(L["Profile %s deleted"], name))
  return true
end

-- /ahud profile [use|new|delete <name>]: the same through chat (the buttons
-- and popups below are UNVERIFIED on Forever).
function Settings.profileCommand(msg)
  local word, arg = string.match(tostring(msg or ""), "^%s*(%S*)%s*(.-)%s*$")
  word = string.lower(word or "")
  if word == "use" then
    if not Settings.pickProfile(ns.DB.findProfile(arg)) then
      ns.Util.say(string.format(L["No profile named %s"], arg))
    end
  elseif word == "new" then
    Settings.newProfile(arg)
  elseif word == "delete" then
    Settings.removeProfile(ns.DB.findProfile(arg) or arg)
  else
    ns.Util.say(string.format(L["Profiles: %s (in use: %s)"], table.concat(ns.DB.profileNames(), ", "), ns.DB.chosenProfile()))
  end
end

-- UNVERIFIED (check in client): StaticPopupDialogs entries with an edit box
-- (hasEditBox; the box is self.editBox / self.EditBox) on Forever.
local function profileDialogs()
  local all = rawget(_G, "StaticPopupDialogs")
  if type(all) ~= "table" or all.ANOTHERHUD_PROFILE_NEW then return end
  local function box(self)
    if type(self) ~= "table" then return nil end
    return self.editBox or self.EditBox or (type(self.GetEditBox) == "function" and self:GetEditBox()) or nil
  end
  local function dialog(text, accept)
    return { text = text, button1 = rawget(_G, "ACCEPT") or L["OK"], button2 = rawget(_G, "CANCEL") or L["Cancel"],
      hasEditBox = 1, maxLetters = ns.ProfileRules.MAX,
      OnAccept = function(self) local b = box(self); if b then accept(b:GetText()) end end,
      EditBoxOnEnterPressed = function(self)
        local parent = self:GetParent()
        accept(self:GetText())
        if parent and parent.Hide then parent:Hide() end
      end,
      timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3 }
  end
  all.ANOTHERHUD_PROFILE_NEW = dialog(L["Name of the new profile (a copy of this one):"], Settings.newProfile)
  all.ANOTHERHUD_PROFILE_DELETE = dialog(L["Type the name of the profile to delete (characters using it fall back to Default):"], Settings.removeProfile)
end

local function showProfileDialog(which)
  profileDialogs()
  local show = rawget(_G, "StaticPopup_Show")
  if type(show) == "function" then show(which) end
end
Settings.showProfileDialog = showProfileDialog

-- The "Profiles" fold-out of the General page: the dropdown, and the New
-- profile / Delete profile buttons (the 5-argument button form can assert on
-- Forever, hence the pcall; /ahud profile does the same by chat).
local function profilesSection(api, types, category, layout)
  if type(api.CreateDropdown) ~= "function" then return end
  local fold = section(api, layout, L["Profiles"])
  local setting = api.RegisterProxySetting(category, "ANOTHERHUD_PROFILE", types.String or "string", L["Profile"],
    ns.DB.DEFAULT_PROFILE, function() return ns.DB.chosenProfile() end, function(v) Settings.pickProfile(v) end)
  fold(api.CreateDropdown(category, setting, function()
    local c = api.CreateControlTextContainer()
    for _, name in ipairs(Settings.profileChoices()) do c:Add(name, name) end
    return c:GetData()
  end, L["The profile this character uses. Changing it needs a /reload."]))
  pcall(function()
    local button = rawget(_G, "CreateSettingsButtonInitializer")
    if type(button) ~= "function" or type(layout) ~= "table" or type(layout.AddInitializer) ~= "function" then return end
    local function add(text, which, tip)
      local init = button(L["Profiles"], text, function() showProfileDialog(which) end, tip, true)
      layout:AddInitializer(init)
      fold(init)
    end
    add(L["New profile..."], "ANOTHERHUD_PROFILE_NEW", L["Creates a profile as a copy of this one"])
    add(L["Delete profile..."], "ANOTHERHUD_PROFILE_DELETE", L["Deletes a profile you are not using"])
  end)
end

local function generalPage(api, types, category, layout)
  dropdown(api, types, category, "ANOTHERHUD_SKIN", "skin", "Skin", "Border and decoration style of all frames and bars. Blizzard needs a /reload for the bars.",
    Settings.skinChoices(), ns.Theme.skinChoices[1])
  dropdown(api, types, category, "ANOTHERHUD_FONT", "fontFace", "Font", "Font of the texts of all frames and bars.",
    ns.Fonts.names, ns.Fonts.SKIN)
  dropdown(api, types, category, "ANOTHERHUD_OUTLINE", "fontOutline", "Outline",
    "Dark edge around the letters of all frames and bars.", ns.Fonts.outlineChoices, "Thin")
  -- Checked in the client: Settings.CreateCheckbox and
  -- Settings.VarType.Boolean on Forever.
  if type(api.CreateCheckbox) == "function" then
    local shadow = api.RegisterProxySetting(category, "ANOTHERHUD_SHADOW", types.Boolean or "boolean",
      L["Text shadow"], false, function() return Settings.current("fontShadow") end,
      function(v) Settings.setAll("fontShadow", v) end)
    api.CreateCheckbox(category, shadow, L["A soft shadow under the texts of all frames and bars."])
  end
  profilesSection(api, types, category, layout)
end

-- The action bar modules (`group == "actionbars"`, `kind == "bar"`) in define
-- order, for the Action bars page. The micro menu, bag bar and rings are
-- `kind = "misc"` and have no box.
function Settings.bars()
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.group == "actionbars" and spec.kind == "bar" then
      out[#out + 1] = { id = spec.id, label = spec.label, tooltip = spec.tooltip }
    end
  end
  return out
end

-- Turns a bar's look on (skinned now) or off. Returns true when the change
-- needs a /reload (Blizzard's bar is hidden and can't be given back live).
-- Turning on: a bar with its own frame (a default position) is created,
-- placed and registered by the Edit Mode glue; a bar on a Blizzard panel is
-- created once (guarded: it may exist already) and its settings go onto
-- that panel (System.attachAll skips the attached ones).
function Settings.toggleBar(id, on)
  if not on then return ns.Modules.setEnabled(id, false) end
  ns.Modules.setEnabled(id, true)
  local spec = ns.Modules.get(id)
  if spec and spec.defaultPosition and ns.EditMode and ns.EditMode.Glue then
    ns.EditMode.Glue.registerAll()
  elseif spec and spec.create then
    ns.Combat.after("create:" .. id, function()
      if not spec.frame then spec.create(spec) end
    end)
  end
  if ns.EditMode and ns.EditMode.System then ns.EditMode.System.attachAll() end
  return false
end

-- Action bars: a box per bar and the Rings... button. `sub` is true when
-- the page has its own sub-page; else it sits on the main page under its
-- own header. Nothing at all without bars.
local function barsPage(api, types, category, layout, sub)
  local bars = Settings.bars()
  if #bars == 0 then return end
  if not sub then header(api, layout, L["Action bars"]) end
  if type(api.CreateCheckbox) == "function" then
    for _, bar in ipairs(bars) do
      local id = bar.id
      local setting = api.RegisterProxySetting(category, "ANOTHERHUD_BAR_" .. id:upper(), types.Boolean or "boolean",
        L[bar.label], true, function() return ns.Modules.isEnabled(id) end,
        function(v) if Settings.toggleBar(id, v and true or false) then ns.Util.say(L["Type /reload to apply"]) end end)
      api.CreateCheckbox(category, setting, L["Turns this bar's look on or off"])
    end
  end
  -- "Rings...": the radial menu's setup window (UI/RingSetup.lua).
  -- UNVERIFIED (check in client): the 5-argument form works on Forever (it
  -- did in AnotherBars; AnotherHUD's Windows page found the same function
  -- asserting on 2026-12-04), so the pcall keeps the page building.
  pcall(function()
    local button = rawget(_G, "CreateSettingsButtonInitializer")
    if type(button) == "function" and type(layout) == "table" and type(layout.AddInitializer) == "function" then
      layout:AddInitializer(button(L["Rings"], L["Rings..."], function()
        if ns.UI.RingSetup then ns.UI.RingSetup.open() end
      end, L["Opens the radial menu setup"], true))
    end
  end)
end

-- Quality of life: the plain switches, then the NPC shortcuts, Looting,
-- Quests, Mail, Items, Requests, Errors, Tooltip, Camera, Screenshots, Graphics and Windows fold-outs. `sub`: the page is its own sub-page.
local function qolPage(api, types, category, layout, sub)
  qolSection(api, types, category, layout, sub)
  groupSection(api, types, category, layout, "npc", "NPC shortcuts")
  groupSection(api, types, category, layout, "loot", "Looting")
  groupSection(api, types, category, layout, "quests", "Quests")
  groupSection(api, types, category, layout, "mail", "Mail")
  groupSection(api, types, category, layout, "items", "Items")
  groupSection(api, types, category, layout, "requests", "Requests")
  groupSection(api, types, category, layout, "errors", "Errors")
  tooltipSection(api, types, category, layout)
  cameraSection(api, types, category, layout)
  groupSection(api, types, category, layout, "screenshots", "Screenshots")
  graphicsSection(api, types, category, layout)
  windowsSection(api, types, category, layout)
end

-- A sub-page of `parent` named `name`: category, layout; nil when the
-- client has no subcategory call, it fails or it gives no layout (the page
-- then goes onto the main page, category and layout together). UNVERIFIED (check in client): Settings.
-- RegisterVerticalLayoutSubcategory(parent, name) exists on Forever and
-- returns the subcategory and its layout; a subcategory needs no
-- RegisterAddOnCategory of its own.
local function subPage(api, parent, name)
  if type(api.RegisterVerticalLayoutSubcategory) ~= "function" then return end
  local ok, sub, layout = pcall(api.RegisterVerticalLayoutSubcategory, parent, name)
  if ok and sub and layout then return sub, layout end
end

local categories -- page name -> registered category, for open()

function Settings.register()
  local api = rawget(_G, "Settings")
  if type(api) ~= "table" or type(api.RegisterVerticalLayoutCategory) ~= "function" then return end
  local main, layout = api.RegisterVerticalLayoutCategory("AnotherHUD")
  local types = api.VarType or {}
  generalPage(api, types, main, layout)
  local barsCat, barsLayout = subPage(api, main, L["Action bars"])
  barsPage(api, types, barsCat or main, barsLayout or layout, barsCat ~= nil)
  local qolCat, qolLayout = subPage(api, main, L["Quality of life"])
  qolPage(api, types, qolCat or main, qolLayout or layout, qolCat ~= nil)
  api.RegisterAddOnCategory(main)
  -- only now: open() never sees a half-built page
  categories = { general = main, bars = barsCat or main, qol = qolCat or main }
end

-- Opens the page of module `id` (or the page named `id`: "general", "bars",
-- "qol"); the General page for an unknown id and for none.
function Settings.open(id)
  local api = rawget(_G, "Settings")
  if not categories or type(api) ~= "table" or type(api.OpenToCategory) ~= "function" then return end
  local target = categories[Settings.pageOf(id)] or categories.general
  api.OpenToCategory(target:GetID())
end

-- The TOC version ("dev" when C_AddOns is missing).
function Settings.version()
  local addons = rawget(_G, "C_AddOns")
  local v = type(addons) == "table" and addons.GetAddOnMetadata and addons.GetAddOnMetadata("AnotherHUD", "Version")
  return type(v) == "string" and v or "dev"
end

-- /abars <word>: "" opens the Action bars page, "rings" the ring setup,
-- "fade" says the fade report, "version" (and any other word) the version.
function Settings.barsCommand(msg)
  local word = string.lower(string.match(tostring(msg or ""), "^%s*(%S*)") or "")
  if word == "" then
    Settings.open("bars")
  elseif word == "rings" then
    if ns.UI.RingSetup and ns.UI.RingSetup.open then ns.UI.RingSetup.open() end
  elseif word == "fade" then
    local fade = ns.Skin and ns.Skin.Fade
    if fade and fade.report then
      for _, line in ipairs(fade.report()) do ns.Util.say(line) end
    end
  else
    ns.Util.say(string.format(L["version %s"], Settings.version()))
  end
end

-- /ahud and /anotherhud open the page; /abars and /anotherbars the Action
-- bars page (barsCommand).
function Settings.registerSlash()
  if type(rawget(_G, "SlashCmdList")) ~= "table" then return end
  _G.SLASH_ANOTHERHUD1, _G.SLASH_ANOTHERHUD2 = "/ahud", "/anotherhud"
  _G.SlashCmdList.ANOTHERHUD = function(msg)
    local rest = string.match(tostring(msg or ""), "^%s*[Pp][Rr][Oo][Ff][Ii][Ll][Ee]%s*(.*)$")
    if rest then Settings.profileCommand(rest) else Settings.open() end
  end
  _G.SLASH_ANOTHERBARS1, _G.SLASH_ANOTHERBARS2 = "/abars", "/anotherbars"
  _G.SlashCmdList.ANOTHERBARS = function(msg) Settings.barsCommand(msg) end
end

ns.UI.Settings = Settings

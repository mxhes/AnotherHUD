local ADDON, ns = ...

-- The options helpers and the entry points of the options window (the rows
-- themselves are Core/OptionsPages.lua, the window UI/OptionsWindow.lua):
-- skinChoices / current / setAll (the look options of all frames), qolGroups /
-- groupModules / qolWindows / bars / toggleBar (what the pages list), the
-- profile functions and dialogs, open (routes to the window), register (a
-- one-button page in Blizzard's Settings panel) and the slash commands.
-- Adapted from AnotherBars UI/Settings.lua. The pure parts are tested;
-- register / open touch the client.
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
-- does not take; else true and whether the action bars need a /reload.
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
  -- A skin with its own bar texture (Blizzard) shows it on every frame that
  -- follows the look (LookRules.textureOf), so nothing is pinned here.
  -- the action bars restyle (prints the /reload line itself when needed)
  local reload = false
  if ns.ActionBars and ns.ActionBars.Style then reload = ns.ActionBars.Style.changed(key) == true end
  -- an open options window shows the new value (and look); the minimap button follows the skin
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.refresh then ns.UI.OptionsWindow.refresh() end
  if ns.UI.MinimapButton and ns.UI.MinimapButton.repaint then ns.UI.MinimapButton.repaint() end
  return true, reload
end

-- The global Frame look rows (Core/LookRules.lua): Bar texture, Border,
-- Background, Background opacity of the active profile, under every frame's
-- own Edit Mode pick.
local LOOK_LISTS = { barTexture = "textures", border = "borders", background = "backgrounds" }

function Settings.look(key)
  return ns.LookRules.global()[key]
end

-- Re-applies every module that draws a frame (Options.set does the same per
-- option) and restyles the action bars; out of combat only.
local function lookChanged()
  for _, spec in ipairs(ns.Modules.list()) do
    if type(spec.apply) == "function" and spec.frame then
      ns.Combat.after("apply:" .. spec.id, function() spec.apply(spec) end)
    end
  end
  if ns.ActionBars and ns.ActionBars.Style then ns.ActionBars.Style.changed("look") end
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.refresh then ns.UI.OptionsWindow.refresh() end
end

-- Stores one row (false for an unknown row or a value it does not take).
function Settings.setLook(key, value)
  local rules = ns.LookRules
  local value2 = value
  if key == "opacity" then
    if not ns.Util.isNumber(value) then return false end
    local o = rules.OPACITY
    value2 = ns.Util.clamp(o.min + math.floor((value - o.min) / o.step + 0.5) * o.step, o.min, o.max)
  elseif LOOK_LISTS[key] then
    local ok = false
    for _, v in ipairs(rules[LOOK_LISTS[key]]) do
      if v == value then ok = true end
    end
    if not ok then return false end
  else
    return false
  end
  local profile = ns.DB.profile()
  if type(profile.look) ~= "table" then profile.look = {} end
  profile.look[key] = value2
  lookChanged()
  return true
end

-- "Reset to skin": the four global rows back to Follow skin / 100; a
-- frame's own picks stay.
function Settings.resetLook()
  ns.DB.profile().look = nil
  lookChanged()
end

-- The Skin dropdown (kept for the callers and tests of before).
function Settings.currentSkin() return Settings.current("skin") end
function Settings.setSkin(value) return Settings.setAll("skin", value) end

-- The QoL group modules (`qol = true`) in define order, for the page.
function Settings.qolGroups()
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.qol then out[#out + 1] = { id = spec.id, label = spec.label, tooltip = spec.tooltip } end
  end
  return out
end

-- The switches of a group (`spec.group`) in define order.
function Settings.groupModules(group)
  local out = {}
  for _, spec in ipairs(ns.Modules.list()) do
    if spec.group == group then out[#out + 1] = { id = spec.id, label = spec.label, tooltip = spec.tooltip } end
  end
  return out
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

-- The options page a module id belongs to (see OptionsPages.pageOf).
function Settings.pageOf(id) return ns.OptionsPages.pageOf(id) end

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
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.refresh then ns.UI.OptionsWindow.refresh() end
  return true
end

-- Deletes a profile (not Default, not the one in use, not an unknown one).
function Settings.removeProfile(name)
  if not ns.DB.deleteProfile(name) then
    ns.Util.say(L["Can't delete that profile (Default, the one in use, or unknown)"])
    return false
  end
  ns.Util.say(string.format(L["Profile %s deleted"], name))
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.refresh then ns.UI.OptionsWindow.refresh() end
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
  all.ANOTHERHUD_PROFILE_DELETE = dialog(L["Type the name of the profile to delete (characters using it fall back to Default):"], function(text)
    Settings.removeProfile(ns.DB.findProfile(text) or text)
  end)
end

local function showProfileDialog(which)
  profileDialogs()
  local show = rawget(_G, "StaticPopup_Show")
  if type(show) == "function" then show(which) end
end
Settings.showProfileDialog = showProfileDialog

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

-- The "AnotherHUD" entry in Blizzard's Settings panel: one page with a button
-- that opens our own window (UI/OptionsWindow.lua). UNVERIFIED (check in
-- client): Settings.RegisterCanvasLayoutCategory(frame, name) and
-- RegisterAddOnCategory on Forever (AnotherLedger uses them); nothing
-- happens when either is missing.
function Settings.register()
  local api = rawget(_G, "Settings")
  if type(api) ~= "table" or type(api.RegisterCanvasLayoutCategory) ~= "function"
    or type(api.RegisterAddOnCategory) ~= "function" then return end
  local page = CreateFrame("Frame")
  local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
  title:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -16)
  title:SetText("AnotherHUD")
  local button = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
  button:SetSize(220, 24)
  button:SetPoint("TOPLEFT", page, "TOPLEFT", 16, -52)
  button:SetText(L["Open AnotherHUD options"])
  button:SetScript("OnClick", function() Settings.open() end)
  page.OnCommit, page.OnDefault, page.OnRefresh = function() end, function() end, function() end
  local ok, category = pcall(api.RegisterCanvasLayoutCategory, page, "AnotherHUD")
  if not ok or not category then return end
  api.RegisterAddOnCategory(category)
  Settings.stub = page
end

-- Opens the window on the page of module `id` (or the page named `id`:
-- "general", "bars", "qol", "profiles", "about"); the page last shown for
-- none, General for an unknown id.
function Settings.open(id)
  if ns.UI.OptionsWindow and ns.UI.OptionsWindow.open then ns.UI.OptionsWindow.open(id) end
end


-- The TOC version ("dev" when C_AddOns is missing).
function Settings.version()
  local addons = rawget(_G, "C_AddOns")
  local v = type(addons) == "table" and addons.GetAddOnMetadata and addons.GetAddOnMetadata("AnotherHUD", "Version")
  -- the packager fills in the TOC's @project-version@; unpackaged it stays as is
  if type(v) ~= "string" or v == "" or string.sub(v, 1, 1) == "@" then return "dev" end
  return v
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

-- /ahud minimap: shows or hides the minimap button.
function Settings.minimapCommand()
  local button = ns.UI.MinimapButton
  if button and ns.db then button.setShown(ns.db.minimapButton == false) end
end

-- /ahud setup: the first-run setup again, from step 1.
function Settings.setupCommand()
  local wizard = ns.UI.SetupWizard
  if wizard and wizard.open then wizard.open(1) end
end

-- /ahud and /anotherhud open the page; /abars and /anotherbars the Action
-- bars page (barsCommand).
function Settings.registerSlash()
  if type(rawget(_G, "SlashCmdList")) ~= "table" then return end
  _G.SLASH_ANOTHERHUD1, _G.SLASH_ANOTHERHUD2 = "/ahud", "/anotherhud"
  _G.SlashCmdList.ANOTHERHUD = function(msg)
    local rest = string.match(tostring(msg or ""), "^%s*[Pp][Rr][Oo][Ff][Ii][Ll][Ee]%s*(.*)$")
    if rest then
      Settings.profileCommand(rest)
    elseif string.lower(string.match(tostring(msg or ""), "^%s*(%S*)") or "") == "minimap" then
      Settings.minimapCommand()
    elseif string.lower(string.match(tostring(msg or ""), "^%s*(%S*)") or "") == "setup" then
      Settings.setupCommand()
    else
      Settings.open()
    end
  end
  _G.SLASH_ANOTHERBARS1, _G.SLASH_ANOTHERBARS2 = "/abars", "/anotherbars"
  _G.SlashCmdList.ANOTHERBARS = function(msg) Settings.barsCommand(msg) end
end

ns.UI.Settings = Settings

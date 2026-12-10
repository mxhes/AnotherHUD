local ADDON, ns = ...

-- The options window as data (UI/OptionsWindow.lua draws it): pages, their
-- sections and the rows in them. Plain Lua; every client call sits inside a
-- row's get / set / click, never at load. The rows read and write through
-- the same helpers the old Blizzard page used (UI/Settings.lua: current,
-- setAll, bars, toggleBar, ...), ns.Modules, ns.Options and the Edit Mode
-- checklist, so a value set here is the value everywhere.
--
-- page    = { id, label, sections = { section... } }
-- section = { id, label, fold = boolean, rows = { row... } }   (fold = false: no header)
-- row     = { type, id, label, tooltip, get, set }
--   type "checkbox": get() -> boolean, set(boolean)
--   type "dropdown": get() -> value, set(value), choices() -> { { value, label }... }
--   type "button":   click()
--   type "text":     text (a line of plain text; label is the optional title)
-- A row for a module's switch also has `module = <module id>`.
-- Texts are the English keys; the window passes them through ns.L.
local OptionsPages = {}

local function settings() return ns.UI and ns.UI.Settings end

local function say(msg) if ns.Util and ns.Util.say then ns.Util.say(msg) end end

local function pairsOf(list)
  local out = {}
  for _, v in ipairs(list or {}) do out[#out + 1] = { v, v } end
  return out
end

-- A row that turns QoL module `item.id` on or off through the Edit Mode
-- checklist (the module owns its toggle).
local function moduleRow(item)
  local id = item.id
  return { type = "checkbox", id = "mod:" .. id, module = id, label = item.label, tooltip = item.tooltip,
    get = function() return ns.Modules.isEnabled(id) end,
    set = function(v) ns.EditMode.Checklist.toggle(id, v and true or false) end }
end

-- A checkbox on option `key` of module `module` (default `default`).
local function optionBox(module, key, label, tooltip, default)
  return { type = "checkbox", id = module .. ":" .. key, label = label, tooltip = tooltip,
    get = function()
      local v = ns.Options.get(module, key)
      if v == nil then return default == true end
      return v == true
    end,
    set = function(v) ns.Options.set(module, key, v and true or false) end }
end

-- A dropdown on option `key` of module `module`; `choices` is a list of
-- { value, label }.
local function optionDropdown(module, key, label, tooltip, choices)
  return { type = "dropdown", id = module .. ":" .. key, label = label, tooltip = tooltip,
    get = function() return ns.Options.get(module, key) end,
    set = function(v) ns.Options.set(module, key, v) end,
    choices = function() return choices end }
end

-- General -------------------------------------------------------------------
-- The Frame look rows: the global Bar texture, Border, Background and
-- Background opacity under every frame's own Edit Mode pick (Core/LookRules.lua).
local function framelookSection()
  local S = settings()
  local R = ns.LookRules
  local function lookDropdown(key, label, tooltip, list)
    return { type = "dropdown", id = "look:" .. key, label = label, tooltip = tooltip,
      get = function() return S.look(key) end,
      set = function(v) S.setLook(key, v) end,
      choices = function() return pairsOf(list) end }
  end
  return { id = "framelook", label = "Frame look", fold = false, rows = {
    { type = "text", id = "look-title", label = "Frame look",
      text = "applies to every frame, bar and window; a frame's own pick in Edit Mode wins" },
    lookDropdown("barTexture", "Bar texture", "Look of the bar fill on all frames and bars.", R.textures),
    lookDropdown("border", "Border", "Edge of all frames, bars and windows.", R.borders),
    lookDropdown("background", "Background", "Fill behind all frames, bars and windows.", R.backgrounds),
    { type = "slider", id = "look:opacity", label = "Background opacity",
      tooltip = "How solid the fill behind all frames is; borders, bars and texts stay solid.",
      min = R.OPACITY.min, max = R.OPACITY.max, step = R.OPACITY.step,
      get = function() return S.look("opacity") end,
      set = function(v) S.setLook("opacity", v) end },
    { type = "button", id = "look-reset", label = "Reset to skin",
      tooltip = "Sets the four Frame look rows back to Follow skin; a frame's own picks stay.",
      click = function() S.resetLook() end },
  } }
end

local function generalPage()
  local S = settings()
  local function allDropdown(key, label, tooltip, list)
    return { type = "dropdown", id = "all:" .. key, label = label, tooltip = tooltip,
      get = function() return S.current(key) end,
      set = function(v) S.setAll(key, v) end,
      choices = function() return pairsOf(type(list) == "function" and list() or list) end }
  end
  return { id = "general", label = "General", sections = { { id = "look", label = "General", fold = false, rows = {
    allDropdown("skin", "Skin", "Border and decoration style of all frames and bars. Blizzard needs a /reload for the bars.",
      function() return S.skinChoices() end),
    allDropdown("fontFace", "Font", "Font of the texts of all frames and bars.", function() return ns.Fonts.names end),
    allDropdown("fontOutline", "Outline", "Dark edge around the letters of all frames and bars.",
      function() return ns.Fonts.outlineChoices end),
    { type = "checkbox", id = "all:fontShadow", label = "Text shadow",
      tooltip = "A soft shadow under the texts of all frames and bars.",
      get = function() return S.current("fontShadow") == true end,
      set = function(v) S.setAll("fontShadow", v and true or false) end },
  } }, framelookSection() } }
end

-- Action bars -----------------------------------------------------------------
local function barsPage()
  local S = settings()
  local rows = {}
  for _, bar in ipairs(S.bars()) do
    local id = bar.id
    rows[#rows + 1] = { type = "checkbox", id = "bar:" .. id, module = id, label = bar.label,
      tooltip = "Turns this bar's look on or off",
      get = function() return ns.Modules.isEnabled(id) end,
      set = function(v)
        if S.toggleBar(id, v and true or false) then say(ns.L["Type /reload to apply"]) end
      end }
  end
  rows[#rows + 1] = { type = "button", id = "rings", label = "Rings...", tooltip = "Opens the radial menu setup",
    click = function() if ns.UI.RingSetup and ns.UI.RingSetup.open then ns.UI.RingSetup.open() end end }
  return { id = "bars", label = "Action bars", sections = { { id = "bars", label = "Action bars", fold = false, rows = rows } } }
end

-- Quality of life -------------------------------------------------------------
local TOOLTIP_BOXES = {
  { "classColor", "Class colors", "Colors a player's name in the tooltip by their class." },
  { "showTarget", "Show target", "Adds a line with the unit's target to the tooltip." },
  { "guildRank", "Show guild rank", "Adds the guild rank to a player's guild line." },
  { "showIds", "Show item / spell IDs", "Adds an ID line to item and spell tooltips." },
}

local function windowTicked(id)
  local saved = ns.DB.profile().modules[id]
  return type(saved) == "table" and saved.enabled == true
end

local function qolPage()
  local S = settings()
  local sections = {}
  -- the plain switches (the Windows switch goes into its own section)
  local plain = {}
  for _, g in ipairs(S.qolGroups()) do
    if g.id ~= "qolwindows" then plain[#plain + 1] = moduleRow(g) end
  end
  if #plain > 0 then sections[#sections + 1] = { id = "switches", label = "Quality of life", fold = false, rows = plain } end

  -- Five broad fold-outs; inside, a small heading names each old group.
  local FOLDS = {
    { id = "npcmail", label = "NPCs and mail" },
    { id = "lootitems", label = "Loot and items" },
    { id = "requests", label = "Requests and messages" },
    { id = "interface", label = "Interface" },
    { id = "game", label = "Game settings" },
  }
  local rowsOf = {}
  local function add(fold, title, rows)
    if #rows == 0 then return end
    local list = rowsOf[fold] or {}
    rowsOf[fold] = list
    list[#list + 1] = { type = "text", id = "head:" .. fold .. ":" .. title, label = title, text = "" }
    for _, r in ipairs(rows) do list[#list + 1] = r end
  end
  local function group(fold, key, title)
    local rows = {}
    for _, item in ipairs(S.groupModules(key)) do rows[#rows + 1] = moduleRow(item) end
    add(fold, title, rows)
  end
  group("npcmail", "npc", "NPC shortcuts")
  group("npcmail", "quests", "Quests")
  group("npcmail", "mail", "Mail")
  group("lootitems", "loot", "Looting")
  group("lootitems", "items", "Items")
  group("requests", "requests", "Requests")
  group("requests", "errors", "Errors")

  if ns.Modules.get("tooltip") then
    local rows = {}
    for _, b in ipairs(TOOLTIP_BOXES) do rows[#rows + 1] = optionBox("tooltip", b[1], b[2], b[3], true) end
    add("interface", "Tooltip", rows)
  end
  local windows = S.qolWindows()
  local switch = ns.Modules.get("qolwindows")
  if #windows > 0 or switch then
    local rows = {}
    if switch then rows[#rows + 1] = moduleRow(switch) end
    for _, w in ipairs(windows) do
      local id = w.id
      rows[#rows + 1] = { type = "checkbox", id = "window:" .. w.entryId, module = id, label = w.label,
        tooltip = "Move in Edit Mode",
        get = function() return windowTicked(id) end,
        set = function(v) ns.QoL.Windows.setChecked(id, v and true or false) end }
    end
    add("interface", "Windows", rows)
  end
  group("interface", "screenshots", "Screenshots")

  if ns.Modules.get("camera") then
    add("game", "Camera", {
      optionDropdown("camera", "follow", "Camera follow", "How the camera follows you while you move.",
        ns.QoLCameraRules.followChoices()),
      optionBox("camera", "calm", "Reduce camera motion",
        "Turns off camera bobbing and makes the camera turn more gently.", false),
    })
  end
  if ns.Modules.get("graphics") then
    local R = ns.QoLGraphicsRules
    add("game", "Graphics", {
      optionBox("graphics", "hdr", "HDR output", "Needs HDR switched on in Windows and a monitor that supports it.", false),
      optionDropdown("graphics", "hdrFactor", "HDR strength", "How strongly HDR lighting can exceed normal white.", R.hdrFactorChoices()),
      optionDropdown("graphics", "grass", "Grass density", "How much grass and small ground clutter is drawn.", R.grassChoices()),
      optionDropdown("graphics", "distance", "View distance", "How far terrain and objects are drawn.", R.distanceChoices()),
      optionDropdown("graphics", "bloom", "Bloom", "How strong the glow around bright light is.", R.bloomChoices()),
    })
  end
  for _, f in ipairs(FOLDS) do
    if rowsOf[f.id] then sections[#sections + 1] = { id = f.id, label = f.label, fold = true, rows = rowsOf[f.id] } end
  end
  return { id = "qol", label = "Quality of life", sections = sections }
end

-- Profiles --------------------------------------------------------------------
local function profilesPage()
  local S = settings()
  return { id = "profiles", label = "Profiles", sections = { { id = "profiles", label = "Profiles", fold = false, rows = {
    { type = "dropdown", id = "profile", label = "Profile",
      tooltip = "The profile this character uses. Changing it needs a /reload.",
      get = function() return ns.DB.chosenProfile() end,
      set = function(v) S.pickProfile(v) end,
      choices = function() return pairsOf(S.profileChoices()) end },
    { type = "button", id = "profile-new", label = "New profile...", tooltip = "Creates a profile as a copy of this one",
      click = function() S.showProfileDialog("ANOTHERHUD_PROFILE_NEW") end },
    { type = "button", id = "profile-delete", label = "Delete profile...", tooltip = "Deletes a profile you are not using",
      click = function() S.showProfileDialog("ANOTHERHUD_PROFILE_DELETE") end },
  } } } }
end

-- Setup -----------------------------------------------------------------------
local function runSetup()
  local wizard = ns.UI and ns.UI.SetupWizard
  if wizard and wizard.open then wizard.open(1) end
end

local function setupPage()
  return { id = "setup", label = "Setup", sections = { { id = "setup", label = "Setup", fold = false, rows = {
    { type = "text", id = "setup-text",
      text = "The setup picks a look, the parts AnotherHUD draws and a few helpers. It opened once after the first install; run it again any time." },
    { type = "button", id = "setup-run", label = "Run setup...", tooltip = "Opens the setup again", click = runSetup },
  } } } }
end

-- About -----------------------------------------------------------------------
local function aboutPage()
  local S = settings()
  return { id = "about", label = "About", sections = { { id = "about", label = "About", fold = false, rows = {
    { type = "text", id = "version", label = "AnotherHUD", text = function() return S.version() end },
    { type = "text", id = "open",
      text = "Open this window with the minimap button or /ahud. Edit Mode moves the frames and bars." },
    { type = "text", id = "site", text = "https://github.com/mxhes/AnotherHUD" },
  } } } }
end

-- The pages, in window order. Built on each call: modules can be defined
-- after the first one.
function OptionsPages.pages()
  return { generalPage(), barsPage(), qolPage(), profilesPage(), setupPage(), aboutPage() }
end

local QOL_GROUPS = { npc = true, loot = true, quests = true, mail = true, items = true, requests = true,
  errors = true, camera = true, screenshots = true, graphics = true }

-- The page a module id belongs to: "bars" (an action bar module or a `ring:`
-- button), "qol" (a QoL module, a group switch or a `qol:` window) or
-- "general" (everything else, nil and unknown ids too). A page name passes
-- through as is.
function OptionsPages.pageOf(id)
  if id == "general" or id == "bars" or id == "qol" or id == "profiles" or id == "setup" or id == "about" then return id end
  if type(id) ~= "string" then return "general" end
  if string.sub(id, 1, 5) == "ring:" then return "bars" end
  local spec = ns.Modules.get(id)
  if spec and spec.group == "actionbars" then return "bars" end
  if (spec and (spec.qol == true or QOL_GROUPS[spec.group])) or string.sub(id, 1, 4) == "qol:" then
    return "qol"
  end
  return "general"
end

-- The id of the section that holds module `id`'s switch on the Quality of
-- life page (the window opens it), or nil.
function OptionsPages.sectionOf(id)
  if type(id) ~= "string" then return nil end
  for _, page in ipairs(OptionsPages.pages()) do
    for _, section in ipairs(page.sections) do
      for _, row in ipairs(section.rows) do
        if row.module == id then return page.id, section.id end
      end
    end
  end
end

ns.OptionsPages = OptionsPages

local h = ...
local fakes = dofile("tests/fakes.lua")

-- The AnotherHUD page in Blizzard's Settings panel (UI/Settings.lua): the
-- skin for all frames. Modules here are stand-ins with a Skin setting.
local function load()
  local ns = h.load({ "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/LookRules.lua",
    "Core/ProfileRules.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua", "Core/QoLCameraRules.lua", "Core/QoLGraphicsRules.lua",
    "EditMode/Checklist.lua", "UI/Settings.lua", "Core/OptionsPages.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.applied = {}
  local function skinned(id)
    local defaults = { skin = "Modern" }
    local text = ns.Fonts.controls(defaults)
    ns.Modules.define{
      id = id, label = id, kind = "unit",
      defaults = defaults,
      settings = { { section = "Look", controls = {
        { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices },
      } }, { section = "Text", controls = text } },
      apply = function(spec, key, value) ns.applied[#ns.applied + 1] = { spec.id, key, value } end,
    }
  end
  skinned("player")
  skinned("target")
  skinned("minimap")
  ns.Modules.define{ id = "tooltip", label = "Tooltip", kind = "misc",
    defaults = { scale = 100, classColor = true, showTarget = true,
      guildRank = true, showIds = false }, settings = {} }
  return ns
end

h.test("skin choices are the Skin dropdown values", function()
  local ns = load()
  h.eq(ns.UI.Settings.skinChoices(), { "Graphite", "Modern", "Classic", "Forge", "Slate", "Blizzard" })
end)

h.test("picking a skin sets every frame's skin", function()
  local ns = load()
  ns.Options.set("target", "skin", "Forge")
  ns.applied = {}
  h.eq(ns.UI.Settings.setSkin("Slate"), true)
  for _, id in ipairs({ "player", "target", "minimap" }) do
    h.eq(ns.Options.get(id, "skin"), "Slate", id)
  end
  h.eq(#ns.applied, 3, "each skinned frame re-applied once")
  h.eq(ns.DB.profile().modules.tooltip, nil, "frames without a skin untouched")
  h.eq(ns.UI.Settings.setSkin("Gilded"), false)
  h.eq(ns.Options.get("player", "skin"), "Slate")
end)

h.test("the dropdown shows the shared skin, else the last pick, else the Player's", function()
  local ns = load()
  h.eq(ns.UI.Settings.currentSkin(), "Modern")
  ns.Options.set("target", "skin", "Forge")
  h.eq(ns.UI.Settings.currentSkin(), "Modern", "mixed, nothing picked here: the Player's")
  ns.UI.Settings.setSkin("Classic")
  h.eq(ns.UI.Settings.currentSkin(), "Classic")
  ns.Options.set("minimap", "skin", "Slate")
  h.eq(ns.UI.Settings.currentSkin(), "Classic", "mixed: the last pick here")
end)

h.test("/ahud and /anotherhud open the page", function()
  local ns = load()
  local list = {}
  fakes.withGlobals({ SlashCmdList = list, SLASH_ANOTHERHUD1 = fakes.NIL, SLASH_ANOTHERHUD2 = fakes.NIL }, function()
    ns.UI.Settings.registerSlash()
    h.eq(_G.SLASH_ANOTHERHUD1, "/ahud")
    h.eq(_G.SLASH_ANOTHERHUD2, "/anotherhud")
    local opened = 0
    ns.UI.Settings.open = function() opened = opened + 1 end
    list.ANOTHERHUD("")
    h.eq(opened, 1)
  end)
end)

h.test("/abars and /anotherbars open the Action bars page", function()
  local ns = load()
  local list = {}
  fakes.withGlobals({ SlashCmdList = list, SLASH_ANOTHERHUD1 = fakes.NIL, SLASH_ANOTHERHUD2 = fakes.NIL,
    SLASH_ANOTHERBARS1 = fakes.NIL, SLASH_ANOTHERBARS2 = fakes.NIL }, function()
    ns.UI.Settings.registerSlash()
    h.eq({ _G.SLASH_ANOTHERHUD1, _G.SLASH_ANOTHERHUD2 }, { "/ahud", "/anotherhud" })
    h.eq({ _G.SLASH_ANOTHERBARS1, _G.SLASH_ANOTHERBARS2 }, { "/abars", "/anotherbars" })
    h.eq(type(list.ANOTHERHUD), "function")
    h.eq(type(list.ANOTHERBARS), "function")
    local opened = {}
    ns.UI.Settings.open = function(id) opened[#opened + 1] = id or "general" end
    list.ANOTHERBARS("")
    h.eq(opened, { "bars" })
    list.ANOTHERHUD("")
    h.eq(opened, { "bars", "general" })
  end)
end)

local function bars()
  local ns = load()
  local said = {}
  ns.Util.say = function(msg) said[#said + 1] = msg end
  local opened = {}
  ns.UI.Settings.open = function(id) opened[#opened + 1] = id end
  return ns, said, opened
end

h.test("/abars rings opens the ring setup", function()
  local ns, said, opened = bars()
  local n = 0
  ns.UI.RingSetup = { open = function() n = n + 1 end }
  ns.UI.Settings.barsCommand("rings")
  ns.UI.Settings.barsCommand("  RINGS ")
  h.eq(n, 2)
  h.eq(#said + #opened, 0)
  ns.UI.RingSetup = nil
  ns.UI.Settings.barsCommand("rings")
end)

h.test("/abars fade says one line per report line", function()
  local ns, said = bars()
  ns.Skin = { Fade = { report = function() return { "a", "b" } end } }
  ns.UI.Settings.barsCommand("fade")
  h.eq(said, { "a", "b" })
  ns.Skin = nil
  ns.UI.Settings.barsCommand("fade")
  ns.Skin = {}
  ns.UI.Settings.barsCommand("fade")
  h.eq(#said, 2)
end)

h.test("/abars version line is localized", function()
  local ns, said = bars()
  ns.Locale.register("deDE", { ["version %s"] = "Version %s" }, "deDE")
  ns.UI.Settings.barsCommand("version")
  h.eq(said[1], "Version dev")
  rawset(ns.L, "version %s", nil)
end)

h.test("/abars version, unknown words and nothing", function()
  local ns, said, opened = bars()
  fakes.withGlobals({ C_AddOns = { GetAddOnMetadata = function(name, field)
    h.eq({ name, field }, { "AnotherHUD", "Version" })
    return "1.2.3"
  end } }, function()
    ns.UI.Settings.barsCommand("version")
    ns.UI.Settings.barsCommand("unknown stuff")
  end)
  h.eq(said, { "version 1.2.3", "version 1.2.3" })
  fakes.withGlobals({ C_AddOns = fakes.NIL }, function()
    ns.UI.Settings.barsCommand("version")
  end)
  h.eq(said[3], "version dev")
  fakes.withGlobals({ C_AddOns = { GetAddOnMetadata = function() return nil end } }, function()
    ns.UI.Settings.barsCommand("version")
  end)
  h.eq(said[4], "version dev")
  ns.UI.Settings.barsCommand(nil)
  h.eq(opened, { "bars" })
end)

h.test("setAll gives every frame a text option; bad values are refused", function()
  local ns = load()
  local S = ns.UI.Settings
  ns.applied = {}
  h.eq(S.setAll("fontOutline", "Thick"), true)
  for _, id in ipairs({ "player", "target", "minimap" }) do h.eq(ns.Options.get(id, "fontOutline"), "Thick", id) end
  h.eq(#ns.applied, 3)
  h.eq(S.setAll("fontOutline", "Bold"), false)
  h.eq(S.setAll("fontFace", "Nope"), false)
  h.eq(S.setAll("fontShadow", "yes"), false)
  h.eq(S.setAll("fontShadow", true), true)
  h.eq(ns.Options.get("minimap", "fontShadow"), true)
  h.eq(S.setAll("fontFace", "Morpheus"), true)
  h.eq(ns.Options.get("target", "fontFace"), "Morpheus")
  h.eq(ns.DB.profile().modules.tooltip, nil, "frames without the option untouched")
end)

h.test("current shows the shared value, else the last page pick, else the Player's", function()
  local ns = load()
  local S = ns.UI.Settings
  h.eq(S.current("fontFace"), "Skin font")
  h.eq(S.current("fontShadow"), false)
  ns.Options.set("target", "fontFace", "Skurri")
  h.eq(S.current("fontFace"), "Skin font", "mixed, nothing picked: the Player's")
  S.setAll("fontShadow", false)
  ns.Options.set("target", "fontShadow", true)
  h.eq(S.current("fontShadow"), false, "mixed: the last pick here (false)")
  S.setAll("fontFace", "Inter")
  ns.Options.set("minimap", "fontFace", "Skurri")
  h.eq(S.current("fontFace"), "Inter")
end)

h.test("picking the Blizzard skin leaves each frame's own bar texture alone", function()
  local ns = load()
  ns.Modules.define{
    id = "bars", label = "bars", kind = "unit",
    defaults = { skin = "Modern", barTexture = "Smooth" },
    settings = { { section = "Look", controls = {
      { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices },
      { key = "barTexture", type = "dropdown", label = "Bar texture", tooltip = "t",
        values = ns.Theme.barTextureChoices },
    } } },
    apply = function() end,
  }
  h.eq(ns.UI.Settings.setSkin("Slate"), true)
  h.eq(ns.Options.get("bars", "barTexture"), "Smooth", "a skin without its own texture leaves it")
  h.eq(ns.UI.Settings.setSkin("Blizzard"), true)
  h.eq(ns.Options.get("bars", "skin"), "Blizzard")
  h.eq(ns.Options.get("bars", "barTexture"), "Smooth", "frames follow the skin's texture through the look rules instead")
  -- still changeable per frame
  ns.Options.set("bars", "barTexture", "Flat")
  h.eq(ns.Options.get("bars", "barTexture"), "Flat")
  h.eq(ns.UI.Settings.setAll("barTexture", "Nope"), false)
end)

local function qolNs()
  local ns = load()
  ns.Modules.define{ id = "qolsystems", label = "Edit Mode frames", kind = "misc", qol = true,
    defaultEnabled = false, tooltip = "Adds a Hide checkbox", onToggle = function() end }
  return ns
end

h.test("qolGroups lists QoL group modules only", function()
  local ns = qolNs()
  h.eq(ns.UI.Settings.qolGroups(), { { id = "qolsystems", label = "Edit Mode frames", tooltip = "Adds a Hide checkbox" } })
end)

local function pagesNs()
  local ns = qolNs()
  ns.Modules.define{ id = "bar1", label = "Action Bar 1", kind = "bar", group = "actionbars" }
  ns.Modules.define{ id = "totem", label = "Totem bar", kind = "bar", group = "actionbars" }
  ns.Modules.define{ id = "bagbar", label = "Bag bar", kind = "misc", group = "actionbars" }
  ns.Modules.define{ id = "qolwindows", label = "Windows", kind = "misc", qol = true, defaultEnabled = false,
    tooltip = "Lets you move windows", onToggle = function() end }
  ns.Modules.define{ id = "qol:chat", parent = "qolwindows", kind = "misc", label = "Chat",
    defaultEnabled = false, entry = { id = "chat" } }
  ns.QoL = { Windows = { setChecked = function() end } }
  return ns
end

h.test("pageOf sorts a module id into its options page", function()
  local ns = pagesNs()
  local pageOf = ns.UI.Settings.pageOf
  for _, id in ipairs({ "bar1", "totem", "bagbar" }) do h.eq(pageOf(id), "bars", id) end
  h.eq(pageOf("qolsystems"), "qol")
  h.eq(pageOf("qol:chat"), "qol")
  h.eq(pageOf("qol:unknown"), "qol")
  h.eq(pageOf("player"), "general")
  h.eq(pageOf("nonsense"), "general")
  h.eq(pageOf(nil), "general")
  h.eq(pageOf("bars"), "bars")
  h.eq(pageOf("qol"), "qol")
  h.eq(pageOf("ring:1"), "bars")
  h.eq(pageOf("ring:abc"), "bars")
  h.eq(pageOf("general"), "general")
end)

local function barsNs()
  local ns = pagesNs()
  ns.Modules.define{ id = "micromenu", label = "Micro menu", kind = "misc", group = "actionbars" }
  return ns
end

h.test("bars lists the bar modules of the toc in order, not the micro menu, bag bar or rings", function()
  local ns = {}
  for _, file in ipairs(h.toc()) do
    local chunk = assert(loadfile("AnotherHUD/" .. file))
    chunk("AnotherHUD", ns)
  end
  local ids = {}
  for i, b in ipairs(ns.UI.Settings.bars()) do
    ids[i] = b.id
    h.eq(type(b.label), "string", b.id)
  end
  h.eq(ids, { "bar1", "bar2", "bar3", "bar4", "bar5", "bar6", "bar7", "bar8", "stance", "petbar", "totem" })
end)

h.test("toggleBar: off needs a reload, on creates the bar once and attaches its panel", function()
  local ns = load()
  local created, attached = 0, 0
  local spec = ns.Modules.define{ id = "bar2", label = "Action Bar 2", kind = "bar", group = "actionbars",
    blizzard = { "MultiBarBottomLeft" }, defaults = {}, settings = {},
    create = function(s) created = created + 1; s.frame = {} end }
  ns.EditMode = { System = { attachAll = function() attached = attached + 1 end } }
  local S = ns.UI.Settings
  spec.frame = {}
  h.eq(S.toggleBar("bar2", false), true)
  h.eq(ns.DB.profile().modules.bar2.enabled, false)
  h.eq(S.toggleBar("bar2", true), false)
  h.eq(created, 0, "an existing bar is not created again")
  spec.frame = nil
  h.eq(S.toggleBar("bar2", true), false)
  h.eq(S.toggleBar("bar2", true), false)
  h.eq(created, 1)
  h.eq(attached, 3)
  h.eq(ns.DB.profile().modules.bar2.enabled, true)
end)

h.test("toggleBar of a bar with a default position registers it with the Edit Mode glue", function()
  local ns = load()
  local registered = 0
  ns.Modules.define{ id = "totem", label = "Totem bar", kind = "bar", group = "actionbars",
    defaultPosition = { point = "BOTTOM", x = 0, y = 0 } }
  ns.EditMode = { Glue = { registerAll = function() registered = registered + 1 end },
    System = { attachAll = function() end } }
  h.eq(ns.UI.Settings.toggleBar("totem", true), false)
  h.eq(registered, 1)
end)

h.test("setAll tells the action bars' Style which option changed", function()
  local ns = load()
  local calls = {}
  ns.ActionBars = { Style = { changed = function(key) calls[#calls + 1] = key end } }
  h.eq(ns.UI.Settings.setAll("skin", "Classic"), true)
  h.eq(calls, { "skin" })
  h.eq(ns.UI.Settings.setAll("skin", "Gilded"), false)
  h.eq(calls, { "skin" }, "a refused value tells nobody")
  ns.ActionBars = nil
  h.eq(ns.UI.Settings.setAll("skin", "Forge"), true, "no bars loaded: fine")
end)

-- NPC shortcuts (`group = "npc"`, QoL/Gossip.lua, QoL/Merchant.lua): own
-- header between the switches and the Windows list.
local function npcNs()
  local ns = qolNs()
  ns.Modules.define{ id = "qolbank", label = "Instant bank", kind = "misc", group = "npc", defaultEnabled = false,
    tooltip = "Opens the bank", onToggle = function() end }
  ns.Modules.define{ id = "qolrepair", label = "Auto repair", kind = "misc", group = "npc", defaultEnabled = false,
    tooltip = "Repairs", onToggle = function() end }
  ns.Modules.define{ id = "qolfastloot", label = "Fast loot", kind = "misc", group = "loot", defaultEnabled = false,
    tooltip = "Takes all loot", onToggle = function() end }
  ns.Modules.define{ id = "qolaccept", label = "Accept quests", kind = "misc", group = "quests", defaultEnabled = false,
    tooltip = "Accepts quests", onToggle = function() end }
  ns.Modules.define{ id = "qolmail", label = "Open all mail", kind = "misc", group = "mail", defaultEnabled = false,
    tooltip = "Adds a button", onToggle = function() end }
  ns.Modules.define{ id = "qolautodelete", label = "Auto-type DELETE", kind = "misc", group = "items",
    defaultEnabled = false, tooltip = "Fills in the word", onToggle = function() end }
  ns.Modules.define{ id = "qolduel", label = "Decline duels", kind = "misc", group = "requests", defaultEnabled = false,
    tooltip = "Declines duels", onToggle = function() end }
  ns.Modules.define{ id = "qolerrors", label = "Quieter error text", kind = "misc", group = "errors", defaultEnabled = false,
    tooltip = "Hides spam errors", onToggle = function() end }
  ns.Modules.define{ id = "qolwindows", label = "Windows", kind = "misc", qol = true, defaultEnabled = false,
    tooltip = "Lets you move windows", onToggle = function() end }
  ns.Modules.define{ id = "qol:character", parent = "qolwindows", label = "Character", kind = "misc",
    defaultEnabled = false, entry = { id = "character" } }
  ns.Modules.define{ id = "qolshot", label = "Hide UI for screenshots", kind = "misc", group = "screenshots",
    defaultEnabled = false, tooltip = "Hides the UI", onToggle = function() end }
  ns.Modules.define{ id = "graphics", label = "Graphics", kind = "misc", group = "graphics",
    defaults = { hdr = false, hdrFactor = "default", grass = "default", distance = "default", bloom = "default" },
    settings = { { section = "Graphics", controls = {
      { key = "hdr", type = "checkbox", label = "HDR output", tooltip = "t" },
      { key = "hdrFactor", type = "dropdown", label = "HDR strength", tooltip = "t", values = { "default", "1.0", "1.3", "1.6", "2.0" } },
      { key = "grass", type = "dropdown", label = "Grass density", tooltip = "t", values = { "default", "48", "80", "128", "256" } },
      { key = "distance", type = "dropdown", label = "View distance", tooltip = "t", values = { "default", "5", "7", "9" } },
      { key = "bloom", type = "dropdown", label = "Bloom", tooltip = "t", values = { "default", "off", "soft", "strong" } } } } },
    apply = function() end }
  ns.Modules.define{ id = "camera", label = "Camera", kind = "misc", group = "camera",
    defaults = { follow = "default", calm = false },
    settings = { { section = "Camera", controls = {
      { key = "follow", type = "dropdown", label = "Camera follow", tooltip = "t", values = { "default", "smart", "always", "never" } },
      { key = "calm", type = "checkbox", label = "Reduce camera motion", tooltip = "t" } } } },
    apply = function() end }
  return ns
end

h.test("groupModules lists the npc group in order", function()
  h.eq(npcNs().UI.Settings.groupModules("npc"), {
    { id = "qolbank", label = "Instant bank", tooltip = "Opens the bank" },
    { id = "qolrepair", label = "Auto repair", tooltip = "Repairs" },
  })
end)

h.test("pageOf sorts the Graphics module into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("graphics"), "qol")
end)

h.test("pageOf sorts the NPC shortcuts into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolbank"), "qol")
end)

h.test("groupModules lists a group in define order", function()
  h.eq(npcNs().UI.Settings.groupModules("loot"), {
    { id = "qolfastloot", label = "Fast loot", tooltip = "Takes all loot" },
  })
end)

h.test("pageOf sorts Fast loot into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolfastloot"), "qol")
end)

h.test("pageOf sorts Quieter error text into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolerrors"), "qol")
end)

h.test("pageOf sorts the quick quests into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolaccept"), "qol")
end)

h.test("pageOf sorts Open all mail into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolmail"), "qol")
end)

h.test("pageOf sorts Auto-type DELETE into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolautodelete"), "qol")
end)

h.test("pageOf sorts the request switches into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("qolduel"), "qol")
end)

-- Profiles section ----------------------------------------------------------

local function profileNs()
  local ns = load()
  ns.db.profiles.Alpha = { modules = {} }
  ns.said = {}
  ns.Util.say = function(msg) ns.said[#ns.said + 1] = msg end
  return ns
end

h.test("profileChoices lists the profiles, Default first", function()
  h.eq(profileNs().UI.Settings.profileChoices(), { "Default", "Alpha" })
end)

h.test("pickProfile switches the character and says to reload", function()
  local ns = profileNs()
  h.eq(ns.UI.Settings.pickProfile("Alpha"), true)
  h.eq(ns.DB.chosenProfile(), "Alpha")
  h.eq(ns.chardb.profile, "Default")
  h.eq(#ns.said, 1)
  h.eq(ns.said[1]:find("/reload", 1, true) ~= nil, true)
  h.eq(ns.UI.Settings.pickProfile("Nope"), false)
  h.eq(ns.DB.chosenProfile(), "Alpha")
end)

h.test("pickProfile to the profile already in use says nothing", function()
  local ns = profileNs()
  h.eq(ns.UI.Settings.pickProfile("Default"), true)
  h.eq(ns.said, {})
end)

h.test("newProfile copies the current profile and says to reload; a bad name changes nothing", function()
  local ns = profileNs()
  ns.db.profiles.Default.modules.player = { width = 250 }
  h.eq(ns.UI.Settings.newProfile(" Raid "), true)
  h.eq(ns.DB.chosenProfile(), "Raid")
  h.eq(ns.db.profiles.Raid.modules.player.width, 250)
  h.eq(ns.said[1]:find("/reload", 1, true) ~= nil, true)
  ns.said = {}
  h.eq(ns.UI.Settings.newProfile("alpha"), false)
  h.eq(ns.UI.Settings.newProfile("   "), false)
  h.eq(ns.DB.chosenProfile(), "Raid")
  h.eq(#ns.said, 2)
end)

h.test("removeProfile deletes others and refuses Default and the active one", function()
  local ns = profileNs()
  h.eq(ns.UI.Settings.removeProfile("Alpha"), true)
  h.eq(ns.db.profiles.Alpha, nil)
  h.eq(ns.UI.Settings.removeProfile("Default"), false)
  h.eq(ns.UI.Settings.removeProfile("Nope"), false)
  h.eq(#ns.said, 3)
end)

h.test("/ahud profile commands list, use, create and delete", function()
  local ns = profileNs()
  ns.UI.Settings.profileCommand("")
  h.eq(#ns.said >= 1, true)
  ns.UI.Settings.profileCommand("use alpha")
  h.eq(ns.DB.chosenProfile(), "Alpha")
  ns.UI.Settings.profileCommand("new Raid Night")
  h.eq(ns.DB.chosenProfile(), "Raid Night")
  ns.UI.Settings.profileCommand("delete ALPHA")
  h.eq(ns.db.profiles.Alpha, nil)
  ns.said = {}
  ns.UI.Settings.profileCommand("use nope")
  h.eq(ns.said[1]:find("Can't delete", 1, true), nil)
end)

-- The window entry points ---------------------------------------------------
h.test("open routes to the options window with the id", function()
  local ns = load()
  local got = {}
  ns.UI.OptionsWindow = { open = function(id) got[#got + 1] = id or "none" end }
  ns.UI.Settings.open("qolsummon")
  ns.UI.Settings.open("bars")
  ns.UI.Settings.open()
  h.eq(got, { "qolsummon", "bars", "none" })
end)

h.test("open without a window does nothing", function()
  local ns = load()
  ns.UI.Settings.open("bars")
end)

h.test("register makes a page with a button that opens the window", function()
  local ns = load()
  local made, added = {}, {}
  local api = {
    RegisterCanvasLayoutCategory = function(frame, name) made.frame, made.name = frame, name return { GetID = function() return 9 end } end,
    RegisterAddOnCategory = function(cat) added[#added + 1] = cat end,
  }
  local opened = 0
  ns.UI.OptionsWindow = { open = function() opened = opened + 1 end }
  local client = fakes.client{}
  fakes.withGlobals({ Settings = api }, function()
    ns.UI.Settings.register()
  end)
  client.restore()
  h.eq(made.name, "AnotherHUD")
  h.eq(#added, 1)
  h.eq(ns.UI.Settings.stub, made.frame)
end)

h.test("register without the canvas API, or when it fails, does nothing", function()
  local ns = load()
  local client = fakes.client{}
  fakes.withGlobals({ Settings = fakes.NIL }, function() ns.UI.Settings.register() end)
  fakes.withGlobals({ Settings = { RegisterCanvasLayoutCategory = function() error("boom") end,
    RegisterAddOnCategory = function() end } }, function() ns.UI.Settings.register() end)
  client.restore()
  h.eq(ns.UI.Settings.stub, nil)
end)

h.test("setAll and pickProfile refresh an open options window", function()
  local ns = load()
  local n = 0
  ns.UI.OptionsWindow = { refresh = function() n = n + 1 end }
  ns.Util.say = function() end
  ns.db.profiles.Alpha = { modules = {} }
  ns.UI.Settings.setAll("skin", "Slate")
  h.eq(n, 1)
  ns.UI.Settings.pickProfile("Alpha")
  h.eq(n, 2)
end)

h.test("version: the TOC version, dev for a missing one or the unfilled packager placeholder", function()
  local ns = load()
  local function with(v, expect)
    fakes.withGlobals({ C_AddOns = v and { GetAddOnMetadata = function() return v end } or fakes.NIL }, function()
      h.eq(ns.UI.Settings.version(), expect)
    end)
  end
  with("v0.2.0", "v0.2.0")
  with("@project-version@", "dev")
  with("", "dev")
  with(nil, "dev")
end)

h.test("/ahud setup opens the setup on step 1", function()
  local ns = load()
  local list = {}
  fakes.withGlobals({ SlashCmdList = list, SLASH_ANOTHERHUD1 = fakes.NIL, SLASH_ANOTHERHUD2 = fakes.NIL }, function()
    ns.UI.Settings.registerSlash()
    local step, opened = nil, 0
    ns.UI.SetupWizard = { open = function(s) step = s end }
    ns.UI.Settings.open = function() opened = opened + 1 end
    list.ANOTHERHUD("setup")
    h.eq(step, 1)
    h.eq(opened, 0)
    ns.UI.SetupWizard = nil
    list.ANOTHERHUD("setup")
    h.eq(opened, 0)
  end)
end)

local function lookNs()
  local ns = load()
  ns.db.setup.done = true
  ns.Modules.define{ id = "bars", label = "bars", kind = "unit", defaults = { skin = "Modern" },
    settings = { { section = "Look", controls = {} } }, frame = {}, apply = function(spec) spec.applied = (spec.applied or 0) + 1 end }
  ns.ActionBars = { Style = { changed = function(key) ns.styleKey = key end } }
  return ns
end

h.test("look rows: defaults, setLook validates and stores, apply and restyle run", function()
  local ns = lookNs()
  local S = ns.UI.Settings
  h.eq({ S.look("barTexture"), S.look("border"), S.look("background"), S.look("opacity") },
    { "Follow skin", "Follow skin", "Follow skin", 100 })
  h.eq(S.setLook("border", "Nope"), false)
  h.eq(S.setLook("nonsense", "Thin"), false)
  h.eq(ns.DB.profile().look, nil)
  h.eq(S.setLook("border", "Thin"), true)
  h.eq(ns.DB.profile().look.border, "Thin")
  h.eq(S.look("border"), "Thin")
  h.eq(ns.Modules.get("bars").applied, 1)
  h.eq(ns.styleKey, "look")
  h.eq(S.setLook("opacity", 47), true)
  h.eq(S.look("opacity"), 45)
  h.eq(S.setLook("opacity", 5), true)
  h.eq(S.look("opacity"), 10)
  h.eq(S.setLook("opacity", 500), true)
  h.eq(S.look("opacity"), 100)
  h.eq(S.setLook("opacity", "high"), false)
end)

h.test("resetLook clears the four rows and leaves a frame's own options alone", function()
  local ns = lookNs()
  local S = ns.UI.Settings
  S.setLook("border", "Bevel")
  S.setLook("opacity", 60)
  ns.Options.set("bars", "skin", "Slate")
  S.resetLook()
  h.eq({ S.look("border"), S.look("opacity") }, { "Follow skin", 100 })
  h.eq(ns.Options.get("bars", "skin"), "Slate")
  h.eq(ns.Modules.get("bars").applied >= 3, true)
end)

h.test("look rows belong to the profile", function()
  local ns = lookNs()
  local S = ns.UI.Settings
  S.setLook("border", "Thin")
  ns.db.profiles.Other = { modules = {} }
  ns.chardb.profile = "Other"
  h.eq(S.look("border"), "Follow skin")
  ns.chardb.profile = "Default"
  h.eq(S.look("border"), "Thin")
end)

local h = ...
local fakes = dofile("tests/fakes.lua")

-- The AnotherHUD page in Blizzard's Settings panel (UI/Settings.lua): the
-- skin for all frames. Modules here are stand-ins with a Skin setting.
local function load()
  local ns = h.load({ "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua",
    "Core/ProfileRules.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua", "Core/QoLCameraRules.lua", "Core/QoLGraphicsRules.lua",
    "EditMode/Checklist.lua", "UI/Settings.lua" })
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
  h.eq(ns.UI.Settings.skinChoices(), { "Modern", "Classic", "Forge", "Slate", "Blizzard" })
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

h.test("register builds a page with the skin dropdown", function()
  local ns = load()
  local made = {}
  local api = {
    VarType = { String = "string", Boolean = "boolean" },
    RegisterVerticalLayoutCategory = function(name)
      made.name = name
      return { GetID = function() return 7 end }, {}
    end,
    RegisterProxySetting = function(_, var, vartype, label, default, get, set)
      made[var] = { type = vartype, label = label, default = default, get = get, set = set }
      made.order = made.order or {}
      made.order[#made.order + 1] = var
      return var
    end,
    CreateDropdown = function(_, setting, options, tooltip)
      made[setting].control, made[setting].options, made[setting].tooltip = "dropdown", options, tooltip
    end,
    CreateCheckbox = function(_, setting, tooltip)
      made[setting].control, made[setting].tooltip = "checkbox", tooltip
    end,
    CreateControlTextContainer = function()
      local data = {}
      return { Add = function(_, v, text) data[#data + 1] = { v, text } end, GetData = function() return data end }
    end,
    RegisterAddOnCategory = function() made.registered = true end,
    OpenToCategory = function(id) made.opened = id end,
  }
  fakes.withGlobals({ Settings = api }, function()
    ns.UI.Settings.register()
    h.eq(made.name, "AnotherHUD")
    h.eq(made.order, { "ANOTHERHUD_SKIN", "ANOTHERHUD_FONT", "ANOTHERHUD_OUTLINE", "ANOTHERHUD_SHADOW", "ANOTHERHUD_PROFILE",
      "ANOTHERHUD_TOOLTIP_CLASSCOLOR", "ANOTHERHUD_TOOLTIP_SHOWTARGET",
      "ANOTHERHUD_TOOLTIP_GUILDRANK", "ANOTHERHUD_TOOLTIP_SHOWIDS" })
    local skin = made.ANOTHERHUD_SKIN
    h.eq(skin.default, "Modern")
    h.eq(skin.get(), "Modern")
    skin.set("Forge")
    h.eq(ns.Options.get("minimap", "skin"), "Forge")
    h.eq(skin.options()[1], { "Modern", "Modern" })
    local font = made.ANOTHERHUD_FONT
    h.eq({ font.label, font.default, font.control }, { "Font", "Skin font", "dropdown" })
    h.eq(font.options()[1], { "Skin font", "Skin font" })
    h.eq(#font.options(), #ns.Fonts.names)
    font.set("Arial Narrow")
    h.eq(ns.Options.get("target", "fontFace"), "Arial Narrow")
    local outline = made.ANOTHERHUD_OUTLINE
    h.eq({ outline.default, outline.control }, { "Thin", "dropdown" })
    h.eq(outline.options()[3], { "Thick", "Thick" })
    local shadow = made.ANOTHERHUD_SHADOW
    h.eq({ shadow.type, shadow.default, shadow.control, shadow.get() }, { "boolean", false, "checkbox", false })
    shadow.set(true)
    h.eq(ns.Options.get("player", "fontShadow"), true)
    h.eq(made.registered, true)
    ns.UI.Settings.open("player")
    h.eq(made.opened, 7)
  end)
end)

h.test("a register that fails half way leaves open() without a category", function()
  local ns = load()
  local opened = 0
  local api = {
    VarType = { String = "string", Boolean = "boolean" },
    RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, {} end,
    RegisterProxySetting = function() error("boom") end,
    OpenToCategory = function() opened = opened + 1 end,
  }
  fakes.withGlobals({ Settings = api }, function()
    h.eq((pcall(ns.UI.Settings.register)), false)
    ns.UI.Settings.open()
    h.eq(opened, 0)
  end)
end)

h.test("without Blizzard's Settings API nothing breaks", function()
  local ns = load()
  fakes.withGlobals({ Settings = fakes.NIL, SlashCmdList = fakes.NIL }, function()
    ns.UI.Settings.register()
    ns.UI.Settings.open()
    ns.UI.Settings.registerSlash()
  end)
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

h.test("picking the Blizzard skin sets the Blizzard bar texture on every frame", function()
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
  h.eq(ns.Options.get("bars", "barTexture"), "Blizzard")
  h.eq(ns.UI.Settings.current("barTexture"), "Blizzard")
  -- still changeable per frame, and other skins keep it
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

h.test("register adds one checkbox per QoL group that toggles the module", function()
  local ns = qolNs()
  local made, headers = {}, {}
  local api = {
    VarType = { String = "string", Boolean = "boolean" },
    RegisterProxySetting = function(_, var, vartype, label, default, get, set)
      made[var] = { type = vartype, label = label, default = default, get = get, set = set }
      return var
    end,
    CreateDropdown = function() end,
    CreateCheckbox = function(_, setting, tooltip) made[setting].control, made[setting].tooltip = "checkbox", tooltip end,
    CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
    RegisterAddOnCategory = function() end,
  }
  local layout = { AddInitializer = function(_, init) headers[#headers + 1] = init.text end }
  api.RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, layout end
  -- the header maker is a global in Blizzard's UI, not a Settings field
  fakes.withGlobals({ Settings = api,
    CreateSettingsListSectionHeaderInitializer = function(text) return { text = text } end }, function()
    ns.UI.Settings.register()
    local box = made.ANOTHERHUD_QOL_QOLSYSTEMS
    h.eq({ box.type, box.label, box.default, box.control, box.tooltip },
      { "boolean", "Edit Mode frames", false, "checkbox", "Adds a Hide checkbox" })
    h.eq(box.get(), false)
    box.set(true)
    h.eq(ns.Modules.isEnabled("qolsystems"), true)
    h.eq(box.get(), true)
    h.eq(headers, { "Profiles", "Quality of life", "Tooltip" })
  end)
end)

h.test("no section header when the header API is missing", function()
  local ns = qolNs()
  local made = {}
  local api = {
    VarType = {},
    RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, {} end,
    RegisterProxySetting = function(_, var) made[var] = true return var end,
    CreateDropdown = function() end, CreateCheckbox = function() end,
    CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
    RegisterAddOnCategory = function() end,
  }
  fakes.withGlobals({ Settings = api, CreateSettingsListSectionHeaderInitializer = fakes.NIL }, function()
    ns.UI.Settings.register()
    h.eq(made.ANOTHERHUD_QOL_QOLSYSTEMS, true)
  end)
end)

h.test("the Windows list has one checkbox per window and no button; the checkbox ticks the child",
  function()
    local ns = qolNs()
    ns.Modules.define{ id = "qolwindows", label = "Windows", kind = "misc", qol = true, defaultEnabled = false,
      tooltip = "Lets you move windows", onToggle = function() end }
    for _, w in ipairs({ { "character", "Character" }, { "bags", "Bags" } }) do
      ns.Modules.define{ id = "qol:" .. w[1], parent = "qolwindows", kind = "misc", label = w[2],
        defaultEnabled = false, entry = { id = w[1] } }
    end
    local checked = {}
    ns.QoL = { Windows = {
      setChecked = function(id, on) checked[#checked + 1] = { id, on }; ns.Modules.setEnabled(id, on) end,
    } }
    local made, order, inits = {}, {}, {}
    local api = {
      VarType = { String = "string", Boolean = "boolean" },
      RegisterProxySetting = function(_, var, vartype, label, default, get, set)
        made[var] = { type = vartype, label = label, default = default, get = get, set = set }
        return var
      end,
      CreateDropdown = function() end,
      CreateCheckbox = function(_, setting, tooltip)
        made[setting].control, made[setting].tooltip = "checkbox", tooltip
        order[#order + 1] = setting
        inits[#inits + 1] = "box:" .. made[setting].label
      end,
      CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
      RegisterAddOnCategory = function() end,
    }
    local layout = { AddInitializer = function(_, init)
      inits[#inits + 1] = init.name and ("button:" .. init.name) or ("header:" .. init.text)
    end }
    api.RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, layout end
    -- Forever's button maker takes no click handler and asserts: never called
    fakes.withGlobals({ Settings = api,
      CreateSettingsListSectionHeaderInitializer = function(text) return { text = text } end,
      CreateSettingsButtonInitializer = function() error("assertion failed!") end }, function()
      ns.UI.Settings.register()
    end)
    h.eq(inits, { "box:Text shadow", "header:Profiles", "header:Quality of life", "box:Edit Mode frames",
      "header:Tooltip", "box:Class colors", "box:Show target", "box:Show guild rank",
      "box:Show item / spell IDs", "header:Windows", "box:Windows", "box:Character", "box:Bags" })
    local char = made.ANOTHERHUD_QOL_WINDOW_CHARACTER
    h.eq({ char.type, char.label, char.default, char.control, char.tooltip },
      { "boolean", "Character", false, "checkbox", "Move in Edit Mode" })
    h.eq(made.ANOTHERHUD_QOL_WINDOW_BAGS.label, "Bags")
    h.eq(char.get(), false)
    char.set(true)
    h.eq(checked, { { "qol:character", true } })
    -- the child's own flag: ticked even while the switch is off
    h.eq(ns.Modules.isEnabled("qolwindows"), false)
    h.eq(char.get(), true)
    char.set(false)
    h.eq(char.get(), false)
  end)

-- A fake Settings API recording categories, subcategories and what went where.
local function pagesApi(opts)
  opts = opts or {}
  local rec = { subs = {}, settings = {}, opened = {}, headers = {} }
  local function cat(n) return { GetID = function() return n end, n = n } end
  local main = cat(7)
  rec.main = main
  rec.mainLayout = { name = "main", AddInitializer = function(_, init)
    rec.headers[#rec.headers + 1] = init.text or init.name
  end }
  local api = {
    VarType = { String = "string", Boolean = "boolean" },
    RegisterVerticalLayoutCategory = function() return main, rec.mainLayout end,
    RegisterProxySetting = function(c, var, _, label)
      rec.settings[var] = { cat = c, label = label }
      return var
    end,
    CreateDropdown = function() end,
    CreateCheckbox = function() end,
    CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
    RegisterAddOnCategory = function(c) rec.registered = (rec.registered or 0) + 1; rec.registeredCat = c end,
    OpenToCategory = function(id) rec.opened[#rec.opened + 1] = id end,
  }
  if opts.sub == "nolayout" then
    api.RegisterVerticalLayoutSubcategory = function(parent, name)
      local c = cat(8 + #rec.subs)
      rec.subs[#rec.subs + 1] = { parent = parent, name = name, cat = c }
      return c, nil
    end
  elseif opts.sub == "ok" then
    api.RegisterVerticalLayoutSubcategory = function(parent, name)
      local c = cat(8 + #rec.subs)
      rec.subs[#rec.subs + 1] = { parent = parent, name = name, cat = c }
      return c, { name = name, AddInitializer = function(_, init) rec.headers[#rec.headers + 1] = init.text or init.name end }
    end
  elseif opts.sub == "throws" then
    api.RegisterVerticalLayoutSubcategory = function() error("boom") end
  end
  return api, rec
end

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

h.test("with sub-pages: General on the main page, QoL and Windows on their own", function()
  local ns = pagesNs()
  local api, rec = pagesApi({ sub = "ok" })
  fakes.withGlobals({ Settings = api }, function()
    ns.UI.Settings.register()
    h.eq(#rec.subs, 2)
    h.eq({ rec.subs[1].name, rec.subs[2].name }, { "Action bars", "Quality of life" })
    h.eq(rec.subs[1].parent == rec.main and rec.subs[2].parent == rec.main, true)
    h.eq(rec.registered, 1)
    h.eq(rec.registeredCat == rec.main, true)
    for _, var in ipairs({ "ANOTHERHUD_SKIN", "ANOTHERHUD_FONT", "ANOTHERHUD_OUTLINE", "ANOTHERHUD_SHADOW" }) do
      h.eq(rec.settings[var].cat == rec.main, true, var)
    end
    local qol = rec.subs[2].cat
    h.eq(rec.settings.ANOTHERHUD_QOL_QOLSYSTEMS.cat == qol, true)
    h.eq(rec.settings.ANOTHERHUD_QOL_WINDOW_CHAT.cat == qol, true)
    ns.UI.Settings.open("bar1")
    ns.UI.Settings.open("qolsystems")
    ns.UI.Settings.open("player")
    ns.UI.Settings.open()
    ns.UI.Settings.open("qol")
    h.eq(rec.opened, { 8, 9, 7, 7, 9 })
  end)
end)

for _, mode in ipairs({ "missing", "throws", "nolayout" }) do
  h.test("without the subcategory call (" .. mode .. ") everything is on the main page", function()
    local ns = pagesNs()
    local api, rec = pagesApi({ sub = mode })
    local headers = {}
    fakes.withGlobals({ Settings = api,
      CreateSettingsListSectionHeaderInitializer = function(text) headers[#headers + 1] = text return { text = text } end },
      function()
        ns.UI.Settings.register()
        h.eq(#rec.subs, mode == "nolayout" and 2 or 0)
        -- a subcategory without its layout: the whole page goes on the main one
        h.eq(rec.settings.ANOTHERHUD_BAR_BAR1.cat == rec.main, true)
        h.eq(rec.headers, { "Profiles", "Action bars", "Quality of life", "Tooltip", "Windows" })
        h.eq(rec.settings.ANOTHERHUD_QOL_QOLSYSTEMS.cat == rec.main, true)
        h.eq(rec.settings.ANOTHERHUD_QOL_WINDOW_CHAT.cat == rec.main, true)
        h.eq(rec.registered, 1)
        ns.UI.Settings.open("bar1")
        h.eq(rec.opened, { 7 })
      end)
  end)
end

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

h.test("the Action bars page: a box per bar and the Rings button", function()
  local ns = barsNs()
  local api, rec = pagesApi({ sub = "ok" })
  local boxes, args = {}, nil
  local rings = 0
  ns.UI.RingSetup = { open = function() rings = rings + 1 end }
  api.RegisterProxySetting = function(c, var, vartype, label, default, get, set)
    rec.settings[var] = { cat = c, label = label, type = vartype, default = default, get = get, set = set }
    return var
  end
  api.CreateCheckbox = function(_, setting, tooltip) boxes[#boxes + 1] = { setting, tooltip } end
  fakes.withGlobals({ Settings = api,
    CreateSettingsButtonInitializer = function(...) args = { n = select("#", ...), ... }
      return { name = "button", click = args[3] } end }, function()
    ns.UI.Settings.register()
    local bars = rec.subs[1].cat
    for _, id in ipairs({ "BAR1", "TOTEM" }) do
      local s = rec.settings["ANOTHERHUD_BAR_" .. id]
      h.eq({ s.cat == bars, s.type, s.default }, { true, "boolean", true }, id)
      h.eq(#s.label <= 24, true)
      h.eq(s.get(), true)
    end
    h.eq(rec.settings.ANOTHERHUD_BAR_BAGBAR, nil)
    h.eq(rec.settings.ANOTHERHUD_BAR_MICROMENU, nil)
    for _, b in ipairs(boxes) do
      if b[1] == "ANOTHERHUD_BAR_BAR1" then h.eq(b[2], "Turns this bar's look on or off") end
    end
    h.eq({ args.n, args[1], args[2], args[4], args[5] }, { 5, "Rings", "Rings...", "Opens the radial menu setup", true })
    args[3]()
    h.eq(rings, 1)
    h.eq(rec.settings.ANOTHERHUD_BAR_BAR1.set ~= nil, true)
  end)
end)

h.test("a throwing button maker leaves the Action bars page built and open() working", function()
  local ns = barsNs()
  local api, rec = pagesApi({ sub = "ok" })
  fakes.withGlobals({ Settings = api, CreateSettingsButtonInitializer = function() error("assertion failed!") end },
    function()
      ns.UI.Settings.register()
      h.eq(rec.settings.ANOTHERHUD_BAR_BAR1 ~= nil, true)
      h.eq(rec.registered, 1)
      ns.UI.Settings.open("bar1")
      h.eq(rec.opened, { 8 })
    end)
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

h.test("a bar box setter says the /reload line when the change needs one", function()
  local ns = barsNs()
  local api, rec = pagesApi({ sub = "ok" })
  local said = {}
  ns.Util.say = function(t) said[#said + 1] = t end
  api.RegisterProxySetting = function(c, var, _, label, _, _, set)
    rec.settings[var] = { cat = c, label = label, set = set }
    return var
  end
  ns.Modules.get("bar1").blizzard = { "MainMenuBar" }
  ns.Modules.get("bar1").frame = {}
  fakes.withGlobals({ Settings = api }, function()
    ns.UI.Settings.register()
    rec.settings.ANOTHERHUD_BAR_BAR1.set(false)
    h.eq(said, { "Type /reload to apply" })
  end)
end)

h.test("open does nothing before register, for an unknown id, or without OpenToCategory", function()
  local ns = pagesNs()
  local api, rec = pagesApi({ sub = "ok" })
  fakes.withGlobals({ Settings = api }, function()
    ns.UI.Settings.open("nonsense")
    ns.UI.Settings.open(nil)
    h.eq(rec.opened, {})
    ns.UI.Settings.register()
    api.OpenToCategory = nil
    ns.UI.Settings.open("bar1")
    h.eq(rec.opened, {})
  end)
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

h.test("npcShortcuts lists the npc group in order", function()
  h.eq(npcNs().UI.Settings.npcShortcuts(), {
    { id = "qolbank", label = "Instant bank", tooltip = "Opens the bank" },
    { id = "qolrepair", label = "Auto repair", tooltip = "Repairs" },
  })
end)

h.test("register adds the NPC shortcuts header and boxes between the switches and Windows", function()
  local ns = npcNs()
  local made, headers = {}, {}
  local api = {
    VarType = { Boolean = "boolean" },
    RegisterProxySetting = function(_, var, vartype, label, default, get, set)
      made[var] = { label = label, default = default, get = get, set = set }
      return var
    end,
    CreateDropdown = function() end,
    CreateCheckbox = function(_, setting, tooltip) made[setting].tooltip = tooltip end,
    CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
    RegisterAddOnCategory = function() end,
  }
  local layout = { AddInitializer = function(_, init) headers[#headers + 1] = init.text end }
  api.RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, layout end
  fakes.withGlobals({ Settings = api,
    CreateSettingsListSectionHeaderInitializer = function(text) return { text = text } end }, function()
    ns.UI.Settings.register()
    h.eq(headers, { "Profiles", "Quality of life", "NPC shortcuts", "Looting", "Quests", "Mail", "Items", "Requests", "Errors", "Tooltip", "Camera", "Screenshots", "Graphics", "Windows" })
    local box = made.ANOTHERHUD_QOL_QOLBANK
    h.eq({ box.label, box.default, box.tooltip }, { "Instant bank", false, "Opens the bank" })
    h.eq(box.get(), false)
    box.set(true)
    h.eq(ns.Modules.isEnabled("qolbank"), true)
    h.eq(made.ANOTHERHUD_QOL_QOLREPAIR.label, "Auto repair")
  end)
end)

-- A fake Settings API with sub-pages and Blizzard's fold-out section maker:
-- records the Quality of life page's initializers in order; every checkbox
-- initializer keeps its shown predicates.
local function foldApi(maker)
  local rec = { qol = {}, boxes = {}, sections = {}, settings = {}, dropdowns = {} }
  local function cat(n) return { GetID = function() return n end } end
  local api = {
    VarType = { Boolean = "boolean" },
    RegisterVerticalLayoutCategory = function() return cat(7), { AddInitializer = function() end } end,
    RegisterProxySetting = function(_, var, _, label, _, get, set)
      local setting = { var = var, label = label, get = get, set = set }
      rec.settings[var] = setting
      return setting
    end,
    CreateDropdown = function(_, setting, options)
      local init = { label = setting.label, shown = {}, options = options }
      rec.dropdowns[setting.var] = options()
      function init:AddShownPredicate(fn) self.shown[#self.shown + 1] = fn end
      rec.boxes[setting.label] = init
      return init
    end,
    CreateCheckbox = function(_, setting)
      local init = { label = setting.label, shown = {} }
      function init:AddShownPredicate(fn) self.shown[#self.shown + 1] = fn end
      rec.boxes[setting.label] = init
      rec.qolLast = init
      return init
    end,
    CreateControlTextContainer = function()
      local data = {}
      return { Add = function(_, v, t) data[#data + 1] = { v, t } end, GetData = function() return data end }
    end,
    RegisterAddOnCategory = function() end,
  }
  api.RegisterVerticalLayoutSubcategory = function(_, name)
    return cat(8), { AddInitializer = function(_, init)
      if name == "Quality of life" then rec.qol[#rec.qol + 1] = init.text or init.title end
    end }
  end
  local globals = { Settings = api,
    CreateSettingsListSectionHeaderInitializer = function(text) return { text = "header:" .. text } end,
    CreateSettingsExpandableSectionInitializer = maker or function(title)
      local s = { title = "section:" .. title, data = { expanded = false } }
      rec.sections[title] = s
      return s
    end }
  return globals, rec
end

-- Whether a checkbox initializer is shown (all its predicates true).
local function shown(init)
  for _, fn in ipairs(init.shown) do if not fn() then return false end end
  return true
end

h.test("Quality of life page: plain switches, then fold-out NPC shortcuts, Looting and Windows", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local globals, rec = foldApi()
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    -- no heading repeating the page title; three sections, closed
    h.eq(rec.qol, { "section:NPC shortcuts", "section:Looting", "section:Quests", "section:Mail", "section:Items", "section:Requests", "section:Errors", "section:Tooltip", "section:Camera", "section:Screenshots", "section:Graphics", "section:Windows" })
    h.eq(shown(rec.boxes["Edit Mode frames"]), true)
    for _, label in ipairs({ "Instant bank", "Auto repair", "Fast loot", "Windows", "Character" }) do
      h.eq(shown(rec.boxes[label]), false, label)
    end
    rec.sections["Looting"].data.expanded = true
    h.eq(shown(rec.boxes["Fast loot"]), true)
    h.eq(shown(rec.boxes["Accept quests"]), false)
    rec.sections["Quests"].data.expanded = true
    h.eq(shown(rec.boxes["Accept quests"]), true)
    h.eq(shown(rec.boxes["Open all mail"]), false)
    rec.sections["Mail"].data.expanded = true
    h.eq(shown(rec.boxes["Open all mail"]), true)
    h.eq(shown(rec.boxes["Auto-type DELETE"]), false)
    rec.sections["Items"].data.expanded = true
    h.eq(shown(rec.boxes["Auto-type DELETE"]), true)
    h.eq(shown(rec.boxes["Decline duels"]), false)
    rec.sections["Requests"].data.expanded = true
    h.eq(shown(rec.boxes["Decline duels"]), true)
    rec.sections["NPC shortcuts"].data.expanded = true
    h.eq(shown(rec.boxes["Instant bank"]), true)
    h.eq(shown(rec.boxes["Windows"]), false)
    rec.sections["Windows"].data.expanded = true
    h.eq(shown(rec.boxes["Windows"]), true)
    h.eq(shown(rec.boxes["Character"]), true)
  end)
end)

h.test("the Tooltip fold-out has Class colors and Show target, on by default, saved in the Tooltip options", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local globals, rec = foldApi()
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    h.eq(shown(rec.boxes["Class colors"]), false)
    h.eq(shown(rec.boxes["Show target"]), false)
    rec.sections["Tooltip"].data.expanded = true
    h.eq(shown(rec.boxes["Class colors"]), true)
    h.eq(shown(rec.boxes["Show target"]), true)
    local setting = rec.settings and rec.settings.ANOTHERHUD_TOOLTIP_CLASSCOLOR
    h.eq(setting ~= nil, true)
    h.eq(setting.get(), true)
    setting.set(false)
    h.eq(ns.Options.get("tooltip", "classColor"), false)
    h.eq(rec.settings.ANOTHERHUD_TOOLTIP_SHOWTARGET.get(), true)
  end)
end)

h.test("the Camera fold-out: a dropdown and a checkbox, default until changed, saved in the Camera options", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local globals, rec = foldApi()
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    for _, label in ipairs({ "Camera follow", "Reduce camera motion" }) do
      h.eq(shown(rec.boxes[label]), false, label)
    end
    rec.sections["Camera"].data.expanded = true
    for _, label in ipairs({ "Camera follow", "Reduce camera motion" }) do
      h.eq(shown(rec.boxes[label]), true, label)
    end
    local follow, calm = rec.settings.ANOTHERHUD_CAMERA_FOLLOW, rec.settings.ANOTHERHUD_CAMERA_CALM
    h.eq({ follow.get(), calm.get() }, { "default", false })
    h.eq(rec.dropdowns.ANOTHERHUD_CAMERA_FOLLOW, { { "default", "Game default" }, { "smart", "Smart" },
      { "always", "Always" }, { "never", "Never" } })
    follow.set("999") -- not a choice: ignored
    h.eq(ns.Options.get("camera", "follow"), "default")
    follow.set("never")
    calm.set(true)
    h.eq({ ns.Options.get("camera", "follow"), ns.Options.get("camera", "calm") }, { "never", true })
    h.eq({ follow.get(), calm.get() }, { "never", true })
  end)
end)

h.test("the Screenshots fold-out has the switch, hidden until opened, and it turns the module on", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local globals, rec = foldApi()
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    h.eq(shown(rec.boxes["Hide UI for screenshots"]), false)
    rec.sections["Screenshots"].data.expanded = true
    h.eq(shown(rec.boxes["Hide UI for screenshots"]), true)
    local s = rec.settings.ANOTHERHUD_QOL_QOLSHOT
    h.eq(s.get(), false)
    s.set(true)
    h.eq(ns.Modules.isEnabled("qolshot"), true)
    h.eq(ns.UI.Settings.pageOf("qolshot"), "qol")
  end)
end)

h.test("the Graphics fold-out: a checkbox and four dropdowns, default until changed, saved in the Graphics options", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local globals, rec = foldApi()
  local labels = { "HDR output", "HDR strength", "Grass density", "View distance", "Bloom" }
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    for _, label in ipairs(labels) do h.eq(shown(rec.boxes[label]), false, label) end
    rec.sections["Graphics"].data.expanded = true
    for _, label in ipairs(labels) do h.eq(shown(rec.boxes[label]), true, label) end
    local S = rec.settings
    local hdr, factor, grass, distance, bloom = S.ANOTHERHUD_GRAPHICS_HDR, S.ANOTHERHUD_GRAPHICS_HDRFACTOR,
      S.ANOTHERHUD_GRAPHICS_GRASS, S.ANOTHERHUD_GRAPHICS_DISTANCE, S.ANOTHERHUD_GRAPHICS_BLOOM
    h.eq({ hdr.get(), factor.get(), grass.get(), distance.get(), bloom.get() },
      { false, "default", "default", "default", "default" })
    h.eq(rec.dropdowns.ANOTHERHUD_GRAPHICS_GRASS[1], { "default", "Game default" })
    h.eq(#rec.dropdowns.ANOTHERHUD_GRAPHICS_BLOOM, 4)
    grass.set("999") -- not a choice: ignored
    h.eq(ns.Options.get("graphics", "grass"), "default")
    hdr.set(true)
    factor.set("1.3")
    grass.set("128")
    distance.set("9")
    bloom.set("soft")
    local o = function(k) return ns.Options.get("graphics", k) end
    h.eq({ o("hdr"), o("hdrFactor"), o("grass"), o("distance"), o("bloom") }, { true, "1.3", "128", "9", "soft" })
    h.eq({ hdr.get(), factor.get(), grass.get(), distance.get(), bloom.get() }, { true, "1.3", "128", "9", "soft" })
  end)
end)

h.test("pageOf sorts the Graphics module into qol", function()
  h.eq(npcNs().UI.Settings.pageOf("graphics"), "qol")
end)

h.test("a fold-out section answers its height (Forever's maker leaves GetExtent to the caller)", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local made = {}
  local globals = foldApi(function(title)
    local s = { title = "section:" .. title, data = {},
      GetExtent = function() error("Implement GetExtent") end }
    made[#made + 1] = s
    return s
  end)
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    h.eq(#made, 13)
    for _, s in ipairs(made) do
      local ok, extent = pcall(s.GetExtent, s)
      h.eq(ok and type(extent) == "number" and extent > 0, true, s.title)
    end
  end)
end)

h.test("a fold-out section draws with AnotherHUD's template", function()
  local ns = npcNs()
  ns.QoL = { Windows = { setChecked = function() end } }
  local made = {}
  local globals = foldApi(function(title)
    local s = { title = "section:" .. title, data = { name = title }, frameTemplate = "SettingsExpandableSectionTemplate" }
    made[#made + 1] = s
    return s
  end)
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    h.eq(made[1].frameTemplate, "AnotherHUDSettingsSectionTemplate")
    h.eq(made[1].data.name, "Profiles")
  end)
end)

-- A fake section frame of the template: Button.Right records its atlas.
local function sectionFrame(init)
  local f = { Button = { Right = {} } }
  function f.Button.Right:SetAtlas(a) self.atlas = a end
  function f:GetElementData() return init end
  function f:SetHeight(v) self.height = v end
  return f
end

h.test("the section template: height, arrow and a list redraw on a click", function()
  load()
  local M = _G.AnotherHUDSettingsSectionMixin
  local init = { data = { name = "Windows", expanded = false } }
  local f = sectionFrame(init)
  for k, v in pairs(M) do f[k] = v end
  local repaired, parentInit = 0, 0
  fakes.withGlobals({
    SettingsInbound = { RepairDisplay = function() repaired = repaired + 1 end },
    SettingsExpandableSectionMixin = { Init = function(self, i) parentInit = parentInit + 1; self.inited = i end },
  }, function()
    h.eq(f:CalculateHeight(), 25)
    f:Init(init)
    h.eq({ parentInit, f.inited == init, f.Button.Right.atlas }, { 1, true, "Options_ListExpand_Right" })
    init.data.expanded = true
    f:OnExpandedChanged(true)
    h.eq(f.Button.Right.atlas, "Options_ListExpand_Right_Expanded")
    h.eq(repaired, 1)
  end)
  -- without the redraw call: no error
  fakes.withGlobals({ SettingsInbound = fakes.NIL }, function() f:OnExpandedChanged(false) end)
  h.eq(f.Button.Right.atlas, "Options_ListExpand_Right")
end)

h.test("a missing or throwing fold-out maker leaves plain headers with every row shown", function()
  for _, maker in ipairs({ fakes.NIL, function() error("assertion failed!") end }) do
    local ns = npcNs()
    ns.QoL = { Windows = { setChecked = function() end } }
    local globals, rec = foldApi(maker)
    fakes.withGlobals(globals, function()
      ns.UI.Settings.register()
      h.eq(rec.qol, { "header:NPC shortcuts", "header:Looting", "header:Quests", "header:Mail", "header:Items", "header:Requests", "header:Errors", "header:Tooltip", "header:Camera", "header:Screenshots", "header:Graphics", "header:Windows" })
      for _, label in ipairs({ "Instant bank", "Fast loot", "Windows", "Character" }) do
        h.eq(shown(rec.boxes[label]), true, label)
      end
    end)
  end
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

h.test("the Looting box turns Fast loot on", function()
  local ns = npcNs()
  local made = {}
  local api = {
    VarType = { Boolean = "boolean" },
    RegisterProxySetting = function(_, var, _, label, default, get, set)
      made[var] = { label = label, default = default, get = get, set = set }
      return var
    end,
    CreateDropdown = function() end,
    CreateCheckbox = function() end,
    CreateControlTextContainer = function() return { Add = function() end, GetData = function() return {} end } end,
    RegisterAddOnCategory = function() end,
  }
  api.RegisterVerticalLayoutCategory = function()
    return { GetID = function() return 7 end }, { AddInitializer = function() end }
  end
  fakes.withGlobals({ Settings = api,
    CreateSettingsListSectionHeaderInitializer = function(text) return { text = text } end }, function()
    ns.UI.Settings.register()
    local box = made.ANOTHERHUD_QOL_QOLFASTLOOT
    h.eq({ box.label, box.default, box.get() }, { "Fast loot", false, false })
    box.set(true)
    h.eq(ns.Modules.isEnabled("qolfastloot"), true)
  end)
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

h.test("the General page has a fold-out Profiles; without a button maker nothing breaks", function()
  local ns = profileNs()
  local globals, rec = foldApi()
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    h.eq(rec.sections["Profiles"] ~= nil, true)
  end)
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

h.test("a working button maker puts both buttons into the layout", function()
  local ns = profileNs()
  local globals, rec = foldApi()
  local added = {}
  globals.CreateSettingsButtonInitializer = function(_, text) return { button = text } end
  local general = { AddInitializer = function(_, init) added[#added + 1] = init.button or init.text end }
  globals.Settings.RegisterVerticalLayoutCategory = function() return { GetID = function() return 7 end }, general end
  fakes.withGlobals(globals, function()
    ns.UI.Settings.register()
    local n = 0
    for _, text in ipairs(added) do if text == "New profile..." or text == "Delete profile..." then n = n + 1 end end
    h.eq(n, 2)
  end)
end)

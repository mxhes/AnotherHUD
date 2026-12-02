local h = ...
local fakes = dofile("tests/fakes.lua")

-- The AnotherHUD page in Blizzard's Settings panel (UI/Settings.lua): the
-- skin for all frames. Modules here are stand-ins with a Skin setting.
local function load()
  local ns = h.load({ "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua",
    "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua", "UI/Settings.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.applied = {}
  local function skinned(id)
    ns.Modules.define{
      id = id, label = id, kind = "unit",
      defaults = { skin = "Modern" },
      settings = { { section = "Look", controls = {
        { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices },
      } } },
      apply = function(spec, key, value) ns.applied[#ns.applied + 1] = { spec.id, key, value } end,
    }
  end
  skinned("player")
  skinned("target")
  skinned("minimap")
  ns.Modules.define{ id = "tooltip", label = "Tooltip", kind = "misc", defaults = { scale = 100 }, settings = {} }
  return ns
end

h.test("skin choices are the Skin dropdown values", function()
  local ns = load()
  h.eq(ns.UI.Settings.skinChoices(), { "Modern", "Classic", "Forge", "Slate" })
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
    VarType = { String = "string" },
    RegisterVerticalLayoutCategory = function(name)
      made.name = name
      return { GetID = function() return 7 end }, {}
    end,
    RegisterProxySetting = function(_, var, _, label, default, get, set)
      made.var, made.label, made.default, made.get, made.set = var, label, default, get, set
      return "setting"
    end,
    CreateDropdown = function(_, setting, options, tooltip)
      made.setting, made.options, made.tooltip = setting, options, tooltip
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
    h.eq(made.var, "ANOTHERHUD_SKIN")
    h.eq(made.default, "Modern")
    h.eq(made.get(), "Modern")
    made.set("Forge")
    h.eq(ns.Options.get("minimap", "skin"), "Forge")
    h.eq(made.options()[1], { "Modern", "Modern" })
    h.eq(made.registered, true)
    ns.UI.Settings.open("player")
    h.eq(made.opened, 7)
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

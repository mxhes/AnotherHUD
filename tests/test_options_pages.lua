local h = ...

-- The options window as data (Core/OptionsPages.lua).
local function load()
  local ns = h.load({ "Core/Util.lua", "Core/Locale.lua", "Locales/deDE.lua", "Core/Theme.lua", "Core/Fonts.lua", "Core/LookRules.lua",
    "Core/ProfileRules.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua",
    "Core/QoLCameraRules.lua", "Core/QoLGraphicsRules.lua", "EditMode/Checklist.lua", "UI/Settings.lua",
    "Core/OptionsPages.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.said = {}
  ns.Util.say = function(msg) ns.said[#ns.said + 1] = msg end
  ns.applied = {}
  local function skinned(id)
    local defaults = { skin = "Graphite" }
    ns.Modules.define{ id = id, label = id, kind = "unit", defaults = defaults,
      settings = { { section = "Look", controls = {
        { key = "skin", type = "dropdown", label = "Skin", tooltip = "t", values = ns.Theme.skinChoices } } },
        { section = "Text", controls = ns.Fonts.controls(defaults) } },
      apply = function(spec, key, value) ns.applied[#ns.applied + 1] = { spec.id, key, value } end }
  end
  skinned("player")
  ns.Modules.define{ id = "tooltip", label = "Tooltip", kind = "misc",
    defaults = { scale = 100, classColor = true, showTarget = true, guildRank = true, showIds = false }, settings = {} }
  ns.Modules.define{ id = "camera", label = "Camera", kind = "misc", group = "camera",
    defaults = { follow = "default", calm = false }, settings = {}, apply = function() end }
  ns.Modules.define{ id = "graphics", label = "Graphics", kind = "misc", group = "graphics",
    defaults = { hdr = false, hdrFactor = "default", grass = "default", distance = "default", bloom = "default" },
    settings = {}, apply = function() end }
  ns.Modules.define{ id = "bar1", label = "Action Bar 1", kind = "bar", group = "actionbars" }
  ns.Modules.define{ id = "bagbar", label = "Bag bar", kind = "misc", group = "actionbars" }
  local function qol(id, label, group)
    ns.Modules.define{ id = id, label = label, kind = "misc", qol = group == nil or nil, group = group,
      defaultEnabled = false, tooltip = label .. " tip", onToggle = function() end }
  end
  qol("qolsystems", "Edit Mode frames")
  qol("qolbank", "Instant bank", "npc")
  qol("qolloot", "Fast loot", "loot")
  qol("qolquest", "Accept quests", "quests")
  qol("qolmail", "Open all mail", "mail")
  qol("qoldelete", "Auto-type DELETE", "items")
  qol("qolsummon", "Accept summons", "requests")
  qol("qolerrors", "Quieter error text", "errors")
  qol("qolshot", "Hide UI for screenshots", "screenshots")
  ns.Modules.define{ id = "qolwindows", label = "Windows", kind = "misc", qol = true, defaultEnabled = false,
    tooltip = "Lets you move windows", onToggle = function() end }
  for _, w in ipairs({ { "character", "Character" }, { "bags", "Bags" } }) do
    ns.Modules.define{ id = "qol:" .. w[1], parent = "qolwindows", kind = "misc", label = w[2],
      defaultEnabled = false, entry = { id = w[1] } }
  end
  ns.QoL = { Windows = { setChecked = function(id, on) ns.Modules.setEnabled(id, on) end } }
  ns.UI.RingSetup = { open = function() ns.ringsOpened = true end }
  return ns
end

local function page(ns, id)
  for _, p in ipairs(ns.OptionsPages.pages()) do if p.id == id then return p end end
end

local function section(p, id)
  for _, s in ipairs(p.sections) do if s.id == id then return s end end
end

local function row(s, id)
  for _, r in ipairs(s.rows) do if r.id == id then return r end end
end

h.test("the pages are General, Action bars, Quality of life, Profiles, Setup, About, in that order", function()
  local ns = load()
  local ids = {}
  for _, p in ipairs(ns.OptionsPages.pages()) do ids[#ids + 1] = p.id end
  h.eq(ids, { "general", "bars", "qol", "profiles", "setup", "about" })
end)

h.test("General: skin, font, outline and text shadow work on every frame", function()
  local ns = load()
  local s = page(ns, "general").sections[1]
  h.eq({ s.rows[1].id, s.rows[2].id, s.rows[3].id, s.rows[4].id }, { "all:skin", "all:fontFace", "all:fontOutline", "all:fontShadow" })
  local skin = s.rows[1]
  h.eq(skin.type, "dropdown")
  h.eq(skin.choices()[1], { "Graphite", "Graphite" })
  h.eq(skin.get(), "Graphite")
  skin.set("Slate")
  h.eq(skin.get(), "Slate")
  h.eq(ns.Options.get("player", "skin"), "Slate")
  local shadow = s.rows[4]
  h.eq(shadow.get(), false)
  shadow.set(true)
  h.eq(shadow.get(), true)
end)

h.test("Action bars: a box per bar, on by default, and the Rings button", function()
  local ns = load()
  local s = page(ns, "bars").sections[1]
  h.eq(#s.rows, 2)
  h.eq({ s.rows[1].id, s.rows[1].type, s.rows[1].get() }, { "bar:bar1", "checkbox", true })
  h.eq(s.rows[2].type, "button")
  s.rows[2].click()
  h.eq(ns.ringsOpened, true)
end)

h.test("Quality of life: the plain switches, then the fold-outs in order", function()
  local ns = load()
  local p = page(ns, "qol")
  local ids = {}
  for _, s in ipairs(p.sections) do ids[#ids + 1] = s.id .. (s.fold and "+" or "") end
  h.eq(ids, { "switches", "npcmail+", "lootitems+", "requests+", "interface+", "game+" })
  h.eq(#p.sections[1].rows, 1)
  h.eq(p.sections[1].rows[1].module, "qolsystems")
end)

h.test("a module switch turns the module on through the checklist", function()
  local ns = load()
  local r = row(section(page(ns, "qol"), "requests"), "mod:qolsummon")
  h.eq({ r.label, r.tooltip, r.get() }, { "Accept summons", "Accept summons tip", false })
  r.set(true)
  h.eq(ns.Modules.isEnabled("qolsummon"), true)
  h.eq(r.get(), true)
end)

h.test("Tooltip rows are on by default and save in the Tooltip options", function()
  local ns = load()
  local s = section(page(ns, "qol"), "interface")
  h.eq(s.rows[1].type, "text")
  h.eq(s.rows[1].label, "Tooltip")
  local r = s.rows[2]
  h.eq({ r.label, r.get() }, { "Class colors", true })
  r.set(false)
  h.eq(ns.Options.get("tooltip", "classColor"), false)
  h.eq(s.rows[5].get(), false)
end)

h.test("Camera and Graphics rows are default until changed", function()
  local ns = load()
  local g = section(page(ns, "qol"), "game")
  local follow, calm = row(g, "camera:follow"), row(g, "camera:calm")
  h.eq({ follow.type, follow.get(), calm.type, calm.get() }, { "dropdown", "default", "checkbox", false })
  follow.set("smart")
  h.eq(ns.Options.get("camera", "follow"), "smart")
  calm.set(true)
  h.eq(ns.Options.get("camera", "calm"), true)
  h.eq(#g.rows, 9) -- two headings, two camera rows, five graphics rows
  h.eq({ row(g, "graphics:hdr").get(), row(g, "graphics:bloom").get() }, { false, "default" })
  row(g, "graphics:hdr").set(true)
  h.eq(ns.Options.get("graphics", "hdr"), true)
end)

h.test("Windows: the switch first, then a box per window that ticks the child", function()
  local ns = load()
  local s = section(page(ns, "qol"), "interface")
  local sw, w1, w2 = row(s, "mod:qolwindows"), row(s, "window:character"), row(s, "window:bags")
  h.eq({ sw.module, w1.module ~= nil, w2.module ~= nil }, { "qolwindows", true, true })
  h.eq(w1.get(), false)
  w1.set(true)
  h.eq(w1.get(), true)
  h.eq(w2.get(), false)
end)

h.test("Profiles: the dropdown, New and Delete", function()
  local ns = load()
  ns.db.profiles.Alpha = { modules = {} }
  local s = page(ns, "profiles").sections[1]
  h.eq({ s.rows[1].id, s.rows[2].id, s.rows[3].id }, { "profile", "profile-new", "profile-delete" })
  h.eq(s.rows[1].choices(), { { "Default", "Default" }, { "Alpha", "Alpha" } })
  h.eq(s.rows[1].get(), "Default")
  s.rows[1].set("Alpha")
  h.eq(ns.DB.chosenProfile(), "Alpha")
  local shown
  ns.UI.Settings.showProfileDialog = function(which) shown = which end
  s.rows[2].click()
  h.eq(shown, "ANOTHERHUD_PROFILE_NEW")
  s.rows[3].click()
  h.eq(shown, "ANOTHERHUD_PROFILE_DELETE")
end)

h.test("Setup: a text and a button that opens the wizard", function()
  local ns = load()
  local opened
  ns.UI.SetupWizard = { open = function(step) opened = step end }
  local s = page(ns, "setup").sections[1]
  h.eq(s.rows[1].type, "text")
  h.eq(s.rows[2].type, "button")
  h.eq(s.rows[2].id, "setup-run")
  s.rows[2].click()
  h.eq(opened, 1)
  ns.UI.SetupWizard = nil
  s.rows[2].click()
end)

h.test("About: the version and where to open the window", function()
  local ns = load()
  local s = page(ns, "about").sections[1]
  h.eq(s.rows[1].type, "text")
  h.eq(s.rows[1].text(), "dev")
end)

h.test("every QoL, group and window module has exactly one switch on the pages", function()
  local ns = load()
  local seen = {}
  for _, p in ipairs(ns.OptionsPages.pages()) do
    for _, s in ipairs(p.sections) do
      for _, r in ipairs(s.rows) do
        if r.module then seen[r.module] = (seen[r.module] or 0) + 1 end
      end
    end
  end
  for _, spec in ipairs(ns.Modules.list()) do
    local wanted = spec.qol == true or spec.parent == "qolwindows" or spec.group == "actionbars" and spec.kind == "bar"
      or spec.group == "npc" or spec.group == "loot" or spec.group == "quests" or spec.group == "mail"
      or spec.group == "items" or spec.group == "requests" or spec.group == "errors" or spec.group == "screenshots"
    if wanted then h.eq(seen[spec.id], 1, spec.id) end
  end
end)

h.test("pageOf sorts a module id into its options page", function()
  local pageOf = load().OptionsPages.pageOf
  for _, id in ipairs({ "bar1", "bagbar" }) do h.eq(pageOf(id), "bars", id) end
  for _, id in ipairs({ "qolsystems", "qol:chat", "qol:unknown", "qolsummon", "graphics", "camera" }) do h.eq(pageOf(id), "qol", id) end
  for _, id in ipairs({ "player", "nonsense", false }) do h.eq(pageOf(id), "general", tostring(id)) end
  h.eq(pageOf(nil), "general")
  for _, id in ipairs({ "general", "bars", "qol", "profiles", "setup", "about" }) do h.eq(pageOf(id), id) end
  h.eq(pageOf("ring:1"), "bars")
end)

h.test("sectionOf finds the page and section of a module switch", function()
  local ns = load()
  h.eq({ ns.OptionsPages.sectionOf("qolsummon") }, { "qol", "requests" })
  h.eq({ ns.OptionsPages.sectionOf("bar1") }, { "bars", "bars" })
  h.eq({ ns.OptionsPages.sectionOf("nonsense") }, {})
end)

h.test("General: the Frame look rows after the text rows", function()
  local ns = load()
  local s = page(ns, "general").sections[2]
  h.eq(s.id, "framelook")
  h.eq(s.fold, false)
  local ids = {}
  for _, r in ipairs(s.rows) do ids[#ids + 1] = r.id end
  h.eq(ids, { "look-title", "look:barTexture", "look:border", "look:background", "look:opacity", "look-reset" })
  h.eq(s.rows[1].type, "text")
  local lists = { ["look:barTexture"] = ns.LookRules.textures, ["look:border"] = ns.LookRules.borders,
    ["look:background"] = ns.LookRules.backgrounds }
  for id, list in pairs(lists) do
    local r = row(s, id)
    h.eq(r.type, "dropdown", id)
    h.eq(#r.choices(), #list, id)
    h.eq(r.choices()[1], { "Follow skin", "Follow skin" }, id)
    h.eq(r.get(), "Follow skin", id)
    h.eq(#r.label <= 24, true, id)
  end
  local border = row(s, "look:border")
  border.set("Bevel")
  h.eq(border.get(), "Bevel")
  h.eq(ns.DB.profile().look.border, "Bevel")
  local o = row(s, "look:opacity")
  h.eq({ o.type, o.min, o.max, o.step, o.get() }, { "slider", 10, 100, 5, 100 })
  o.set(60)
  h.eq(o.get(), 60)
  row(s, "look-reset").click()
  h.eq({ border.get(), o.get() }, { "Follow skin", 100 })
  h.eq(row(s, "look-reset").type, "button")
end)

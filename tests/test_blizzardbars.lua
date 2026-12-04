local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "ActionBars/Blizzard.lua" }

-- A client with Blizzard's two bars (shown); opts.noFrames leaves them out.
local function setup(opts)
  opts = opts or {}
  local client = fakes.client()
  local frames = {}
  if not opts.noFrames then
    for _, name in ipairs({ "MicroMenuContainer", "BagsBar" }) do
      frames[name] = fakes.frame(name)
      frames[name]._shown = true
      _G[name] = frames[name]
    end
  end
  local ns = h.load(FILES)
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  local function cleanup()
    _G.MicroMenuContainer, _G.BagsBar = nil, nil
    client.restore()
  end
  return ns, frames, cleanup
end

h.test("the two modules sit on Blizzard's Micro Menu and Bags panels", function()
  local ns, _, cleanup = setup()
  local micro, bags = ns.Modules.get("micromenu"), ns.Modules.get("bagbar")
  h.eq(micro.kind, "misc")
  h.eq(micro.system, { name = "MicroMenu" })
  h.eq(bags.system, { name = "Bags" })
  h.eq(micro.defaults, { hide = false, alpha = 100 })
  h.eq(bags.defaults, { hide = false, alpha = 100 })
  local c = micro.settings[1].controls
  h.eq(micro.settings[1].section, "Look")
  h.eq({ c[1].key, c[1].type, c[1].label }, { "hide", "checkbox", "Hide bar" })
  h.eq({ c[2].key, c[2].type, c[2].label, c[2].min, c[2].max, c[2].step }, { "alpha", "slider", "Opacity", 10, 100, 5 })
  h.eq(type(c[1].tooltip), "string")
  h.eq(type(c[2].tooltip), "string")
  cleanup()
end)

h.test("Hide hides the bar and keeps it hidden", function()
  local ns, frames, cleanup = setup()
  ns.Options.set("micromenu", "hide", true)
  local spec = ns.Modules.get("micromenu")
  spec.create(spec)
  h.eq(frames.MicroMenuContainer._shown, false)
  h.eq(frames.BagsBar._shown, true)
  cleanup()
end)

h.test("Blizzard showing a hidden bar hides it again", function()
  local ns, frames, cleanup = setup()
  ns.Options.set("bagbar", "hide", true)
  local spec = ns.Modules.get("bagbar")
  spec.create(spec)
  frames.BagsBar:Show()
  h.eq(frames.BagsBar._shown, false)
  cleanup()
end)

h.test("Opacity sets the alpha", function()
  local ns, frames, cleanup = setup()
  local spec = ns.Modules.get("bagbar")
  spec.create(spec)
  ns.Options.set("bagbar", "alpha", 40)
  h.eq(frames.BagsBar._alpha, 0.4)
  h.eq(frames.BagsBar._shown, true)
  cleanup()
end)

h.test("Edit Mode shows the bar fully, closing restores", function()
  local ns, frames, cleanup = setup()
  ns.Options.set("micromenu", "hide", true)
  ns.Options.set("micromenu", "alpha", 50)
  local spec = ns.Modules.get("micromenu")
  spec.create(spec)
  local f = frames.MicroMenuContainer
  spec.onEditMode(spec, true)
  h.eq(f._shown, true)
  h.eq(f._alpha, 1)
  f:Show()
  h.eq(f._shown, true)
  spec.onEditMode(spec, false)
  h.eq(f._shown, false)
  h.eq(f._alpha, 0.5)
  cleanup()
end)

h.test("turning Hide off shows the bar", function()
  local ns, frames, cleanup = setup()
  ns.Options.set("micromenu", "hide", true)
  local spec = ns.Modules.get("micromenu")
  spec.create(spec)
  ns.Options.set("micromenu", "hide", false)
  h.eq(frames.MicroMenuContainer._shown, true)
  frames.MicroMenuContainer:Show()
  h.eq(frames.MicroMenuContainer._shown, true)
  cleanup()
end)

h.test("a bar never hidden is left to Blizzard", function()
  local ns, frames, cleanup = setup()
  local spec = ns.Modules.get("bagbar")
  spec.create(spec)
  frames.BagsBar:Hide()
  spec.apply(spec, "alpha", 100)
  spec.onEditMode(spec, false)
  h.eq(frames.BagsBar._shown, false)
  cleanup()
end)

h.test("falls back to MicroMenu without MicroMenuContainer", function()
  local ns, _, cleanup = setup({ noFrames = true })
  local mm = fakes.frame("MicroMenu")
  mm._shown = true
  _G.MicroMenu = mm
  ns.Options.set("micromenu", "hide", true)
  local spec = ns.Modules.get("micromenu")
  spec.create(spec)
  h.eq(mm._shown, false)
  _G.MicroMenu = nil
  cleanup()
end)

h.test("missing frame", function()
  local ns, _, cleanup = setup({ noFrames = true })
  for _, id in ipairs({ "micromenu", "bagbar" }) do
    local spec = ns.Modules.get(id)
    spec.create(spec)
    ns.Options.set(id, "hide", true)
    spec.apply(spec, "alpha", 50)
    spec.onEditMode(spec, true)
    spec.onEditMode(spec, false)
  end
  cleanup()
end)

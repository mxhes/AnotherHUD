local h = ...
local fakes = dofile("tests/fakes.lua")

local FILES = { "Core/Util.lua", "Core/BarList.lua", "Core/Fade.lua", "Skin/Fade.lua" }

local function near(a, b) return a ~= nil and math.abs(a - b) < 1e-9 end

-- A fake MultiBarBottomLeft (bar2) with two buttons; the mouse is over
-- nothing until a test says so.
local function setup()
  local client = fakes.client()
  local bar = fakes.frame("MultiBarBottomLeft")
  _G.MultiBarBottomLeft = bar
  local buttons = {}
  for i = 1, 2 do
    local b = fakes.frame("MultiBarBottomLeftButton" .. i)
    b._shown = true
    _G["MultiBarBottomLeftButton" .. i] = b
    buttons[i] = b
  end
  local mouse = {}
  bar.IsMouseOver = function() return mouse.bar == true end
  for i, b in ipairs(buttons) do b.IsMouseOver = function() return mouse[i] == true end end
  local ns = h.load(FILES)
  local F = ns.Skin.Fade
  local function run(seconds)
    local d = F.state("bar2").frame
    local t = 0
    while t < seconds - 1e-9 do
      if d._shown and d._scripts.OnUpdate then d._scripts.OnUpdate(d, 0.05) end
      t = t + 0.05
    end
  end
  local function cleanup()
    _G.MultiBarBottomLeft = nil
    for i = 1, 2 do _G["MultiBarBottomLeftButton" .. i] = nil end
    F.setCombat(false)
    F.setEditMode(false)
    client.restore()
  end
  return ns, F, bar, mouse, run, client, cleanup
end

h.test("at 100% nothing touches the alpha", function()
  local _, F, bar, _, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 100, fadeMouseover = true })
  run(1)
  h.eq(bar._alpha, nil)
  h.eq(F.state("bar2").frame._shown, false)
  cleanup()
end)

h.test("fades out of combat", function()
  local _, F, bar, _, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(1)
  h.eq(near(bar._alpha, 0.4), true)
  cleanup()
end)

h.test("combat brings it to full from where it is", function()
  local _, F, bar, _, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(1)
  F.setCombat(true)
  run(0.1)
  h.eq(near(bar._alpha, 0.9), true)
  run(0.2)
  h.eq(bar._alpha, 1)
  cleanup()
end)

h.test("mouse over the bar frame between buttons keeps it full", function()
  local _, F, bar, mouse, run, _, cleanup = setup()
  mouse.bar = true
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(1)
  h.eq(bar._alpha, nil) -- already full: never set
  mouse.bar, mouse[2] = false, true
  run(1)
  h.eq(bar._alpha, nil)
  mouse[2] = false
  run(1)
  h.eq(near(bar._alpha, 0.4), true)
  cleanup()
end)

h.test("mouse-over off ignores the mouse", function()
  local _, F, bar, mouse, run, _, cleanup = setup()
  mouse.bar = true
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = false })
  run(1)
  h.eq(near(bar._alpha, 0.4), true)
  cleanup()
end)

h.test("Edit Mode shows it full", function()
  local _, F, bar, _, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(1)
  F.setEditMode(true)
  run(1)
  h.eq(bar._alpha, 1)
  F.setEditMode(false)
  run(1)
  h.eq(near(bar._alpha, 0.4), true)
  cleanup()
end)

h.test("back to 100% restores 1 once and stops", function()
  local _, F, bar, _, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(1)
  local set = {}
  local orig = bar.SetAlpha
  bar.SetAlpha = function(self, a) set[#set + 1] = a; orig(self, a) end
  F.apply("bar2", { fadeAlpha = 100, fadeMouseover = true })
  run(1)
  h.eq(set, { 1 })
  h.eq(F.state("bar2").frame._shown, false)
  cleanup()
end)

h.test("combat events set the shared state", function()
  local _, F, bar, _, run, client, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(1)
  client.fire("PLAYER_REGEN_DISABLED")
  run(1)
  h.eq(bar._alpha, 1)
  client.fire("PLAYER_REGEN_ENABLED")
  run(1)
  h.eq(near(bar._alpha, 0.4), true)
  cleanup()
end)

h.test("a missing bar is skipped", function()
  local _, F, _, _, _, _, cleanup = setup()
  _G.MultiBarBottomLeft = nil
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  F.apply("nope", { fadeAlpha = 40, fadeMouseover = true })
  cleanup()
end)

-- The client keeps alpha as a 32-bit float: GetAlpha never gives back the
-- exact double we set.
local function floatAlpha(bar)
  local set = {}
  bar.SetAlpha = function(self, a) set[#set + 1] = a; self._alpha = a end
  bar.GetAlpha = function(self) return (self._alpha or 1) + 0.0000000059 end
  return set
end

h.test("a settled fade stops calling SetAlpha", function()
  local _, F, bar, _, run, _, cleanup = setup()
  local set = floatAlpha(bar)
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(2)
  local n = #set
  run(1)
  h.eq(#set, n)
  h.eq(math.abs(bar._alpha - 0.4) < 1e-9, true)
  cleanup()
end)

h.test("an outside alpha change is not fought once settled", function()
  local _, F, bar, _, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  run(2)
  bar:SetAlpha(0) -- e.g. Blizzard hiding the bar by alpha
  run(1)
  h.eq(bar._alpha, 0)
  cleanup()
end)

h.test("report shows each driver's state", function()
  local _, F, _, mouse, run, _, cleanup = setup()
  F.apply("bar2", { fadeAlpha = 40, fadeMouseover = true })
  mouse.bar = true
  run(0.2)
  F.setEditMode(true)
  local lines = F.report()
  h.eq(lines[1], "combat=false editMode=true")
  h.eq(lines[2], "bar2: on alpha=1.00 target=1.00 mouse=true barMouse=true frameAlpha=1.00")
  cleanup()
end)

h.test("report without drivers says so", function()
  local _, F, _, _, _, _, cleanup = setup()
  local lines = F.report()
  h.eq(lines[2], "no bar fades")
  cleanup()
end)

h.test("an own frame fades and its buttons count for mouse-over", function()
  local _, F, _, _, _, _, cleanup = setup()
  local f = fakes.frame("AnotherHUDTotemBar")
  local b1, b2 = fakes.frame(), fakes.frame()
  b1._shown, b2._shown = true, true
  local over = false
  b1.IsMouseOver = function() return false end
  b2.IsMouseOver = function() return over end
  f.IsMouseOver = function() return false end
  F.apply("totem", { fadeAlpha = 40, fadeMouseover = true }, { frame = f, buttons = { b1, b2 } })
  local d = F.state("totem")
  local function tick(seconds)
    local t = 0
    while t < seconds - 1e-9 do d.frame._scripts.OnUpdate(d.frame, 0.05); t = t + 0.05 end
  end
  tick(1)
  h.eq(near(f._alpha, 0.4), true)
  over = true
  tick(1)
  h.eq(f._alpha, 1)
  local found = false
  for _, line in ipairs(F.report()) do if line:match("^totem:") then found = true end end
  h.eq(found, true)
  cleanup()
end)

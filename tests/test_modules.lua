local h = ...

local function load()
  local ns = h.load({ "Core/Util.lua", "Core/DB.lua", "Core/Modules.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  return ns
end

local function spec(extra)
  local s = { id = "a", label = "A", kind = "unit" }
  for k, v in pairs(extra or {}) do s[k] = v end
  return s
end

h.test("define rejects duplicate id", function()
  local ns = load()
  ns.Modules.define(spec())
  h.eq(pcall(ns.Modules.define, spec()), false)
end)

h.test("define rejects missing id, label and unknown kind", function()
  local ns = load()
  h.eq(pcall(ns.Modules.define, spec({ id = false })), false)
  h.eq(pcall(ns.Modules.define, spec({ label = false })), false)
  h.eq(pcall(ns.Modules.define, spec({ kind = "wat" })), false)
  h.eq(#ns.Modules.list(), 0)
end)

h.test("list keeps define order and get finds by id", function()
  local ns = load()
  ns.Modules.define(spec({ id = "b" }))
  ns.Modules.define(spec({ id = "a" }))
  h.eq(ns.Modules.list()[1].id, "b")
  h.eq(ns.Modules.list()[2].id, "a")
  h.eq(ns.Modules.get("a").id, "a")
  h.eq(ns.Modules.get("zz"), nil)
end)

h.test("isEnabled defaults to true and follows setEnabled", function()
  local ns = load()
  ns.Modules.define(spec())
  h.eq(ns.Modules.isEnabled("a"), true)
  ns.Modules.setEnabled("a", false)
  h.eq(ns.Modules.isEnabled("a"), false)
  h.eq(ns.DB.profile().modules.a.enabled, false)
end)

h.test("setEnabled needs reload only with blizzard list and created frame", function()
  local ns = load()
  ns.Modules.define(spec({ id = "p", blizzard = { "PlayerFrame" } }))
  ns.Modules.define(spec({ id = "q" }))
  h.eq(ns.Modules.setEnabled("p", false), false) -- no frame yet
  ns.Modules.get("p").frame = {}
  ns.Modules.get("q").frame = {}
  h.eq(ns.Modules.setEnabled("p", true), true)
  h.eq(ns.Modules.setEnabled("q", false), false) -- no blizzard list
end)

h.test("a child follows its parent", function()
  local ns = load()
  ns.Modules.define(spec({ id = "a" }))
  ns.Modules.define(spec({ id = "b", parent = "a" }))
  h.eq(ns.Modules.isEnabled("b"), true)
  ns.Modules.setEnabled("a", false)
  h.eq(ns.Modules.isEnabled("b"), false)
  ns.Modules.setEnabled("a", true)
  ns.Modules.setEnabled("b", false) -- its own flag counts too
  h.eq(ns.Modules.isEnabled("b"), false)
end)

h.test("defaultEnabled false: off until set, then follows the flag", function()
  local ns = load()
  ns.Modules.define(spec({ defaultEnabled = false }))
  h.eq(ns.Modules.isEnabled("a"), false)
  ns.Modules.setEnabled("a", true)
  h.eq(ns.Modules.isEnabled("a"), true)
  ns.Modules.setEnabled("a", false)
  h.eq(ns.Modules.isEnabled("a"), false)
end)

h.test("a child of an off-by-default parent is off until the parent is on", function()
  local ns = load()
  ns.Modules.define(spec({ id = "g", defaultEnabled = false }))
  ns.Modules.define(spec({ id = "c", parent = "g" }))
  h.eq(ns.Modules.isEnabled("c"), false)
  ns.Modules.setEnabled("g", true)
  h.eq(ns.Modules.isEnabled("c"), true)
end)

h.test("needsReload decides setEnabled's answer when present", function()
  local ns = load()
  local hooked = false
  ns.Modules.define(spec({ needsReload = function() return hooked end }))
  h.eq(ns.Modules.setEnabled("a", false), false)
  hooked = true
  h.eq(ns.Modules.setEnabled("a", false), true)
end)

h.test("isShown follows enabled, hide, the switch and Edit Mode", function()
  local ns = h.load({ "Core/Util.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua", "Core/Options.lua" })
  ns.db, ns.chardb = ns.DB.init(nil, nil)
  ns.Modules.define(spec({ id = "a" }))
  ns.Modules.define(spec({ id = "qolsystems", kind = "misc", defaultEnabled = false }))
  local editing = false
  local modules = ns.DB.profile().modules
  -- no Glue at all: counts as outside Edit Mode
  for _, enabled in ipairs({ true, false }) do
    for _, hide in ipairs({ true, false }) do
      for _, switch in ipairs({ true, false }) do
        for _, edit in ipairs({ true, false }) do
          ns.Modules.setEnabled("a", enabled)
          ns.Modules.setEnabled("qolsystems", switch)
          modules.a.hide = hide
          editing = edit
          ns.EditMode = { Glue = { inEditMode = function() return editing end } }
          local want = enabled and not (hide and switch and not edit)
          h.eq(ns.Modules.isShown("a"), want,
            string.format("enabled=%s hide=%s switch=%s edit=%s", tostring(enabled), tostring(hide),
              tostring(switch), tostring(edit)))
        end
      end
    end
  end
  ns.EditMode = nil
  ns.Modules.setEnabled("a", true)
  ns.Modules.setEnabled("qolsystems", true)
  modules.a.hide = true
  h.eq(ns.Modules.isShown("a"), false, "no Glue: outside Edit Mode")
end)

h.test("canHide is false for a module on a Blizzard panel (system)", function()
  local ns = load()
  h.eq(ns.Modules.canHide({ id = "bar1", frame = {}, system = { name = "ActionBar" } }), false)
  h.eq(ns.Modules.canHide({ id = "player", frame = {} }), true)
end)

h.test("canHide is false for an action bars module with its own frame (the totem bar)", function()
  local ns = load()
  h.eq(ns.Modules.canHide({ id = "totem", frame = {}, group = "actionbars" }), false)
end)

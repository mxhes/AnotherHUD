local h = ...

local function load()
  return h.load({ "Core/Util.lua", "Core/QoLCatalog.lua" })
end

h.test("every entry is valid", function()
  local ns = load()
  for _, e in ipairs(ns.QoLCatalog.entries) do
    local ok, err = ns.QoLCatalog.validate(e)
    h.eq(ok, true, e.id .. ": " .. tostring(err))
  end
end)

h.test("ids are unique", function()
  local seen = {}
  for _, e in ipairs(load().QoLCatalog.entries) do
    h.eq(seen[e.id], nil, "duplicate " .. e.id)
    seen[e.id] = true
  end
end)

h.test("labels are at most 24 characters", function()
  for _, e in ipairs(load().QoLCatalog.entries) do
    h.eq(#e.label <= 24, true, e.id)
  end
end)

h.test("entries with an index name their enum", function()
  for _, e in ipairs(load().QoLCatalog.entries) do
    if e.index then
      h.eq(e.indexEnum, "EditModeAuraFrameSystemIndices", e.id)
    end
  end
end)

h.test("validate rejects bad entries", function()
  local V = load().QoLCatalog.validate
  h.eq((V({ id = "x", group = "wat", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = {}, system = "S", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "screen", label = "X", frames = { "F" }, tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = string.rep("a", 25), frames = { "F" }, system = "S", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, system = "S", index = "I", tip = "t" })), false)
  h.eq((V({ id = "x", group = "systems", label = "X", frames = { "F" }, system = "S", tip = "t" })), true)
end)

h.test("byGroup keeps order", function()
  local ns = load()
  local s = ns.QoLCatalog.byGroup("systems")
  h.eq(s[1].id, "buffs")
  h.eq(s[2].id, "debuffs")
  h.eq(#ns.QoLCatalog.byGroup("windows"), 0)
end)

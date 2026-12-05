local h = ...

-- The shared save / apply / restore loop of Camera and Graphics
-- (Core/CVarApply.lua), over injected get / set.
local NAMES = { "a", "b" }

local function apply()
  return h.load({ "Core/CVarApply.lua" }).CVarApply.apply
end

-- cv: { name = text }; returns get, set, sets (ordered "name=value")
local function client(cv, opts)
  opts = opts or {}
  local sets = {}
  local function get(name) if opts.getError then error("no") end return cv[name] end
  local function set(name, value)
    if opts.setError then error("protected") end
    sets[#sets + 1] = name .. "=" .. value
    cv[name] = value
  end
  return get, set, sets
end

h.test("cvar apply: an empty plan changes and saves nothing", function()
  local cv, owner = { a = "1", b = "2" }, {}
  local get, set, sets = client(cv)
  apply()({}, NAMES, owner, "saved", get, set)
  h.eq(sets, {})
  h.eq(owner.saved, nil)
end)

h.test("cvar apply: a wanted value saves the game's value once and sets it", function()
  local cv, owner = { a = "1", b = "2" }, {}
  local get, set, sets = client(cv)
  apply()({ a = "5" }, NAMES, owner, "saved", get, set)
  h.eq(sets, { "a=5" })
  h.eq(owner.saved, { a = "1" })
  apply()({ a = "5" }, NAMES, owner, "saved", get, set)
  h.eq(sets, { "a=5" })
end)

h.test("cvar apply: changing a value again keeps the first saved value", function()
  local cv, owner = { a = "1" }, {}
  local get, set = client(cv)
  apply()({ a = "5" }, NAMES, owner, "saved", get, set)
  apply()({ a = "6" }, NAMES, owner, "saved", get, set)
  h.eq(owner.saved, { a = "1" })
  h.eq(cv.a, "6")
end)

h.test("cvar apply: going back restores once and clears the saved value", function()
  local cv, owner = { a = "1" }, {}
  local get, set, sets = client(cv)
  apply()({ a = "5" }, NAMES, owner, "saved", get, set)
  apply()({}, NAMES, owner, "saved", get, set)
  h.eq(cv.a, "1")
  h.eq(owner.saved, {})
  local n = #sets
  apply()({}, NAMES, owner, "saved", get, set)
  h.eq(#sets, n)
end)

h.test("cvar apply: a value equal as a number is neither set nor saved", function()
  local cv, owner = { a = "5.000000" }, {}
  local get, set, sets = client(cv)
  apply()({ a = "5" }, NAMES, owner, "saved", get, set)
  h.eq(sets, {})
  h.eq(next(owner.saved or {}), nil)
end)

h.test("cvar apply: a restore the game refuses keeps the saved value", function()
  local cv, owner = { a = "1" }, {}
  local get, set = client(cv)
  apply()({ a = "5" }, NAMES, owner, "saved", get, set)
  local _, failing = client(cv, { setError = true })
  apply()({}, NAMES, owner, "saved", get, failing)
  h.eq(owner.saved, { a = "1" })
  h.eq(cv.a, "5")
  apply()({}, NAMES, owner, "saved", get, set)
  h.eq(cv.a, "1")
  h.eq(owner.saved, {})
end)

h.test("cvar apply: a name the game does not know is skipped, throwing calls raise nothing", function()
  local cv, owner = { a = "1" }, {}
  local get, set, sets = client(cv)
  apply()({ a = "5", b = "7" }, NAMES, owner, "saved", get, set)
  h.eq(sets, { "a=5" })
  local g2, s2 = client({ a = "1" }, { getError = true })
  apply()({ a = "5" }, NAMES, {}, "saved", g2, s2)
  local g3, s3 = client({ a = "1" }, { setError = true })
  apply()({ a = "5" }, NAMES, {}, "saved", g3, s3)
  h.eq(true, true)
end)

h.test("cvar apply: a missing owner table or calls do nothing", function()
  apply()({ a = "5" }, NAMES, nil, "saved", nil, nil)
  apply()(nil, NAMES, {}, "saved", function() end, function() end)
  h.eq(true, true)
end)

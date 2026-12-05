local h = ...
local fakes = dofile("tests/fakes.lua")

-- Quieter error text (QoL/Errors.lua): one switch, off by default, that
-- keeps known spam lines off the red on-screen text.

local FILES = { "Core/Util.lua", "Core/Locale.lua", "Core/DB.lua", "Core/Modules.lua", "Core/Combat.lua",
  "Core/Options.lua", "Core/QoLErrorRules.lua", "EditMode/Checklist.lua", "QoL/Errors.lua" }

local function with(globals, fn)
  local client = fakes.client{}
  local ok, err = pcall(fakes.withGlobals, globals, function()
    local ns = h.load(FILES)
    ns.db, ns.chardb = ns.DB.init(nil, nil)
    fn(ns, client)
  end)
  client.restore()
  if not ok then error(err, 0) end
end

-- Fake client: UIErrorsFrame records its calls in `s.calls`.
local function errors(s)
  s.calls = {}
  local function rec(name) return function(_, ...)
    local parts = { name }
    for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
    s.calls[#s.calls + 1] = table.concat(parts, ":")
  end end
  return {
    UIErrorsFrame = { RegisterEvent = rec("reg"), UnregisterEvent = rec("unreg"), AddMessage = rec("add") },
    ERR_OUT_OF_RAGE = "Not enough rage",
    SPELL_FAILED_NOT_READY = "Not ready yet",
  }
end

local function on(ns) ns.EditMode.Checklist.toggle("qolerrors", true) end

h.test("quieter error text is defined off by default in group errors", function()
  with(errors({}), function(ns)
    local spec = ns.Modules.get("qolerrors")
    h.eq({ ns.Modules.isEnabled("qolerrors"), spec.label, spec.group, spec.kind }, { false, "Quieter error text", "errors", "misc" })
  end)
end)

h.test("switched off: Blizzard keeps its event, nothing is forwarded", function()
  local s = {}
  with(errors(s), function(_, client)
    client.fire("UI_ERROR_MESSAGE", 1, "Not enough rage")
    h.eq(s.calls, {})
  end)
end)

h.test("switching on takes the event from Blizzard's frame, switching off gives it back", function()
  local s = {}
  with(errors(s), function(ns)
    on(ns)
    h.eq(s.calls, { "unreg:UI_ERROR_MESSAGE" })
    s.calls = {}
    ns.EditMode.Checklist.toggle("qolerrors", false)
    h.eq(s.calls, { "reg:UI_ERROR_MESSAGE" })
  end)
end)

h.test("a spam line is not shown, any other line is passed on", function()
  local s = {}
  with(errors(s), function(ns, client)
    on(ns)
    s.calls = {}
    client.fire("UI_ERROR_MESSAGE", 1, "Not enough rage")
    client.fire("UI_ERROR_MESSAGE", 2, "Not ready yet")
    h.eq(s.calls, {})
    client.fire("UI_ERROR_MESSAGE", 3, "Inventory is full")
    h.eq(s.calls, { "add:Inventory is full:1:0.1:0.1:1:3" })
  end)
end)

h.test("a missing message is ignored", function()
  local s = {}
  with(errors(s), function(ns, client)
    on(ns)
    s.calls = {}
    client.fire("UI_ERROR_MESSAGE", 1)
    h.eq(s.calls, {})
  end)
end)

h.test("without UIErrorsFrame switching on and a message do nothing and raise no error", function()
  with({}, function(ns, client)
    on(ns)
    client.fire("UI_ERROR_MESSAGE", 1, "Whatever")
    h.eq(ns.Modules.isEnabled("qolerrors"), true)
  end)
end)

h.test("with some message globals missing the others still match", function()
  local s = {}
  local g = errors(s)
  g.ERR_OUT_OF_RAGE = nil
  with(g, function(ns, client)
    on(ns)
    s.calls = {}
    client.fire("UI_ERROR_MESSAGE", 1, "Not ready yet")
    h.eq(s.calls, {})
  end)
end)

h.test("a kept line goes through Blizzard's TryDisplayMessage (voice and sound stay) when it exists", function()
  local s = {}
  local g = errors(s)
  g.UIErrorsFrame.TryDisplayMessage = function(_, kind, message, r, gr, b)
    s.calls[#s.calls + 1] = "try:" .. kind .. ":" .. message .. ":" .. type(r) .. ":" .. type(gr) .. ":" .. type(b)
  end
  with(g, function(ns, client)
    on(ns)
    s.calls = {}
    client.fire("UI_ERROR_MESSAGE", 3, "Inventory is full")
    h.eq(s.calls, { "try:3:Inventory is full:number:number:number" })
  end)
end)

h.test("a single-argument event (message only) is treated as the message", function()
  local s = {}
  with(errors(s), function(ns, client)
    on(ns)
    s.calls = {}
    client.fire("UI_ERROR_MESSAGE", "Not enough rage")
    h.eq(s.calls, {})
    client.fire("UI_ERROR_MESSAGE", "Inventory is full")
    h.eq(s.calls, { "add:Inventory is full:1:0.1:0.1:1:nil" })
  end)
end)

h.test("a TryDisplayMessage that errors falls back to AddMessage", function()
  local s = {}
  local g = errors(s)
  g.UIErrorsFrame.TryDisplayMessage = function() error("bad argument #2 to 'AddMessage'", 0) end
  with(g, function(ns, client)
    on(ns)
    s.calls = {}
    client.fire("UI_ERROR_MESSAGE", 3, "Inventory is full")
    h.eq(s.calls, { "add:Inventory is full:1:0.1:0.1:1:3" })
  end)
end)

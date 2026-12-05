local h = ...

-- Pure rules of the profile picker (Core/ProfileRules.lua).
local function rules()
  return h.load({ "Core/ProfileRules.lua" }).ProfileRules
end

h.test("validName trims and accepts a free name", function()
  local R = rules()
  h.eq({ R.validName("  Raid ", { "Default" }) }, { "Raid" })
  h.eq({ R.validName(string.rep("a", 24), {}) }, { string.rep("a", 24) })
end)

h.test("validName rejects empty, spaces only, too long and non-string", function()
  local R = rules()
  h.eq(R.validName("", {}), nil)
  h.eq(R.validName("   ", {}), nil)
  h.eq(R.validName(string.rep("a", 25), {}), nil)
  h.eq(R.validName(nil, {}), nil)
  h.eq(R.validName(5, {}), nil)
  h.eq(type(select(2, R.validName("", {}))), "string")
end)

h.test("validName rejects a duplicate, ignoring case", function()
  local R = rules()
  h.eq(R.validName("default", { "Default" }), nil)
  h.eq(R.validName("RAID", { "Default", "Raid" }), nil)
  h.eq(select(2, R.validName("raid", { "Raid" })), "taken")
end)

h.test("validName counts letters, not bytes", function()
  local R = rules()
  local a = string.char(195, 164) -- "a" with umlaut: two bytes
  local name = string.rep(a, 24) -- 24 letters, 48 bytes
  h.eq(R.validName(name, {}), name)
  h.eq(R.validName(name .. a, {}), nil)
end)

h.test("canDelete: not Default, not the active profile, not a non-string", function()
  local R = rules()
  h.eq(R.canDelete("Default", "Raid"), false)
  h.eq(R.canDelete("Raid", "Raid"), false)
  h.eq(R.canDelete(nil, "Raid"), false)
  h.eq(R.canDelete("Old", "Raid"), true)
end)

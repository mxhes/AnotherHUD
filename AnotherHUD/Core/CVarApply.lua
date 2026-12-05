local ADDON, ns = ...

-- The save / apply / restore loop shared by Camera and Graphics. For each
-- game setting (CVar) name: a value the plan wants is set, after the game's
-- own value was saved the first time; a name the plan no longer wants gets
-- its saved value back. Plain Lua: `get(name)` and `set(name, value)` are the
-- caller's client calls and run in a pcall.
local CVarApply = {}

-- Equal as text or as numbers ("2.600000" is "2.6").
local function same(a, b)
  if a == b then return true end
  local x, y = tonumber(a), tonumber(b)
  return x ~= nil and y ~= nil and x == y
end

-- plan: { [name] = text }; names: ordered list of every name the plan may
-- hold; the saved values live in owner[key] ({ [name] = text }, created at
-- the first change, so nothing is stored while every row is at default).
-- A name `get` does not know (nil) is skipped. The saved value is cleared
-- only once the game has it back.
function CVarApply.apply(plan, names, owner, key, get, set)
  if type(plan) ~= "table" or type(names) ~= "table" or type(owner) ~= "table"
    or type(get) ~= "function" or type(set) ~= "function" then return end
  for _, name in ipairs(names) do
    local wanted = plan[name]
    local ok, current = pcall(get, name)
    if ok and current ~= nil then
      if wanted then
        if type(owner[key]) ~= "table" then owner[key] = {} end
        local saved = owner[key]
        if saved[name] == nil and not same(current, wanted) then saved[name] = current end
        if not same(current, wanted) then pcall(set, name, wanted) end
      elseif type(owner[key]) == "table" and owner[key][name] ~= nil then
        local back = owner[key][name]
        if same(current, back) or pcall(set, name, back) then owner[key][name] = nil end
      end
    end
  end
end

ns.CVarApply = CVarApply

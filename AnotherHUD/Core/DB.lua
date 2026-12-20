local ADDON, ns = ...

-- Saved state. Account (AnotherHUDDB):
--   profiles[name] = { modules = { [moduleId] = { ...settings } } }
--   positions[layoutName][moduleId] = { point, x, y }   (Edit Mode layouts)
--   lastLayout = layoutName   (last Edit Mode layout seen; positions are
--                              taken from it when LibEditMode is missing)
--   panelOpen[moduleId][section] = true | false   (Edit Mode panel folds)
--   rings[charName] = { list = { ring, ... } }   (Core/RingStore.lua)
--   setup = { done, step }   (first-run wizard; done is true for saved data
--                             from before it existed, step is 1..4)
--   barsCopied = true   (set once the AnotherBars settings were copied in,
--                        Core/BarsCopy.lua; no default: unset until then)
-- Character (AnotherHUDCharDB):
--   profile = "Default"                                  (active profile name)
-- DB.init works on the tables it is given and touches no globals; Core.init
-- passes the saved variables and stores the result in ns.db / ns.chardb.
-- version 2 (Modern skin): Modern became the default skin; DB.keepClassic
-- moves saved data from before onto Classic where it had no skin stored.
-- version 3 (Graphite skin): Graphite became the default; DB.keepModern keeps
-- Modern where saved data had no skin stored.
local DB = {}

DB.DEFAULT_PROFILE = "Default"

DB.defaults = {
  version = 3,
  minimapButton = true,
  minimapAngle = 225,
  profiles = {},
  positions = {},
  panelOpen = {},
  rings = {},
}

DB.charDefaults = {
  profile = DB.DEFAULT_PROFILE,
}

local function newProfile()
  return { modules = {} }
end

-- Fills the saved tables with defaults (keeping what is there) and makes sure
-- the active profile exists. `saved` / `charSaved` may be nil (first run).
-- Returns db, chardb.
function DB.init(saved, charSaved)
  -- saved data from before versions were stored counts as version 1
  if type(saved) == "table" and saved.version == nil then saved.version = 1 end
  -- the setup wizard (UI/SetupWizard.lua) opens by itself only on a fresh
  -- install: saved data from before counts as done
  local hadData = type(saved) == "table" and next(saved) ~= nil
  local db = ns.Util.merge(type(saved) == "table" and saved or {}, DB.defaults)
  if type(db.setup) ~= "table" then db.setup = { done = hadData, step = 1 } end
  db.setup.done = db.setup.done == true
  local step = db.setup.step
  if type(step) ~= "number" or step < 1 or step > 4 or step ~= math.floor(step) then db.setup.step = 1 end
  local chardb = ns.Util.merge(type(charSaved) == "table" and charSaved or {}, DB.charDefaults)
  if type(db.rings) ~= "table" then db.rings = {} end
  if type(chardb.profile) ~= "string" or chardb.profile == "" then
    chardb.profile = DB.DEFAULT_PROFILE
  end
  if type(db.profiles[DB.DEFAULT_PROFILE]) ~= "table" then
    db.profiles[DB.DEFAULT_PROFILE] = newProfile()
  end
  -- a profile picked for this load (DB.setProfile before the /reload)
  if type(chardb.pending) == "string" then
    if type(db.profiles[chardb.pending]) == "table" then chardb.profile = chardb.pending end
    chardb.pending = nil
  end
  -- a profile that no longer exists (deleted from another character) falls back
  if type(db.profiles[chardb.profile]) ~= "table" then
    chardb.profile = DB.DEFAULT_PROFILE
  end
  for name, profile in pairs(db.profiles) do
    -- a broken entry (not a table) is dropped; clearing a field during pairs is allowed
    if type(profile) ~= "table" then
      db.profiles[name] = nil
    elseif type(profile.modules) ~= "table" then
      profile.modules = {}
    end
  end
  return db, chardb
end

-- Saved data from before version 2: every profile keeps Classic for each
-- module in `ids` (those with a Skin setting) that had no skin stored, or a
-- skin that is no longer one of `choices` (a removed skin such as Gilded;
-- nil: any stored skin is kept), so the new Modern default changes nobody's
-- look; the profile-wide skin (the options page row, the action bars) keeps
-- Classic too. Sets version 2; does nothing on version 2 and up.
function DB.keepClassic(db, ids, choices)
  if (tonumber(db.version) or 1) >= 2 then return end
  local valid
  if choices then
    valid = {}
    for _, v in ipairs(choices) do valid[v] = true end
  end
  for _, profile in pairs(db.profiles) do
    if type(profile) == "table" and profile.skin == nil then profile.skin = "Classic" end
    if type(profile) == "table" and type(profile.modules) == "table" then
      for _, id in ipairs(ids) do
        if type(profile.modules[id]) ~= "table" then profile.modules[id] = {} end
        local skin = profile.modules[id].skin
        if skin == nil or (valid and not valid[skin]) then profile.modules[id].skin = "Classic" end
      end
    end
  end
  db.version = 2
end

-- Saved data from before version 3: every profile (and each module in `ids`)
-- keeps Modern where it had no skin stored, so the new Graphite default
-- changes nobody's look. Sets version 3; does nothing on version 3 and up.
function DB.keepModern(db, ids)
  if (tonumber(db.version) or 1) >= 3 then return end
  for _, profile in pairs(db.profiles) do
    if type(profile) == "table" then
      if profile.skin == nil then profile.skin = "Modern" end
      if type(profile.modules) == "table" then
        for _, id in ipairs(ids) do
          if type(profile.modules[id]) ~= "table" then profile.modules[id] = {} end
          if profile.modules[id].skin == nil then profile.modules[id].skin = "Modern" end
        end
      end
    end
  end
  db.version = 3
end

-- The active profile table (ns.db / ns.chardb, set by Core.init after DB.init).
function DB.profile()
  return ns.db.profiles[ns.chardb.profile]
end

-- Profile names, Default first, the rest sorted (case-insensitive).
function DB.profileNames()
  local names = {}
  for name in pairs(ns.db.profiles) do
    if name ~= DB.DEFAULT_PROFILE then names[#names + 1] = name end
  end
  table.sort(names, function(a, b)
    local x, y = a:lower(), b:lower()
    if x == y then return a < b end
    return x < y
  end)
  table.insert(names, 1, DB.DEFAULT_PROFILE)
  return names
end

-- The profile name as stored, matched ignoring case; nil when there is none.
function DB.findProfile(name)
  if type(name) ~= "string" then return nil end
  local lower = name:lower()
  for stored in pairs(ns.db.profiles) do
    if stored:lower() == lower then return stored end
  end
end

-- The profile this character will use after the next /reload: the one picked
-- (DB.setProfile / DB.copyProfile), else the running one. The running
-- profile (DB.profile) never changes during a session, so the frames, the
-- options and later edits stay consistent until the reload.
function DB.chosenProfile()
  return ns.chardb.pending or ns.chardb.profile
end

-- Picks `name` for the next load; false when it does not exist.
function DB.setProfile(name)
  if type(name) ~= "string" or type(ns.db.profiles[name]) ~= "table" then return false end
  if name == ns.chardb.profile then ns.chardb.pending = nil else ns.chardb.pending = name end
  return true
end

-- Copies the running profile (deeply) under `newName` and picks it for the
-- next load; false when the name is not usable (ProfileRules.validName).
function DB.copyProfile(newName)
  local name = ns.ProfileRules.validName(newName, DB.profileNames())
  if not name then return false end
  ns.db.profiles[name] = ns.Util.copy(DB.profile())
  ns.chardb.pending = name
  return true
end

-- Deletes a profile; false for Default, the active profile and unknown names.
function DB.deleteProfile(name)
  if not ns.ProfileRules.canDelete(name, ns.chardb.profile) or name == ns.chardb.pending then return false end
  if type(ns.db.profiles[name]) ~= "table" then return false end
  ns.db.profiles[name] = nil
  return true
end

ns.DB = DB

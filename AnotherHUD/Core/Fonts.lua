local ADDON, ns = ...

-- Text options (font, outline, shadow): the font list, the style a frame's
-- options give, and the one helper that sets a font string. Every text on
-- our frames goes through Fonts.apply. Adapted from AnotherLedger
-- UI/Fonts.lua (same author). Pure but for refresh and apply (client calls
-- inside functions only).
local Fonts = {}

-- The Font dropdown's first value: the frame's skin font (Theme.fontOf).
Fonts.SKIN = "Skin font"

-- Outline dropdown values and the SetFont flags they stand for.
Fonts.outlineChoices = { "None", "Thin", "Thick" }
Fonts.FLAGS = { None = "", Thin = "OUTLINE", Thick = "THICKOUTLINE" }

-- The addon's own fonts, then well-known game fonts every client has.
local BUILT_IN = {
  { "Inter", ns.Theme.fontFiles.inter },
  { "Inter SemiBold", ns.Theme.fontFiles.interSemiBold },
  { "Friz Quadrata", "Fonts\\FRIZQT__.TTF" },
  { "Arial Narrow", "Fonts\\ARIALN.TTF" },
  { "Skurri", "Fonts\\skurri.ttf" },
  { "Morpheus", "Fonts\\MORPHEUS.ttf" },
}

-- Game font objects whose files are offered too (missing ones are skipped).
local GAME_FONT_OBJECTS = {
  "GameFontNormal", "ChatFontNormal", "NumberFontNormal", "QuestFont", "SystemFont_Med1",
  "GameFontNormalHuge", "CombatTextFont", "ZoneTextFont", "SubZoneTextFont", "DestinyFontLarge",
  "MailFont_Large", "InvoiceFont_Med", "SpellFont_Small", "Fancy16Font", "FriendsFont_Normal",
}

-- Names of known font files (lower-case base name, no extension).
local FILE_NAMES = {
  frizqt__ = "Friz Quadrata", frizqt___cyr = "Friz Quadrata (Cyrillic)", arialn = "Arial Narrow",
  skurri = "Skurri", skurri_cyr = "Skurri (Cyrillic)", morpheus = "Morpheus",
  morpheus_cyr = "Morpheus (Cyrillic)", nim_____ = "Nimrod", k_damage = "Damage",
  k_pagetext = "Page text", ["2002"] = "2002", ["2002b"] = "2002 Bold",
}

-- Pure. A display name for a font file path: a known name, else its base name.
local function fileLabel(path)
  local base = tostring(path):match("([^\\/]+)$") or tostring(path)
  base = base:gsub("%.[^.]+$", "")
  return FILE_NAMES[base:lower()] or base
end

-- Pure. The Font dropdown's names and name -> file: Skin font, the built-in
-- fonts, the files of game font objects (`gameFiles`, an array of paths) not
-- listed yet, then LibSharedMedia's fonts (`lsm`, name -> path, or nil)
-- sorted by name. A file or a name already listed is skipped.
function Fonts.build(gameFiles, lsm)
  local names, files, seenFile = { Fonts.SKIN }, {}, {}
  local function add(name, path)
    if type(name) ~= "string" or type(path) ~= "string" or path == "" then return end
    if files[name] or name == Fonts.SKIN or seenFile[path:lower()] then return end
    seenFile[path:lower()] = true
    names[#names + 1], files[name] = name, path
  end
  for _, font in ipairs(BUILT_IN) do add(font[1], font[2]) end
  for _, path in ipairs(gameFiles or {}) do add(fileLabel(path), path) end
  if type(lsm) == "table" then
    local sorted = {}
    for name in pairs(lsm) do
      if type(name) == "string" then sorted[#sorted + 1] = name end
    end
    table.sort(sorted, function(a, b) return a:lower() < b:lower() end)
    for _, name in ipairs(sorted) do add(name, lsm[name]) end
  end
  return names, files
end

-- The shared list: the Font dropdowns hold this very table (filled in place
-- by refresh), so they see fonts found later.
Fonts.names, Fonts.files = Fonts.build(nil, nil)

-- UNVERIFIED (check in client): the game font objects' GetFont and
-- LibSharedMedia's HashTable("font") (when another addon loaded it) on
-- Forever. Rebuilds the list in place; true when it changed.
function Fonts.refresh()
  local gameFiles = {}
  for _, name in ipairs(GAME_FONT_OBJECTS) do
    local obj = _G[name]
    if type(obj) == "table" and type(obj.GetFont) == "function" then
      local ok, file = pcall(obj.GetFont, obj)
      if ok and type(file) == "string" then gameFiles[#gameFiles + 1] = file end
    end
  end
  local lsm
  local stub = rawget(_G, "LibStub")
  if stub then
    local ok, lib = pcall(stub, "LibSharedMedia-3.0", true)
    if ok and type(lib) == "table" and type(lib.HashTable) == "function" then
      local ok2, t = pcall(lib.HashTable, lib, "font")
      if ok2 then lsm = t end
    end
  end
  local names, files = Fonts.build(gameFiles, lsm)
  local changed = #names ~= #Fonts.names
  for i, name in ipairs(names) do
    if Fonts.names[i] ~= name or Fonts.files[name] ~= files[name] then changed = true end
  end
  if not changed then return false end
  for i = #Fonts.names, 1, -1 do Fonts.names[i] = nil end
  for i, name in ipairs(names) do Fonts.names[i] = name end
  for k in pairs(Fonts.files) do Fonts.files[k] = nil end
  for k, v in pairs(files) do Fonts.files[k] = v end
  return true
end

-- Pure. The text style of a frame: its skin (Theme skin table, nil =
-- the game font) and its options fontFace / fontOutline / fontShadow (nil =
-- today's look: skin font, thin outline, no shadow). An unknown font reads as
-- the skin font, an unknown outline as Thin.
function Fonts.style(skin, face, outline, shadow)
  local fallback = ns.Theme.fontOf(skin)
  local picked = face and Fonts.files[face]
  return {
    file = picked or fallback,
    fallback = fallback,
    -- numbers: the picked font, else the skin's number font (Blizzard:
    -- Arial Narrow)
    numberFile = picked or ns.Theme.numberFontOf(skin),
    flags = Fonts.FLAGS[outline] or Fonts.FLAGS.Thin,
    shadow = shadow == true,
  }
end

-- Pure. The variant of `style` (nil = the default style) for texts that
-- are numbers (health / power values, timers, counts, clock): its numberFile.
function Fonts.number(style)
  style = style or Fonts.style(nil)
  local out = {}
  for k, v in pairs(style) do out[k] = v end
  out.file = style.numberFile or style.file
  return out
end

-- Sets font string `fs` to `style` (Fonts.style; nil = the default style)
-- at `size`: the font, the skin font when the client refuses the file, and
-- the shadow (1 px down right in black, or none).
function Fonts.apply(fs, style, size)
  style = style or Fonts.style(nil)
  -- UNVERIFIED (check in client): SetFont returns false for a file the
  -- client can't load (on Forever it may return nothing; then no fallback).
  if fs:SetFont(style.file, size, style.flags) == false and style.fallback ~= style.file then
    fs:SetFont(style.fallback, size, style.flags)
  end
  if style.shadow then
    fs:SetShadowOffset(1, -1)
    fs:SetShadowColor(0, 0, 0, 1)
  else
    fs:SetShadowOffset(0, 0)
    fs:SetShadowColor(0, 0, 0, 0)
  end
end

-- The Font, Outline and Text shadow controls of a module's settings, with
-- their defaults written into `d` (today's look). The Font control holds
-- Fonts.names itself (`live`: the Edit Mode panel reads it on each open).
function Fonts.controls(d)
  d.fontFace, d.fontOutline, d.fontShadow = Fonts.SKIN, "Thin", false
  local outlines = {}
  for i, v in ipairs(Fonts.outlineChoices) do outlines[i] = v end
  return {
    { key = "fontFace", type = "dropdown", label = "Font", tooltip = "Font of the texts on the frame.",
      values = Fonts.names, live = true },
    { key = "fontOutline", type = "dropdown", label = "Outline", tooltip = "Dark edge around the letters.",
      values = outlines },
    { key = "fontShadow", type = "checkbox", label = "Text shadow", tooltip = "A soft shadow under the texts." },
  }
end

ns.Fonts = Fonts

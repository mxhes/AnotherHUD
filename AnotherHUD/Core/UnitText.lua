local ADDON, ns = ...

-- Pure rules for the texts on unit frames. Health, power and level values can
-- be secret: they are never compared or computed on here, only handed back as
-- format arguments for SetFormattedText.
local UnitText = {}
local L, Util = ns.L, ns.Util

-- The stored values of the bar text option (also the dropdown texts through L).
UnitText.FORMATS = { "None", "Percent", "Value", "Value + Percent" }

-- `mode` one of FORMATS; src = { cur, max, pct, dead, offline }; abbr is the
-- number shortener (the client's AbbreviateNumbers). Returns the format
-- string and the argument list for SetFormattedText.
function UnitText.bar(mode, src, abbr)
  if mode == "Percent" or mode == "Value" or mode == "Value + Percent" then
    if src.dead or src.offline then
      local c = ns.Theme.unitColors.deadText
      local function hex(v) return string.format("%02x", math.floor(v * 255 + 0.5)) end
      local fmt = "|cff" .. hex(c[1]) .. hex(c[2]) .. hex(c[3]) .. "%s|r"
      return fmt, { src.dead and L["Dead"] or L["Offline"] }
    end
    if mode == "Percent" then return "%.0f%%", { src.pct } end
    if mode == "Value" then return "%s / %s", { abbr(src.cur), abbr(src.max) } end
    return "%s | %.0f%%", { abbr(src.cur), src.pct }
  end
  return "", {}
end

-- The level text: a secret level is formatted by the client; no level or a
-- skull level (<= 0 / -1) shows "??".
function UnitText.level(level)
  if Util.isSecret(level) then return "%d", { level } end
  if type(level) ~= "number" or level <= 0 then return "%s", { "??" } end
  return "%d", { level }
end

-- The level in front of the name on a frame without a portrait (mockup 9):
-- colored by the classification (plain only; a secret one counts as normal)
-- in the palette `colors` (Theme.colorsOf): normal hint, elite / world boss
-- amber with a "+", rare silver, rare elite silver with an amber "+", no
-- level "??" in amber. The level only travels on as an argument.
-- Returns fmt (ending in a space), args.
function UnitText.levelPrefix(level, classification, colors)
  local hex = ns.Theme.colorToHex
  local fmt, args = UnitText.level(level)
  local c = classification
  if Util.isSecret(c) then c = nil end
  local gold = colors.gold
  local col, plus = colors.hint, false
  if fmt == "%s" then
    col = gold
  elseif c == "elite" or c == "worldboss" then
    col, plus = gold, true
  elseif c == "rare" then
    col = ns.Theme.unitColors.rare
  elseif c == "rareelite" then
    col, plus = ns.Theme.unitColors.rare, true
  end
  local out = "|cff" .. hex(col) .. fmt .. "|r"
  if plus then out = out .. "|cff" .. hex(gold) .. "+|r" end
  return out .. " ", args
end

-- The role glyph in front of the name (a texture escape at text height);
-- "" without a file.
function UnitText.roleGlyph(file)
  if not file then return "" end
  return "|T" .. file .. ":0|t "
end

ns.UnitText = UnitText

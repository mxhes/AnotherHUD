local ADDON, ns = ...

-- The Blizzard skin's proc glow (APPROVED.md §10): Blizzard's own proc loop
-- flipbook (Theme.atlas.procLoop), played on a frame of ours on the button.
-- Forever never shows Blizzard's spell alert, so Skin/Procs.lua turns this
-- on and off from our own spell lists, as it does the gold pulse. Same
-- shape as a Skin/Glow.lua glow: frame, show, hide.
ns.Skin = ns.Skin or {}
local ProcFlipbook = {}
ProcFlipbook.__index = ProcFlipbook

-- Whether the client has the flipbook's atlas.
function ProcFlipbook.available()
  local tex = rawget(_G, "C_Texture")
  if type(tex) ~= "table" or type(tex.GetAtlasInfo) ~= "function" then return false end
  local ok, info = pcall(tex.GetAtlasInfo, ns.Theme.atlas.procLoop)
  return ok and info ~= nil
end

-- The numbers live in Theme.button.procFlipbook.
function ProcFlipbook.attach(button, level)
  local F = ns.Theme.button.procFlipbook
  local frame = CreateFrame("Frame", nil, button)
  frame:SetFrameLevel(level or 1)
  frame:SetPoint("CENTER", button, "CENTER", 0, 0)
  local w = (button.GetWidth and button:GetWidth()) or 0
  local h = (button.GetHeight and button:GetHeight()) or 0
  if not ns.Util.isNumber(w) or w <= 0 then w = 45 end
  if not ns.Util.isNumber(h) or h <= 0 then h = w end
  frame:SetSize(w * F.scale, h * F.scale)
  local texture = frame:CreateTexture(nil, "OVERLAY")
  texture:SetAtlas(ns.Theme.atlas.procLoop)
  texture:SetAllPoints(frame)
  local group = frame:CreateAnimationGroup()
  group:SetLooping("REPEAT")
  local flip = group:CreateAnimation("FlipBook")
  flip:SetTarget(texture)
  flip:SetFlipBookRows(F.rows)
  flip:SetFlipBookColumns(F.columns)
  flip:SetFlipBookFrames(F.frames)
  flip:SetDuration(F.duration)
  frame:Hide()
  return setmetatable({ kind = "flipbook", frame = frame, texture = texture, group = group, button = button },
    ProcFlipbook)
end

-- Blizzard's own spell alert stays as it is (it is Blizzard's art too).
function ProcFlipbook:show()
  if self.on then return end
  self.on = true
  self.frame:Show()
  self.group:Play()
end

function ProcFlipbook:hide()
  if not self.on then return end
  self.on = false
  self.group:Stop()
  self.frame:Hide()
end

ns.Skin.ProcFlipbook = ProcFlipbook

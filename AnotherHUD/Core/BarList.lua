local ADDON, ns = ...

-- Blizzard's bars that AnotherHUD re-skins, in panel order. Pure data.
--   frame:  the bar frame's global name; frames: names to try in order
--           when it differs between clients (BarList.frame)
--   button: the buttons' global name prefix (button .. 1 .. count)
--   system: the key in Enum.EditModeActionBarSystemIndices
-- Checked in the client: every frame / button name and system key on
-- Forever.
local BarList = {}

BarList.list = {
  { id = "bar1", label = "Action Bar 1", frame = "MainActionBar", frames = { "MainActionBar", "MainMenuBar" }, button = "ActionButton", count = 12, system = "MainBar" },
  { id = "bar2", label = "Action Bar 2", frame = "MultiBarBottomLeft", button = "MultiBarBottomLeftButton", count = 12, system = "Bar2" },
  { id = "bar3", label = "Action Bar 3", frame = "MultiBarBottomRight", button = "MultiBarBottomRightButton", count = 12, system = "Bar3" },
  { id = "bar4", label = "Action Bar 4", frame = "MultiBarRight", button = "MultiBarRightButton", count = 12, system = "RightBar1" },
  { id = "bar5", label = "Action Bar 5", frame = "MultiBarLeft", button = "MultiBarLeftButton", count = 12, system = "RightBar2" },
  { id = "bar6", label = "Action Bar 6", frame = "MultiBar5", button = "MultiBar5Button", count = 12, system = "ExtraBar1" },
  { id = "bar7", label = "Action Bar 7", frame = "MultiBar6", button = "MultiBar6Button", count = 12, system = "ExtraBar2" },
  { id = "bar8", label = "Action Bar 8", frame = "MultiBar7", button = "MultiBar7Button", count = 12, system = "ExtraBar3" },
  { id = "stance", label = "Stance Bar", frame = "StanceBar", button = "StanceButton", count = 10, system = "StanceBar" },
  { id = "petbar", label = "Pet Bar", frame = "PetActionBar", button = "PetActionButton", count = 10, system = "PetActionBar" },
}

local byId = {}
for _, bar in ipairs(BarList.list) do byId[bar.id] = bar end

function BarList.get(id)
  return byId[id]
end

-- The bar's frame, or nil. Forever names the main bar MainActionBar (its
-- buttons sit in MainActionBarButtonContainer1..12); older clients call it
-- MainMenuBar.
-- Checked in the client: MainActionBar is the main bar on Forever.
function BarList.frame(id)
  local bar = byId[id]
  if not bar then return nil end
  for _, name in ipairs(bar.frames or { bar.frame }) do
    local f = rawget(_G, name)
    if type(f) == "table" then return f end
  end
  return nil
end

ns.BarList = BarList

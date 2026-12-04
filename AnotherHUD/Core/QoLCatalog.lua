local ADDON, ns = ...

-- Catalog of the Blizzard frames the Quality of life part hides outside Edit
-- Mode, moves through an Edit Mode box of ours (screen elements) or lets
-- the player move (windows). Plain Lua, no client calls; later code resolves the names.
local QoLCatalog = {}

local GROUPS = { systems = true, screen = true, windows = true }
local MAX_LABEL = 24
local AURA_ENUM = "EditModeAuraFrameSystemIndices"

-- Checked in the client (2026-12-03): every frame name and Edit Mode system
-- key below exists on Forever and Hide works. (Vehicle seat is not an Edit
-- Mode system on Forever: it goes to the screen elements in Plan 2.)
QoLCatalog.entries = {
  { id = "buffs", group = "systems", label = "Buffs", frames = { "BuffFrame" },
    system = "AuraFrame", index = "BuffFrame", indexEnum = AURA_ENUM, protected = false,
    tip = "Hides your buffs outside Edit Mode" },
  { id = "debuffs", group = "systems", label = "Debuffs", frames = { "DebuffFrame" },
    system = "AuraFrame", index = "DebuffFrame", indexEnum = AURA_ENUM, protected = false,
    tip = "Hides your debuffs outside Edit Mode" },
  { id = "objectives", group = "systems", label = "Objective tracker",
    frames = { "ObjectiveTrackerFrame" }, system = "ObjectiveTracker", protected = false,
    tip = "Hides the quest and objective list outside Edit Mode" },
  { id = "chat", group = "systems", label = "Chat", frames = { "ChatFrame1" },
    also = { "GeneralDockManager", "ChatFrameMenuButton", "ChatFrameChannelButton", "QuickJoinToastButton" },
    dockedChat = true, -- the docked chat windows (Combat Log, ...) go with it; floating ones stay
    system = "ChatFrame", protected = false,
    tip = "Hides the chat window and its buttons outside Edit Mode; chat still arrives" },
  { id = "talkinghead", group = "systems", label = "Talking head", frames = { "TalkingHeadFrame" },
    system = "TalkingHeadFrame", protected = false,
    tip = "Hides the talking head pop-ups" },
  { id = "encounterbar", group = "systems", label = "Encounter bar", frames = { "EncounterBar" },
    system = "EncounterBar", protected = false,
    tip = "Hides the encounter bar (boss and event power)" },
  { id = "extraability", group = "systems", label = "Extra action button",
    frames = { "ExtraAbilityContainer" }, system = "ExtraAbilities", protected = true,
    tip = "Hides the extra action button and zone ability" },
  { id = "vehicleleave", group = "systems", label = "Vehicle leave button",
    frames = { "MainMenuBarVehicleLeaveButton" }, system = "VehicleLeaveButton", protected = true,
    tip = "Hides the leave vehicle button; leave with the key binding" },
  { id = "loot", group = "systems", label = "Loot window", frames = { "LootFrame" },
    system = "LootFrame", protected = false,
    tip = "Hides the loot window; use auto loot" },
  { id = "durability", group = "systems", label = "Durability", frames = { "DurabilityFrame" },
    system = "DurabilityFrame", protected = false,
    tip = "Hides the durability figure" },
  -- Screen elements: frames Edit Mode leaves out; we draw a box to move, scale
  -- and hide them. UNVERIFIED (check in client): every frame name below except
  -- CompactRaidFrameManager (seen with /fstack on 2026-12-03), and the sizes,
  -- which are placeholders until the frame itself reports one.
  { id = "raidmanager", group = "screen", label = "Raid manager",
    frames = { "CompactRaidFrameManager" }, protected = true, size = { w = 200, h = 140 },
    tip = "Moves or hides the raid and party manager (markers, Leave Party)" },
  { id = "vehicleseat", group = "screen", label = "Vehicle seat",
    frames = { "VehicleSeatIndicator" }, protected = false, size = { w = 128, h = 128 },
    tip = "Moves or hides the vehicle seat display" },
  { id = "zonetext", group = "screen", label = "Zone text",
    frames = { "ZoneTextFrame" }, also = { "SubZoneTextFrame" }, protected = false,
    size = { w = 500, h = 100 },
    tip = "Moves or hides the zone and subzone text" },
  { id = "errors", group = "screen", label = "Error messages",
    frames = { "UIErrorsFrame" }, protected = false, size = { w = 512, h = 60 },
    tip = "Moves or hides the red error and yellow info messages" },
  { id = "topcenter", group = "screen", label = "Top center widgets",
    frames = { "UIWidgetTopCenterContainerFrame" }, protected = false, size = { w = 300, h = 60 },
    tip = "Moves or hides the widgets at the top of the screen (capture bars, scores)" },
  { id = "alerts", group = "screen", label = "Alerts",
    frames = { "AlertFrame" }, protected = false, size = { w = 300, h = 100 },
    tip = "Moves or hides achievement and loot alerts" },
  { id = "readycheck", group = "screen", label = "Ready check",
    frames = { "ReadyCheckFrame" }, protected = false, size = { w = 320, h = 100 },
    tip = "Moves or hides the ready check; while hidden you can't answer it" },
  { id = "rolepoll", group = "screen", label = "Role poll",
    frames = { "RolePollPopup" }, protected = false, size = { w = 300, h = 150 },
    tip = "Moves or hides the role poll; while hidden you can't answer it" },
  { id = "bntoast", group = "screen", label = "Battle.net toasts",
    frames = { "BNToastFrame" }, protected = false, size = { w = 300, h = 60 },
    tip = "Moves or hides Battle.net friend alerts" },
  { id = "gmticket", group = "screen", label = "GM ticket",
    frames = { "TicketStatusFrame" }, protected = false, size = { w = 200, h = 40 },
    tip = "Moves or hides the GM ticket status" },
  -- Windows: Blizzard windows we draw a box for, to move and scale them; never
  -- hidden. `pickShown`: the first frame that exists and is shown is the one
  -- moved, else the first that exists. `windowedOnly`: left alone while the frame
  -- is maximized (the world map). UNVERIFIED (check in client): every
  -- frame name below, and the sizes (placeholders until the window itself
  -- reports one).
  { id = "character", group = "windows", label = "Character",
    frames = { "CharacterFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 340, h = 425 },
    tip = "Moves the character window" },
  { id = "bags", group = "windows", label = "Bags",
    frames = { "ContainerFrameCombinedBags", "ContainerFrame1" }, -- UNVERIFIED (check in client)
    pickShown = true, protected = false, size = { w = 380, h = 420 },
    tip = "Moves your bags" },
  { id = "spellbook", group = "windows", label = "Spellbook",
    frames = { "PlayerSpellsFrame", "SpellBookFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 580, h = 420 },
    tip = "Moves the spellbook and talents window" },
  { id = "professions", group = "windows", label = "Professions",
    frames = { "ProfessionsFrame", "TradeSkillFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 540, h = 480 },
    tip = "Moves the professions window" },
  { id = "collections", group = "windows", label = "Collections",
    frames = { "CollectionsJournal" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 700, h = 560 },
    tip = "Moves the collections window" },
  { id = "groupfinder", group = "windows", label = "Group finder",
    frames = { "PVEFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 570, h = 430 },
    tip = "Moves the group finder window" },
  { id = "achievements", group = "windows", label = "Achievements",
    frames = { "AchievementFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 770, h = 520 },
    tip = "Moves the achievements window" },
  { id = "worldmap", group = "windows", label = "World map",
    frames = { "WorldMapFrame" }, -- UNVERIFIED (check in client)
    windowedOnly = true, -- left alone while IsMaximized() (UNVERIFIED, check in client)
    protected = false, size = { w = 700, h = 480 },
    tip = "Moves the world map window while it is windowed" },
  { id = "bank", group = "windows", label = "Bank",
    frames = { "BankFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 380, h = 430 },
    tip = "Moves the bank window" },
  { id = "mail", group = "windows", label = "Mail",
    frames = { "MailFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 380, h = 430 },
    tip = "Moves the mail window" },
  { id = "vendor", group = "windows", label = "Vendor",
    frames = { "MerchantFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 340, h = 440 },
    tip = "Moves the vendor window" },
  { id = "trainer", group = "windows", label = "Trainer",
    frames = { "ClassTrainerFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 340, h = 440 },
    tip = "Moves the trainer window" },
  { id = "gossip", group = "windows", label = "Gossip",
    frames = { "GossipFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 340, h = 440 },
    tip = "Moves the gossip window" },
  { id = "quest", group = "windows", label = "Quest",
    frames = { "QuestFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 340, h = 440 },
    tip = "Moves the quest window" },
  { id = "auction", group = "windows", label = "Auction house",
    frames = { "AuctionHouseFrame", "AuctionFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 800, h = 540 },
    tip = "Moves the auction house window" },
  { id = "friends", group = "windows", label = "Friends",
    frames = { "FriendsFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 350, h = 500 },
    tip = "Moves the friends window" },
  { id = "guild", group = "windows", label = "Guild",
    frames = { "CommunitiesFrame", "GuildFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 800, h = 540 },
    tip = "Moves the guild window" },
  { id = "calendar", group = "windows", label = "Calendar",
    frames = { "CalendarFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 540, h = 430 },
    tip = "Moves the calendar window" },
  { id = "gamemenu", group = "windows", label = "Game menu",
    frames = { "GameMenuFrame" }, -- UNVERIFIED (check in client)
    protected = false, size = { w = 200, h = 300 },
    tip = "Moves the game menu" },
}

local function isString(v)
  return type(v) == "string" and v ~= ""
end

local function stringList(t)
  if type(t) ~= "table" then return false end
  for _, v in ipairs(t) do
    if not isString(v) then return false end
  end
  return true
end

function QoLCatalog.validate(e)
  if type(e) ~= "table" then return false, "not a table" end
  if not isString(e.id) then return false, "id" end
  if not GROUPS[e.group] then return false, "group" end
  if not isString(e.label) or #e.label > MAX_LABEL then return false, "label" end
  if not stringList(e.frames) or #e.frames == 0 then return false, "frames" end
  if e.also ~= nil and not stringList(e.also) then return false, "also" end
  if not isString(e.tip) then return false, "tip" end
  if e.pickShown ~= nil and type(e.pickShown) ~= "boolean" then return false, "pickShown" end
  if e.windowedOnly ~= nil and type(e.windowedOnly) ~= "boolean" then return false, "windowedOnly" end
  if e.group == "systems" then
    if not isString(e.system) then return false, "system" end
  else
    local s = e.size
    if type(s) ~= "table" or not ns.Util.isNumber(s.w) or not ns.Util.isNumber(s.h) then
      return false, "size"
    end
    local p = e.pos
    if p ~= nil and (type(p) ~= "table" or not isString(p.point)
      or not ns.Util.isNumber(p.x) or not ns.Util.isNumber(p.y)) then
      return false, "pos"
    end
  end
  if e.index ~= nil and not isString(e.indexEnum) then return false, "indexEnum" end
  return true
end

function QoLCatalog.byGroup(group)
  local out = {}
  for _, e in ipairs(QoLCatalog.entries) do
    if e.group == group then out[#out + 1] = e end
  end
  return out
end

ns.QoLCatalog = QoLCatalog

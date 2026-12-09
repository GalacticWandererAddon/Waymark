local _, ns = ...
local GetNumSkillLines = GetNumSkillLines or ns.GetNumSkillLines
local GetSkillLineInfo = GetSkillLineInfo or ns.GetSkillLineInfo
local GetSpellInfo = GetSpellInfo or ns.GetSpellInfo

-- Townsfolk on the Battlefield Map: innkeepers, flight masters, trainers, vendors...
-- Who and where comes from the quest data, ours or QuestieDB's (which NPCs are which type: QuestData.lua's
-- ns.TownsfolkIds; each NPC's spawn points), and from our own, learned as you
-- play (below; shown with townsfolk.useLearned, and then without QuestieDB too).
-- Icons are Blizzard's own minimap tracking art where it exists. Same-type
-- townsfolk close together share one pin listing them all (townsfolk.mergeYards).

local TEMPLATE = "BFITownsfolkPinTemplate"
local TRACKING = "Interface\\Minimap\\tracking\\"
local MEDIA = ns.MEDIA

-- key = townsfolk/vendor type (QuestData.lua sorts NPCs into these); icon =
-- Blizzard art, or our own in the tracking style where Blizzard has no tracking
-- icon for it (Media\Vendor*.tga, drawn by tools\vendor_icons.py)
ns.TOWNSFOLK_TYPES = {
    services = {
        { key = "Repair",         label = "Repair",          icon = TRACKING .. "repair" },
        { key = "Innkeeper",      label = "Innkeeper",       icon = TRACKING .. "innkeeper" },
        { key = "Mailbox",        label = "Mailbox",         icon = TRACKING .. "mailbox", object = true },
        { key = "Flight Master",  label = "Flight master",   icon = TRACKING .. "flightmaster" },
        { key = "Stable Master",  label = "Stable master",   icon = TRACKING .. "stablemaster" },
        { key = "Auctioneer",     label = "Auctioneer",      icon = TRACKING .. "auctioneer" },
        { key = "Banker",         label = "Banker",          icon = TRACKING .. "banker" },
        { key = "Battlemaster",   label = "Battlemaster",    icon = TRACKING .. "battlemaster" },
        { key = "Spirit Healer",  label = "Spirit healer",   icon = "Interface\\RaidFrame\\Raid-Icon-Rez" },
        { key = "Class Trainer",  label = "Class trainer",   icon = TRACKING .. "class" },
        -- (an axe of ours, tools/weapon_master_art.py: the game's attack cursor, a sword, is a "slay" objective's
        -- icon too, the user 2026-11-08)
        { key = "Weapon Master",  label = "Weapon master",   icon = MEDIA .. "WeaponMaster" },
        { key = "Portal Trainer", label = "Portal trainer",  icon = "Interface\\Minimap\\Vehicle-AllianceMagePortal" },
    },
    vendors = {
        { key = "Food",        label = "Food & drink",  icon = TRACKING .. "food" },
        { key = "Ammo",        label = "Ammo",          icon = TRACKING .. "ammunition" },
        { key = "Reagents",    label = "Reagents",      icon = TRACKING .. "reagents" },
        { key = "Poisons",     label = "Poisons",       icon = TRACKING .. "poisons" },
        { key = "General",     label = "General goods", icon = MEDIA .. "VendorGeneral" },
        { key = "Trade Goods", label = "Trade goods",   icon = MEDIA .. "VendorTradeGoods" },
        { key = "Potions",     label = "Potions",       icon = MEDIA .. "VendorPotions" },
    },
}
local PROFESSION_ICON = TRACKING .. "profession"
-- graveMark: how a spirit healer is drawn: "stone", an inked headstone (tools/ink_marks.py), or "game", the game's icon
local HEADSTONE = MEDIA .. "Marks\\Headstone"

-- vendor lists depend on level; QuestData.lua re-sorts them on level-up
local LEVEL_DEPENDENT = { Food = true, Ammo = true }

-- One pin per NPC: someone who is several of these at once (an innkeeper
-- selling food, a general supplier with arrows) is drawn as the first of its
-- types that's ticked, in this order; the tooltip lists the others. Services
-- before vendors, then the vendor most people look for first.
local PIN_ORDER = {
    "Flight Master", "Innkeeper", "Banker", "Auctioneer", "Stable Master", "Battlemaster", "Spirit Healer",
    "Class Trainer", "Weapon Master", "Portal Trainer", "professions", "Repair",
    "Ammo", "Reagents", "Poisons", "General", "Food", "Trade Goods", "Potions",
}
local PIN_RANK = {}
for i, key in ipairs(PIN_ORDER) do PIN_RANK[key] = i end
local function PinRank(key)
    if type(key) == "number" then key = "professions" end  -- (a profession's trainers)
    return PIN_RANK[key] or #PIN_ORDER + 1
end
-- A type that's everywhere round a spot says little there: with CROWD or more of it within CROWD_YARDS, a
-- pin there shows its next type in PIN_ORDER (the user, 2026-11-08: Auberdine's forge, four repair
-- vendors, was all anvils over the trade goods and the tailoring supplier)
local CROWD, CROWD_YARDS = 3, 60

-- older learned townsfolk were filed under types since folded into others
local LEARNED_AS = { Food = "Drink", General = "Bags" }

local function Cfg() return ns.db.townsfolk end

-- Index ---------------------------------------------------------------------

-- cache[key] = { [uiMapID] = { {x=, y=, id=, name=, sub=}, ... } }
local cache = {}
local building = {}  -- keys waiting to be indexed
local notReadyUntil = {}  -- key -> time; QuestieDB's types weren't sorted yet
local builder        -- coroutine doing the indexing

local iconByKey = {}
for _, list in pairs(ns.TOWNSFOLK_TYPES) do
    for _, t in ipairs(list) do iconByKey[t.key] = t end
end

local function Add(index, entry)
    return function(uiMapID, x, y)
        local list = index[uiMapID]
        if not list then list = {} index[uiMapID] = list end
        list[#list + 1] = { x = x, y = y, id = entry.id, name = entry.name, sub = entry.sub }
    end
end

-- One person, one pin: the data lists some NPCs at several spawn points close together (a fisherman on an
-- islet south of Southshore had four, and four pins: the user, 2026-11-16). Spawns of the same NPC within
-- SAME of each other on a map (a share of the map's width) become one pin at their middle. Far apart they
-- stay apart: one id can be many people (every Spirit Healer). Objects are never merged (mailboxes).
local SAME = 0.04
local function AddNpc(index, entry)
    return function(uiMapID, x, y)
        local list = index[uiMapID]
        if not list then list = {} index[uiMapID] = list end
        for _, e in ipairs(list) do
            if e.id == entry.id and math.abs(e.x - x) < SAME and math.abs(e.y - y) < SAME then
                e.n = (e.n or 1) + 1
                e.x, e.y = e.x + (x - e.x) / e.n, e.y + (y - e.y) / e.n
                return
            end
        end
        list[#list + 1] = { x = x, y = y, id = entry.id, name = entry.name, sub = entry.sub }
    end
end

local function BuildKey(key)
    local L = ns.QuestSource and ns.QuestSource()
    local ids = L and ns.TownsfolkIds(key)
    if not ids then return nil end  -- not ready: try later
    local isObject = iconByKey[key] and iconByKey[key].object

    local index, n = {}, 0
    for _, id in ipairs(ids) do
        if isObject then
            ns.EachSpawnOnMap(L.Object.spawns(id), Add(index, { id = id, name = L.Object.name(id) }))
        else
            local entry = { id = id, name = L.Npc.name(id), sub = L.Npc.subName(id) }
            local spawns = L.Npc.spawns(id)
            if spawns and next(spawns) then
                ns.EachSpawnOnMap(spawns, AddNpc(index, entry))
            else
                -- NPCs that only walk a path: its first point
                for areaID, paths in pairs(L.Npc.waypoints(id) or {}) do
                    local first = paths[1] and paths[1][1]
                    if first then ns.EachSpawnOnMap({ [areaID] = { first } }, Add(index, entry)) end
                end
            end
        end
        n = n + 1
        if n % 40 == 0 then coroutine.yield() end  -- spread the work over frames
    end
    return index
end

local driver = CreateFrame("Frame")

local current  -- key being indexed, for error messages

local function RunBuilder()
    if builder and coroutine.status(builder) ~= "dead" then return end
    -- no pcall in here: Lua 5.1 can't yield across one. Errors surface from
    -- coroutine.resume below instead.
    builder = coroutine.create(function()
        while true do
            local key = next(building)
            if key == nil then return end
            building[key] = nil
            current = key
            local index = BuildKey(key)
            if index then
                cache[key] = index
            else
                -- not sorted yet: don't ask again for a few seconds, or
                -- draw -> request -> draw would loop every frame
                notReadyUntil[key] = GetTime() + 5
            end
        end
    end)
    driver:SetScript("OnUpdate", function()
        local ok, err = coroutine.resume(builder)
        if not ok then ns.Log("Townsfolk index error (" .. tostring(current) .. "):", err) end
        if coroutine.status(builder) == "dead" then
            driver:SetScript("OnUpdate", nil)
            -- an error stops this run; carry on with whatever is still queued
            if next(building) then RunBuilder() end
            if ns.RedrawTownsfolk then ns.RedrawTownsfolk() end
        end
    end)
end

local function Request(key)
    if cache[key] or building[key] then return end
    if notReadyUntil[key] and GetTime() < notReadyUntil[key] then return end
    building[key] = true
    RunBuilder()
end

-- a type's NPCs on every map ({ [uiMapID] = { {x, y, id, name, sub}... } }, Search.lua); nil while it's built
function ns.TownsfolkIndex(key)
    if not cache[key] then Request(key) end
    return cache[key]
end

-- level-up changes which food/drink/ammo vendors are relevant; QuestData.lua
-- re-sorts its lists when next asked, so re-index a few seconds later
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:SetScript("OnEvent", function()
    C_Timer.After(5, function()
        for key in pairs(LEVEL_DEPENDENT) do cache[key] = nil end
        if ns.RedrawTownsfolk then ns.RedrawTownsfolk() end
    end)
end)

-- How many kinds of service NPC (inn, flight, repair, stable, mail, bank,
-- auction) have one within `yards` of a point on a map: kinds, not NPCs, so a
-- lone camp of three repair vendors isn't a town. Also returns what it found
-- ("Innkeeper Belm 40 yd, ..."), for the Town view page and /bfi town. For
-- "in town"; indexes these types in the background even when the Townsfolk
-- layer is off.
local TOWN_KEYS = { "Innkeeper", "Flight Master", "Repair", "Stable Master", "Mailbox", "Banker", "Auctioneer" }
function ns.TownServicesNear(mapID, px, py, yards)
    local w, h
    if ns.MapYards then w, h = ns.MapYards(mapID) end
    if not w then return 0, "", false end
    local kinds, found, r2 = 0, {}, yards * yards
    local ready = true  -- (every kind indexed: "none near" can be trusted)
    for _, key in ipairs(TOWN_KEYS) do
        local index = cache[key]
        if index then
            local best, bestP
            for _, p in ipairs(index[mapID] or {}) do
                local dx, dy = (p.x - px) * w, (p.y - py) * h
                local d2 = dx * dx + dy * dy
                if d2 <= r2 and (not best or d2 < best) then best, bestP = d2, p end
            end
            if best then
                kinds = kinds + 1
                found[#found + 1] = string.format("%s %s %d yd", key, bestP.name or "?", math.sqrt(best))
            end
        else
            ready = false
            Request(key)
        end
    end
    return kinds, table.concat(found, ", "), ready
end

-- Which townsfolk show: the settings with `types` and `myProfessionsOnly`. In
-- town or city view with its own list on (townView/cityView.ownTypes), that
-- list; it starts as a copy of the map's the first time.
function ns.TownsfolkSettings()
    -- (a capital's own list there, and on its map from anywhere too, the user 2026-11-09)
    local map = BattlefieldMapFrame
    local onCity = map and map.GetMapID and ns.CITY_MAPS and ns.CITY_MAPS[map:GetMapID()]
    if ns.db.cityView.ownTypes and (onCity or (ns.InCityView and ns.InCityView())) then return ns.TownTownsfolk("cityView") end
    if ns.db.townView.ownTypes and ns.InTownView and ns.InTownView() then return ns.TownTownsfolk() end
    return Cfg()
end

-- town (or city) view's own list (for the Town view / City view pages too)
function ns.TownTownsfolk(view)
    local tv = ns.db[view or "townView"]
    if not tv.typesCopied then
        for k, v in pairs(Cfg().types) do tv.types[k] = v end
        tv.myProfessionsOnly = Cfg().myProfessionsOnly
        tv.typesCopied = true
    end
    return tv
end

-- which keys are switched on, with the icon each uses
local function EnabledKeys()
    local c = ns.TownsfolkSettings()
    local out = {}
    for _, list in pairs(ns.TOWNSFOLK_TYPES) do
        for _, t in ipairs(list) do
            if c.types[t.key] then out[#out + 1] = { key = t.key, icon = t.icon, label = t.label } end
        end
    end
    if c.types.professions then
        local mine = c.myProfessionsOnly and ns.MyProfessionIDs and ns.MyProfessionIDs() or nil
        for profKey in pairs(ns.PROFESSION_TRAINER_IDS or {}) do
            if not mine or mine[profKey] then
                out[#out + 1] = { key = profKey, icon = PROFESSION_ICON, label = "Profession trainer" }
            end
        end
        -- the learned ones, all professions in one (they know theirs by name)
        out[#out + 1] = { key = "professions", icon = PROFESSION_ICON, label = "Profession trainer",
                          learnedOnly = true, myProfessionsOnly = c.myProfessionsOnly }
    end
    return out
end

-- Learned townsfolk ---------------------------------------------------------

-- Townsfolk learned as you play, kept account-wide next to the learned quest
-- givers (WaymarkQuestDB.townsfolk, Learn.lua): talking to a vendor,
-- trainer, flight master, banker... records who it is and, from where you
-- stand, about where. Vendors get their types from what they sell.
--
-- townsfolk = { [key] = { name, faction = "Alliance"|"Horde"|nil (neutral),
--               class = classFile (class trainers), prof = skill line name
--               (profession trainers), types = { [type key] = true },
--               spots = { [uiMapID] = { x, y, n } } } }
-- key: "c<npcID>"; a mailbox has no ID of its own: "m<n>", one per spot
local MAX_N = 12           -- visits averaged into a spot (as Learn.lua's)
local MAILBOX_YARDS = 15   -- a mailbox this close to a known one is that one

local function LDB()
    WaymarkQuestDB = WaymarkQuestDB or {}
    local db = WaymarkQuestDB
    db.townsfolk = db.townsfolk or {}
    return db.townsfolk
end

local learnedChanged = false

-- where you stand, averaged into the spots already known
local function AddSpots(e)
    for mapID, p in pairs(ns.PlayerSpots and ns.PlayerSpots() or {}) do
        local s = e.spots[mapID]
        if not s then
            e.spots[mapID] = { p[1], p[2], 1 }
        else
            local n = math.min(s[3], MAX_N)
            s[1] = (s[1] * n + p[1]) / (n + 1)
            s[2] = (s[2] * n + p[2]) / (n + 1)
            s[3] = s[3] + 1
        end
    end
end

-- the NPC you're talking to, by ID (nil: an object, an item, yourself)
local function NpcID()
    local ok, kind, id = pcall(function()
        local guid = UnitGUID("npc")
        if not guid then return end
        local k, _, _, _, _, i = strsplit("-", guid)
        return k, i
    end)
    if ok and (kind == "Creature" or kind == "Vehicle") then return tonumber(id) end
end

-- What an NPC does comes only from the window that opens: never from its
-- tooltip. Reading the NPC's tooltip (a hidden tooltip of ours, or the game's
-- tooltip data) as its window opened set off the game's tooltip health bar
-- on Forever, where a unit's health is a "secret value": a Lua error,
-- "tainted by BattlefieldInfo". The NPC's title isn't needed for anything else.

-- an innkeeper: its chat offers to make the inn your home (the binder option)
local BINDER_ICON = 132052  -- Interface\GossipFrame\BinderGossipIcon
local function GossipTypes()
    local types = {}
    if C_GossipInfo and C_GossipInfo.GetOptions then
        local ok, options = pcall(C_GossipInfo.GetOptions)
        for _, o in ipairs(ok and options or {}) do
            if o.icon == BINDER_ICON or o.type == "binder" then types.Innkeeper = true end
        end
    end
    return types
end

-- a trainer that isn't a profession trainer: a weapon master (weapon skills),
-- a portal trainer (portals), else a class trainer. (English names; elsewhere
-- they count as class trainers, shown only to the class that learned them.)
local WEAPON_WORDS = { "sword", "axe", "mace", "dagger", "stave", "staves", "polearm", "bow", "gun", "thrown", "fist" }
local function TrainerKind()
    local weapons, portals = false, false
    for i = 1, (GetNumTrainerServices and GetNumTrainerServices() or 0) do
        local ok, name = pcall(GetTrainerServiceInfo, i)
        local n = ok and type(name) == "string" and name:lower() or ""
        if n:find("^portal") then portals = true end
        for _, w in ipairs(WEAPON_WORDS) do
            if n:find(w, 1, true) and not n:find(":", 1, true) then weapons = true end
        end
    end
    if portals then return "Portal Trainer" end
    if weapons then return "Weapon Master" end
    return "Class Trainer"
end

local GetInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local GetSpell = (C_Item and C_Item.GetItemSpell) or GetItemSpell
local FOOD = GetSpellInfo and GetSpellInfo(433) or "Food"
local DRINK = GetSpellInfo and GetSpellInfo(430) or "Drink"

local function MerchantItemName(i)
    if C_MerchantFrame and C_MerchantFrame.GetItemInfo then
        local info = C_MerchantFrame.GetItemInfo(i)
        return info and info.name
    end
    return GetMerchantItemInfo and (GetMerchantItemInfo(i))
end

-- a vendor's types, from what it sells (and whether it repairs)
local function MerchantTypes()
    local types = {}
    if CanMerchantRepair and CanMerchantRepair() then types.Repair = true end
    for i = 1, (GetMerchantNumItems and GetMerchantNumItems() or 0) do
        local link = GetMerchantItemLink and GetMerchantItemLink(i)
        local id = link and tonumber(link:match("item:(%d+)"))
        if id and GetInstant then
            local _, _, _, _, _, classID = GetInstant(id)
            local name = MerchantItemName(i) or ""
            local spell = GetSpell and GetSpell(id)
            if classID == 6 then types.Ammo = true              -- arrows and bullets
            elseif classID == 1 then types.General = true      -- bags: a general supplier
            elseif classID == 5 then types.Reagents = true     -- spell reagents
            elseif classID == 7 then types["Trade Goods"] = true
            elseif classID == 0 then                           -- consumables
                if spell == FOOD or spell == DRINK then types.Food = true
                elseif name:find("Poison") then types.Poisons = true
                elseif name:find("Potion") then types.Potions = true
                end
            end
        end
    end
    return types
end

-- the profession a trainer teaches (its first service's skill line)
local function TrainerProfession()
    if not GetTrainerServiceSkillLine then return end
    for i = 1, (GetNumTrainerServices and GetNumTrainerServices() or 0) do
        local ok, line = pcall(GetTrainerServiceSkillLine, i)
        if ok and line and line ~= "" then return line end
    end
end

local function Record(types, opts)
    local c = Cfg()
    if not (c.record and ns.PlayerSpots) or IsInInstance() then return end
    local id = NpcID()
    if not id then return end
    local name = UnitName("npc")
    if name == "Spirit Healer" then types["Spirit Healer"] = true end
    if not next(types) then return end  -- nothing we show (a guard, a quest giver...)
    local key = "c" .. id
    local e = LDB()[key] or { types = {}, spots = {} }
    LDB()[key] = e
    e.name = name or e.name
    e.faction = UnitFactionGroup("npc")  -- (nil: neutral, for everyone)
    for t in pairs(types) do e.types[t] = true end
    if opts and opts.prof then e.prof = opts.prof end
    if types["Class Trainer"] then e.class = select(2, UnitClass("player")) end
    if not (opts and opts.noSpot) then AddSpots(e) end
    learnedChanged = true
end

-- a mailbox: no NPC, so by where you stand
local function RecordMailbox()
    if not (Cfg().record and ns.PlayerSpots) or IsInInstance() then return end
    local spots = ns.PlayerSpots()
    for _, e in pairs(LDB()) do
        if e.types.Mailbox then
            for mapID, p in pairs(spots) do
                local s = e.spots[mapID]
                local w, h = ns.MapYards(mapID)
                if s and w and ((s[1] - p[1]) * w) ^ 2 + ((s[2] - p[2]) * h) ^ 2 <= MAILBOX_YARDS ^ 2 then
                    AddSpots(e)
                    learnedChanged = true
                    return
                end
            end
        end
    end
    local n = 1
    while LDB()["m" .. n] do n = n + 1 end
    local e = { name = MAILBOX or "Mailbox", types = { Mailbox = true }, spots = {} }
    AddSpots(e)
    if next(e.spots) then
        LDB()["m" .. n] = e
        learnedChanged = true
    end
end

local learnEvents = CreateFrame("Frame")
local ON_EVENT = {
    GOSSIP_SHOW        = function() Record(GossipTypes()) end,  -- (innkeepers, spirit healers)
    MERCHANT_SHOW      = function() Record(MerchantTypes()) end,
    -- (items still loading on the first look: look again, without counting a visit)
    MERCHANT_UPDATE    = function() Record(MerchantTypes(), { noSpot = true }) end,
    TAXIMAP_OPENED     = function() Record({ ["Flight Master"] = true }) end,
    BANKFRAME_OPENED   = function() Record({ Banker = true }) end,
    AUCTION_HOUSE_SHOW = function() Record({ Auctioneer = true }) end,
    PET_STABLE_SHOW    = function() Record({ ["Stable Master"] = true }) end,
    BATTLEFIELDS_SHOW  = function() Record({ Battlemaster = true }) end,
    MAIL_SHOW          = RecordMailbox,
    TRAINER_SHOW       = function()
        if IsTradeskillTrainer and IsTradeskillTrainer() then
            Record({ professions = true }, { prof = TrainerProfession() })
        else
            Record({ [TrainerKind()] = true })
        end
    end,
}
for e in pairs(ON_EVENT) do pcall(learnEvents.RegisterEvent, learnEvents, e) end
learnEvents:SetScript("OnEvent", function(_, event)
    if not ns.db then return end
    if ns.Safe then ns.Safe("Townsfolk learn " .. event, ON_EVENT[event]) else pcall(ON_EVENT[event]) end
end)

-- the player's professions by name (for "only my professions")
local function MyProfessionNames()
    local out = {}
    for i = 1, (GetNumSkillLines and GetNumSkillLines() or 0) do
        local name, header = GetSkillLineInfo(i)
        if name and not header then out[name] = true end
    end
    return out
end

-- learned townsfolk of type t on this map, not already in QuestieDB's (`have`: NPC IDs)
local function LearnedPoints(t, mapID, have, out)
    local faction, class = UnitFactionGroup("player"), select(2, UnitClass("player"))
    local mine = t.myProfessionsOnly and MyProfessionNames()
    local old = LEARNED_AS[t.key]
    for key, e in pairs(LDB()) do
        local s = e.spots[mapID]
        local id = tonumber(key:match("^c(%d+)$"))
        if s and (e.types[t.key] or (old and e.types[old])) and not (id and have[id])
           and (not e.faction or e.faction == faction)
           and (not e.class or t.key ~= "Class Trainer" or e.class == class)
           and (not mine or (e.prof and mine[e.prof])) then
            out[#out + 1] = { x = s[1], y = s[2], id = id, name = e.name, sub = e.sub, learned = true }
        end
    end
end

-- for the options page: how many we know
function ns.LearnedTownsfolkStats()
    local n, here = 0, 0
    local mapID = BattlefieldMapFrame and BattlefieldMapFrame:GetMapID()
    for _, e in pairs(LDB()) do
        n = n + 1
        if mapID and e.spots[mapID] then here = here + 1 end
    end
    return n, here
end

function ns.ForgetLearnedTownsfolk()
    LDB()
    WaymarkQuestDB.townsfolk = {}
    if ns.RedrawTownsfolk then ns.RedrawTownsfolk() end
end

-- Merging -------------------------------------------------------------------

-- Same-type townsfolk within `yards` of each other share one pin: grouped
-- around the first of each group, the pin at their middle
local function Merge(points, mapID, yards)
    local w, h = ns.MapYards(mapID)
    if not (yards and yards > 0 and w) then
        local out = {}
        for i, p in ipairs(points) do out[i] = { x = p.x, y = p.y, name = p.name, members = { p } } end
        return out
    end
    local groups, r2 = {}, yards * yards
    for _, p in ipairs(points) do
        local into
        for _, g in ipairs(groups) do
            local dx, dy = (g.ax - p.x) * w, (g.ay - p.y) * h
            if dx * dx + dy * dy <= r2 then into = g break end
        end
        if into then
            into.members[#into.members + 1] = p
        else
            groups[#groups + 1] = { ax = p.x, ay = p.y, name = p.name, members = { p } }
        end
    end
    for _, g in ipairs(groups) do
        local sx, sy = 0, 0
        for _, p in ipairs(g.members) do sx, sy = sx + p.x, sy + p.y end
        g.x, g.y = sx / #g.members, sy / #g.members
    end
    return groups
end

-- Pin -----------------------------------------------------------------------

BFITownsfolkPinMixin = CreateFromMixins(MapCanvasPinMixin)
BFITownsfolkPinMixin.CheckMouseButtonPassthrough = ns.SafePassthrough  -- see Pin.lua

function BFITownsfolkPinMixin:OnLoad()
    if self.UseFrameLevelType then
        pcall(self.UseFrameLevelType, self, "PIN_FRAME_LEVEL_BFI_TOWNSFOLK")
    end
end

function BFITownsfolkPinMixin:ApplyCurrentScale()
    local map = self:GetMap()
    local canvasScale = map and map.GetCanvasScale and map:GetCanvasScale() or 1
    if not canvasScale or canvasScale <= 0 then canvasScale = 1 end
    self:SetScale(ns.PinScale("townsfolk", Cfg().scale) / canvasScale)  -- (PinScale: town view, small map)
    ns.ReanchorPin(self, map)
end

function BFITownsfolkPinMixin:ApplyCurrentAlpha()
    self:SetAlpha(ns.PinAlpha("townsfolk"))
end

function BFITownsfolkPinMixin:OnAcquired(p, icon, label)
    self.info, self.label, self.iconFile = p, label, icon
    self.Icon:SetTexture(icon)
    -- (the inked headstone needs a little more room than an icon)
    local size = icon == HEADSTONE and 16 or 14
    self:SetSize(size, size)
    self:ApplyCurrentScale()
    self:ApplyCurrentAlpha()
    self:SetPosition(p.x, p.y)
end

local StockRows

-- The glass (One log on, OneLog.lua's ns.GlassTip): one row a person, the map's own icon before the name, the
-- role faint at the right, no head (mockups/tooltips/other-tips-1.jpg, row 1, C). The user, 5 Dec: "townsfolk get
-- icons. Make sure its centered on the line". "Also: ...", "Learned by Waymark" and the click only with Shift: "We
-- really really dont want our tooltips larger than they have to be." True when it drew.
local glassFailed
local function TownGlass(pin)
    local members, shift = pin.info.members, IsShiftKeyDown()
    local rows, hidden = {}, false
    for i, p in ipairs(members) do
        -- (the pin's own icon for the one it shows and for a group of one type; a mixed group's others their own)
        local icon = pin.iconFile
        if i > 1 and pin.info.mixed and p.kind and p.kind.t then
            icon = (p.kind.t.key == "Spirit Healer" and Cfg().graveMark ~= "game") and HEADSTONE or p.kind.t.icon
        end
        local name = p.name or (#members == 1 and pin.label) or "?"
        local what = p.sub or (p.kind and p.kind.t and p.kind.t.label) or pin.label or ""
        -- (a Spirit Healer's name is what it is: said once)
        if what:lower() == name:lower() then what = nil end
        rows[#rows + 1] = { text = name, c = "soft", at = "left", icon = icon and { file = icon } or nil, right = what, rightC = "faint" }
    end
    local more = {}
    if pin.info.also then more[#more + 1] = { text = "Also: " .. pin.info.also, c = "faint", at = "left", wrap = true } end
    local learned = 0
    for _, p in ipairs(members) do if p.learned then learned = learned + 1 end end
    if learned > 0 then
        more[#more + 1] = { text = learned == #members and "Learned by Waymark" or string.format("%d learned by Waymark", learned), c = "faint", at = "left" }
    end
    -- (only where the menu has something in it: most townsfolk have none without TomTom)
    if (TomTom and TomTom.AddWaypoint) or #(StockRows(pin) or {}) > 0 then
        for i, h in ipairs(ns.HintLines and ns.HintLines({ { "Right-click", "its menu" } }) or {}) do
            more[#more + 1] = { text = h, c = "faint", at = "left", gap = i == 1 and 4 or nil }
        end
    end
    if #more > 0 then
        if shift then for _, r in ipairs(more) do rows[#rows + 1] = r end else hidden = true end
    end
    local map = pin.GetMap and pin:GetMap()
    return ns.GlassTip(pin, { kind = "town", rows = rows, shift = hidden and not shift, map = map and map.GetMapID and map:GetMapID(),
                              scale = ns.GlassTipScale and ns.GlassTipScale(pin) or 1, cost = "Hover: town tip" })
end

function BFITownsfolkPinMixin:OnEnter()
    local members = self.info.members
    ns.ShiftRefresh(self, function(p) p:OnEnter() end)   -- (Shift shows where a learned one came from)
    if ns.OneLog and ns.OneLog() and ns.GlassTip then
        local ok, done = pcall(TownGlass, self)
        if ok and done then
            if GameTooltip:IsShown() and GameTooltip:GetOwner() == self then GameTooltip:Hide() end
            return
        end
        if not ok and not glassFailed then
            glassFailed = true
            ns.Log("The townsfolk glass tooltip failed, using the game's:", tostring(done))
        end
    end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if #members == 1 then
        local p = members[1]
        GameTooltip:AddLine(p.name or self.label)
        -- (a Spirit Healer's name is what it is: said once)
        local what = p.sub or self.label
        if what:lower() ~= (p.name or self.label):lower() then GameTooltip:AddLine(what, 1, 1, 1) end
    elseif self.info.mixed then
        -- different types: each by name, with what they are
        GameTooltip:AddLine(string.format("Townsfolk (%d)", #members))
        for _, p in ipairs(members) do
            GameTooltip:AddDoubleLine(p.name or "?", p.sub or p.kind.t.label, 1, 1, 1, 0.7, 0.7, 0.7)
        end
    else
        -- merged: the type, then everyone here
        GameTooltip:AddLine(string.format("%s (%d)", self.label, #members))
        for _, p in ipairs(members) do
            GameTooltip:AddDoubleLine(p.name or "?", p.sub or "", 1, 1, 1, 0.7, 0.7, 0.7)
        end
    end
    if self.info.also then
        GameTooltip:AddLine("Also: " .. self.info.also, 0.8, 0.8, 0.6, true)  -- (one pin per NPC)
    end
    local learned = 0
    for _, p in ipairs(members) do if p.learned then learned = learned + 1 end end
    -- (where it came from: only with Shift held, as on the learned quest givers, 2026-11-22)
    if learned > 0 and IsShiftKeyDown() then
        GameTooltip:AddLine(learned == #members and "Learned by Waymark"
            or string.format("%d learned by Waymark", learned), 0.6, 0.6, 0.6)
    end
    -- (only where the menu has something in it: most townsfolk have none without TomTom)
    if (TomTom and TomTom.AddWaypoint) or #(StockRows(self) or {}) > 0 then ns.PinHints() end
    GameTooltip:Show()
end

-- the types that sell or teach: on Forever their right-click always opens the window, a sentence in it
-- when no list is known (a dead right-click looks broken)
local SELLS = { Food = true, Ammo = true, Reagents = true, Poisons = true, General = true, ["Trade Goods"] = true,
    Potions = true, Repair = true, Innkeeper = true }
local TEACHES = { ["Weapon Master"] = true, professions = true, ["Class Trainer"] = true, ["Portal Trainer"] = true }

-- the menu's "what they sell" / "what they teach" (VendorList.lua): one row per person here with a list
function StockRows(pin)
    if not ns.StockKinds then return nil end
    local out, members = {}, pin.info.members
    local map = pin.GetMap and pin:GetMap()
    local info = map and map:GetMapID() and C_Map.GetMapInfo(map:GetMapID())
    for _, p in ipairs(members) do
        local object = p.kind and p.kind.t and p.kind.t.object
        local kinds = object and {} or ns.StockKinds(p.id)
        local key = p.kind and p.kind.t and p.kind.t.key
        if type(key) == "number" then key = "professions" end
        if ns.FOREVER and not object and p.id and #kinds == 0 then
            if SELLS[key] then kinds = { "sell" } elseif TEACHES[key] then kinds = { "teach" } end
        end
        for _, kind in ipairs(kinds) do
            local text = #members == 1 and ("what they " .. kind)
                or ("what %s %ss"):format(p.name and (p.name:find("^Innkeeper ") and p.name or p.name:match("^(%S+)")) or "?",
                    kind)  -- (the first name: "Brog"; innkeepers both: "Innkeeper Farley", not "Innkeeper")
            out[#out + 1] = { text, function() ns.OpenStock(p.id, p.name, p.sub, info and info.name, kind,
                key == "Class Trainer" or key == "Portal Trainer") end }
        end
    end
    return out
end

function BFITownsfolkPinMixin:OnMouseUp(button)
    if button == "RightButton" then ns.PinMenu(self, StockRows(self), self.info.members[1] and self.info.members[1].name or self.label) return end  -- (its menu: Controls.lua)
    if ns.PinAltClick then ns.PinAltClick(self, button) end  -- line target (Line.lua)
end

function BFITownsfolkPinMixin:OnLeave()
    GameTooltip:Hide()
    if ns.GlassTipHide then ns.GlassTipHide(self) end
end
-- the map wires a pin's mouse-over to these (see Pin.xml)
BFITownsfolkPinMixin.OnMouseEnter = BFITownsfolkPinMixin.OnEnter
BFITownsfolkPinMixin.OnMouseLeave = BFITownsfolkPinMixin.OnLeave

-- Provider ------------------------------------------------------------------

BFITownsfolkProviderMixin = CreateFromMixins(MapCanvasDataProviderMixin)

function BFITownsfolkProviderMixin:RemoveAllData()
    local map = self:GetMap()
    pcall(map.RemoveAllPinsByTemplate, map, TEMPLATE)
end

function BFITownsfolkProviderMixin:RefreshAllData()
    self:Draw()
end

function BFITownsfolkProviderMixin:OnMapChanged()
    self:Draw()
end

function BFITownsfolkProviderMixin:Draw()
    self:RemoveAllData()
    local map = self:GetMap()
    local mapID = map:GetMapID()
    local c = Cfg()
    local useLearned = c.useLearned
    local hasDB = ns.QuestSource and ns.QuestSource() ~= nil
    if not (mapID and ns.IsShown("townsfolk") and (hasDB or useLearned)) then return end

    local keys = EnabledKeys()
    -- QuestieDB's profession trainers here, all professions (learned ones are
    -- drawn as one type, so they're checked against all of these)
    local profIDs = {}
    for _, t in ipairs(keys) do
        if type(t.key) == "number" and cache[t.key] then
            for _, p in ipairs(cache[t.key][mapID] or {}) do profIDs[p.id] = true end
        end
    end

    -- each ticked type's townsfolk here, QuestieDB's and learned
    local perType = {}
    for _, t in ipairs(keys) do
        local points, have = {}, {}
        if hasDB and not t.learnedOnly then
            local index = cache[t.key]
            if index then
                for _, p in ipairs(index[mapID] or {}) do
                    points[#points + 1] = p
                    if p.id then have[p.id] = true end
                end
            else
                Request(t.key)  -- drawn once indexed (the builder calls RedrawTownsfolk)
            end
        end
        if useLearned and type(t.key) ~= "number" then
            LearnedPoints(t, mapID, t.learnedOnly and profIDs or have, points)
        end
        local object = iconByKey[t.key] and iconByKey[t.key].object  -- (mailboxes: not NPC IDs)
        perType[#perType + 1] = { t = t, points = points, object = object }
    end

    -- a type's rank at a spot: PIN_ORDER, a crowded type after all the rest
    local yw, yh
    if ns.MapYards then yw, yh = ns.MapYards(mapID) end
    local function Rank(e, x, y)
        local r = PinRank(e.t.key)
        if not yw or e.object then return r end
        local n, r2 = 0, CROWD_YARDS * CROWD_YARDS
        for _, q in ipairs(e.points) do
            local dx, dy = (q.x - x) * yw, (q.y - y) * yh
            if dx * dx + dy * dy <= r2 then
                n = n + 1
                if n >= CROWD then return r + #PIN_ORDER + 1 end
            end
        end
        return r
    end

    -- one pin per NPC: the first of its ticked types by Rank; the others
    -- go in its tooltip
    local best, labels, kinds = {}, {}, {}   -- (kinds[id]: every ticked type the NPC is)
    for _, e in ipairs(perType) do
        if not e.object then
            for _, p in ipairs(e.points) do
                if p.id then
                    local k = kinds[p.id] or {}
                    kinds[p.id] = k
                    k[#k + 1] = e
                    local cur = best[p.id]
                    if not cur or Rank(e, p.x, p.y) < Rank(cur, p.x, p.y) then best[p.id] = e end
                    local l = labels[p.id] or {}
                    labels[p.id] = l
                    if not l[e.t.label] then
                        l[e.t.label] = true
                        l[#l + 1] = e.t.label
                    end
                end
            end
        end
    end

    -- mergeKinds: every NPC goes in one pool (perType is in PIN_ORDER, so a
    -- group's first member, its pin, is its most important type)
    local mixed = c.mergeKinds and (c.mergeYards or 0) > 0
    local pool = mixed and {} or nil
    local function Pin(g, e)
        -- what these also are (an innkeeper: food & drink too)
        local also, seen = {}, {}
        for _, p in ipairs(g.members) do seen[p.kind and p.kind.t.label or e.t.label] = true end
        for _, p in ipairs(g.members) do
            for _, l in ipairs(p.id and not e.object and labels[p.id] or {}) do
                if not seen[l] then
                    seen[l] = true
                    also[#also + 1] = l
                end
            end
        end
        g.also = #also > 0 and table.concat(also, ", ") or nil
        pcall(map.AcquirePin, map, TEMPLATE, g, e.t.key == "Spirit Healer" and c.graveMark ~= "game" and HEADSTONE or e.t.icon, e.t.label)
    end
    table.sort(perType, function(a, b) return PinRank(a.t.key) < PinRank(b.t.key) end)
    for _, e in ipairs(perType) do
        local keep = {}
        for _, p in ipairs(e.points) do
            if e.object or not p.id or best[p.id] == e then
                if pool and not e.object then
                    pool[#pool + 1] = setmetatable({ kind = e }, { __index = p })
                else
                    keep[#keep + 1] = p
                end
            end
        end
        for _, g in ipairs(Merge(keep, mapID, c.mergeYards)) do Pin(g, e) end
    end
    -- each group's face: of every type its members are, the best by Rank that no pin within CROWD_YARDS
    -- shows yet (more types on the map, not two of one: the user, 2026-11-08), else its best; the most
    -- important groups choose first. The member who is it goes first in the tooltip
    local groups = pool and Merge(pool, mapID, c.mergeYards) or {}
    for _, g in ipairs(groups) do
        local seen, cands = {}, {}
        for _, p in ipairs(g.members) do
            if p.kind ~= g.members[1].kind then g.mixed = true end
            for _, e in ipairs(p.id and kinds[p.id] or { p.kind }) do
                if not seen[e] then
                    seen[e] = true
                    cands[#cands + 1] = { e = e, r = Rank(e, g.x, g.y) }
                end
            end
        end
        table.sort(cands, function(a, b) return a.r < b.r end)
        g.cands = cands
    end
    -- (those with the fewest types choose first: a lone weaponsmith can only be an anvil, so the forge's
    -- group of repair and trade goods takes the thread, not a second anvil, the user 2026-11-08; then
    -- the most important)
    table.sort(groups, function(a, b)
        if #a.cands ~= #b.cands then return #a.cands < #b.cands end
        return a.cands[1].r < b.cands[1].r
    end)
    local shown = {}   -- { x, y, e } of the pins placed
    local r2 = CROWD_YARDS * CROWD_YARDS
    for _, g in ipairs(groups) do
        local e = g.cands[1].e
        if yw then
            for _, cand in ipairs(g.cands) do
                local near = false
                for _, s in ipairs(shown) do
                    local dx, dy = (s.x - g.x) * yw, (s.y - g.y) * yh
                    if s.e == cand.e and dx * dx + dy * dy <= r2 then near = true break end
                end
                if not near then e = cand.e break end
            end
        end
        shown[#shown + 1] = { x = g.x, y = g.y, e = e }
        for i, p in ipairs(g.members) do
            local isIt = p.kind == e
            if not isIt and p.id then
                for _, k in ipairs(kinds[p.id] or {}) do if k == e then isIt = true break end end
            end
            if isIt then
                if i > 1 then table.insert(g.members, 1, table.remove(g.members, i)) end
                break
            end
        end
        g.face = e
    end
    -- A merged pin's member of a type no pin near shows gets a pin of its own: four pins at a spot are
    -- fine if they're four types, it's the same type twice that's clutter (the user 2026-11-08: the
    -- forge's repair vendors swallowed the trade goods supplier)
    local function Shown(e, x, y)
        for _, s in ipairs(shown) do
            local dx, dy = (s.x - x) * (yw or 1), (s.y - y) * (yh or 1)
            if s.e == e and dx * dx + dy * dy <= r2 then return true end
        end
    end
    local solo = {}
    for _, g in ipairs(groups) do
        for i = #g.members, 2, -1 do
            local p = g.members[i]
            local k = p.kind
            if yw and k ~= g.face and not Shown(k, p.x, p.y) then
                table.remove(g.members, i)
                local s = { x = p.x, y = p.y, members = { p }, face = k }
                solo[#solo + 1] = s
                shown[#shown + 1] = { x = p.x, y = p.y, e = k }
            end
        end
    end
    for _, s in ipairs(solo) do groups[#groups + 1] = s end
    for _, g in ipairs(groups) do
        if #g.members > 1 then
            local sx, sy = 0, 0
            for _, p in ipairs(g.members) do sx, sy = sx + p.x, sy + p.y end
            g.x, g.y = sx / #g.members, sy / #g.members
        end
        g.mixed = nil
        for _, p in ipairs(g.members) do if p.kind ~= g.face then g.mixed = true break end end
        if #g.members < 2 then g.mixed = nil end
        Pin(g, g.face)
    end
end

function ns.SetupTownsfolk(map)
    local provider = CreateFromMixins(BFITownsfolkProviderMixin)
    local ok, err = pcall(map.AddDataProvider, map, provider)
    if not ok then
        ns.Log("Townsfolk layer failed:", err)
        return
    end
    function ns.RedrawTownsfolk()
        if map:IsShown() then pcall(provider.Draw, provider) end
    end

    -- QuestData.lua sorts the types in the background; until then nothing
    -- indexes, so retry now and then while the layer is on and the map is open
    -- (and what you learn shows up while the map is open)
    local elapsed = 0
    local ticker = ns.TimedFrame("Townsfolk tick")
    ticker:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 5 or not map:IsVisible() then return end
        elapsed = 0
        if learnedChanged and Cfg().useLearned and ns.IsShown("townsfolk") then
            learnedChanged = false
            ns.RedrawTownsfolk()
            return
        end
        if ns.QuestSource and ns.QuestSource() and ns.IsShown("townsfolk") then
            for _, t in ipairs(EnabledKeys()) do
                if not t.learnedOnly and not cache[t.key] then
                    ns.RedrawTownsfolk()
                    return
                end
            end
        end
    end)
end

-- the townsfolk types are sorted (again): index what's on the map
function ns.TownsfolkIndexReady()
    wipe(cache)
    wipe(notReadyUntil)
    if ns.RedrawTownsfolk then ns.RedrawTownsfolk() end
end

local _, ns = ...

-- Our own quest data (Data\WorldQuests.lua, from tools\world_quests.py) dressed as
-- the part of LibQuestieDB's API that QuestData.lua reads, so every quest feature
-- (givers, turn-ins, objective spots, the tracker, the quest window) runs on it
-- unchanged. QuestData picks this or QuestieDB by questie.source.
--
--   ns.OwnQuestDB()    the stand-in, or nil (no data)
--
-- Spawns are kept as world yards and put on the zone map with this client's own
-- zone box (Era's Mulgore map is cut differently from Forever's), keyed by the
-- zone's area ID as QuestieDB keys them, 0-100.

local D = ns.WorldQuestData
-- Forever's new quests (Data\ForeverQuests.lua, by hand) join the generated rows, never over one
if D and ns.FOREVER and ns.ForeverQuestData then
    for _, kind in ipairs({ "quests", "npcs", "objects", "items", "bossloot" }) do   -- (objects: a quest's end, 6 Dec)
        for id, row in pairs(ns.ForeverQuestData[kind] or {}) do
            if not D[kind][id] then D[kind][id] = row end
        end
    end
    -- (a classic quest Forever gives otherwise: those fields of its row replaced)
    for id, fields in pairs(ns.ForeverQuestData.fix or {}) do
        local row = D.quests[id]
        if row then for i, v in pairs(fields) do row[i] = v end end
    end
    -- (AllTheThings' quest givers, Data\ForeverGivers.lua, after the fixes: a quest with no starter of ours gets
    -- ATT's givers, and its races and classes where ours names none; an NPC with no row gets one, with no spots
    -- ATT's spots. Nothing of ours replaced. An added NPC of no known side is still guessed by its town:
    -- D.attNpcs, QuestData.lua's ns.NpcSide)
    local G = ns.ForeverQuestData.givers
    if G then
        D.attNpcs = {}
        for id, g in pairs(G.npcs or {}) do
            local n = D.npcs[id]
            if not n then
                D.npcs[id] = { g[1], nil, g[2], g[3] }
                if not g[2] then D.attNpcs[id] = true end
            elseif not n[4] or n[4] == "" then
                n[4] = g[3]
            end
        end
        -- (a thing a quest starts from: an object with its spots, an item by name; a row only where we have none)
        for id, g in pairs(G.objects or {}) do
            local r = D.objects[id]
            if not r then D.objects[id] = { g[1], g[2] }
            elseif not r[2] or r[2] == "" then r[2] = g[2] end
        end
        for id, g in pairs(G.items or {}) do
            if not D.items[id] then D.items[id] = { g[1] } end
        end
        for id, g in pairs(G.quests or {}) do
            local row = D.quests[id]
            local s = row and row[16]
            if row and not (type(s) == "table" and ((s[1] and s[1][1]) or (s[2] and s[2][1]) or (s[3] and s[3][1]))) then
                row[16] = { g[1], g[4], g[5] }
                if row[4] == nil then row[4] = g[2] end
                if row[5] == nil then row[5] = g[3] end
            end
        end
        -- (a craftsman's writ's customer, its turn-in, where ours names nobody)
        for id, npcs in pairs(G.ends or {}) do
            local row = D.quests[id]
            local e = row and row[17]
            if row and not (type(e) == "table" and ((e[1] and e[1][1]) or (e[2] and e[2][1]))) then row[17] = { npcs } end
        end
    end
    -- (AllTheThings' places for objectives our rows name but cannot place, Data\ForeverObjectives.lua: an NPC,
    -- object or item row where we have none, spots where ours has none, drops for an item that names nobody we can
    -- place, and an item found where it lies as a spot of the quest's own, field 25. Nothing of ours replaced)
    local P = ns.ForeverQuestData.objectivePlaces
    if P then
        for kind, pos in pairs({ npcs = 4, objects = 2 }) do
            for id, p in pairs(P[kind] or {}) do
                local r = D[kind][id]
                if not r then
                    r = { p[1] }
                    D[kind][id] = r
                end
                if not r[pos] or r[pos] == "" then r[pos] = p[2] end
            end
        end
        for id, p in pairs(P.items or {}) do
            local r = D.items[id]
            if not r then
                D.items[id] = { p[1], p[2] }
            else
                local drops = r[2] or {}
                r[2] = drops
                local have = {}
                for _, n in ipairs(drops) do have[n] = true end
                for _, n in ipairs(p[2]) do
                    if not have[n] then drops[#drops + 1] = n end
                end
            end
        end
        for id, list in pairs(P.spots or {}) do
            local r = D.quests[id]
            if r and not r[25] then r[25] = list end
        end
    end
    -- (turn-ins read from Forever's own quests, Data\ForeverTurnIns.lua: field 26, a reading, used only where the
    -- row's own field 17 names nobody; see finishedBy below and QuestData.lua's Mixed)
    for id, npcs in pairs(ns.ForeverQuestData.turnIns or {}) do
        local r = D.quests[id]
        if r then r[26] = npcs end
    end
    -- (breadcrumbs and the quest each leads to, Data\ForeverBreadcrumbs.lua: field 27, breadcrumbForQuestId)
    for id, target in pairs(ns.ForeverQuestData.breadcrumbFor or {}) do
        local r = D.quests[id]
        if r and not r[27] then r[27] = target end
    end
    -- (new drops on a classic boss, after the ones with chances: a row's chances stay in step)
    for instance, bosses in pairs(ns.ForeverQuestData.lootAdded or {}) do
        D.bossloot[instance] = D.bossloot[instance] or {}
        for boss, items in pairs(bosses) do
            local row
            for _, r in ipairs(D.bossloot[instance]) do
                if r[1] == boss then row = r end
            end
            if not row then
                row = { boss, {}, {} }  -- (a boss the Classic data had no drops for)
                table.insert(D.bossloot[instance], row)
            end
            for _, item in ipairs(items) do row[2][#row[2] + 1] = item end
        end
    end
end
local B64 = {}
do
    local s = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    for i = 1, #s do B64[s:byte(i)] = i - 1 end
end
local OFFSET = 20000

-- zone index (0-based, as in the spawn strings) -> { areaID, minX, minY, maxX, maxY, u0, v0, u1, v1 }
local zones, cities
-- the capitals: the tool files a spawn under the zone whose outline holds it, and the capitals other
-- than Stormwind have no outline, so Ironforge's innkeeper was Dun Morogh's. A spot on a capital's
-- map goes on the capital's.
local CITY = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
local function Zones()
    if zones then return zones end
    zones, cities = {}, {}
    for i, z in ipairs(D.zones) do
        local b = (not ns.FOREVER and z[5]) or z[4]
        zones[i - 1] = { z[2], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], z[3] }
        if CITY[z[1]] then cities[#cities + 1] = zones[i - 1] end
    end
    return zones
end

-- world yards -> 0-1 on zone z's map
local function OnZone(z, X, Y)
    return z[6] + (z[5] - Y) / (z[5] - z[3]) * (z[8] - z[6]), z[7] + (z[4] - X) / (z[4] - z[2]) * (z[9] - z[7])
end

local function Num3(s, i)
    local a, b, c = s:byte(i, i + 2)
    return B64[a] * 4096 + B64[b] * 64 + B64[c] - OFFSET
end

-- "zXXXYYY..." -> { [areaID] = { { x, y }, ... } } (cached per string)
local cache = {}
local function Spawns(s)
    if not s then return nil end
    local t = cache[s]
    if t then return t end
    t = {}
    local Z = Zones()
    for i = 1, #s - 6, 7 do
        local z = Z[B64[s:byte(i)]]
        if z then
            local X, Y = Num3(s, i + 1), Num3(s, i + 4)
            local x, y = OnZone(z, X, Y)
            for _, c in ipairs(cities) do
                if c ~= z and c[10] == z[10] then
                    local cx, cy = OnZone(c, X, Y)
                    if cx >= 0 and cx <= 1 and cy >= 0 and cy <= 1 then z, x, y = c, cx, cy break end
                end
            end
            if x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                local l = t[z[1]]
                if not l then l = {} t[z[1]] = l end
                l[#l + 1] = { x * 100, y * 100 }
            end
        end
    end
    cache[s] = t
    return t
end

-- a path ("z" + XXXYYY per point, all on zone z's map) -> areaID, { { x, y } } 0-100
local function Path(s)
    if not s then return nil end
    local z = Zones()[B64[s:byte(1)]]
    if not z then return nil end
    local out = {}
    for i = 2, #s - 5, 6 do
        local X, Y = Num3(s, i), Num3(s, i + 3)
        out[#out + 1] = { (z[6] + (z[5] - Y) / (z[5] - z[3]) * (z[8] - z[6])) * 100,
                          (z[7] + (z[4] - X) / (z[4] - z[2]) * (z[9] - z[7])) * 100 }
    end
    return z[1], out
end

local function Field(tbl, i)
    return function(id)
        local r = tbl[id]
        return r and r[i]
    end
end

-- Quest fields by LibQuestieDB's names (see Data\WorldQuests.lua's header)
local QUEST_FIELD = {
    name = 1, questLevel = 2, requiredLevel = 3, requiredRaces = 4, requiredClasses = 5, zoneOrSort = 6,
    specialFlags = 7, nextQuestInChain = 8, preQuestSingle = 9, preQuestGroup = 10, parentQuest = 11,
    exclusiveTo = 12, requiredSkill = 13, requiredMinRep = 14, requiredMaxRep = 15,
    questType = 22, sourceItemId = 23,   -- (questType: ours only, the game's quest type)
    breadcrumbForQuestId = 27,           -- (Forever's only, Data\ForeverBreadcrumbs.lua)
}

-- a quest text with the game's fill-ins: $N your name, $R race, $C class,
-- $Gmale:female; by your sex
local function Fill(t)
    if not t or not t:find("$", 1, true) then return t end
    local female = UnitSex and UnitSex("player") == 3
    t = t:gsub("%$[Gg]%s*([^:;]*):([^;]*);", function(m, f) return female and f or m end)
    return (t:gsub("%$([NnRrCc])", function(k)
        k = k:upper()
        if k == "N" then return UnitName("player") or "" end
        if k == "R" then return UnitRace("player") or "" end
        return UnitClass("player") or ""
    end))
end

local own
function ns.OwnQuestDB()
    if own ~= nil then return own or nil end
    if not (D and D.quests) then own = false return nil end
    local Q, N, O, I = D.quests, D.npcs, D.objects, D.items
    local ids
    local crumbsTo   -- (breadcrumbs by the quest they lead to, built on first ask)
    local zoneDB = { private = { areaIdToUiMapId = {}, subZoneToParentZone = {}, dungeons = {} } }
    for _, z in ipairs(D.zones) do zoneDB.private.areaIdToUiMapId[z[2]] = z[1] end
    own = {
        contractVersion = "own", readMode = "Waymark's own",
        Enum = {
            -- (RequiredRaces / RequiredClasses bits, as the game's. Forever's two new races, the Skyborne: race 95
            -- the Alliance's High Order, bit 32; race 96 the Horde's Windshapers, bit 33. Without them a Skyborne
            -- had no race at all here and every race check was skipped: the other side's quests showed, 2026-11-23)
            raceMaskById = { 1, 2, 4, 8, 16, 32, 64, 128, [95] = 2 ^ 32, [96] = 2 ^ 33 },
            classKeys = { WARRIOR = 1, PALADIN = 2, HUNTER = 4, ROGUE = 8, PRIEST = 16, SHAMAN = 64,
                          MAGE = 128, WARLOCK = 256, DRUID = 1024 },
            npcFlags = {},
        },
        -- rares and treasure chests (Wilds.lua): the data's rows, and their decoders
        Wilds = { rares = D.rares or {}, chests = D.chests or {}, bossLoot = D.bossloot or {}, Spawns = Spawns, Path = Path },
        -- townsfolk: { { key, ids } } (QuestData's OwnFolk)
        Folk = function() return D.folk end,
        Support = {
            Get = function(name)
                if name == "ZoneDB" then return zoneDB end
                if name == "QuestXP" then
                    -- (as QuestieDB's: [questID] = { level, full XP })
                    local db = {}
                    for id, r in pairs(Q) do
                        if r[20] then db[id] = { r[2], r[20] } end
                    end
                    return { db = db }
                end
            end,
        },
        Quest = {
            GetAllIds = function()
                if not ids then
                    ids = {}
                    for id in pairs(Q) do ids[#ids + 1] = id end
                    table.sort(ids)
                end
                return ids
            end,
            GetAll = function(id, keys)
                local r = Q[id]
                if not r then return nil end
                local out = {}
                for i, k in ipairs(keys) do
                    local f = QUEST_FIELD[k]
                    out[i] = f and r[f] or nil
                end
                return out
            end,
            startedBy = Field(Q, 16),
            -- (a row's own turn-in, else the one read from the quest's words or chain, field 26, Forever's only)
            finishedBy = function(id)
                local r = Q[id]
                if not r then return nil end
                local e = r[17]
                if type(e) == "table" and ((e[1] and e[1][1]) or (e[2] and e[2][1])) then return e end
                return r[26] and { r[26] } or e
            end,
            -- (the row's own only: QuestData.lua's Mixed puts QuestieDB's before a read one)
            finishedByOwn = Field(Q, 17),
            objectives = Field(Q, 18),
            rewards = Field(Q, 24),     -- (ours only: { choice, fixed, copper })
            objectivesText = function(id) local r = Q[id] return r and Fill(r[19]) end,
            -- an exploration spot: { text, { [areaID] = { { x, y } } } }
            triggerEnd = function(id)
                local t = Q[id] and Q[id][21]
                return t and { Fill(t[1]), Spawns(t[2]) }
            end,
            -- (field 25, Forever's only: { { name, spawns } } of an objective found where it lies, AllTheThings'
            -- spots, Data\ForeverObjectives.lua; as QuestieDB's: { { spawns, icon, text } })
            extraObjectives = function(id)
                local l = Q[id] and Q[id][25]
                if not l then return nil end
                local out = {}
                for _, e in ipairs(l) do out[#out + 1] = { Spawns(e[2]), nil, e[1] } end
                return out
            end,
            reputationReward = function() return nil end,
            -- (the breadcrumbs leading to a quest, from field 27: as QuestieDB's, a list of ids)
            breadcrumbs = function(id)
                if not crumbsTo then
                    crumbsTo = {}
                    for b, r in pairs(Q) do
                        local t = r[27]
                        if t then
                            crumbsTo[t] = crumbsTo[t] or {}
                            table.insert(crumbsTo[t], b)
                        end
                    end
                    for _, l in pairs(crumbsTo) do table.sort(l) end
                end
                return crumbsTo[id]
            end,
        },
        Npc = {
            name = Field(N, 1),
            subName = Field(N, 2),
            friendlyToFaction = Field(N, 3),
            spawns = function(id) local r = N[id] return r and Spawns(r[4]) end,
            waypoints = function() return nil end,
        },
        Object = {
            name = Field(O, 1),
            spawns = function(id) local r = O[id] return r and Spawns(r[2]) end,
        },
        Item = {
            name = Field(I, 1),
            npcDrops = Field(I, 2),
            objectDrops = Field(I, 3),
            npcDropChances = Field(I, 4),      -- (ours only: % chance, in npcDrops' order)
            objectDropChances = Field(I, 5),
        },
    }
    return own
end

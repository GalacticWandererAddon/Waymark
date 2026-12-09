local _, ns = ...
local W = ns.WorldLog
if not W then return end

-- The Dungeons page of the log (One log's, 1 Dec; out of the Lab 2026-12-07, Forever only, Era leaves it out). Its
-- state is the log's own, ns.db.worldLog (dungeonShut, dungeonView, dungeonLoot, dungeonWear, dungeonIcons,
-- dungeonRecipes). The user, 1 Dec: "Might be we think
-- on having a \"dungeons\" page in our log that shows dungeons, their map, their quests on it, prequests, and their
-- loot. Its very nice having something like that to flip through, where its all found easily with a few clicks."
-- Picked from four on mockups/dungeons-page/dungeons-page-1.jpg, D, the way through ("When I've said C up till now, I
-- meant D"): "The list as a way to show the path through the dungeon removes the anxiety of having skipped a quest,
-- because you know you haven't done X boss yet"; "quests should be placed where they are done, like between the
-- bosses". The plan: reports/2026-12-01 A Dungeons page in the log.md.
--   the tab     a third tab beside Held and Turned in (WorldPanel.lua asks W.DungeonTabLines for its lines)
--   the list    every dungeon by level, how many quests you hold for it (green) and can take for it now, in words
--   a dungeon   the map side turns to its own map (ns.PreviewDungeon); the log side is its page, in one of three
--               orders (worldLog.dungeonView): "way" the way through (the default), "quests" its quests and then its
--               bosses, "loot" what they carry as one list
--   before you go   its quests given out in the world (no dot before them since 2 Dec: "pixelated and ugly"; the
--               name's colour and the word at the right tell it). It was: a hollow ring one to take, a green dot one you hold ("We just
--               mute them somehow ... a pleasant deep green ... they shouldn't turn gray, because ... that's like, you
--               can't take this quest yet ... something more creative than a check mark"), grey one you cannot take
--               yet, a pale dot one turned in. A quest with a step before it still to do says its step, and the
--               step you can do now stands under it with who gives it and where; a click lays every step out
--   the way through   the bosses in kill order as rings on one pencil line, filled when dead this run; a quest stands
--               at the boss it is done at, or before the first boss its monsters stand before (Data/DungeonObjects.lua:
--               ns.DungeonBossQuests, ns.DungeonQuestMobs, the pins of ns.DungeonObjects, ns.DungeonParts' "how far
--               along the usual way"). A click on a boss opens him: what kills there (Dangers.lua's own lines, read not
--               copied), then what he carries; his spot is lit on the map
--   a boss's letters   Morpheus in brass, never the list's pale ink: the user, of the picture, "I just don't like the
--               white type font ... my eyes don't want to look at it in that panel"
--   loot        "available in a list, as well as in the path list": by boss in kill order or by slot, all or what your
--               class can wear, as lines or as an icon grid (quality edges, what you cannot wear greyed); recipes last, yours only until asked
-- Which quest area is whose dungeon was COUNTED from the dungeon data's own quest names (1 Dec), not remembered:
-- Razorfen Kraul's is 1717, not 491.
--   in the Held list   a quest that is a step toward a dungeon's quest says "leads to Deadmines" under its name
--               (W.DungeonLeadsTo, asked by WorldPanel.lua's QuestLine)
-- Not here yet: Forever's nine new dungeons (their maps, names and quest filing are the Forever dungeons session's),
-- what the monsters drop (no such data).

local D = { open = {}, stat = {}, wait = {} }
local MORPHEUS = "Fonts\\MORPHEUS.TTF"
local TEXT, SOFT, DIM = { 0.92, 0.90, 0.85 }, { 0.70, 0.68, 0.62 }, { 0.48, 0.47, 0.44 }
local BRASS, BOSS = { 0.73, 0.55, 0.32 }, { 0.84, 0.70, 0.41 }
local HELD, DANGER = { 0.52, 0.70, 0.48 }, { 0.80, 0.43, 0.35 }
-- (a quest's name: the log's gold on every page, whatever its state; the level carries the colour, the word at the
-- right the state. The user, 6 Dec: "The qnames are white and green in this one, should be just gold in every qlog
-- page yeah? color on the level number.")
local QGOLD = { 1, 0.82, 0 }
local AREA = {
    [33] = 209, [34] = 717, [36] = 1581, [43] = 718, [47] = 1717, [48] = 719, [70] = 1517, [90] = 133, [109] = 1417,
    [129] = 722, [189] = 796, [209] = 978, [229] = 1583, [230] = 1584, [249] = 2159, [289] = 2057, [309] = { 1977, 19 },
    [329] = 2017, [349] = 2100, [389] = 2437, [409] = 2717, [429] = 2557, [469] = 2677, [509] = 3429, [531] = 3428,
    [533] = 3456,
}
-- (about the level a dungeon is run at: Dungeon.lua's dev list has the same numbers; no table of them ships)
local LEVEL = {
    [389] = 13, [43] = 17, [36] = 18, [33] = 22, [48] = 24, [34] = 24, [90] = 29, [47] = 29, [189] = 34, [129] = 37,
    [70] = 41, [209] = 44, [349] = 46, [109] = 50, [230] = 52, [229] = 55, [429] = 57, [329] = 58, [289] = 58,
}
-- (Forever's own dungeons: the game's files give them no entrance, so ns.DungeonEntrances has no row for them and
-- the list left them out. The user, 2026-12-01, with a shot of the list: "Forever dungs missing from this list."
-- Name (the game's Map table) and about the level; one is listed once its bosses are known, as every dungeon is.
-- Added by Forever dungeons (Fable), whose thread has their maps and quests: desk/notes/forever-dungeons.md)
local FOREVER = {
    [3065] = { "The Hall of Thanes", 13 }, [2999] = { "Ruins of Lordaeron", 15 }, [2998] = { "Excavation Site: Wetlands", 24 },
    [2959] = { "City of Dalaran", 24 }, [2970] = { "The Drowned City", 30 }, [3039] = { "Krol'dok Stronghold", 40 },
    [2994] = { "Alcaz Prison", 48 }, [2974] = { "Blackmaw Hold", 55 }, [3001] = { "The Shaper's Terrace", 58 },
}
-- a dungeon the list can hold: one with an entrance in the game's files, or one of Forever's own; and its bosses known
local function Listed(inst)
    return inst and ((ns.DungeonEntrances and ns.DungeonEntrances[inst]) or FOREVER[inst])
        and ns.DungeonEncounters and ns.DungeonEncounters[inst] and true or false
end
local KNOWN_AS = { ["Mana Elemental"] = "Arcanic Enigma", ["Infurnus"] = "Magmatus", ["The Butcher"] = "The Baron" }
local RANK = { open = 1, later = 2, ready = 3, held = 3, done = 4 }
local SLOTS = { "INVTYPE_HEAD", "INVTYPE_NECK", "INVTYPE_SHOULDER", "INVTYPE_CLOAK", "INVTYPE_CHEST", "INVTYPE_WRIST",
    "INVTYPE_HAND", "INVTYPE_WAIST", "INVTYPE_LEGS", "INVTYPE_FEET", "INVTYPE_FINGER", "INVTYPE_TRINKET", "INVTYPE_WEAPON",
    "INVTYPE_WEAPONMAINHAND", "INVTYPE_WEAPONOFFHAND", "INVTYPE_2HWEAPON", "INVTYPE_SHIELD", "INVTYPE_HOLDABLE",
    "INVTYPE_RANGED", "INVTYPE_THROWN", "INVTYPE_RELIC" }
local SAME = { INVTYPE_ROBE = "INVTYPE_CHEST", INVTYPE_RANGEDRIGHT = "INVTYPE_RANGED" }

local function Cfg() return W.Cfg() end
local function Kit() return W.kit end
local function Changed() if ns.WorldPanelChanged then ns.WorldPanelChanged() end end
-- a head that folds what follows it, as a zone's head does in the log: its diamond while open, a dash while shut, the
-- count kept at the right; shut is kept (worldLog.dungeonShut, by the head's words: "Bosses" shut stays shut on the
-- next dungeon too). True while open. The user, 2 Dec: ""quests" header, "bosses" header dont fold, but they have the
-- diamond, the one we use to symbol it"
local function FoldHead(lines, text, right, rest)
    local c = Cfg()
    local hd = Kit().Head(text, right)
    local key = hd.plain or text
    -- (rest: shut until opened; opened, kept as false)
    local v
    if type(c.dungeonShut) == "table" then v = c.dungeonShut[key] end
    local shut
    if v == nil then shut = rest and true or false else shut = v and true or false end
    hd.dash = shut or nil
    hd.click = function(button)
        if button == "RightButton" then return W.LogBack and W.LogBack() end   -- (a right-click: one step back, as on a line)
        if type(c.dungeonShut) ~= "table" then c.dungeonShut = {} end
        if shut then
            if rest then c.dungeonShut[key] = false else c.dungeonShut[key] = nil end
        else
            c.dungeonShut[key] = true
        end
    end
    lines[#lines + 1] = hd
    return not shut
end

-- Data ------------------------------------------------------------------------------------

function W.DungeonName(inst)
    local e = ns.DungeonEntrances and ns.DungeonEntrances[inst]
    return e and e[1] or (FOREVER[inst] and FOREVER[inst][1]) or ("Instance " .. tostring(inst))
end

local function Instances()
    if D.list then return D.list end
    local out = {}
    for inst, e in pairs(ns.DungeonEntrances or {}) do
        if ns.DungeonEncounters and ns.DungeonEncounters[inst] then
            out[#out + 1] = { inst = inst, name = e[1], raid = e[2] and true or false, level = LEVEL[inst] or 60 }
        end
    end
    for inst, f in pairs(FOREVER) do
        if Listed(inst) and not (ns.DungeonEntrances and ns.DungeonEntrances[inst]) then
            out[#out + 1] = { inst = inst, name = f[1], raid = false, level = f[2] }
        end
    end
    table.sort(out, function(a, b)
        if a.raid ~= b.raid then return b.raid end
        if a.level ~= b.level then return a.level < b.level end
        return a.name < b.name
    end)
    D.list = out
    return out
end

local function LootRows(inst)
    local db = ns.OwnQuestDB and ns.OwnQuestDB()
    return db and db.Wilds and db.Wilds.bossLoot and db.Wilds.bossLoot[inst] or {}
end

local function BossSpot(inst, name)
    local mine = ns.db and ns.db.bossSpots and ns.db.bossSpots[inst]
    if mine and mine[name] ~= nil then return mine[name] or nil end
    local shipped = ns.DungeonBosses and ns.DungeonBosses[inst]
    return shipped and shipped[name] or nil
end

-- how far along the usual way a spot on a floor is: its nearest part's (ns.DungeonParts)
local function PartFrac(inst, floor, x, y)
    local best, bd
    for _, p in ipairs(ns.DungeonParts and ns.DungeonParts[inst] and ns.DungeonParts[inst][floor] or {}) do
        local d = ((p[1] - x) * 1.5) ^ 2 + (p[2] - y) ^ 2
        if p[7] and (not bd or d < bd) then best, bd = p[7], d end
    end
    return best
end

-- (one quest into the names' index; D.OfSlice below reads them a slice at a time, in the same order)
function D.IndexRow(byName, itemStarts, id, row)
    if type(row) == "table" and row[1] then
        local t = byName[row[1]]
        if not t then
            t = {}
            byName[row[1]] = t
        end
        t[#t + 1] = id
        local s = row[16]
        for _, item in ipairs(type(s) == "table" and type(s[3]) == "table" and s[3] or {}) do itemStarts[item] = id end
    end
end
local function Index()
    if D.byName then return end
    D.byName, D.itemStarts = {}, {}
    for id, row in pairs(ns.WorldQuestData and ns.WorldQuestData.quests or {}) do D.IndexRow(D.byName, D.itemStarts, id, row) end
end

-- the dungeon and raid quests by their sort, in the quest table's own order: each dungeon's own are read from these
-- few hundred, not from every quest once a dungeon (the first look of a session's map read all of them forty times
-- over, 8 Dec). Read again when the dungeons are all read anew (D.stat emptied)
local function DungeonTyped()
    if D.typed and next(D.stat) then return D.typed end
    local t = {}
    for id, row in pairs(ns.WorldQuestData and ns.WorldQuestData.quests or {}) do
        if type(row) == "table" and (row[22] == 81 or row[22] == 62) then t[#t + 1] = id end
    end
    D.typed = t
    return t
end

-- what never changes about a dungeon: which quests are its own, and where on the way each is done
--   place[id] = { boss, what } | { frac, to, floor, x, y, what, thing } | { out = true, ... } | { boss, item, starts = true }
local function Static(inst)
    local s = D.stat[inst]
    if s then return s end
    Index()
    local typed = DungeonTyped()
    s = { ids = {}, after = {}, place = {}, bossFrac = {}, giverAt = {} }
    D.stat[inst] = s
    local quests = ns.WorldQuestData and ns.WorldQuestData.quests or {}
    local seen, isArea = {}, {}
    -- (Forever's own dungeons: an area of their own, and for the first four the quests by id, which are filed
    -- under a city or nowhere. ns.ForeverDungeonQuests, DungeonMaps.lua, the Forever dungeons thread's)
    local own = ns.ForeverDungeonQuests and ns.ForeverDungeonQuests[inst]
    local area = AREA[inst] or (own and own.areas)
    for _, a in ipairs(type(area) == "table" and area or { area }) do isArea[a] = true end
    local function Typed(id)
        local row = quests[id]
        return type(row) == "table" and (isArea[row[6]] or row[22] == 81 or row[22] == 62) or false
    end
    local function Add(id)
        -- (the Darkmoon Faire's fortunes end at a chest in a dungeon: the Faire's, not the dungeon's, sort -364)
        -- (nor a step that comes after the dungeon's own quest, done outside: "Leave them off", the user, 6 Dec)
        -- (kept apart in s.after: Quests puts one on the page only while it is yours)
        if own and own.after and own.after[id] then
            if quests[id] and not seen[id] then
                seen[id] = true
                s.after[#s.after + 1] = id
            end
            return
        end
        if quests[id] and not seen[id] and quests[id][6] ~= -364 then
            seen[id] = true
            s.ids[#s.ids + 1] = id
        end
    end
    for _, id in ipairs(typed) do
        local row = quests[id]
        if type(row) == "table" and isArea[row[6]] and (row[22] == 81 or row[22] == 62) then Add(id) end
    end
    for _, id in ipairs(own and own.quests or {}) do Add(id) end
    -- (a name the dungeon data says: the quests of that name that are dungeon quests, else every one of that name.
    -- "The Defias Brotherhood" is seven quests, one of them the Deadmines')
    local function Each(note, fn)
        for l in tostring(note or ""):gmatch("[^\n]+") do
            local what, name = l:match("^(.-): (.+)$")
            if name then
                local all, typed = D.byName[name] or {}, {}
                for _, id in ipairs(all) do if Typed(id) then typed[#typed + 1] = id end end
                for _, id in ipairs(#typed > 0 and typed or all) do fn(id, what) end
            end
        end
    end
    for boss, note in pairs(ns.DungeonBossQuests and ns.DungeonBossQuests[inst] or {}) do
        Each(note, function(id, what)
            Add(id)
            s.place[id] = { boss = boss, what = what }
        end)
    end
    -- where each monster stands along the way, first and last
    local lo, hi = {}, {}
    for _, list in pairs(ns.DungeonParts and ns.DungeonParts[inst] or {}) do
        for _, p in ipairs(list) do
            local f = p[7]
            if f then
                for mob in pairs(p[4] or {}) do
                    if not lo[mob] or f < lo[mob] then lo[mob] = f end
                    if not hi[mob] or f > hi[mob] then hi[mob] = f end
                end
            end
        end
    end
    for _, e in ipairs(ns.DungeonEncounters and ns.DungeonEncounters[inst] or {}) do
        local f = lo[e[1]]
        if not f then
            local spot = BossSpot(inst, e[1])
            f = spot and PartFrac(inst, spot[1], spot[2], spot[3]) or nil
        end
        s.bossFrac[e[1]] = f
    end
    for _, row in ipairs(ns.DungeonQuestMobs and ns.DungeonQuestMobs[inst] or {}) do
        local a, b
        for mob in tostring(row[2] or ""):gmatch("[^,]+") do
            mob = mob:gsub("^%s+", ""):gsub("%s+$", "")
            if lo[mob] then
                a = math.min(a or 1, lo[mob])
                b = math.max(b or 0, hi[mob])
            end
        end
        Each(row[1], function(id, what)
            -- (monsters that only stand outside the door, for a quest that is not a dungeon's: Westfall's own, not listed.
            -- For a dungeon's quest they are the ones before the door: the Deadmines' undead miners)
            if a or Typed(id) then
                Add(id)
                if not s.place[id] then s.place[id] = { frac = a, to = b, what = what, out = (not a and next(lo) ~= nil) or nil } end
            end
        end)
    end
    local floors = {}
    for floor in pairs(ns.DungeonObjects and ns.DungeonObjects[inst] or {}) do floors[#floors + 1] = floor end
    table.sort(floors, function(a, b)
        if type(a) ~= type(b) then return type(a) == "string" end
        return a < b
    end)
    for _, floor in ipairs(floors) do
        local out = type(floor) == "string"
        for _, o in ipairs(ns.DungeonObjects[inst][floor]) do
            if (o[1] == "quest" or o[1] == "mob" or o[1] == "npc") and o[5] and o[5] ~= "" then
                Each(o[5], function(id, what)
                    Add(id)
                    local p = s.place[id]
                    if o[1] == "npc" then
                        -- (who has it, standing at the dungeon: where it is taken, never where it is done)
                        if not s.giverAt[id] then
                            s.giverAt[id] = { out = out or nil, frac = not out and PartFrac(inst, floor, o[2], o[3]) or nil,
                                              floor = floor, x = o[2], y = o[3], thing = o[4], what = what }
                        end
                    elseif not p or not (p.boss or p.x) then
                        s.place[id] = { out = out or nil, frac = not out and PartFrac(inst, floor, o[2], o[3]) or nil,
                                        to = p and p.to, floor = floor, x = o[2], y = o[3], what = what, thing = o[4] }
                    end
                end)
            end
        end
    end
    -- (the quests the found notes' "before we go" page names for this dungeon)
    for _, dg in ipairs(ns.FoundNotes or {}) do
        if dg.instance == inst then
            for _, a in ipairs(dg.before and dg.before.asked or {}) do if a.quest then Add(a.quest) end end
        end
    end
    -- (a drop that starts a quest: An Unsent Letter)
    local met = {}
    for from, to in pairs(KNOWN_AS) do met[to] = from end
    for _, row in ipairs(LootRows(inst)) do
        for _, item in ipairs(row[2] or {}) do
            local id = D.itemStarts[item]
            if id then
                Add(id)
                if not s.place[id] then s.place[id] = { boss = met[row[1]] or row[1], item = item, starts = true } end
            end
        end
    end
    return s
end

-- found inside: its giver stands in the dungeon, or the item that starts it lies in there (the Quests list's grey
-- "(found inside)", the door's tooltip: "Quests found inside dungeon, on its entrance tooltip should say \"found inside\"
-- instead of not taken", the user, 6 Dec)
function ns.DungeonQuestInside(inst, id)
    local s = Static(inst)
    local own = ns.ForeverDungeonQuests and ns.ForeverDungeonQuests[inst]
    return (s.giverAt[id] or (s.place[id] and s.place[id].starts) or (own and own.inside and own.inside[id])
        or (ns.QuestItemDungeon and ns.QuestItemDungeon(id) == inst)) and true or false
end

-- a dungeon's quests as they stand for you now: { id, name, level, state, h, place, who, map, outside }
--   state: "open" to take now, "later" not yet, "held", "ready", "done"
local function Quests(inst)
    local c = D.dyn
    if not c or c.v ~= W.version then
        c = { v = W.version }
        D.dyn = c
    end
    if c[inst] then return c[inst] end
    local s, parts = Static(inst), ns.QuestRouteParts
    if not c.held then
        c.held = {}
        for _, h in ipairs(W.Held()) do c.held[h.id] = h end
    end
    local out = {}
    local function Put(id, mine)
        local info = parts.Info(id) or {}
        local h = c.held[id]
        if mine and not h then return end
        -- (one you hold is yours, whatever its row says of who may take it)
        if (mine or parts.ForMe(id)) and (info.specialFlags or 0) % 2 < 1 and not (ns.QuestGone and ns.QuestGone(id)) then
            local state = W.IsDone(id) and "done" or h and (h.complete and "ready" or "held")
                or parts.Available(id) and "open" or "later"
            local who, map = W.Giver(id)
            -- (an item that monsters drop starts it: where they stand says inside or out. The user, 6 Dec, of Underground
            -- Map under "Somewhere inside": "something wrong with the filtering ... not a quest done inside")
            local where = map
            if not where and ns.QuestDropSpot then
                local okd, d = pcall(ns.QuestDropSpot, id)
                where = okd and d and d.map or nil
            end
            local inside = ns.DungeonQuestInside(inst, id)
            out[#out + 1] = { id = id, name = W.Title(id) or "?", level = tonumber(ns.QuestLevelOf(id)) or 0, state = state, h = h,
                              place = s.place[id], giverAt = s.giverAt[id], who = who, map = map, inside = inside,
                              outside = (where and not W.IsDungeonMap(where)) and true or false }
        end
    end
    for _, id in ipairs(s.ids) do Put(id) end
    -- (a step after the dungeon's own quest, done outside, is off the page, "Leave them off", the user, 6 Dec, until it
    -- is yours: then it stands with the quests you hold. The user, 7 Dec, holding the letter's second step, of the same
    -- name: "Remember that i love you missing from this page")
    for _, id in ipairs(s.after) do Put(id, true) end
    table.sort(out, function(a, b)
        if a.level ~= b.level then return a.level < b.level end
        if a.name ~= b.name then return a.name < b.name end
        return a.id < b.id
    end)
    -- (two quests of one name and level, neither taken, from one giver: one line. A city's and another city's copy)
    for i = #out, 2, -1 do
        local a, b = out[i - 1], out[i]
        if a.name == b.name and a.level == b.level and a.state == b.state and a.who == b.who and (a.state == "open" or a.state == "later") then
            table.remove(out, i)
        end
    end
    c[inst] = out
    return out
end

-- Items -----------------------------------------------------------------------------------

local ItemInstant = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
local function ItemName(id)
    local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
    if n then return n end
    local it = ns.WorldQuestData and ns.WorldQuestData.items and ns.WorldQuestData.items[id]
    return type(it) == "table" and it[1] or ("item " .. tostring(id))
end
-- (an item the client has not seen yet comes in later: the page is drawn again with its colour, a few at once)
local function Await(id)
    D.wait[id] = true
    if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    if D.ev then return end
    D.ev = CreateFrame("Frame")
    D.ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    D.ev:SetScript("OnEvent", function(_, _, got)
        if not (got and D.wait[got]) then return end
        D.wait[got] = nil
        if D.redraw then return end
        D.redraw = true
        C_Timer.After(0.3, function()
            D.redraw = nil
            Changed()
        end)
    end)
end
local function MyProfessions()
    if D.profsAt == W.version then return D.profs end
    -- (seen in game, 1 Dec: every recipe under every boss. Forever has the old skill list only under another name
    -- (Client.lua), so none was found and "none found" meant "show all". Asked both ways now; a way that
    -- answers with nothing means no profession, and then no recipe is yours)
    local set, asked = {}, false
    if GetProfessions and GetProfessionInfo then
        asked = true
        local t = { GetProfessions() }
        for i = 1, 6 do
            local name = t[i] and GetProfessionInfo(t[i])
            if name then set[name] = true end
        end
    end
    local Count, Line = GetNumSkillLines or ns.GetNumSkillLines, GetSkillLineInfo or ns.GetSkillLineInfo
    if Count and Line then
        asked = true
        for i = 1, Count() or 0 do
            local ok, name, header = pcall(Line, i)
            if ok and name and not header then set[name] = true end
        end
    end
    D.profs, D.profsAt = asked and set or false, W.version
    return D.profs
end

-- a boss's drops, sorted into what they are: { gear, quest, recipes, more (recipes not for your professions) }
--   an item: { id, pct, class, sub, loc, kind, boss }
local function Drops(inst, boss, wear)
    local name = KNOWN_AS[boss] or boss
    local out = { gear = {}, quest = {}, recipes = {}, other = {}, more = 0, n = 0 }
    local profs = MyProfessions()
    for _, row in ipairs(LootRows(inst)) do
        if row[1] == name then
            for i, id in ipairs(row[2] or {}) do
                local _, _, kind, loc, _, class, sub
                if ItemInstant then _, _, kind, loc, _, class, sub = ItemInstant(id) end
                local it = { id = id, pct = row[3] and row[3][i], class = class, sub = sub, loc = SAME[loc] or loc, kind = kind, boss = boss }
                out.n = out.n + 1
                if class == 9 then
                    if Cfg().dungeonRecipes or not profs or sub == 0 or profs[kind or ""] then out.recipes[#out.recipes + 1] = it
                    else
                        out.more = out.more + 1
                        out.other[#out.other + 1] = it
                    end
                elseif class == 12 then
                    out.quest[#out.quest + 1] = it
                elseif not wear or not ns.LootCanWear or ns.LootCanWear(class, sub) then
                    out.gear[#out.gear + 1] = it
                end
            end
        end
    end
    return out
end

local function Chance(pct)
    pct = tonumber(pct)
    if not pct then return nil end
    return pct < 1 and "<1%" or ("%d%%"):format(pct + 0.5)
end
local function Tail(it, slot)
    local kind = it.kind
    if kind then kind = kind:gsub("^One%-Handed ", ""):gsub("^Two%-Handed ", "") end
    if not ((it.class == 2) or (it.class == 4 and it.sub and it.sub >= 1 and it.sub <= 4) or it.class == 9) then kind = nil end
    local where = slot and it.loc and it.loc ~= "" and _G[it.loc] or nil
    if where == "" then where = nil end   -- (a recipe's slot is a name with no words: it left a lone dot)
    local words = where and kind and (where .. " \194\183 " .. kind) or where or kind
    -- (the short form, for a line too narrow for both: a weapon's kind, a piece of armour's slot)
    local short = it.class == 2 and kind or where or kind
    local function Ink(w) return w and ("  |cff7a786f" .. w .. "|r") or nil end
    return Ink(words), short ~= words and Ink(short) or ""
end
local function ItemLine(it, indent, slot, right)
    local id = it.id
    local q = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    if not q then Await(id) end
    local qc = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    -- (seen in game, 1 Dec: "Emberstone...  Two-Hand \194\183 Staves". The name is what is read: its tail gives way first)
    local after, short = Tail(it, slot)
    return { text = ItemName(id), after = after, afterShort = after and short or nil, right = right or Chance(it.pct), size = 12, indent = indent,
             colour = qc and { qc.r, qc.g, qc.b } or TEXT,
             enter = function(row)
                 if not (row and GameTooltip) then return end
                 GameTooltip:SetOwner(row, "ANCHOR_LEFT")
                 GameTooltip:SetItemByID(id)
                 GameTooltip:Show()
             end,
             click = function()
                 local link = C_Item and C_Item.GetItemInfo and select(2, C_Item.GetItemInfo(id))
                 if not link then return end
                 if IsModifiedClick and IsModifiedClick("CHATLINK") and ChatEdit_InsertLink then ChatEdit_InsertLink(link)
                 elseif IsModifiedClick and IsModifiedClick("DRESSUP") and DressUpItemLink then DressUpItemLink(link) end
             end }
end
-- a list of items as lines, or as an icon grid, as many a row as the log is wide (worldLog.dungeonIcons; the grid is
-- WorldPanel.lua's ITEMS.Grid). With "all" picked, a thing your class cannot wear is there but greyed; with "I can
-- wear" it is not listed at all (the user, 5 Dec: "Yeah, fix.")
local function Tiles(items, into)
    local c = Cfg()
    for _, it in ipairs(items) do
        local dim = not c.dungeonWear and ns.LootCanWear and not ns.LootCanWear(it.class, it.sub) or nil
        into[#into + 1] = { it.id, ItemName(it.id), 1, dim = dim }
    end
    return into
end
local function ItemsInto(lines, items, indent, slot, road, rightOf)
    if #items == 0 then return end
    local c = Cfg()
    if c.dungeonIcons then
        lines[#lines + 1] = { text = "", items = Tiles(items, { grid = true, x = indent }), road = road }
        return
    end
    for _, it in ipairs(items) do
        local l = ItemLine(it, indent, slot, rightOf and rightOf(it))
        l.road = road
        lines[#lines + 1] = l
    end
end

-- The map side ----------------------------------------------------------------------------

-- Pointing at a line lights its place on the dungeon's map, the dungeon panel's way (the user, 3 Dec: "Make it the
-- same hover from the log as in the panel"; the panel's light is "the one we have and like"):
--   * a boss, or a quest that hangs on a boss: his skull grows a little with its soft glow, Dungeon.lua's own light
--     (ns.DungeonBossLight, asked as the log's: the panel's ticks keep their own and never put ours out)
--   * any other place (a quest's thing on the floor, who has it at the door): the soft warm glow a danger's mark has
--     (Dangers.lua's `glow`: Media\World\WorldGlow, added, low), under the pins, never over them
-- Before (to 3 Dec) both drew a bright ring and a glow over everything at the data's spot, and a quest's spot was
-- its monster's, not the skull's: "Questdrop from Sneed, and Sneed name hover different locations. Also, they are
-- brighter". New replaces old: that ring is gone. `go` turns the map to the floor first (a click, never a hover).
local function InkKey(inst, floor)
    if not ns.DungeonInkSurface then return nil end
    local canvas, key = ns.DungeonInkSurface()
    if not canvas then return nil end
    if floor ~= nil then return key == ("d" .. tostring(inst) .. ":" .. tostring(floor)) and canvas or nil end
    return tostring(key or ""):find("^d" .. tostring(inst) .. ":") and canvas or nil
end
-- (asked every time, never skipped here: Dungeon.lua skips a light it has already, and one asked before its map was
-- built is asked again on the next line pointed at)
local function SkullLight(name)
    D.lit = name
    if ns.DungeonQuestMarksLight then ns.Safe("Dungeons page marks", ns.DungeonQuestMarksLight, nil) end
    if ns.DungeonBossLight then ns.Safe("Dungeons page light", ns.DungeonBossLight, name, true) end
end
function D.LightAt(inst, floor, x, y, go)
    SkullLight(nil)
    if not (floor and x and y) then return D.Dark() end
    if go and ns.DungeonGoFloor then ns.Safe("Dungeons page floor", ns.DungeonGoFloor, inst, floor) end
    local canvas = InkKey(inst, floor)
    if not canvas then return D.Dark() end
    local _, key = ns.DungeonInkSurface()
    local g = D.glow
    if not g then
        g = CreateFrame("Frame", nil, canvas)
        g:SetSize(60, 60)
        g.t = g:CreateTexture(nil, "BACKGROUND")
        g.t:SetTexture((ns.MEDIA or "") .. "World\\WorldGlow")
        g.t:SetBlendMode("ADD")
        g.t:SetAllPoints()
        g.t:SetVertexColor(1, 0.5, 0.24)   -- (Dangers.lua's glow: a warm red-amber, low)
        g.t:SetAlpha(0.42)
        -- (the floor it was lit on is no longer up, by the wheel or another dungeon: out. The code critic, 1 Dec:
        -- it stayed at a boss's spot on the next floor's picture)
        g:SetScript("OnUpdate", function(self, dt)
            self.since = (self.since or 0) + dt
            if self.since < 0.2 then return end
            self.since = 0
            local _, k = ns.DungeonInkSurface()
            if k ~= self.key then
                D.pin = nil
                self:Hide()
            end
        end)
        D.glow = g
    end
    g.key = key
    -- (the map's canvas is one frame for every dungeon: when it goes, the light goes, or it would stand on the
    -- next dungeon shown there)
    if D.canvas ~= canvas and canvas.HookScript then
        D.canvas = canvas
        canvas:HookScript("OnHide", function()
            D.pin = nil
            D.Dark()
        end)
    end
    g:SetParent(canvas)
    -- (our own frame D.glow, under the object pins (DungeonObjects.lua, canvas + 6 to 8) and the danger marks
    -- (canvas + 7): a pin stands in its light, as a danger's X does. Never the map's own level)
    g:SetFrameLevel(canvas:GetFrameLevel() + 5)
    g:ClearAllPoints()
    g:SetPoint("CENTER", canvas, "TOPLEFT", x * canvas:GetWidth(), -y * canvas:GetHeight())
    g:Show()
end
function D.Dark()
    if D.glow then D.glow:Hide() end
    SkullLight(nil)
end
-- the boss a quest's place hangs on: his own (Data's boss quests), else the monster it is done at when that is his
-- ("Sneed's Shredder" is Sneed's: one stop on the way, two names and two spots 13 px apart in the data), or one
-- monster that drops it or is to be killed standing at his skull (within NEAR px of the 1002 x 668 picture, on his
-- floor). Never a thing on the floor ("For: ..."): seventeen of those stand by a skull in the data (Bijou's Belongings,
-- the Scarlet Archive), and they keep their own place
local NEAR = 24
function W.DungeonPlaceBoss(inst, p)
    if not p then return nil end
    if p.boss then return p.boss end
    if not (p.x and p.thing and p.what) then return nil end
    local monster = p.what:find("^Drops ") or p.what == "Kill for"
    if not monster then return nil end
    local best, bd
    for _, name in ipairs(ns.DungeonBossesInOrder and ns.DungeonBossesInOrder(inst) or {}) do
        local s = BossSpot(inst, name)
        if p.thing == name or p.thing:sub(1, #name + 2) == name .. "'s" then return name end
        if s and s[1] == p.floor then
            local d = math.sqrt(((s[2] - p.x) * 1002) ^ 2 + ((s[3] - p.y) * 668) ^ 2)
            if d <= NEAR and (not bd or d < bd) then best, bd = name, d end
        end
    end
    return best
end
-- (the pointer has left: back to the one that was clicked open last)
function D.Rest()
    local p = D.pin
    if p and p.boss then return D.LightBoss(p[1], p.boss) end
    if p then return D.LightAt(p[1], p[2], p[3], p[4]) end
    D.Dark()
end
-- is the dungeon map that is up the one this tab opened (Dungeon.lua says which it shows from outside)
local function Previewing(inst)
    if not ns.DungeonPreviewing then return false end
    local on, id = ns.DungeonPreviewing()
    return (on and id == inst) and true or false
end
local function Preview(inst)
    if ns.PreviewDungeon and ns.MapDungeonMaps and ns.MapDungeonMaps[inst] and not (IsInInstance and IsInInstance()) then
        ns.Safe("Dungeons page map", ns.PreviewDungeon, inst)
    end
end
function D.LightBoss(inst, boss, go)
    local s = BossSpot(inst, boss)
    if not s then return D.Dark() end
    if go then
        -- (you left its map by a right-click, or the log was closed and opened again: a click on a boss brings it back)
        if not Previewing(inst) then Preview(inst) end
        D.pin = { inst, boss = boss }
        if ns.DungeonGoFloor then ns.Safe("Dungeons page floor", ns.DungeonGoFloor, inst, s[1]) end
    end
    if D.glow then D.glow:Hide() end
    -- (his skull, on whichever floor is up: Dungeon.lua lights it only where it stands; another dungeon's map: none.
    -- A click asks at once: his map is on its way up, and lights him as it is laid)
    SkullLight((go or InkKey(inst)) and boss or nil)
end
local LightBoss = D.LightBoss
-- (and its lights on the map of ours, the candles and the mist, all of them: one glow at the first of ten heirlooms
-- said only one. The user, 6 Dec: "Lets add the expected and our usual intercations with hovers, tooltips, titles to
-- these locations". DungeonObjects.lua's ns.DungeonQuestMarksLight)
local function LightQuest(inst, q)
    local p = q.place
    if not p then return end
    local boss = W.DungeonPlaceBoss(inst, p)
    if boss then
        LightBoss(inst, boss)
    elseif p.x then
        D.LightAt(inst, p.floor, p.x, p.y)
    end
    local ok, n = true, 0
    if ns.DungeonQuestMarksLight and InkKey(inst) then ok, n = pcall(ns.DungeonQuestMarksLight, q.id) end
    if ok and not boss and (n or 0) > 1 and D.glow then D.glow:Hide() end
end
-- what the log lights now, for the dry runs and /bfi check: the boss whose skull it lights, its glow shown or not
function W.DungeonLight()
    return D.lit, (D.glow and D.glow:IsShown()) and true or false
end

-- the log tells which dungeon's page is up (an instance), 0 for the list, nil for another tab: the map follows
function W.DungeonSync(at)
    if at == nil then D.listAsked = nil end
    local inst = at ~= 0 and at or nil
    if not D.hooked then
        -- (the window closed, not the log folded: a folded log leaves the dungeon's map up to be looked at. The log
        -- standing alone has no window and no map: its own panel then)
        local panel, _, _, win = nil, nil, nil, nil
        if W.Parts then panel, _, _, win = W.Parts() end
        local f = win or (W.Alone and W.Alone() and panel) or nil
        if f and f.HookScript then
            D.hooked = true
            f:HookScript("OnHide", function()
                local was = W.kit and W.kit.S.dungeon
                W.DungeonSync(nil)
                -- (inside a dungeon: as before, the page kept and the map the one you stand in)
                if IsInInstance and IsInInstance() then
                    D.previewFor = was
                    return
                end
                -- (outside: map and log always agree. The map opens where you are, so the log opens there too, on the
                -- zone's list as if the tab had not been up; the tab keeps its dungeon (S.dungeon), and one click on it
                -- brings that page and its map back. The user, 2 Dec: "Closing the worldmap with a dungeonmap showing in
                -- it, then opening it again, I'm back at zone view ... One changes, one doesnt")
                local c = Cfg()
                if c.mode == "dungeons" then c.mode = "held" end
            end)
        end
    end
    if inst == D.previewFor then return end
    -- (only the preview this tab opened: one the player opened from a door since is theirs. The code critic, 1 Dec)
    if D.previewFor and Previewing(D.previewFor) and ns.EndDungeonPreview then
        ns.Safe("Dungeons page map", ns.EndDungeonPreview)
    end
    D.previewFor, D.pin = inst, nil
    D.Dark()
    if inst then Preview(inst) end
    D.shown = inst and Previewing(inst) or nil   -- (its map did come up: W.DungeonAt follows the map when it goes)
end
function W.DungeonListAsked() D.listAsked = true end

-- Lines -----------------------------------------------------------------------------------

local function Open(id)
    local S = Kit().S
    S.page, S.sel = id, nil
end
local function StateOf(q)
    local colour = QGOLD
    local right = q.state == "ready" and "ready" or q.state == "held" and (q.h and q.h.progress or "held")
        or q.state == "done" and "turned in" or nil
    return colour, right
end
local function QuestLine(inst, q, indent)
    local k = Kit()
    local id = q.id
    local colour, right = StateOf(q)
    return { text = q.name, level = q.level > 0 and q.level or nil, levelColour = k.LevelColour(q.level), colour = colour,
             right = right, id = id, indent = indent, alpha = (q.state == "done" or q.state == "later") and 0.6 or nil,
             click = function(button)
                 if button == "RightButton" then return k.QuestMenu(id) end
                 Open(id)
             end,
             enter = function() LightQuest(inst, q) end, leave = D.Rest }
end
local function Who(who, map)
    if not who then return nil end
    return who .. (map and (", " .. Kit().MapName(map)) or "")
end

-- what a quest wants in here, in a few words
local function PlaceWords(q, underBoss)
    local p = q.place
    if not p then return nil end
    if p.starts then return ItemName(p.item) .. " starts it" end
    local item = p.what and p.what:match("^Drops (.+)$")
    if p.boss then return underBoss and item or (item and (p.boss .. " drops " .. item) or ("At " .. p.boss)) end
    if p.thing then
        if item then return p.thing .. " drops " .. item end
        if p.what == "Kill for" then return "Kill " .. p.thing end
        if p.what == "Ends" then return "Ends at " .. p.thing end
        if p.what == "Starts" then return "Starts at " .. p.thing end
        return p.thing
    end
    return item
end

-- the quests of Before you go, and how many of them you can take now: the page's head and the Dungeons list say this
-- one number. The list counted every quest you could take, those found inside too, so the Deadmines said "2 to take"
-- over a page whose Before you go said 1 (the user, 6 Dec: "Why is this not adding up?")
local function BeforeList(inst, quests)
    local c = D.dyn
    local key = "before" .. tostring(inst)
    if c and c.v == W.version and c[key] then return c[key].list, c[key].take end
    local list, take = {}, 0
    local parts = ns.QuestRouteParts
    for _, q in ipairs(quests) do
        if q.outside or q.state == "held" or q.state == "ready" then
            -- (the steps of its chain still to do first. A lead-in is no step: ns.QuestChain leaves it out, so Speak
            -- with Shoni no longer stands before Underground Assault)
            local ok, c = pcall(ns.QuestChain, q.id)
            local chain = ok and c and c.steps and #c.steps > 1 and (c.index or 0) > 1 and c or nil
            local before = {}
            if chain and (q.state == "open" or q.state == "later") then
                for i = 1, chain.index - 1 do
                    local st = chain.steps[i]
                    if not (st.done or W.IsDone(st.id)) then before[#before + 1] = st end
                end
            end
            list[#list + 1] = { q = q, before = #before > 0 and before or nil, chain = chain }
        end
    end
    -- (a step of another quest's chain on this page is no line of its own: it is in that quest's prequests, folded. The
    -- user, 6 Dec, of Underground Map: "its a prequest to incursion")
    local stepOf = {}
    for _, e in ipairs(list) do
        local c = e.chain
        for i = 1, c and c.index - 1 or 0 do
            if c.steps[i] then stepOf[c.steps[i].id] = true end
        end
    end
    -- (nor a breadcrumb into a quest on this page: no prequest, the way to its giver. Seeking Caitlin into Lost in the
    -- Thicket Things; the user of a breadcrumb's "From:", 6 Dec: "not actually a prequest, so why show it")
    local onPage = {}
    for _, q in ipairs(quests) do onPage[q.id] = true end
    for _, e in ipairs(list) do
        local info = parts.Info(e.q.id) or {}
        local to = info.breadcrumbForQuestId
        if to and to ~= 0 and onPage[to] and to ~= e.q.id then stepOf[e.q.id] = true end
    end
    local kept = {}
    for _, e in ipairs(list) do
        if not stepOf[e.q.id] then
            kept[#kept + 1] = e
            if e.q.state == "open" and not e.before then take = take + 1 end
        end
    end
    list = kept
    table.sort(list, function(a, b)
        a, b = a.q, b.q
        if RANK[a.state] ~= RANK[b.state] then return RANK[a.state] < RANK[b.state] end
        if a.level ~= b.level then return a.level < b.level end
        return a.name < b.name
    end)
    if c and c.v == W.version then c[key] = { list = list, take = take } end
    return list, take
end

local function BeforeLines(inst, quests, lines)
    local k = Kit()
    local parts = ns.QuestRouteParts
    local list, take = BeforeList(inst, quests)
    if #list == 0 then return end
    if not FoldHead(lines, "Before you go", take > 0 and (take .. " to take") or nil) then return end
    -- (a step still to do before a dungeon's quest, under it while it is unfolded: gold name, the state at the right)
    local function Step(s, indent, first)
        local sid = s.id
        local held = s.inLog or W.IsHeld(sid)
        local can = not held and parts.Available(sid)
        local level = tonumber(ns.QuestLevelOf(sid)) or 0
        lines[#lines + 1] = { text = s.name or W.Title(sid) or "?", level = level > 0 and level or nil, levelColour = k.LevelColour(level),
                              colour = QGOLD, alpha = not (held or can) and 0.6 or nil,
                              size = 12, indent = indent, id = sid,
                              right = held and "held" or nil,
                              sub = first and not held and Who(W.Giver(sid)) or nil,
                              click = function(button)
                                  if button == "RightButton" then return k.QuestMenu(sid) end
                                  Open(sid)
                              end }
    end
    -- (one list, no "Later": a quest whose chain has steps left says how many after its name, in grey, with a
    -- diamond; a click on either unfolds the steps in order, each a step in from the last. The user, 6 Dec: "Lets
    -- ditch the "later" one. Its not actually later you want to to this, its before y ou go", and "show the
    -- dungeonquest. (x prequest(s)) in grey on the same line ... Diamond next to them, clicking either diamond or "x
    -- prequests" unfolds to show them in order, stepped")
    for _, e in ipairs(list) do
        -- (no dot before it: the word at the right says the state. No "step n of m": the user, 6 Dec)
        local q = e.q
        local l = QuestLine(inst, q, 6)
        if q.state == "open" and not e.before then l.sub = Who(q.who, q.map) end
        if q.state == "later" and not e.before then
            local why = W.WhyNot and W.WhyNot(q.id)
            l.sub = why and why[1] or nil
        end
        local open = false
        if e.before then
            local ckey = "chain:" .. q.id
            open = D.open[ckey] and true or false
            local n = #e.before
            l.preWords = ("(%d prequest%s)"):format(n, n == 1 and "" or "s")
            l.after = "     |cff8f8778" .. l.preWords .. "|r"
            -- (too long beside the name, it says "(6)": the name whole where it fits beside that. 7 Dec, of
            -- "17 Red Silk Band... (6 prequests)")
            l.preShort = ("(%d)"):format(n)
            l.afterShort, l.afterKeep = "     |cff8f8778" .. l.preShort .. "|r", true
            l.preOpen = open
            l.preFold = function() D.open[ckey] = not open or nil end
        end
        lines[#lines + 1] = l
        if open then
            for j, s in ipairs(e.before) do Step(s, 14 + j * 8, j == 1) end
        end
    end
end

-- the boss a quest is done at on the way through: its place's own boss (Data's boss quests, or the boss whose drop
-- starts it). The one tie: the way through stands a quest under him by it, and the dungeon panel's quest "!" after
-- his name asks it (ns.DungeonQuestsAtBoss). "Oh Brother. . ." is done outside the door, at no boss
local function BossOf(q) return q.place and q.place.boss or nil end
-- the quests done at a boss, as they stand for you now ({ id, name, state, place, ... }; state "open" to take now,
-- "later", "held", "ready", "done"): for the dungeon panel (DungeonPanel.lua). The page's own list, kept until
-- the log's quests change (W.version)
function ns.DungeonQuestsAtBoss(inst, boss)
    if not (inst and boss and W.Ready and W.Ready() and ns.QuestRouteParts) then return {} end
    local out = {}
    for _, q in ipairs(Quests(inst)) do
        if BossOf(q) == boss then out[#out + 1] = q end
    end
    return out
end

-- a boss's line, and under it when open: what kills there, then what he carries
local function BossLines(inst, boss, n, lines, road, atBoss, last)
    local key = inst .. ":" .. boss
    local open = D.open[key] and true or false
    local run = ns.db and ns.db.dungeonRun
    local dead = run and run.id == inst and run.kills and run.kills[boss:lower()] and true or false
    local drops = Drops(inst, boss)
    -- (recipes are not counted: on Forever every boss carries a dozen of them, and "18 drops" was three things to wear)
    local nd = #drops.gear + #drops.quest
    local l = { text = boss, font = MORPHEUS, size = 14.5, colour = BOSS, level = n, levelColour = BRASS, indent = 24,
                right = not open and nd > 0 and (nd .. (nd == 1 and " drop" or " drops")) or nil,
                road = road, knot = road and (dead and "done" or "wait") or nil, boss = boss,
                click = function(button)
                    if button == "RightButton" then return end
                    D.open[key] = not open or nil
                    if not open then LightBoss(inst, boss, true) else D.pin = nil end
                end,
                enter = function() LightBoss(inst, boss) end, leave = D.Rest }
    -- (on the way through, a boss wears the dungeon panel's face: his name in Felipa, his first letter a drop capital
    -- standing on the road, no number, no ring; every living boss in the panel's bright copper (the log is no walk, it
    -- has no "next"), one dead this run calm copper at 80 percent and struck by the pencil. The user, 7 Dec, of
    -- mockups/dungeon-panel/log-bosses-1.png: "for bosses, try 1". The name 15.5: its capitals as tall as the panel's
    -- at the same scale. DungeonPanel.lua's ns.DungeonBossFace; WorldPanel.lua's Render lays it (l.bossFace))
    local face = road and W.One() and ns.DungeonBossFace
    if face then
        l.font, l.size, l.level, l.levelColour, l.knot = face.font, 15.5, nil, nil, nil
        l.colour = dead and face.calm or face.lit
        l.bossFace = { face = face, last = last or nil, dead = dead or nil }
    end
    lines[#lines + 1] = l
    for _, q in ipairs(atBoss or {}) do
        local l = QuestLine(inst, q, 38)
        l.size, l.sub, l.road = 12, PlaceWords(q, true), road
        lines[#lines + 1] = l
    end
    if not open then return end
    if ns.DangersOf and (not ns.DangersOn or ns.DangersOn()) then
        for _, e in ipairs(ns.DangersOf(inst) or {}) do
            for _, name in ipairs(e.bossNames or {}) do
                if name == boss then
                    lines[#lines + 1] = { text = e.title or "", colour = DANGER, size = 11.5, wrap = true, indent = 38, road = road }
                    for _, words in ipairs({ e.w or "", e.tip or "" }) do
                        if words ~= "" then lines[#lines + 1] = { text = words, colour = SOFT, size = 12, wrap = true, indent = 38, road = road } end
                    end
                    break
                end
            end
        end
    end
    if drops.n == 0 then
        lines[#lines + 1] = { text = "No drops written down yet.", colour = DIM, size = 12, indent = 38, road = road }
        return
    end
    ItemsInto(lines, drops.gear, 38, true, road)
    ItemsInto(lines, drops.quest, 38, true, road)
    -- (his recipes under one line of their own, shut until asked: seen in game, 1 Dec, they were thirteen lines
    -- under a boss with three things to wear)
    local nr = #drops.recipes
    if nr > 0 then
        local rkey = key .. ":recipes"
        local ropen = D.open[rkey] and true or false
        lines[#lines + 1] = { text = "Recipes", right = tostring(nr), colour = SOFT, size = 12, indent = 38, road = road,
                              click = function(button) if button ~= "RightButton" then D.open[rkey] = not ropen or nil end end }
        if ropen then ItemsInto(lines, drops.recipes, 46, true, road) end
    end
    if drops.more > 0 and (nr == 0 or D.open[key .. ":recipes"]) then
        lines[#lines + 1] = { text = ("%s%d %s for other professions"):format(nr > 0 and "and " or "", drops.more, drops.more == 1 and "recipe" or "recipes"),
                              colour = DIM, size = 11.5, indent = nr > 0 and 46 or 38, road = road,
                              click = function(button) if button ~= "RightButton" then Cfg().dungeonRecipes = true end end }
    end
end

local function WayLines(inst, quests, lines)
    local k = Kit()
    local s = Static(inst)
    local bosses = ns.DungeonBossesInOrder and ns.DungeonBossesInOrder(inst) or {}
    local isBoss, at, before, out, loose = {}, {}, {}, {}, {}
    for i, b in ipairs(bosses) do
        isBoss[b] = i
        at[i], before[i] = {}, {}
    end
    before[#bosses + 1] = {}
    -- (the boss a place along the way leads to: the first in kill order that stands at or past it)
    local function Leads(f)
        for i, b in ipairs(bosses) do
            local bf = s.bossFrac[b]
            if bf and bf >= f - 0.0001 then return i end
        end
        return #bosses + 1
    end
    for _, q in ipairs(quests) do
        local p = q.place
        local e = { q = q, words = PlaceWords(q) }
        local his = BossOf(q)
        if his and isBoss[his] then
            at[isBoss[his]][#at[isBoss[his]] + 1] = q
        elseif p and p.out then
            out[#out + 1] = e
        elseif p and p.frac then
            local i = Leads(p.frac)
            before[i][#before[i] + 1] = e
            if p.to then e.to = Leads(p.to) end
        elseif p or not (q.outside or q.giverAt) then
            loose[#loose + 1] = q
        end
        -- (one that is taken at the dungeon itself, not yet yours: who has it, where they stand. Taken or turned in, one
        -- with no other place in here stays at that spot, with what it says there: Remember That I Love You, from Edward
        -- Heartweaver's body and handed in in Stormwind, was on no line once turned in. The user, 7 Dec: "Remember that
        -- i love you missing from this page")
        local g = q.giverAt
        local taking = q.state == "open" or q.state == "later"
        if g and not q.outside and (taking or not p) then
            local ge = { q = q, words = taking and (g.thing .. " has it") or PlaceWords({ place = g }), spot = g }
            if g.out then table.insert(out, 1, ge)
            elseif g.frac then table.insert(before[Leads(g.frac)], 1, ge)
            else table.insert(out, 1, ge) end
        end
    end
    local wayOpen = FoldHead(lines, "The way through", #bosses > 0 and (#bosses .. (#bosses == 1 and " boss" or " bosses")) or nil)
    local road = {}
    local function On(l)
        road[#road + 1] = l
        lines[#lines + 1] = l
    end
    local function Stretch(list, from)
        for _, e in ipairs(list) do
            local l = QuestLine(inst, e.q, 24)
            local words = e.words
            if words and e.to and e.to > from then
                words = words .. (bosses[e.to] and (", as far as " .. bosses[e.to]) or ", to the end")
            end
            l.size, l.sub = 12, words
            if e.spot then
                local g = e.spot
                l.enter = function() D.LightAt(inst, g.floor, g.x, g.y) end
            end
            On(l)
        end
    end
    if wayOpen then
        if #out > 0 then
            On({ text = "Outside the door", colour = SOFT, size = 11.5, indent = 24 })
            Stretch(out, 0)
            if #before[1] > 0 then On({ text = "Inside", colour = SOFT, size = 11.5, indent = 24 }) end
        end
        for i, b in ipairs(bosses) do
            Stretch(before[i], i)
            local n = #lines
            BossLines(inst, b, i, lines, true, at[i], i == #bosses)
            for j = n + 1, #lines do road[#road + 1] = lines[j] end
        end
        Stretch(before[#bosses + 1], #bosses + 1)
        for i, l in ipairs(road) do
            -- (a boss's capital stands where a knot would: the road ends at it)
            l.road = { from = i == 1 and "knot" or "top", to = i == #road and ((l.knot or l.bossFace) and "knot" or "foot") or "foot" }
        end
    end
    if #loose > 0 and FoldHead(lines, "Somewhere inside", tostring(#loose)) then
        for _, q in ipairs(loose) do
            local l = QuestLine(inst, q, 6)
            l.sub = PlaceWords(q) or (q.who and (q.who .. " has it")) or nil
            lines[#lines + 1] = l
        end
    end
end

local function QuestsThenBosses(inst, quests, lines)
    if #quests > 0 and FoldHead(lines, "Quests", tostring(#quests)) then
        for _, q in ipairs(quests) do
            local l = QuestLine(inst, q, 6)
            l.sub = (q.state == "open" and Who(q.who, q.map)) or PlaceWords(q)
            -- (the user, 6 Dec, of this list: "Maybe grey text on title line right side \"(found inside)\" on the relevant
            -- ones. No need for that on the way through page, that already says so". Its state, held or turned in, first)
            if q.inside and not l.right then l.right = "|cff8f8778(found inside)|r" end
            lines[#lines + 1] = l
        end
    end
    local bosses = ns.DungeonBossesInOrder and ns.DungeonBossesInOrder(inst) or {}
    if #bosses > 0 and FoldHead(lines, "Bosses", tostring(#bosses)) then
        for i, b in ipairs(bosses) do BossLines(inst, b, i, lines, nil, nil) end
    end
end

local function LootLines(inst, lines)
    local k = Kit()
    local c = Cfg()
    local bosses = ns.DungeonBossesInOrder and ns.DungeonBossesInOrder(inst) or {}
    lines[#lines + 1] = { click = function() end, acts = { fit = true,   -- (click: a controller only stops on a line that has one)
        { "By boss", function() c.dungeonLoot = nil end, nil, nil, c.dungeonLoot ~= "slot" },
        { "By slot", function() c.dungeonLoot = "slot" end, nil, nil, c.dungeonLoot == "slot" },
        { "I can wear", function() c.dungeonWear = not c.dungeonWear or nil end, nil, "Only armour and weapons your class can use.", c.dungeonWear and true or false },
        { "Icons", function() c.dungeonIcons = not c.dungeonIcons or nil end, nil, nil, c.dungeonIcons and true or false },
    } }
    -- (a recipe once, however many bosses carry it: on Forever most are carried by five or six)
    local recipes, any = {}, false
    local seenR, carriers, firstBoss, otherSeen, more = {}, {}, {}, {}, 0
    local function Recipes(d)
        for _, it in ipairs(d.recipes) do
            if not seenR[it.id] then
                seenR[it.id] = true
                recipes[#recipes + 1] = it
                firstBoss[it.id] = it.boss
            end
            carriers[it.id] = (carriers[it.id] or 0) + 1
        end
        for _, it in ipairs(d.other) do
            if not otherSeen[it.id] then
                otherSeen[it.id] = true
                more = more + 1
            end
        end
    end
    if c.dungeonLoot == "slot" then
        local by, quest = {}, {}
        for _, b in ipairs(bosses) do
            local d = Drops(inst, b, c.dungeonWear)
            for _, it in ipairs(d.gear) do
                local key = it.loc and it.loc ~= "" and _G[it.loc] and it.loc or "other"
                by[key] = by[key] or {}
                by[key][#by[key] + 1] = it
            end
            for _, it in ipairs(d.quest) do quest[#quest + 1] = it end
            Recipes(d)
        end
        -- (Icons: the slots side by side, each a small head over its own icons, on one line of the log until it is
        -- full: way B of mockups/loot-grid/share-a-line-1.jpg, the user, 6 Dec: "B clear winner". A slot with one or
        -- two icons wasted a row. WorldPanel.lua's ITEMS.Flow lays them; each head still folds its slot, kept)
        local flow
        local function Group(name, items)
            if not items or #items == 0 then return end
            any = true
            table.sort(items, function(a, b) return (tonumber(a.pct) or 0) > (tonumber(b.pct) or 0) end)
            if c.dungeonIcons then
                if not flow then
                    flow = {}
                    lines[#lines + 1] = { text = "", items = { grid = true, flow = flow, x = 6 } }
                end
                local one = {}
                local open = FoldHead(one, name, tostring(#items))
                local hd = one[1]
                flow[#flow + 1] = Tiles(items, { text = hd.text, right = hd.right, dash = hd.dash, click = hd.click, shut = not open })
                return
            end
            if not FoldHead(lines, name, tostring(#items)) then return end
            ItemsInto(lines, items, 6, false, nil, function(it) return it.boss .. "  " .. (Chance(it.pct) or "") end)
        end
        for _, loc in ipairs(SLOTS) do Group(_G[loc] or loc, by[loc]) end
        Group("Other", by.other)
        Group("Quest items", quest)
    else
        for i, b in ipairs(bosses) do
            local d = Drops(inst, b, c.dungeonWear)
            if #d.gear + #d.quest > 0 then
                any = true
                lines[#lines + 1] = { text = b, font = MORPHEUS, size = 14.5, colour = BOSS, level = i, levelColour = BRASS, indent = 6,
                                      enter = function() LightBoss(inst, b) end, leave = D.Rest,
                                      click = function(button) if button ~= "RightButton" then LightBoss(inst, b, true) end end }
                ItemsInto(lines, d.gear, 20, true)
                ItemsInto(lines, d.quest, 20, true)
            end
            Recipes(d)
        end
    end
    if #recipes + more > 0 then
        any = true
        table.sort(recipes, function(a, b)
            if (a.kind or "") ~= (b.kind or "") then return (a.kind or "") < (b.kind or "") end
            return ItemName(a.id) < ItemName(b.id)
        end)
        local ropen = FoldHead(lines, "Recipes", tostring(#recipes))
        if ropen then
            ItemsInto(lines, recipes, 6, false, nil, function(it)
                local n = carriers[it.id] or 1
                return n > 1 and (n .. " bosses") or (firstBoss[it.id] or "")
            end)
        end
        if ropen and more > 0 then
            lines[#lines + 1] = { text = ("and %d for other professions"):format(more), colour = DIM, size = 11.5, indent = 6,
                                  click = function(button) if button ~= "RightButton" then c.dungeonRecipes = true end end }
        elseif ropen and c.dungeonRecipes and MyProfessions() then
            lines[#lines + 1] = { text = "only my professions", colour = DIM, size = 11.5, indent = 6,
                                  click = function(button) if button ~= "RightButton" then c.dungeonRecipes = nil end end }
        end
    end
    if not any then lines[#lines + 1] = k.Note(c.dungeonWear and "Nothing here your class can wear." or "No drops written down yet.") end
end

local function PageLines(inst, lines)
    local k = Kit()
    local c = Cfg()
    local list = Instances()
    local at = 1
    for i, d in ipairs(list) do if d.inst == inst then at = i end end
    local prev, nxt = list[(at - 2) % #list + 1], list[at % #list + 1]
    local S = k.S
    -- (one way back at the left, the dungeon before and after in the list's order as two small arrows at the right, no
    -- names, lit under the pointer as the floor arrows on the map's title, no tooltip. The user, 2 Dec: "Next and prev
    -- dungeon crowding top row with "all" in the middle"; both names were cut short. acts.right: WorldPanel.lua's
    -- ActButtons lays the last two at the right edge, a[6] an arrow)
    -- (pin: these two rows stay put over the page, only the lines under them scroll. Seen in game, 2 Dec: they
    -- scrolled away and were cut in half under the search)
    lines[#lines + 1] = { pin = true, click = function() end, acts = { fit = true, right = 2,
        { "All dungeons", function()
            S.dungeon = nil
            D.listAsked = true
        end },
        { "<", function() S.dungeon = prev.inst end, nil, nil, nil, true },
        { ">", function() S.dungeon = nxt.inst end, nil, nil, nil, true },
    } }
    local view = c.dungeonView or "way"
    lines[#lines + 1] = { pin = true, click = function() end, acts = { fit = true,
        { "The way through", function() c.dungeonView = nil end, nil, nil, view == "way" },
        { "Quests, bosses", function() c.dungeonView = "quests" end, nil, nil, view == "quests" },
        { "Loot", function() c.dungeonView = "loot" end, nil, nil, view == "loot" },
    } }
    local quests = Quests(inst)
    if view == "loot" then
        LootLines(inst, lines)
    elseif view == "quests" then
        QuestsThenBosses(inst, quests, lines)
    else
        BeforeLines(inst, quests, lines)
        WayLines(inst, quests, lines)
    end
    -- (the found notes' own pages on this dungeon: opened, never copied)
    if ns.OpenNotebook then
        for _, dg in ipairs(ns.FoundNotes or {}) do
            if dg.instance == inst then
                lines[#lines + 1] = { text = ">  open in the found notes", colour = BRASS, indent = 6,
                                      click = function(button) if button ~= "RightButton" then ns.OpenNotebook(inst, nil, true) end end }
                break
            end
        end
    end
end

local function ListLines(lines)
    local k = Kit()
    local S = k.S
    local raids = false
    local list = Instances()
    -- (both heads fold, as every head with the diamond: the user, 2 Dec)
    local nd, nr = 0, 0
    for _, d in ipairs(list) do if d.raid then nr = nr + 1 else nd = nd + 1 end end
    local shown = FoldHead(lines, "Dungeons", tostring(nd))
    for _, d in ipairs(list) do
        if d.raid and not raids then
            raids = true
            shown = FoldHead(lines, "Raids", tostring(nr))
        end
        if shown then
        local held = 0
        local quests = Quests(d.inst)
        for _, q in ipairs(quests) do
            if q.state == "held" or q.state == "ready" then held = held + 1 end
        end
        local _, open = BeforeList(d.inst, quests)
        local inst = d.inst
        -- (in words, the held ones in the page's own green. They were green dots after the name: the user, 1 Dec,
        -- "Green dots here dont actually tell much, they stand out too. Other way to tell the same thing?")
        local right = held > 0 and (("|cff%02x%02x%02x%d held|r"):format(HELD[1] * 255, HELD[2] * 255, HELD[3] * 255, held)) or nil
        if open > 0 then right = (right and (right .. ", ") or "") .. open .. " to take" end
        lines[#lines + 1] = { text = d.name, level = d.level, levelColour = k.LevelColour(d.level), colour = TEXT, indent = 6,
                              right = right,
                              click = function(button)
                                  if button == "RightButton" then return end
                                  S.dungeon, S.sel = inst, nil
                              end }
        end
    end
end

-- a quest that is a step toward a dungeon's quest: that dungeon's name (the Held list says so under it). Not for a
-- dungeon's own quest: that one wears the dungeon's letter after its level already
-- [questID] = the dungeon it is a quest of, built once a session
local function DungeonOf()
    if not D.dungeonOf then
        D.dungeonOf = {}
        for _, d in ipairs(Instances()) do
            for _, qid in ipairs(Static(d.inst).ids) do D.dungeonOf[qid] = D.dungeonOf[qid] or d.inst end
        end
    end
    return D.dungeonOf
end
function W.DungeonLeadsTo(id)
    local c = D.leads
    if not c or c.v ~= W.version then
        c = { v = W.version }
        D.leads = c
    end
    if c[id] ~= nil then return c[id] or nil end
    DungeonOf()
    local found = false
    if not D.dungeonOf[id] then
        local ok, ch = pcall(ns.QuestChain, id)
        if ok and ch and ch.steps and ch.index then
            for i = ch.index + 1, #ch.steps do
                local inst = ch.steps[i] and D.dungeonOf[ch.steps[i].id]
                if inst then
                    found = W.DungeonName(inst)
                    break
                end
            end
        end
    end
    c[id] = found
    return found or nil
end

-- a dungeon's own quest (on its page's list): that dungeon. Its page in the log wears the dungeon's name and drawn map,
-- not the zone its giver or drop stands in. The user, 6 Dec: "dungeons have no painted or drawn image in titlebar, so
-- their quests dont either", "Some for ruins are actually showing undercity on alliance"
function W.DungeonOfQuest(id)
    -- (the dungeons' own quests alone, never a quest's chain, which W.DungeonLeadsTo asks: the log's held quests ask this
    -- one, and through it the map's first look of a session built the index of every quest's chain, 8 Dec)
    return id and DungeonOf()[id] or nil
end

-- The dungeons' own quests read in slices of about a millisecond over the frames, five seconds after the loading
-- screen (after the chains' index, QuestData.lua's, begun at three), so the map's first look finds D.dungeonOf built:
-- built whole by its first caller, it was 20.7 ms of the map's first frame in the user's game, 8 Dec. A slice reads
-- the quest names' index (Index's, some hundred quests at a time, in pairs' own order, kept apart in D.ofNames until
-- whole) or a dungeon (Static) at a time; the last fills D.dungeonOf through DungeonOf itself, so the table is the one
-- its first caller would build. A caller before the pass is done builds the rest at once (the dungeons read already
-- are kept in D.stat). Nothing of the quest source is asked (Static reads the data files and ns.OwnQuestDB, never
-- ns.QuestSource). A slice that errs ends the pass quietly and leaves what it was reading unread, so the first caller
-- meets the error as before. Nothing runs once it is built.
--   D.ofAt: the next piece to read (0 the names' index, i the i-th dungeon of Instances()); nil before and after
function D.OfSlice()
    if D.dungeonOf then D.ofAt, D.ofNames = nil, nil return end
    local list, start = Instances(), debugprofilestop()
    local at = D.ofAt or 0
    if at == 0 and not D.byName then
        local quests = ns.WorldQuestData and ns.WorldQuestData.quests or {}
        local n = D.ofNames
        if not (n and n.quests == quests) then n = { quests = quests, byName = {}, itemStarts = {} } D.ofNames = n end
        local ok, done = pcall(function()
            local k, row = n.key, nil
            for i = 1, 1e9 do
                k, row = next(quests, k)
                if k == nil then return true end
                D.IndexRow(n.byName, n.itemStarts, k, row)
                n.key = k
                if i % 64 == 0 and debugprofilestop() - start > 1 then return false end
            end
        end)
        if not ok then D.ofAt, D.ofNames = nil, nil return end
        D.ofAt = 0
        if not done then return C_Timer.After(0, D.OfSlice) end
        D.byName, D.itemStarts, D.ofNames = n.byName, n.itemStarts, nil
        return C_Timer.After(0, D.OfSlice)
    end
    D.ofNames = nil
    if at == 0 then at = 1 end
    while at <= #list do
        local inst = list[at].inst
        local had = D.stat[inst]
        if not pcall(Static, inst) then
            if not had then D.stat[inst] = nil end
            D.ofAt = nil
            return
        end
        at = at + 1
        D.ofAt = at
        if debugprofilestop() - start > 1 then break end
    end
    if at > #list then
        D.ofAt = nil
        if not pcall(DungeonOf) then D.dungeonOf = nil end
        return
    end
    C_Timer.After(0, D.OfSlice)
end
D.ofFrame = CreateFrame("Frame")
pcall(D.ofFrame.RegisterEvent, D.ofFrame, "PLAYER_ENTERING_WORLD")
D.ofFrame:SetScript("OnEvent", function(self)
    self:SetScript("OnEvent", nil)
    pcall(self.UnregisterEvent, self, "PLAYER_ENTERING_WORLD")
    C_Timer.After(5, function() if not (D.dungeonOf or D.ofAt) then D.OfSlice() end end)
end)

-- the dungeon whose page is up, nil for the list
function W.DungeonAt()
    local S = Kit().S
    -- (inside one: its page first, until you ask for the list)
    if not S.dungeon and not D.listAsked and IsInInstance and IsInInstance() then
        local inst = select(8, GetInstanceInfo())
        if Listed(inst) then S.dungeon = inst end
    end
    -- (the map left the dungeon this page opened, by its own right-click or a door to another: the log follows, to
    -- that other dungeon's page or back to the list. Map and log always agree: the user, 2 Dec, "One changes, one
    -- doesnt")
    if S.dungeon and S.dungeon == D.previewFor and D.shown and not Previewing(S.dungeon)
       and not (IsInInstance and IsInInstance()) then   -- (inside a dungeon nothing changes)
        local on, other = false, nil
        if ns.DungeonPreviewing then on, other = ns.DungeonPreviewing() end
        if on and other and Listed(other) then
            S.dungeon, D.previewFor = other, other
        else
            S.dungeon, D.previewFor, D.shown = nil, nil, nil
            D.listAsked = true
        end
        S.sel, D.pin = nil, nil
    end
    return S.dungeon
end
function W.DungeonTabLines()
    local lines = {}
    local inst = W.DungeonAt()
    if inst then PageLines(inst, lines) else ListLines(lines) end
    return lines
end

local _, ns = ...

-- Quest marks, the layers: ticks, dots asked, hatching, the colour rule, the ground that remembers (the third of three
-- files, the split of Lab/ToldStroke.lua when the marks left the Lab, 7 Dec). The first, QuestMarks.lua, has the head.
local QM = ns.QuestMarksParts
local MarksOn, RULE, POOL_TUNE, Tune, LAYER, Trim = QM.MarksOn, QM.RULE, QM.POOL_TUNE, QM.Tune, QM.LAYER, QM.Trim
local Place, Boxes, Revealed, Stands, Words, Ink = QM.Place, QM.Boxes, QM.Revealed, QM.Stands, QM.Words, QM.Ink
local HourTint, tint, Col, LetterScale, HAND_PEOPLE, HAND_LAND = QM.HourTint, QM.tint, QM.Col, QM.LetterScale, QM.HAND_PEOPLE, QM.HAND_LAND
local HAND_PAD, PENMEMO, WAY_PEN, PenAt, PenStroke, Rnd = QM.HAND_PAD, QM.PENMEMO, QM.WAY_PEN, QM.PenAt, QM.PenStroke, QM.Rnd
local NameSeed, Curve, Anchored, QuestDone, LettersBox, LayLetters = QM.NameSeed, QM.Curve, QM.Anchored, QM.QuestDone, QM.LettersBox, QM.LayLetters

-- The blend: a tick at rest, the spots when asked (30 Nov) ----------------------------------------------------
-- The user, 30 Nov, of the test sheet (mockups/told-marks/blend-auberdine.jpg): "What if each tick gets its quests
-- color as a slight hue? ... click icon in tracker and it shows. Having spots as a fallback, a 'floor' is very smart
-- ... Having ticks under names is actually more quiet than spots alone. Having them colored and able to grow out of
-- the tick, so to say, connects it. The X is already built in spots also." And: "just walking there, dont know about
-- that showing them", "our hand on unexplored is better and actually makes more sense".
--   At rest    every quest is a tick under the name of the place the log files it under (W.Groups, so the map and the
--              log agree; with this on, that is the named area holding most of its spots), in its quest's colour (the
--              spots' own, QuestGround.lua) on a dark edge. The name: the painter's where his letters show in the
--              art, our hand where they do not (blank paper) or where he lettered none.
--   Dots       layer 2: a dot a camp, a few of them, and an X for a lone spot (QuestGround.lua draws them); its
--              place's name is underlined and its tick stands full.
--   Hatching   layer 3, for a quest with an objective of many spawns: that ground hatched here in the quest's colour
--              over EVERY spawn on the map. Which layer a quest shows, and by whose hand: THE LAYERS, below.
--   Walking    changes nothing on the map.
-- (The old ladder before them went, 7 Dec: the layers are simply on when the marks are.)
-- First seen in game 30 Nov (Westfall, the world map), the user: "Hatching on hover. Missing alooot of gnoll spots here,
-- but the look is nice"; "tick dissapears abit under alextons farmstead, also the name doesnt stand out as a
-- questplace"; "Hops is a tick under [M]oonbrook. For some reason"; Red Leather Bandanas "i cant find a tick for ...
-- Its hatching, very faint. Also, the animation when hovering feels abit sluggish". Mended the same day, below.
local SOMEWHERE = "Somewhere here"
-- WHO MAY HATCH (the user, 3 Dec: "we dont show hatching if it has fewer than 'y' amount of locations. 1-2 gets X, 3-5
-- dots, and never hatches at all. Numbers undecided, depends"): an objective with at least Y spawns (the bench's
-- RULE.hatchAt, the bench's slider as the user left it) is hatched; a quest with none such never hatches, by any route.
-- FEW() is the most an objective may have and still be dotted (QuestGround.lua asks ns.ToldBlendHatchAt too)
function ns.ToldBlendHatchAt() return RULE.hatchAt end
-- an X instead of dots: an objective with at most this many spawns (RULE.x; it was 1). QuestGround's
function ns.ToldBlendXUpTo() return RULE.x end
local function FEW() return ns.ToldBlendHatchAt() - 1 end
-- THE LAYERS (the user's draft, 1 Dec: "Ticks, X's, dots, hatching"; my additions agreed the same day). A quest at rest
-- is its tick. Layer 2 is its dots, layer 3 its hatching.
--   by hand, kept ("Any state chosen manually is kept"; saved a character, gone when the quest leaves the log):
--     the tracker's icon: "first click, spots. Second click, spots grow into hatching(if relevant). Third click, back
--     to rest. Right click always back to rest."
--     a place's name on the map: a click lifts its quests at rest to dots, the next lowers the ones it lifted; never
--     one set by the icon.
--   by the pointer, while it rests ("Hover on tick reveals spots or hatching depending on coverage, hover on spots
--     reveals hatching"): on a quest's row or its place, dots, or hatching when its ground is wide; on its dots, its
--     hatching. The quest picked in the panel: as the pointer on its row, and no other steps back for it.
--   in focus, or found on the map ("gives highest sensible layer of mark, and mutes all other"): its top layer.
-- kept[id] = 2 or 3; lifted[id] = 2 or 3, the layer a place's click kept (saved before 2 Dec: the place's name or true,
-- read as 2: ns.ToldLiftLevel)
local STORE = { kept = {}, lifted = {} }
local function Marks()
    if not WaymarkCharDB then return STORE end
    local m = WaymarkCharDB.toldMarks
    if not (m and m.kept and m.lifted) then
        m = { kept = {}, lifted = {} }
        WaymarkCharDB.toldMarks = m
    end
    return m
end
local LAID                   -- the whole look as it was last laid (ns.ToldBlendDraw, far below)
local hover, hoverKey = nil, ""     -- the place pointed at on the map: { name, ids }
-- the zone's own quests, their ticks under the map's title (TitleTicks, below): { frame, ticks, ids, over }
local TITLE = { ticks = {}, over = false }
local tipHost
POOL_TUNE.blend = "ticks"

local function BlendOn()
    return (WaymarkDB and MarksOn()) and true or false
end
ns.ToldBlendOn = BlendOn
function ns.ToldBlendHatch() return true end
-- (a dungeon's map over the zone, Dungeon.lua's: the log's Dungeons tab, an entrance clicked, or inside. Nothing of the
-- blend is laid under it, title ticks and directions too; in both keys, so As told lays the whole look when it goes.
-- The user's shot, 2 Dec: "Tick from Redridge map", the zone's own tick left under the title, which read "Deadmines")
-- (the cover over the map's canvas, the zone's art hidden: Dungeon.lua's map, or with `dungeonOnly` false Cave.lua's view
-- too. See-through (Dock.lua's minimap face sets them to 0) is no cover: the zone shows there, round you)
function ns.ToldMapCovered(dungeonOnly)
    local o = ns.dungeonOverlay
    if ns.DungeonMapShown and ns.DungeonMapShown() and not (o and o.GetAlpha and o:GetAlpha() == 0) then return true end
    if dungeonOnly then return false end
    local v = ns.caveView
    return (v and v.IsVisible and v:IsVisible() and not (v.GetAlpha and v:GetAlpha() == 0)) and true or false
end
function ns.ToldUnderDungeon()
    return (BlendOn() and ns.ToldMapCovered(true)) and true or false
end

local function Mix(a, b, k) return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k } end
-- (redrawn at once, not at the tickers' own pace: the pen within a frame, the spots at their next frame. The user,
-- 30 Nov: "the animation when hovering feels abit sluggish". The spots' own lighting is not touched)
local function Soon()
    if ns.ToldSoon then ns.ToldSoon() end
    if ns.QuestGroundSoon then ns.QuestGroundSoon() end
end

-- is a quest of the log, with no spot on this map, done elsewhere: a dungeon's quest, or one whose home zone (the
-- data's own sort) is another map
local function Elsewhere(WL, h, mapID)
    local id = h and h.id
    if not id then return false end
    if h.dungeon then return true end
    if WL.DungeonQuestOf then
        local ok, inst = pcall(WL.DungeonQuestOf, id)
        if ok and inst then return true end
    end
    if WL.HomeZone then
        local ok, home = pcall(WL.HomeZone, id)
        if ok and home and home ~= mapID then return true end
    end
    return false
end

-- the quests our data cannot place, by their home zone: held, not done, no dungeon's, and the map finder's answer only
-- where they are handed in (QuestData.lua's QuestFindMap, its second value "turnin"). The log files such a quest under
-- that town, which leaves it out (Elsewhere); its home zone's row takes it. A Dynamite Plan: Westfall's, handed in at
-- Stormwind (the user, 8 Dec). Worked out once a log change (WorldLog's version, which W.Held keeps to) and a quest
-- data change (ns.QuestVersion): [home map] = { ids }
-- (Each quest's answer kept (FELL.per) until what the finder reads of it moves: its log line's count left and progress
-- (W.Held's short and progress, from its objectives), the map you are on (the finder answers with it), the quest data.
-- A kill credit moved every quest's answer again: twenty finder calls a credit with twenty held, now the credited one's)
local FELL = { key = nil, home = {}, data = nil, per = {}, pass = 0 }
local function FellHome(WL, mapID)
    local data = ns.QuestVersion and ns.QuestVersion() or 0
    local key = tostring(WL.version) .. ":" .. tostring(data)
    if FELL.key ~= key then
        FELL.key, FELL.home = key, {}
        if FELL.data ~= data then FELL.data, FELL.per = data, {} end
        local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") or 0
        local per, pass = FELL.per, FELL.pass + 1
        FELL.pass = pass
        local okH, held = pcall(WL.Held or function() return {} end)
        for _, h in ipairs(okH and type(held) == "table" and held or {}) do
            if h.id and not h.complete and not h.dungeon and ns.QuestFindMap then
                local was = per[h.id]
                if not (was and was.here == here and was.short == h.short and was.progress == h.progress) then
                    was = was or {}
                    per[h.id] = was
                    was.here, was.short, was.progress, was.home = here, h.short, h.progress, false
                    local ok, m, fell = pcall(ns.QuestFindMap, h.id)
                    if ok and fell == "turnin" and not (WL.DungeonQuestOf and WL.DungeonQuestOf(h.id)) then
                        local okZ, home = pcall(WL.HomeZone or function() end, h.id)
                        if okZ and home and home ~= m then was.home = home end
                    end
                end
                was.pass = pass
                if was.home then
                    local list = FELL.home[was.home] or {}
                    FELL.home[was.home] = list
                    list[#list + 1] = h.id
                end
            end
        end
        -- (a quest no longer held, done or a dungeon's: its answer goes)
        for id, was in pairs(per) do if was.pass ~= pass then per[id] = nil end end
    end
    return FELL.home[mapID]
end

-- the places with work on a map and the quests the log files under each. Ticks in the order of the quests' numbers:
-- the log's own order is by how near you are, and ink that moves as you walk is not paper
local function Places(mapID)
    local WL = ns.WorldLog
    if not (WL and WL.Groups and mapID) then return {} end
    -- (the first look's recorder, Lab/MarksDev.lua: nil without the dev copy, one test a part then)
    local R = ns.toldRec
    if R then R.In("the log's groups (W.Groups)") end
    local ok, g = pcall(WL.Groups, mapID)
    if R then R.Out() end
    if not (ok and type(g) == "table") then return {} end
    local out, by = {}, {}
    local function Place(name, x, y)
        name = Trim(name)
        local pl = by[name]
        if not pl then
            pl = { name = name, ids = { place = name }, x = x, y = y }
            by[name] = pl
            out[#out + 1] = pl
        end
        return pl
    end
    for _, grp in ipairs(g.groups or {}) do
        if grp.name and grp.name ~= SOMEWHERE then
            local pl = Place(grp.name, grp.x, grp.y)
            -- (the zone's own: quests spread over it, WorldLog.lua's place rule. Their ticks hang under the map's title)
            if grp.zone then pl.zone = true end
            for _, h in ipairs(grp.quests or {}) do pl.ids[#pl.ids + 1] = h.id end
        end
    end
    -- (a quest whose spots lie in no named area: under the named place nearest its spot, never without a tick. Red
    -- Leather Bandanas had none: the user, 30 Nov, "i cant find a tick for")
    local boxes
    for _, grp in ipairs(g.groups or {}) do
        if grp.name == SOMEWHERE then
            for _, h in ipairs(grp.quests or {}) do
                local x, y = h.sx or grp.x, h.sy or grp.y
                if x then
                    boxes = boxes or (ns.PlacesOn and ns.PlacesOn(mapID)) or {}
                    local best, bd
                    for _, p in ipairs(boxes) do
                        if p.source == "area" and p.name and p.x then
                            local d = ((p.x - x) * 1.5) ^ 2 + (p.y - y) ^ 2
                            if not bd or d < bd then best, bd = p, d end
                        end
                    end
                    if best then
                        local pl = Place(best.name, best.x, best.y)
                        pl.ids[#pl.ids + 1] = h.id
                    end
                end
                -- (no spot at all, but its words name a place on this map: under that place. The user, 5 Dec: "The
                -- quest 'The Cliffspring River'. Objective Cliffspring River sample. This doesnt even get a tick under
                -- the name 'cliffspring river'". Its title and objectives, every word of the place's name; the longest)
                local named
                if not x then
                    local texts = {}
                    local okA, asks = pcall(ns.QuestAsks or C_QuestLog.GetQuestObjectives, h.id)
                    for _, o in ipairs(okA and type(asks) == "table" and asks or {}) do
                        if type(o) == "table" and type(o.text) == "string" then texts[#texts + 1] = o.text:lower():gsub("'", "") end
                    end
                    local okT, title = pcall(C_QuestLog.GetTitleForQuestID or function() end, h.id)
                    if okT and type(title) == "string" then texts[#texts + 1] = title:lower():gsub("'", "") end
                    boxes = boxes or (ns.PlacesOn and ns.PlacesOn(mapID)) or {}
                    for _, p in ipairs(boxes) do
                        if p.source == "area" and p.name and p.x and not (named and #named.name >= #p.name) then
                            local want = Words(p.name)
                            for _, tx in ipairs(#want > 0 and texts or {}) do
                                local all = true
                                for _, w in ipairs(want) do
                                    if not tx:find(w, 1, true) then all = false break end
                                end
                                if all then named = p break end
                            end
                        end
                    end
                    -- (else the first place its giver's words send you to, As told's reader: the one the arrows and
                    -- rings were built on. The user: "this whole system started with arrows and rings based on what a
                    -- quest text actually named")
                    if not named and ns.ToldSaid then
                        local okS, said = pcall(ns.ToldSaid, h.id)
                        for _, t in ipairs(okS and type(said) == "table" and said or {}) do
                            for _, p in ipairs(t.place and boxes or {}) do
                                if p.source == "area" and p.x and p.name and Trim(p.name) == Trim(t.place) then named = p break end
                            end
                            if named then break end
                        end
                    end
                    if named then
                        local pl = Place(named.name, named.x, named.y)
                        pl.ids[#pl.ids + 1] = h.id
                    end
                end
                -- (never a quest whose work lies elsewhere: a dungeon's, or one the data files under another zone. With no
                -- spawn on a zone's map the log files it where it is handed in, so it was in that town's row. The user,
                -- 8 Dec, in Stormwind: "They dont need to show on the row for non-placenames quests in stormwind, they
                -- are not even done here, right". No home known: kept, as the Redridge quests of 5 Dec)
                if not x and not named and not Elsewhere(WL, h, mapID) then
                    -- (no spot at all: under the map's title with the zone's own. The marks run, 5 Dec: 5 of Redridge's
                    -- 19 and 2 of Westfall's had no tick anywhere)
                    local z
                    for _, pl in ipairs(out) do if pl.zone then z = pl break end end
                    if not z then
                        local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
                        z = Place(info and info.name or "?", 0.5, 0.5)
                        z.zone = true
                    end
                    z.ids[#z.ids + 1] = h.id
                end
            end
        end
    end
    -- (this zone's quests our data cannot place, filed by the log under the town that takes them in: in this row,
    -- FellHome. Once each, never one the log already put here)
    if R then R.In("quests filed home (FellHome)") end
    local fell = FellHome(WL, mapID)
    if R then R.Out() end
    if fell and #fell > 0 then
        local seen = {}
        for _, pl in ipairs(out) do for _, id in ipairs(pl.ids) do seen[id] = true end end
        for _, id in ipairs(fell) do
            if not seen[id] then
                local z
                for _, pl in ipairs(out) do if pl.zone then z = pl break end end
                if not z then
                    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
                    z = Place(info and info.name or "?", 0.5, 0.5)
                    z.zone = true
                end
                z.ids[#z.ids + 1] = id
                seen[id] = true
            end
        end
    end
    for _, pl in ipairs(out) do table.sort(pl.ids) end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end
ns.ToldBlendPlaces = Places

local held = {}       -- [questID] = true: in focus, or found on the map (the tracker's own states, QuestGround.lua's)
-- the quest picked in the panel (never one that only leads because you stand near)
local function Lead()
    local lead = ns.ToldLeadId and ns.ToldLeadId()
    if lead and ns.ToldLeadHow and ns.ToldLeadHow(lead) ~= "follows" then return lead end
end
local function Asked(into)
    local set = into or {}
    if into then for id in pairs(into) do into[id] = nil end end   -- (QuestGround's tick passes its own: no new set a look)
    local m = Marks()
    if ns.toldPointed then set[ns.toldPointed] = true end
    local lead = Lead()
    if lead then set[lead] = true end
    for id in pairs(m.kept) do set[id] = true end
    for id in pairs(m.lifted) do set[id] = true end
    if hover then
        for _, id in ipairs(hover.ids) do set[id] = true end
    end
    -- (a quest put in focus, or found on the map: asked for as the pick is. It showed its few spots and no hatching)
    for id in pairs(held) do held[id] = nil end
    if ns.QuestGroundHeld then pcall(ns.QuestGroundHeld, held) end
    for id in pairs(held) do set[id] = true end
    -- (clicked to rest with the pointer still on it: at rest, its preview waits for the pointer to leave and come back)
    for id in pairs(set) do
        if ns.ToldClickFresh(id) and not (m.kept[id] or m.lifted[id] or held[id] or id == lead) then set[id] = nil end
    end
    return set
end
-- A CLICK SHOWS ITS RESULT (the user, 2 Dec, Redridge: "A hover + 1 click on spot keeps the hatching look from hover,
-- while hovering, feels off. Click should give result."). A click that steps a quest's layer (its tracker icon, a
-- place's name or the ticks under the title) holds the pointer's preview off that quest until the pointer moves: As
-- told's ns.ToldPoint and the place pointer (ns.ToldBlendPoint) count each move in ns.toldPointSerial. On ns: the
-- chunk is at Lua's 200 locals
-- (where the pointer is, as one value: its moves counted, the quest and the place it is on)
function ns.ToldPointWhere()
    return (ns.toldPointSerial or 0) .. ":" .. tostring(ns.toldPointed) .. ":" .. hoverKey
end
function ns.ToldClickLatch(id)
    ns.toldClickLatch = ns.toldClickLatch or {}
    ns.toldClickLatch[id] = ns.ToldPointWhere()
end
function ns.ToldClickFresh(id)
    local l = ns.toldClickLatch
    local s = l and l[id]
    if not s then return false end
    if s == ns.ToldPointWhere() then return true end
    l[id] = nil
    return false
end
function ns.ToldBlendAsked(into)
    if BlendOn() then return Asked(into) end
end
-- HOW MUCH OF AN ASKED QUEST'S GROUND IS HATCHED. The user, 30 Nov late, of the busy-map sheet (four pinned on Westfall
-- were 3,330 pen pieces and a fifth pointed at got 32): "we can afford to bring forth a hovered/manually focused/picked
-- quest more than the others. So, a variant of C perhaps? ... The others dont need to vanish, but look at how spots
-- does it. We dont even need to show ALL the hatchings for that hover, just enough to cover where it spawns, and
-- enough on hover so i can tell it apart from nearby hatchings easily."
--   "hot"    pointed at now (the tracker, the log, a spot, a place's name): strokes of its own, and every other
--            hatching dimmed while the pointer rests, as the spots hush the others
--   "forth"  in focus, or found on the map: the others step back for it too, while nothing is pointed at
--   "stay"   kept by hand, or the picked quest. The ones that stay share their strokes evenly, so one more thins the
--            others and never leaves one with nothing
-- A hatching is all the quest's ground, always. (It was a patch a camp for a quest shown by its icon: dots do that
-- now, the user's rule of 1 Dec: "Hatching looks better than 1000 spots for 1 quest, but its hard to read many at the
-- same time.")
-- (after Asked(), which reads what is held)
local function How(id)
    if id == ns.toldPointed then return "hot" end
    if hover then
        for _, h in ipairs(hover.ids) do
            if h == id then return "hot" end
        end
    end
    if held[id] then return "forth" end
    return "stay"
end
-- a quest's objectives and their spots, as the spots draw them: { [id] = { by = { [objective] = points }, keys } }
local function QuestsOf(mapID)
    local quests = {}
    -- (asked with all false, as QuestGround.lua's dots and colours ask by default: QuestData keeps one answer by its key,
    -- and nil there is another key than false, so each whole look worked the shown map's spots out twice. The release
    -- review, 8 Dec; the same list, nil and false both leave out the givers' quests)
    local ok, list = pcall(ns.QuestGround or function() end, mapID, false)
    for _, q in ipairs(ok and type(list) == "table" and list or {}) do
        local by, keys = {}, {}
        for _, part in ipairs(q.parts or {}) do
            local k = part.item or part.what or "?"
            if not by[k] then
                by[k] = {}
                keys[#keys + 1] = k
            end
            for _, p in ipairs(part.points or {}) do by[k][#by[k] + 1] = p end
        end
        quests[q.id] = { by = by, keys = keys }
    end
    return quests
end
-- a quest's ground: on the map laid, else on the map you stand in (the tracker's icon is clicked with the map shut),
-- else on its own map: where its spots are, as "find on map" has it (QuestData.lua's QuestFindMap: of a quest with
-- spots on two maps, the one with most of them). So the one-dot rule and the icon's ladder answer the same wherever
-- you stand (the user, 7 Dec: "Why doest COllecting memories go tick>dot>hatching?": the icon clicked in Stormwind
-- found no ground, and stepped dots before hatching). here.own: [id] = its own map's quests, or false; per version
local here = {}
local function Ground(id)
    local q = LAID and LAID.quests and LAID.quests[id]
    if q then return q end
    if not (C_Map and C_Map.GetBestMapForUnit) then return nil end
    local map = C_Map.GetBestMapForUnit("player")
    local ver = ns.QuestVersion and ns.QuestVersion() or 0
    if map and (map ~= here.map or ver ~= here.ver) then here.map, here.ver, here.quests = map, ver, QuestsOf(map) end
    q = here.quests and here.quests[id]
    if q or not ns.QuestFindMap then return q end
    if here.ownVer ~= ver then here.ownVer, here.own, here.ownMaps = ver, {}, {} end
    local got = here.own[id]
    if got == nil then
        local ok, m = pcall(ns.QuestFindMap, id)
        m = ok and m or nil
        if m and m ~= map then
            here.ownMaps[m] = here.ownMaps[m] or QuestsOf(m)
            got = here.ownMaps[m]
        end
        here.own[id] = got or false
    end
    return got and got[id] or nil
end
-- has it a third layer: an objective with more spots than a few. nil: its ground is not known here
local function Hatches(id)
    local q = Ground(id)
    if not q then return nil end
    local at = FEW()
    if q.hatches == nil or q.hatchAt ~= at then
        q.hatches, q.hatchAt = false, at
        for _, k in ipairs(q.keys) do
            if #q.by[k] > FEW() then q.hatches = true break end
        end
    end
    return q.hatches
end
-- the layer a quest shows now: nil at rest, 2 its dots, 3 its hatching. (After Asked(), which reads what is held)
-- (a place's click keeps the layer it showed: lifted[id] = 2 or 3 since 2 Dec. Saved before, the place's name or true:
-- its dots, as it showed then)
function ns.ToldLiftLevel(v)
    if type(v) == "number" then return v end
    return v and 2 or nil
end
-- ONE LADDER FOR EVERY QUEST (the user, 3 Dec: "Yes i meant it like this"): the pointer on a quest's row, its icon, its
-- place's name or the title's ticks previews its DOTS, never its hatching; the icon's clicks go rest, dots, hatching,
-- rest (a quest that may not hatch: rest, dots, rest). Only the pointer on its dots or field ON THE MAP previews its
-- hatching, and a click there keeps it. A quest's own look is its dots, always (it was its hatching when its ground was
-- wide, the bench's blendWide: gone, no switch back). Kept for its callers
function ns.ToldNaturalLevel(id)
    return 2
end
-- ONE DOT IS NO LAYER (the user, 5 Dec, the Tower of Althalaxx: "Hover to unveil 1 dot shoulnt have even been able to
-- happen, because if it really was only 1 then it should have been an X"; "So either it shows more dots, or it goes
-- straight to hatching"). A quest whose dots would come out as one, every spot of its objectives with more than the X's
-- few lying within one dot's merge (QuestGround.lua's APART, 6 of its 96 by 64 cells) of their middle: a quest that
-- hatches shows its hatching where its dots would be (Level below); one that does not shows its spawns as dots
-- (QuestGround.lua). Cached on its ground
function ns.ToldBlendOneDot(id)
    local q = Ground(id)
    if not q then return false end
    local up = ns.ToldBlendXUpTo and ns.ToldBlendXUpTo() or 1
    if q.oneDot ~= nil and q.oneUp == up then return q.oneDot end
    local pts = {}
    for _, k in ipairs(q.keys or {}) do
        if #q.by[k] > up then for _, p in ipairs(q.by[k]) do pts[#pts + 1] = p end end
    end
    local one = #pts > 0
    if one then
        local mx, my = 0, 0
        for _, p in ipairs(pts) do mx, my = mx + p[1], my + p[2] end
        mx, my = mx / #pts, my / #pts
        for _, p in ipairs(pts) do
            local dx, dy = (p[1] - mx) * 96, (p[2] - my) * 64
            if dx * dx + dy * dy > 36 then one = false break end
        end
    end
    q.oneDot, q.oneUp = one, up
    return one
end
local function Level(id)
    local m = Marks()
    local top = Hatches(id) == false and 2 or 3
    local lv = m.kept[id] or ns.ToldLiftLevel(m.lifted[id])
    if lv and lv > top then lv = top end
    if held[id] then return top end
    -- (kept by hand: the pointer never changes its layer. It flipped as the pointer came and went: the user, 2 Dec,
    -- "Move mouse to trigger hover, back to hatching while hovered. Feels clunky". One exception, the user, 3 Dec:
    -- "hovering dots on map do [not] make them show hatching yet, I think they should"; "Hover previews, click
    -- confirms": the pointer ON THE MAP on its dots or its field previews its hatching, kept at dots or not. The
    -- tracker's icon, the place names and the title's ticks still never move a kept quest. Not straight after a
    -- click on the map put it back to dots, until the pointer has moved off it)
    if lv then
        if lv < top and id == ns.toldPointed and ns.QuestGroundUnderMouse and ns.QuestGroundUnderMouse()
           and not ns.ToldClickFresh(id) then return top end
        return (lv == 2 and top == 3 and ns.ToldBlendOneDot(id)) and 3 or lv
    end
    if ns.ToldClickFresh(id) then return nil end    -- (clicked to rest, the pointer not moved: no preview straight back)
    local pointed = id == ns.toldPointed
    -- (the pointer on its dots, its X or its hatching: QuestGround.lua's own hover)
    if pointed and ns.QuestGroundUnderMouse and ns.QuestGroundUnderMouse() then return top end
    local pre = pointed or id == Lead()
    if not pre and hover then
        for _, h in ipairs(hover.ids) do
            if h == id then pre = true break end
        end
    end
    if pre then lv = ns.ToldNaturalLevel(id) end
    return (lv == 2 and top == 3 and ns.ToldBlendOneDot(id)) and 3 or lv
end
function ns.ToldBlendLevel(id)
    if not BlendOn() then return nil end
    for k in pairs(held) do held[k] = nil end
    if ns.QuestGroundHeld then pcall(ns.QuestGroundHeld, held) end
    return Level(id)
end
-- the layer a quest is KEPT at, by hand: for its mark by the tracker's icon
local function KeptLevel(id)
    local m = Marks()
    local lv = m.kept[id] or ns.ToldLiftLevel(m.lifted[id])
    if lv == 3 and Hatches(id) == false then lv = 2 end
    -- (one dot is no layer: its mark says hatching, as the map shows it. The user, 5 Dec: "Tower quest icon clicked,
    -- shows dot, but map shows hatching")
    if lv == 2 and Hatches(id) ~= false and ns.ToldBlendOneDot(id) then lv = 3 end
    return lv
end
-- the camps an objective shows as dots at most (QuestGround.lua's Cropped; RULE.dots, 4 as shipped). nil: the
-- Lab's marks are off. A quest on dots shows every one of them (the user, 6 Dec: "Shouldnt we show a dot at every camp,
-- seeing as its not the rest-state anymore?"): no cap a quest, no fewer when crowded
function ns.ToldBlendDots()
    if not BlendOn() then return end
    return RULE.dots
end
-- how far the other quests' dots step back while one is pointed at or in focus (the spots' own hush is 0.33)
function ns.ToldBlendHush() if BlendOn() then return RULE.hush / 100 end end
-- what the spots depend on (QuestGround.lua's signature), and what the pen's layer depends on (As told's)
function ns.ToldBlendKey()
    if not BlendOn() then return "" end
    local ids = {}
    for id in pairs(Asked()) do ids[#ids + 1] = id end
    table.sort(ids)
    -- (k: kept by hand. A click on a tick or a name the pointer previews keeps the layer it showed, so the key did not
    -- move and its tick stayed till the pointer left: the user, 6 Dec, "It does dissapear after a click, but it waits
    -- untill the mouse is moved away from it". A kept quest's tick goes, KEEP.TickGone)
    local m = Marks()
    for i, id in ipairs(ids) do ids[i] = id .. How(id):sub(1, 1) .. (Level(id) or 0) .. ((m.kept[id] or m.lifted[id]) and "k" or "") end
    return table.concat(ids, ",") .. "h:" .. ns.ToldBlendDots() .. ":" .. RULE.hush
        .. ":" .. RULE.dim .. ":" .. ns.ToldBlendHatchAt() .. ":" .. ns.ToldBlendXUpTo()
end
-- what the directions depend on beside the quests: the paint (only what is WALKED: the pencil's key also counts what
-- is sighted, which moves all the time and covers no arrow), the whisper of colour and the head's size
function ns.ToldBlendWayKey(mapID)
    local key = mapID and ns.PencilSeenKey and ns.PencilSeenKey(mapID) or ""
    local a, b = tostring(key):match("^(%d+|[^|]*|%d+)|%d+|(.*)$")
    return (a and (a .. "|" .. b) or tostring(key)) .. ":" .. RULE.wayHue .. ":" .. RULE.wayHead .. ":" .. PENMEMO.lateN
end
function ns.ToldBlendDrawKey()
    if not BlendOn() then return "" end
    return ns.ToldBlendKey() .. ":" .. RULE.hue .. ":" .. tostring(ns.QuestVersion and ns.QuestVersion() or 0)
        .. ":" .. ns.ToldBlendWayKey(LAID and LAID.mapID) .. (ns.ToldUnderDungeon() and ":d" or "")
        .. ":c" .. tostring(ns.ToldBlendCreditKey and ns.ToldBlendCreditKey() or 0)      -- (E: a count rose)
        .. ":g" .. ns.ToldGlowKey() .. ":" .. PENMEMO.askN      -- (a first look's parts left for later: PENMEMO.Later)
end

-- is a quest ready to hand in as the TRACKER shows it (its "?"): the game's flag (As told's rule), or ready as the quest
-- data reads the log (a delivery, nothing to count: ready from the start; an explore quest), or every thing it asks
-- finished before the flag is read (Lab/OneLog.lua's TrackerDone). A ready quest has no mark by its icon and its icon's
-- click is not ours. The user, 7 Dec, the second report: "completed quests keep their tracker icon, white. They are
-- also able to be clicked to cycle them, white." (The 6 Dec mend asked As told's rule alone, which calls a delivery
-- never complete: tools/done_mark_check.lua)
function ns.ToldTrackerReady(id, quest)
    if not id then return false end
    if quest and quest.complete then return true end
    if ns.ToldComplete then
        local ok, v = pcall(ns.ToldComplete, id)
        if ok and v then return true end
    end
    if ns.QuestLogState then
        local ok, s = pcall(ns.QuestLogState)
        if ok and type(s) == "table" and s[id] and s[id].complete then return true end
    end
    if ns.TrackerDone then
        local ok, v = pcall(ns.TrackerDone, { id = id })
        if ok and v then return true end
    end
    return false
end
-- a click on a quest's icon in the tracker (Tracker.lua's row): rest, its dots (what the pointer showed), its hatching
-- (where it may hatch), rest: ONE LADDER (the user, 3 Dec). The user, 2 Dec: a click "locks in the hover". nil: not ours
-- (nor on a quest ready to hand in: the row's own click then)
function ns.ToldIconClick(id)
    if not (BlendOn() and id) or ns.ToldTrackerReady(id) then return nil end
    local m = Marks()
    local cur = m.kept[id] or ns.ToldLiftLevel(m.lifted[id])
    local nat = ns.ToldNaturalLevel(id)
    local other = nat == 3 and 2 or (Hatches(id) ~= false and 3 or nil)
    -- (one dot is no layer: rest, its hatching, rest. Its dots step showed its hatching and the next click the same:
    -- the user, 5 Dec, "1 more click, same look")
    if Hatches(id) ~= false and ns.ToldBlendOneDot(id) then nat, other = 3, nil end
    if cur and nat == 3 and not other then cur = 3 end
    m.lifted[id] = nil
    if not cur then
        m.kept[id] = nat
    elseif cur == nat and other then
        m.kept[id] = other
    else
        m.kept[id] = nil
        ns.ToldClickLatch(id)       -- (to rest with the pointer on it: its preview waits till the pointer has moved)
    end
    Soon()
    if ns.ToldPinMarksNow then ns.ToldPinMarksNow() end      -- (its mark by the tracker's icon: below)
    return true
end
-- a right click on that icon: back to rest. nil: at rest already, and the row's own menu opens as ever
function ns.ToldIconRest(id)
    if not (BlendOn() and id) or ns.ToldTrackerReady(id) then return nil end
    local m = Marks()
    if not (m.kept[id] or m.lifted[id]) then return nil end
    m.kept[id], m.lifted[id] = nil, nil
    ns.ToldClickLatch(id)
    Soon()
    if ns.ToldPinMarksNow then ns.ToldPinMarksNow() end
    return true
end
-- every quest back to rest (kept states pile up over a week: the row's menu has it while any is kept)
function ns.ToldBlendAnyKept()
    if not BlendOn() then return false end
    local m = Marks()
    return (next(m.kept) or next(m.lifted)) and true or false
end
function ns.ToldBlendRestAll()
    local m = Marks()
    for id in pairs(m.kept) do m.kept[id] = nil end
    for id in pairs(m.lifted) do m.lifted[id] = nil end
    Soon()
    if ns.ToldPinMarksNow then ns.ToldPinMarksNow() end
end
-- a click on a place's name, or on one of its ticks (As told's click on the map; the ticks under the map's title): THE
-- CLICKS AS ONE LADDER (the user, 6 Dec, while questing: "Maybe clicking a layer up in the marks should stay consistent
-- ... when you click a name with a tick, you get the next layer only"; and of quests at different layers: "Step them up,
-- lining up at highest and going to rest together"). Every quest pointed at (a name: all its quests; a tick: its own)
-- steps up one layer, each stopping at its own top (dots for a quest that never hatches; hatching for one whose dots
-- are one dot); when none can go higher, the next click rests them all together. One kept by its tracker icon steps
-- with the rest. (Before 6 Dec it was on and off, a place's click remembering the picks it put to rest; before that,
-- 1 Dec, it picked the place's quests in the panel one by one.) false: no place under the pointer, the click is the map's
function ns.ToldBlendPlaceClick()
    if not (BlendOn() and hover) then return false end
    local m = Marks()
    local function Top(id)
        if Hatches(id) == false then return 2 end
        return 3
    end
    local function Cur(id)
        local top = Top(id)
        local lv = m.kept[id] or ns.ToldLiftLevel(m.lifted[id]) or 1
        if lv > top then lv = top end
        if lv == 2 and top == 3 and ns.ToldBlendOneDot(id) then lv = 3 end     -- (one dot is no layer)
        return lv
    end
    local all = true
    for _, id in ipairs(hover.ids) do
        if Cur(id) < Top(id) then all = false break end
    end
    for _, id in ipairs(hover.ids) do
        m.lifted[id] = nil
        if all then
            m.kept[id] = nil
            ns.ToldClickLatch(id)       -- (every one: no preview straight back while the pointer stays on the name)
        else
            local nx = math.min(Top(id), Cur(id) + 1)
            if nx == 2 and Top(id) == 3 and ns.ToldBlendOneDot(id) then nx = 3 end
            m.kept[id] = nx
        end
    end
    Soon()
    if ns.ToldPinMarksNow then ns.ToldPinMarksNow() end
    return true
end
-- the right click on a place's name or one of its ticks (Controls.lua's ns.MapRightClick asks this first: "Right-click a
-- thing: its menu"): the glass menu, its quests in the quest log. The user, 6 Dec: "hovering "our names" gives a tooltip,
-- this promises a rightclick, but it doesnt have one. I think we should do left click ups the layer, right click "show
-- quest(s) in log" menu". false: no place under the pointer
function ns.ToldBlendPlaceMenu()
    if not (BlendOn() and hover and hover.ids and hover.ids[1] and ns.QuillMenu) then return false end
    local ids, name = hover.ids, hover.name
    local items = {}
    local function Title(id)
        local ok, t = pcall(C_QuestLog and C_QuestLog.GetTitleForQuestID or function() end, id)
        return ok and type(t) == "string" and t ~= "" and t or ("Quest " .. id)
    end
    -- (each quest by its name, opening it in the log; the user, 6 Dec, with a shot of the menu: 'remove "show them in the
    -- log" keep the qnames individually')
    for _, id in ipairs(ids) do
        items[#items + 1] = { Title(id), function() if ns.OneLogOpen then pcall(ns.OneLogOpen, id) end end }
    end
    ns.QuillMenu(items)
    return true
end
-- HOVER PREVIEWS, CLICK CONFIRMS (the user, 3 Dec: "Hovering a dot should show the hatching, and clicking that dot should
-- then pin the hatching"): a left click on a quest's dot or its field on the map (As told's click on the map, after a
-- place's name, which wins) keeps it at its hatching, as its tracker icon keeps it; a click on one kept at its hatching
-- puts it back to its dots (the click undoes itself, as a place's second click does: the coordinator's choice, not the
-- user's words). false: no quest under the pointer, or one with no hatching: the click stays the map's
function ns.ToldBlendDotClick()
    if not BlendOn() then return false end
    local id = ns.toldPointed
    if not (id and ns.QuestGroundUnderMouse and ns.QuestGroundUnderMouse()) then return false end
    -- (THE CLICKS AS ONE LADDER on the map too, 6 Dec: an X steps as a dot does, the user, "Yes, X has to step too"; the
    -- pointer previews the quest's top layer, a click keeps it, the next rests it, as the top of a name's ladder does.
    -- Its log is the right click's. Before: hatching back to dots, and an X's click opened the quest)
    local m = Marks()
    local top = Hatches(id) == false and 2 or 3
    local cur = m.kept[id] or ns.ToldLiftLevel(m.lifted[id])
    if cur and cur > top then cur = top end
    if cur == 2 and top == 3 and ns.ToldBlendOneDot(id) then cur = 3 end
    m.lifted[id] = nil
    if cur and cur >= top then
        m.kept[id] = nil
        ns.ToldClickLatch(id)       -- (the pointer still on it: no preview straight back)
    else
        m.kept[id] = top
    end
    Soon()
    if ns.ToldPinMarksNow then ns.ToldPinMarksNow() end
    return true
end
-- the painter's name the pointer is on, and its quests' ids (QuestGround.lua's click: a name's click opens no quest of
-- ground's own choosing; the user, 3 Dec: "That seems random, it can have multiple quests there"). nil: no name there
function ns.ToldBlendPlacePointed()
    if not (BlendOn() and hover) then return nil end
    return hover.name, hover.ids
end
-- (a quest handed in or abandoned takes its kept layer with it)
if CreateFrame then
    local f = CreateFrame("Frame")
    if f.RegisterEvent and pcall(f.RegisterEvent, f, "QUEST_REMOVED") then
        f:SetScript("OnEvent", function(_, _, id)
            local m = Marks()
            if id and (m.kept[id] or m.lifted[id]) then
                m.kept[id], m.lifted[id] = nil, nil
                if ns.ToldPinMarksNow then pcall(ns.ToldPinMarksNow) end
            end
        end)
    end
end

-- Quests that were only pretended (the test bench's Lab/QuestPretend.lua, 2 Dec) leave nothing saved: their kept
-- layer, their way and its spent mark go when the pretend goes off, since QUEST_REMOVED never fires for them. A quest
-- of the list you really carry keeps what is yours. ids: a list, or a set { [id] = true }
function ns.ToldBlendForget(ids)
    if type(ids) ~= "table" then return end
    local m, any = Marks(), false
    local db = WaymarkCharDB
    local function Drop(id)
        if type(id) ~= "number" then return end
        local real = false
        if C_QuestLog and C_QuestLog.IsOnQuest then
            local ok, on = pcall(C_QuestLog.IsOnQuest, id)
            real = ok and on and true or false
        end
        if real then return end
        if m.kept[id] or m.lifted[id] then m.kept[id], m.lifted[id], any = nil, nil, true end
        if db and db.toldWays then db.toldWays[id] = nil end
        if db and db.toldSpent then db.toldSpent[id] = nil end
        if db and db.toldCredit then db.toldCredit[id] = nil end      -- (E's credits)
    end
    for k, v in pairs(ids) do Drop(v == true and k or v) end
    if any then
        Soon()
        if ns.ToldPinMarksNow then pcall(ns.ToldPinMarksNow) end
    end
end

-- is the pointer on this icon (a texture of a tracker row), with a little room round it
function ns.ToldOverIcon(icon)
    if not (icon and icon.GetLeft and GetCursorPosition) then return false end
    local l, r, t, b = icon:GetLeft(), icon:GetRight(), icon:GetTop(), icon:GetBottom()
    if not (l and r and t and b) then return false end
    local owner = icon.GetParent and icon:GetParent()
    local s = (icon.GetEffectiveScale and icon:GetEffectiveScale()) or (owner and owner:GetEffectiveScale()) or 1
    local x, y = GetCursorPosition()
    x, y = x / s, y / s
    return x >= l - 3 and x <= r + 3 and y >= b - 3 and y <= t + 3
end

-- (QuestGround.lua still says what it left undotted; the pen hatches from the quest's whole list itself, below)
function ns.ToldBlendGrounds() end

-- the painter's letters show in the art as it is seen now: the paint, or the sighted land's sketch. Never asks for a
-- lift (Stands does): on blank paper the name is ours to write
local function HisShows(mapID, r, name)
    -- (the pencil on: its squares say, any column of his letters shown; half shown, his lifted name is laid whole over it,
    -- PaintedNames.lua. ns.ToldHisMask, 7 Dec: Moonbrook explored by the game, his letters not drawn, no name)
    local m = ns.ToldHisMask(mapID, name)
    if m then return m:find("1", 1, true) and true or false end
    if not ns.IsUnexploredAt or Revealed(mapID) then return true end
    local x, y = (r[1] + r[2]) / 2, r[3]
    local ok, blank = pcall(ns.IsUnexploredAt, mapID, x, y)
    if not (ok and blank == true) then return true end
    if ns.SightLandSeen then
        local oks, firm = pcall(ns.SightLandSeen, mapID, x, y)
        if oks and (tonumber(firm) or 0) > 0 then return true end
    end
    return false
end

-- what is drawn under (x, y), 0-1 of the map: the whole list of quests of the smallest thing there (a place's ids
-- carry its name in .place), or nil
function ns.ToldHitQuestsAt(mapID, x, y)
    local list = mapID and ns.toldHits and ns.toldHits[mapID]
    if not list then return nil end
    local px, py = x * 1002, y * 668
    local best, ba
    for _, h in ipairs(list) do
        local dx, dy = px - h[2], py - h[3]
        if h[6] ~= 0 then
            local c, s = math.cos(-h[6]), math.sin(-h[6])
            dx, dy = dx * c - dy * s, dx * s + dy * c
        end
        if math.abs(dx) <= h[4] and math.abs(dy) <= h[5] and (not ba or h[4] * h[5] < ba) then best, ba = h[1], h[4] * h[5] end
    end
    return best
end

-- the small tooltip of a place pointed at: each quest there by its tick's colour, and what it still asks
local function Tip(host, mapID)
    if not (hover and host and GameTooltip) then return end
    if GameTooltip:IsShown() and GameTooltip:GetOwner() ~= host then      -- (a pin's or a spot's own: theirs)
        if ns.OneLogQuestTipHide then pcall(ns.OneLogQuestTipHide) end
        return
    end
    local cols = ns.QuestGroundColours and ns.QuestGroundColours(mapID) or {}
    -- (the tooltip in the log's own look, the log session's, Lab/OneLog.lua: a frame of ours in the panel's glass. The
    -- user, 30 Nov, to that session: "Lets try to make a onelog inspired tooltip. Clean, quiet, informative. Fallback is
    -- our old tooltip for hovering quests." It answers false with One log off: the game's tooltip below, as before)
    if ns.OneLogQuestTip then
        local ok, done = pcall(ns.OneLogQuestTip, host, hover.name, hover.ids, cols, mapID)   -- (mapID: for the zone's light in its glass, the log session's line, 30 Nov)
        if ok and done then
            if GameTooltip:IsShown() and GameTooltip:GetOwner() == host then GameTooltip:Hide() end
            tipHost = host
            return
        end
    end
    if ns.OneLogQuestTipHide then pcall(ns.OneLogQuestTipHide) end
    GameTooltip:SetOwner(host, "ANCHOR_CURSOR_RIGHT", 12, 12)
    GameTooltip:AddLine(hover.name, 0.93, 0.86, 0.68)
    for _, id in ipairs(hover.ids) do
        local c = cols[id] or { 0.5, 0.4, 0.3 }
        local title = (ns.WorldLog and ns.WorldLog.Title and ns.WorldLog.Title(id)) or ("Quest " .. id)
        GameTooltip:AddLine(("|TInterface\\Buttons\\WHITE8X8:11:3:0:0:8:8:0:8:0:8:%d:%d:%d|t %s"):format(
            math.floor(c[1] * 255), math.floor(c[2] * 255), math.floor(c[3] * 255), title), 1, 0.82, 0)
        local ok, list = pcall(ns.QuestAsks or function() end, id)
        for _, o in ipairs(ok and type(list) == "table" and list or {}) do
            if type(o) == "table" and o.text and o.text ~= "" and not o.finished then
                GameTooltip:AddLine("     " .. o.text, 1, 1, 1)
            end
        end
    end
    GameTooltip:Show()
    tipHost = host
end
-- The pointer on the map (As told's ticker): list is ns.ToldHitQuestsAt's. Returns the quest a click would pick: the
-- place's first, or the one after the picked one; on the last, the picked one itself (a click lets go)
function ns.ToldBlendPoint(list, host, mapID)
    if list and not list.place then list = nil end
    -- (the pointer on the tick row: the zone's own quests, as a place's are under its name)
    -- (the row is over the map: the pointer on it is the row's, whatever name lies under it)
    if TITLE.over and TITLE.ids and TITLE.frame and TITLE.frame:IsVisible() then
        -- (one tick: that quest alone, a list of one kept for it so the pointer's key holds still; the row's diamond,
        -- over 0: every quest of the row, as a place's name is for its quests)
        local id = TITLE.ids[TITLE.over]
        if TITLE.over == 0 then
            list = TITLE.ids
        elseif id then
            TITLE.one = TITLE.one or {}
            local one = TITLE.one[id]
            if not one then one = { place = TITLE.ids.place, id } TITLE.one[id] = one end
            list = one
        end
    end
    local key = list and (list.place .. ":" .. table.concat(list, ",")) or ""
    if key ~= hoverKey then
        hoverKey = key
        ns.toldPointSerial = (ns.toldPointSerial or 0) + 1     -- (the pointer moved: a click's hold on its preview ends)
        hover = list and { name = list.place, ids = list } or nil
        if ns.TrackerPanelHover then pcall(ns.TrackerPanelHover, hover and #hover.ids == 1 and hover.ids[1] or nil) end
        if hover then
            pcall(Tip, host, mapID)
        else
            -- (whichever tooltip was up for the place: the log's look, or the game's)
            if ns.OneLogQuestTipHide then pcall(ns.OneLogQuestTipHide) end
            if tipHost and GameTooltip and GameTooltip:GetOwner() == tipHost then GameTooltip:Hide() end
            tipHost = nil
        end
        Soon()
    end
    if not hover then return nil end
    local lead = ns.ToldLeadId and ns.ToldLeadId()
    local at
    if lead and ns.ToldLeadHow and ns.ToldLeadHow(lead) ~= "follows" then
        for i, id in ipairs(hover.ids) do
            if id == lead then at = i end
        end
    end
    if not at then return hover.ids[1] end
    return hover.ids[at + 1] or hover.ids[at]
end

-- (how far from a spawn its hatching lies: ns.ToldBlendHatchReach, with the field's own reach, KEEP.FIELD below)

-- the painter's drawings on a map, art pixels (Lab/Data/PaintedHouses.lua): a tick laid on one is lost in it
local drawings = {}
local function Drawings(mapID)
    local d = drawings[mapID]
    if d then return d end
    d = {}
    local list = ns.PaintedHouses and ns.PaintedHouses[mapID]
    for i = 1, list and #list or 0, 6 do
        d[#d + 1] = { list[i] * 1002 - 1.5, list[i + 1] * 668 - 1.5, list[i + 2] * 1002 + 1.5, list[i + 3] * 668 + 1.5 }
    end
    drawings[mapID] = d
    return d
end

local TICK = { gap = 6.0, top = 3.0, len = 10.0, lean = 1.4, most = 8, inset = 4 }
-- (a heavier tick is a wider PEN, asked of PenAt: a stroke's own weight, PenStroke's k, never goes past the pen's width,
-- and a bake stretched to be wider blurs. See PenAt's "wide")
local WIDE = { core = 1.8, edge = 3.1, coreOn = 2.1, edgeOn = 3.5 }
-- The tracker: a pinned quest's mark by its icon: the map's own tick, the tally's one stroke in the quest's colour on a
-- dark edge, left of the icon. The same whether the quest is the picked one or not: the user, 30 Nov, "i want them to
-- function independently ... having my panel-pick not affect those that i pinned, either if they are picked or not".
-- Of the two tried in game that day (mockups/told-marks/tracker-glow.jpg, D and F): "No to the halo, yes to the tick."
-- The halo (a soft ring of light round the icon) is gone, its art and its frame with it. The dark edge is for a tracker
-- with no glass behind it: a thin stroke of colour alone was lost on Westfall's orange ground (the user's shot).
-- Laid after the tracker's own line (ns.TrackerLineMore, OneLog.lua, wrapped below: that file is not touched), and
-- again by itself when a pin or the map's colours change.
local PIN = { tally = (ns.ONELOG_MEDIA or (ns.MEDIA .. "OneLog\\")) .. "Tally", dot = ns.MEDIA .. "InkDot" }
local pinRows = setmetatable({}, { __mode = "k" })     -- the tracker's quest rows seen: [row] = quest id
local pinCols, pinSig = nil, 0                         -- the shown map's colours, as the blend last drew them
local hereCols, hereMap, hereVer

-- a quest's colour for the tracker: its spots' on the map shown, else on the map you stand in; raised until its
-- strongest part is full (the palette is dark on purpose, to stand on parchment; on the tracker's dark glass a dark
-- colour is lost). No colour anywhere: nil, and no mark (PinMark). It was a pale ink, white on the glass: the user, 8 Dec,
-- in Stormwind, "A quests who's objectives is not in the zone I am in, while viewing the zone I'm in, still shows white
-- marks". The kept layer stays saved; the mark comes back where the quest has a colour
local function PinColour(id)
    local c = pinCols and pinCols[id]
    if not c and ns.QuestGroundColours and C_Map and C_Map.GetBestMapForUnit then
        local here = C_Map.GetBestMapForUnit("player")
        local ver = ns.QuestVersion and ns.QuestVersion() or 0
        if here and (here ~= hereMap or ver ~= hereVer) then
            local ok, cols = pcall(ns.QuestGroundColours, here)
            hereCols, hereMap, hereVer = ok and cols or nil, here, ver
        end
        c = hereCols and hereCols[id]
    end
    if not c then return nil end
    local m = math.max(c[1], c[2], c[3], 0.01)
    return c[1] / m, c[2] / m, c[3] / m
end

local function PinMark(row, kind, quest)
    if not (row and row.icon) then return end
    local id = kind == "quest" and quest and quest.id or nil
    pinRows[row] = id
    local lv = id and BlendOn() and row.icon:IsShown() and KeptLevel(id) or nil
    -- (a completed quest has no quest marks, on the map or here: its kept layer stayed beside the icon, grey for want of
    -- a colour. The user, 6 Dec, with a shot of Cleansing of the Infected done: "A complete quest keeps the marks on the
    -- tracker, without color. What this intended?" Ready as the tracker shows it, ns.ToldTrackerReady: the 7 Dec report)
    if lv and ns.ToldTrackerReady(id, quest) then lv = nil end
    -- (no colour on the map shown nor where you stand: nothing of it on either, so no mark. The mark lies over the line,
    -- left of the icon, and moves nothing: hidden, it leaves no gap. The icon's clicks are the row's, Tracker.lua's)
    local r, g, b
    if lv then r, g, b = PinColour(id) end
    local on = lv and r and true or false
    local tick, edge = row.toldPinTick, row.toldPinEdge
    if not on then
        if tick then tick:Hide() end
        if edge then edge:Hide() end
        return
    end
    -- (the icon's size and its picture's middle, as the gold glow takes them: a glyph cut out of its square by its
    -- square's size, one set to the "?" by that size; the middle is Lab/OneLog.lua's own measure)
    local icon, spec = row.icon, row.iconSpec
    local iw = icon:GetWidth() or 14
    local w = iw
    if type(spec) == "table" and spec.h then w = (icon:GetHeight() or w) / spec.h end
    if row.oneFit and row.oneFit.on and row.oneFit.s then w = row.oneFit.s end
    local mid = ns.OneLogIconMiddle and ns.OneLogIconMiddle(spec) or nil
    local dx, dy = mid and mid[1] * iw or 0, mid and -mid[2] * iw or 0
    if not tick then
        edge = row:CreateTexture(nil, "ARTWORK", nil, 1)
        tick = row:CreateTexture(nil, "ARTWORK", nil, 2)
        row.toldPinEdge, row.toldPinTick = edge, tick
        for _, t in ipairs({ edge, tick }) do t:SetBlendMode("BLEND") end
    end
    -- (the mark says the layer, in the map's own signs: a dot for dots, three leaning strokes for hatching. It was the
    -- tally's one upright stroke for a quest shown; upright is the tick's now, and a tick is a quest at rest)
    local h = w
    local x = dx - w * 0.5 - 1
    tick:SetVertexColor(r * 0.9 + 0.1, g * 0.9 + 0.1, b * 0.9 + 0.1, 1)
    edge:SetVertexColor(0.07, 0.05, 0.03, 0.85)
    tick:ClearAllPoints()
    edge:ClearAllPoints()
    if lv == 3 then
        -- (the tally's three strokes, cut to their ink and leaned as a hatching leans)
        for _, t in ipairs({ edge, tick }) do
            t:SetTexture(PIN.tally)
            t:SetTexCoord(67 / 256, 88 / 256, 0, 1)
            if t.SetRotation then t:SetRotation(math.rad(-38)) end
        end
        tick:SetSize(h * 21 / 32 * 0.85, h * 0.85)
        edge:SetSize(h * 21 / 32 * 0.85 + 2, h * 0.85 + 2)
        tick:SetPoint("RIGHT", icon, "CENTER", x + 1, dy)
    else
        for _, t in ipairs({ edge, tick }) do
            t:SetTexture(PIN.dot)
            t:SetTexCoord(0, 1, 0, 1)
            if t.SetRotation then t:SetRotation(0) end
        end
        tick:SetSize(h * 0.5, h * 0.5)
        edge:SetSize(h * 0.5 + 3, h * 0.5 + 3)
        tick:SetPoint("RIGHT", icon, "CENTER", x, dy)
    end
    edge:SetPoint("CENTER", tick, "CENTER", 0, 0)
    edge:Show()
    tick:Show()
end

-- every quest row seen, laid again: a pin put on or taken off, the look changed, the map's colours changed
function ns.ToldPinMarksNow()
    for row, id in pairs(pinRows) do pcall(PinMark, row, "quest", { id = id }) end
    if TITLE.State then pcall(TITLE.State) end
end
function ns.ToldBlendPinned(id) return KeptLevel(id) and true or false end
function ns.ToldBlendKept(id) return KeptLevel(id) end      -- (2 its dots, 3 its hatching, nil at rest: for the checks)

if ns.TrackerLineMore then
    local more = ns.TrackerLineMore
    ns.TrackerLineMore = function(row, kind, quest, extra)
        local a, b = more(row, kind, quest, extra)
        pcall(PinMark, row, kind, quest)
        return a, b
    end
end

-- (the map shown gives the colours: when it turns to another zone, or a quest's colour there changes, the tracker's
-- marks follow)
local function PinColours(cols)
    pinCols = cols
    local sig = 0
    local m = Marks()
    for _, set in ipairs({ m.kept, m.lifted }) do
        for id in pairs(set) do
            local c = cols[id]
            sig = sig + id * (c and (1 + c[1] * 7 + c[2] * 13 + c[3] * 29) or 1)
        end
    end
    if sig ~= pinSig then
        pinSig = sig
        ns.ToldPinMarksNow()
    end
end

-- An asked quest's hatching, kept. It is laid once on a frame of its own and after that shown or hidden whole: one
-- call, where it was up to 700 pen pieces laid anew (some twelve calls a piece) every time the pointer came to rest on
-- its title, and as many put away when it left. The user, 30 Nov: "Hovering quest titles lags me". Measured offline
-- (luajit -joff tools/told_blend_check.lua time): 0.9 ms a look at rest, 5 ms and 900 pieces with the hops' 130 spots
-- pointed at, kept or not: the cost was the laying, not the working out. A frame is laid again only when what it shows
-- would differ (its key: the map, its size, the pen, the colour, the spots, the names it keeps off).
-- (It did NOT end the lag in game: the user, later that day, "lag is still bad whenever i hover something". Kept
-- because it does what was measured; the lag's cause is not known, desk/cards/hovering-a-quest-lags.md)
local KEEP = { most = 32, list = {}, serial = 0, stamp = 0, ms = 3 }
-- is a quest's tick away (THE CLICKS AS ONE LADDER: a tick is the rest layer only; raised to its dots or hatching by a
-- click, its icon, the panel's pick or its focus, the place's underline says a layer is up there and the tick goes. The
-- user: "if we let the ticks go when layer 2 or 3 is showing, we have the underline to show a layer is hightened there,
-- and then where the quest is"). Not for the pointer's passing preview: a tick that went under the pointer would come
-- back as it left, and flicker
function KEEP.TickGone(id)
    local m = Marks()
    local lv = m.kept[id] or ns.ToldLiftLevel(m.lifted[id])
    return (lv and lv >= 2) or held[id] or id == Lead() or false
end
function KEEP.Level(h)
    local lv = h.host.GetFrameLevel and h.host:GetFrameLevel()
    -- (our own: a kept frame of the blend's, at the level of the pen's own frame it is a child of)
    if lv and h.frame.SetFrameLevel and h.frame:GetFrameLevel() ~= lv then h.frame:SetFrameLevel(lv) end
end
-- a kept frame on this host for one thing (a quest's hatching, its heavier tick, a place's underline, the directions),
-- and whether it is laid as wanted already. kind: what its pieces are, as the pen's pools say it
-- (THE HITCH, 7 Dec: a quest's hatching and the small pieces, ticks, underlines, directions, took frames from one shared
-- 32, so pointing along a full log handed a hatching's frame to a tick and laid the hatching anew at the next point,
-- 7 of them a pass over Westfall's quests, with new pieces each time. Each keeps its own now: the fields their 32, the
-- rest theirs)
-- (shape: a field's key without the map's size. Its own frame laid for the same shape at another size keeps its pieces,
-- their shows and colours: only their places move, KEEP.FieldPlace. The third value says so)
function KEEP.Take(host, id, key, kind, shape)
    local same, spare, n = nil, nil, 0
    local field = kind == "field"
    for _, h in ipairs(KEEP.list) do
        if h.host == host and (h.isField == true) == field then
            n = n + 1
            if h.key == key then
                h.serial = KEEP.serial
                KEEP.Level(h)
                h.frame:Show()
                return h, true
            end
            if h.serial ~= KEEP.serial then
                if h.id == id then
                    same = h                                    -- (its own, laid for another size or colour)
                elseif not spare or h.serial < spare.serial then
                    spare = h                                   -- (the one longest out of use)
                end
            end
        end
    end
    local h = same or (n >= KEEP.most and spare) or nil
    if not h then
        local f = CreateFrame("Frame", nil, host)
        f:SetAllPoints(host)
        if f.EnableMouse then f:EnableMouse(false) end
        h = { host = host, frame = f, pool = { quads = {}, used = 0, kind = "ring" }, isField = field }
        KEEP.list[#KEEP.list + 1] = h
    end
    local place = shape ~= nil and h == same and h.field ~= nil and h.field.shape == shape
    h.id, h.key, h.serial, h.count, h.job = id, key, KEEP.serial, 0, nil
    if h.field and not place then KEEP.FieldLook(h, nil) end      -- (a frame taken over from a field: its quads out of sight)
    if h.frame.SetAlpha then h.frame:SetAlpha(1) end      -- (a frame taken over from a hatching that had stepped back)
    h.pool.kind = kind or "ring"
    if h.frame.SetScript then h.frame:SetScript("OnUpdate", nil) end
    KEEP.Level(h)
    h.frame:Show()
    return h, false, place
end
-- is a kept frame laid with this key (Ask's Room: a first look lays nothing new in its own frame)
function KEEP.Has(host, key, field)
    for _, h in ipairs(KEEP.list) do
        if h.host == host and (h.isField == true) == (field == true) and h.key == key then return true end
    end
    return false
end
-- every kept frame this look did not ask for: out of sight, still laid
function KEEP.Rest(host)
    for _, h in ipairs(KEEP.list) do
        if (not host or h.host == host) and h.serial ~= KEEP.serial then h.frame:Hide() end
    end
end
-- lay() draws with the pen turned to this kept frame
function KEEP.Onto(h, lay)
    h.pool.used = 0
    ns.toldPenOnto = h
    local ok, err = pcall(lay)
    ns.toldPenOnto = nil
    if not ok then      -- (never silent: /bfi check lists it)
        KEEP.err = tostring(err)
        if ns.RecordError then ns.RecordError("Blend kept lay: " .. tostring(err)) end
    end
    for i = h.pool.used + 1, #h.pool.quads do h.pool.quads[i]:Hide() end
    return ok
end
-- THE 30 NOV PEN, BAKED (6 Dec; the user's pick after a day of pictures, the marks card's "PICKED (6 Dec)": "go back to
-- the previous one regarding zonewide strength, then build it"). An asked quest's ground at layer 3 is the pen of 30
-- Nov again ("the look is nice", the user's first playtest): one family of slanted lines, short dashes only where a
-- line passes a spawn's ground, sparser for a larger ground, fainter at its rim, the colour in the ink. Hatch() of that
-- day laid every dash as its own piece and lagged; the tile of 2 Dec that replaced it looked ruled. Now the lines and
-- their runs are worked out as Hatch() did, and each stretch of a run takes one baked SEGMENT of two to four dashes
-- (tools/hatch_clumps.py: Media/Marks/HatchClumps, Data/HatchClumps.lua), so a quest is a hundred or two pieces from
-- one texture. The rules of the pictures (mockups/told-marks/hatch-look/hatch_real.py, hatch_zones.py draw()):
--   ONE SLANT, 50 degrees, for every quest's own ground; where quests share ground, their lines are dealt in turn (a
--     piece shows for the quest whose turn its line is: the 3 Dec rule "One angle is best", never a crossing mesh).
--   A QUEST OVER MOST OF THE ZONE (its spawns touch 28 or more squares of 50 art px): a sparse scatter at 32 degrees,
--     38 of each hundred dashes kept, a finer pen, kept 10 art px clear of the local quests' ground shown with it.
--   ROOM FOR NAMES AND ART: over the painter's names and strong drawing (Data/HatchGround.lua's busy squares) and
--     the names' boxes, one piece in three is kept, not cleared ("if we give too much the whole area loses its qmark").
--     The quest pointed at or in focus takes its whole ground there (7 Dec, Dagger Hills): the others are laid with the
--     field, marked (s.art), and only shown while it is up.
--   THE HOUR RULE: the ink darker than the land under it by day (never darker than 68 of 255), lighter at night and a
--     little greyed; the land's day brightness from HatchGround.lua, the night by the hour's own darkness (ns.Sky).
-- Kept from the tile's time: one kept frame a quest, laid only when its key changes; the hover answers over the drawn
-- ground (ns.ToldBlendFieldAt); the others step back for the pointed quest (the frame's alpha); Col() for every colour.
-- DO NOT lay a piece a dash again (the lag of 30 Nov); DO NOT give quests on shared ground their own slants (the mesh);
-- DO NOT clear the hatching off names and art altogether (V4 lost the south of Darkshore).
KEEP.FIELD = { r = 7, fade = 3.5, gap = 2.6, widest = 8.5, most = 700, reach = 8.5, squares = 28, clear = 10, room = 3,
               share = 7.5, own = 50, far = 32, alpha = { own = 0.95, far = 0.9 } }
-- THE HOVERED FIELD (6 Dec; the user: "currently, hatching has no hoverreaction. No glow, just dimming other marks", and
-- of four ways drawn, mockups/told-marks/hatch-look/hover/: "Yeah, D is nice"). The quest pointed at: its ink a step
-- deeper (darker by day, paler at night: ink, its share of the night) and a little fuller (cover), on a warm gold glow
-- under its ground, the dots' own gold (QuestGround.lua's GOLD), light added. The glow is soft blobs (Media/DungeonGlow)
-- one a cell of its spawns, laid with the field and only shown and hidden after: never laid under the pointer
KEEP.GLOW = { cell = 10, wideCell = 20, size = 4, a = 0.11, night = 0.12, gold = { 0.94, 0.76, 0.32 },
              ink = 0.72, pale = 0.30, cover = 1.2 }
-- (the land's brightness: one character a square, A-Z a-z 0-9 + /, times 4)
KEEP.B64 = {}
for i = 1, 64 do
    KEEP.B64[("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"):byte(i)] = (i - 1) * 4
end
-- how far from a spawn its hatching lies, in map heights (a run reaches FIELD.r past a spawn, a piece a little more):
-- the spots' tooltip over a hatched objective answers this far (QuestGround.lua's Hover)
function ns.ToldBlendHatchReach() return KEEP.FIELD.reach / 668 end
-- a quest's spawns by 8 art px squares, for "is there a spawn near": the hover, the shared ground, the scatter's room
function KEEP.Hash(pts)
    local h = {}
    for _, p in ipairs(pts) do
        local k = math.floor(p[1] / 8) * 128 + math.floor(p[2] / 8)
        local l = h[k]
        if not l then
            l = {}
            h[k] = l
        end
        l[#l + 1] = p
    end
    return h
end
-- is any of a field's spawns within r art px of an art point
function KEEP.Near(fd, x, y, r)
    local h = fd and fd.hash
    if not h then return false end
    local cx, cy, n, r2 = math.floor(x / 8), math.floor(y / 8), math.ceil(r / 8), r * r
    for i = cx - n, cx + n do
        for j = cy - n, cy + n do
            local l = h[i * 128 + j]
            if l then
                for _, p in ipairs(l) do
                    if (p[1] - x) ^ 2 + (p[2] - y) ^ 2 < r2 then return true end
                end
            end
        end
    end
    return false
end
-- is an art point on a field's drawn ground (the hover: THE HOVER IS THE FIELD, 3 Dec)
function KEEP.InField(fd, x, y) return KEEP.Near(fd, x, y, KEEP.FIELD.reach) end
-- the land's day brightness under a quest's spawns, 0..255 (150 where the zone is not baked)
function KEEP.GroundLum(mapID, pts)
    local g = ns.HatchGround and ns.HatchGround[mapID]
    if not (g and g.lum and #pts > 0) then return 150 end
    local sum, n = 0, 0
    for i = 1, #pts, math.max(1, math.floor(#pts / 60)) do
        local p = pts[i]
        local c = math.min(47, math.max(0, math.floor(p[1] / 1002 * 48)))
        local r = math.min(31, math.max(0, math.floor(p[2] / 668 * 32)))
        local v = KEEP.B64[g.lum:byte(r * 48 + c + 1) or 0]
        if v then sum, n = sum + v, n + 1 end
    end
    return n > 0 and sum / n or 150
end
-- THE COLOUR RULE (6 Dec; the user: "could be nice to avoid the worst clashes. like forest green hatching on
-- forest-zones", and of teal and blue on Darkshore's blue-green: "read fine, and do in fact look good, compliments the
-- zone"). Only the worst: a palette colour whose hue is nearly the land's own under the quest's spawns (their shares of
-- red, green and blue within FIELD.clash of the land's, summed: the pictures' rule, hatch_real.py pick_colours) is not
-- dealt to it. Measured on the zones' own land (6 Dec): olive on Darkshore and Elwynn, brown on Ashenvale, brown and
-- orange on Westfall's and Redridge's gold; teal, blue and green on Darkshore pass. The land: HatchGround's col, the
-- zone's own land only ("Make sure its not counting parchment from other zones"). QuestGround.lua's dealing asks it,
-- with the Lab's marks on only. points: { { x, y } } map units; rgb 0..1. true: it would sink into the land
-- THE RULE'S SECOND HALF (7 Dec; the user, of an orange quest lost on Westfall's brown ridges: "We spent time building a
-- system that was supposed to avoid colors that match ground closely"): the hue rule never saw the ink as drawn. By day
-- the hour rule darkens orange and brown to the painter's own brown line ink, and they sank. So the quest's ink as drawn
-- at noon (KEEP.InkAt, aged as the dots age it) is also set against the land AND the painter's lines (HatchGround's
-- ink) under up to 30 of its spawns, in CIELAB: a spawn sinks when the ink is within L of either one's lightness and
-- C of its colour (a*, b*); a clash when `share` of them sink. Measured over every zone and colour
-- (mockups/told-marks/work/colour-rule/): this is the measure that matched the eye
KEEP.FIELD.clash = 0.25
KEEP.FIELD.inkClash = { L = 18, C = 12, share = 0.35, age = 0.2, paper = { 0.72, 0.62, 0.45 } }
-- sRGB (0..255) to CIELAB (D65): L, a, b
function KEEP.ToLab(r, g, b)
    local function lin(c)
        c = math.max(0, math.min(255, c)) / 255
        return c <= 0.04045 and c / 12.92 or ((c + 0.055) / 1.055) ^ 2.4
    end
    local R, G, B = lin(r), lin(g), lin(b)
    local x = (0.4124 * R + 0.3576 * G + 0.1805 * B) / 0.95047
    local y = 0.2126 * R + 0.7152 * G + 0.0722 * B
    local z = (0.0193 * R + 0.1192 * G + 0.9505 * B) / 1.08883
    local function f(t) return t > 0.008856 and t ^ (1 / 3) or 7.787 * t + 16 / 116 end
    local fx, fy, fz = f(x), f(y), f(z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)
end
-- the second half: does the quest's day ink sink into the land or the painter's lines under its spawns (g: the map's
-- HatchGround; rgb its palette colour). Asked once a map, quest and colour (ns.ToldLandClash keeps the answer)
function KEEP.InkSinks(mapID, g, parts, rgb)
    local F = KEEP.FIELD.inkClash
    KEEP.clashWork = (KEEP.clashWork or 0) + 1
    local P = F.paper
    local q = { rgb[1] + (P[1] - rgb[1]) * F.age, rgb[2] + (P[2] - rgb[2]) * F.age, rgb[3] + (P[3] - rgb[3]) * F.age }
    -- (the hour at noon on this map: the day the rule was measured in; the Lab's sky where it has one)
    local tr, tg, tb = 1, 1, 1
    if ns.MapHourTint then
        local ok, r1, g1, b1 = pcall(ns.MapHourTint, 12)
        if ok and r1 then tr, tg, tb = r1, g1, b1 end
        if ns.LabSkyTint then
            local ok2, r2, g2, b2 = pcall(ns.LabSkyTint, mapID, 12, tr, tg, tb)
            if ok2 and r2 then tr, tg, tb = r2, g2, b2 end
        end
    end
    local lt, hue = KEEP.HourShown(tr, tg, tb)
    local pts = {}
    for _, part in ipairs(parts) do
        for _, p in ipairs(part.points or {}) do pts[#pts + 1] = { (p[1] or 0) * 1002, (p[2] or 0) * 668 } end
    end
    if #pts == 0 then return false end
    local ink = KEEP.InkAt(q, KEEP.GroundLum(mapID, pts), 0, lt, hue)
    local iL, ia, ib = KEEP.ToLab(ink[1] * hue[1] * 255, ink[2] * hue[2] * 255, ink[3] * hue[3] * 255)
    local n, sunk = 0, 0
    local B, col, lines = KEEP.B64, g.col, g.ink
    for i = 1, #pts, math.max(1, math.floor(#pts / 30)) do
        local p = pts[i]
        local c = math.min(47, math.max(0, math.floor(p[1] / 1002 * 48)))
        local w = math.min(31, math.max(0, math.floor(p[2] / 668 * 32)))
        local at = (w * 48 + c) * 3
        n = n + 1
        for _, s in ipairs({ col, lines }) do
            local cr, cg, cb = B[s:byte(at + 1) or 0], B[s:byte(at + 2) or 0], B[s:byte(at + 3) or 0]
            if cr and cg and cb then
                local L2, a2, b2 = KEEP.ToLab(cr * tr, cg * tg, cb * tb)
                if math.abs(L2 - iL) < F.L and math.sqrt((a2 - ia) ^ 2 + (b2 - ib) ^ 2) < F.C then
                    sunk = sunk + 1
                    break
                end
            end
        end
    end
    return n > 0 and sunk / n >= F.share
end
-- parts: the quest's ground as QuestGround has it ({ { points = { { x, y } } } }); k: its place in the palette (the
-- answer is kept a map, quest and colour: the spawns do not move, and the dots' dealing asks at every draw)
function ns.ToldLandClash(mapID, id, k, parts, rgb)
    local g = ns.HatchGround and ns.HatchGround[mapID]
    if not (BlendOn() and g and g.col and id and k and parts and rgb) then return false end
    KEEP.clashCache = KEEP.clashCache or {}
    local cache = KEEP.clashCache[mapID]
    if not cache then
        cache = {}
        KEEP.clashCache[mapID] = cache
    end
    local key = id * 16 + k
    if cache[key] ~= nil then return cache[key] end
    local r, gg, b, n = 0, 0, 0, 0
    for _, part in ipairs(parts) do
        local points = part.points or {}
        for i = 1, #points, math.max(1, math.floor(#points / 30)) do
            local p = points[i]
            local c = math.min(47, math.max(0, math.floor((p[1] or 0) * 48)))
            local w = math.min(31, math.max(0, math.floor((p[2] or 0) * 32)))
            local at = (w * 48 + c) * 3
            local cr, cg, cb = KEEP.B64[g.col:byte(at + 1) or 0], KEEP.B64[g.col:byte(at + 2) or 0], KEEP.B64[g.col:byte(at + 3) or 0]
            if cr and cg and cb then r, gg, b, n = r + cr, gg + cg, b + cb, n + 1 end
        end
    end
    local ls, qs = r + gg + b, rgb[1] + rgb[2] + rgb[3]
    local out = false
    if n > 0 and ls > 0 and qs > 0 then
        local d = math.abs(r / ls - rgb[1] / qs) + math.abs(gg / ls - rgb[2] / qs) + math.abs(b / ls - rgb[3] / qs)
        out = d < KEEP.FIELD.clash
    end
    -- (the second half, where the map's lines are baked)
    if not out and g.ink then out = KEEP.InkSinks(mapID, g, parts, rgb) and true or false end
    cache[key] = out
    return out
end
-- the painter's names and strong drawing on a map: a set of 5 art px squares (row * 201 + column), worked out once
function KEEP.Busy(mapID)
    KEEP.busy = KEEP.busy or {}
    local got = KEEP.busy[mapID]
    if got ~= nil then return got or nil end
    local g = ns.HatchGround and ns.HatchGround[mapID]
    if not (g and g.busy) then
        KEEP.busy[mapID] = false
        return nil
    end
    local set, at, on = {}, 0, false
    for _, n in ipairs(g.busy) do
        if on then
            for k = at, at + n - 1 do set[k] = true end
        end
        at, on = at + n, not on
    end
    KEEP.busy[mapID] = set
    return set
end
function ns.ToldBlendGroundReset() KEEP.busy = nil end      -- (for the checks: the busy art read again)
-- is an art point over the painter's busy art or one of the names' boxes
function KEEP.OnArt(busy, boxes, x, y)
    if busy and x >= 0 and y >= 0 and busy[math.floor(y / 5) * 201 + math.floor(x / 5)] then return true end
    for _, n in ipairs(boxes or {}) do
        if x >= n[1] - 2 and x <= n[3] + 2 and y >= n[2] - 2 and y <= n[4] + 2 then return true end
    end
    return false
end
-- the pieces of one quest's hatching, art px: Hatch() of 30 Nov's lines and runs (the same numbers), a baked segment on
-- each stretch of a run. Every quest of a kind draws its lines from one seed, so two quests' lines at the same spacing
-- lie on each other and are dealt in turn (KEEP.Shares). Returns { { x, y (its start), mx, my (its middle), j (its line),
-- deep (its strength at the ground's rim), cell, k (its kind) } }
function KEEP.Clumps(pts, wide, boxes, busy)
    local F, C = KEEP.FIELD, ns.HatchClumps
    local R, FADE = F.r, F.fade
    local a = math.rad(wide and F.far or F.own)
    local ux, uy = math.cos(a), -math.sin(a)
    local nx, ny = -uy, ux
    local seed = wide and 11 or 3
    local function Lines(gap)
        local lines, order = {}, {}
        for _, s in ipairs(pts) do
            local d = nx * s[1] + ny * s[2]
            for j = math.ceil((d - R) / gap), math.floor((d + R) / gap) do
                local l = lines[j]
                if not l then
                    l = {}
                    lines[j] = l
                    order[#order + 1] = j
                end
                l[#l + 1] = s
            end
        end
        table.sort(order)
        local out, total = {}, 0
        for _, j in ipairs(order) do
            local near = lines[j]
            local U = Rnd(seed * 7919 + j + 1000003)
            local d = (j + U(-0.18, 0.18)) * gap
            local runs = {}
            for _, s in ipairs(near) do
                local off = nx * s[1] + ny * s[2] - d
                local half = math.sqrt(math.max(0, R * R - off * off))
                local at = ux * s[1] + uy * s[2]
                runs[#runs + 1] = { at - half, at + half }
            end
            table.sort(runs, function(p, q) return p[1] < q[1] end)
            local k = 1
            while k <= #runs do
                local lo, hi = runs[k][1], runs[k][2]
                while runs[k + 1] and runs[k + 1][1] <= hi + 0.5 do
                    k = k + 1
                    hi = math.max(hi, runs[k][2])
                end
                k = k + 1
                out[#out + 1] = { j = j, d = d, a = lo, b = hi, near = near, U = U }
                total = total + math.max(0, hi - lo - 1)
            end
        end
        return out, total
    end
    -- (a larger ground, sparser lines; never more than 700 dashes: the lines wider apart first, then thinned evenly. A
    -- dash and its gap are 7.25 art px on average)
    local gap = F.gap * math.max(1, math.min(2.2, math.sqrt(#pts / 30)))
    local runs, total = Lines(gap)
    if total / 7.25 > F.most and gap < F.widest then
        gap = math.min(F.widest, gap * total / 7.25 / F.most)
        runs, total = Lines(gap)
    end
    local thin = math.min(1, F.most / math.max(1, total / 7.25))
    local full = C and C.kinds[wide and "32tf" or "50f"]
    local short = C and C.kinds[wide and "32ts" or "50s"]
    local segs = {}
    if not (full and short) then return segs, gap end
    for _, r in ipairs(runs) do
        local U = r.U
        local t = r.a + U(0, 2)
        while t < r.b - 1.5 do
            local k = (r.b - t >= 11) and full or short
            local px, py = nx * r.d + ux * t, ny * r.d + uy * t
            local mx, my = px + ux * k.len / 2, py + uy * k.len / 2
            local cell = k.cells[math.min(#k.cells, 1 + math.floor(U(0, #k.cells)))]
            local keep, thinned, room = U(0, 1), U(0, 1), U(0, 1)
            local ok = keep < k.keep and thinned < thin
            -- (names and art: two pieces in three there are laid all the same, marked, and shown only while the quest is
            -- pointed at or in focus, KEEP.FieldLook; at rest the same pieces as ever. Laid once with the field: a hover
            -- only shows and hides)
            local art = ok and room > 1 / F.room and KEEP.OnArt(busy, boxes, mx, my)
            if ok then
                local best = 1e9
                for _, s in ipairs(r.near) do
                    local dd = (s[1] - mx) ^ 2 + (s[2] - my) ^ 2
                    if dd < best then best = dd end
                end
                local deep = math.max(0.25, math.min(1, (R - math.sqrt(best)) / FADE + 0.25))
                -- (h: the piece's own number, 0..1, from where it lies: E thins the same pieces as a quest goes on)
                local h = ((math.floor(mx * 7.3) * 73856093 + math.floor(my * 5.1) * 19349663) % 1000) / 1000
                segs[#segs + 1] = { x = px, y = py, mx = mx, my = my, j = r.j, deep = deep, cell = cell, k = k, h = h,
                                    art = art or nil }
            end
            t = t + k.len + U(1.4, 3.6)
        end
    end
    return segs, gap
end
-- how far into the night the map is, 0 (day; the hour off) .. 1, eased: the hour's own darkness (MapHour.lua's 4th)
function KEEP.Night()
    local c = ns.db and ns.db.mapHour
    if not (c and c.on and ns.Sky) then return 0 end
    if ns.Perf and ns.Perf("effects") then return 0 end
    if ns.MapOnContinent and ns.MapOnContinent() then return 0 end
    local ok, _, _, _, dark = pcall(ns.Sky)
    if not ok then return 0 end
    local t = math.max(0, math.min(1, ((dark or 0) - 0.3) / 0.5))
    return t * t * (3 - 2 * t)
end
-- THE HOUR RULE (hatch_real.py's tint_colour): the quest's colour brought to a lightness by the land under it, darker
-- than the land by day (55% of it, never under 68 of 255: dark evening land would turn the ink black), lighter at night
-- and a little toward a cool grey. w: KEEP.Night(). 0..1 colours
-- THE NIGHT'S INK (7 Dec; the user, of one quest in three inks at 05:22 on Westfall: "Do it, make it a third", the
-- rough's third panel, mockups/told-marks/review-7dec/rough.py): at night the ink is a small step lighter than the land
-- AS THE MAP SHOWS IT at that hour (the day's L times the hour's tint, MapHour.lua; the Lab's sky keeps its lightness),
-- the step a third of the old lift (the old night ink: 145% of L and 14, at most 215), its colour a part of the
-- way toward neutral grey (grey; 0.55 in round 1 lost the quests' colours: 0.20, round 2, 7 Dec). Worked out as the screen shows it: Col() then adds the tint's hue only (toldHold 0), never the
-- hour's lightness a second time. Never darker than the land at night: dark ink vanished on dark land (5 Dec).
-- The hatching, the spots' X and dots (QuestGround.lua, the Lab's layers only) and a direction's own stretch all take it
-- here: one quest, one ink. The day rule is as it was. grey: how far the colour goes toward neutral grey; least: the
-- seam's smallest difference from the land as shown, inside the blend (0: none)
KEEP.NIGHT_INK = { lift = 0.33, grey = 0.20, least = 12 }
-- the hour's tint (r, g, b; nil: the one this draw takes) as the map shows it: its lightness (the land's share) and
-- the hue Col() lays on a piece with toldHold 0 (k / lightness, at most 1, as Col does)
function KEEP.HourShown(r, g, b)
    if not r then r, g, b = tint[1], tint[2], tint[3] end
    local lum = 0.3 * r + 0.59 * g + 0.11 * b
    local h = { r, g, b }
    if lum > 0.01 and lum < 1 then
        for i = 1, 3 do h[i] = h[i] > 1 and h[i] or math.min(1, h[i] / lum) end
    end
    return 0.299 * r + 0.587 * g + 0.114 * b, h
end
-- the cool grey of the old night hue, each channel over its lightness (worked out once)
KEEP.GREY_N = { 170 / 255 / (0.299 * 170 / 255 + 0.587 * 178 / 255 + 0.114 * 190 / 255),
                178 / 255 / (0.299 * 170 / 255 + 0.587 * 178 / 255 + 0.114 * 190 / 255),
                190 / 255 / (0.299 * 170 / 255 + 0.587 * 178 / 255 + 0.114 * 190 / 255) }
-- this quest's ink at this hour over this land, before Col(): q its colour (0..1), L the land's day brightness (0..255),
-- w the night (KEEP.Night()), lt and hue the hour as KEEP.HourShown gives them (nil: this draw's), day: a mark's own day
-- colour (the X, the dots, a direction's whisper) in place of the hatching's day rule; into: a table to fill (nil: a new
-- one). No closures, no tables of its own: a recolour runs it once a piece
function KEEP.InkAt(q, L, w, lt, hue, day, into)
    if not lt then lt, hue = KEEP.HourShown() end
    local N, gn = KEEP.NIGHT_INK, KEEP.GREY_N
    local lq = math.max(0.02, 0.299 * q[1] + 0.587 * q[2] + 0.114 * q[3])
    local td, tn = math.max(68, L * 0.55) / 255, math.min(215, L * 1.45 + 14)
    local shown = L * lt
    local T = (shown + (tn - shown) * N.lift) / 255
    local G = N.grey
    local n1 = (q[1] / lq * 0.72 + gn[1] * 0.28) * (1 - G) + G
    local n2 = (q[2] / lq * 0.72 + gn[2] * 0.28) * (1 - G) + G
    local n3 = (q[3] / lq * 0.72 + gn[3] * 0.28) * (1 - G) + G
    local after = math.max(0.01, 0.299 * (n1 * hue[1]) + 0.587 * (n2 * hue[2]) + 0.114 * (n3 * hue[3]))
    local out = into or {}
    for k = 1, 3 do
        -- (a mark's own colour dimmed by the hour's lightness alone; on screen the hour's hue goes on it, capped at 1 a
        -- channel, so a mark keeps a little less of the hour's warm or blue cast than the land, which takes the whole
        -- tint. Not the same as Col() laying the whole tint)
        local d = day and day[k] * lt or q[k] * td / lq
        local night = (k == 1 and n1 or k == 2 and n2 or n3) * T / after
        out[k] = math.max(8 / 255, math.min(250 / 255, d * (1 - w) + night * w))
    end
    -- THE SEAM (7 Dec, round 2): inside the blend the ink is never nearer the land as shown than N.least (of 255): on
    -- the day side darker by at least that, on the night side lighter; it changes side once, where the blend crosses
    -- the land. Full day (w 0) is untouched
    if w > 0 and N.least > 0 then
        local lo = (0.299 * (out[1] * hue[1]) + 0.587 * (out[2] * hue[2]) + 0.114 * (out[3] * hue[3])) * 255
        local want
        if lo >= shown then
            if lo < shown + N.least then want = shown + N.least end
        elseif lo > shown - N.least then
            want = math.max(4, shown - N.least)
        end
        if want then
            local f = want / math.max(0.5, lo)
            for k = 1, 3 do out[k] = math.max(8 / 255, math.min(250 / 255, out[k] * f)) end
            -- (a channel at its top: the rest of the way toward the top in every channel, its hue kept as it can)
            local now = (0.299 * (out[1] * hue[1]) + 0.587 * (out[2] * hue[2]) + 0.114 * (out[3] * hue[3])) * 255
            local top = (0.299 * hue[1] + 0.587 * hue[2] + 0.114 * hue[3]) * 250
            if want > now + 0.01 and top > now + 0.01 then
                local s = math.min(1, (want - now) / (top - now))
                for k = 1, 3 do out[k] = out[k] + (250 / 255 - out[k]) * s end
            end
        end
    end
    return out
end
function KEEP.FieldColour(q, L, w, lt, hue) return KEEP.InkAt(q, L, w, lt, hue) end
ns.ToldFieldColour, ns.ToldNightInkTune, ns.ToldHourShown, ns.ToldInkAt, ns.ToldNight = KEEP.FieldColour, KEEP.NIGHT_INK, KEEP.HourShown, KEEP.InkAt, KEEP.Night      -- (for the checks)
-- the hour for one recolour pass, worked out once and handed to every piece (H): this map's tint (mapID nil: the one
-- this draw took), its lightness and hue as the map shows them, the night; c, a table the pass's inks are filled into
function ns.ToldInkHour(mapID)
    local r, g, b
    if mapID then r, g, b = HourTint(mapID) else r, g, b = tint[1], tint[2], tint[3] end
    local lt, hue = KEEP.HourShown(r, g, b)
    return { lt = lt, hue = hue, w = KEEP.Night(), r = r, g = g, b = b, c = {} }
end
-- the same ink as the screen shows it, for marks drawn past Col() (QuestGround.lua's X and dots): the hour's hue on it.
-- H: the pass's hour (nil: worked out here); the last answer is kept in it (a dot's rim and fill ask the same)
function ns.ToldInkShown(q, L, mapID, day, H)
    H = H or ns.ToldInkHour(mapID)
    if H.mq == q and H.mL == L and H.md == day then return H.sr, H.sg, H.sb end
    local c, hue = KEEP.InkAt(q, L, H.w, H.lt, H.hue, day, H.c), H.hue
    H.mq, H.mL, H.md, H.sr, H.sg, H.sb = q, L, day, c[1] * hue[1], c[2] * hue[2], c[3] * hue[3]
    return H.sr, H.sg, H.sb
end
-- the hour's whole tint on this map
function ns.ToldHourTint(mapID) return HourTint(mapID) end
-- a dot's pewter rim (round 2, 7 Dec: the hour's whole tint made a heavier blue ring round a grey fill): by day the
-- hour's tint as before; into the night its fill's own ink, so the pewter art (about 0.6) shows it as a darker edge of
-- the same ink, never louder than the fill. H as ns.ToldInkShown's
function ns.ToldRimShown(q, L, mapID, H)
    H = H or ns.ToldInkHour(mapID)
    local r, g, b, w = H.r, H.g, H.b, H.w
    if w <= 0 then return r, g, b end
    local fr, fg, fb = ns.ToldInkShown(q, L, mapID, q, H)
    return r + (fr - r) * w, g + (fg - g) * w, b + (fb - b) * w
end
-- the land's day brightness at a point (0..1 of the map), 0..255
function ns.ToldGroundLum(mapID, pts) return KEEP.GroundLum(mapID, pts) end      -- (art px)
function ns.ToldGroundLumAt(mapID, x, y) return KEEP.GroundLum(mapID, { { x * 1002, y * 668 } }) end
-- a direction's ink kept with its pieces (t.toldInk): its colour again at this hour (H: the pass's hour, then the
-- answer is H's table, read at once; d.far: the far hand's darkening, Run, kept with the ink)
function ns.ToldInkOf(d, H)
    local c
    if H then c = KEEP.InkAt(d.q, d.L, H.w, H.lt, H.hue, d.day, H.c) else c = KEEP.InkAt(d.q, d.L, KEEP.Night(), nil, nil, d.day) end
    local f = d.far
    if f then c[1], c[2], c[3] = c[1] * f, c[2] * f, c[3] * f end
    return c
end
-- SHARED GROUND (the 3 Dec rule in the pictures' form): over the fields shown together, a piece shows for its quest
-- only on its line's turn: the quests of its kind whose ground (7.5 art px round a spawn) its middle lies on, by id,
-- the one at its line's number. A scatter's piece also gives way to the local quests' ground shown with it (10 art
-- px). Worked out when the set of shown fields changes, never at a tick; only shows and hides
function KEEP.Shares(list)
    local parts = {}
    for i, h in ipairs(list) do parts[i] = tostring(h.field.id) .. "=" .. tostring(h.key) end
    local sig = table.concat(parts, "|")
    if sig == KEEP.shareSig then return end
    KEEP.shareSig = sig
    local F, here = KEEP.FIELD, {}
    for _, h in ipairs(list) do
        local fd, changed = h.field, false
        for _, s in ipairs(fd.segs or {}) do
            local show = true
            if fd.wide then
                for _, g in ipairs(list) do
                    local o = g.field
                    if o ~= fd and not o.wide and KEEP.Near(o, s.mx, s.my, F.clear) then
                        show = false
                        break
                    end
                end
            end
            if show then
                for i = #here, 1, -1 do here[i] = nil end
                for _, g in ipairs(list) do
                    local o = g.field
                    -- (a short piece ends a run and its middle may lie 2 art px past the run's end, 9 from a spawn; a
                    -- full one's lies inside: the reach is the piece's, or a rim piece is no one's and shows for both)
                    if (o.wide and true or false) == (fd.wide and true or false) and KEEP.Near(o, s.mx, s.my, F.share + (s.k.len < 10 and 2 or 0)) then
                        here[#here + 1] = o.id
                    end
                end
                if #here > 1 then
                    table.sort(here)
                    show = here[(s.j % #here) + 1] == fd.id
                end
            end
            if s.show ~= show then s.show, changed = show, true end
        end
        if changed and fd.look then
            KEEP.FieldLook(h, fd.look, fd.up)
            fd.lookKey = fd.lastLk
        end
    end
end
-- E, THE GROUND THAT REMEMBERS (6 Dec; the review's E, the user: "Ok lets try it", then of the four pictured ways, "I'd
-- say A + a third gone everywhere. I think B would make it feel confusing if you did half the quest then came back").
-- Where you earned a quest's credit, its hatching is rubbed, as by a thumb: the pieces within FIELD.rub art px of where
-- you stood at a count's rise at a quarter of their ink, whole again over FIELD.rubEdge. And as the quest goes on, its
-- pieces thin everywhere, the same ones each time (a piece's own number), a third gone at half done (FIELD.thin times
-- the share done). Never for walking alone (the user, 30 Nov): only a count that rose. Forever has no combat log, so a
-- credit is placed where you stood when the log's count rose (as As told's doneAt for a whole objective). Kept per
-- character in WaymarkCharDB.toldCredit[questID] = { n = { [objective] = count seen }, at = { { map, x, y }, ... } },
-- gone with the quest. A count seen first at a login is no credit (nothing to say where it came from)
KEEP.FIELD.rub, KEEP.FIELD.rubEdge, KEEP.FIELD.rubInk, KEEP.FIELD.thin, KEEP.FIELD.credits = 18, 10, 0.25, 2 / 3, 60
KEEP.creditN = 0
function KEEP.CreditStore()
    if type(WaymarkCharDB) ~= "table" then      -- (no saved data yet: for this session only, as Marks() does)
        KEEP.creditStore = KEEP.creditStore or {}
        return KEEP.creditStore
    end
    WaymarkCharDB.toldCredit = WaymarkCharDB.toldCredit or {}
    return WaymarkCharDB.toldCredit
end
function ns.ToldBlendCredits() return KEEP.CreditStore() end      -- (for the checks)
-- a quest's objectives with counts: { { fulfilled, required } } (the log's own; pretended quests through the bench's)
function KEEP.Counts(id)
    local QL = ns.QuestLogPretend or C_QuestLog
    if not (id and QL and QL.GetQuestObjectives) then return nil end
    local ok, list = pcall(QL.GetQuestObjectives, id)
    if not (ok and type(list) == "table") then return nil end
    local out = {}
    for i, o in ipairs(list) do
        if type(o) == "table" and o.type ~= "log" and o.type ~= "event" then
            local need = tonumber(o.numRequired) or 0
            out[i] = { math.min(need, tonumber(o.numFulfilled) or 0), need, o.finished and true or false }
        end
    end
    return out
end
-- how far a quest is done, 0..1: its counts summed (an objective with no count: 0 or 1 by its finished)
function KEEP.Progress(id)
    local c = KEEP.Counts(id)
    if not c then return 0 end
    local got, need = 0, 0
    for _, o in pairs(c) do
        if o[2] > 0 then
            got, need = got + o[1], need + o[2]
        else
            got, need = got + (o[3] and 1 or 0), need + 1
        end
    end
    return need > 0 and got / need or 0
end
-- the log looked at again (QUEST_LOG_UPDATE): every count that rose since it was last seen is a credit where you stand
function KEEP.CreditNote()
    local store = KEEP.CreditStore()
    local QL = ns.QuestLogPretend or C_QuestLog
    if not (store and QL and C_Map and C_Map.GetBestMapForUnit) then return end
    local mapID = C_Map.GetBestMapForUnit("player")
    local pos = mapID and C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
    local px, py = pos and (pos.x or (pos.GetXY and select(1, pos:GetXY()))), pos and (pos.y or (pos.GetXY and select(2, pos:GetXY())))
    local n = (QL.GetNumQuestLogEntries and QL.GetNumQuestLogEntries()) or (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
    local first = not KEEP.creditSynced
    KEEP.creditSynced = true
    local changed = false
    for i = 1, n do
        local id
        if QL.GetInfo then
            local info = QL.GetInfo(i)
            if info and not info.isHeader then id = info.questID end
        elseif GetQuestLogTitle then
            local _, _, _, isHeader, _, _, _, qid = GetQuestLogTitle(i)
            if not isHeader then id = qid end
        end
        local counts = id and id > 0 and KEEP.Counts(id)
        if counts then
            local rec = store[id]
            if not rec then
                rec = { n = {}, at = {} }
                store[id] = rec
                for k, o in pairs(counts) do rec.n[k] = o[1] end      -- (first seen: no credit)
            else
                for k, o in pairs(counts) do
                    local was = rec.n[k]
                    if was and o[1] > was and not first and mapID and px and py then
                        for _ = 1, math.min(12, o[1] - was) do
                            if #rec.at >= KEEP.FIELD.credits then table.remove(rec.at, 1) end
                            rec.at[#rec.at + 1] = { mapID, math.floor(px * 10000 + 0.5) / 10000, math.floor(py * 10000 + 0.5) / 10000 }
                        end
                    end
                    if was ~= o[1] then
                        rec.n[k] = o[1]
                        changed = true
                    end
                end
            end
        end
    end
    if changed then
        KEEP.creditN = KEEP.creditN + 1
        if ns.ToldSoon then pcall(ns.ToldSoon) end
    end
end
-- a field's credits on its own map, in art px, and its share done (for the look)
function KEEP.CreditOf(fd)
    local store = KEEP.CreditStore()
    local rec = store and fd.id and store[fd.id]
    local pts = {}
    for _, c in ipairs(rec and rec.at or {}) do
        if c[1] == fd.map then pts[#pts + 1] = { c[2] * 1002, c[3] * 668 } end
    end
    return pts, KEEP.Progress(fd.id)
end
-- what the look of a field depends on from its credits (Ask's look key: a recolour when it moves, never a lay)
function KEEP.CreditKey(id)
    local store = KEEP.CreditStore()
    local rec = store and store[id]
    return (rec and #rec.at or 0) .. "/" .. math.floor(KEEP.Progress(id) * 100 + 0.5)
end
function ns.ToldBlendCreditKey() return KEEP.creditN end      -- (in the draw key: a count's rise looks again)
function ns.ToldBlendCreditNote() return KEEP.CreditNote() end      -- (for the checks)
-- (THE RELEASE REVIEW, 8 Dec: the note ran at every QUEST_LOG_UPDATE, marks off and map shut, each quest's objectives
-- asked, and wrote toldCredit for players who never use the marks. Now only with the marks on (Dots only and off note
-- nothing), and only when the quests moved (ns.QuestVersion: the log's quests and their counts), looked at on the next
-- frame, so QuestData has heard the same event first and a burst of updates is one look. While the marks are off no
-- count is noted: where you stood then is not known, so the first note after they come on only learns the counts, as
-- at a login (creditSynced), and never lays a rise made while off at the wrong place. A quest's thinning reads the
-- log's own counts, so it is whole at once)
function KEEP.CreditLater()
    KEEP.creditDue = false
    if not BlendOn() then KEEP.creditSynced = nil return end
    local v = ns.QuestVersion and ns.QuestVersion() or nil
    if v ~= nil and v == KEEP.creditVer and KEEP.creditSynced then return end
    KEEP.creditVer = v
    pcall(KEEP.CreditNote)
end
if CreateFrame then
    local f = CreateFrame("Frame")
    if f.RegisterEvent and pcall(f.RegisterEvent, f, "QUEST_LOG_UPDATE") then
        pcall(f.RegisterEvent, f, "QUEST_REMOVED")
        f:SetScript("OnEvent", function(_, e, id)
            if e == "QUEST_REMOVED" then
                -- (never made here: a player who never used the marks has none)
                local store = type(WaymarkCharDB) == "table" and WaymarkCharDB.toldCredit or KEEP.creditStore
                if store and id then store[id] = nil end
                return
            end
            if not BlendOn() then KEEP.creditSynced = nil return end
            if KEEP.creditDue then return end
            if C_Timer and C_Timer.After then
                KEEP.creditDue = true
                C_Timer.After(0, KEEP.CreditLater)
            else
                KEEP.CreditLater()
            end
        end)
    end
end
-- which pieces show and in what colour: the hour rule, the pieces' strengths. Nothing laid (colours and shows only)
function KEEP.FieldLook(h, look, up)
    local fd = h.field
    if not fd then return end
    local w = look and KEEP.Night() or 0
    local col = KEEP.FieldColour(fd.q or { 0.3, 0.2, 0.1 }, fd.lum or 150, w)
    local F, G = KEEP.FIELD, KEEP.GLOW
    local a = fd.wide and F.alpha.far or F.alpha.own
    -- (pointed at: a step deeper and fuller, on the gold glow; KEEP.GLOW)
    local hot = up and look ~= nil
    if hot then
        local c = {}
        for i = 1, 3 do c[i] = (1 - w) * col[i] * G.ink + w * (col[i] + (1 - col[i]) * G.pale) end
        col = c
        a = math.min(1, a * G.cover)
    end
    local ga = G.a + (G.night - G.a) * w
    for i, t in ipairs(fd.glows or {}) do
        local on = hot and i <= (fd.glowN or 0)
        t:SetShown(on and true or false)
        if on then Col(t, G.gold[1], G.gold[2], G.gold[3], ga) end
    end
    -- (E: rubbed where its credit came from, thinned everywhere by its share done)
    local credits, done = KEEP.CreditOf(fd)
    local gone = done * F.thin
    local reach = F.rub + F.rubEdge
    for i, t in ipairs(fd.slots) do
        local s = fd.segs and fd.segs[i]
        -- (s.art: a piece on names or art that one-in-three gives way at rest; the quest pointed at or in focus takes
        -- its whole ground, 7 Dec: "It really does kinda get lost in the sause down at dagger hills")
        local on = look ~= nil and i <= (fd.used or 0) and s and s.show ~= false and (s.h or 1) >= gone and (up or not s.art)
        t:SetShown(on and true or false)
        if on then
            local k = 1
            for _, c in ipairs(credits) do
                local dx, dy = s.mx - c[1], s.my - c[2]
                if dx > -reach and dx < reach and dy > -reach and dy < reach then
                    local d = math.sqrt(dx * dx + dy * dy)
                    local r = F.rubInk + (1 - F.rubInk) * math.max(0, math.min(1, (d - F.rub) / F.rubEdge))
                    if r < k then k = r end
                end
            end
            t.toldHold = 0      -- (the hour rule sets the lightness: the tint keeps only its hue)
            Col(t, col[1], col[2], col[3], a * s.deep * k)
        end
    end
    fd.look, fd.lookKey, fd.up, fd.col, fd.night, fd.credits, fd.done = look, nil, up, col, w, #credits, done
end
-- THE NIGHT'S INK follows the hour: Retint calls this only when the hour's tint really changed (MapHour.lua's look once a
-- second; at dawn and dusk about once a game minute, never a frame). The hatching shown is coloured again (no lay), and
-- the spots' X and dots (QuestGround.lua, the Lab's layers only)
function ns.ToldRehour()
    if not BlendOn() then return end
    for _, keep in ipairs(KEEP.shown or {}) do
        local fd = keep.field
        if fd and fd.look and keep.frame and keep.frame:IsShown() then KEEP.FieldLook(keep, fd.look, fd.up) end
    end
    if ns.QuestGroundReink then pcall(ns.QuestGroundReink) end
end
-- THE MAP'S SIZE ALONE CHANGED (9 Dec, the user's round: a size drag was 142 whole looks, the hatching laid anew 12.4 ms
-- of a step): the same pieces, cells, shows and colours; each piece and glow put at its place for the new size, the
-- same two points FieldLay gives it
function KEEP.FieldPlace(h, W, H)
    local fd, C, f = h.field, ns.HatchClumps, h.frame
    local kx, ky = W / 1002, H / 668
    for i = 1, fd.used or 0 do
        local s, t = fd.segs[i], fd.slots[i]
        local x0, y0 = s.x - s.k.ax, s.y - s.k.ay
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", f, "TOPLEFT", x0 * kx, -y0 * ky)
        t:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", (x0 + C.cell) * kx, -(y0 + C.cell) * ky)
    end
    for i = 1, fd.glowN or 0 do
        local t = fd.glows[i]
        local mx, my, r = t.glowAt[1], t.glowAt[2], t.glowAt[3]
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", f, "TOPLEFT", (mx - r) * kx, -(my - r) * ky)
        t:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", (mx + r) * kx, -(my + r) * ky)
    end
    fd.kx, fd.ky = kx, ky
end
-- lay a quest's pieces on its kept frame (only when its key changed)
function KEEP.FieldLay(h, spots, id, q, ink, boxes, W, H, mapID)
    local F, C, f = KEEP.FIELD, ns.HatchClumps, h.frame
    local fd = h.field
    if not fd then
        fd = { slots = {}, used = 0 }
        h.field = fd
    end
    -- the spawns in art px, one a 2.5 px square; how many 50 px squares they touch (a quest over most of the zone)
    local pts, seen, sq, nsq = {}, {}, {}, 0
    for _, p in ipairs(spots) do
        local x, y = p[1] * 1002, p[2] * 668
        local k = math.floor(x / 2.5) * 4096 + math.floor(y / 2.5)
        if not seen[k] then
            seen[k] = true
            pts[#pts + 1] = { x, y }
        end
        local s = math.floor(x / 50) * 64 + math.floor(y / 50)
        if not sq[s] then
            sq[s] = true
            nsq = nsq + 1
        end
    end
    local wide = nsq >= F.squares
    local segs, gap = KEEP.Clumps(pts, wide, boxes, KEEP.Busy(mapID))
    local kx, ky = W / 1002, H / 668
    local file = ns.MARKS_MEDIA .. (C and C.file or "HatchClumps")

    for i, s in ipairs(segs) do
        local t = fd.slots[i]
        if not t then
            t = f:CreateTexture(nil, "ARTWORK")
            t:SetDrawLayer("ARTWORK", 1)
            if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
            if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
            t:SetBlendMode("BLEND")
            t:SetTexture(file, "CLAMP", "CLAMP", "TRILINEAR")
            t.toldField = "pen"
            fd.slots[i] = t
        end
        local cw, ch = C.cell * C.px / C.w, C.cell * C.px / C.h
        local col, row = s.cell % C.cols, math.floor(s.cell / C.cols)
        t:SetTexCoord(col * cw, (col + 1) * cw, row * ch, (row + 1) * ch)
        local x0, y0 = s.x - s.k.ax, s.y - s.k.ay
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", f, "TOPLEFT", x0 * kx, -y0 * ky)
        t:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", (x0 + C.cell) * kx, -(y0 + C.cell) * ky)
        s.show = true
    end
    for i = #segs + 1, #fd.slots do fd.slots[i]:Hide() end
    -- (the hovered field's glow, KEEP.GLOW: a soft blob a cell its spawns touch, hidden till the quest is pointed at)
    do
        local G = KEEP.GLOW
        local gc = wide and G.wideCell or G.cell
        local r, cells, ng = gc * G.size / 2, {}, 0
        fd.glows = fd.glows or {}
        for _, p in ipairs(pts) do
            local cx, cy = math.floor(p[1] / gc), math.floor(p[2] / gc)
            local k = cx * 1024 + cy
            if not cells[k] then
                cells[k] = true
                ng = ng + 1
                local t = fd.glows[ng]
                if not t then
                    t = f:CreateTexture(nil, "ARTWORK")
                    t:SetDrawLayer("ARTWORK", 0)
                    t:SetTexture(ns.MEDIA .. "DungeonGlow")
                    t:SetBlendMode("ADD")
                    t.toldField = "glow"
                    fd.glows[ng] = t
                end
                local mx, my = (cx + 0.5) * gc, (cy + 0.5) * gc
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", f, "TOPLEFT", (mx - r) * kx, -(my - r) * ky)
                t:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", (mx + r) * kx, -(my + r) * ky)
                t.glowAt = { mx, my, r }
                t:Hide()
            end
        end
        for i = ng + 1, #fd.glows do fd.glows[i]:Hide() end
        fd.glowN = ng
    end
    fd.used, fd.segs, fd.pts, fd.wide, fd.gap, fd.id, fd.q = #segs, segs, pts, wide, gap, id, q or ink
    fd.hash, fd.lum, fd.map, fd.squares = KEEP.Hash(pts), KEEP.GroundLum(mapID, pts), mapID, nsq
    fd.kx, fd.ky, fd.frame = kx, ky, f
    KEEP.shareSig = nil
end
-- THE HOVER IS THE FIELD (3 Dec, the user: "I can hover clearly hatched ground in many many places without any
-- hover-action going on"): the quests whose SHOWN field lies at a map point (0..1), for QuestGround.lua's Hover. A set
-- kept on ns (no garbage a tick), or nil: nothing there, or a place's name pointed at (its own hover)
function ns.ToldBlendFieldAt(mapID, x, y)
    if not (BlendOn() and x and y) or hover then return nil end
    local set, any = ns.toldFieldAtSet or {}, false
    ns.toldFieldAtSet = set
    for k in pairs(set) do set[k] = nil end
    local ax, ay = x * 1002, y * 668
    for _, h in ipairs(KEEP.list) do
        local fd = h.field
        if fd and (fd.used or 0) > 0 and fd.look and fd.id and (not mapID or not fd.map or fd.map == mapID) and h.frame:IsShown()
           and (not h.host.IsShown or h.host:IsShown()) and not set[fd.id] and KEEP.InField(fd, ax, ay) then
            set[fd.id], any = true, true
        end
    end
    return any and set or nil
end
-- every field on show now: { id, look, spots, segs (each with show), wide, col (as coloured), night, alpha, frame }
function ns.ToldBlendFields()
    local out = {}
    for _, h in ipairs(KEEP.list) do
        local fd = h.field
        if fd and (fd.used or 0) > 0 and fd.look and h.frame:IsShown() and (not h.host.IsShown or h.host:IsShown()) then
            out[#out + 1] = { id = fd.id, look = fd.look, spots = fd.spots, segs = fd.segs, wide = fd.wide, gap = fd.gap,
                              col = fd.col, night = fd.night, lum = fd.lum, squares = fd.squares, slots = fd.slots,
                              used = fd.used, alpha = h.frame.GetAlpha and h.frame:GetAlpha() or 1, frame = h.frame,
                              glows = fd.glows, glowN = fd.glowN, up = fd.up }
        end
    end
    return out
end

-- TWO LOOKS (30 Nov, from the record of the hover's lag: every change of what is pointed at laid all of the quest
-- layer again, 22 ms a time in the game and up to 102, of which this block 15 and up to 91).
-- The WHOLE look (ns.ToldBlendDraw, from As told's Draw) lays every name and every tick at rest on the pen's own frame
-- and writes down in LAID how each asked-for part is laid. The ASK look (ns.ToldBlendAsk, from As told's Tick when only
-- what is asked for changed: no Draw at all) shows and hides: a quest's tick at rest against its heavier one, its
-- place's underline, its hatching and the directions, each on a kept frame of its own, laid the first time it is asked
-- for and not again until the next whole look (hatching: until its own key changes).
-- TOLD APART (the user, 1 Dec, in game, of two quests shown by their icons and one picked: "Its abit hard to tell between
-- quests uknow". Their colours were the palette's purple, magenta and red: as thin strokes mixed with ink on Westfall's
-- gold, one mauve; and 17 quests shared the ten colours. Of the sheet of five ways, mockups/told-marks/apart.jpg:
-- "Bolder + a lean, we can try. We end up with an issue where the hatching is starting to look like tics tho".)
--   A LEAN A QUEST: by the place of its colour in the spots' palette, dealt so two colours close to each other never
--   lean alike. None stands upright: upright is the tick's alone. (50 degrees was every quest's.)
--   BOLDER: every asked quest in a wider pen, the colour nearly whole on a fine dark edge, six strokes where ten
--   were. The edge is finer than a tick's (a tick's is 1.7 times its colour, this 1.4), so a stroke is not a tick.
--   (A quest picked or in focus was first left light, all its ground in bold being loud: the user, the same day, with
--   a shot: "picking red leather bandanas almost wiped it off the map". The quest you are on is never the faintest.)
local LEAN = { 38, 38, 16, 16, 60, 142, 142, 60, 38, 60 }
local function Ask(S, light)
    local host, W, H, mapID = S.host, S.W, S.H, S.mapID
    -- (the first look's asked parts: none in its own frame, one at least each next frame, more while PENMEMO.ROOM lasts)
    local later = false
    local function Room(key, field)
        if not S.first or KEEP.Has(host, key, field) then return true end
        -- (the directions' work left goes first: nothing new here while it lasts)
        if not light or #PENMEMO.jobs > 0 then later = true return false end
        if PENMEMO.Room() then
            PENMEMO.work = PENMEMO.work + 1
            return true
        end
        later = true
        return false
    end
    local R = ns.toldRec      -- (the first look's recorder, Lab/MarksDev.lua: nil without the dev copy)
    if TITLE.State then pcall(TITLE.State) end
    QM.layMap = mapID
    local asked = Asked()
    local cols, ink = S.cols, S.ink
    -- the asked quests' objectives with many spawns, hatched in the quest's colour: off every name, as all hatching is.
    -- (First of the four: a kept hatching is found before anything takes a frame over)
    if R then R.In("hatching") end
    if S.hatch and next(asked) then
        if not S.nameBoxes then
            S.nameBoxes = ns.ToldNameBoxes and ns.ToldNameBoxes(mapID) or {}
            S.boxes = 0
            for _, b in ipairs(S.nameBoxes) do S.boxes = S.boxes + b[1] + b[2] * 3 + b[3] * 5 + b[4] * 7 end
        end
        local nameBoxes = S.nameBoxes
        -- (each quest by how it is asked for, How above. It was 1,100 strokes shared by all, the ones that stay first:
        -- four pinned on Westfall took them and a fifth pointed at got 32 pen pieces. Now what a quest may take never
        -- depends on a pointer passing, so a staying quest's hatching is still not laid again for it)
        local ids, hows, n = {}, {}, { hot = 0, forth = 0, stay = 0 }
        local dim = RULE.dim / 100
        for id in pairs(asked) do
            local q = S.quests[id]
            if q and Level(id) == 3 then
                local many = 0
                for _, k in ipairs(q.keys) do
                    if #q.by[k] > FEW() then many = many + 1 end
                end
                if many > 0 then
                    ids[#ids + 1] = id
                    hows[id] = How(id)
                    n[hows[id]] = n[hows[id]] + 1
                    q.many = many
                end
            end
        end
        table.sort(ids)
        -- (who steps back: every hatching but the ones pointed at; nothing pointed at, every one but those in focus)
        local front = n.hot > 0 and "hot" or n.forth > 0 and "forth" or nil
        -- (the fields shown by this look, for the shared ground: KEEP.Shares after the loop)
        KEEP.shown = KEEP.shown or {}
        for i = #KEEP.shown, 1, -1 do KEEP.shown[i] = nil end
        for _, id in ipairs(ids) do
            local q, how = S.quests[id], hows[id]
            -- what is hatched: all its ground
            local parts, grounds = {}, {}
            for _, k in ipairs(q.keys) do
                local pts = q.by[k]
                if #pts > FEW() then
                    grounds[#grounds + 1] = { k, pts }
                    parts[#parts + 1] = ("%s:%d:%.4f:%.4f"):format(k, #pts, pts[1][1], pts[#pts][2])
                end
            end
            -- THE 30 NOV PEN, BAKED: its pieces, one kept frame a quest, laid only when the map's size, its spots, the names
            -- it keeps off or its colour change; how it is asked for (the others stepping back) and the hour only show,
            -- hide and colour. Nothing here for the pointer to lay
            do
                local spots = {}
                for _, g in ipairs(grounds) do
                    for _, p in ipairs(g[2]) do spots[#spots + 1] = p end
                end
                local qc = cols[id]
                local key = table.concat({ "f2", mapID, id, W, H, S.boxes, table.concat(parts, "|"),
                                           qc and ("%.3f:%.3f:%.3f"):format(qc[1], qc[2], qc[3]) or "-",
                                           ("%.3f:%.3f:%.3f"):format(ink[1], ink[2], ink[3]) }, ";")
                local shape = table.concat({ "f2", mapID, id, S.boxes, table.concat(parts, "|"),
                                             qc and ("%.3f:%.3f:%.3f"):format(qc[1], qc[2], qc[3]) or "-",
                                             ("%.3f:%.3f:%.3f"):format(ink[1], ink[2], ink[3]) }, ";")
                local keep, laid, place
                if Room(key, true) then keep, laid, place = KEEP.Take(host, "f" .. id, key, "field", shape) end
                if keep and place then
                    if R then R.In("hatching placed anew") end
                    KEEP.FieldPlace(keep, W, H)
                    if R then R.Out() end
                elseif keep and not laid then
                    local t0 = debugprofilestop and debugprofilestop()
                    if R then R.In("hatching laid anew") end
                    for i = 1, #keep.pool.quads do keep.pool.quads[i]:Hide() end
                    keep.pool.used = 0
                    KEEP.FieldLay(keep, spots, id, qc, ink, nameBoxes, W, H, mapID)
                    keep.field.spots = spots      -- (the marks run writes them down: sheets drawn on the real spawns)
                    keep.field.shape = shape
                    keep.count = keep.field.used
                    if R then R.Out() end
                    if t0 and ns.CostAdd then ns.CostAdd("Blend hatch laid anew", t0) end      -- (for /bfi check, as the strokes were)
                end
                local up = how ~= "stay"
                -- (the hour in tenths: the ink's colour follows the night as the map turns, a recolour, never a lay)
                local lk = "pen:" .. math.floor(KEEP.Night() * 10 + 0.5) .. (up and ":u" or "") .. ":" .. KEEP.CreditKey(id)
                if keep and not (keep.field and keep.field.lookKey == lk) then
                    KEEP.FieldLook(keep, "pen", up)
                    if keep.field then keep.field.lookKey, keep.field.lastLk = lk, lk end
                end
                if keep and keep.field and keep.field.used > 0 then KEEP.shown[#KEEP.shown + 1] = keep end
                if keep and keep.frame.SetAlpha then keep.frame:SetAlpha((front and how ~= front) and dim or 1) end
            end
        end
        KEEP.Shares(KEEP.shown)
    end
    if R then R.Out() R.In("ways asked") end
    -- the directions: the picked quest's and the pointed one's, laid by DrawWays as the whole look lays them, on a
    -- kept frame for each pair. (The whole look's own, on the pen's frame, go out of sight the first time)
    local wa = ns.toldWaysArgs
    if light and wa and wa[1] == host and wa[4] == mapID then
        if not S.waysOff then
            S.waysOff = true
            QM.PenBegin("way")
            QM.PenEnd("way")
        end
        local lead = ns.ToldLeadId and ns.ToldLeadId()
        if lead and ns.ToldLeadHow and ns.ToldLeadHow(lead) == "follows" then lead = nil end
        -- (the pointer alone lays nothing again: every quest's directions are there at rest. A delivery's show only while
        -- it is picked or pointed at, so that one is in the key)
        local pt = ns.toldPointed
        if pt and not (ns.ToldCarried and ns.ToldCarried(pt)) then pt = nil end
        local keep, laid = KEEP.Take(host, "ways", table.concat({ "w", S.stamp, tostring(lead or 0), tostring(pt or 0), ns.ToldBlendWayKey(mapID) }, ";"), "way")
        if not laid then
            KEEP.Onto(keep, function() QM.DrawWays(wa[1], wa[2], wa[3], wa[4], wa[5]) end)
        end
    end
    if R then R.Out() R.In("ticks asked") end
    -- each asked quest's tick: the one at rest out of sight, its heavier one on a kept frame
    -- (a raised quest's tick goes altogether, KEEP.TickGone; one asked by the pointer alone keeps its heavier tick)
    for _, t in ipairs(S.ticks) do
        local gone = KEEP.TickGone(t.id)
        local on = (asked[t.id] and not gone) and true or false
        -- (its heavier tick not laid yet on a first look: the one at rest stays till it is)
        if on and not Room("t;" .. S.stamp .. ";" .. t.key) then on = false end
        local st = gone and "g" or on and "o" or "r"
        if t.st ~= st then
            t.st, t.on = st, on
            for _, q in ipairs(t.quads) do q:SetShown(st == "r") end
        end
        if on then
            local keep, laid = KEEP.Take(host, "t" .. t.key, "t;" .. S.stamp .. ";" .. t.key, "blend")
            if not laid then KEEP.Onto(keep, t.lay) end
        end
    end
    if R then R.Out() R.In("underlines asked") end
    -- the underline of each place with a quest asked for
    for _, pl in ipairs(S.places) do
        local any = false
        for _, id in ipairs(pl.ids) do
            if asked[id] then any = true break end
        end
        if any and Room("u;" .. S.stamp .. ";" .. pl.name) then
            local keep, laid = KEEP.Take(host, "u" .. pl.name, "u;" .. S.stamp .. ";" .. pl.name, "mark")
            if not laid then KEEP.Onto(keep, pl.under) end
        end
    end
    if R then R.Out() end
    if later then
        PENMEMO.Later()
    elseif #PENMEMO.jobs == 0 and not PENMEMO.waysLate then
        S.first, PENMEMO.first = nil, nil      -- (all of the first look laid)
    end
end
-- only what is asked for changed since the whole look (As told's Tick): shown and hidden, nothing else laid. false: no
-- whole look to go by, and As told draws whole
function ns.ToldBlendAsk(host, mapID)
    local S = LAID
    if not (S and BlendOn() and WAY_PEN and S.host == host and S.mapID == mapID) or ns.ToldUnderDungeon() then return false end
    local t0 = debugprofilestop and debugprofilestop()
    KEEP.serial = KEEP.serial + 1
    PENMEMO.Clock()
    local spread = S.first or #PENMEMO.jobs > 0
    Ask(S, true)
    local R = ns.toldRec      -- (the first look's recorder, Lab/MarksDev.lua: nil without the dev copy)
    if R then R.In("kept frames shown") end
    KEEP.Rest(host)
    if R then R.Out() end
    if spread then PENMEMO.Spread() end
    if t0 and ns.CostAdd then ns.CostAdd("Blend ask only", t0) end
    return true
end
function ns.ToldBlendKeepErr() return KEEP.err end      -- (for the dry runs)
-- what the whole look depends on beside what is asked for (As told's Tick: this the same, a change is the ASK look's)
function ns.ToldBlendBaseKey()
    if not BlendOn() then return nil end
    -- (the share of its spots that makes a quest a place's, WorldLog.lua's: it moves ticks between places and the title)
    return "h:" .. RULE.hue .. ":" .. tostring(ns.QuestVersion and ns.QuestVersion() or 0)
        .. ":" .. RULE.share .. ":" .. ns.ToldBlendHatchAt() .. ":" .. ns.ToldBlendXUpTo() .. (ns.ToldUnderDungeon() and ":d" or "")
        .. ":g" .. ns.ToldGlowKey()      -- (a glowing name's shown squares changed: laid again)
end

-- Laid by As told's Draw at the end of its marks, in the pen's "ring" pass. Returns how many places it marked.
-- THE ZONE'S OWN QUESTS (idea A; the user, 30 Nov, with ticks drawn by hand under the world map's "Westfall": "Matches
-- my idea for it"; 1 Dec: "yes no doubt, do it. Place the ticks top left under the title, we solve small map
-- tomorrow."). A quest spread over the zone is no farm's: WorldLog.lua files it under the zone's own name, and its
-- tick hangs under the map's lettered title (WorldPanel.lua's, asked by ns.WorldTitleButton), on a frame of our own:
-- the tally's stroke the tracker's pinned quest has, in the quest's colour on a dark edge. No title on screen (the
-- docked and the small map): no ticks for them yet, said to the user.
-- THE TICK ROW (the user, 7 Dec: "Temp solution for the ticks under title: Make them default top left corner of the small
-- map ... moveable (whole row) with a click and drag. Diamond in front of them cycles all in layers"): the zone's own
-- quests go to ToldTickRow.lua's row, on every map size, a diamond first. TITLE stays the shared state the place
-- pointer reads (ns.ToldBlendPoint): ids, over (a tick's number, 0 the diamond), frame (the row's), n. The ticks under
-- the title (1 to 5 Dec) are gone with it: new replaces old
local function TitleTicks(S, cols)
    local pl = S and S.zone
    if not (pl and #pl.ids > 0 and ns.ToldTickRowLay) then
        if ns.ToldTickRowLay then ns.ToldTickRowLay(TITLE, nil) end
        TITLE.ids, TITLE.over = nil, false
        return 0
    end
    return ns.ToldTickRowLay(TITLE, pl.ids, cols) or 0
end
-- each tick of the row in its quest's layer (laid again when the marks change: ns.ToldPinMarksNow, Ask)
function TITLE.State()
    if ns.ToldTickRowState then ns.ToldTickRowState() end
end
-- (for the checks: the zone's own quests of the look laid, and how many ticks hang under the title)
function ns.ToldBlendZone() return LAID and LAID.zone and LAID.zone.ids or nil, TITLE.ids and #TITLE.ids or 0 end
function ns.ToldBlendDraw(host, W, H, mapID)
    ns.toldPenOnto = nil
    local R = ns.toldRec      -- (the first look's recorder, Lab/MarksDev.lua: nil without the dev copy)
    if R then R.In("the pen begun (blend)") end
    QM.PenBegin("blend")
    if R then R.Out() end
    KEEP.serial = KEEP.serial + 1
    if not (BlendOn() and WAY_PEN and host and host.CreateTexture and mapID) or ns.ToldUnderDungeon() then
        TitleTicks(nil)
        QM.PenEnd("blend")
        KEEP.Rest()
        LAID = nil
        PENMEMO.first = nil
        ns.toldHandOfHis = nil
        return 0
    end
    KEEP.stamp = KEEP.stamp + 1
    local S = { host = host, W = W, H = H, mapID = mapID, stamp = KEEP.stamp, ticks = {}, places = {}, unlaid = {} }
    -- (THE HITCH, round two: the first look of a map lays its names and ticks; what is asked for (hatching, a heavier tick,
    -- an underline) at the next frames, Ask's Room. Nothing of this map was on the paper before, so nothing goes)
    S.first = not PENMEMO.Seen(host, mapID) or (LAID and LAID.first and LAID.host == host and LAID.mapID == mapID) or nil
    -- (THE FIRST LOOK'S RECORDER, Lab/MarksDev.lua: nil without the dev copy, one test a part then, nothing made)
    if R and S.first then R.FirstOfMap() end
    -- (the marks run's audit, Lab/MarksRun.lua: what was laid where, read back; nil in play, nothing kept)
    if ns.toldAudit then ns.toldAudit.places, ns.toldAudit.map = {}, mapID end
    QM.layMap = mapID
    if R then R.In("ink, colours, boxes") end
    local hue = RULE.hue / 100
    local ink = Ink(mapID)
    local cols = ns.QuestGroundColours and ns.QuestGroundColours(mapID) or {}
    PinColours(cols)
    local rows = ns.ToldStrokes and ns.ToldStrokes[mapID] or {}
    local feet = ns.PaintedNameFeet and ns.PaintedNameFeet[mapID]
    local hands = setmetatable({}, { __index = function(_, k)
        return (ns.HandNames and ns.HandNames[mapID] and ns.HandNames[mapID][k])
            or (ns.HandNamesHis and ns.HandNamesHis[mapID] and ns.HandNamesHis[mapID][k]) or nil
    end })
    local boxes = Boxes(mapID)
    -- each quest's spots as the spots draw them: the lone ones (an X, a few dots), and the many (hatched)
    if R then R.Out() R.In("quests' spots (QuestsOf)") end
    local quests = QuestsOf(mapID)
    if R then R.Out() end
    local n = 0
    -- (the zone's own quests have no place on the map: their ticks go under its title, TitleTicks)
    local onMap = {}
    if R then R.In("places: the rest") end
    for _, pl in ipairs(Places(mapID)) do
        if pl.zone then S.zone = pl else onMap[#onMap + 1] = pl end
    end
    -- A LONE X RESTS WHERE IT STANDS (the user, 6 Dec: "Clicking marks that have no place-assosiated ticks. Say, just an
    -- X with no placename connected. This removes the X, and all thats left on the map is the tick under the title";
    -- my pick, "Yeah, for now"). A quest of the zone's own whose every mark is an X: its rest tick stands at its X's
    -- spot (at most three), laid as a place's tick, not under the title. Its click and tooltip are the title tick's
    -- (the zone's name). The zone's other quests keep their ticks under the title
    if S.zone and #S.zone.ids > 0 then
        local up = ns.ToldBlendXUpTo and ns.ToldBlendXUpTo() or 1
        local zn = S.zone.name
        local keep = { place = S.zone.ids.place }
        for _, id in ipairs(S.zone.ids) do
            local q = quests[id]
            local spots, allX = {}, q and q.keys and #q.keys > 0 or false
            for _, k in ipairs(allX and q.keys or {}) do
                if #q.by[k] > up then allX = false break end
                for _, p in ipairs(q.by[k]) do spots[#spots + 1] = p end
            end
            if allX and #spots > 0 then
                for i = 1, math.min(3, #spots) do
                    onMap[#onMap + 1] = { name = zn, ids = { id, place = zn }, spot = { spots[i][1] * 1002, spots[i][2] * 668 } }
                end
            else
                keep[#keep + 1] = id
            end
        end
        local z = {}
        for k, v in pairs(S.zone) do z[k] = v end
        z.ids = keep
        S.zone = z
    end
    if R then R.Out() end
    ns.toldHandOfHis = { mapID = mapID }      -- (his places our hand writes this lay: ns.ToldHandWritesHis)
    -- (every name is laid before any tick, so a tick keeps off a name laid after its own: our hand's names go in the
    -- places' order, and Furlbrow's Pumpkin Farm's tick stood in "The Jansen Stead", laid after it, 5 Dec)
    local later = {}
    if R then R.In("names placed: the rest") end
    for _, pl in ipairs(onMap) do
        local under                  -- (lays this place's underline: for the ASK look, on a kept frame)
        ns.toldCurQuests = pl.ids
        local r = rows[pl.name]
        local his = r and Place(r) and true or false
        -- (his letters' squares watched: when the pencil shows more of them the names are laid again, ns.ToldGlowWatch)
        if his and not pl.spot then ns.ToldGlowWatch(mapID, pl.name) end
        local X0, X1, Y
        local TA = 0                 -- (the name's turn, radians: our hand's water names)
        local seed = NameSeed(pl.name)
        -- (where the name stands: his letters' own place, else the place's middle, else the group's first spot)
        local cx, cy
        if his then
            local bx0, by0, bx1, by1 = ns.ToldNameBox(mapID, pl.name)
            if bx0 then cx, cy = (bx0 + bx1) / 2 / 1002, (by0 + by1) / 2 / 668 else cx, cy = (r[1] + r[2]) / 2, r[3] - 7 / 668 end
        else
            local b = boxes[pl.name]
            if b and b.x then cx, cy = b.x, b.y else cx, cy = pl.x, pl.y end
        end
        if pl.spot then
            -- (A LONE X RESTS WHERE IT STANDS, above: no name, the tick's middle on the X's spot)
            X0, X1, Y = pl.spot[1] - TICK.inset, pl.spot[1] + TICK.inset, pl.spot[2] - TICK.top - TICK.len / 2
            pl.box = { pl.spot[1] - 1, pl.spot[2] - 1, pl.spot[1] + 1, pl.spot[2] + 1 }
        elseif his and (HisShows(mapID, r, pl.name) or not hands[pl.name]) and Stands(mapID, pl.name, r) then
            -- (his letters, as they stand in the art or lifted on blank paper: the ticks under their foot)
            X0, X1, Y = r[1] * 1002, r[2] * 1002, (feet and feet[pl.name] or r[3]) * 668
            local bx0, by0, bx1, by1 = ns.ToldNameBox(mapID, pl.name)
            if not bx0 then bx0, bx1, by1 = X0, X1, Y by0 = by1 - 13 end
            pl.box = { bx0, by0, bx1, by1 }
            -- (D: a place with work, his letters standing in the art, gets our hand's glow behind them. Lifted on blank
            -- paper they carry his own glow already)
            if HisShows(mapID, r, pl.name) then ns.ToldNameGlow(host, W, H, mapID, pl.name) end
            ns.ToldHitAdd(mapID, (bx0 + bx1) / 2, (by0 + by1) / 2, (bx1 - bx0) / 2 + 2, (by1 - by0) / 2 + 2, 0, pl.ids)
            if ns.ToldHandUnderline then
                local x0, x1, uy = r[1], r[2], (Y + 0.5) / 668
                under = function() ns.ToldHandUnderline(host, W, H, x0, x1, uy, LAYER.paint, seed % 977 + math.floor(x0 * 100003), Y / 668) end
            end
        elseif cx and hands[pl.name] then
            -- (our hand, where he lettered none or the paper is still blank: underlined by the hand itself when asked)
            local hr = hands[pl.name]
            -- (off the painter's busy art, where the place's middle is his drawing: Data/HandNamesQuiet.lua, the
            -- user, 5 Dec, "Raven Hill cementary placename sitws on top of too much mapart")
            local qt = ns.HandNamesQuiet and ns.HandNamesQuiet[mapID] and ns.HandNamesQuiet[mapID][pl.name]
            if qt then cx, cy = cx + qt[1] / 1002, cy + qt[2] / 668 end
            local _, _, nSize = Tune("names")
            local g = ((hr[11] == 2) and HAND_LAND or HAND_PEOPLE) * nSize * LetterScale()
            local pad = HAND_PAD * g
            local turn = ns.HandNamesLay and ns.HandNamesLay[mapID] and ns.HandNamesLay[mapID][pl.name]
            local turned = turn and turn[1] and math.abs(turn[1]) > 4
            -- HIS DRAWING IS THE MARK (the user, 5 Dec, of "Tower of Althalaxx" in our hand over the painter's own tower:
            -- "SO MUCH MARKING for one quest"; "underline the tower that is drawn there"; picked "Yeah A for sure",
            -- mockups/told-marks/drawn-place/sheet.jpg). Where our letters would cover a drawing of his (Lab/Data/
            -- PaintedHouses.lua), no name: the ticks at the drawing's foot, its underline when asked, it answers the pointer
            local drawn
            if not turned then
                local hw0, hh0, X, Yc, best = hr[1] * g / 2 - pad, hr[2] * g / 2 - pad, cx * 1002, cy * 668, 0.2
                for _, d in ipairs(Drawings(mapID)) do
                    local ox = math.min(X + hw0, d[3]) - math.max(X - hw0, d[1])
                    local oy = math.min(Yc + hh0, d[4]) - math.max(Yc - hh0, d[2])
                    local area = (d[3] - d[1]) * (d[4] - d[2])
                    if ox > 0 and oy > 0 and area > 0 and ox * oy / area > best then drawn, best = d, ox * oy / area end
                end
            end
            if drawn then
                X0, X1, Y = drawn[1] + 1.5, drawn[3] - 1.5, drawn[4] - 1.5
                pl.box = { X0, drawn[2] + 1.5, X1, Y }
                ns.ToldHitAdd(mapID, (X0 + X1) / 2, (pl.box[2] + Y) / 2, (X1 - X0) / 2 + 3, (Y - pl.box[2]) / 2 + 3, 0, pl.ids)
                if ns.ToldHandUnderline then
                    local x0, x1, uy = (X0 - 2) / 1002, (X1 + 2) / 1002, (Y + 1.5) / 668
                    under = function() ns.ToldHandUnderline(host, W, H, x0, x1, uy, LAYER.paint, seed % 977 + math.floor(x0 * 100003)) end
                end
                -- (the ticks just past the drawing's right foot, at the underline's end, never under it like legs)
                X1 = X1 + TICK.inset + 2 + (math.min(TICK.most, #pl.ids) - 1) * TICK.gap
            end
            -- (the name keeps off its own quests' lone spots, always, so the X that shows when one is asked for never
            -- lands on its letters and the name never moves for it. The user's shot, 30 Nov: the X of A Simple Compass
            -- over "Alexston Farmstead")
            if not turned and not drawn then
                local hw, hh = hr[1] * g / 2 - pad + 5, hr[2] * g / 2 - pad + 5
                local X, Yc = cx * 1002, cy * 668
                local top, bottom
                for _, id in ipairs(pl.ids) do
                    local q = quests[id]
                    for _, k in ipairs(q and q.keys or {}) do
                        if #q.by[k] <= FEW() then
                            for _, p in ipairs(q.by[k]) do
                                local px, py = p[1] * 1002, p[2] * 668
                                if math.abs(px - X) < hw and math.abs(py - Yc) < hh then
                                    top, bottom = math.min(top or py, py), math.max(bottom or py, py)
                                end
                            end
                        end
                    end
                end
                if top then
                    -- (up or down, the lesser move; never onto another name, the painter's or one of ours)
                    local up, down = (top - hh - 2) - Yc, (bottom + hh + 2) - Yc
                    local others = ns.ToldNameBoxes and ns.ToldNameBoxes(mapID) or {}
                    local function Hits(move)
                        local y = Yc + move
                        for _, o in ipairs(others) do
                            if X - hw < o[3] and X + hw > o[1] and y - hh < o[4] and y + hh > o[2] then return true end
                        end
                        return false
                    end
                    local first, second = up, down
                    if -up > down then first, second = down, up end
                    local move = first
                    if Hits(first) and not Hits(second) then move = second end
                    -- (both ways onto another name: it stays, and the X steps off its letters instead, QuestGround.lua's
                    -- OffNames. It moved onto the other name: the Tower of Althalaxx's, the user's shots of 5 Dec)
                    if Hits(first) and Hits(second) then move = 0 end
                    cy = math.max(0.02, math.min(0.98, (Yc + move) / 668))
                end
            end
            -- (off every other name, his and ours laid before it, as the creatures' letters are (ns.ToldClear): our
            -- Raptor Grounds lay on his Bramblescar, our Sludge Fen on Boulder Lode Mine, the catcher's Barrens, 5 Dec)
            if not drawn and not turned and ns.ToldClear then
                local hw1, hh1 = hr[1] * g / 2 - pad, hr[2] * g / 2 - pad
                local mx, my = ns.ToldClear(mapID, cx * 1002 - hw1, cy * 668 - hh1, cx * 1002 + hw1, cy * 668 + hh1, pl.name)
                cx, cy = cx + mx / 1002, cy + my / 668
            end
            local before = ns.toldLaid[mapID] and #ns.toldLaid[mapID] or 0
            local ok, done = false, false
            if not drawn then ok, done = pcall(ns.ToldHandLay, host, mapID, pl.name, cx * W, cy * H, "CENTER", W, H, nil, false, false) end
            local laid = ns.toldLaid[mapID]
            local b = ok and done and laid and #laid > before and laid[#laid] or nil
            if b then
                -- (his place in our hand: the painted names piece lifts none over it, never a name twice)
                if his then ns.toldHandOfHis[pl.name] = true end
                local ux, uy = cx * W, cy * H
                under = function() ns.ToldHandLay(host, mapID, pl.name, ux, uy, "CENTER", W, H, nil, false, true, true) end
                if turned then
                    -- (turned along its water, as ns.ToldHandLay lays it: the end of its foot, in its own frame)
                    TA = math.rad(turn[1])
                    local half, down = hr[1] * g / 2 - pad, hr[2] * g / 2 - pad
                    local fx, fy = turn[2] - math.sin(TA) * down, turn[3] + math.cos(TA) * down
                    X0, X1, Y = -half, half, 0
                    pl.at = { fx, fy }
                    pl.box = { b[2], b[3], b[4], b[5] }
                else
                    X0, X1, Y = b[2] + pad, b[4] - pad, b[5] - pad
                    pl.box = { b[2] + pad, b[3] + pad, b[4] - pad, b[5] - pad }
                end
            end
        end
        if not X0 and cx and ns.KalamLetters then
            -- (neither hand has it: the creatures' letters, where the place lies)
            local c = PenAt("ring", host, W, H, "C")
            local l, rr, _, bot = LettersBox(pl.name, 1.0, 1.2)
            local ox, oy = cx * 1002 - (rr - l) / 2, cy * 668
            local mx, my = LayLetters(c, host, pl.name, ox, oy, 1.0, 1, ink, 1, 1.2)
            X0, X1, Y = ox + mx, ox + mx + (rr - l), oy + my + bot
            pl.box = { X0, Y - 12, X1, Y }
            if ns.ToldHandUnderline then
                local x0, x1, uy = X0 / 1002, X1 / 1002, (Y + 1.5) / 668
                under = function() ns.ToldHandUnderline(host, W, H, x0, x1, uy, LAYER.paint, seed % 977) end
            end
        end
        if X0 then
            later[#later + 1] = function()
            ns.toldCurQuests = pl.ids
            n = n + 1
            local c = PenAt("blend", host, W, H, "Cs")
            local pens = {}
            -- (ns.toldTry.tick: looks of the tick being tried in a picture, mockups/told-marks/tick_strip.py, after the
            -- user, 1 Dec: "tics are starting to look like candyworms". nil in the game: the pick becomes the code)
            -- (the tick's look, 5 Dec: the user again, "Consider the ticks look too please, they are candyworms atm". Tried in
            -- game by the marks test run, toldmap.tickLook, no bench switch: "flick" a thinner pen set down full and
            -- lifting; "quill" that flick with its colour aged into the ink; "wash" the tick in ink on a soft stroke of
            -- its colour; "capsule" the look before, the colour on a dark edge. PICKED 5 Dec from the run's shots (run
            -- 2026-12-05_140432, Westfall, Redridge, the Barrens, enlarged): the flick is the default, a tally's pen
            -- stroke where the capsule read as a worm; quill and wash looked like it or like the capsule at that size)
            local tl = "flick"      -- (the tick's look: settled, 7 Dec)
            local try = ns.toldTry and ns.toldTry.tick
                or (tl == "flick" and { core = 1.3, edge = 2.0, coreOn = 1.6, edgeOn = 2.4, flick = 0.75 })
                or (tl == "quill" and { core = 1.3, edge = 2.0, coreOn = 1.6, edgeOn = 2.4, flick = 0.75, mute = 0.45 })
                or (tl == "wash" and { core = 1.1, coreOn = 1.4, edge = 3.4, edgeOn = 3.8, wash = 0.5 })
                or nil
            local function Pen(which)
                if try then return PenAt("blend", host, W, H, "Cs", nil, try[which] or WIDE[which]) end
                -- (turned to a kept frame: a pen of that frame's, never the one kept here for the pen's own)
                if ns.toldPenOnto then return PenAt("blend", host, W, H, "Cs", nil, WIDE[which]) end
                pens[which] = pens[which] or PenAt("blend", host, W, H, "Cs", nil, WIDE[which])
                return pens[which]
            end
            local count = math.min(TICK.most, #pl.ids)
            -- (the name's own frame: along its foot and down from it; a turned name's from the middle of its foot)
            local ox, oy = 0, 0
            if pl.at then ox, oy = pl.at[1], pl.at[2] end
            local ca, sa = math.cos(TA), math.sin(TA)
            local function In(pts)
                if not pl.at then return pts end
                local out = {}
                for i, q in ipairs(pts) do out[i] = { ox + q[1] * ca - q[2] * sa, oy + q[1] * sa + q[2] * ca } end
                return out
            end
            local top = Y + TICK.top
            local span = (count - 1) * TICK.gap
            -- (under the end of the name's foot, as the ladder's ticks; where the painter drew a house or a tower
            -- there, under its start, else its middle: on his drawing a tick is lost. The user, 30 Nov: "tick
            -- dissapears abit under alextons farmstead")
            local last = X1 - TICK.inset
            if not pl.at then
                -- (nor on another name's letters: Furlbrow's Pumpkin Farm's tick stood in "The Jansen Stead" just under
                -- it, the marks run's Westfall, 5 Dec. Its own name's box, which holds its middle, is no bar)
                local mx, my = (X0 + X1) / 2, Y - 4
                local names = {}
                for _, o in ipairs(ns.ToldNameBoxes and ns.ToldNameBoxes(mapID) or {}) do
                    if not (mx > o[1] and mx < o[3] and my > o[2] and my < o[4]) then names[#names + 1] = o end
                end
                local function Free(x1, lettersOnly)
                    for _, d in ipairs(lettersOnly and {} or Drawings(mapID)) do
                        if x1 + 2.5 > d[1] and x1 - span - 2.5 < d[3] and top + TICK.len + 1 > d[2] and top - 1 < d[4] then return false end
                    end
                    for _, o in ipairs(names) do
                        if x1 + 1 > o[1] and x1 - span - 1 < o[3] and top + TICK.len > o[2] and top < o[4] then return false end
                    end
                    return true
                end
                local tries = { last, X0 + TICK.inset + span, (X0 + X1) / 2 + span / 2 }
                local found
                for _, x1 in ipairs(tries) do
                    if Free(x1) then found = x1 break end
                end
                -- (nowhere free of both: off the letters at least, a house may lose an edge, a word may not)
                pl.cramped, pl.onLetters = nil, nil
                if not found then
                    pl.cramped = true
                    for _, x1 in ipairs(tries) do
                        if Free(x1, true) then found = x1 break end
                    end
                    pl.onLetters = not found
                end
                last = found or last
            end
            local ax, ay = In({ { last, Y } })[1][1], In({ { last, Y } })[1][2]
            if ns.toldAudit and ns.toldAudit.places then
                local t0, t1 = last - span - TICK.lean - 1, last + TICK.lean + 1
                local bx0, by0, bx1, by1 = 1e9, 1e9, -1e9, -1e9
                for _, q in ipairs(In({ { t0, top }, { t1, top }, { t0, top + TICK.len }, { t1, top + TICK.len } })) do
                    bx0, by0, bx1, by1 = math.min(bx0, q[1]), math.min(by0, q[2]), math.max(bx1, q[1]), math.max(by1, q[2])
                end
                local list = ns.toldAudit.places
                list[#list + 1] = { name = pl.name, ids = pl.ids, shown = count, tick = { bx0, by0, bx1, by1 }, box = pl.box,
                    turned = pl.at and true or false, cramped = pl.cramped, onLetters = pl.onLetters }
            end
            for i = 1, count do
                local id = pl.ids[i]
                -- (at rest here, on the pen's own frame; asked for, heavier, by the ASK look on a kept frame: the same
                -- waver for both, a quest's own)
                local function Lay(on)
                    local U = Rnd(7 + seed + i * 131)
                    local pc = ns.toldPenOnto and PenAt("blend", host, W, H, "Cs") or c
                    local col = cols[id] and Mix(ink, cols[id], on and math.max(hue, 0.9) or hue) or ink
                    local bx = last - (count - i) * TICK.gap + U(-0.25, 0.25)
                    local tall = TICK.len + U(-0.5, 0.4) + (on and 0.8 or 0)
                    local pts = Anchored(pc, ax, ay, In(Curve(bx - TICK.lean / 2, top + tall, bx + TICK.lean / 2, top, 0.2, 6, U, 0.08)))
                    -- (its quest's colour on a dark edge, as the spots' dots are: a thin line of colour alone sank into
                    -- Westfall's gold, and into the painter's ridges)
                    local dark, hand = { ink[1] * 0.75, ink[2] * 0.75, ink[3] * 0.75 }, nil
                    if try then
                        if try.mute and cols[id] then col = Mix(ink, cols[id], try.mute) end
                        if try.flick then       -- (drawn from its head down, lifting)
                            local rev = {}
                            for j = #pts, 1, -1 do rev[#rev + 1] = pts[j] end
                            pts = rev
                            hand = { seed = seed + i * 31, w = 1, weight = 1, tooth = 0.02, flick = try.flick }
                        end
                    end
                    if try and try.wash then
                        -- (tried: the tick in ink, its quest's colour a soft wider stroke under it)
                        if cols[id] then PenStroke(Pen(on and "edgeOn" or "edge"), pts, col, try.wash, nil, hand) end
                        local core = Pen(on and "coreOn" or "core")
                        core.over = 1
                        PenStroke(core, pts, dark, 1, nil, hand)
                    else
                    if cols[id] then PenStroke(Pen(on and "edgeOn" or "edge"), pts, dark, on and 1 or 0.92, nil, hand) end
                    -- (the colour a layer over its edge, the strike a layer over the colour: Pair's c.over)
                    local core = Pen(on and "coreOn" or "core")
                    core.over = 1
                    PenStroke(core, pts, col, 1, nil, hand)
                    end
                    if QuestDone(id, pl.name) then
                        local was = pc.over
                        pc.over = 2
                        PenStroke(pc, Anchored(pc, ax, ay, In(Curve(bx - 2.6, top + tall * 0.62, bx + 2.6, top + tall * 0.3, 0.1, 6, U, 0.06))), ink, 0.95)
                        pc.over = was
                    end
                end
                local from = c.pool.used
                Lay(false)
                local quads = {}
                for k = from + 1, c.pool.used do quads[#quads + 1] = c.pool.quads[k] end
                S.ticks[#S.ticks + 1] = { id = id, key = id .. ":" .. n, quads = quads, on = false, lay = function() Lay(true) end }
                -- (each tick its own target, its quest alone, by its place's name: the user, 6 Dec, "give the ticks
                -- individual hitboxes, so you can click/show just one by individualy, or all at that name by the
                -- nameclick". The smaller box wins over the name's. None for a tick that is away)
                if not KEEP.TickGone(id) then
                    local tm = In({ { last - (count - i) * TICK.gap, top + TICK.len / 2 } })[1]
                    ns.ToldHitAdd(mapID, tm[1], tm[2], TICK.gap / 2 + 0.5, TICK.len / 2 + 3, TA, { place = pl.name, id })
                end
            end
            -- (the ticks can be pointed at with their name: one target, never a tick alone)
            local half = span / 2 + 4
            local mid = In({ { last - span / 2, top + TICK.len / 2 } })[1]
            ns.ToldHitAdd(mapID, mid[1], mid[2], half, TICK.len / 2 + 3, TA, pl.ids)
            end
        end
        if under then S.places[#S.places + 1] = { name = pl.name, ids = pl.ids, under = under } end
        -- (a place whose name stands nowhere on the map, neither hand's: no ticks. Kept for the marks run's rows)
        if not X0 then S.unlaid[#S.unlaid + 1] = pl.name end
    end
    if R then R.Out() R.In("ticks") end
    for _, f in ipairs(later) do f() end
    ns.toldCurQuests = nil
    if R then R.Out() R.In("the pen laid (blend)") end
    QM.PenEnd("blend")
    if R then R.Out() R.In("title ticks") end
    S.quests, S.cols, S.ink, S.hatch, S.n = quests, cols, ink, true, n
    pcall(TitleTicks, S, cols)
    if R then R.Out() end
    LAID = S
    PENMEMO.Seen(host, mapID, true)
    ns.toldBlendUnlaid = S.unlaid
    if ns.toldAudit then ns.toldAudit.title, ns.toldAudit.unlaid = S.zone and S.zone.ids or {}, S.unlaid end
    if R then R.In("asked: the rest") end
    Ask(S, false)
    if R then R.Out() R.In("kept frames shown") end
    KEEP.Rest(host)
    if R then R.Out() end
    return n
end
-- (timed for /bfi check, "Blend draw" and within it "Blend hatch laid anew": the hover's lag came back after the
-- hatching was kept, the user, 30 Nov, "lag is still bad whenever i hover something", so what a hover costs is
-- recorded in the game now, not reckoned offline. /toldmap lag writes down the next 600 frames one by one)
do
    local draw = ns.ToldBlendDraw
    ns.ToldBlendDraw = function(host, W, H, mapID)
        local t0 = debugprofilestop and debugprofilestop()
        local n = draw(host, W, H, mapID)
        if t0 and ns.CostAdd then ns.CostAdd("Blend draw", t0) end
        return n
    end
end

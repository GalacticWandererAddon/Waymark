local _, ns = ...

-- As told (the Lab; the user's go-ahead 2026-11-11: "a new and immersive way to quest"). The map pencils in only
-- what a quest giver TOLD you: a place named in the quest's own words gets a pencil ring with those words by it,
-- "north-west of Sentinel Hill" an arrow from Sentinel Hill, "northern Westfall" a patch of hatching over the
-- north of Westfall, "to the south" an arrow from where you stood when it was said. A quest that names nothing
-- gets nothing: no dots, no coordinates, nothing the giver didn't say ([[bfi-design-direction]]: no hand-holding).
--
--   AsToldRead.lua reads the words (no game calls: luajit tools/as_told_test.lua). This file keeps what was said
--   (WaymarkCharDB.told, per character: the words as the giver said them, who, where you stood), draws it on the
--   Battlefield Map, and holds the note "What I've been told" (/told): every quest in the log with the sentences
--   that say where, and under a quest the ones handed in just before it, so a long chain reads as one telling.
--
--   English clients only (the reader knows directions as English words).
--
--   Since 2026-11-12 the words live in the panel (AsToldPanel.lua), not on the map and not in a paper note. Since
--   2026-12-07 the map's marks are the quest marks' (QuestMarks.lua, Settings > Quests > Quest marks), drawn from
--   what this file gathers; As told's own rings, arrows and names went.
--   /told           the panel, shown or hidden      /told on | off      As told on or off
--   /told story     the story so far of the leading quest's chain
--   /told next      a wheel notch on the panel: the list of quests, then the next one in it (for a macro or a key)
--   /told list      the list of quests, open or shut
--   /told read      (dev) what was read from each quest in the log, in the chat

local KEEP_DONE = 200     -- handed-in quests kept for the chains, the oldest dropped first
-- A chain is only what the game itself says is one: handed in, and the giver's next quest opens by itself, in the
-- same breath. Picking up three quests in a minute is not a chain (the first edition went by the clock: wrong).
local CHAIN_GAP = 2
local RATE = 0.3

local DEFAULTS = { on = true, map = true, alpha = 90, size = 12, panel = true, backdrop = true, scale = 100 }
-- Out of the Lab for 1.3 on 2026-11-14 (the user: the panel and how it acts are done). Its settings are the
-- addon's own (ns.db.told; DEFAULTS in BattlefieldInfo.lua, the same as DEFAULTS here, which only stands in before
-- the settings are read), carried over once from the Lab's store where a dev copy had them there.
local function Cfg()
    local c = ns.db and ns.db.told
    if not c then return DEFAULTS end
    local old = WaymarkDB and WaymarkDB.lab and WaymarkDB.lab.told
    if old and not old.moved then
        for k, v in pairs(old) do c[k] = v end
        old.moved = true
    end
    return c
end
ns.ToldCfg = Cfg

local function Book()
    WaymarkCharDB = WaymarkCharDB or {}
    local t = WaymarkCharDB.told
    if not t then
        t = { quests = {} }
        WaymarkCharDB.told = t
    end
    return t
end

-- The places and the reading ---------------------------------------------------------------------------------

local index
local contOf = {}
local function Cont(mapID)
    if not mapID then return nil end
    if contOf[mapID] == nil then
        local info = C_Map.GetMapInfo(mapID)
        contOf[mapID] = info and info.parentMapID or false
    end
    return contOf[mapID] or nil
end

local function Index()
    if index then return index end
    local all = (ns.MapEdition and ns.MapEdition() == "Era" and ns.MapOverlaysEra) or ns.MapOverlays or {}
    local places = ns.AsToldPlaces(all, function(id)
        return C_Map.GetAreaInfo and C_Map.GetAreaInfo(id)
    end, function(id)
        local info = C_Map.GetMapInfo(id)
        if info then return info.name, info.parentMapID end
    end)
    -- (the gazetteer, where it exists: every named area at its real place, mines and towers the overlays don't
    -- name. A place the overlays also know keeps the gazetteer's spot: it is the place, not its art's box.)
    local rows = ns.Places
    if type(rows) == "function" then local ok, v = pcall(rows) rows = ok and v or nil end
    if type(rows) == "table" then
        local at = {}
        for i, p in ipairs(places) do at[(p.map or 0) .. ":" .. p.name] = i end
        for _, r in ipairs(rows) do
            if r.name and r.map and r.x and r.y then
                local key = r.map .. ":" .. r.name
                local row = { name = r.name, map = r.map, cont = Cont(r.map), x = r.x, y = r.y,
                              rx = math.min(r.rx or 0.02, 0.12), ry = math.min(r.ry or 0.02, 0.12) }
                if at[key] then
                    if not places[at[key]].zone then places[at[key]] = row end
                else
                    places[#places + 1] = row
                    at[key] = #places
                end
            end
        end
    end
    index = ns.AsToldIndex(places)
    return index
end

-- The map a quest's words are read from: where its giver stands, and for a capital the zone it lies in. Darnassus's
-- own map hangs under Kalimdor, not Teldrassil, and read from there "Wellspring Lake" was no place at all: Tumors'
-- timberlings by the lake went unnamed through a day of fixes (the user, 28 Nov: "Stop guessing and do it proper";
-- found by tools/told_ground_check.lua). A cave's map: its parent, as before
local CITY_ZONE = { [1453] = 1429, [1454] = 1411, [1455] = 1426, [1456] = 1412, [1457] = 1438, [1458] = 1420 }
function ns.ToldHomeOf(map)
    if CITY_ZONE[map] then return CITY_ZONE[map] end
    local info = map and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(map)
    if info and Enum and Enum.UIMapType and info.mapType and info.mapType > Enum.UIMapType.Zone then return info.parentMapID end
    return map
end
local read = {}   -- [questID] = tellings, until its words change
local stamp = 0
local function Tellings(id, q)
    local list = read[id]
    if not list then
        -- (a city or a cave's own map: the zone it lies in is the home that picks between two places of a name)
        local home = ns.ToldHomeOf(q.map)
        local all = ns.AsToldRead(Index(), (q.text or "") .. "\n" .. (q.obj or ""), home, Cont(home))
        -- (the place the quest was given in is where you bring it back, not where it sends you: "report back to
        -- Marshal Dughan in Goldshire" rings nothing, and Goldshire's quests don't all "share this ground")
        list = {}
        -- (by its name, and by the ground: Stormwind's Trade District is in "Stormwind City", and the giver who
        -- says "in Stormwind" stands in it. The checker, 2026-11-15: 118 quests ringed the place they were given in.)
        for _, t in ipairs(all) do
            local p = t.kind == "place" and t.place
            local stoodIn = p and ((q.where and p.name == q.where) or
                (q.x and p.map == q.map and not p.zone and p.x and math.abs(q.x - p.x) <= (p.rx or 0) and math.abs(q.y - p.y) <= (p.ry or 0)))
            if not stoodIn then list[#list + 1] = t end
        end
        read[id] = list
    end
    return list
end

-- Keeping what was said --------------------------------------------------------------------------------------

local pending          -- the quest on offer in the giver's window
local lastDone, lastDoneAt

local function Here()
    local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    if not (pos and pos.x) or (pos.x == 0 and pos.y == 0) then return mapID end
    return mapID, pos.x, pos.y
end

-- (ns.ToldNow's answer held for the length of one tracker draw, ns.ToldHold below: list = the answer, nil until asked)
local nowHold = { on = false, list = nil }
local function Changed(kind, id)
    stamp = stamp + 1
    nowHold.list = nil   -- (the book changed: asked again, it is built again)
    if ns.ToldEvent then ns.ToldEvent(kind or "changed", id) end
end

local function Prune(book)
    local done = {}
    for id, q in pairs(book.quests) do
        if q.done then done[#done + 1] = { id, q.done } end
    end
    if #done <= KEEP_DONE then return end
    table.sort(done, function(a, b) return a[2] < b[2] end)
    for i = 1, #done - KEEP_DONE do book.quests[done[i][1]] = nil end
end

local function Offered()
    local id = GetQuestID and GetQuestID()
    if not id or id == 0 then return end
    local mapID, x, y = Here()
    pending = {
        id = id,
        title = GetTitleText and GetTitleText() or nil,
        text = GetQuestText and GetQuestText() or nil,
        obj = GetObjectiveText and GetObjectiveText() or nil,
        who = UnitName("questnpc") or UnitName("npc") or nil,
        where = GetMinimapZoneText and GetMinimapZoneText() or nil,
        map = mapID, x = x, y = y,
    }
    if lastDone and lastDone ~= id and GetTime() - (lastDoneAt or 0) < CHAIN_GAP then pending.after = lastDone end
    lastDone = nil   -- (one follow-up a hand-in: whatever is opened after this one is its own story)
end

local function Taken(id)
    local book = Book()
    local q = book.quests[id]
    if pending and pending.id == id and pending.text and pending.text ~= "" then
        q = pending
        q.id = nil
        pending = nil
    elseif not q then
        return false   -- (taken without the giver's window, or shared: the log scan below reads it)
    end
    q.done = nil
    q.t = time()
    if q.after and not book.quests[q.after] then q.after = nil end
    book.quests[id] = q
    read[id] = nil
    Changed("taken", id)
    return true
end

-- the quests already in the log that nobody was heard giving (taken before this was on, or shared): their words
-- from the log itself. The log's selection is put back; not while the game's own log is open.
local function LogQuests()
    local out = {}
    local n = (C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetNumQuestLogEntries()) or (GetNumQuestLogEntries and GetNumQuestLogEntries()) or 0
    for i = 1, n do
        local id, title, header
        if C_QuestLog and C_QuestLog.GetInfo then
            local info = C_QuestLog.GetInfo(i)
            if info then id, title, header = info.questID, info.title, info.isHeader end
        elseif GetQuestLogTitle then
            local t, _, _, h, _, _, _, qid = GetQuestLogTitle(i)
            id, title, header = qid, t, h
        end
        if id and id > 0 and not header then out[#out + 1] = { id = id, title = title, index = i } end
    end
    return out
end

-- A quest read from the log was never heard given, so it did not know who gave it or where, and "the place it
-- was given in is never ringed" did nothing for it (the checker, 2026-11-15: 452 quests ringed their home town
-- read from the log, 118 taken). The quest data knows the giver and where they stand: asked once a quest.
local function Given(id, q)
    if q.who or q.where or not ns.QuestEnds then q.gv = true return false end
    local ok, e = pcall(ns.QuestEnds, id)
    if not (ok and e) then return false end   -- (the data isn't in yet: asked again at the next scan)
    q.gv = true
    local f = e.from
    if not (f and f.name and f.map and f.x) then return false end
    q.who, q.map, q.x, q.y = f.name, f.map, f.x, f.y
    -- (the smallest named area of the places list that holds the spot: the game's own name for it)
    local best
    for _, p in ipairs(ns.PlacesOn and ns.PlacesOn(f.map) or {}) do
        if p.source == "area" and p.name and math.abs(f.x - p.x) <= p.rx and math.abs(f.y - p.y) <= p.ry
           and (not best or p.rx * p.ry < best.rx * best.ry) then best = p end
    end
    q.where = best and best.name or nil
    return true
end

local logTries = {}
local removed = {}     -- quests the game itself said were removed (QUEST_REMOVED), until the next scan
local function ScanLog()
    local book = Book()
    local log = LogQuests()
    local inLog, missing = {}, {}
    for _, e in ipairs(log) do
        inLog[e.id] = true
        local q = book.quests[e.id]
        -- (three tries a quest, no more: selecting a quest to read it makes the log say "changed", which brings
        -- us back here; a quest whose words never come would have us turning the log's page every second)
        if (not q or q.done) and (logTries[e.id] or 0) < 3 then
            logTries[e.id] = (logTries[e.id] or 0) + 1
            missing[#missing + 1] = e
        end
    end
    local changed = false
    -- (gone from the log and never handed in: abandoned. Its words go with it. Not when the log reads empty
    -- and the game named no quest as removed: across a loading screen the log is empty for a moment, and every
    -- quest's words, giver and place went with it. The user, 2026-11-15, in another zone with twelve quests:
    -- "the As told panel is shown. Nobody has told you anything yet.")
    for id, q in pairs(book.quests) do
        if not q.done and not inLog[id] and (#log > 0 or removed[id]) then
            book.quests[id] = nil
            read[id] = nil
            changed = true
        end
    end
    local logFrame = QuestLogFrame or QuestMapFrame
    if #missing > 0 and not (logFrame and logFrame:IsVisible()) and not (InCombatLockdown and InCombatLockdown()) then
        local modern = C_QuestLog and C_QuestLog.GetSelectedQuest and C_QuestLog.SetSelectedQuest
        local was = modern and C_QuestLog.GetSelectedQuest() or (GetQuestLogSelection and GetQuestLogSelection())
        for _, e in ipairs(missing) do
            local ok, text, obj
            if modern then
                ok = pcall(C_QuestLog.SetSelectedQuest, e.id)
            elseif SelectQuestLogEntry then
                ok = pcall(SelectQuestLogEntry, e.index)
            end
            if ok then ok, text, obj = pcall(GetQuestLogQuestText, e.index) end
            if ok and text and text ~= "" then
                book.quests[e.id] = { title = e.title, text = text, obj = obj, t = time(), fromLog = true }
                read[e.id] = nil
                changed = true
            end
        end
        if modern then
            pcall(C_QuestLog.SetSelectedQuest, was or 0)
        elseif SelectQuestLogEntry and was then
            pcall(SelectQuestLogEntry, was)
        end
    end
    for id, q in pairs(book.quests) do
        if q.fromLog and not q.done and not q.gv and Given(id, q) then
            read[id] = nil
            changed = true
        end
    end
    removed = {}
    if changed then Changed() end
end

-- where you stood when an objective was done (seen open before, so a login never guesses): the told map rubs the
-- spot of an objective that names no place by it (SpotsDone)
local function NoteWhereDone()
    if not (C_QuestLog and C_QuestLog.GetQuestObjectives and C_Map and C_Map.GetBestMapForUnit) then return end
    local mapID = C_Map.GetBestMapForUnit("player")
    local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    for id, q in pairs(Book().quests) do
        if not q.done then
            local ok, list = pcall(C_QuestLog.GetQuestObjectives, id)
            for i, o in ipairs(ok and type(list) == "table" and list or {}) do
                if type(o) == "table" then
                    if not o.finished then
                        q.open = q.open or {}
                        q.open[i] = true
                    elseif q.open and q.open[i] then
                        q.open[i] = nil
                        if pos then
                            q.doneAt = q.doneAt or {}
                            q.doneAt[i] = { mapID, pos.x, pos.y }
                        end
                    end
                end
            end
        end
    end
end

local events = CreateFrame("Frame")
local waiting
-- (where you stood when an objective was done, NoteWhereDone: written into the saved quests (open, doneAt) for players
-- on "Ticks, dots and hatching", the quest marks' gate ns.ToldMapOn("stroke"), As told's panel on or off; Quest marks'
-- SpotsDone reads doneAt. THE RELEASE REVIEW, 8 Dec: it ran at every QUEST_LOG_UPDATE and asked the game for every held
-- quest's objectives, in fights too. Now looked at on the next frame (QuestData has heard the same event first, and a
-- burst of updates is one look), and run only when the quests moved (ns.QuestVersion: the log's quests, their done
-- state, an objective's text or finished flag) or the book did (stamp: a quest just taken is seen open before it can
-- be seen finished). Not held longer: the place is where you stood at the update. NoteWhereDone moves no stamp itself.
-- With the gate shut the key is forgotten, so the first look after the marks come on always runs)
local noteDue, noteKey
local function NoteLater()
    noteDue = nil
    if not (ns.ToldMapOn and ns.ToldMapOn("stroke")) then noteKey = nil return end
    local key = tostring(ns.QuestVersion and ns.QuestVersion() or "") .. ":" .. stamp
    if key == noteKey then return end
    noteKey = key
    pcall(NoteWhereDone)
end
for _, e in ipairs({ "PLAYER_LOGIN", "QUEST_DETAIL", "QUEST_ACCEPTED", "QUEST_TURNED_IN", "QUEST_REMOVED", "QUEST_LOG_UPDATE",
                     "QUEST_COMPLETE", "PLAYER_ENTERING_WORLD", "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA",
                     "PLAYER_REGEN_DISABLED", "PLAYER_REGEN_ENABLED", "PLAYER_CONTROL_GAINED" }) do
    events:RegisterEvent(e)
end
-- (the quest marks draw from this list: with As told's panel off and the marks on, the events that keep the list go on,
-- so a quest taken gets its tick and one handed in loses it. The panel's own (the giver's window, the reward's words,
-- zones, fights, landing) stay off with it. The code critic, 7 Dec: the list froze with "Show" off.)
local KEEPS_LIST = { PLAYER_LOGIN = true, QUEST_ACCEPTED = true, QUEST_TURNED_IN = true, QUEST_REMOVED = true,
                     QUEST_LOG_UPDATE = true, PLAYER_ENTERING_WORLD = true }
local function MarksKeep() return ns.ToldMapOn and ns.ToldMapOn("on") or false end
events:SetScript("OnEvent", function(_, event, a, b)
    if not WaymarkDB then return end
    if event == "QUEST_LOG_UPDATE" then
        if not (ns.ToldMapOn and ns.ToldMapOn("stroke")) then
            noteKey = nil
        elseif not noteDue then
            if C_Timer and C_Timer.After then
                noteDue = true
                C_Timer.After(0, NoteLater)
            else
                NoteLater()
            end
        end
    end
    if not Cfg().on and not (KEEPS_LIST[event] and MarksKeep()) then return end
    if event == "QUEST_DETAIL" then
        pcall(Offered)
    elseif event == "QUEST_ACCEPTED" then
        local id = b or a   -- (Era sends the log index first, Forever the quest alone)
        C_Timer.After(0.2, function() pcall(Taken, id) end)
    elseif event == "QUEST_TURNED_IN" then
        local q = Book().quests[a]
        lastDone, lastDoneAt = a, GetTime()
        if q then
            q.done = time()
            Prune(Book())
            Changed("done", a)
        end
    elseif event == "QUEST_COMPLETE" then
        -- (the giver's words as you hand in: the game's log never keeps them; the story so far does)
        local id = GetQuestID and GetQuestID()
        local q = id and Book().quests[id]
        local said = GetRewardText and GetRewardText()
        if q and said and said ~= "" then q.last = said end
    elseif event == "ZONE_CHANGED" or event == "ZONE_CHANGED_INDOORS" or event == "ZONE_CHANGED_NEW_AREA" then
        if ns.ToldEvent then pcall(ns.ToldEvent, "zone") end
    elseif event == "PLAYER_CONTROL_GAINED" then
        -- (landed: the place you got off in counts now, the ones you flew over never did. ns.ToldSettle. Once
        -- more a moment later: the game may still call it a flight in the instant it hands the reins back.)
        if ns.ToldSettle then
            pcall(ns.ToldSettle)
            if C_Timer and C_Timer.After then C_Timer.After(1.5, function() pcall(ns.ToldSettle) end) end
        end
    elseif event == "PLAYER_REGEN_DISABLED" or event == "PLAYER_REGEN_ENABLED" then
        if ns.ToldPanelEvent then ns.ToldPanelEvent(event == "PLAYER_REGEN_DISABLED" and "fight" or "calm") end
    elseif event == "PLAYER_LOGIN" or event == "QUEST_LOG_UPDATE" or event == "QUEST_REMOVED" or event == "PLAYER_ENTERING_WORLD" then
        if event == "QUEST_REMOVED" and a then removed[a] = true end
        -- (where you stood when an objective was done: above the event handler, NoteLater)
        -- (after a loading screen every quest may be asked for its words again)
        if event == "PLAYER_ENTERING_WORLD" then logTries = {} end
        if waiting then return end
        waiting = true
        local login = event == "PLAYER_LOGIN"
        if login then index, read = nil, {} end   -- (every file is in now: the places list is whole)
        C_Timer.After(login and 4 or 1, function()
            waiting = nil
            pcall(ScanLog)
            if login and ns.ToldEvent then pcall(ns.ToldEvent, "login") end
        end)
    end
end)

-- The test bench's quests as if taken (Lab/QuestPretend.lua; no build has it): read BESIDE the book, never written
-- into it. The book is the player's saved quests and every writer (Taken, the hand-in, ScanLog, Prune) goes to it
-- alone; ScanLog and LogQuests read the game's own log, never the stand-in, or a pretend quest would be written
-- down as one read from the log. [id] = a book-shaped entry, or nil with nothing pretended. Kept until the
-- pretend changes (its state, its zone, or ns.pretendStamp, which OneLog.lua's listener counts up).
local pretend = { key = false }
local function Pretended()
    local P = ns.QuestLogPretend
    if not (P and P.State and ns.PretendQuests) then return nil end
    local state = P.State()
    if not state then pretend.key, pretend.set = false, nil return nil end
    local key = tostring(state) .. ":" .. tostring(P.Zone and P.Zone()) .. ":" .. tostring(ns.pretendStamp or 0)
    if pretend.key ~= key then
        pretend.key, pretend.set = key, {}
        for _, e in ipairs(ns.PretendQuests()) do pretend.set[e.id] = e.q end
    end
    return pretend.set
end
-- a quest as told: the book's own, else a pretend one
local function Told(id)
    local q = Book().quests[id]
    if q then return q end
    local set = id and Pretended()
    return set and set[id] or nil
end
-- (the bench's switch changed: every reader thinks again, a pick on a quest that is gone lets go)
function ns.ToldPretendChanged() Changed("changed") end

-- every quest in the log with what it tells, the newest first: { id, q, tellings }
-- (8 Dec, garbage: one tracker draw asked it about 25 times, a new list each, 141 KB a second standing still. While
-- held, ns.ToldHold(true) to ns.ToldHold(false), the list built at the first asking is handed to every asker. No
-- caller changes the list or its entries; read only. Outside a hold it is built anew each time, as before.)
-- (a hold lasts one frame at most, GetTime() the same: one left held by a fault can never hand out an old list)
function ns.ToldHold(on)
    if on then
        if nowHold.on and nowHold.at == GetTime() then return false end   -- (held already: the one who held it lets go)
        nowHold.on, nowHold.at, nowHold.list = true, GetTime(), nil
        return true
    end
    nowHold.on, nowHold.list = false, nil
end
function ns.ToldNow()
    if nowHold.list and nowHold.at == GetTime() then return nowHold.list end
    local out = {}
    local quests = Book().quests
    for id, q in pairs(quests) do
        if not q.done then out[#out + 1] = { id = id, q = q, tellings = Tellings(id, q) } end
    end
    for id, q in pairs(Pretended() or {}) do
        if not (quests[id] and not quests[id].done) then out[#out + 1] = { id = id, q = q, tellings = Tellings(id, q) } end
    end
    table.sort(out, function(x, y)
        if (x.q.t or 0) ~= (y.q.t or 0) then return (x.q.t or 0) > (y.q.t or 0) end
        return x.id < y.id
    end)
    if nowHold.on and nowHold.at == GetTime() then nowHold.list = out end
    return out
end

-- Which quest leads ------------------------------------------------------------------------------------------
-- One story at a time (the user, 2026-11-11: a map filled with text gets switched off). The leading quest is the
-- one the panel tells and the map inks; every other told place is a faint ring. It changes only when something
-- happens (a quest taken, handed in or dropped, a new place entered, the wheel on the panel), never while walking.

local leadId
local picked        -- the quest picked by hand from the panel's list, while it still leads
-- (a quest with nothing to count, "deliver this message to Onu", is called complete by the game from the moment
-- it is taken: seen in game 2026-11-13 as "Done." on a letter not yet carried. Only a quest that had something
-- to do can be done; where the client can't say how many objectives there are, the game's word stands.)
-- What a quest asks, ONE rule for every part that says it or strikes it: the As told panel and its lines, the
-- finished line, the quest log's page, the tracker. The user, 2026-11-27: "if the log knows not to strike something,
-- the panel should too, and viseverca." The game's objectives ({ text, type, finished, numFulfilled, numRequired }),
-- less what is not a thing to do: a "log" or "event" line, and one that only repeats the quest's summary, which
-- Forever gives already ticked to a quest with nothing to count (seen 2026-11-13, "done" on Grove of the Ancients;
-- 27 Nov, The Glowing Fruit, picked off a plant, struck before it was carried to Denalan). An escort then never reads
-- as done: the lesser fault. nil: the client can't say. Lines with no words count but are never said.
local function Norm(s) return (tostring(s or ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end
function ns.QuestAsks(id)
    local QL = ns.QuestLogPretend or C_QuestLog
    if not (id and QL and QL.GetQuestObjectives) then return nil end
    local ok, list = pcall(QL.GetQuestObjectives, id)
    if not (ok and type(list) == "table") then return nil end
    local out, sum = {}, nil
    for _, o in ipairs(list) do
        if type(o) == "table" and o.type ~= "log" and o.type ~= "event" then
            local text = Norm(o.text)
            if sum == nil then
                -- (the summary: as the giver's window said it, else the quest data's line)
                local q = Told(id)
                sum = q and q.obj and Norm(q.obj) or ""
                if sum == "" and ns.QuestDetails then
                    local okD, d = pcall(ns.QuestDetails, id)
                    sum = okD and type(d) == "table" and d.text and Norm(d.text) or ""
                end
            end
            if not (text ~= "" and text == sum) then out[#out + 1] = o end
        end
    end
    return out
end

local function Counted(id)
    local asks = ns.QuestAsks(id)
    if asks then return #asks > 0 end
    if GetQuestLogIndexByID and GetNumQuestLeaderBoards then
        local i = GetQuestLogIndexByID(id)
        if i and i > 0 then
            local ok, n = pcall(GetNumQuestLeaderBoards, i)
            if ok and type(n) == "number" then return n > 0 end
        end
    end
    return true
end
local function Complete(id)
    local QL = ns.QuestLogPretend or C_QuestLog
    if not Counted(id) then return false end
    if QL and QL.IsComplete then
        local ok, v = pcall(QL.IsComplete, id)
        if ok then return v and true or false end
    end
    if GetQuestLogIndexByID and GetQuestLogTitle then
        local i = GetQuestLogIndexByID(id)
        if i and i > 0 then
            local _, _, _, _, _, c = GetQuestLogTitle(i)
            return c == 1 or c == true
        end
    end
    return false
end
ns.ToldComplete = Complete
-- a delivery carried: nothing to count, so As told never calls it complete; its only place left is the hand-in
function ns.ToldCarried(id) return id ~= nil and not Counted(id) end
-- the quest you are on, when it is complete (the Lab's quest marks on): its turn-in glows (Tracker.lua's GlowPins)
function ns.ToldDoneLead()
    if not (leadId and ns.ToldMapOn and ns.ToldMapOn("on")) then return nil end
    -- (a quest with nothing to count, a delivery, is where it is handed in from the start: Easing Suffering held in the
    -- panel, its turn-in on the Oracle Tree's road, and no glow. The user's shot, 29 Nov)
    if not Counted(leadId) then return leadId end
    return Complete(leadId) and leadId or nil
end

-- the place you stand in, "" in the open: the zone's own name is not a place (seen 2026-11-13: "HERE · DARKSHORE"
-- gathered every quest that says Darkshore, and the rest read as if they were somewhere else)
local function HereName()
    local zone = (GetRealZoneText and GetRealZoneText()) or (GetZoneText and GetZoneText()) or nil
    local s = GetSubZoneText and GetSubZoneText()
    if s and s ~= "" and s ~= zone then return s end
    s = GetMinimapZoneText and GetMinimapZoneText() or ""
    if s == zone then return "" end
    return s
end
ns.ToldHereName = HereName

local function Names(it, name)
    for _, t in ipairs(it.tellings) do
        if t.place and t.place.name == name then return true end
    end
    return false
end

-- the quests that tell of the place you stand in, the newest first
function ns.ToldHere()
    local out, here = {}, HereName()
    if here == "" then return out end
    for _, it in ipairs(ns.ToldNow()) do
        if Names(it, here) then out[#out + 1] = it end
    end
    return out
end

-- the quests that came before this one in its chain and whose words we kept, the nearest first (four at most).
-- The chain is the quest data's own (ns.QuestChain, as the quest window shows it); where that knows nothing of the
-- quest, the one follow-up the game opened by itself after a hand-in (q.after).
local function Before(id, q, book)
    local out = {}
    local ok, chain = pcall(function() return ns.QuestChain and ns.QuestChain(id) end)
    if ok and chain and chain.steps and (chain.index or 1) > 1 then
        for i = chain.index - 1, 1, -1 do
            local s = chain.steps[i]
            if s and book.quests[s.id] and #out < 4 then out[#out + 1] = s.id end
        end
        return out
    end
    local back = q.after
    while back and book.quests[back] and #out < 4 do
        out[#out + 1] = back
        back = book.quests[back].after
    end
    return out
end
function ns.ToldBefore(id)
    local book = Book()
    local q = book.quests[id]
    return q and Before(id, q, book) or {}
end
-- how many steps of its chain lie ahead of this quest (their names stay unsaid), and which step this is;
-- nil when the data is silent
function ns.ToldAhead(id)
    local ok, chain = pcall(function() return ns.QuestChain and ns.QuestChain(id) end)
    if ok and chain and chain.steps and chain.index then return #chain.steps - chain.index, chain.index end
end
function ns.ToldQuest(id) return Told(id) end

-- the sentences a quest says where in, each once, in the order said: { said, place }
function ns.ToldSaid(id)
    local q = Told(id)
    local out, seen = {}, {}
    if not q then return out end
    for _, t in ipairs(Tellings(id, q)) do
        if not seen[t.said] then
            seen[t.said] = true
            out[#out + 1] = { said = t.said, place = t.place and t.place.name }
        end
    end
    return out
end

-- (the Lab's "the quest you are nearest leads", below with the ground: NearestLead(now, mapID, px, py) gives the quest
-- to lead now, or nil; nearLook keeps what the last look saw and where a quest was just taken)
local NearestLead
local nearLook = {}

-- (one log, inside a dungeon: its own quests are where you are, as nothing else can say so there (no spots on its
-- map, its name the zone's). The one that leads stays while it is this dungeon's; else the first not finished, then
-- the first finished. The user, 6 Dec, in the Ruins of Lordaeron: "It doesnt autopick my dungeon quests tho, because it
-- doesnt know where they are done?")
local function DungeonLead(now, byId)
    if not (ns.OneLog and ns.OneLog() and IsInInstance and IsInInstance() and GetInstanceInfo) then return nil end
    local W = ns.WorldLog
    if not (W and W.DungeonOfQuest) then return nil end
    local inst = select(8, GetInstanceInfo())
    local function Of(id) local ok, d = pcall(W.DungeonOfQuest, id) return ok and d == inst end
    if leadId and byId[leadId] and Of(leadId) then return leadId end
    local ready
    for _, it in ipairs(now) do
        if Of(it.id) then
            if not Complete(it.id) then return it.id end
            ready = ready or it.id
        end
    end
    return ready
end

local function PickLead()
    local now = ns.ToldNow()
    local c = Cfg()
    local byId = {}
    for _, it in ipairs(now) do byId[it.id] = it end
    if c.hold and not byId[c.hold] then
        -- (held and handed in: with "hold this chain" the hold moves on to the step that follows it)
        local nextId
        if c.holdChain then
            for _, it in ipairs(now) do
                for _, b in ipairs(Before(it.id, it.q, Book())) do
                    if b == c.hold then nextId = it.id end
                end
            end
        end
        c.hold = nextId
        if not nextId then c.holdChain = nil end
    end
    if c.hold then leadId = c.hold return end
    local inside = DungeonLead(now, byId)
    if inside then leadId = inside return end
    -- (the Lab's nearest: where a quest's ground is near, the nearest leads and the place's name is not asked; the
    -- name is the fallback where no quest's ground is near. A quest picked by hand keeps its old rule)
    if NearestLead and not (picked and picked == leadId) then
        local mapID, px, py = Here()
        local near, anyNear = NearestLead(now, mapID, px, py)
        if near then leadId = near return end
        if anyNear and leadId and byId[leadId] then return end
    end
    local here, best = HereName(), nil
    if here ~= "" then
        for _, it in ipairs(now) do
            if Names(it, here) and (not best or (Complete(best.id) and not Complete(it.id))) then best = it end
        end
    end
    if best then leadId = best.id return end
    -- (one log: no quest's ground near, no place you stand in named by one: the panel rests, no quest in it. Before,
    -- the last quest to lead stayed, or the log's first. The user, 6 Dec, of a finished Hall of Thanes quest in the
    -- panel in Silverpine: "Astold is showing some random completed quest. Maybe when it has nothing relevant going
    -- on, we should let it rest?" A quest just taken stays till you walk off from where you took it.)
    if ns.OneLog and ns.OneLog() and not (nearLook.quiet and leadId and byId[leadId]) then
        leadId = nil
        return
    end
    if leadId and byId[leadId] then return end
    leadId = now[1] and now[1].id or nil
end

-- how the quest that leads came to lead: "held" (until handed in), "picked" (by hand, till a place another quest
-- names takes it) or "follows" (where you stand). The panel's mark after the name (the user's pick A, 2026-11-27).
-- (One log: one kind, "picked", which stays till let go or handed in. The user, 29 Nov, of a pick the place
-- took back: "Does the auto override picked quests? Do we even need 1 picked and 1 for held", then "Merge them. Name,
-- picked or held?" -> picked: the log's HELD tab already means the quests in your log)
local function OnePick() return ns.OneLog and ns.OneLog() and true or false end
function ns.ToldLeadHow(id)
    if id and Cfg().hold == id then return OnePick() and "picked" or "held" end
    if id and picked == id and leadId == id then return "picked" end
    return "follows"
end

-- (the leading quest's number alone: asked many times a second by the Lab's blend, where ns.ToldLead's list of every
-- telling would be built each time)
function ns.ToldLeadId() return leadId end
function ns.ToldLead()
    if not leadId then return nil end
    for _, it in ipairs(ns.ToldNow()) do
        if it.id == leadId then return it end
    end
end
-- the panel's wheel and menu: lead with this quest now (hold = keep it until handed in; chain = and then its next)
function ns.ToldSetLead(id, hold, chain)
    local c = Cfg()
    if hold ~= nil then
        c.hold = hold and id or nil
        c.holdChain = (hold and chain) and true or nil
    end
    -- (one log: a pick by hand is kept as a hold is, till let go or handed in)
    if id and hold == nil and OnePick() then
        c.hold, c.holdChain = id, nil
    end
    if id then leadId = id end
    if id and not hold then picked = id end
    -- (let go from the menu: nothing switches there and then. The quest stays until you come to a place another
    -- quest names: the user, 2026-11-13, "When unheld from menu, it does not switch right away, and it doesnt
    -- switch if not at the location of another quest.")
    stamp = stamp + 1
end

-- a quest picked by hand lets go (clicked again, in the panel or the tracker): the lead follows where you are again
function ns.ToldUnpick()
    -- (one log: the pick is the hold; letting go frees both)
    if OnePick() and Cfg().hold then
        local c = Cfg()
        c.hold, c.holdChain = nil, nil
        picked, nearLook.was = nil, nil
        if ns.ToldEvent then ns.ToldEvent("unpick") end
        return
    end
    if not picked then return end
    picked, nearLook.was = nil, nil
    if ns.ToldEvent then ns.ToldEvent("unpick") end
end

-- something happened: who leads now, and the panel hears of it
local zoneWaits
function ns.ToldEvent(kind, id)
    -- (the pointer is on the panel: a place walked into or out of changes nothing under it. It counts when the
    -- pointer leaves, ns.ToldSettle. The user, 2026-11-15: "the quest in focus while hovering tries to fade out
    -- of focus, or even switches".)
    if kind == "zone" and ns.ToldPanelBusy and ns.ToldPanelBusy() then
        zoneWaits = true
        return
    end
    -- (on a flight the named places pass under you, and none of them is where you are: the quest that leads
    -- changed with each one flown over. Read from the code, 2026-11-24. The place you land in counts.)
    if kind == "zone" and UnitOnTaxi and UnitOnTaxi("player") then
        zoneWaits = true
        return
    end
    zoneWaits = nil
    local was = leadId
    if kind == "taken" and id and not Cfg().hold then
        leadId = id
        -- (the Lab's nearest waits till you walk off from where you took it: the panel tells it first)
        local m, x, y = Here()
        nearLook.quiet, nearLook.was = x and { m, x, y } or nil, nil
    else
        PickLead()
    end
    if picked and leadId ~= picked then picked = nil end
    stamp = stamp + 1
    -- (As told's panel off: the marks still hear of it, by the stamp; nothing of the panel is told)
    if ns.ToldPanelEvent and Cfg().on then ns.ToldPanelEvent(kind, id, was ~= leadId) end
end
-- the pointer left the panel: a place entered meanwhile counts now. True when there was one.
function ns.ToldSettle()
    if not zoneWaits then return false end
    if UnitOnTaxi and UnitOnTaxi("player") then return false end   -- (still in the air: it goes on waiting)
    ns.ToldEvent("zone")
    return true
end

-- The quest's ground -----------------------------------------------------------------------------------------
-- Where a quest you hold is really done: the quest data's own spots for it (ns.QuestPoints: our rows, QuestieDB's
-- where it is installed, what was learned). Nothing is drawn from them here. They only say that you have come to
-- the quest's ground, which a place's name cannot say for a quest whose giver named none ("kill ten boars"):
--   the giver's warning is said then, once a session (the panel: "warn"). The user, 2026-11-24: "easy. build it,
--     pack it, ship it." A place the giver sent you to, entered by its name, counts as the ground too.
--   and, where One log is (ns.ToldMore("ground"), AsToldMore.lua; out of the Lab 7 Dec 2026): the quest whose
--     ground you stand on leads, as the one whose named place you stand in always has. The quest that leads
--     keeps leading while you are still on its ground.
-- Looked at every two seconds, and only while there is something to look for; never on a flight, never with the
-- pointer on the panel, never against a quest you hold on the panel.
local REACH = 0.035        -- of the map's height: about a hundred yards on a zone's map
local warned = {}          -- [questID] = true: its warning was said this session
local groundWas            -- the quest whose ground you stood on at the last look (the Lab's lead by ground)

-- how near the nearest spot of a quest is (squared, in map heights), or nil when none is within reach (REACH, or
-- the reach given)
local function Near(id, mapID, px, py, reach)
    if not (mapID and px and ns.QuestPoints) then return nil end
    local ok, pts = pcall(ns.QuestPoints, mapID)
    local q = ok and type(pts) == "table" and pts[id]
    if not (q and q.spots) then return nil end
    reach = reach or REACH
    local best
    for _, p in ipairs(q.spots) do
        local dx, dy = (p[1] - px) * 1.5, p[2] - py     -- (a map is half again as wide as it is high)
        local d = dx * dx + dy * dy
        if d <= reach * reach and (not best or d < best) then best = d end
    end
    return best
end

-- The quest you are nearest leads (ns.ToldMore("nearest"), where One log is, 27 Nov). The user, in Teldrassil:
-- "Questmarks changing based on which quest is autofocused requires some precision. Atm 'Tears of the moon' is highly
-- prioritized even when other quests are very near." Traced: with nothing held the lead changed only on a place a
-- quest names, or on coming within REACH of a quest's spots while the lead's own were not; otherwise the last lead
-- stayed, and that was the newest quest taken (Tears of the Moon, taken in Darnassus). Now, every look, the quest whose
-- unfinished ground is nearest (its spots on this map, within NEAR_LEAD) leads, as the tracker puts it first. Steady:
-- it must be clearly nearer than the lead (NEAR_EDGE, or a third of the lead's distance), and nearest at two looks
-- in a row, so a border between two grounds never flips it back and forth. A quest just taken leads until you walk
-- off from where you took it (REACH); a quest held or picked by hand keeps its own rules (ns.ToldLeadHow).
local NEAR_LEAD = 0.12     -- of the map's height: about three hundred and fifty yards on a zone's map
local NEAR_EDGE = 0.012    -- about thirty-five yards: nearer than the lead by at least this much
NearestLead = function(now, mapID, px, py)
    if not (px and ns.ToldMore and ns.ToldMore("nearest")) then return nil end
    local q = nearLook.quiet
    if q then
        local dx, dy = (q[2] - px) * 1.5, q[3] - py
        if q[1] == mapID and dx * dx + dy * dy < REACH * REACH then return nil end
        nearLook.quiet = nil
    end
    local best, bestD, leadD
    for _, it in ipairs(now) do
        if not Complete(it.id) then
            local d = Near(it.id, mapID, px, py, NEAR_LEAD)
            if d then
                d = math.sqrt(d)
                if it.id == leadId then leadD = d end
                if not best or d < bestD then best, bestD = it.id, d end
            end
        end
    end
    if not best then return nil, false end
    if best == leadId then return nil, true end
    if leadD and leadD - bestD < math.max(NEAR_EDGE, leadD / 3) then return nil, true end
    return best, true
end
local function NearPass()
    local c = Cfg()
    if not (c.on and c.panel ~= false) or c.hold or not (ns.ToldMore and ns.ToldMore("nearest")) then return end
    if (ns.ToldPanelBusy and ns.ToldPanelBusy()) or (UnitOnTaxi and UnitOnTaxi("player"))
        or (picked and picked == leadId) then
        nearLook.was = nil
        return
    end
    local mapID, px, py = Here()
    local id, any = NearestLead(ns.ToldNow(), mapID, px, py)
    -- (one log: walked off every quest's ground, the panel rests unless a place here names one (PickLead), at two looks
    -- in a row. The user, 6 Dec: "when it has nothing relevant going on, we should let it rest")
    if any == false and leadId and ns.OneLog and ns.OneLog() then
        nearLook.was = nil
        if not nearLook.rest then nearLook.rest = true return end
        nearLook.rest = nil
        local was = leadId
        PickLead()
        if leadId ~= was then
            stamp = stamp + 1
            if ns.ToldPanelEvent then ns.ToldPanelEvent("ground", leadId, true) end
        end
        return
    end
    nearLook.rest = nil
    -- (two looks in a row, two to four seconds)
    if not id or nearLook.was ~= id then nearLook.was = id return end
    nearLook.was = nil
    local was = leadId
    leadId = id
    stamp = stamp + 1
    if ns.ToldPanelEvent then ns.ToldPanelEvent("ground", id, was ~= id) end
end
-- you stand in a place the giver sent you to (a town to bring it back to is not one: AsToldRead.lua's rule)
local function AtPlace(it, here)
    if here == "" then return false end
    local what
    for i, t in ipairs(it.tellings) do
        if t.kind == "place" and t.place and t.place.name == here then
            what = what or ns.AsToldMarks(it.tellings, it.q.text, it.q.obj, it.id)
            if what[i] then return true end
        end
    end
    return false
end

local function Arrive()
    local c = Cfg()
    if not (c.on and c.panel ~= false) then return end
    if (ns.ToldPanelBusy and ns.ToldPanelBusy()) or (UnitOnTaxi and UnitOnTaxi("player")) then return end
    -- (the bench has one switch for where you are, "nearest": the ground rule goes with it. The user, 27 Nov: one
    -- switch per thing)
    local more = ns.ToldMore and ns.ToldMore("ground") and ns.ToldMore("nearest") or false
    local now
    if not more then
        -- (nothing to look for unless a quest you hold has a warning not yet said)
        local data = ns.ToldWarnData
        if not data then return end
        local any = false
        for id, q in pairs(Book().quests) do
            if not q.done and data[id] and not warned[id] then any = true break end
        end
        if not any then return end
    end
    now = ns.ToldNow()
    if #now == 0 then return end
    local mapID, px, py = Here()
    local here = HereName()
    local best, bestD, bestWarns, leadOn
    for _, it in ipairs(now) do
        if not Complete(it.id) then
            local d = Near(it.id, mapID, px, py)
            if not d and AtPlace(it, here) then d = REACH * REACH end
            if d then
                if it.id == leadId then leadOn = true end
                local warns = (not warned[it.id]) and ns.ToldWarning and ns.ToldWarning(it.id, it.q.text) and true or false
                -- (a warning not yet said comes before any other quest; then the nearest)
                if warns then
                    if not bestWarns or d < bestD then best, bestD, bestWarns = it, d, true end
                elseif more and not bestWarns and (not best or d < bestD) then
                    best, bestD = it, d
                end
            end
        end
    end
    if not best then
        groundWas = nil
        return
    end
    local id = best.id
    if c.hold and c.hold ~= id then return end
    if bestWarns then
        -- (not while the panel cannot be read: hidden for now, faded out or left as it is in a fight, or saying
        -- something else. The warning is said once a session, so it must not be used up unseen: it waits for the
        -- next look. The code critic, 2026-11-24.)
        if ns.ToldPanelCanWarn and not ns.ToldPanelCanWarn() then return end
        warned[id] = true
        groundWas = id
        local was = leadId
        leadId = id
        stamp = stamp + 1
        if ns.ToldPanelEvent then ns.ToldPanelEvent("warn", id, was ~= id) end
    else
        -- (ns.ToldMore("ground"), where One log is: only on COMING to a quest's ground. A quest you picked yourself while standing there stays
        -- until you come to another's, as a quest let go from the menu always has. The code critic, 2026-11-24:
        -- the wheel's pick was taken back within two seconds.)
        local came = groundWas ~= id
        groundWas = id
        if came and not leadOn and leadId ~= id then
            leadId = id
            stamp = stamp + 1
            if ns.ToldPanelEvent then ns.ToldPanelEvent("ground", id, true) end
        end
    end
end
-- (for the test outside the game, and the Lab's "say it again": forget which warnings were said; or one look now)
function ns.ToldArrive(forget)
    if forget then warned = {} return end
    Arrive()
end

-- The map ----------------------------------------------------------------------------------------------------
-- What As told gathers of a map (Collect: every told place, a quest's real ground, eight faint ones at most) is
-- drawn by the quest marks (QuestMarks.lua and its parts) on As told's host, the one frame over the canvas. As
-- told's own rings, arrows, hatched parts, font names and gold look went when the marks left the Lab (7 Dec).

local host
local shownKey
local shownBase     -- (the blend: the key without what is asked for; Tick)
local MAX_FAINT = 8


-- where a place lies on the map shown: its middle and half sizes (0..1 of that map), or nil when it isn't on it
local function Box(p, mapID)
    if p.map == mapID then return p.x, p.y, p.rx, p.ry end
    if p.zone and p.cont == mapID then
        local ok, l, r, t, b = pcall(ns.MapRectOnMap, p.map, mapID)
        if ok and l and r and r > l then return (l + r) / 2, (t + b) / 2, (r - l) / 2, (b - t) / 2 end
    end
end

-- Marks on the real ground (ns.ToldMore("marks"), AsToldMore.lua: where One log is, or the Lab's quest marks; out of the Lab 7 Dec 2026. The user, 2026-11-24: "the
-- no-pin questing would take a GREAT step, if we actually managed to mark directions and areas on the map, that
-- are good marks, every single time", and before: the marks "often just circle placenames, towns included").
-- Where the quest data knows where the leading quest is done (ns.QuestGround: the spots of what is still to do,
-- from our rows, or QuestieDB's where it is installed), the words no longer PLACE the mark: they NAME it.
--   A pencil loop goes round a camp of each thing still to do, as wide as the camp.
--   Which camp, and its name: the one in or right by a place the giver sent you to, named as that place. Else
--     the objective's best camp (QuestGround.lua's rule: the near ones, a big one before a stray spawn), named as
--     the way the giver gave ("north of Goldshire") when it lies that way. Else, with ns.ToldMore("range"), the
--     loop alone, with no name. Else nothing.
--   A place the giver named where nothing of the quest is gets no ring. No arrow is drawn: the loop is there.
-- So a mark is on the quest's ground every time the data knows that ground. Where it knows none, the words place
-- the marks as before. Returns true when the data knew the ground on this map (the words' marks then stay off).
--
-- Mended after the first look in game (the user's shots, 2026-11-24: a bounty on furbolgs by Dolanaar had
-- "Darnassus" written three times south of the Hollow, and no loop at the Hollow the giver sends you to):
--   One list of spots a thing to do. The quest data has a part for every kind of creature that drops a thing
--     (thirteen kinds of furbolg for one fang), and a loop a kind filled the four loops before the true one.
--   A place names only the ground that lies in it: its own box and a little more (GROUND_BY). Before, the box
--     grown by half took in ground a sixth of the map away, and a place as wide as Darnassus named a camp at
--     Gnarlpine Hold.
--   No name from what lives there: "Webwood Lurker" lettered across the map at a place name's size, three kinds
--     of spider at once. A name on the map is a place's, in the giver's words, or there is none.
--   Loops that would be drawn on each other are one loop (the Relics of Wakening: three in one barrow den).
local TOWNS = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }   -- the capitals
local GROUND_BY = { 0.03, 0.045 }   -- of the map's width and height (a map is half again as wide as it is high)
-- A place that is a town or a city: never where a camp of creatures lies by, nor its name (the Enchanted Glade's words
-- name Darnassus, the runner's errand, and the harpies by the glade were named for it, then dropped for it: the user's
-- shots and prints, 28 Nov). A whole map, a capital whose point lies in it under its own name, or a place the game
-- calls a town. Size is no test: Wellspring Lake's box in the game is wider than a town's
local townAt = {}
local function IsTown(pl, mapID)
    if not pl then return false end
    if pl.zone then return true end
    local key = (pl.name or "?") .. ":" .. tostring(mapID)
    if townAt[key] ~= nil then return townAt[key] end
    local town = false
    if C_Map and C_Map.GetMapInfoAtPosition and pl.x and pl.map == mapID then
        local ok, info = pcall(C_Map.GetMapInfoAtPosition, mapID, pl.x, pl.y)
        if ok and info and TOWNS[info.mapID] and info.name == pl.name then town = true end
    end
    townAt[key] = town
    return town
end
local GROUND_LEAST = { 0.0275, 0.041 }   -- half the smallest loop Draw makes (W * 0.055 across), the same way
local function CampOf(points, px, py)
    local ok, camp = pcall(ns.QuestGroundCamps, points, px, py)
    if not (ok and type(camp) == "table" and camp.x) then return nil end
    local rx, ry, spots = 0, 0, {}
    for pt in pairs(camp.has or {}) do
        rx = math.max(rx, math.abs(pt[1] - camp.x))
        ry = math.max(ry, math.abs(pt[2] - camp.y))
        spots[#spots + 1] = pt
    end
    -- (its spots go with it: the told map draws spread ground over where they are, not a loop round a box. Lab)
    return { x = camp.x, y = camp.y, rx = rx, ry = ry, spots = spots }
end
-- A few places to visit, one objective in the data (the told map, the Lab: Eyes of the Sentinels, four places in
-- Darnassus; the user, 2026-11-27: "the one im closest is showing underline" and "Completing the objective the mark
-- is underlining does not clear it"). The data holds the four spots as one objective; the game holds four, each with
-- its own words and its own done. A spot is done when a finished objective's words name the place it lies in
-- (a named area of the places list: "Craftsman's Terrace Inn" names Craftsmen's Terrace), or when the finished ones
-- that name no place are as many as the spots that are left unnamed.
local FEW_SPOTS = 6
local function Stems(s)
    local out = {}
    for w in (s or ""):lower():gsub("'", ""):gmatch("%a+") do
        if #w >= 4 and w ~= "the" then out[#out + 1] = w:sub(1, 6) end
    end
    return out
end
local function Names(text, name)
    local want = Stems(name)
    if #want == 0 then return false end
    text = (text or ""):lower():gsub("'", "")
    for _, w in ipairs(want) do
        if not text:find(w, 1, true) then return false end
    end
    return true
end
-- where you stood, as a spot on the map drawn: kept on the map you stood on (Darnassus), it is moved by its place in
-- the world onto another (Teldrassil's), else a spot done in the city never rubbed on the zone's map (the audit,
-- 2026-11-26). Nil when it does not lie on that map.
local function StoodOn(w, mapID)
    if w[1] == mapID then return w end
    if not (C_Map and C_Map.GetWorldPosFromMapPos and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return end
    local ok, cont, world = pcall(C_Map.GetWorldPosFromMapPos, w[1], CreateVector2D(w[2], w[3]))
    if not (ok and cont and world) then return end
    local ok2, _, pos = pcall(C_Map.GetMapPosFromWorldPos, cont, world, mapID)
    if not (ok2 and pos and pos.GetXY) then return end
    local x, y = pos:GetXY()
    if x and y and x >= 0 and x <= 1 and y >= 0 and y <= 1 then return { mapID, x, y } end
end
local function SpotsDone(id, mapID, pts)
    local QL = ns.QuestLogPretend or C_QuestLog
    local done = {}
    if not (QL and QL.GetQuestObjectives) then return done end
    local ok, list = pcall(QL.GetQuestObjectives, id)
    if not (ok and type(list) == "table") then return done end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local mapName = info and info.name or ""
    -- (each spot's named area: the smallest of the places list that holds it, never the map itself)
    local areaOf = {}
    for _, pt in ipairs(pts) do
        local best
        for _, pl in ipairs(ns.PlacesOn and ns.PlacesOn(mapID) or {}) do
            if pl.source == "area" and pl.name and pl.name ~= mapName and math.abs(pt[1] - pl.x) <= pl.rx and math.abs(pt[2] - pl.y) <= pl.ry
               and (not best or pl.rx * pl.ry < best.rx * best.ry) then best = pl end
        end
        areaOf[pt] = best and best.name or nil
    end
    local loose, claimed, stood = 0, {}, {}
    local at = Book().quests[id] and Book().quests[id].doneAt or {}
    for i, o in ipairs(list) do
        if type(o) == "table" and type(o.text) == "string" then
            local hit = false
            for _, pt in ipairs(pts) do
                if areaOf[pt] and Names(o.text, areaOf[pt]) then
                    hit = true
                    claimed[pt] = true
                    if o.finished then done[pt] = true end
                end
            end
            if not hit and o.finished then
                local w = at[i] and StoodOn(at[i], mapID)
                if w then stood[#stood + 1] = w else loose = loose + 1 end
            end
        end
    end
    local left = {}
    for _, pt in ipairs(pts) do
        if not claimed[pt] then left[#left + 1] = pt end
    end
    -- (an objective that names no place, done where you stood: the nearest spot not yet taken is the one done.
    -- The user, 2026-11-27: "Rubbing them when completed still checks off the objective")
    for _, w in ipairs(stood) do
        local best, bd
        for k, pt in ipairs(left) do
            local d = (pt[1] - w[2]) ^ 2 + (pt[2] - w[3]) ^ 2
            if not bd or d < bd then best, bd = k, d end
        end
        if best then
            done[left[best]] = true
            table.remove(left, best)
        end
    end
    if loose > 0 and loose >= #left then
        for _, pt in ipairs(left) do done[pt] = true end
    end
    return done
end

local function GroundMarks(it, mapID, what, Put)
    if not (ns.QuestGround and ns.QuestGroundCamps) then return false end
    local ok, list = pcall(ns.QuestGround, mapID)
    if not ok or type(list) ~= "table" then return false end
    local q
    for _, e in ipairs(list) do
        if e.id == it.id then q = e break end
    end
    if not (q and type(q.parts) == "table" and #q.parts > 0) then return false end
    local pm, px, py = Here()
    if pm ~= mapID then px, py = nil, nil end
    local range = ns.ToldMore and ns.ToldMore("range")
    local camps, namedSkip = {}, false
    local function Add(c)
        for _, o in ipairs(camps) do
            -- (by the size they are drawn at: a camp of one spot is still a loop GROUND_LEAST across, and three
            -- relics a few steps apart in one barrow den were three loops on top of each other)
            local wx, wy = math.max(o.rx, GROUND_LEAST[1]) + math.max(c.rx, GROUND_LEAST[1]), math.max(o.ry, GROUND_LEAST[2]) + math.max(c.ry, GROUND_LEAST[2])
            if math.abs(o.x - c.x) <= wx * 0.7 + 0.012 and math.abs(o.y - c.y) <= wy * 0.7 + 0.012 then
                local l, r = math.min(o.x - o.rx, c.x - c.rx), math.max(o.x + o.rx, c.x + c.rx)
                local t, b = math.min(o.y - o.ry, c.y - c.ry), math.max(o.y + o.ry, c.y + c.ry)
                o.x, o.y, o.rx, o.ry = (l + r) / 2, (t + b) / 2, (r - l) / 2, (b - t) / 2
                -- (the giver's name for it before the data's)
                if c.told and not o.told then o.label, o.told = c.label, true end
                for _, pt in ipairs(c.spots or {}) do o.spots[#o.spots + 1] = pt end
                for w, n in pairs(c.whats or {}) do o.whats = o.whats or {} o.whats[w] = (o.whats[w] or 0) + n end
                return
            end
        end
        if #camps < 4 then camps[#camps + 1] = c end
    end
    -- (the spots of each thing to do, whatever drops or holds it: parts of one objective share its item, or its line)
    local goals, byKey = {}, {}
    -- (a thing any vendor sells is bought, not found: no mark at all for it, not its sellers and not where it also drops.
    -- The user, 29 Nov, of Starbreeze Village circled for a drop: "the natural place to get it is any vendor in any town")
    local bought = {}
    for n, part in ipairs(q.parts) do
        if part.sold then bought[part.item or part.text or part.what or n] = true end
    end
    -- (a creature you capture is found anywhere its kind lives: the data's spots are the captured one that follows you
    -- after, a handful, and Plagued Lands got prints and "Captured Rabid Thistle Bear" for them. The user, 29 Nov:
    -- "Bears shouldnt have the pawprints under because there is hunders of spawns", then "Bears get no mark at all now?
    -- Not hatching or name when picked either?": the wild ones' spots stand in, a ground like any other)
    local function Captured(part) return type(part.what) == "string" and part.what:find("^Captured ") ~= nil end
    local function Wild(part)
        local name = part.what:gsub("^Captured ", "")
        ns.toldWild = ns.toldWild or {}
        local key = mapID .. ":" .. name
        if ns.toldWild[key] == nil then
            local pts, D, src = {}, ns.WorldQuestData, ns.QuestSource and ns.QuestSource()
            local id
            for k, r in pairs(D and D.npcs or {}) do
                if type(r) == "table" and r[1] == name then id = k break end
            end
            local spawns = id and src and src.Npc and src.Npc.spawns and src.Npc.spawns(id)
            if spawns and ns.EachObjectiveOnMap then ns.EachObjectiveOnMap(spawns, mapID, function(x, y) pts[#pts + 1] = { x, y } end) end
            ns.toldWild[key] = #pts > 0 and { what = name, icon = "slay", text = part.text, points = pts } or false
        end
        return ns.toldWild[key] or nil
    end
    local parts = {}
    for _, part in ipairs(q.parts) do
        if Captured(part) then part = Wild(part) end
        if part then parts[#parts + 1] = part end
    end
    for n, part in ipairs(parts) do
      if not bought[part.item or part.text or part.what or n] then
        local key = part.item or part.text or part.what or n
        local g = byKey[key]
        if not g then
            g = { what = part.what, icon = part.icon, whats = {}, text = part.text, thing = part.thing }
            byKey[key] = g
            goals[#goals + 1] = g
        elseif g.what ~= part.what then
            g.mixed = true
        end
        for _, pt in ipairs(type(part.points) == "table" and part.points or {}) do g[#g + 1] = pt end
        -- (who is there, and at how many spots: the told map names spread ground by them, "Bloodfeather harpies")
        if part.what and part.icon ~= "event" and type(part.points) == "table" then
            g.whats[part.what] = (g.whats[part.what] or 0) + #part.points
        end
      end
    end
    -- (the told map: a few places to visit are each their own mark, and a place done is marked as done)
    local fewToo = ns.ToldMapOn and ns.ToldMapOn("stroke") or false
    local spotsDone = {}
    local alts, ones = {}, {}
    -- (one of a thing, from one creature at one spot: "0/1 Hatescreech's Amulet", the game's count first, classic's after)
    local function One(text)
        text = type(text) == "string" and text or ""
        return text:match("^%s*%d+%s*/%s*1%s") or text:match(":%s*%d+%s*/%s*1%s*$")
    end
    if fewToo then
        local kept = {}
        for _, pts in ipairs(goals) do
            -- (one quest creature with a handful of spawn spots, at one of them at a time: Lady Sathrah's
            -- three. Not places to visit: a small x at each, its name once. The user's pick, 27 Nov: "Small x at
            -- each, name once". Filed as one mark for the quest marks' directions and the painted names)
            if #pts > 1 and #pts <= FEW_SPOTS and (pts.icon == "slay" or pts.icon == "loot")
               and pts.what and not pts.mixed then
                alts[#alts + 1] = pts
            elseif #pts == 1 and (pts.icon == "slay" or pts.icon == "loot") and pts.what and not pts.mixed
                   and not pts.thing and One(pts.text) then
                -- (a creature only: Crown of the Earth's phial is filled at the Oracle Glade Moonwell, an object, and it
                -- was written on the map, the user's shot, 28 Nov)
                -- (a leader, one of each, where it stands: an x and its name. Darkness in the Glade's three harpy leaders
                -- were folded into the stroke under the Oracle Glade, one tick among Crown of the Earth's. The user,
                -- 28 Nov: "Which two quests do i have now that dont get other marks than the ticks?")
                ones[#ones + 1] = pts
            elseif #pts > 1 and #pts <= FEW_SPOTS then
                local done = SpotsDone(it.id, mapID, pts)
                for _, pt in ipairs(pts) do
                    kept[#kept + 1] = { pt }
                    if done[pt] then spotsDone[#kept] = true end
                end
            else
                kept[#kept + 1] = pts
            end
        end
        goals = kept
    end
    -- (a thing picked up inside the place the giver named: the place says it, no second name. Cave Mushrooms' Death Cap
    -- was written inside Cliffspring Falls' circle; the user, 29 Nov: "cliffspring falls AND Death caps showing. One for
    -- each objective of the quest")
    local function InTold(x, y)
        for i, t in ipairs(it.tellings) do
            local pl = t.place
            if t.kind == "place" and pl and what[i] and not IsTown(pl, mapID) then
                local bx, by, rx, ry = Box(pl, mapID)
                if bx and math.abs(x - bx) <= (rx or 0) + GROUND_BY[1] and math.abs(y - by) <= (ry or 0) + GROUND_BY[2] then return true end
            end
        end
        return false
    end
    for n, pts in ipairs(alts) do
      local mx, my = 0, 0
      for _, pt in ipairs(pts) do mx, my = mx + pt[1] / #pts, my + pt[2] / #pts end
      if not (pts.thing and fewToo and InTold(mx, my)) then
        local l, r, t, b = 1, 0, 1, 0
        local copy = {}
        for _, pt in ipairs(pts) do
            l, r, t, b = math.min(l, pt[1]), math.max(r, pt[1]), math.min(t, pt[2]), math.max(b, pt[2])
            copy[#copy + 1] = { pt[1], pt[2] }
        end
        Put("a" .. n .. (pts.what or ""), { kind = "ring", ground = true, x = (l + r) / 2, y = (t + b) / 2, rx = (r - l) / 2, ry = (b - t) / 2,
                                     alts = copy, who = pts.what, thing = pts.thing }, true, nil)
      end
    end
    -- (several of them: their x's alone. The user, 28 Nov, of the three leaders named by the Oracle Glade: "3 named mobs
    -- in one quest, same area is too much. The panel AND tracker already says their name on screen")
    for n, pts in ipairs(ones) do
        Put("o" .. n .. pts.what, { kind = "ring", ground = true, x = pts[1][1], y = pts[1][2], rx = 0.006, ry = 0.009, who = pts.what,
                                    one = true, quiet = #ones > 1 or nil }, true, nil)
    end
    for g, pts in ipairs(goals) do
        local placed = false
        local doneHere = spotsDone[g]
        for i, t in ipairs(it.tellings) do
            local pl = t.place
            if t.kind == "place" and pl and what[i] and not IsTown(pl, mapID) then      -- (a town names no camp)
                local x, y, rx, ry = Box(pl, mapID)
                if x then
                    local inside = {}
                    -- (the margin round a place only for a place of a camp's size: a city's box reached the harpies by
                    -- the Oracle Glade with it, and named them "Darnassus", under the old ring. The user's shots, 28 Nov)
                    local big = math.max(rx or 0, ry or 0) > 0.12
                    local mx, my = big and 0 or GROUND_BY[1], big and 0 or GROUND_BY[2]
                    for _, pt in ipairs(pts) do
                        if math.abs(pt[1] - x) <= rx + mx and math.abs(pt[2] - y) <= ry + my then inside[#inside + 1] = pt end
                    end
                    local c = #inside > 0 and CampOf(inside, px, py)
                    if c then
                        c.label, c.told, c.spotDone, c.whats = pl.name, true, doneHere, pts.whats
                        c.labelAt = { x, y }
                        Add(c)
                        placed = true
                    end
                end
            end
        end
        -- (no spot inside the place the giver named: the camp nearest that place, not the one nearest you. Tumors,
        -- the user's shot of 28 Nov: "those that wander Wellspring Lake in northern Teldrassil", and the ring sat on
        -- the timberlings by Lake Al'Ameth, where they stood. "Tumors switched to showing down here?")
        local refx, refy, refName, refSmall, refRx, refRy
        if not placed and #pts > FEW_SPOTS then      -- (spread over many camps: which one is a choice)
            for i, t in ipairs(it.tellings) do
                local pl = t.place
                -- (a whole map, a city, is no place a camp lies by: the Enchanted Glade's words name Darnassus, the
                -- runner's errand, and the harpies by the glade were dropped for it. The user's shot, 28 Nov:
                -- "Harpies ground gone now")
                if t.kind == "place" and pl and what[i] and not IsTown(pl, mapID) then
                    local x, y, rx, ry = Box(pl, mapID)
                    if x then refx, refy, refName, refSmall, refRx, refRy = x, y, pl.name, true, rx or 0, ry or 0 break end
                end
            end
        end
        -- (no place, but a way from one: the camp that lies that way, not the one nearest you. Buzzbox 827, "It's just
        -- south of Auberdine": stood in Auberdine, its crawlers by the town were looped and the loop read "Auberdine".
        -- The user, 29 Nov: "quest says south of auberdine. but the actual objective is fethcing 6 crawler legs")
        if not placed and not refx and #pts > FEW_SPOTS then
            for i, t in ipairs(it.tellings) do
                if t.kind == "dir" and what[i] and t.dir then
                    local ax, ay
                    if t.place then ax, ay = Box(t.place, mapID) elseif it.q.map == mapID then ax, ay = it.q.x, it.q.y end
                    if ax then
                        local dx, dy = ns.AsToldVec(t.dir)
                        refx, refy = ax + dx * 0.04, ay + dy * 0.06
                        break
                    end
                end
            end
        end
        local c = (not placed) and #pts > 0 and CampOf(pts, refx or px, refy or py)
        -- (near the place: from its box's edge, not its middle. Wellspring Lake's box runs long, and Tumors' timberlings walk
        -- its north end, far from its middle: the user's print, 28 Nov)
        local nearNamed = c and refName and math.abs(c.x - refx) < refRx + 0.05 and math.abs(c.y - refy) < refRy + 0.07
        -- (for the mark print: what the camp was weighed against, 28 Nov)
        if c then
            c.why = refName and ("by %s? off %.3f, %.3f of box %.3f, %.3f: %s"):format(refName, c.x - refx, c.y - refy, refRx,
                refRy, nearNamed and "yes" or "no") or "no place named"
        end
        -- (by the place the giver named: marked even without the range switch, and named by it. Tumors, "those that
        -- wander Wellspring Lake in northern Teldrassil": the lake is the name, not the zone's north. The user's print,
        -- 28 Nov: "ring the north of Teldrassil", and nothing on the map, since no hand writes a direction)
        if nearNamed then c.told = true if refSmall then c.label, c.labelAt = refName, { refx, refy } end end
        -- (any place the giver named that lies by the ground names it, whether or not the words mark it themselves:
        -- the user's shot, 28 Nov, Tumors read "Timberlings" by Wellspring Lake, "It says wellspring lake")
        -- (only a place whose own ground holds the camp, and that is no town: the Enchanted Glade's words name
        -- Darnassus, the runner's errand, and its box reached the harpies by the glade. The user's shot, 28 Nov: the
        -- old ring round the harpies, named "Darnassus" under the hood)
        if c and not c.label then
            for _, t in ipairs(it.tellings) do
                local pl = t.place
                if t.kind == "place" and pl and not IsTown(pl, mapID) then
                    local x, y, rx, ry = Box(pl, mapID)
                    rx, ry = rx or 0, ry or 0
                    if x and math.abs(c.x - x) <= rx + 0.03 and math.abs(c.y - y) <= ry + 0.045 then
                        c.label, c.told = pl.name, true
                        c.labelAt = { x, y }
                        break
                    end
                end
            end
        end
        if c then
            c.spotDone, c.whats = doneHere, pts.whats
            for i, t in ipairs(it.tellings) do
                if (t.kind == "dir" or t.kind == "part") and what[i] and t.dir then
                    local ax, ay
                    if t.place then ax, ay = Box(t.place, mapID) elseif it.q.map == mapID then ax, ay = it.q.x, it.q.y end
                    if ax then
                        local dx, dy = ns.AsToldVec(t.dir)
                        if ns.AsToldToward(dx, dy, (c.x - ax) * 1.5, c.y - ay) then
                            c.told = true
                            -- (the Lab's quest marks: a way from a place names no ground for it. Buzzbox 827's crawlers,
                            -- "just south of Auberdine", were named "south of Auberdine", took Auberdine's own name and
                            -- circled the town. The user's shots, 29 Nov: "The loop seems to circle Auberdine". Its
                            -- creatures name it instead)
                            if ns.ToldMapOn and ns.ToldMapOn("on") then
                                c.away = t.place and t.place.name or nil
                                c.awayAt = { ax, ay, dx, dy }
                            elseif t.place and not c.label and not t.place.zone then
                                c.label = (t.kind == "part" and ("the " .. t.dir .. " of ") or (t.dir .. " of ")) .. t.place.name
                            end
                            break
                        end
                    end
                end
            end
            -- (a way from a place ends at the next place that way: Buzzbox 827's crawlers, "just south of Auberdine, real
            -- close", ran the whole coast. The user, 29 Nov: "Shade it to the top of ametharans text approx")
            -- (the next of the painter's names that way: the top of its letters, his stroke under them less a line's height.
            -- A place he did not letter, The Long Wash, is the crawlers' own beach, not an end)
            local painted = ns.ToldStrokes and ns.ToldStrokes[mapID]
            if c.awayAt and c.spots and #c.spots > 1 and painted then
                local ax, ay, dx, dy = c.awayAt[1], c.awayAt[2], c.awayAt[3], c.awayAt[4]
                local function Along(x, y) return (x - ax) * 1.5 * dx + (y - ay) * dy, math.abs(-(x - ax) * 1.5 * dy + (y - ay) * dx) end
                local stop = 0.15
                for name, r in pairs(painted) do
                    if name ~= c.away and r[4] == "a" then
                        local a, side = Along((r[1] + r[2]) / 2, r[3] - 0.035)
                        if a > 0.03 and side < 0.25 and a < stop then stop = a end
                    end
                end
                local kept = {}
                for _, pt in ipairs(c.spots) do
                    local a = Along(pt[1], pt[2])
                    if a >= -0.01 and a <= stop then kept[#kept + 1] = pt end
                end
                if #kept > 0 and #kept < #c.spots then
                    local l, r, tp, b = 1, 0, 1, 0
                    for _, pt in ipairs(kept) do l, r, tp, b = math.min(l, pt[1]), math.max(r, pt[1]), math.min(tp, pt[2]), math.max(b, pt[2]) end
                    c.spots, c.x, c.y, c.rx, c.ry = kept, (l + r) / 2, (tp + b) / 2, (r - l) / 2, (b - tp) / 2
                end
            end
            -- (ground the giver gave no name for: the loop alone, with ns.ToldMore("range"). But where the giver
            -- named a place and the camps we know lie elsewhere, and not the way the giver said either, the words
            -- win: the place named is marked, not a camp the giver did not send you to)
            if c.told or (range and not refName) then Add(c) elseif refName then namedSkip = true end
        end
    end
    -- (a spot inside a capital, seen on the zone's map: a small ring where it lies, never the pencilled ground, which
    -- would take the whole city for one errand. The user, 2026-11-27, of the City Gate on Teldrassil's map: "We dont
    -- want the entire darna penciled for 1 objective anyways. So why not ring on zonemap where darna gate is?")
    for n, c in ipairs(camps) do
        local town
        if C_Map and C_Map.GetMapInfoAtPosition and not TOWNS[mapID] then
            local ok, info = pcall(C_Map.GetMapInfoAtPosition, mapID, c.x, c.y)
            town = ok and info and TOWNS[info.mapID] or nil
        end
        if not (town and c.spotDone) then
            local r = town and 0.004 or 0.012
            Put("g" .. n, { kind = "ring", x = c.x, y = c.y, rx = (town and 0 or c.rx) + r, ry = (town and 0 or c.ry) + r, ground = true,
                            town = town, spotDone = c.spotDone, spots = c.spots, whats = c.whats, why = c.why, labelAt = c.labelAt,
                            away = c.away }, true, c.label)
        end
    end
    -- (nothing of the ground marked where the giver named a place: the words mark it, as where no ground is known)
    return #camps > 0 or #alts > 0 or #ones > 0 or not namedSkip
end

ns.ToldGroundMarks = GroundMarks      -- (for tools/told_ground_check.lua: the ground marks, run outside the game)
-- what to draw on this map: { kind, x, y (0..1), rx, ry, dx, dy, lead, label }
local function Collect(mapID)
    -- (a quest pointed at, in the panel, the tracker, at a pin or at its mark on the map, is drawn as a picked one while
    -- the pointer is on it: its name circled, its ground drawn where you stand in it. The user, 29 Nov: "both a hover and
    -- a pick should make the underline turn into a circle. Hovering is the preview of the click")
    local pointed = ns.toldPointed
    local function Picked(id) return id ~= nil and (id == leadId or id == pointed) end
    local list, byKey, faint = {}, {}, 0
    -- (the old look's switches, /told look gold and /told faint, went with the old marks on 7 Dec: a player's saved
    -- told.look or told.faint is not read, so it can never take the quest marks' directions away)
    local pencil, faintToo = true, false
    -- (the quest marks, QuestMarks.lua: every taken quest is placed, not only the panel's, so
    -- one name can hold one stroke for all of them. What it does not turn into a stroke it drops again. Each
    -- mark is a record: which quests put it there (quests), whether any of them still has counts to fill (live).)
    local all = ns.ToldMapOn and ns.ToldMapOn("stroke") and ns.ToldMapOn("all") or false
    local curId, curDone
    local function Put(key, m, lead, label)
        local e = byKey[key]
        if not e then
            -- (the quest pointed at counts as it does at rest, and is drawn past the cap: pointing adds, and never
            -- changes which other quests are shown. The user, 29 Nov, Auberdine: "Changing whats shown")
            if not (lead and curId ~= nil and curId == leadId) then
                if faint >= (all and 24 or MAX_FAINT) and not (pointed and curId == pointed) then return end
                faint = faint + 1
            end
            e = m
            byKey[key] = e
            list[#list + 1] = e
            if all and not faintToo and not Picked(curId) then e.extra = true end
        end
        if lead then
            e.lead, e.label, e.extra = true, label, nil
            if pointed and curId == pointed then e.pointed = true end
            if curId ~= nil and curId == leadId then e.picked = true end      -- (picked, not only pointed at)
        elseif label and not e.label then
            -- (a quest that is not the panel's keeps its place's name too: its mark is the same as when it leads,
            -- only lighter. It lost it here, and Twisted Hatred was "The Cleft" when picked and a ring when not:
            -- the user's shots, 28 Nov)
            e.label = label
        end
        if curId then
            e.quests = e.quests or {}
            e.quests[#e.quests + 1] = curId
            if not curDone then e.live = true end
        end
    end
    -- (the leading quest first, so its marks are never the ones the cap leaves out; one pointed at keeps its place)
    local now, ordered = ns.ToldNow(), {}
    for _, it in ipairs(now) do if leadId ~= nil and it.id == leadId then ordered[#ordered + 1] = it end end
    for _, it in ipairs(now) do if not (leadId ~= nil and it.id == leadId) then ordered[#ordered + 1] = it end end
    -- (only the quest the panel tells is drawn: the user, 2026-11-13, "lets try only the quest currently being
    -- held on the panel gets a circle". /told faint brings the other quests' faint rings back.)
    local doneOf = {}
    for _, it in ipairs(ordered) do
        local lead = Picked(it.id)
        local shown = lead or faintToo or all
        -- (what the words make of each telling: ns.AsToldMarks in AsToldRead.lua, the checker's rule too)
        local what = shown and ns.AsToldMarks(it.tellings, it.q.text, it.q.obj, it.id) or {}
        -- (where One log or the Lab's quest marks are: the leading quest's marks on its real ground, where the data knows it. Then the words'
        -- marks below are not drawn for it: ns.ToldMore, GroundMarks above.)
        local tellings = it.tellings
        -- A finished quest marks nothing: its ground is done with and the panel says the way back. (It fell back
        -- to the words' rings: the user's shots of 2026-11-24, 11:15, the finished bounty with "Ban'ethil
        -- Hollow" as a name and a loop named "Starbreeze Village" on the map's own lettering: "With astolds
        -- marks on i still get circles and placenames on map.")
        local marksOn = pencil and ns.ToldMore and ns.ToldMore("marks") or false
        local done = ((lead and marksOn) or all) and Complete(it.id) or false
        doneOf[it.id] = done
        curId, curDone = it.id, done
        -- (a delivery: nothing to count, the game calls it complete, its only place left the hand-in. Its "?" pin is the
        -- mark there, as for a finished quest: none of ours. The user, 29 Nov, of "Return to Denalan" hovered and Lake
        -- Al'Ameth circled by its pin: "abit overkill ... just the pin, no mark for a turn-in. Delivery or no". Its
        -- directions to the hand-in stay: the quest marks' DrawWays)
        local carried = not done and ns.ToldMapOn and ns.ToldMapOn("on") and ns.ToldMapOn("donepin") and not Counted(it.id)
        if carried then
            tellings = {}
        elseif done then
            -- (the told map keeps the places a finished quest named, as marks that are no longer live: a rubbed
            -- stroke, or nothing)
            if not all then tellings = {} end
        elseif marksOn and lead then
            -- (its own marks, by its id: the picked quest's and the one pointed at shared "g1", and the one pointed at
            -- took the picked one's name and lost its own. The user's shots, 29 Nov: "Crawlers" turned "Beached sea
            -- creatures", "hiding the thing hovered")
            local id = it.id
            if GroundMarks(it, mapID, what, function(key, m, l, label) Put("q" .. id .. key, m, l, label) end) then tellings = {} end
        elseif marksOn and all then
            local id = it.id
            if GroundMarks(it, mapID, what, function(key, m, _, label) Put("q" .. id .. key, m, false, label) end) then tellings = {} end
        end
        for i, t in ipairs(tellings) do
            local p = t.place
            local x, y, rx, ry
            if p and shown then x, y, rx, ry = Box(p, mapID) end
            local whole = p and p.zone and p.map == mapID
            if not shown then
                -- (not the panel's quest: nothing of it on the map)
            elseif t.kind == "place" and not what[i] then
                -- (a town to go back to, or to measure from, in any sentence of the quest: no ring)
            elseif t.kind == "place" and x and not whole then
                Put("p" .. p.name, { kind = "ring", x = x, y = y, rx = rx, ry = ry, place = p.name, zone = p.zone and true or nil }, lead and what[i] ~= "plain", p.name)
            elseif not pencil then
                -- (the gold look: places only)
            elseif lead and t.kind == "part" and x then
                local dx, dy = ns.AsToldVec(t.dir)
                Put("h" .. p.name .. t.dir, { kind = "part", x = x + dx * rx * 0.55, y = y + dy * ry * 0.55,
                                              rx = math.min(rx * 0.5, 0.2), ry = math.min(ry * 0.5, 0.2) }, true, nil)
            elseif lead and t.kind == "dir" then
                local dx, dy = ns.AsToldVec(t.dir)
                if p and x and not whole then
                    Put("d" .. p.name .. t.dir, { kind = "arrow", x = x, y = y, rx = rx, ry = ry, dx = dx, dy = dy }, true, nil)
                elseif not p and it.q.map == mapID and it.q.x then
                    Put("d" .. it.id .. t.dir, { kind = "arrow", x = it.q.x, y = it.q.y, rx = 0, ry = 0, dx = dx, dy = dy }, true, nil)
                end
            end
        end
    end
    curId = nil
    -- The name before the land (ns.ToldMore("name"), AsToldMore.lua: where One log is, or the quest marks; out of the Lab 7 Dec 2026. The idea the user called
    -- "Also worth a shot", 2026-11-24): a place you were only told of, on land you have not uncovered, is its
    -- name alone on the blank paper, no ring. The land draws in when you get there, and the ring with it.
    if ns.ToldMore and ns.ToldMore("name") and ns.IsUnexploredAt then
        for _, e in ipairs(list) do
            if e.kind == "ring" and e.lead and e.label then
                local ok, blank = pcall(ns.IsUnexploredAt, mapID, e.x, e.y)
                if ok and blank == true then e.nameOnly = true end
            end
        end
    end
    -- An arrow toward where a ring of the same quest already lies says nothing the ring doesn't, and says it
    -- worse: "north" is drawn due north, and north of Auberdine is open sea while the river it means runs into
    -- the Mist's Edge, north-east, which is ringed (the user, 2026-11-15: "an arrow out to sea ... is not what
    -- we want"). Within 60 degrees of the arrow counts; the place the arrow starts at does not.
    local out = {}
    for _, e in ipairs(list) do
        local keep = true
        if e.kind == "arrow" then
            for _, r in ipairs(list) do
                if r.kind == "ring" and r.lead then
                    local vx, vy = (r.x - e.x) * 1.5, r.y - e.y   -- (a map is half again as wide as it is high)
                    if vx * vx + vy * vy > 0.0004 and ns.AsToldToward(e.dx, e.dy, vx, vy) then keep = false break end
                end
            end
        end
        if keep then out[#out + 1] = e end
    end
    -- (the told map: a mark whose place the painter lettered becomes a stroke under his name, one a name)
    if ns.ToldStrokeTakes then
        local ok, got = pcall(ns.ToldStrokeTakes, mapID, out, faintToo)
        if ok and type(got) == "table" then out = got end
    end
    return out
end

-- (what As told gathers on a map for the quest marks: their directions, PaintedNames.lua, the Lab's By sight)
function ns.ToldMarksOn(mapID)
    if not mapID then return {} end
    return Collect(mapID)
end

-- (what each quest marks does not change with the zoom: gathered once a change (the quests, the one leading, where
-- you stand by a sixth of the map, a setting), and handed to each redraw as fresh copies, since the drawing marks its
-- records. Gathered again on every zoom step it was the last of the marks' lag: the user, 28 Nov)
local gathered, gatheredKey
local function Gathered(mapID, key)
    if key ~= gatheredKey or not gathered then
        gathered, gatheredKey = Collect(mapID), key
    end
    local out = {}
    for i, e in ipairs(gathered) do
        local copy = {}
        for k, v in pairs(e) do copy[k] = v end
        out[i] = copy
    end
    return out
end
-- The map's marks are the quest marks' (QuestMarks.lua and its parts, out of the Lab 7 Dec; Settings > Quests > Quest
-- marks): drawn on this host, from what As told gathers here. As told's own old marks (rings, arrows, hatched parts,
-- names in a font, the gold look) went with the move: the user, 2026-11-27, "The old rings, names, arrows, they are
-- meant to be replaced by our new extensive work." Without the quest marks (their code left out, or switched off, or
-- Dots only) As told draws nothing on the map: its panel and its words stay.
local function Draw(map, mapID, gatherKey)
    local on = ns.ToldMapOn and ns.ToldMapOn("on") or false
    local list = on and Gathered(mapID, gatherKey) or {}
    local canvas = map:GetCanvas()
    local W, H = canvas:GetWidth(), canvas:GetHeight()
    -- (the givers' directions and the strokes, QuestMarkPen.lua: they take what they draw from the list)
    if ns.ToldStrokeDraw then pcall(ns.ToldStrokeDraw, host, list, W, H, mapID) end
    -- (the pen's own pool, laid whole: QuestMarkPen.lua)
    if ns.ToldPenBegin then pcall(ns.ToldPenBegin, "ring") end
    if not on then
        if ns.ToldPenEnd then pcall(ns.ToldPenEnd, "ring") end
        if ns.ToldHandDone then pcall(ns.ToldHandDone) end
        host:Hide()
        return
    end
    ns.toldCurQuests = nil
    -- (the names, ticks, dots asked and hatching: QuestMarkLayers.lua)
    if ns.ToldBlendDraw then pcall(ns.ToldBlendDraw, host, W, H, mapID) end
    if ns.ToldPenEnd then pcall(ns.ToldPenEnd, "ring") end
    if ns.ToldHandDone then pcall(ns.ToldHandDone) end
    -- (their strength: As told's "The marks' opacity" as players had it, 90%; the setting went with the old marks)
    host.baseAlpha = 0.9
    -- (the quest marks give way to the close-up detail as the map's art does: ns.ToldUnderDetail)
    host.underA = host.baseAlpha * (ns.ToldUnderDetail and ns.ToldUnderDetail(map) or 1)
    host:SetAlpha(host.underA)
    -- (marks have a named level of their own once the shared list exists; until then, over the pins)
    local want
    if ns.ArtLevel and ns.ART_LEVELS and ns.ART_LEVELS.marks then
        local ok, v = pcall(ns.ArtLevel, map, "marks")
        if ok then want = v end
    end
    if not want then
        local _, top = ns.CanvasLevels(map)
        want = math.min((top or 0) + 3, 9000)
    end
    if host:GetFrameLevel() ~= want then host:SetFrameLevel(want) end
    host:Show()
end

local function Tick()
    local map = BattlefieldMapFrame
    if not map then return end
    if not host then
        local canvas = map:GetCanvas()
        host = CreateFrame("Frame", nil, canvas)
        host:SetAllPoints(canvas)

        -- (a click on a quest's mark picks it in the panel, as the hover previews; on the picked one, lets go, as in the
        -- panel and the tracker. Through the map's own click handlers: no frame over the map. The user, 29 Nov: "Can we
        -- make it so that a click there picks the quest in the panel?")
        if map.AddCanvasClickHandler then
            map:AddCanvasClickHandler(function(_, button)
                if button ~= "LeftButton" or IsModifierKeyDown() or (ns.QuillOut and ns.QuillOut()) then return false end
                if not (ns.ToldMapOn and ns.ToldMapOn("on") and ns.ToldMapHover) then return false end
                -- (a place the map has its own map for, a city or a sub-zone, is the map's to open: Darnassus is Crown of
                -- the Earth's turn-in, and a click there picked the quest instead of going into the city. The user, 29 Nov)
                if C_Map and C_Map.GetMapInfoAtPosition and map.GetMapID and map.GetNormalizedCursorPosition then
                    local okP, x, y = pcall(map.GetNormalizedCursorPosition, map)
                    local here = map:GetMapID()
                    if okP and x and here then
                        local okI, info = pcall(C_Map.GetMapInfoAtPosition, here, x, y)
                        if okI and info and info.mapID and info.mapID ~= here then return false end
                    end
                end
                pcall(ns.ToldMapHover)
                -- (the quest marks: a click on a place's name shows its quests' dots, the next puts them back.
                -- No pick: the user, 1 Dec, "clicking a placename with numerous ticks sycleing it in the panel
                -- surprised me". No place under the pointer: the click is the map's)
                if ns.ToldBlendPlaceClick then
                    local okC, took = pcall(ns.ToldBlendPlaceClick)
                    if okC and took then return true end
                end
                -- (no place's name: a quest's dot or its field keeps its hatching, the next click its dots. The user,
                -- 3 Dec: "Hover previews, click confirms". QuestMarkLayers.lua's ns.ToldBlendDotClick)
                if ns.ToldBlendDotClick then
                    local okD, tookD = pcall(ns.ToldBlendDotClick)
                    return okD and tookD or false
                end
                return false
            end, 20)
        end
        host:Hide()
    end
    -- (the quest marks on: Settings > Quests > Quest marks; As told's panel may be off)
    if not (map:IsVisible() and ns.ToldMapOn and ns.ToldMapOn("on")) then
        if host:IsShown() then host:Hide() end
        shownKey = nil
        return
    end
    local mapID, scale = map:GetMapID(), map:GetCanvasScale() or 1
    local close = math.floor((ns.IsShown and ns.IsShown("detail") and ns.DetailFade and ns.DetailFade(map) or 0) * 8 + 0.5)
    -- (the Lab's marks on the real ground: drawn again when an objective is done, and when you have walked a
    -- sixth of the map, since the camp marked is the one near you)
    local ground = ""
    if ns.ToldMore and ns.ToldMore("marks") then
        local pm, px, py = Here()
        ground = (ns.QuestVersion and ns.QuestVersion() or 0) .. (ns.ToldMore("range") and "r" or "") ..
                 ((pm == mapID and px) and (math.floor(px * 6) .. math.floor(py * 6)) or "")
    end
    -- (the quest marks are part of the painting, laid in the map's own pixels: only the pen's soft edge follows the
    -- zoom, so they are laid again in steps of a twentieth, not on every frame of a zoom. Laid every frame, the marks
    -- lagged the map: the user, 28 Nov)
    local keyScale = scale
    if scale > 0 then
        keyScale = math.floor(math.log(scale) / math.log(1.05) + 0.5)
        -- (the step moves once the wheel rests, ns.ToldZoomRest in QuestMarkLayers.lua)
        if ns.ToldZoomRest then keyScale = ns.ToldZoomRest(keyScale, mapID) end
    end
    local key = table.concat({ mapID or 0, stamp, keyScale, map:GetCanvas():GetWidth(), ns.toldPointed or leadId or 0,
                               (map.GetWidth and map:GetWidth()) or 0, close, ground,
                               ns.ToldBlendDrawKey and ns.ToldBlendDrawKey() or "" }, ":")
    if key == shownKey then return end
    -- (the blend, QuestMarkLayers.lua: when only what is asked for changed (a quest pointed at, pinned or let go),
    -- nothing of the quest layer is laid again; its kept pieces are shown and hidden, ns.ToldBlendAsk, and Draw is not
    -- called. From the record taken in the game, 30 Nov, "lag is still bad whenever i hover something": a whole Draw
    -- at every change of the pointer, 22 ms a time and up to 102. A Draw asked for by name (shownKey = nil) is whole)
    local blendBase = ns.ToldBlendBaseKey and ns.ToldBlendBaseKey() or nil
    -- (THE HITCH, 7 Dec, the blend alone: the close-up's fade is not in it, the marks' strength follows it every
    -- frame in the ticker below and nothing of the blend is laid for it. Each part kept apart, so /toldmap whole (the
    -- Lab's) can say which one asked for a whole look: zoom, walked and the like)
    local parts = blendBase and { mapID or 0, stamp, keyScale, map:GetCanvas():GetWidth(),
                                  (map.GetWidth and map:GetWidth()) or 0, ground, blendBase } or nil
    local base = parts and table.concat(parts, ":") or nil
    local light = base ~= nil and shownKey ~= nil and base == shownBase and ns.ToldBlendAsk ~= nil
    local why
    if parts and not light then
        local was = host.toldParts
        why = "asked"
        if was then
            for i, p in ipairs(parts) do
                if p ~= was[i] then
                    why = ({ "map", "lead or quest", "zoom", "map size", "map size", "walked", "quest data" })[i]
                    if i == 7 and tostring(p):match(":g%d+$") ~= tostring(was[i]):match(":g%d+$") then why = "names' glow" end
                    break
                end
            end
        else
            why = "first"
        end
    end
    if parts then host.toldParts = parts end
    shownKey, shownBase = key, base
    -- (timed for /bfi check, "AsTold draw" and "AsTold ask only")
    local t0 = debugprofilestop and debugprofilestop()
    local asked = false
    if light then
        local ok, done = pcall(ns.ToldBlendAsk, host, mapID)
        asked = ok and done == true
        if not ok and ns.RecordError then ns.RecordError("AsTold ask only: " .. tostring(done)) end
        if asked and t0 and ns.CostAdd then ns.CostAdd("AsTold ask only", t0) end
    end
    if not asked then
        Draw(map, mapID, table.concat({ mapID or 0, stamp, ns.toldPointed or leadId or 0, ground }, ":"))
        if t0 and ns.CostAdd then ns.CostAdd("AsTold draw", t0) end
        -- (what asked for it, counted beside the cost log, never in it: the Lab's /toldmap whole reads them, Lab/MarksDev.lua)

        if why and t0 then
            local w = ns.toldWholeWhy or {}
            ns.toldWholeWhy = w
            local r = w[why] or { 0, 0, 0 }
            w[why] = r
            local ms = debugprofilestop() - t0
            r[1], r[2], r[3] = r[1] + 1, r[2] + ms, math.max(r[3], ms)
        end
    end
    -- (the quest you are on changed, or came complete: its turn-in's glow follows, Tracker.lua's GlowPins)
    if ns.TrackerRefreshGlow and ns.ToldDoneLead then
        local d = ns.ToldDoneLead()
        if d ~= ns.toldDoneGlow then ns.toldDoneGlow = d pcall(ns.TrackerRefreshGlow) end
    end
end

do
    -- (a quest pointed at: drawn as the panel's until the pointer leaves it)
    function ns.ToldPoint(id)
        if id == ns.toldPointed then return end
        ns.toldPointed = id
        -- (the pointer moved: a click's hold on a quest's preview ends, QuestMarkLayers.lua's ns.ToldClickFresh)
        ns.toldPointSerial = (ns.toldPointSerial or 0) + 1
        -- (the Lab's blend: the key itself moves with what is pointed at, and Tick then shows and hides only. Asking for
        -- a Draw by name here laid the whole quest layer again at every move of the pointer)
        if not (ns.ToldBlendOn and ns.ToldBlendOn()) then shownKey = nil end
        if ns.ToldSoon and ns.ToldBlendOn and ns.ToldBlendOn() then
            ns.ToldSoon()
            if ns.QuestGroundSoon then ns.QuestGroundSoon() end
        end
    end
    -- (every quest pointed at goes through the tracker's hub: the panel's list, the pins, the quest ground)
    local hub = ns.HoverQuestGlow
    if hub then
        ns.HoverQuestGlow = function(id)
            hub(id)
            if ns.ToldMapOn and ns.ToldMapOn("on") then ns.ToldPoint(id) end
        end
    end
    -- (the map's marks pointed at: the quest lights in the tracker and its marks are inked. Read from the cursor in this
    -- ticker: no frame over the map, so nothing takes its clicks (.claude/rules/controls.md))
    local fromMap
    function ns.ToldMapHoverId() return fromMap end
    function ns.ToldMapHover()
        local map = BattlefieldMapFrame
        -- (nothing of ours is pointed at through a dungeon's map or a cave's view over the zone: ns.ToldMapCovered)
        local covered = ns.ToldMapCovered and ns.ToldMapCovered() or false
        -- (the quest marks: a place's name with its ticks is one thing to point at; every quest there is asked for)
        if ns.ToldBlendOn and ns.ToldBlendOn() and ns.ToldBlendPoint then
            local list, mapID
            if host and host:IsShown() and not covered and map and map:IsMouseOver() and map.GetNormalizedCursorPosition then
                local ok, x, y = pcall(map.GetNormalizedCursorPosition, map)
                mapID = map.GetMapID and map:GetMapID()
                if ok and x and y and ns.ToldHitQuestsAt then list = ns.ToldHitQuestsAt(mapID, x, y) end
            end
            fromMap = ns.ToldBlendPoint(list, host, mapID)
            return
        end
        -- (no quest marks: nothing on the map to point at; a quest the pointer was on is let go)
        if fromMap == nil then return end
        fromMap = nil
        if ns.TrackerPanelHover then pcall(ns.TrackerPanelHover, nil) end
        ns.ToldPoint(nil)
    end

end

local ticker = CreateFrame("Frame")
local since, lastScale, lastMap, hoverSince = 0, nil, nil, 0
-- (the Lab's blend: what was asked for is drawn at the next frame, not at the ticker's pace. The user, 30 Nov: "the
-- animation when hovering feels abit sluggish")
function ns.ToldSoon() since = RATE end
local sinceGround = 0
ticker:SetScript("OnUpdate", function(_, e)
    since = since + e
    -- (the Lab: every frame, the marks' strength by how much of the art the close-up has taken; the alpha alone)
    if ns.ToldUnderDetail and host and host.baseAlpha and host:IsShown() then
        local a = host.baseAlpha * ns.ToldUnderDetail(BattlefieldMapFrame)
        if a ~= host.underA then host.underA = a host:SetAlpha(a) end
    end
    -- (have you come to a quest's ground: every two seconds, map shown or not)
    sinceGround = sinceGround + e
    if sinceGround >= 2 then
        sinceGround = 0
        -- (a fault in it is recorded, /bfi check shows it: a plain pcall would leave the warning silently dead)
        if WaymarkDB then
            if ns.Safe then ns.Safe("ToldArrive", Arrive) else pcall(Arrive) end
            if ns.Safe then ns.Safe("ToldNearest", NearPass) else pcall(NearPass) end
            -- (arriving in a quest's ground, checked on its own: it waited for the map to redraw, and only the
            -- explore credit did that. The user, 28 Nov: "It needed the explore credit it seemed? Not the subzone change".
            -- A new arrival draws again at once)
            if gathered and ns.ToldSpend and ns.ToldSpent then
                local pm, px, py = Here()
                local new, inside = false, ""
                for i, e in ipairs(gathered) do
                    if e.ground and e.kind == "ring" and e.quests and pm and px and gatheredKey and gatheredKey:find("^" .. pm .. ":")
                       and math.abs(px - e.x) <= (e.rx or 0) * 1.1 + 0.006 and math.abs(py - e.y) <= (e.ry or 0) * 1.1 + 0.009 then
                        inside = inside .. i .. ","
                        for _, q in ipairs(e.quests) do
                            if not ns.ToldSpent(q) then pcall(ns.ToldSpend, q) new = true end
                        end
                    end
                end
                -- (going in or out of a ground draws again: the place's name and who is there trade places)
                if new or inside ~= (ns.toldInside or "") then shownKey = nil end
                ns.toldInside = inside
            end
        end
    end
    -- (while the map zooms, every frame: the names keep their size by the canvas's scale)
    local map = BattlefieldMapFrame
    local scale = map and map:IsVisible() and map:GetCanvasScale()
    -- (another map, at once too: a zone's marks left a moment on the continent stood there huge. The user, 28 Nov,
    -- of the painter's names: "stays large on the screen for a flash, carried over to continent view")
    local id = scale and map:GetMapID()
    if scale and (scale ~= lastScale or id ~= lastMap) then
        lastScale, lastMap = scale, id
        if WaymarkDB then pcall(Tick) end
        return
    end
    if host and host:IsShown() and ns.ToldMapHover then
        hoverSince = (hoverSince or 0) + e
        if hoverSince >= 0.08 then hoverSince = 0 pcall(ns.ToldMapHover) end
    end
    if since < RATE then return end
    since = 0
    if WaymarkDB then pcall(Tick) end
end)

-- (a row on the settings page changed: Options.lua through ns.OnSettingChanged)
-- (the marks come on: the list may have gone stale while the panel and the marks were both off, so the log is read
-- again at once; the same at login, PLAYER_LOGIN above)
local marksWere
function ns.ToldSettingChanged()
    shownKey, gatheredKey = nil, nil
    local marks = WaymarkDB and MarksKeep() or false
    if marks and not marksWere and not Cfg().on then
        logTries = {}
        pcall(ScanLog)
    end
    marksWere = marks
    if ns.ToldPanelEvent then ns.ToldPanelEvent("changed") end
end

SLASH_WAYMARKTOLD1 = "/told"
SLASH_WAYMARKTOLD2 = "/astold"
SlashCmdList.WAYMARKTOLD = function(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local c = Cfg()
    if msg == "off" or msg == "on" then
        c.on = msg == "on"
        shownKey = nil
        if ns.ToldPanelEvent then ns.ToldPanelEvent("changed") end
        print("|cffc8a86eWaymark|r: As told is " .. msg .. ".")
    elseif msg == "read" then
        for _, it in ipairs(ns.ToldNow()) do
            print("|cffc8a86e" .. (it.q.title or it.id) .. "|r" .. (it.q.fromLog and " (from the log)" or "") .. (it.id == leadId and "  [leads]" or ""))
            for _, t in ipairs(it.tellings) do
                print("   " .. t.kind .. " " .. (t.dir or "") .. " " .. (t.place and t.place.name or "(where it was said)") .. ": " .. t.words)
            end
            -- (what the game counts for it: the evidence for "Done.")
            if C_QuestLog and C_QuestLog.GetQuestObjectives then
                local ok, list = pcall(C_QuestLog.GetQuestObjectives, it.id)
                for _, o in ipairs(ok and type(list) == "table" and list or {}) do
                    print("   counts: " .. tostring(o.type) .. " " .. tostring(o.finished) .. " " .. tostring(o.text))
                end
                print("   done: " .. tostring(Complete(it.id)))
            end
        end
    elseif msg == "next" or msg == "prev" then
        if ns.ToldPanelNext then ns.ToldPanelNext(msg == "prev" and 1 or -1) end
    elseif msg == "list" then
        if ns.ToldPanelList then ns.ToldPanelList() end
    elseif msg == "story" then

        if ns.ToldPanelStory then ns.ToldPanelStory() end
    else
        if ns.ToldPanelToggle then ns.ToldPanelToggle() end
    end
end

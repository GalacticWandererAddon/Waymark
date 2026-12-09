local _, ns = ...

-- Your own remarks (out of the Lab with One log on 2026-12-07, slice 2; Forever only, Era leaves it out). One short
-- line in your character's own hand on a quest, made when a fact makes it true, never more than one a quest, and kept
-- as it was first written (WaymarkCharDB.remarks: the character's own, outside the Lab and the settings; it was there
-- before the move too, so nothing is copied).
-- On only where One log is and its remarks are (ns.OneLog("remarks"), ns.db.onelog.remarks: off turns off these and
-- the finished quest's line, DoneLine.lua). Off, no remark is made either.
-- The user, 2026-11-24, reading "Sven spoke of him too" as their own character's remark: "off-hand remarks by our
-- character to storydevelopments COOL!"; and on the idea worked out: "Yes! Voice and tone depends on zone, level,
-- and chain contents."
--
-- THE LINES BELOW ARE DRAFTS. They are the user's to rewrite (mockups/voice-sheet.md, "Your own remarks"). What
-- is built is the part that is not words: which fact, when, and which tone.
--   The facts, looked for a moment after a quest is taken, the first that holds:
--     one     you are sent to kill someone by name, and two or more of your other givers spoke of that name
--     spoke   the same, and one other giver did: the line names that giver
--     have    the quest was complete the moment you took it: you carry what it asks
--     again   it is to be turned in to someone who gave you a quest before (not this quest's own giver)
--     far     its chain has now been given in three zones: the line names where the chain began
--     place   the giver sent you to a place whose land you have already uncovered, on another map than the
--             giver's, and neither in a capital (nor "again" for a hand-in in a capital)
--   A fact used for one of your last two remarks is passed over, so the same line is not said again soon.
--   The tone, from where and who: "grim" in the dark zones, else "young" below level 20, "worn" from 45, "dry"
--   between. (Chain contents do not steer it yet.)
-- Where it shows: under the story in the As told panel at rest, in a hand of its own; and on the quest's page in
-- the world map's log, under the Description (QuestPage.lua adds it).
-- The dev commands (/remarks list | try one | clear) are in the Lab: Lab/OneLogPartsDev.lua.

local function On() return ns.OneLog and ns.OneLog("remarks") and true or false end
-- (what is on, read only: no Lab table now)
function ns.RemarksCfg() return { on = On() } end

local HAND = (ns.MEDIA or "") .. "Fonts\\ReenieBeanie.ttf"       -- (the book's hand for what YOU write; Kalam is Ewen's)
local PENCIL = { 0.80, 0.80, 0.78 }      -- (pencil grey, the reader's own notes' colour in the book, pale for the dark glass)
local ORDER = { "one", "spoke", "have", "again", "far", "place" }
ns.RemarkOrder = ORDER   -- (/remarks list, Lab/OneLogPartsDev.lua)

-- DRAFTS, a line a tone. {who} a giver's name, {name} the one spoken of, {place} where the chain began.
local LINES = {
    one = {
        young = "So this is the one they all spoke of.",
        dry = "So this is the one.",
        grim = "Everyone here says that name quietly.",
        worn = "I have heard that name often enough.",
    },
    spoke = {
        young = "{who} spoke of {name} too.",
        dry = "{who} spoke of {name} too.",
        grim = "{who} named {name} as well. That makes two.",
        worn = "{name} again. {who} said as much.",
    },
    have = {
        young = "I have these already!",
        dry = "I have these already.",
        grim = "I carry these already. Small mercies.",
        worn = "Already in my pack.",
    },
    again = {
        young = "Back to {who}, then.",
        dry = "{who} again.",
        grim = "{who} again. Still alive, then.",
        worn = "{who} again.",
    },
    far = {
        young = "A long way from {place} already.",
        dry = "A long way from {place}.",
        grim = "A long way from {place}, and further yet.",
        worn = "A long way from {place}.",
    },
    place = {
        young = "I know the place. I have been there.",
        dry = "I know the place.",
        grim = "I know the place. I did not like it.",
        worn = "I know the way without the map.",
    },
}
ns.RemarkLines = LINES

-- the zones that set a grim tone, by map
local GRIM = { [1431] = true, [1422] = true, [1423] = true, [1448] = true, [1419] = true, [1430] = true, [1420] = true,
               [1421] = true, [1451] = true, [1435] = true, [1428] = true }
-- (Duskwood, the Western and Eastern Plaguelands, Felwood, the Blasted Lands, Deadwind Pass, Tirisfal Glades,
-- Silverpine Forest, Silithus, the Swamp of Sorrows, the Burning Steppes)

local function Book()
    WaymarkCharDB = WaymarkCharDB or {}
    local t = WaymarkCharDB.remarks
    if type(t) ~= "table" then
        t = { made = {}, last = {} }
        WaymarkCharDB.remarks = t
    end
    t.made, t.last = t.made or {}, t.last or {}
    return t
end
ns.RemarksBook = Book   -- (/remarks clear, Lab/OneLogPartsDev.lua)

local function Tone()
    local map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    if map and GRIM[map] then return "grim" end
    local level = UnitLevel and UnitLevel("player") or 1
    if level < 20 then return "young" end
    if level >= 45 then return "worn" end
    return "dry"
end
ns.RemarkTone = Tone

local function Fill(line, with)
    return (line:gsub("{(%a+)}", function(k) return with[k] or "" end))
end
ns.RemarkFill = Fill   -- (/remarks list and try, Lab/OneLogPartsDev.lua)

-- The facts ----------------------------------------------------------------------------------------------------
local function Told() return WaymarkCharDB and WaymarkCharDB.told and WaymarkCharDB.told.quests or {} end

-- who you are sent to kill by name: an objective of one creature
local function Named(id)
    if not (C_QuestLog and C_QuestLog.GetQuestObjectives) then return nil end
    local ok, list = pcall(C_QuestLog.GetQuestObjectives, id)
    for _, o in ipairs(ok and type(list) == "table" and list or {}) do
        if type(o) == "table" and o.type == "monster" and o.numRequired == 1 and type(o.text) == "string" then
            local name = o.text:gsub("%s*:?%s*%d+%s*/%s*%d+%s*", ""):gsub("^%d+/%d+%s+", ""):gsub("%s+slain$", ""):gsub("%s+$", "")
            if #name >= 4 and name:match("^%u") then return name end
        end
    end
end

local FACTS = {}
function FACTS.one(id)
    local name = Named(id)
    if not name then return nil end
    local n, who = 0, nil
    for other, q in pairs(Told()) do
        if other ~= id and type(q) == "table" and type(q.text) == "string" and q.text:find(name, 1, true) then
            n = n + 1
            who = who or q.who
        end
    end
    return n, name, who
end
function FACTS.have(id)
    if not (ns.ToldComplete and ns.ToldComplete(id)) then return false end
    local ok, list = pcall(function() return C_QuestLog.GetQuestObjectives(id) end)
    for _, o in ipairs(ok and type(list) == "table" and list or {}) do
        if type(o) == "table" and o.type == "item" then return true end
    end
    return false
end
-- (the capitals: every errand in them is to someone you have met and somewhere you have been, so "again" and
-- "place" say nothing there. The user, 2026-11-26, of "I know the place. I have been there." on a Darnassus
-- errand: "Doesnt really fit the quest, its places in darnassus after all, gets abit melodramatic.")
local CITIES = { [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true }
-- (a quest given or handed in in a capital; asked once a quest, the answer does not change)
local capital = {}
local function InCapital(id)
    if capital[id] == nil then
        local q = Told()[id]
        local yes = q and q.map and CITIES[q.map] or false
        local ok, e = pcall(function() return ns.QuestEnds and ns.QuestEnds(id) end)
        if not yes and ok and e then
            yes = (e.from and e.from.map and CITIES[e.from.map]) or (e.to and e.to.map and CITIES[e.to.map]) or false
        end
        capital[id] = yes and true or false
    end
    return capital[id]
end
function FACTS.again(id)
    local q = Told()[id]
    local ok, e = pcall(function() return ns.QuestEnds and ns.QuestEnds(id) end)
    local to = ok and e and e.to and e.to.name
    if not to or (q and q.who == to) then return nil end
    if (e.to.map and CITIES[e.to.map]) or (q and q.map and CITIES[q.map]) then return nil end
    for other, o in pairs(Told()) do
        if other ~= id and type(o) == "table" and o.done and o.who == to then return to end
    end
end
function FACTS.far(id)
    local ok, chain = pcall(function() return ns.QuestChain and ns.QuestChain(id) end)
    if not (ok and chain and chain.steps and (chain.index or 0) >= 3) then return nil end
    local maps, n, first = {}, 0, nil
    for i = 1, chain.index do
        local oke, e = pcall(ns.QuestEnds, chain.steps[i].id)
        local m = oke and e and e.from and e.from.map
        if m then
            first = first or m
            if not maps[m] then maps[m] = true n = n + 1 end
        end
    end
    if n < 3 or not first then return nil end
    local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(first)
    return info and info.name or nil
end
function FACTS.place(id)
    if not (ns.ToldNow and ns.AsToldMarks and ns.IsUnexploredAt) or InCapital(id) then return false end
    local here = ns.ToldHereName and ns.ToldHereName() or ""
    for _, it in ipairs(ns.ToldNow()) do
        if it.id == id then
            local what = ns.AsToldMarks(it.tellings, it.q.text, it.q.obj, it.id)
            for i, t in ipairs(it.tellings) do
                local p = t.place
                -- (a place you have been to and left behind: not in a capital, and not on the map the quest was
                -- given on, where every place is close by)
                if t.kind == "place" and p and what[i] and not p.zone and p.map and p.x and p.name ~= here
                   and not CITIES[p.map] and not (it.q.map and CITIES[it.q.map]) and p.map ~= it.q.map then
                    local ok, hidden = pcall(ns.IsUnexploredAt, p.map, p.x, p.y)
                    if ok and hidden == false then return true end
                end
            end
        end
    end
    return false
end

-- the remark a quest earns now: its fact's key and the line, or nil
local function Consider(id)
    local book = Book()
    local recent = {}
    for _, k in ipairs(book.last) do recent[k] = true end
    local tone = Tone()
    local n, name, who = FACTS.one(id)
    for _, key in ipairs(ORDER) do
        if not recent[key] then
            local with
            if key == "one" then
                if n and n >= 2 then with = { name = name } end
            elseif key == "spoke" then
                if n == 1 and who then with = { name = name, who = who } end
            elseif key == "have" then
                if FACTS.have(id) then with = {} end
            elseif key == "again" then
                local to = FACTS.again(id)
                if to then with = { who = to } end
            elseif key == "far" then
                local place = FACTS.far(id)
                if place then with = { place = place } end
            elseif key == "place" then
                if FACTS.place(id) then with = {} end
            end
            if with then return key, Fill(LINES[key][tone] or LINES[key].dry, with) end
        end
    end
end
ns.RemarkConsider = Consider

local function Make(id)
    if not (WaymarkDB and On()) then return end
    local book = Book()
    if book.made[id] then return end
    local ok, key, line = pcall(Consider, id)
    if not (ok and key and line) then return end
    book.made[id] = { k = key, s = line }
    table.insert(book.last, 1, key)
    while #book.last > 2 do table.remove(book.last) end
    if ns.ToldSettingChanged then pcall(ns.ToldSettingChanged) end
end

-- for the panel (the line, its colour, its hand) and the quest's page (the line)
function ns.ToldRemark(id)
    if not (WaymarkDB and On()) then return nil end
    -- (/remarks try: a fact's line shown on the panel's quest, the Lab's ns.RemarkTrying, Lab/OneLogPartsDev.lua; nil
    -- in a build)
    local trying = ns.RemarkTrying and ns.RemarkTrying(id)
    if trying then return trying, PENCIL, HAND end
    local m = WaymarkCharDB and WaymarkCharDB.remarks and WaymarkCharDB.remarks.made and WaymarkCharDB.remarks.made[id]
    -- (a remark made before the capitals' rule, kept in the saved book, is not shown: the user, 2026-11-27, of
    -- Eyes of the Sentinels: "This quest doesnt warrant a pen remark")
    if m and m.s and (m.k == "place" or m.k == "again") and InCapital(id) then return nil end
    if m and m.s then return m.s, PENCIL, HAND end
end

-- a quest taken: a moment later, when its counts are known
local events = CreateFrame("Frame")
events:RegisterEvent("QUEST_ACCEPTED")
events:SetScript("OnEvent", function(_, _, a, b)
    local id = b or a
    if not (id and C_Timer and C_Timer.After) then return end
    C_Timer.After(2, function() pcall(Make, id) end)
end)

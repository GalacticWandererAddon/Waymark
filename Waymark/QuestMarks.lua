local _, ns = ...
local QM = {}
ns.QuestMarksParts = QM      -- (what the three files of the quest marks share: split.py, 7 Dec)

-- Quest marks (out of the Lab 7 Dec, the user: "Marks is the new standard for waymark"): the quest marks on the zone
-- maps, drawn on As told's map layer (AsTold.lua's Draw) whenever Settings > Quests > "Quest marks" is shown as "Ticks,
-- dots and hatching", the story panel on or off. "Dots only" leaves QuestGround.lua's dots alone. Three files, by part,
-- the split of Lab/ToldStroke.lua (mockups/told-marks/work/leave-lab/split.py; Lua holds 200 locals a file):
--   QuestMarks.lua       this: the switches, the ink and the hour, our hand's names and the names' glow
--   QuestMarkPen.lua     the pen: its strokes, the letters it writes, the givers' ways (directions)
--   QuestMarkLayers.lua  the layers: ticks, dots asked, hatching, the colour rule, the ground that remembers
-- What they share at load is handed over through ns.QuestMarksParts (QM); the few names set after load live in it.
-- Beside them: ToldWay.lua and ToldTell.lua (a giver's way, told in steps), ToldTickRow.lua (the tick row),
-- PaintedNames.lua (the painter's names lifted onto blank paper). The bench's tools stay in the Lab (Lab/MarksDev.lua:
-- /toldmap and /paintednames; Lab/MarksRun.lua, Lab/QuestPretend.lua, Lab/LandPretend.lua).
--
-- The layers  A tick a quest at rest, its dots, then its hatching, when shown (QuestMarkLayers.lua). The old look
--              before them and As told's own rings, names in a font and arrows went on 7 Dec. What As told asks by
--              name stays: ns.ToldStrokeTakes (its gathered marks, for the directions' ends) and ns.ToldStrokeDraw.
-- Our hand     A place's name the marks write where the painter's letters do not show is written in our own hand,
--              a skeleton of capitals with the pencil laid fresh along every letter (tools/hand_set.py, way "ours";
--              baked by tools/hand_names.py, each part cut to its own box by tools/names_split.py: Data/HandNames.lua
--              and Media/Marks/HandNames). The user's pick, 2026-11-27: "Blocky, neater, pale rim". On the map's own
--              scale, as the painter's letters are, with its pale rim as added light.
-- The pen     (27 Nov, the user's pick from mockups/told-marks/pen_uses.py: "Yes, your picks") Quest marks are drawn in
--              the painter's hand: his own dark (the darkest of his letters on this map, ns.SetNamesInk stepped
--              down), a solid line with a fine edge, and a narrow pale breath round it as his letters have. They
--              take the hour's tint as the map's art does (MapHour.lua), so at dusk and at night they sit in the
--              paper and are not laid over it. The underline (the pen's own, by hand), and directions in the same
--              ink, their arrowhead opened so it stays an arrow at the map's own size.
-- Heard of     Per character (WaymarkCharDB.heard[map][name]): a painted name a giver named to you, or that held
--              a stroke. Never taken back. ns.ToldHeard(map) gives the set to whoever draws names on blank paper.

-- SETTLED (7 Dec, the prune before the marks left the Lab): the bench's switches and sliders went, and the user's own
-- saved values (WaymarkDB.lab.toldmap) became the rule. The switches are the player's, Settings > Quests, the block
-- "Quest marks" (group `ground`, QuestGround.lua's): its eye `shown`; "Drawn as" `marks` (true: ticks, dots and
-- hatching, these marks; false: Dots only, QuestGround.lua's dots alone); "Directions on land you have not seen"
-- `ways`. The panel's lit directions are settled on (the user's value).
local function MarksOn()
    local g = ns.db and ns.db.ground
    return (g and g.shown and g.marks ~= false) and true or false
end
-- the pieces As told and this file ask for by name (ns.ToldMapOn): on whenever the marks are
local SETTLED = { stroke = true, signs = true, hand = true, all = true, sparse = true, heard = true, breath = true, waylit = true,
                  ticks = true, penmarks = true, underline = true, donepin = true, blend = true, blendhatch = true }
-- the sliders, as the user left them: a tick's colour (of its quest's, %), the dots a target shows, hatching from this
-- many places, an X up to this many, the other hatchings and dots while one is pointed at (%), a place's share of a
-- quest's spots (%; WorldLog.lua asks ns.ToldShare), directions' whisper of colour (%), arrowhead (%) and strength (%)
local RULE = { hue = 80, dots = 4, hatchAt = 6, x = 2, dim = 45, hush = 32, share = 50, wayHue = 35, wayHead = 130, wayA = 100 }
function ns.ToldShare() return RULE.share end
function ns.ToldBlendHue() return RULE.hue end
-- Each mark's own ink, highlight and size, as a share of its settled look, as the bench's tuning left them (the user,
-- 27-28 Nov: "We might need different strength/size for different marks"): the underline's highlight 140% and size
-- 170%, directions with no highlight; every other mark as baked. { ink, rim, size }
local TUNE = { underline = { 1, 1.4, 1.7 }, ways = { 1, 0, 1 } }
local POOL_TUNE = { way = "ways", mark = "ticks", ring = "x" }
local function Tune(kind)
    local v = TUNE[kind]
    if v then return v[1], v[2], v[3] end
    return 1, 1, 1
end
ns.ToldTune = Tune
function ns.ToldMapOn(key)
    if not (WaymarkDB and MarksOn()) then return false end
    -- ("Directions on land you have not seen": the givers' ways, DrawWays)
    if key == "ways" then return ns.db.ground.ways ~= false end
    return (key == "on" or SETTLED[key]) and true or false
end
local On = ns.ToldMapOn

-- the painter's hand: his darkest, from his own letters. Redridge measured (pen.py's painter_colour); elsewhere his
-- map's ink (the painted names finder's, ns.SetNamesInk) stepped down the same way
local INK_DEFAULT, INK_STEP = { 0.146, 0.064, 0.019 }, { 0.375, 0.29, 0.95 }
local RIM_PAPER = { 0.93, 0.86, 0.68 }       -- the pale breath: paper's own light, as in pen.py
local LAYER = { blank = 0.62, sketch = 0.8, paint = 0.95 }

local function Trim(n) return (n:gsub("^%s+", ""):gsub("%s+$", "")) end
local function Now() return GetTime and GetTime() or 0 end
local function Place(r) return r[4] == "a" or r[4] == "o" end

-- the place boxes of a map, by name (the places list: named areas, then marks)
local boxes, boxesFrom = {}, {}
local function Boxes(mapID)
    -- (kept while the places list hands back the same rows: it builds them anew at login, when the client's own
    -- boxes and the character's finds are in)
    local rows = ns.PlacesOn and ns.PlacesOn(mapID) or {}
    local b = boxes[mapID]
    if b and boxesFrom[mapID] == rows then return b end
    b = {}
    boxesFrom[mapID] = rows
    for _, p in ipairs(rows) do
        local n = p.name and Trim(p.name)
        if n and (not b[n] or p.source == "area") then b[n] = p end
    end
    boxes[mapID] = b
    return b
end

local function Heard(mapID, name)
    if not (On("heard") and WaymarkCharDB) then return end
    local h = WaymarkCharDB.heard
    if not h then
        h = {}
        WaymarkCharDB.heard = h
    end
    h[mapID] = h[mapID] or {}
    if not h[mapID][name] then h[mapID][name] = true end
end
function ns.ToldHeard(mapID)
    return WaymarkCharDB and WaymarkCharDB.heard and WaymarkCharDB.heard[mapID] or nil
end
local function Rubbed(mapID, make)
    if not WaymarkCharDB then return nil end
    local r = WaymarkCharDB.rubbed
    if not r then
        if not make then return nil end
        r = {}
        WaymarkCharDB.rubbed = r
    end
    if make then r[mapID] = r[mapID] or {} end
    return r[mapID]
end

-- can the stroke stand under this name now: the paint shows it, or the painted names piece lifts it on blank paper
-- the game shows the land you have not explored (the map's own setting) and no pencil is laid over it: the whole
-- painting is there, his names with it. The painted names finder then lifts none (its Revealed), so the underline
-- goes under his painted name as it stands (the user, through the finder, 27 Nov: "if unexplored is set to shown,
-- it should probably be off, and marks will fallback on the strike under")
local function Revealed(mapID)
    return ns.IsShown and ns.IsShown("explore") and not (ns.PencilOn and ns.PencilOn(mapID)) and true or false
end
local wanted, wantedWas = {}, {}   -- [mapID] = { [name] = true }: every painted name the marks want, this lay and the last
local function Stands(mapID, name, r)
    -- (the pencil on: its squares say whether his letters are drawn, ns.ToldHisMask below; any column hidden, his lifted
    -- name is wanted for it, and the stroke stands where any of his shows or the lift takes the name)
    local m = ns.ToldHisMask and ns.ToldHisMask(mapID, name)
    local some = m and m:find("1", 1, true) and true or false
    if m and not m:find("0", 1, true) then return true end
    if not m then
        if not ns.IsUnexploredAt or Revealed(mapID) then return true end
        local x, y = (r[1] + r[2]) / 2, r[3]
        local ok, blank = pcall(ns.IsUnexploredAt, mapID, x, y)
        if not (ok and blank == true) then return true end
        -- (seen from afar: the sighted land's pencil has his name there already)
        if ns.SightLandSeen then
            local oks, firm = pcall(ns.SightLandSeen, mapID, x, y)
            if oks and (tonumber(firm) or 0) > 0 then return true end
        end
    end
    -- (blank paper: the painted names finder lifts his name for us. It lifts the names the marks want; it asked
    -- only the names already underlined, and a name was underlined only once lifted, so a quest's place found by
    -- its ground never got either: The Oracle Glade, the user's shots of 27 Nov, a circle or nothing)
    -- (the painted names are asked again only for a name new to this gather: As told gathers once a change, the
    -- whole look comes at every zoom step, and each such name redrew all the painted names at every step. The
    -- release review, 8 Dec; ten zoom steps on blank paper, two such names: 20 redraws, now none)
    wanted[mapID] = wanted[mapID] or {}
    if not wanted[mapID][name] then
        wanted[mapID][name] = true
        if not (wantedWas[mapID] and wantedWas[mapID][name]) and ns.PaintedNamesRefresh then pcall(ns.PaintedNamesRefresh) end
    end
    if some then return true end
    return (r[5] and ns.PaintedNameTakes and ns.PaintedNameTakes(mapID, name)) and true or false
end

-- Is the part of a quest that is done at this place finished? The user, 2026-11-27, of Eyes of the Sentinels, four
-- objectives each at a named place: "Completing the objective the mark is underlining does not clear it." True when
-- an objective of the quest that names the place (by its words: "Craftsman's Terrace Inn" names Craftsmen's Terrace)
-- is finished.
local function Words(s)
    local out = {}
    for w in s:lower():gmatch("[%a']+") do
        w = w:gsub("'", "")
        if #w >= 4 and w ~= "the" then out[#out + 1] = w:sub(1, 6) end
    end
    return out
end
local function PlaceDone(id, place)
    if not (C_QuestLog and C_QuestLog.GetQuestObjectives and id and place) then return false end
    -- (what a quest asks is one rule for every part, ns.QuestAsks in AsTold.lua: every session's card, 27 Nov)
    local ok, list
    if ns.QuestAsks then ok, list = pcall(ns.QuestAsks, id) else ok, list = pcall(C_QuestLog.GetQuestObjectives, id) end
    if not (ok and type(list) == "table") then return false end
    local want = Words(place)
    if #want == 0 then return false end
    for _, o in ipairs(list) do
        if type(o) == "table" and o.finished and type(o.text) == "string" then
            local text, all = o.text:lower():gsub("'", ""), true
            for _, w in ipairs(want) do
                if not text:find(w, 1, true) then all = false break end
            end
            if all then return true end
        end
    end
    return false
end
ns.ToldPlaceDone = PlaceDone

-- (a completed quest has no quest marks of its own: the game's pin shows where to hand it in. The user, 27 Nov: "For
-- completed quests, I think we stick with a pin for now, to be honest. There is no good way to tell them apart from
-- noncompleted, and it saves half the amount of marks." Done is ns.ToldComplete, the one rule)
local function DonePin(id)
    if not (id and MarksOn() and ns.ToldComplete) then return false end
    local ok, v = pcall(ns.ToldComplete, id)
    return ok and v and true or false
end

-- As told's marks on a map, each with its rung. (No stroke is taken out of the rings since the layers lay the places,
-- 30 Nov; the old ladder's strokes went, 7 Dec.) states: what ns.ToldStrokeState and ns.ToldSignLaid read, empty now
local states = {}      -- [mapID] = { at = when, names = {}, signs = {} }
function ns.ToldStrokeTakes(mapID, list, faintToo)
    wantedWas[mapID], wanted[mapID] = wanted[mapID], nil   -- (asked afresh each lay: a quest handed in lets its name go)
    -- (the turn-in's mark of a completed quest: none, the game's pin has it)
    local kept = {}
    for _, e in ipairs(list) do if not e.back then kept[#kept + 1] = e end end
    list = kept
    local out = {}
    -- (the places already named by a mark that stays: a sparse mark never writes a name twice)
    local said = {}
    for _, e in ipairs(list) do
        if e.lead and e.label then said[e.label] = true end
    end
    for _, e in ipairs(list) do
        e.rung = e.ground and 2 or 3
        local live = e.live or not e.quests
        -- (every quest that marks this place has done what it asked here)
        if live and e.spotDone then live = false end
        if live and e.place and e.quests and #e.quests > 0 then
            local all = true
            for _, id in ipairs(e.quests) do
                if not PlaceDone(id, e.place) then all = false break end
            end
            if all then live = false end
        end
        -- (a whole zone named, on a map that shows several: no ring round all of it. The user's shot, 2026-11-27: a
        -- ring round the whole of Teldrassil on Kalimdor. The zone's own name is painted there already.)
        if e.zone and e.kind == "ring" then live, e.quests, e.back = false, {}, true end
        if not live or e.back then
            -- (a finished quest's place: nothing)
        elseif e.extra and not faintToo then
            -- (a quest that is not the panel's: its sparse mark. Its place's name in our hand where it has one, written
            -- where its ground lies, lighter; else its real ground)
            if e.kind == "ring" then
                if e.label and not said[e.label] then
                    said[e.label] = true
                    e.sparse, e.nameOnly = true, true
                    out[#out + 1] = e
                elseif not e.label and e.ground then
                    e.sparse = true
                    out[#out + 1] = e
                end
            end
        else
            out[#out + 1] = e
        end
    end
    states[mapID] = { at = Now(), names = {}, signs = {} }
    return out
end
function ns.ToldStrokeNames(mapID)
    local out = {}
    for name in pairs(wanted[mapID] or {}) do out[name] = true end
    for name, v in pairs(states[mapID] and states[mapID].names or {}) do
        if v[1] ~= "ghost" then out[name] = true end
    end
    return out
end

-- The one answer for a name's stroke, for the map and the log: "stroke", "double", "ghost" or nil; then whether
-- it is the quest the panel tells. Worked out again at most every 2 seconds.
local asking = false
function ns.ToldStrokeState(mapID, name)
    if not (mapID and name) then return nil end
    local st = states[mapID]
    if (not st or Now() - st.at > 2) and not asking and ns.ToldMarksOn then
        asking = true
        pcall(ns.ToldMarksOn, mapID)
        asking = false
        st = states[mapID]
    end
    local v = st and st.names[Trim(name)]
    if not v then return nil end
    return v[1], v[2]
end

-- Does a told mark hold this sign of ns.PaintedSigns[mapID] now (its number in that list)? For whoever else draws
-- the painter's signs (the sighted land's far towers): a sign As told has is As told's to lay, never drawn twice.
-- (No told mark lays a sign since the old ladder's strokes went, 7 Dec: states' signs are always empty, so the answer is
-- always no. It gathered As told afresh every 2 s to say so, and the gather reset the names the marks want. The release
-- review, 8 Dec: the answer without the gather)
function ns.ToldSignLaid(mapID, at)
    return false
end

-- What this character knows of a place, in one answer for every piece that draws it (the user, 2026-11-26: "how
-- they know about it can be reflected in how its drawn, marked or painted"). Two words come back:
--   by word   "told" (a quest you carry marks it), "finished" (you rubbed it out), "heard" (a giver named it), nil
--   by land   "walked" (paint), "seen" (the pencil's sketch; the sighted land's own word where that piece is in),
--             nil (blank paper)
-- The look follows from the answer: heard is the name alone, told the stroke or the sign, seen the pencil, walked
-- the paint, finished the ghost. Asked by name, on the map the place lies on.
function ns.ToldKnows(mapID, name)
    if not (mapID and name) then return nil end
    name = Trim(name)
    local word
    local st = ns.ToldStrokeState(mapID, name)
    if st == "ghost" then word = "finished" elseif st then word = "told" end
    if not word then
        local rubbed, heard = Rubbed(mapID), ns.ToldHeard(mapID)
        word = (rubbed and rubbed[name] and "finished") or (heard and heard[name] and "heard") or nil
    end
    local x, y
    local r = ns.ToldStrokes and ns.ToldStrokes[mapID] and ns.ToldStrokes[mapID][name]
    local pl = Boxes(mapID)[name]
    if pl then x, y = pl.x, pl.y elseif r then x, y = (r[1] + r[2]) / 2, r[3] end
    local land
    if x then
        local blank = false
        if ns.IsUnexploredAt then
            local ok, b = pcall(ns.IsUnexploredAt, mapID, x, y)
            blank = ok and b == true
        end
        local walked
        if ns.PencilWalked then
            local ok, w = pcall(ns.PencilWalked, mapID, x, y)
            if ok then walked = w end
        end
        if not blank and walked ~= false then
            land = "walked"
        elseif not blank then
            land = "seen"
        elseif ns.SightLandSeen then
            local ok, v = pcall(ns.SightLandSeen, mapID, x, y)
            if ok and (tonumber(v) or 0) > 0 then land = "seen" end
        end
    end
    return word, land
end

-- The ink and the hour --------------------------------------------------------------------------------------
local inkOf = {}
local function Ink(mapID)
    local c = inkOf[mapID or 0]
    if c then return c end
    local his = mapID and ns.SetNamesInk and ns.SetNamesInk[mapID]
    c = his and { his[1] * INK_STEP[1], his[2] * INK_STEP[2], his[3] * INK_STEP[3] } or INK_DEFAULT
    inkOf[mapID or 0] = c
    return c
end
ns.ToldInk = Ink
-- the hour's tint on this map, as MapHour.lua lays it on the art (1, 1, 1 where it lays none)
local function HourTint(mapID)
    local c = ns.db and ns.db.mapHour
    if not (c and c.on and ns.MapHourTint and ns.MapHourNow) then return 1, 1, 1 end
    if ns.Perf and ns.Perf("effects") then return 1, 1, 1 end
    if ns.MapOnContinent and ns.MapOnContinent() then return 1, 1, 1 end
    local h = ns.MapHourNow()
    local r, g, b = ns.MapHourTint(h)
    if ns.LabSkyTint and mapID then
        local ok, r2, g2, b2 = pcall(ns.LabSkyTint, mapID, h, r, g, b)
        if ok and r2 then r, g, b = r2, g2, b2 end
    end
    return r, g, b
end
local tint = { 1, 1, 1, map = nil }
local inTint = setmetatable({}, { __mode = "k" })   -- every texture and line laid here: [t] = its own colour
local function SetTint(mapID)
    local r, g, b = HourTint(mapID)
    tint[1], tint[2], tint[3], tint.map = r, g, b, mapID
end
-- a piece's colour, in the hour's light: kept as t.col for its fades. t.toldHold (the hatching's lines and pale line
-- alone, KEEP.FieldLook; 4 Dec, the user: "It doesnt have to dim 1-1 with the map imo ... dark areas/times could keep some
-- faint increase"): the hour's tint keeps its hue, its lightness only lum ^ toldHold (1: as the map, 0: the day's)
local function Col(t, r, g, b, a)
    -- (THE HITCH, 7 Dec: its tables kept and filled, not made anew at every piece of every look; and the colour sent to
    -- the game only when it differs from what was sent, t.vc. A glow's fade sets its own and forgets t.vc)
    local own = inTint[t]
    if own then own[1], own[2], own[3], own[4] = r, g, b, a else inTint[t] = { r, g, b, a } end
    local k1, k2, k3, p = tint[1], tint[2], tint[3], t.toldHold
    if p and p < 1 then
        local lum = 0.3 * k1 + 0.59 * k2 + 0.11 * k3
        if lum > 0.01 and lum < 1 then
            local m = lum ^ p / lum
            k1 = k1 > 1 and k1 or math.min(1, k1 * m)
            k2 = k2 > 1 and k2 or math.min(1, k2 * m)
            k3 = k3 > 1 and k3 or math.min(1, k3 * m)
        end
    end
    local c1, c2, c3 = r * k1, g * k2, b * k3
    local c = t.col
    if c then c[1], c[2], c[3], c[4] = c1, c2, c3, a else t.col = { c1, c2, c3, a } end
    if t.anim then return end
    if t.glowFade then t.vc = nil return ns.ToldGlowFadeCol(t) end      -- (a name's glow fading at a hidden square)
    local vc = t.vc
    if vc and vc[1] == c1 and vc[2] == c2 and vc[3] == c3 and vc[4] == a then return end
    t:SetVertexColor(c1, c2, c3, a)
    if vc then vc[1], vc[2], vc[3], vc[4] = c1, c2, c3, a else t.vc = { c1, c2, c3, a } end
end
-- (the hour moved on with the map open: only when the tint changed, never each frame)
local function Retint()
    local mapID = tint.map
    if not mapID then return end
    if ns.ToldNameGlowRelight then ns.ToldNameGlowRelight() end
    local r, g, b = HourTint(mapID)
    if math.abs(r - tint[1]) + math.abs(g - tint[2]) + math.abs(b - tint[3]) < 0.004 then return end
    tint[1], tint[2], tint[3] = r, g, b
    local H      -- (the hour for the night's ink, worked out once a pass, at its first piece that needs it)
    for t, c in pairs(inTint) do
        if t:IsShown() then
            -- (a direction's own stretch keeps its quest's ink: its colour again at this hour, THE NIGHT'S INK)
            local n = c
            if t.toldInk and ns.ToldInkOf then
                H = H or ns.ToldInkHour()
                n = ns.ToldInkOf(t.toldInk, H)
            end
            Col(t, n[1], n[2], n[3], c[4])
        end
    end
    if ns.ToldRehour then ns.ToldRehour() end
end
if ns.UpdateMapHour and hooksecurefunc then
    hooksecurefunc(ns, "UpdateMapHour", function() pcall(Retint) end)
end
ns.ToldRetint = Retint
ns.ToldSetTint = SetTint      -- (for the checks: the hour's tint as a whole draw takes it)

-- Drawing ---------------------------------------------------------------------------------------------------
-- (QM.layMap: shared by the parts)                 -- (the map being laid: its ink)

-- what lies under a name: blank paper, the pencil's sketch, or paint
local function Layer(mapID, e)
    if ns.IsUnexploredAt and not Revealed(mapID) then
        local ok, blank = pcall(ns.IsUnexploredAt, mapID, e.x, e.y)
        if ok and blank == true then
            -- (land seen from afar and sketched before it is uncovered, the sighted land's piece: the pencil is
            -- there, fainter the further off, and the stroke follows it. ns.SightLandSeen gives 0..1, nil unseen.)
            if ns.SightLandSeen then
                local oks, firm = pcall(ns.SightLandSeen, mapID, e.x, e.y)
                firm = oks and tonumber(firm) or 0
                if firm > 0 then return "sketch", math.min(1, firm) end
            end
            return "blank"
        end
    end
    if ns.PencilWalked and mapID then
        local ok, walked = pcall(ns.PencilWalked, mapID, e.x, e.y)
        if ok and walked == false then return "sketch" end
    end
    return "paint"
end
-- Is the map's paint drawn at this spot (0..1)? Blank paper and the pencil's sketch are not paint. For the directions,
-- which live only where the paint is not (the user, 2 Dec: "our directions only on unexplored and penciled land")
do
    local probe = {}
    function ns.ToldPainted(mapID, x, y)
        probe.x, probe.y = x, y
        return (Layer(mapID, probe)) == "paint"
    end
end

-- The settings' "Lettering size" (Settings, Quests, As told; ns.db.told.size, 12 its default) sets the names we write:
-- our hand, the painter's letters set anew, and the X's or the prints' name. It once only sized the font's letters,
-- which the quest marks never show: the user, 27 Nov, "Feels like half the switches in the test tab dont do anything"
local function LetterScale()
    -- (settled, 28 Nov: our hand's sizes are the lettering test's, 9 and 8. The settings' "Lettering size" sizes the
    -- shipped As told's font alone now; the user, of it on the bench: "Dont need it then")
    return 1
end

-- Our own hand: a name As told would write, laid from the bake in its place. True when it was laid.
local HAND_PEOPLE, HAND_LAND = 0.9, 0.8          -- (sizes 9 and 8 of the bake's cap of 10)
local HAND_GLOW = 0.25
local BEAST_GLOW, BEAST_INK = 0.20, 0.95             -- (creatures' names: the glow and the ink settled on the test)
local HAND_PAD = 6                                -- (art pixels of room the bake leaves round a name: tools/hand_names.py PAD)
local HAND_GOLD, HAND_CREAM = { 0.95, 0.80, 0.42 }, { 1.0, 0.97, 0.82 }
local handPool, handUsed = {}, 0
local function HandTex(host, mapID, blend, his)
    handUsed = handUsed + 1
    local t = handPool[handUsed]
    if not t then
        t = host:CreateTexture(nil, "ARTWORK")
        t.toldHand = true
        handPool[handUsed] = t
    end
    t.glowRel, t.glowFade = nil, nil
    -- (his: a place the painter lettered, in our hand for blank paper; its own sheets, tools/hand_names.py his)
    -- (a sheet's first use, timed apart by the first look's recorder, Lab/MarksDev.lua: nil without the dev copy)
    local R = ns.toldRec
    if R then R.SheetIn(ns.MARKS_MEDIA .. (his and "HandNamesHis\\" or "HandNames\\") .. mapID) end
    t:SetTexture(ns.MARKS_MEDIA .. (his and "HandNamesHis\\" or "HandNames\\") .. mapID)
    if R then R.SheetOut() end
    t:SetBlendMode(blend)
    t:ClearAllPoints()
    if t.turned and t.SetVertexOffset then
        for i = 1, 4 do t:SetVertexOffset(i, 0, 0) end
        t.turned = nil
    end
    t:Show()
    return t
end
-- D, THE NAME IS THE MARK (6 Dec; the user's method, "we can use ourhands glow, to up the glow behind the names alittle,
-- because that glow is modeled on the painters own. It wouldnt touch the lettering at all"; picked: "Our hand's own"
-- strength). At rest, the painter's name of a place with work gets our hand's warm glow behind it: gold light added at
-- 0.42 (the user's pick, 7 Dec, of the hand's own 0.30: "0.42 for strength"), from tools/name_glow.py's bake (Media/Marks/NameGlow, Data/NameGlow.lua),
-- his letters cut out of it so his ink stays as it is. On the hand's pool: laid and put away with the names. true: laid
-- ONLY WHERE HIS LETTERS SHOW (7 Dec; the user, of Moonbrook half on unexplored land: "its not skipped on unexplored
-- land, so one can see the glow but not letters there"). The glow's box is cut by what draws the zone's art, his letters
-- with it: the pencil's 48 x 32 squares, painted where walked or sketched where sighted (Pencil.lua's
-- ns.PencilSeenSquares); without the pencil, the game's explored pieces (ns.IsUnexploredAt); all of it with unexplored
-- land shown. ONE RUN (7 Dec; the user, of the first cut by squares: "Moonbrook half revealed. Pixelated glow around"):
-- cut at square borders above and below his letters, the glow's light stood in hard boxes. Now a name's glow is cut only
-- left and right: a column of the name counts as shown when the squares under his letters' own line show (half of it at
-- least), and each end of a shown run fades to nothing over 12 art px; above and below, the glow's own soft fade. A name
-- whose columns all show keeps its one piece, as before. Laid with the names, never at a frame; laid again when a
-- glowing name's shown run changes (ns.ToldGlowKey)
-- is the zone's art drawn on square (c, row) of the pencil's 48 x 32? P, S: the pencil's painted and sighted squares
-- (S true: all sighted), nil without the pencil here
function ns.ToldArtShownAt(mapID, c, row, P, S)
    if P then
        local i = row * 48 + c + 1
        return (P[i] or S == true or (S and S[i])) and true or false
    end
    if not ns.IsUnexploredAt then return true end
    local ok, blank = pcall(ns.IsUnexploredAt, mapID, (c + 0.5) / 48, (row + 0.5) / 32)
    return not (ok and blank == true)
end
-- a glow's box (r: NameGlow's row, art px) over those squares, column by column: "1" where the squares under his
-- letters' line show (the box less the bake's 8 px round the letters, tools/name_glow.py PAD; half its height at least),
-- "0" not; then its first and last column
function ns.ToldGlowMask(mapID, r)
    local c0, c1 = math.max(0, math.floor(r[1] / 1002 * 48)), math.min(47, math.floor((r[3] - 0.01) / 1002 * 48))
    local ch = 668 / 32
    local y0, y1 = r[2] + 8, r[4] - 8
    if y1 - y0 < 2 then y0, y1 = (r[2] + r[4]) / 2 - 1, (r[2] + r[4]) / 2 + 1 end
    local w0, w1 = math.max(0, math.floor(y0 / ch)), math.min(31, math.floor((y1 - 0.01) / ch))
    local P, S
    local all = Revealed(mapID)
    if not all and ns.PencilSeenSquares then
        local ok, p, s = pcall(ns.PencilSeenSquares, mapID)
        if ok and p then P, S = p, s end
    end
    local out = {}
    for c = c0, c1 do
        local on = all
        if not on then
            local lit = 0
            for w = w0, w1 do
                if ns.ToldArtShownAt(mapID, c, w, P, S) then lit = lit + math.min(y1, (w + 1) * ch) - math.max(y0, w * ch) end
            end
            on = lit >= (y1 - y0) / 2
        end
        out[#out + 1] = on and "1" or "0"
    end
    return table.concat(out), c0, c1
end
-- A PLACE WITH WORK ALWAYS HAS A NAME (7 Dec; the user, of Moonbrook with the pencil on: "ticks with no blank painters
-- names. We have underline on hover, and position, but no name"). The game called Moonbrook explored, so his letters
-- were taken as showing; the pencil had not drawn them. Do his letters show? With the pencil on, its squares say, as for
-- the glow: his letters' columns (Data/PaintedNameArt.lua's box, else his stroke's foot), "1" shown, "0" not; then
-- their first and last column and the box (art px). nil without the pencil here: the game's explored pieces, as before.
-- Kept while the shown squares stand (ns.ToldGlowStamp): asked by the blend's lay and the painted names' half-second look
function ns.ToldHisMask(mapID, name)
    if not (mapID and name) or Revealed(mapID) or not (ns.PencilSeenSquares and ns.PencilSeenKey) then return nil end
    -- (the squares are worked out only when the pencil's key moved: the painted names look twice a second)
    local K = ns.toldHisMasks
    local stamp = ns.ToldGlowStamp(mapID)
    if not (K and K.mapID == mapID and K.stamp == stamp) then
        local ok, P = pcall(ns.PencilSeenSquares, mapID)
        K = { mapID = mapID, stamp = stamp, none = not (ok and P) }
        ns.toldHisMasks = K
    end
    if K.none then return nil end
    if K[name] == nil then
        local box
        for _, a in ipairs(ns.PaintedNameArt and ns.PaintedNameArt[mapID] or {}) do
            if a[1] == name then box = { a[3] * 1002, a[4] * 668, a[5] * 1002, a[6] * 668 } break end
        end
        local r = not box and ns.ToldStrokes and ns.ToldStrokes[mapID] and ns.ToldStrokes[mapID][name]
        if r then box = { r[1] * 1002, r[3] * 668 - 13, r[2] * 1002, r[3] * 668 } end
        if box then
            -- (ToldGlowMask reads the letters' line 8 px in from its box: the glow bake's pad, given back here)
            local m, c0, c1 = ns.ToldGlowMask(mapID, { box[1], box[2] - 8, box[3], box[4] + 8 })
            K[name] = { m, c0, c1, box }
        else
            K[name] = false
        end
    end
    local e = K[name]
    if not e then return nil end
    return e[1], e[2], e[3], e[4]
end
-- does our hand write this place of his on the map now (blank paper, or his letters hidden by the pencil)? The painted
-- names piece then lifts none there: a name twice is the one thing the user ruled out
function ns.ToldHandWritesHis(mapID, name)
    local h = ns.toldHandOfHis
    return h and h.mapID == mapID and h[name] and true or false
end
-- (a name's letters watched for the lay: when its shown columns change the names are laid again, ns.ToldGlowKey)
function ns.ToldGlowWatch(mapID, name)
    local _, _, _, box = ns.ToldHisMask(mapID, name)
    if not box then return end
    local r = { box[1], box[2] - 8, box[3], box[4] + 8 }
    local G = ns.toldGlowLaid
    if not (G and G.mapID == mapID) then
        G = { mapID = mapID }
        ns.toldGlowLaid = G
    end
    G[#G + 1] = r
    G.sig = (G.sig and (G.sig .. ",") or "") .. (ns.ToldGlowMask(mapID, r))
    G.pk = ns.ToldGlowStamp(mapID)
end
function ns.ToldNameGlow(host, W, H, mapID, name)
    local z = ns.NameGlow and ns.NameGlow[mapID]
    local r = z and name and z[name]
    if not r then return false end
    local mask, c0, c1 = ns.ToldGlowMask(mapID, r)
    -- (kept for the key: the names that would glow on this map and their shown columns as laid)
    local G = ns.toldGlowLaid
    if not (G and G.mapID == mapID) then
        G = { mapID = mapID }
        ns.toldGlowLaid = G
    end
    G[#G + 1] = r
    G.sig = (G.sig and (G.sig .. ",") or "") .. mask
    G.pk = ns.ToldGlowStamp(mapID)
    if not mask:find("1", 1, true) then return false end
    -- (each run of shown columns: one piece the glow's full height; where a hidden column lies beside it, a 12 art px
    -- strip inside the run fades the glow to nothing, "L"/"R" the side that goes dark: ns.ToldGlowFadeCol)
    local kx, ky = W / 1002, H / 668
    local cw = 1002 / 48
    local du, dv = (r[7] - r[5]) / (r[3] - r[1]), (r[8] - r[6]) / (r[4] - r[2])
    local parts = {}
    local function Add(x0, x1, f)
        if x1 - x0 > 0.01 then parts[#parts + 1] = { x0, r[2], x1, r[4], f } end
    end
    local c = c0
    while c <= c1 do
        if mask:byte(c - c0 + 1) == 49 then
            local s = c
            while c + 1 <= c1 and mask:byte(c + 1 - c0 + 1) == 49 do c = c + 1 end
            local L, R = s > c0, c < c1
            local x0, x1 = L and math.max(r[1], s * cw) or r[1], R and math.min(r[3], (c + 1) * cw) or r[3]
            local f = math.min(12, (x1 - x0) / 2)
            local m0, m1 = L and x0 + f or x0, R and x1 - f or x1
            if L then Add(x0, m0, "L") end
            Add(m0, m1)
            if R then Add(m1, x1, "R") end
        end
        c = c + 1
    end
    ns.toldNameGlows = ns.toldNameGlows or setmetatable({}, { __mode = "k" })
    for _, p in ipairs(parts) do
        local x0, y0, x1, y1 = p[1], p[2], p[3], p[4]
        local t = HandTex(host, mapID, "ADD")
        t.glowFade = p[5]
        local R = ns.toldRec      -- (a sheet's first use: the recorder, as in HandTex)
        if R then R.SheetIn(ns.MARKS_MEDIA .. "NameGlow\\" .. mapID) end
        t:SetTexture(ns.MARKS_MEDIA .. "NameGlow\\" .. mapID)
        if R then R.SheetOut() end
        t:SetDrawLayer("ARTWORK", 0)
        t:SetTexCoord(r[5] + (x0 - r[1]) * du, r[5] + (x1 - r[1]) * du, r[6] + (y0 - r[2]) * dv, r[6] + (y1 - r[2]) * dv)
        t:SetPoint("TOPLEFT", host, "TOPLEFT", x0 * kx, -y0 * ky)
        t:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", x1 * kx, -y1 * ky)
        t.said = name
        t.glowRel, t.glowMap, t.glowA = r.rel, mapID, 0.42      -- (the user's pick, 7 Dec)
        t.glowDim = ns.ToldNameGlowDim(mapID, r.rel)
        Col(t, HAND_GOLD[1], HAND_GOLD[2], HAND_GOLD[3], t.glowA * t.glowDim)
        ns.toldNameGlows[t] = true
    end
    return true
end
-- a glow's strip at a hidden column's side (t.glowFade "L" or "R"): its colour fading to nothing toward that side; Col
-- sends it here. Only the gradient this client is known to draw (left to right, CreateColor, as the cast bar's and the
-- log's rules); without it the strip is not lit at all, a plain cut 12 px sooner, never a flat box of light
function ns.ToldGlowFadeCol(t)
    local c, f = t.col, t.glowFade
    local lo, hi = CreateColor and CreateColor(c[1], c[2], c[3], 0), CreateColor and CreateColor(c[1], c[2], c[3], c[4])
    local a, b = lo, hi                                  -- (the first colour: the left)
    if f == "R" then a, b = hi, lo end
    if a and t.SetGradient and pcall(t.SetGradient, t, "HORIZONTAL", a, b) then return end
    t:SetVertexColor(c[1], c[2], c[3], 0)
end
-- what moves when the shown squares may have changed: the pencil's own key (walked and sighted), and the game's
-- explored pieces (MAP_EXPLORATION_UPDATED, below)
function ns.ToldGlowStamp(mapID)
    local k = ns.PencilSeenKey and ns.PencilSeenKey(mapID)
    return tostring(k or "") .. "|" .. (ns.toldGlowExplored or 0) .. "|" .. tostring(Revealed(mapID))
end
-- for the blend's keys: a count that moves only when a glowing name's shown squares changed since they were laid (then
-- the names are laid again). The squares are worked out again only when that stamp moved; a lay itself never moves it
function ns.ToldGlowKey()
    local G = ns.toldGlowLaid
    if G and G.mapID and #G > 0 then
        local pk = ns.ToldGlowStamp(G.mapID)
        if pk ~= G.pk then
            local parts = {}
            for i, r in ipairs(G) do parts[i] = (ns.ToldGlowMask(G.mapID, r)) end
            local sig = table.concat(parts, ",")
            if sig ~= G.sig then ns.toldGlowMoved = (ns.toldGlowMoved or 0) + 1 end
            G.pk, G.sig = pk, sig
        end
    end
    return tostring(ns.toldGlowMoved or 0)
end
-- (the game found an area: asked again now, and once more when its explored list is read again, Explore.lua's 3 s)
if CreateFrame then
    ns.toldGlowEvents = ns.toldGlowEvents or CreateFrame("Frame")
    pcall(ns.toldGlowEvents.RegisterEvent, ns.toldGlowEvents, "MAP_EXPLORATION_UPDATED")
    ns.toldGlowEvents:SetScript("OnEvent", function()
        ns.toldGlowExplored = (ns.toldGlowExplored or 0) + 1
        if C_Timer and C_Timer.After then C_Timer.After(3.5, function() ns.toldGlowExplored = (ns.toldGlowExplored or 0) + 1 end) end
    end)
end
-- (the user, 6 Dec, of Ameth'Aran in the evening: "Its the relief shadows that are messing with it". The glow is light
-- added over the shaded land, so where the relief laid a shadow the name stood in a lit box. Now it is dimmed as the
-- relief's plan of the hour darkens the land under it: rel, each of the relief's layers under the glow, baked by
-- tools/name_glow.py; Relief.lua's own light and plan (ns.ReliefLight, ns.ReliefPlan), as it lays a zone's painted
-- map. 1: no relief, or none under the name)
ns.ToldReliefLayers = { "LT", "D0", "D1", "D2", "D3", "D4", "D5", "D6", "D7", "C0", "C1", "C2", "C3", "C4", "C5", "C6", "C7" }
function ns.ToldNameGlowDim(mapID, rel)
    local Set = ns.ReliefSetting
    if not (rel and Set and ns.ReliefLight and ns.ReliefPlan) then return 1 end
    if not Set("on") or Set("shade") == false or (ns.ReliefPaintedOff and ns.ReliefPaintedOff[mapID]) then return 1 end
    local steady = not Set("hour") or (ns.Perf and ns.Perf("reliefHour")) or false
    local m = ns.db and ns.db.mapHour
    local bright = not (m and m.on) or (ns.Perf and ns.Perf("effects")) or false
    local e, n, k, _, lit = ns.ReliefLight(nil, steady, bright)
    local d = ns.ReliefDefaults or {}
    local shadeA = (d.PAINTED or 1.25) * (Set("shadeAlpha") or 100) / 100
    -- (1.25: Relief.lua's ZONE_CAST, a zone's thrown shadows; not on its ReliefDefaults)
    local plan = ns.ReliefPlan(e, n, k * shadeA, lit, Set("cast"), 1.25, d.ZONE_SLOPE or 0.85)
    local f = 1
    for i, name in ipairs(ns.ToldReliefLayers) do
        local p = plan[name]
        if p and p[1] == "dark" then f = f * (1 - math.min(1, p[2]) * (rel[i] or 0)) end
    end
    return f
end
-- (the hour moved on: the relief's light with it, in its own steps of five minutes; asked by Retint, cheap otherwise)
function ns.ToldNameGlowRelight()
    local g = ns.toldNameGlows
    if not g then return end
    local step = math.floor((ns.MapHourNow and ns.MapHourNow() or 12) * 12)
    if step == ns.toldNameGlowStep then return end
    ns.toldNameGlowStep = step
    for t in pairs(g) do
        if t:IsShown() and t.glowRel then
            local dim = ns.ToldNameGlowDim(t.glowMap, t.glowRel)
            if math.abs(dim - (t.glowDim or 1)) > 0.01 then
                t.glowDim = dim
                Col(t, HAND_GOLD[1], HAND_GOLD[2], HAND_GOLD[3], t.glowA * dim)
            end
        end
    end
end
-- a picture laid turned: its middle at X, Y (host units, y down), w by h, a radians; its corners moved
local function Turned(t, host, X, Y, w, h, a)
    local ca, sa = math.cos(a), math.sin(a)
    local function P(dx, dy) return X + dx * ca - dy * sa, Y + dx * sa + dy * ca end
    local ulx, uly = P(-w / 2, -h / 2)
    local llx, lly = P(-w / 2, h / 2)
    local urx, ury = P(w / 2, -h / 2)
    local lrx, lry = P(w / 2, h / 2)
    local x0, x1 = math.min(ulx, llx, urx, lrx), math.max(ulx, llx, urx, lrx)
    local y0, y1 = math.min(uly, lly, ury, lry), math.max(uly, lly, ury, lry)
    t:SetPoint("TOPLEFT", host, "TOPLEFT", x0, -y0)
    t:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", x1, -y1)
    t:SetVertexOffset(UPPER_LEFT_VERTEX or 1, ulx - x0, y0 - uly)
    t:SetVertexOffset(LOWER_LEFT_VERTEX or 2, llx - x0, y1 - lly)
    t:SetVertexOffset(UPPER_RIGHT_VERTEX or 3, urx - x1, y0 - ury)
    t:SetVertexOffset(LOWER_RIGHT_VERTEX or 4, lrx - x1, y1 - lry)
    t.turned = true
end
ns.toldOurNamesBare = true
-- (lead: the quest is picked, its name circled; hovered: only pointed at, underlined. Never a ring on a hover: the user,
-- 29 Nov, "hovering spawning the ring gets too busy, so the ring has to go")
-- (underOnly: the name stands already; only its underline is laid, for the blend's kept frames)
function ns.ToldHandLay(host, mapID, name, x, y, anchor, W, H, light, lead, hovered, underOnly)
    light = light or 1
    if not (On("hand") and mapID and name and x and y) then return false end
    -- (our hand, ns.HandNames. "His letters set anew", ns.SetNames, was never drawn after 27 Nov and went, 7 Dec)
    name = Trim(name)
    local r = ns.HandNames and ns.HandNames[mapID] and ns.HandNames[mapID][name]
    -- (a place the painter lettered, written by us where his name is not in the art yet: the blend, 30 Nov)
    local ofHis = false
    if not r and ns.HandNamesHis and ns.HandNamesHis[mapID] and ns.HandNamesHis[mapID][name] then
        r, ofHis = ns.HandNamesHis[mapID][name], true
    end
    if not r then return false end
    -- (part of the painting: sized in the map's own pixels, magnified with it, laid again only when something changes.
    -- The user, 28 Nov: "We want them to be a part of the map, looking closer at them shouldnt change them". On 27
    -- Nov it was kept at a mark's size; close in, the close-up detail now takes the names away, as it does the art)
    -- (the lettering settled on the test, Lab/NameLab.lua, 28 Nov: a place people made in our hand upright and spaced,
    -- size 9; a place of the land slanted and spaced, size 8; both full ink, no added weight, the painter's warm glow
    -- at 25. tools/hand_names.py bakes both, kind in r[11], at a cap of 10)
    local land = r[11] == 2
    local g = land and HAND_LAND or HAND_PEOPLE
    local nInk, nRim, nSize = Tune("names")
    local w, h = r[1] / 1002 * W * LetterScale() * g * nSize, r[2] / 668 * H * LetterScale() * g * nSize
    -- (a lake's or a river's name along its water, on its middle, as a cartographer letters water: measured from the
    -- painted water, tools/hand_names_lay.py. The user, 28 Nov: "Its also not written the length of it as you said
    -- nature features often are", then "Yes, build it")
    local turn = ns.HandNamesLay and ns.HandNamesLay[mapID] and ns.HandNamesLay[mapID][name]
    local TX, TY, TA
    if turn and turn[1] and math.abs(turn[1]) > 4 then
        TX, TY, TA = turn[2] / 1002 * W, turn[3] / 668 * H, math.rad(turn[1])
    end
    -- (kept on the map: a name by its edge leans inward)
    x = math.max(w / 2 + 2, math.min(W - w / 2 - 2, x))
    local gap = 3 / 668 * H
    if anchor == "TOP" then y = y + gap elseif anchor == "BOTTOM" then y = y - gap end
    local function Lay(v0, v1, blend, layer, part, u0, u1)
        local t = HandTex(host, mapID, blend, ofHis)
        t.part = part
        t:SetDrawLayer("ARTWORK", layer)
        t:SetTexCoord(u0 or r[3], u1 or r[5], v0, v1)
        if TA and t.SetVertexOffset then
            Turned(t, host, TX, TY, w, h, TA)
        else
            t:SetSize(w, h)
            t:SetPoint(anchor, host, "TOPLEFT", x, -y)
        end
        return t
    end
    -- (THE NAMES SPLIT, 7 Dec, tools/names_split.py "glow at half" (2 rim2 multi): each part in its own box, p = { u0,
    -- v0, u1, v1, x0, y0, x1, y1 }, its box as parts of the name's whole box w x h; laid where that part of the whole box
    -- would be, turned with it. HandNames and HandNamesHis 48.3 -> 20.2 MB, the look the same)
    local function LayPart(p, blend, layer, part)
        local t = HandTex(host, mapID, blend, ofHis)
        -- (a zone's second or third sheet: p[9], "b" or "c")
        if p[9] then
            local R = ns.toldRec      -- (a sheet's first use: the recorder, as in HandTex)
            if R then R.SheetIn(ns.MARKS_MEDIA .. (ofHis and "HandNamesHis\\" or "HandNames\\") .. mapID .. p[9]) end
            t:SetTexture(ns.MARKS_MEDIA .. (ofHis and "HandNamesHis\\" or "HandNames\\") .. mapID .. p[9])
            if R then R.SheetOut() end
        end
        t.part = part
        t:SetDrawLayer("ARTWORK", layer)
        t:SetTexCoord(p[1], p[3], p[2], p[4])
        local pw, ph = (p[7] - p[5]) * w, (p[8] - p[6]) * h
        -- (the part's middle, from the whole box's middle, in host units)
        local dx, dy = ((p[5] + p[7]) / 2 - 0.5) * w, ((p[6] + p[8]) / 2 - 0.5) * h
        if TA and t.SetVertexOffset then
            local ca, sa = math.cos(TA), math.sin(TA)
            Turned(t, host, TX + dx * ca - dy * sa, TY + dx * sa + dy * ca, pw, ph, TA)
        else
            local cy = anchor == "TOP" and y + h / 2 or anchor == "BOTTOM" and y - h / 2 or y
            t:SetSize(pw, ph)
            t:SetPoint("CENTER", host, "TOPLEFT", x + dx, -(cy + dy))
        end
        return t
    end
    -- (the painter's warm glow: light added in gold, wide and soft, a thin cream next to the letters. "a soft of
    -- yellow/golden glow, whiter towards the edge of each letter, getting softer outwards", the user, 28 Nov)
    if not underOnly then
    if nRim > 0 and (r[9] or r.G) then
        local glow = r.G and LayPart(r.G, "ADD", 0, "handglow") or Lay(r[9], r[10], "ADD", 0, "handglow", r[12], r[13])   -- (the glow kept at half size: its own u)
        Col(glow, HAND_GOLD[1], HAND_GOLD[2], HAND_GOLD[3], math.min(1, HAND_GLOW * 1.2 * light * nRim))
        local rim = r.R and LayPart(r.R, "BLEND", 1, "handrim") or Lay(r[7], r[8], "BLEND", 1, "handrim")
        Col(rim, HAND_CREAM[1], HAND_CREAM[2], HAND_CREAM[3], math.min(1, HAND_GLOW * 0.7 * light * nRim))
    end
    local t = r.L and LayPart(r.L, "BLEND", 2, "hand") or Lay(r[4], r[6], "BLEND", 2, "hand")

    t.said = name
    if TA then ns.ToldLaidAt(mapID, name, TX, TY, w, h, TA, W, H)
    else ns.ToldLaidAt(mapID, name, x, anchor == "TOP" and y + h / 2 or anchor == "BOTTOM" and y - h / 2 or y, w, h, 0, W, H) end
    -- (in the pen's ink, the painter's dark, as the X, the ticks and directions)
    local ink = Ink(mapID)
    Col(t, ink[1], ink[2], ink[3], math.min(1, light * nInk))
    end
    -- (underlined as the painter's names are: a name with an underline is a quest's place, the same rule for both
    -- hands. The user, 28 Nov: our hand's names "need to function the same as the painters to maintain readability
    -- of the marks function ... to keep things consistent with the painted, I think they should")
    if ns.toldOurNamesBare and not hovered and not lead then
        -- (our own names at rest stand bare: the name is the mark, written only because a quest told of it. The user, 29
        -- Nov, of Cliffspring Falls: "Do they really need an underline when 'resting'? Its because other placenames have
        -- them, i know. But damn these underlines get kinda busy". The painter's names keep theirs)
    elseif TA and ns.ToldHandUnderlineAt then
        -- (turned: the underline along the name's foot, in the hand)
        QM.layMap = mapID
        local k = W / 1002 * LetterScale() * g * nSize
        local pad = HAND_PAD * k
        local ca, sa = math.cos(TA), math.sin(TA)
        local down = h / 2 - pad + 2.0 * k
        local half = w / 2 - pad
        local fx, fy = TX - sa * down, TY + ca * down
        pcall(ns.ToldHandUnderlineAt, host, W, H, (fx - ca * half) / W * 1002, (fy - sa * half) / H * 668,
            (fx + ca * half) / W * 1002, (fy + sa * half) / H * 668, light, #name * 977 + name:byte(1))
    elseif ns.ToldHandUnderline then
        -- (the same hand's underline as under the painter's names. The user, 28 Nov: "Oh, painted name underline is not
        -- the same as our hand..")
        QM.layMap = mapID
        local k = W / 1002 * LetterScale() * g * nSize           -- (host units an art pixel of the bake)
        local pad = HAND_PAD * k
        local bottom = anchor == "TOP" and (y + h) or anchor == "BOTTOM" and y or (y + h / 2)
        local x0 = (x - w / 2 + pad - 1.5 * k) / W
        local x1 = (x + w / 2 - pad + 2.0 * k) / W
        local uy = (bottom - pad + 2.0 * k) / H
        local pick = (#name * 7 + name:byte(1)) % 4 + 1
        local uInk = Tune("underline")
        pcall(ns.ToldHandUnderline, host, W, H, x0, x1, uy + 1.5 / 668, LAYER.paint * light * uInk,
            pick * 977 + math.floor(x0 * 100003))
    end
    return true
end
-- (As told has laid its marks: the hands not used this time rest)
function ns.ToldHandDone()
    for i = handUsed + 1, #handPool do handPool[i]:Hide() end
end

-- (QM.DrawWays: shared by the parts)                -- (the giver's way, below)
-- the pen's memory and the spread first look (THE HITCH, round two: below, by Pool)
local PENMEMO = { map = {}, n = 0, ids = setmetatable({}, { __mode = "k" }), idN = 0, buf = {},
                  stats = { strokes = 0, arrows = 0, steps = 0, finds = 0 },      -- (work done, for tools/marks_cost_check.lua)
                  HAND = { seed = 1, w = 2, weight = 3, tooth = 4, flick = 5, taper = 6, floor = 7, head = 8, barb = 9 } }
-- (QM.PenBegin: shared by the parts)                -- (the pen's pools: below with the pen)
-- (QM.PenEnd: shared by the parts)
-- As told's marks on its host: what the layers do not lay themselves, the givers' ways (DrawWays). It laid the old
-- ladder's strokes under the painter's names too, drawn in and rubbed out: gone with the old look, 7 Dec
function ns.ToldStrokeDraw(host, list, W, H, mapID)
    QM.layMap = mapID
    if ns.toldLaid then ns.toldLaid[mapID] = {} end      -- (our own names laid this time: ns.ToldClear)
    if ns.toldHits then ns.toldHits[mapID] = {} end      -- (and what can be pointed at: ns.ToldHitAt)
    ns.toldCurQuests = nil
    SetTint(mapID)
    handUsed = 0
    ns.toldGlowLaid = nil                                -- (the names' glow, laid again below: ns.ToldGlowKey)
    QM.PenBegin("mark")
    local rest = {}
    for _, e in ipairs(list) do
        if e.kind ~= "stroke" then rest[#rest + 1] = e end
    end
    QM.PenEnd("mark")
    ns.toldCurQuests = nil       -- (the ways' letters belong to no mark)
    ns.toldWaysArgs = { host, W, H, mapID, rest }      -- (for the blend's light look: the directions alone, laid again)
    -- (the first look of a map: its directions not yet worked out wait for the next frames, PENMEMO.Later)
    PENMEMO.inWhole = true
    PENMEMO.Clock()
    PENMEMO.firstWhole = not PENMEMO.Seen(host, mapID)
    if PENMEMO.firstWhole then PENMEMO.first = true end
    local ok, legs = pcall(QM.DrawWays, host, W, H, mapID, rest)
    PENMEMO.inWhole = nil
    return rest, (ok and legs or 0)
end

-- handed to the other parts (split.py)
QM.MarksOn = MarksOn
QM.RULE = RULE
QM.POOL_TUNE = POOL_TUNE
QM.Tune = Tune
QM.On = On
QM.RIM_PAPER = RIM_PAPER
QM.LAYER = LAYER
QM.Trim = Trim
QM.Place = Place
QM.Boxes = Boxes
QM.Heard = Heard
QM.Revealed = Revealed
QM.wanted = wanted
QM.wantedWas = wantedWas
QM.Stands = Stands
QM.Words = Words
QM.PlaceDone = PlaceDone
QM.DonePin = DonePin
QM.Ink = Ink
QM.HourTint = HourTint
QM.tint = tint
QM.Col = Col
QM.LetterScale = LetterScale
QM.HAND_PEOPLE = HAND_PEOPLE
QM.HAND_LAND = HAND_LAND
QM.BEAST_GLOW = BEAST_GLOW
QM.BEAST_INK = BEAST_INK
QM.HAND_PAD = HAND_PAD
QM.HAND_GOLD = HAND_GOLD
QM.HAND_CREAM = HAND_CREAM
QM.PENMEMO = PENMEMO

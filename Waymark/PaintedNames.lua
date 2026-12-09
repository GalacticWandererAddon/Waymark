local _, ns = ...

-- The painted names before the land (out of the Lab 7 Dec, with the quest marks: on with them, Settings > Quests >
-- Quest marks, no switch of its own). Waymark main's brief, 25 Nov, at the
-- user's go: "the painter's own painted names, placed back on the map where the land isn't explored yet. A place
-- you've been told of shows its own painted name, pencilled onto the blank paper, so the name arrives before
-- the land." The user, on the second idea hunt card, 25 Nov: "I am not against text on the map, I'm against the
-- text looking bad": never loud, never a name twice, big enough and clear, never "just a font on the map".
--
-- What it draws: on a zone map, for each place As told has told you of (any quest in your log, the place a
-- giver named), the painter's own lettering of that place, cut out of the zone's art, where the painter put it,
-- at the map's own scale, but only while that part of the map is still blank. Explore it and the art draws in
-- with the very same name painted in it; this one goes. The look: the painter's own ink, darker than his on the
-- paler land, with his pale rim round the letters (mockups/painted-names/edge.jpg). The first build (25 Nov) had
-- the letters in graphite and no rim; the user, in game, 26 Nov: "you can tell that it's cropped out and placed
-- back again". Why: the painter's letters carry a soft light round them, 2 to 3 px (measured on 43 names), and the
-- clean cut had dropped it with the faint edge of each letter. Now the letters are lifted soft to their last pixel
-- and the rim is drawn as added light (our own, so never the land's green on the paper). Graphite stays a switch.
--
-- The art: tools/painted_names_art.py cuts every name the painter put inside an area's piece of the map (a
-- zone's or a sea's name lies in the base art, always shown: never drawn twice) and packs a zone's names into one
-- small BLP, white letters with their strength in the alpha and each name's rim beside them (full size, 27 Nov)
-- (Media/Marks/PaintedNames/<uiMap>.blp, 45 maps, 187 names, about 2 MB). Data/PaintedNameArt.lua says where
-- each lies on the map and in its BLP.
--
-- Cost: three textures a name drawn, letters, rim and glow (a zone has at most nine names). Laid again only when the map, its size, the told
-- places, what you have explored or a setting changes (a key, looked at twice a second); with the fade on, only
-- the alpha of the few names drawn is set again, and only when it changes.
--
-- A name twice is the one thing the user ruled out: the quest marks' hand asks ns.PaintedNameTakes(mapID, name)
-- before it writes a place's name, and leaves its letters out where the answer is yes. (As told's own lettered
-- names went with its old map marks, 7 Dec.)
--
-- Settled (28 Nov, the user): the painter's own ink, no fade by distance, no grow. The look's code for the pencil,
-- the fade and the grow stays behind those settled values. The dev's /paintednames (all, count) is Lab/MarksDev.lua's.
--
-- Explored or not is the game's own word for the piece of the map whose art holds the name (the bake writes its
-- key), as Explore.lua asks it; the hover boxes only where that is not to be had.

-- (settled 28 Nov, the user: the pencil look "not doing it"; the grow is redundant, the names are baked to match
-- the map's art and are part of the painting, as every quest mark now is; the fade by distance scrapped too: "On/off,
-- all or not". On: with the quest marks. all: the dev's, every name, Lab/MarksDev.lua's /paintednames all)
local CFG = { on = false, all = false, look = "ink", fade = false, grow = false }
local function Cfg()
    CFG.on = (ns.ToldMapOn and ns.ToldMapOn("on")) and true or false
    return CFG
end
ns.PaintedNamesCfg = Cfg

local DIR = ns.MARKS_MEDIA .. "PaintedNames\\"
local LEAD = { 0.24, 0.23, 0.25 }       -- the pencil: As told's graphite, a step darker for the paper's ochre
local PENCIL_ALPHA = 0.9
local INK_DARK = 0.8                    -- his own ink a step darker for the blank paper, darker than his land (27 Nov:
                                        -- 0.7 on the stretched cut read bolder than his on the plain art; 1 on his true
                                        -- edges read faint on the ochre; the bake takes his solid letters' ink)
-- (the rim's strength rides in its colour; SetAlpha is only the fade. On a texture SetAlpha and the colour's 4th
-- value are one: set the strength in one, never both, or one wipes the other. That, not ADD, made As told's rim
-- white, 26 Nov: ADD does dim with alpha.)
-- The painter's warm glow, as our hand has it (Quest marks' recipe, settled with the user 28 Nov: "it looks like World
-- of warcraft"; ours read weak beside it, a narrow rim of plain grey light): a wide soft glow, light added in gold,
-- and a thin cream rim next to the letters, BLEND. The user: "a soft of yellow/golden glow, whiter towards the edge
-- of each letter, getting softer outwards". The bake's rim is half on plain ground, all of it beside the land's
-- strokes, so a letter by a ridge still reads.
local GLOW_GOLD, GLOW_ADD = { 0.95, 0.80, 0.42 }, 0.20   -- (28 Nov: 0.30 with our hand's wide blur read as a pale
                                        -- patch, "Glow and maybe weight is too strong"; the bake's glow now follows his
                                        -- measured curve, brightest 2 px out, gone by 7, and 0.20 lands on his +55 to +60)
local RIM_CREAM, RIM_BLEND = { 1.0, 0.97, 0.82 }, 0.18
local GLOW_PAD = 4                      -- art px the glow's box reaches past the rim's (the bake's GLOW_PAD)
local SMALLEST = 7                      -- a letter's height on screen, UI units, below which "grow" lifts it
local MOST = 1.5
local FADE_NEAR, FADE_FAR, FADE_LEAST = 0.12, 0.32, 0.3   -- of the map's width; the faintest a far name gets

local host
local pool, used = {}, 0
local shownKey
local shownMap      -- (the map the names were drawn for: another map hides them that frame)
local drawn = {}             -- the names drawn now: { tex, rim, x, y, w, h, lh } for the fade and the grow
local fadeKey
local why = {}               -- for /paintednames count
local asked = {}             -- [mapID] = true once As told has asked ns.PaintedNameTakes on that map

local function Trim(n) return (n:gsub("^%s+", ""):gsub("%s+$", "")) end

-- What As told has told you of, by map: [mapID] = { [name] = true }. Read again only when As told changes.
local toldStamp, toldSeen, told = 0, -1, {}
local toldVersion          -- (the quests' version, ns.QuestVersion, when it was last read)
local function Told()
    if toldSeen == toldStamp then return told end
    toldSeen = toldStamp
    toldVersion = ns.QuestVersion and ns.QuestVersion() or nil
    told = {}
    if not (ns.ToldNow and ns.AsToldMarks) then return told end
    local ok, list = pcall(ns.ToldNow)
    if not (ok and type(list) == "table") then return told end
    for _, it in ipairs(list) do
        local okm, what = pcall(ns.AsToldMarks, it.tellings, it.q.text, it.q.obj, it.id)
        what = okm and what or {}
        for i, t in ipairs(it.tellings or {}) do
            local p = t.place
            -- (a place a giver sends you to: the words make a mark of it. Not a whole zone, and not the town a
            -- quest is handed back in: As told's own rule, the one Lab/Remarks.lua reads too. Some of the game's
            -- area names end in a space: "Bloodvenom Post ")
            if t.kind == "place" and p and what[i] and not p.zone and p.map and p.name then
                told[p.map] = told[p.map] or {}
                told[p.map][Trim(p.name)] = true
            end
        end
    end
    return told
end
local function Stale() toldStamp = toldStamp + 1 end
-- (the map's showing and the 20-second look read again only when the quests moved since the last read: with the log
-- unchanged they re-read every told quest's words for nothing, 20 quests 20 reads an open. As told's own changes come
-- through ToldEvent below at once. The release review, 8 Dec)
local function StaleIfMoved()
    local v = ns.QuestVersion and ns.QuestVersion() or nil
    if v == nil or v ~= toldVersion then Stale() end
end

-- The names told of on this map: As told's words above, and two more of its own (the quest marks, QuestMarks.lua): the places
-- it marks by their ground (a quest whose camp lies in a painted area: the stroke goes under his name) and the names
-- this character has only heard of (they stay on blank paper after the quest). Asked as the map is drawn.
local function ToldOn(mapID)
    local base = Told()[mapID]
    local okS, strokes = pcall(function() return ns.ToldStrokeNames and ns.ToldStrokeNames(mapID) end)
    local okH, heardOf = pcall(function() return ns.ToldHeard and ns.ToldHeard(mapID) end)
    strokes = okS and type(strokes) == "table" and strokes or nil
    heardOf = okH and type(heardOf) == "table" and heardOf or nil
    if not (strokes and next(strokes)) and not (heardOf and next(heardOf)) then return base end
    local out = {}
    for n in pairs(base or {}) do out[n] = true end
    for n in pairs(strokes or {}) do out[Trim(n)] = true end
    for n in pairs(heardOf or {}) do out[Trim(n)] = true end
    return out
end
-- (As told says when what was said changes, and when the leading quest does: heard here, nothing of it changed.
-- A slow look again every 20 seconds for what it changes without saying; it redraws only if the names differ. That
-- look runs with the map shown alone, in the ticker below, and the map's showing looks again at once: the hitch, 7 Dec)
if ns.ToldEvent then hooksecurefunc(ns, "ToldEvent", Stale) end
if ns.ToldSetLead then hooksecurefunc(ns, "ToldSetLead", Stale) end
local heard = CreateFrame("Frame")
heard:RegisterEvent("PLAYER_ENTERING_WORLD")
heard:SetScript("OnEvent", Stale)

local function Has(mapID)
    if not (WaymarkDB and Cfg().on) then return false end
    if ns.MapEdition and ns.MapEdition() ~= "Forever" then return false end   -- (the art is Forever's)
    return mapID and ns.PaintedNameArt and ns.PaintedNameArt[mapID] and ns.IsUnexploredAt and true or false
end

-- What the game says is explored on a map, by its pieces (Explore.lua's key: w:h:x:y), kept 3 seconds. On
-- Forever only: elsewhere (Forever's maps on Era, dev) the game names other pieces, and the hover boxes decide.
local exploredAt, exploredMap, explored = 0, nil, nil
local function Explored(mapID)
    if not (ns.FOREVER and C_MapExplorationInfo and C_MapExplorationInfo.GetExploredMapTextures) then return nil end
    -- (the test bench's "every zone as if": Lab\LandPretend.lua, nil as it is)
    local pretend = ns.LandPretend and ns.LandPretend.Keys(mapID)
    if pretend then return pretend end
    local now = GetTime()
    if exploredMap == mapID and explored and now - exploredAt < 3 then return explored end
    local ok, list = pcall(C_MapExplorationInfo.GetExploredMapTextures, mapID)
    if not (ok and type(list) == "table") then return nil end
    explored, exploredMap, exploredAt = {}, mapID, now
    for _, t in ipairs(list) do
        explored[t.textureWidth .. ":" .. t.textureHeight .. ":" .. t.offsetX .. ":" .. t.offsetY] = true
    end
    return explored
end

-- Unexplored ground shown (Explore's fog: the unexplored pieces drawn faded, fogged or in full): the painter's
-- names are on the map already, so none of ours, and every piece counts as showing its art. The user, 27 Nov: "if
-- unexplored is set to shown, it should probably be off, and marks will fallback on the strike under."
local function Revealed(mapID)
    return ns.IsShown and ns.IsShown("explore") and not (ns.PencilOn and ns.PencilOn(mapID)) and true or false
end

-- Sharp map art on (Waymark_MapArt's 2x copies): his letters there are sharper, so ours come from the same art
local function Sharp()
    local d = ns.db and ns.db.detail
    return d and d.sharpArt and ns.MapArtAvailable and ns.MapArtAvailable() and true or false
end

-- For As told's told signs (and anyone with a piece key from Data/PaintedSigns.lua or PaintedNameArt.lua): is
-- that map piece explored? true or false; nil where it cannot tell (not Forever), then ask ns.IsUnexploredAt.
function ns.PaintedPieceExplored(mapID, key)
    if not (mapID and key) then return nil end
    if Revealed(mapID) then return true end
    local keys = Explored(mapID)
    if not keys then return nil end
    return keys[key] == true
end

-- blank paper under the name: the piece of the map whose art holds it is not explored yet. (Not the hover boxes:
-- they are tighter than the painter's lettering, and a third of the names fell outside them. The critic, 25 Nov.)
-- With the pencil on, its squares say (7 Dec; the user, of Moonbrook: "ticks with no blank painters names"): the game
-- called the land explored, the pencil had not drawn his letters, no name stood. Blank where any column of his letters
-- is not drawn (QuestMarks.lua's ns.ToldHisMask, the glow's own answer). A half-drawn name is laid WHOLE: his lifted
-- letters lie exactly on his own, so over his drawn half they only take the lifted look; cut to the hidden columns, the
-- join showed as a hairline through the letter at the cut (mockups/told-marks/name-glow/lifted-name-before-after.jpg)
local function Blank(mapID, r)
    if Revealed(mapID) then return false end
    local m = ns.ToldHisMask and ns.ToldHisMask(mapID, r[1])
    if m then return m:find("0", 1, true) and true or false end
    local keys = r[15] and Explored(mapID)
    if keys then return not keys[r[15]] end
    local ok, a = pcall(ns.IsUnexploredAt, mapID, (r[3] + r[5]) / 2, (r[4] + r[6]) / 2)
    return ok and a == true
end

-- As told asks, where it would write a place's name: is the painted name drawn there instead? Yes only where this
-- piece draws it: told of (or every name on), and on blank paper.
function ns.PaintedNameTakes(mapID, name)
    if not (mapID and name and Has(mapID)) then return false end
    asked[mapID] = true
    name = Trim(name)
    local c = Cfg()
    local want = c.all and true or ToldOn(mapID)
    if not (want == true or (want and want[name])) then return false end
    local zone = ns.PaintedNameArt[mapID]
    for i = 1, #zone do
        if zone[i][1] == name then return Blank(mapID, zone[i]) end
    end
    return false
end

local function Clear()
    for i = 1, used do pool[i]:Hide() end
    used = 0
    wipe(drawn)
    fadeKey = nil
end

-- a texture from the pool: the rim under (added light), the letters over it
local function Take(kind)
    used = used + 1
    local t = pool[used]
    if not t then
        t = host:CreateTexture(nil, "ARTWORK")
        if t.SetSnapToPixelGrid then
            t:SetSnapToPixelGrid(false)
            t:SetTexelSnappingBias(0)
        end
        pool[used] = t
    end
    t:SetDrawLayer("ARTWORK", kind == "glow" and 0 or kind == "rim" and 1 or 2)
    t:SetBlendMode(kind == "glow" and "ADD" or "BLEND")
    return t
end

-- where you stand on this map, if you are on it
local function Me(mapID)
    if not (C_Map and C_Map.GetPlayerMapPosition) then return nil end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then return nil end
    local x, y = pos:GetXY()
    if not x or (x == 0 and y == 0) then return nil end
    return x, y
end

local function FadeOf(px, py, x, y)
    if not px then return FADE_LEAST end
    local d = math.sqrt(((x - px) * 1.5) ^ 2 + (y - py) ^ 2) / 1.5     -- (a map is half again as wide as it is high)
    local a = 1 - (d - FADE_NEAR) / (FADE_FAR - FADE_NEAR)
    return math.max(FADE_LEAST, math.min(1, a))
end

-- (the ink, the glow (rim and glow together) as a share of the settled look, and the weight, the letters laid again a
-- pixel over: tuned on the Lab's Quest marks tab until the move, 7 Dec; the user had left them at the look's own, so
-- they are that now: full ink, full glow, no weight)
local function Tuned()
    return 1, 1, 0
end
local WEIGHT = { { 1, 0 }, { 0, 1 }, { 1, 1 } }
local function Alpha(c)
    return (c.look == "ink" and 1 or PENCIL_ALPHA) * (Tuned())
end

local function Fade(mapID)
    local c = Cfg()
    if not c.fade or #drawn == 0 then return end
    local px, py = Me(mapID)
    -- (set again only when it changes enough to see: tenths)
    local parts = {}
    for i, d in ipairs(drawn) do parts[i] = math.floor(FadeOf(px, py, d.x, d.y) * 10 + 0.5) end
    local key = table.concat(parts, ",")
    if key == fadeKey then return end
    fadeKey = key
    for i, d in ipairs(drawn) do
        local _, glowK = Tuned()
        d.tex:SetAlpha(Alpha(c) * parts[i] / 10)
        for _, b in ipairs(d.bold or {}) do b:SetAlpha(Alpha(c) * parts[i] / 10) end
        if d.rim then d.rim:SetAlpha(math.min(1, RIM_BLEND * glowK) * parts[i] / 10) end
        if d.glow then d.glow:SetAlpha(math.min(1, GLOW_ADD * glowK) * parts[i] / 10) end
    end
end

-- the grow: on a small map, a letter under SMALLEST on screen is lifted, round the name's middle (at most MOST)
local function Grow(c, lh, scale)
    if not (c.grow and lh and lh > 0) then return 1 end
    local onScreen = lh * scale
    return onScreen < SMALLEST and math.min(MOST, SMALLEST / onScreen) or 1
end

local function Draw(map, mapID, scale)
    Clear()
    wipe(why)
    local c = Cfg()
    local zone = ns.PaintedNameArt[mapID]
    local canvas = map:GetCanvas()
    local W, H = canvas:GetWidth(), canvas:GetHeight()
    local file = DIR .. mapID
    local want = c.all and true or ToldOn(mapID)
    local px, py
    if c.fade then px, py = Me(mapID) end
    for i = 1, #zone do
        local r = zone[i]
        local name = r[1]
        if not (c.all or (want and want[name])) then
            -- (not told of: nothing)
        elseif not Blank(mapID, r) then
            why[#why + 1] = name .. ": explored, the art has it"
        elseif ns.ToldHandWritesHis and ns.ToldHandWritesHis(mapID, name) then
            why[#why + 1] = name .. ": the quest marks write it in our hand"
        else
            local t = Take()
            local sharp = Sharp() and r[20]
            -- (a sheet's first use, timed apart by the first look's recorder, Lab/MarksDev.lua: nil without the dev copy)
            local R = ns.toldRec
            if sharp then
                if R then R.SheetIn(file .. "_x2") end
                t:SetTexture(file .. "_x2")
                if R then R.SheetOut() end
                t:SetTexCoord(r[20], r[22], r[21], r[23])
            else
                if R then R.SheetIn(file) end
                t:SetTexture(file)
                if R then R.SheetOut() end
                t:SetTexCoord(r[7], r[9], r[8], r[10])
            end
            local glow = r[27] and Take("glow")
            local rim = r[16] and Take("rim")
            local w, h = (r[5] - r[3]) * W, (r[6] - r[4]) * H
            -- (grow: on a small map, a letter under SMALLEST on screen is lifted, round the name's middle)
            local g = Grow(c, r[14] and r[14] * H, scale)
            local cx, cy = (r[3] + r[5]) / 2 * W, (r[4] + r[6]) / 2 * H
            t:ClearAllPoints()
            t:SetSize(w * g, h * g)
            t:SetPoint("CENTER", host, "TOPLEFT", cx, -cy)
            if c.look == "ink" then
                local k = INK_DARK
                if sharp and r[24] then
                    t:SetVertexColor(r[24] * k, r[25] * k, r[26] * k)   -- (the sharp art's own ink, near black)
                else
                    t:SetVertexColor(r[11] * k, r[12] * k, r[13] * k)
                end
            else
                t:SetVertexColor(LEAD[1], LEAD[2], LEAD[3])
            end
            local x, y = (r[3] + r[5]) / 2, (r[4] + r[6]) / 2
            local f = c.fade and FadeOf(px, py, x, y) or 1
            local _, glowK, weight = Tuned()
            t:SetAlpha(Alpha(c) * f)
            t:Show()
            -- (weight: the letters laid again, a little over, in the same ink)
            local bold = {}
            for k = 1, math.min(3, weight) do
                local b = Take()
                b:SetTexture(t:GetTexture())
                b:SetTexCoord(t:GetTexCoord())
                b:ClearAllPoints()
                b:SetSize(w * g, h * g)
                b:SetPoint("CENTER", host, "TOPLEFT", cx + WEIGHT[k][1] * 0.6 / 1002 * W, -cy - WEIGHT[k][2] * 0.6 / 668 * H)
                b:SetVertexColor(t:GetVertexColor())
                b:SetAlpha(Alpha(c) * f)
                b:Show()
                bold[#bold + 1] = b
            end
            if rim then
                rim:SetTexture(file)
                rim:SetTexCoord(r[16], r[18], r[17], r[19])
                rim:ClearAllPoints()
                rim:SetSize(w * g, h * g)
                rim:SetPoint("CENTER", host, "TOPLEFT", cx, -cy)
                rim:SetVertexColor(RIM_CREAM[1], RIM_CREAM[2], RIM_CREAM[3])
                rim:SetAlpha(math.min(1, RIM_BLEND * glowK) * f)
                rim:Show()
            end
            local gw, gh = w + 2 * GLOW_PAD / 1002 * W, h + 2 * GLOW_PAD / 668 * H
            if glow then
                glow:SetTexture(file)
                glow:SetTexCoord(r[27], r[29], r[28], r[30])
                glow:ClearAllPoints()
                glow:SetSize(gw * g, gh * g)
                glow:SetPoint("CENTER", host, "TOPLEFT", cx, -cy)
                glow:SetVertexColor(GLOW_GOLD[1], GLOW_GOLD[2], GLOW_GOLD[3])
                glow:SetAlpha(math.min(1, GLOW_ADD * glowK) * f)
                glow:Show()
            end
            drawn[#drawn + 1] = { tex = t, rim = rim, glow = glow, bold = bold, x = x, y = y, w = w, h = h, gw = gw, gh = gh,
                                  lh = r[14] and r[14] * H, g = g }
        end
    end
    if c.fade then Fade(mapID) end
    host:SetShown(used > 0)
    -- (the hour's tint at once: MapHour paints every second, and till then a redraw showed the day's colour: the
    -- flash the user saw on zoom, 27 Nov)
    if used > 0 and ns.UpdateMapHour then ns.UpdateMapHour() end
end

-- the map's scale on screen: canvas units to UI units (it changes with the zoom)
local function Scale(canvas)
    local ui = UIParent and UIParent:GetEffectiveScale() or 1
    return canvas:GetEffectiveScale() / (ui > 0 and ui or 1)
end

local function Tick()
    local map = BattlefieldMapFrame
    if not (map and map.GetCanvas and map.GetMapID) then return end
    local mapID = map:IsVisible() and map:GetMapID() or nil
    if not Has(mapID) then
        if host and shownKey then
            Clear()
            host:Hide()
            shownKey = nil
        end
        return
    end
    local canvas = map:GetCanvas()
    if not host then
        host = CreateFrame("Frame", nil, canvas)
        host:SetAllPoints(canvas)
        host.bfiOwn = true
    end
    local c = Cfg()
    local scale = Scale(canvas)
    -- what decides the drawing: the map, its size, the zoom (only for grow, in steps), the told places, what is
    -- explored (the names' blank paper, asked of Explore.lua's few-second cache), whether As told letters a place
    local zone = ns.PaintedNameArt[mapID]
    local want = c.all and true or ToldOn(mapID)
    -- (what was told goes in as the names it gives on this map, not a counter: a look again that finds the same
    -- names draws nothing. A redraw at night shows the day's tint for a moment, till MapHour paints it.)
    local tInk, tGlow, tWeight = Tuned()
    local parts = { mapID, math.floor(canvas:GetWidth()), tInk, tGlow, tWeight, tostring(Sharp()), tostring(Revealed(mapID)),
                    tostring(c.all), tostring(c.look), tostring(c.fade), tostring(c.grow), tostring(asked[mapID]) }
    if want then
        for i = 1, #zone do
            local r = zone[i]
            -- (the pencil's columns of his letters when it is on, so a half-drawn name is laid again as they change;
            -- and whether the quest marks write it in our hand)
            if c.all or want[r[1]] then
                parts[#parts + 1] = r[1] .. (Blank(mapID, r) and "1" or "0") .. ((ns.ToldHisMask and ns.ToldHisMask(mapID, r[1])) or "")
                    .. (ns.ToldHandWritesHis and ns.ToldHandWritesHis(mapID, r[1]) and "h" or "")
            end
        end
    end
    local key = table.concat(parts, "|")

    local level = ns.ArtLevel and ns.ArtLevel(map, "wash") or canvas:GetFrameLevel() + 3
    -- (over the explored art, under the pins: GroundPencil.lua's rule, found in game 24 Nov)
    if ns.CanvasLevels then
        local explore, _, bottom = ns.CanvasLevels(map)
        if explore and level <= explore then level = explore + 1 end
        if bottom and level >= bottom and bottom - 1 > (explore or 0) then level = bottom - 1 end
    end
    if host:GetFrameLevel() ~= level then host:SetFrameLevel(level) end
    if key ~= shownKey then
        shownKey = key
        if not want then
            Clear()
            host:Hide()
            return
        end
        Draw(map, mapID, scale)
        shownMap = mapID
    elseif c.fade then
        Fade(mapID)
    end
end

-- the grow follows the zoom at once, by size alone: a redraw on each zoom step jumped the letters a moment after
local lastScale
local function Regrow()
    if not (host and #drawn > 0 and host:IsVisible()) then return end
    local c = Cfg()
    if not c.grow then return end
    local scale = Scale(host:GetParent())
    if scale == lastScale then return end
    lastScale = scale
    for _, d in ipairs(drawn) do
        local g = Grow(c, d.lh, scale)
        if g ~= d.g then
            d.g = g
            d.tex:SetSize(d.w * g, d.h * g)
            for _, b in ipairs(d.bold or {}) do b:SetSize(d.w * g, d.h * g) end
            if d.rim then d.rim:SetSize(d.w * g, d.h * g) end
            if d.glow then d.glow:SetSize(d.gw * g, d.gh * g) end
        end
    end
end

local ticker = CreateFrame("Frame")
local since = 0
-- the names fade with the map's art as the close-up detail takes over (the user, 28 Nov: "Painter's hand name should
-- also fade with the mapart"), as every quest mark and our hand do: host alpha only, the textures' own strengths stay
local underWas
local function UnderDetail()
    if not (host and #drawn > 0 and ns.ToldUnderDetail and host:IsVisible()) then return end
    local a = ns.ToldUnderDetail(BattlefieldMapFrame)
    if a ~= underWas then
        underWas = a
        host:SetAlpha(a)
    end
end

-- (THE HITCH, 7 Dec: this ran every frame of the session, map shut or not. Now only while the map is shown: shut, the
-- names are put away by one last look and the ticker stops; the map's own showing starts it again, with a look again
-- at what was told. Before the map exists or is hooked it runs as it did)
local staleSince, hooked, OnUpdate = 0, false, nil
OnUpdate = function(_, e)
    local map = BattlefieldMapFrame
    if map and not hooked and map.HookScript then
        hooked = true
        map:HookScript("OnShow", function()
            StaleIfMoved()
            since = 1
            ticker:SetScript("OnUpdate", OnUpdate)
        end)
    end
    if hooked and map and not map:IsShown() then
        if ns.Safe then ns.Safe("PaintedNames", Tick) else pcall(Tick) end
        ticker:SetScript("OnUpdate", nil)
        return
    end
    staleSince = staleSince + e
    if staleSince >= 20 then
        staleSince = 0
        StaleIfMoved()
    end
    -- (another map at once: the zone's names hidden this frame and the look again now. Left to the half-second look,
    -- they stood a moment on the continent's canvas, huge: the user, 28 Nov, "Zooming out from Mulgore ... a
    -- painter's placename stays large on the screen for a flash, carried over to continent view")
    if host and host:IsShown() and shownMap then
        local map = BattlefieldMapFrame
        if map and map.GetMapID and map:GetMapID() ~= shownMap then
            host:Hide()
            shownMap = nil
            shownKey = nil
            since = 1
        end
    end
    Regrow()
    UnderDetail()
    since = since + e
    if since < 0.5 then return end
    since = 0
    local R = ns.toldRec      -- (the first look's recorder, Lab/MarksDev.lua: nil without the dev copy)
    if R then R.In("painted names") end
    if ns.Safe then ns.Safe("PaintedNames", Tick) else pcall(Tick) end
    if R then R.Out() end
end
ticker:SetScript("OnUpdate", OnUpdate)
function ns.PaintedNamesRefresh() shownKey = nil since = 1 end
function ns.PaintedNamesCount() return #drawn end
-- (for the dev's /paintednames, Lab/MarksDev.lua: every name over land not explored, to judge a whole zone; and
-- what it draws on this map, and why not the rest)
function ns.PaintedNamesAll(on)
    if on ~= nil then CFG.all = on and true or false shownKey = nil end
    return CFG.all
end
function ns.PaintedNamesWhy(mapID)
    local zone = mapID and ns.PaintedNameArt and ns.PaintedNameArt[mapID]
    return #drawn, zone and #zone or 0, why, mapID and asked[mapID] or false
end


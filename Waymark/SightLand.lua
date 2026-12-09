local _, ns = ...

-- Sighted land, better than a radius (built in the Lab from 2026-11-26; the user: "Maybe with all this data we can
-- actually get sighted land penciled better than just a radius", and before bed: "The key detail is what shows at what
-- distance, and to really nail how we know what the character will see ... what the player will see in the chars
-- direction is more accurate. A player has a slightly higher pov than its character"). Report: reports/2026-11-26
-- Sighted land.md; notes: desk/notes/sighted-land.md; pictures: mockups/sight/ (tools/sight_mock.py;
-- tools/sight_dry_run.lua runs this very file on a real walk).
--
-- Out of the Lab 2026-12-07 (the user: "Prepare to move it out of the lab and into the addon for real. Consider
-- settings. Replace the old sighted land. Default it. All presets except purist."). Part of the pencilled map, no
-- switch of its own: wherever the pencil is on (its one setting, pencil.on; ns.PencilOn) and the zone has the ground
-- to look over, Pencil.lua hands each look to this file, which answers with the squares seen and how firmly. The old
-- sight (PencilWalk.lua's W.Sight, WaymarkCharDB.pencilSeen) runs only on pencilled maps with no ground (1459, 2521).
-- The values are fixed (VALUES). The dev copy's tail (Lab\SightLandDev.lua: /sightland, the capture, the trace, the
-- bench's switches and sliders) hooks in through the few names marked "(dev hook)" below; without it, they are nil.
--
-- A look, from where you stand, at eye height (the camera: a little above the head), over the ground every 20 yards
-- (NightGround, ns.NightGroundOpen / At) and what stands on it (Data\SightCover.lua: woods, walls, water; tools\sight_cover.py):
--   rays out all round; the one you face reaches FAR, the ones behind BEHIND of it, between them a cone of CONE
--     degrees at full reach (you see truer where you look: behind and aside, land must also be plainer to count);
--   everything within NEAR yards, always;
--   a ridge or a cliff edge hides what lies behind it (the line to a place must clear the ground in between);
--   a wood thins the line where it runs under the crowns: you see WOOD yards through a wood, less through a thick
--     one, the trees round you too (5 Dec); crowns stand CROWN yards high, GIANT in the night elves' giant woods (5 Dec,
--     the user in Ashenvale: "Its showing way too far, far past anything i could possibly see from here"); walls stop
--     it (a house, a tower), past NEAR;
--   the world's placed models' walls (Data\SightSolid.lua, tools\sight_solid.py: a den's ice, rocks, cliffs, castle
--     walls) hide what is behind them from the first step, looked at on the half steps too; an arch or an overhang
--     above the eye is seen under. Where a model is sunk in a hill (the ground has a hole), its floor is the ground and
--     the eye stands on it (6 Dec, the user's capture 14 in Dun Morogh's ice den: the look saw Brewnall through the ice);
--   land counts when you look at it steeply enough (GRAZE degrees, harder every FADE yards off): flat land far away,
--     seen edge on, does not; a slope that faces you or a valley below you does. Water reads from WATER times farther;
--   a square of the pencil's 48 x 32 is seen when SHARE of what the rays crossed of it was in view;
--   no reach goes past FOG % of the game's own haze where you stand (Data\SightFog.lua: Duskwood about 180
--     yards, Ashenvale 360, open land 500).
-- How firmly: within FIRM yards the sketch is whole; farther, fainter, down to FAINT at the reach (the ground is laid
-- back over it in part: Pencil.lua's LayBack). Quick near, slow far: a square seen comes in over QUICK seconds near you,
-- SLOW at the reach.
-- The holes (Data\ToldLand.lua, PencilWalk.lua's W.Gaps): ground you cannot see into, walk or would never walk,
-- seen or walked land on every side, is sketched as firmly as the land round it. (Was: a segment SEG% seen sketched whole.)
-- Tall things whose top is in sight are seen from up to TALL yards: the painter's own towers and tall drawings
-- (Data\PaintedHouses.lua, the finder's one list) and the world's towers and windmills (Data\Landmarks.lua). Where
-- the land round one is not seen, the pencil shows a soft spot round the drawing only, as firm as it is near, the land
-- round it left bare: a tower across a lake before its shore. Seen as land later, the spot simply grows into the
-- sketch: the same art, no jump. (No cut-out of the drawing is laid: the painter's towers have none yet; As told's
-- signs are for told places, and As told lays those itself.)
-- A new look: when you step into a new 1/96 of the map, or turn TURN degrees. Each look is spread over frames
-- (its rays a small share of each frame, then Finish in four steps, a frame each: BUDGET, Step), never per frame while
-- you stand still.
-- Saved, per character: WaymarkCharDB.sightLand[map] = { s = { [square] = firmness 1..100 }, t = { [place] = 1..100 },
-- p = { [square] = a tall thing seen alone }, far = { [place] = true }, seen = the squares the pencil sketches: this
-- file's looks only, nothing of the old sight (2026-11-28, the user: "We can't test if both are acting at the same
-- time"), carried = 1 once the old seen land was weighed for it }. The old sight's WaymarkCharDB.pencilSeen[map] is
-- copied in when a map's record is first made (CarryOver, below) and kept.
-- Performance mode: in a fight a look waits, and the newest one runs when the fight ends (Held, below).
-- For others (As told's "what does this character know of this place"): ns.SightLandSeen(map, x, y) -> 0..1 or nil;
-- ns.SightLandThing(map, place id) -> "far" (its lines alone on parchment), "sketched", or nil.

local VALUES = {
    eye = 3,          -- yards above the ground: the camera, a little over the head
    near = 60,        -- yards always seen
    far = 800,        -- yards: the reach where you face
    behind = 50,      -- % of the reach behind you
    cone = 120,       -- degrees seen at full reach, round where you face
    graze = 30,       -- hundredths of a degree you must look down onto land to count it
    fade = 500,       -- yards: far land is twice as hard to count every this many yards
    wood = 100,       -- yards you see through a wood (half that through a thick one)
    crown = 18,       -- yards: how high a wood's crowns stand over the ground
    giant = 40,       -- yards: the same, in a wood of the night elves' giant trees (Ashenvale, Darkshore, Felwood)
    fog = 80,         -- % of the game's fog distance where you stand: the reach goes no farther (0: no fog)
    walls = true,     -- houses and towers stop the line
    water = 3,        -- water reads this many times farther
    tall = 1600,      -- yards a tower is seen from
    firm = 250,       -- yards: within, the sketch is whole
    faint = 50,       -- % firmness at the reach (7 Dec: every look the user judged ran at 50)
    quick = 10,       -- tenths of a second a square near you takes to come in
    slow = 40,        -- tenths of a second at the reach
    share = 25,       -- % of a square in view to count it
    turn = 30,        -- degrees you turn for a new look
    rays = 120,       -- rays a look
    things = true,    -- tall things alone on the parchment
    trail = 70,       -- yards: the walked paint reaches this far round your own track, at half strength (0: as ever)
    hazed = 125,      -- % of the haze: a painter's tower past FOG, its top in sight, is drawn alone to here (no slider)
}
-- The values are fixed (settled 7 Dec; the user, 6 Dec: "The sliders and settings are too complicated for me. I need
-- this settled by a session."). (dev hook) ns.SightLandTune(VALUES): the dev copy's bench sliders, a table of the same
-- keys read in their place (Lab\SightLandDev.lua); nil, or no such function: VALUES.
local function Cfg()
    local t = ns.SightLandTune and ns.SightLandTune(VALUES)
    return t or VALUES
end
ns.SightLandCfg = Cfg

local STEP = 20            -- yards a step along a ray (NightGround's own)
local WALL = 9             -- yards: a house's roof (a wood's crowns: the setting CROWN)
local LIMIT = 1.2          -- a line thinned past this is lost (a third of it left)
local DENS = { 0.5, 1.0, 2.0 }   -- a few trees, a wood, a thick wood
local TALL_H = { tower = 25, windmill = 16, other = 10 }      -- (the painter's "other": a keep, a ruin, a tent)
local BUDGET = 1.5         -- ms a frame a look's rays may take, at most (30 fps and under: as every frame before 7 Dec)
-- The rays' budget follows the frame (Step): SHARE of the frame just past, never under BUDGET_MIN nor over BUDGET; a
-- frame with no sane elapsed (the first, or one after a loading screen) takes BUDGET_MIN. Measured 7 Dec in the game at
-- 140 fps (7.6 ms a frame): 1.5 ms of rays for five frames, then Finish whole in the last of them (1.5 ms median, 6.2
-- worst, the pencil's relay on top) dipped the frame rate into the 80s at every look while turning. Now about 0.43 ms
-- a frame at 140 fps (a look over about 16 frames), 1.0 at 60, 1.5 at 30, and Finish's four steps each in a frame of
-- their own. Nothing a player sees changes but a look finishing a tenth of a second later: no setting, no performance
-- mode gate.
local SHARE = 0.06
local BUDGET_MIN = 0.4
local GW, GH = 48, 32
local FW, FH = 96, 64      -- (a new look every new 1/96 of the map, as the old sight)

local floor, max, min, abs, sqrt, atan, rad, pi = math.floor, math.max, math.min, math.abs, math.sqrt, math.atan, math.rad, math.pi

-- does the sight run on this map? Wherever the pencil is on (Pencil.lua's own test: its setting, performance mode's
-- "No map effects", Forever's zone maps) and the map has the ground to look over. Else Pencil.lua's old sight, as before
-- the map has what a look needs: the pencil's outline (a capital has none: always whole, the pencil draws nothing
-- there. The user, 6 Dec: "Stormwind is always 100% explored by default", "Any capital is") and the ground with its
-- reader (ns.NightGround, ns.NightGroundOpen / At)
local function HasGround(mapID)
    if ns.PencilCover and not ns.PencilCover[mapID] then return false end
    return (ns.NightGround and ns.NightGround[mapID] and ns.NightGroundOpen and ns.NightGroundAt) and true or false
end
function ns.SightLandOn(mapID)
    if not (ns.PencilOn and ns.PencilOn(mapID)) then return false end
    return HasGround(mapID)
end
-- (Pencil.lua's Walk: the old sight runs only on maps where this is false)
function ns.SightLandHasGround(mapID) return HasGround(mapID) end

-- the walked paint round your own track (Pencil.lua, PencilWalk.lua's W.Trail): its reach in yards, or nil (as ever)
function ns.SightLandTrail(mapID)
    local y = ns.SightLandOn(mapID) and tonumber(Cfg().trail)
    return y and y > 0 and y or nil
end

-- the ground and its cover -------------------------------------------------------------------------------------------
local grounds, covers = {}, {}
local function Ground(mapID)
    local g = grounds[mapID]
    if g == nil then
        local src = ns.NightGround and ns.NightGround[mapID]
        g = src and ns.NightGroundOpen(src) or false
        grounds[mapID] = g
    end
    return g or nil
end

local A = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+/"
local VAL = {}
for i = 1, #A do VAL[A:byte(i)] = i - 1 end
local ZERO = ("0"):byte()
local function Cover(mapID)
    local c = covers[mapID]
    if c == nil then
        local src = ns.SightCover and ns.SightCover[mapID]
        c = src and { cols = src[1], rows = src[2], src = src[3], row = {} } or false
        covers[mapID] = c
    end
    return c or nil
end
local function CoverRow(c, j)
    local r = c.row[j]
    if r == nil then
        r = {}
        local s, k = c.src[j + 1], 0
        if s then
            for i = 1, #s, 2 do
                local code, n = s:byte(i) - ZERO, VAL[s:byte(i + 1)] or 0
                for _ = 1, n do
                    k = k + 1
                    r[k] = code
                end
            end
        end
        c.row[j] = r
    end
    return r
end
-- the cover at X, Y yards over the zone's picture: its nearest point's code (0 when unknown)
local function CoverAt(c, X, Y, wide, tall)
    if not c then return 0 end
    local i = floor(X / wide * (c.cols - 1) + 0.5)
    local j = floor(Y / tall * (c.rows - 1) + 0.5)
    if i < 0 or j < 0 or i >= c.cols or j >= c.rows then return 0 end
    return CoverRow(c, j)[i + 1] or 0
end

-- The placed models' walls (Data\SightSolid.lua, tools\sight_solid.py): a den's ice, a rock's sides, a cliff, a castle
-- wall, where its top stands well over the ground, on the half step of NightGround's grid (10 yards): its top and its
-- foot in yards. The user, 6 Dec, Dun Morogh, in an ice den's canyon: the look counted Brewnall Village through the ice
-- ("what i actually saw was the second capture"). Only the steep faces count: an arch over the canyon is no wall.
-- The file holds a zone's walls and floors as two packed strings (tools\sight_solid.py's pack: each number zigzag in
-- base 32, its last digit from the upper 32 letters; walls: index step, top step, top less foot; floors: index step,
-- height step). ns.SightSolidDecode unpacks one zone: { top = { [index] = yards }, foot = {..}, floor = {..} }.
local SDIG = {}
do
    local d = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+/"
    for i = 1, #d do SDIG[d:byte(i)] = i - 1 end
end
local function SolidNumbers(s)
    local out, k, z = {}, 0, 0
    for i = 1, #(s or "") do
        local d = SDIG[s:byte(i)] or 0
        if d < 32 then
            z = z * 32 + d
        else
            z = z * 32 + d - 32
            k = k + 1
            out[k] = (z % 2 == 0) and z / 2 or -(z + 1) / 2
            z = 0
        end
    end
    return out, k
end
function ns.SightSolidDecode(src)
    local s = { top = {}, foot = {}, floor = {} }
    local w, nw = SolidNumbers(src.walls)
    local idx, top = 0, 0
    for k = 1, nw - 2, 3 do
        idx, top = idx + w[k], top + w[k + 1]
        s.top[idx] = top / 2
        s.foot[idx] = (top - w[k + 2]) / 2
    end
    local f, nf = SolidNumbers(src.floors)
    local h = 0
    idx = 0
    for k = 1, nf - 1, 2 do
        idx, h = idx + f[k], h + f[k + 1]
        s.floor[idx] = h / 2
    end
    return s
end
local solids = {}
local function Solid(mapID)
    local s = solids[mapID]
    if s == nil then
        local src = ns.SightSolid and ns.SightSolid[mapID]
        s = src and ns.SightSolidDecode(src) or false
        for k in pairs(solids) do if k ~= mapID then solids[k] = nil end end
        solids[mapID] = s
    end
    return s or nil
end
-- the nearest point on the half step to X, Y, or nil
local function SolidIndex(g, X, Y, wide, tall)
    local c2, r2 = (g.cols - 1) * 2 + 1, (g.rows - 1) * 2 + 1
    local i = floor(X / wide * (c2 - 1) + 0.5)
    local j = floor(Y / tall * (r2 - 1) + 0.5)
    if i < 0 or j < 0 or i >= c2 or j >= r2 then return nil end
    return j * c2 + i + 1
end
-- a wall's top and foot at X, Y, or nil
local function SolidAt(s, g, X, Y, wide, tall)
    if not s then return nil end
    local idx = SolidIndex(g, X, Y, wide, tall)
    local t = idx and s.top[idx]
    if t then return t, s.foot[idx] end
end
-- the ground at X, Y: NightGround's, or where the ground has a hole and a model's floor lies under it (a den sunk in a
-- hill: the grid holds the hill's top), that floor
local function GroundAt(s, g, X, Y, wide, tall)
    local gnd = ns.NightGroundAt(g, X, Y, wide, tall)
    if gnd and s then
        local idx = SolidIndex(g, X, Y, wide, tall)
        local f = idx and s.floor[idx]
        if f and f < gnd then return f end
    end
    return gnd
end

local function Size(mapID)
    if ns.Frames and ns.Frames.Size then return ns.Frames.Size(mapID) end
end

-- The haze (5 Dec; the user in Ashenvale: "No way this bend and path (not road) is sighted"): how far the game's own fog
-- lets you see where you stand, in yards (Data\SightFog.lua, tools\sight_fog.py, from the client's light spheres:
-- Duskwood about 180, Ashenvale 360, the open default 500), or nil. A zone with ground but no haze of its own in the
-- file (Forever's 2482, 2548, 2652: not on the two continents tools\sight_fog.py reads) takes open land's haze, the
-- continents' default (the least of them), so its reach and its far towers are capped as in an open zone, not 800 /
-- 1600 yards
local function OpenFog()
    local best
    for _, c in pairs(ns.SightFog or {}) do
        if type(c) == "table" and type(c[1]) == "number" and (not best or c[1] < best) then best = c[1] end
    end
    return best
end
local function Fog(mapID, u, v)
    local cont = ns.SightFogZone and ns.SightFogZone[mapID]
    if not cont then
        return ns.NightGround and ns.NightGround[mapID] and OpenFog() or nil
    end
    local c = ns.SightFog and ns.SightFog[cont]
    if not (c and ns.Frames and ns.Frames.MapToWorld) then return nil end
    local wx, wy = ns.Frames.MapToWorld(mapID, u, v)
    if not wx then return nil end
    local best, w = c[1], 0
    for k = 2, #c do
        local s = c[k]
        local d = sqrt((wx - s[1]) ^ 2 + (wy - s[2]) ^ 2)
        if d < s[4] then
            local ws = d <= s[3] and 1 or (s[4] - d) / max(1, s[4] - s[3])
            if ws > w then w, best = ws, c[1] + (s[5] - c[1]) * ws end
        end
    end
    return best
end
ns.SightLandFog = Fog

-- the saved sight ----------------------------------------------------------------------------------------------------
-- The old sight's seen land carried over (the user, 7 Dec: "Replace the old sighted land"), one map at a time, when
-- this file first MAKES that map's record (Rec, below): each square of WaymarkCharDB.pencilSeen[map] goes in whole
-- (100) and into the seen set, so a player who updates keeps the land they had seen, zone by zone as each is opened or
-- walked. The record is marked (carried) after the copy. A record that already exists unmarked (the dev copy's Lab
-- records) is marked and never merged: the old ring's squares must not mix into it (the user, 2026-11-28: "We can't
-- test if both are acting at the same time"). Where the old record's own version rule would throw pencilSeen away
-- (pencilSightV ~= 2, Pencil.lua's Sighted) nothing is carried. pencilSeen itself is kept (the old sight still reads
-- it on the maps without ground).
local function CarryOver(mapID, r)
    local db = WaymarkCharDB
    local old = db and db.pencilSightV == 2 and type(db.pencilSeen) == "table" and db.pencilSeen[mapID]
    if type(old) == "table" and next(old) and HasGround(mapID) then
        local seen = {}
        for sq, on in pairs(old) do
            if on and type(sq) == "number" then
                r.s[sq] = 100
                seen[sq] = true
            end
        end
        r.seen, r.seenV = seen, 2
    end
    r.carried = 1
end

local function Rec(mapID, make)
    if not WaymarkCharDB then
        if not make then return end
        WaymarkCharDB = {}
    end
    local all = WaymarkCharDB.sightLand
    if not all then
        if not make then return end
        all = {}
        WaymarkCharDB.sightLand = all
    end
    local r = all[mapID]
    if not r and make then
        r = { s = {}, t = {} }
        all[mapID] = r
        CarryOver(mapID, r)
    elseif r and not r.carried then
        r.carried = 1      -- (a record made before the carry-over existed, a dev copy's: never merged)
    end
    return r
end

-- The squares the pencil sketches where this sight runs (rec.seen): what this file's looks saw, and nothing else
-- (the user, 2026-11-28: "it currently conflicts with the shipped penciled sighted land ... We can't test if both are
-- acting at the same time"); once (seenV 2) each zone's copy is made again from the firmness record. Pencil.lua's
-- SeenRec asks here where ns.SightLandOn holds; elsewhere it keeps the old sight's record.
function ns.SightLandSeenRec(mapID)
    local rec = Rec(mapID, true)
    if not rec.seen or rec.seenV ~= 2 then
        rec.seen, rec.seenV = {}, 2
        for i in pairs(rec.s) do rec.seen[i] = true end
    end
    return rec.seen
end

-- how firmly a square is seen: its own firmness, else 100 where the pencil had it seen whole before
local function FirmOf(rec, seen, sq)
    local f = rec.s[sq]
    if f then return f end
    if seen[sq] then return 100 end
end

-- the cover step a firmness falls in (0: none), for laying the ground again only when a step changes (critic 2)
local LEVELS = { 0.2, 0.4, 0.6, 0.85 }
local function Level(f)
    local a = 1 - (f or 100) / 100
    if a < 0.1 then return 0 end
    local best, lv = 9, 0
    for k, l in ipairs(LEVELS) do
        if abs(l - a) < best then best, lv = abs(l - a), k end
    end
    return lv
end

-- the squares outside the zone's outline (PencilCover's edge, 2): nothing is laid there
local outsideOf = {}
local function Outside(mapID)
    local o = outsideOf[mapID]
    if o == nil then
        o = {}
        local cover = ns.PencilCover and ns.PencilCover[mapID]
        local e, i = cover and cover.edge, 0
        if e then
            for k = 1, #e, 2 do
                for _ = 1, e[k + 1] do
                    i = i + 1
                    if e[k] == 2 then o[i] = true end
                end
            end
        end
        outsideOf[mapID] = o
    end
    return o
end

local fadeOf = {}          -- [FadeKey(map, square)] = seconds it takes to come in (this session)
-- (a number, not a string built at each square: every reader is in this file, ns.SightLandFade the public one)
local function FadeKey(mapID, sq) return mapID * 4096 + sq end
local lastLook = {}        -- what the last look saw (the dev copy's /sightland here)

-- Strength by distance: whole within FIRM, falling to FAINT at the reach
local function Firm(o, d)
    if d <= o.firm then return 1 end
    local f = o.faint / 100
    return max(f, 1 - (1 - f) * (d - o.firm) / max(1, o.far - o.firm))
end

-- the facing's weight for a ray at angle a (radians, as GetPlayerFacing): 1 in the cone, falling to BEHIND
local function Facing(o, a, f)
    if not f then return 1 end
    local d = abs((a - f + pi) % (2 * pi) - pi)
    local half = rad(o.cone) / 2
    if d <= half then return 1 end
    local b = o.behind / 100
    return b + (1 - b) * (1 - (d - half) / max(0.01, pi - half))
end

-- the tall things of a map: { id, kind, u, v (its foot, 0-1 of the map), top (yards above the ground) }
local tallOf = {}
local function Tall(mapID)
    local t = tallOf[mapID]
    if t then return t end
    t = {}
    tallOf[mapID] = t
    -- the painter's own tall drawings: { x0, y0, x1, y1, wallY, kind, ... } in the painting's 0-1 (houses are not tall)
    local ph = ns.PaintedHouses and ns.PaintedHouses[mapID]
    if ph then
        for k = 1, #ph - 5, 6 do
            local h = TALL_H[ph[k + 5]]
            if h then
                t[#t + 1] = { id = "p" .. ((k - 1) / 6 + 1), kind = ph[k + 5], u = (ph[k] + ph[k + 2]) / 2, v = ph[k + 3], top = h }
            end
        end
    end
    -- the world's towers and windmills the painter did not draw
    local z = ns.LandmarkData and ns.LandmarkData[mapID]
    local F = ns.Frames
    if not (z and F) then return t end
    local drawn = #t
    for _, m in ipairs(z.marks or {}) do
        local h = TALL_H[m[2]]
        if h and m[2] ~= "other" then
            local u, v = F.WorldToMap(mapID, m[3], m[4])
            if u and u > 0 and u < 1 and v > 0 and v < 1 then
                local near = false
                for k = 1, drawn do
                    if abs(t[k].u - u) < 0.012 and abs(t[k].v - v) < 0.018 then near = true break end
                end
                if not near then t[#t + 1] = { id = m[1], kind = m[2], u = u, v = v, top = h } end
            end
        end
    end
    return t
end

ns.SightLandThingsOf = Tall      -- (tools\sight_dry_run.lua, and the bench)

-- One look ----------------------------------------------------------------------------------------------------------
-- job = { map, X, Y, e (eye's height), f (facing or nil), wide, tall, ray, rays, hits = {}, tries = {}, firm = {},
--         near = {}, o (the settings, read once) }
-- (a ray's woods and walls passed, their angle and thinning: one pair of lists for every ray of every look, as one ray
-- runs at a time and writes each entry before it reads it)
local WA, WD = {}, {}
local function Ray(job, a)
    local o, g, c = job.o, job.g, job.c
    local wide, tall, e = job.wide, job.tall, job.e
    local dx, dy = -math.sin(a), -math.cos(a)            -- (0 north, turning west: GetPlayerFacing's way)
    local fw = job.taxi and 1 or Facing(o, a, job.f)
    local reach = max(o.near, o.far * fw)
    local n = floor(reach / STEP)
    if job.reach then job.reach[#job.reach + 1] = floor(reach + 0.5) end   -- (a capture only)
    local hor = -math.huge
    local wa, wd, m = WA, WD, 0
    local prev = job.h0
    local graze = rad(o.graze / 100)
    local kstep = LIMIT / max(1, o.wood / STEP)
    local hits, tries, firm = job.hits, job.tries, job.firm
    for k = 1, n do
        local d = k * STEP
        local X, Y = job.X + dx * d, job.Y + dy * d
        if X < 0 or Y < 0 or X > wide or Y > tall then break end
        if o.walls and job.s then
            -- (a model's wall at the half step before: the walls lie on a 10 yard grid, the steps are 20 apart)
            local h = d - STEP / 2
            local sol, foot = SolidAt(job.s, g, job.X + dx * h, job.Y + dy * h, wide, tall)
            if sol and foot <= e then
                local ga = (sol - e) / h
                if ga > hor then hor = ga end
            end
        end
        local gnd = GroundAt(job.s, g, X, Y, wide, tall)
        if not gnd then break end
        local code = CoverAt(c, X, Y, wide, tall)
        local crown = (code >= 1 and code <= 3) and o.crown or (code >= 6 and o.giant) or (code == 4 and WALL) or 0
        local top = gnd + crown + 0.5
        local at = (top - e) / d
        local vis, why = true, nil
        if d > o.near then
            vis = at >= hor
            if not vis then why = 1 end                         -- (a ridge or an edge between)
            if vis then
                local loss = 0
                for j = 1, m do
                    if wa[j] > at then
                        loss = loss + wd[j]
                        if loss > LIMIT then vis, why = false, wd[j] >= 99 and 4 or 2 break end   -- (a wall; a wood)
                    end
                end
            end
            if vis then
                local look = atan((e - top) / d) + atan((gnd - prev) / STEP)
                local need = graze * (1 + d / o.fade) / fw       -- (behind and aside you, land must be plainer)
                if code == 5 then need = need / max(1, o.water) end
                vis = look >= need
                if not vis then why = 3 end                     -- (too flat, seen edge on)
            end
        end
        local sq = min(GH - 1, floor(Y / tall * GH)) * GW + min(GW - 1, floor(X / wide * GW)) + 1
        tries[sq] = (tries[sq] or 0) + 1
        if why and job.why then
            -- (a capture only: why each sample of a square was not in view)
            local w = job.why[sq]
            if not w then w = { 0, 0, 0, 0 }; job.why[sq] = w end
            w[why] = w[why] + 1
        end
        if vis then
            hits[sq] = (hits[sq] or 0) + 1
            local f = Firm(o, d)
            if f > (firm[sq] or 0) then firm[sq] = f end
            local dn = job.dist[sq]
            if not dn or d < dn then job.dist[sq] = d end
        end
        -- (a placed model standing over the ground here: its top is the edge the line must clear, from the first step)
        -- (a wall whose foot is below the eye: an overhang above you is seen under)
        local sol, foot = nil, nil
        if o.walls then sol, foot = SolidAt(job.s, g, X, Y, wide, tall) end
        if sol and (sol <= gnd or foot > e) then sol = nil end
        local ga = ((sol or gnd) - e) / d
        if ga > hor then hor = ga end
        -- (a wood's crowns thin the line from the first step: the trees round you hide the land beyond them, though
        -- what is within NEAR stays seen. The user's captures, 5 Dec, Twilight Vale: the shots saw about 100 yards
        -- through the wood, the sight 300 to 800 while the trees within NEAR counted for nothing. Walls only past
        -- NEAR: standing by a house, or in one, must not blind the whole look)
        if crown > 0 and (code ~= 4 or (o.walls and d > o.near)) then
            m = m + 1
            wa[m] = (gnd + crown - e) / d
            wd[m] = code == 4 and 99 or DENS[code >= 6 and code - 5 or code] * kstep
        end
        prev = gnd
    end
end

-- a tall thing's top in sight from the eye: ground and crowns between must stay under the line. A model's wall within
-- OWN yards of the thing is the thing itself and never hides it (7 Dec, traced: Sentinel Hill's tower, 46 yd high, stands
-- 11 to 42 yd north of the painter's foot point, so it hid its own top from Westfall's north road). Never past half the
-- way: a wall by the eye (an inn's, with the Crossroads' windmill 54 yd off) still hides. The skip takes every wall
-- point that near the thing, whatever model it belongs to: on purpose. A wall there tall enough to hide the top is itself
-- a tall thing standing at that place, so "a top is in sight there" stays true.
local OWN = 45
local function SeesTop(job, X1, Y1, top)
    local o, g, c = job.o, job.g, job.c
    local wide, tall, e = job.wide, job.tall, job.e
    local dx, dy = X1 - job.X, Y1 - job.Y
    local D = sqrt(dx * dx + dy * dy)
    if D < 1 then return true, 0 end
    local OWN = min(OWN, D / 2)
    local h1 = GroundAt(job.s, g, X1, Y1, wide, tall)
    if not h1 then return false end
    local t1 = h1 + top
    local loss, kstep = 0, LIMIT / max(1, o.wood / STEP)
    for k = 1, floor(D / STEP) - 1 do
        local s = k * STEP / D
        local X, Y = job.X + dx * s, job.Y + dy * s
        local own = (D - k * STEP) < OWN                       -- (the thing's own body: never its own blocker)
        if o.walls and job.s and (D - k * STEP + STEP / 2) >= OWN then   -- (a model's wall at the half step before: as Ray)
            local h = s - STEP / 2 / D
            local sol, foot = SolidAt(job.s, g, job.X + dx * h, job.Y + dy * h, wide, tall)
            local line = e + (t1 - e) * h
            if sol and sol > line and foot <= line then return false end
        end
        local gnd = GroundAt(job.s, g, X, Y, wide, tall)
        if gnd then
            local line = e + (t1 - e) * s
            if gnd > line then return false end
            if o.walls and not own then                            -- (a placed model's wall: a den's ice, a castle wall)
                local sol, foot = SolidAt(job.s, g, X, Y, wide, tall)
                if sol and sol > line and foot <= line then return false end
            end
            do   -- (crowns from the first step, walls past NEAR: as Ray)
                local code = CoverAt(c, X, Y, wide, tall)
                local top = (code >= 1 and code <= 3) and o.crown or (code >= 6 and o.giant) or nil
                if top and gnd + top > line then
                    loss = loss + DENS[code >= 6 and code - 5 or code] * kstep
                    if loss > LIMIT then return false end
                elseif code == 4 and o.walls and k * STEP > o.near and gnd + WALL > line then
                    return false
                end
            end
        end
    end
    return true, D
end

-- A painter's tall drawing with its far look baked (Data\SightFarTowers.lua, tools\sight_far_towers.py), by the
-- tall thing's id: { x0, y0, x1, y1 (the texture on the map), u0, v0, u1, v1 (in the atlas), bx0, by0, bx1, by1 (the
-- drawing's whole box), sq (its foot's square) }, or nil. Only while PaintedHouses still holds the same box at that number.
local farOf = {}
local function FarOf(mapID, id)
    local m = farOf[mapID]
    if m == nil then
        m = false
        local src = ns.SightFarTowers and ns.SightFarTowers[mapID]
        local ph = ns.PaintedHouses and ns.PaintedHouses[mapID]
        if src and ph then
            m = {}
            for k = 1, #src - 14, 15 do
                local n = tonumber(tostring(src[k]):sub(2))
                local at = n and (n - 1) * 6 + 1
                if at and ph[at + 3] and abs(ph[at] - src[k + 1]) < 0.0006 and abs(ph[at + 1] - src[k + 2]) < 0.0006 then
                    local u, v = (ph[at] + ph[at + 2]) / 2, ph[at + 3]
                    m[src[k]] = { x0 = src[k + 3], y0 = src[k + 4], x1 = src[k + 5], y1 = src[k + 6],
                        u0 = src[k + 7], v0 = src[k + 8], u1 = src[k + 9], v1 = src[k + 10],
                        bx0 = src[k + 11], by0 = src[k + 12], bx1 = src[k + 13], by1 = src[k + 14],
                        sq = min(GH - 1, floor(v * GH)) * GW + min(GW - 1, floor(u * GW)) + 1 }
                end
            end
        end
        farOf[mapID] = m
    end
    return m and m[id] or nil
end


-- the look done: squares seen, segments, tall things; handed to the pencil. Run as a coroutine over four frames (Step):
-- (a) the squares counted, (b) the holes, (c) the tall things, (d) the end; a yield at each seam
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
local NONE = {}            -- (never written)
local yield = coroutine.yield
local function Finish(job)
    local o, mapID = job.o, job.map
    -- (job.into, the test bench's pretended land, Lab only: such a look writes a record in memory of the caller's,
    -- { s = {}, t = {}, seen = {}, walk = set or nil, Add = function or nil, budget = ms or nil }, never the saved
    -- one, and hands its squares to into.Add, never to the pencil. Lab\LandPretend.lua starts them through
    -- ns.SightLandInner.Start; nothing that ships passes one, so without the Lab into is nil at every look)
    local into = job.into
    local rec = into or Rec(mapID, true)
    local seen = into and into.seen or ns.SightLandSeenRec(mapID)
    local now = GetTime and GetTime() or 0
    local add, n, new = {}, 0, 0
    local share = o.share / 100
    for sq, h in pairs(job.hits) do
        if h >= 1 and h >= share * (job.tries[sq] or h) then
            local f = floor(job.firm[sq] * 100 + 0.5)
            local was = FirmOf(rec, seen, sq)
            if not was then
                new = new + 1
                local d = job.dist[sq] or 0
                local q, s = o.quick / 10, o.slow / 10
                fadeOf[FadeKey(mapID, sq)] = q + (s - q) * min(1, max(0, (d - o.near) / max(1, o.far - o.near)))
            end
            if not was or f > was then
                if was and Level(f) ~= Level(was) then job.firmer = true end
                rec.s[sq] = f
            end
            if rec.p and rec.p[sq] then
                rec.p[sq] = nil
                job.firmer = true
            end
            add[sq] = true
            n = n + 1
        end
    end
    local cap = job.capture
    if cap then
        cap.lookSq = {}
        for sq in pairs(add) do cap.lookSq[#cap.lookSq + 1] = sq end
    end
    yield()                -- (a) done: the next frame, the holes
    -- the holes (PencilWalk.lua's W.Gaps): ground you cannot see into, cannot walk or never would, with seen or walked
    -- land on every side, is sketched as firmly as the land round it. No piece of land is sketched whole any more because
    -- part of it was seen (the user, 6 Dec: "it filling in areas the second i arrive ... Without caring about the view.
    -- The thing we tried to focus on with 'by place' was not leaving frustrating spots now showing or unpainted")
    local land = ns.ToldLand and ns.ToldLand[mapID]
    local W = ns.PencilWalk
    if land and W and W.Gaps then
        local have = {}
        for i in pairs(seen) do have[i] = true end
        for i in pairs(add) do have[i] = true end
        local walked
        if into then walked = into.walk else walked = WaymarkCharDB and WaymarkCharDB.pencilWalk and WaymarkCharDB.pencilWalk[mapID] end
        for i in pairs(walked or {}) do have[i] = true end
        -- (only the holes this look closes: one at least of their sides seen just now. A hole closed by walking, or
        -- elsewhere, waits for a look there; the dry run's haze check caught a look filling one 4 km off)
        local now = {}
        for i in pairs(add) do now[i] = true end
        for _, hole in ipairs(W.Gaps(have, land)) do
            local sum, k, inHole, near = 0, 0, {}, false
            for _, i in ipairs(hole) do inHole[i] = true end
            for _, i in ipairs(hole) do
                local c, r = (i - 1) % GW, floor((i - 1) / GW)
                for _, d in ipairs(SIDES) do
                    local cc, rr = c + d[1], r + d[2]
                    local j = rr * GW + cc + 1
                    if cc >= 0 and cc < GW and rr >= 0 and rr < GH and not inHole[j] and (add[j] or seen[j]) then
                        sum, k = sum + (FirmOf(rec, seen, j) or 100), k + 1
                        if now[j] then near = true end
                    end
                end
            end
            local f = k > 0 and floor(sum / k + 0.5) or o.faint
            for _, i in ipairs(near and hole or NONE) do
                if not add[i] then
                    add[i] = true
                    if not rec.s[i] or rec.s[i] < f then rec.s[i] = f end
                    local key = FadeKey(mapID, i)
                    fadeOf[key] = fadeOf[key] or o.slow / 10
                end
            end
        end
    end
    yield()                -- (b) done: the next frame, the tall things
    -- tall things in sight
    local things = 0
    if o.things then
        for _, t in ipairs(Tall(mapID)) do
            local X1, Y1 = t.u * job.wide, t.v * job.tall
            local dx, dy = X1 - job.X, Y1 - job.Y
            local D = sqrt(dx * dx + dy * dy)
            local a = math.atan2 and math.atan2(-dx, -dy) or 0
            local reach = job.taxi and o.tall or max(o.near, o.tall * Facing(o, a, job.f))
            if D <= reach then
                local ok = SeesTop(job, X1, Y1, t.top)
                if cap then cap.things[#cap.things + 1] = ("%s:%s:%d:%d"):format(t.id, t.kind, floor(D + 0.5), ok and 1 or 0) end
                if ok then
                    local f = floor(max(o.faint / 100, D <= o.firm and 1 or 1 - (1 - o.faint / 100) * (D - o.firm) / max(1, o.tall - o.firm)) * 100 + 0.5)
                    if (rec.t[t.id] or 0) < f then rec.t[t.id] = f end
                    things = things + 1
                    -- (its square: seen as a point, the land round it left bare, unless the land there is seen)
                    local sq = min(GH - 1, floor(t.v * GH)) * GW + min(GW - 1, floor(t.u * GW)) + 1
                    local seenLand = add[sq] or (seen[sq] and not (rec.p and rec.p[sq]))
                    if not seenLand then
                        rec.p = rec.p or {}
                        rec.p[sq] = true
                        if (rec.s[sq] or 0) < f then
                            if rec.s[sq] and Level(f) ~= Level(rec.s[sq]) then job.firmer = true end
                            rec.s[sq] = f
                        end
                        local key = FadeKey(mapID, sq)
                        if not fadeOf[key] then fadeOf[key] = o.slow / 10 end
                        add[sq] = true
                    end
                end
            elseif o.hazedYards and D > o.tall and D <= o.hazedYards * (job.taxi and 1 or Facing(o, a, job.f))
                and FarOf(mapID, t.id) then
                -- (past the haze's cap, a painter's tower whose top is in sight: its own record, nothing of the land's;
                -- drawn alone, its lines fading toward the foot: FarDraw. Past the cap itself (o.tall, no facing), within
                -- the far reach weighed by the facing as the look is: a tower behind you inside the cap, past the facing's
                -- reach, is nothing, as before far towers)
                local ok = SeesTop(job, X1, Y1, t.top)
                if cap then cap.things[#cap.things + 1] = ("%s:%s:%d:%s"):format(t.id, t.kind, floor(D + 0.5), ok and "far" or "0") end
                if ok and not (rec.far and rec.far[t.id]) then
                    rec.far = rec.far or {}
                    rec.far[t.id] = true
                    job.farNew = true
                end
            end
        end
    end
    yield()                -- (c) done: the next frame, the end (d)
    lastLook = { map = mapID, squares = n, new = new, things = things, at = now, facing = job.f, eye = o.eye,
                 rays = job.rays, ms = job.ms }
    if ns.SightTraceLine then
        ns.SightTraceLine(("look %d at=%.3f,%.3f squares=%d new=%d firmer=%s"):format(mapID, job.X / job.wide, job.Y / job.tall,
            n, new, tostring(job.firmer and true or false)))
    end
    -- (dev hook) ns.SightCaptureSave: a capture's look written down (Lab\SightLandDev.lua; job.capture is set only there)
    if cap and ns.SightCaptureSave then pcall(ns.SightCaptureSave, job, add, rec) end
    local t0 = debugprofilestop and debugprofilestop() or 0
    if into then
        if into.Add then into.Add(mapID, add, job.firmer) end
    elseif ns.PencilSightAdd then ns.PencilSightAdd(mapID, add, nil, job.firmer) end
    if ns.SightFarRefresh then ns.SightFarRefresh() end
    job.layMs = (debugprofilestop and debugprofilestop() or 0) - t0    -- (the pencil's relaying, apart from Finish's own work)
end

local runner, job, pending
-- Performance mode (ns.Perf; the house's own test, as every shipped file reads it): in a fight a look waits, and only
-- the newest one runs when the fight ends (PLAYER_REGEN_ENABLED, below). "sight" is no item of the Performance page,
-- so ns.Perf counts it as on whenever performance mode is; with performance mode off, nothing changes.
local function Held()
    return ns.Perf and ns.Perf("sight") and InCombatLockdown and InCombatLockdown() and true or false
end
-- A look runs frame by frame: its rays, as many a frame as the budget lets (never more than one look's rays at a time);
-- then, from the next frame, Finish as a coroutine (fin, for the look finJob), one step a frame, never in a frame with
-- rays. While a look finishes, a new look waits as pending (the newest only), and its rays start the frame after the
-- last step. Held (performance mode, in a fight) stops the runner whatever runs: a look held mid-finish goes on after
-- the fight, before the newest look's rays. ns.SightLandForget drops a finishing look of its zone between two steps.
local fin, finJob
local function FinStep()
    local co, done = fin, finJob
    local t1 = debugprofilestop and debugprofilestop() or 0
    local ok, err = coroutine.resume(co, done)
    local ms = (debugprofilestop and debugprofilestop() or 0) - t1
    done.finMs = done.finMs + ms
    done.finFrames = done.finFrames + 1
    if ms > done.finWorst then done.finWorst = ms end
    if ok and coroutine.status(co) ~= "dead" then return end      -- (a seam: the next step next frame)
    if fin == co then fin, finJob = nil, nil end
    if not ok and ns.Safe then ns.Safe("SightLand Finish", error, err) end
    -- (dev hook) ns.SightLookTimed(job): what the look cost, frame by frame, written down (Lab\SightLandDev.lua)
    if ns.SightLookTimed and not done.into then pcall(ns.SightLookTimed, done) end
end
local function Step(_, elapsed)
    if Held() then
        if pending then job, pending = pending, nil end   -- (the newest look only)
        runner:SetScript("OnUpdate", nil)
        return
    end
    if fin then return FinStep() end
    if not job then
        if pending then
            job, pending = pending, nil
        else
            runner:SetScript("OnUpdate", nil)
            return
        end
    end
    local budget = BUDGET_MIN
    if elapsed and elapsed > 0 and elapsed <= 0.1 then budget = min(BUDGET, max(BUDGET_MIN, elapsed * 1000 * SHARE)) end
    if job.into and job.into.budget then budget = job.into.budget end   -- (Lab only: a pretended look, staged at once)
    local t0 = debugprofilestop and debugprofilestop() or 0
    while job.ray <= job.rays do
        local ok, err = pcall(Ray, job, (job.ray - 1) / job.rays * 2 * pi)
        if not ok then
            job = nil
            if ns.Safe then ns.Safe("SightLand Ray", error, err) end
            return
        end
        job.ray = job.ray + 1
        if debugprofilestop and debugprofilestop() - t0 > budget then break end
    end
    local ms = (debugprofilestop and debugprofilestop() or 0) - t0
    job.ms = (job.ms or 0) + ms
    job.frames = (job.frames or 0) + 1
    if ms > (job.worst or 0) then job.worst = ms end
    if job.ray > job.rays then
        -- (the rays done: Finish starts on the next frame)
        local done = job
        job = nil
        done.lastMs = ms
        done.finMs, done.finFrames, done.finWorst = 0, 0, 0
        fin, finJob = coroutine.create(Finish), done
    end
end

local lastMap, lastJob
local function Start(mapID, u, v, f, taxi, into)
    local t0 = debugprofilestop and debugprofilestop() or 0
    local fresh
    if lastMap ~= mapID then
        fresh = true
        -- (only the zone you are in keeps its ground unpacked: a flight over five zones keeps one)
        for k in pairs(grounds) do if k ~= mapID then grounds[k] = nil end end
        for k in pairs(covers) do if k ~= mapID then covers[k] = nil end end
        lastMap = mapID
    end
    local g = Ground(mapID)
    local wide, tall = Size(mapID)
    if not (g and wide) then return false end
    local o = {}
    for k, v0 in pairs(Cfg()) do o[k] = v0 end
    -- (the haze: no reach, not even a tower's, past FOG % of the fog where you stand)
    local fog = (o.fog or 0) > 0 and Fog(mapID, u, v)
    if fog then
        local cap = fog * o.fog / 100
        -- (a painter's tower past the cap, its top in sight: seen to HAZED % of the haze, drawn alone: FarDraw)
        o.hazedYards = (o.hazed or 0) > o.fog and min(o.tall, fog * o.hazed / 100) or nil
        o.far, o.tall, o.near = min(o.far, cap), min(o.tall, cap), min(o.near, cap)
        o.fogYards = floor(fog + 0.5)
    end
    local X, Y = u * wide, v * tall
    local sol = Solid(mapID)
    local h0 = GroundAt(sol, g, X, Y, wide, tall)
    if not h0 then return false end
    local j = { map = mapID, X = X, Y = Y, h0 = h0, e = h0 + o.eye + (taxi and 80 or 0), f = (not taxi) and f or nil,
                taxi = taxi, wide = wide, tall = tall, g = g, c = Cover(mapID), s = sol, o = o, ray = 1,
                rays = max(16, min(360, floor(o.rays))), hits = {}, tries = {}, firm = {}, dist = {} }
    j.startMs, j.fresh = (debugprofilestop and debugprofilestop() or 0) - t0, fresh
    j.into = into      -- (Lab only, the bench's pretended land: Finish; nil at every look of the walk)
    if Held() then
        job, pending = j, nil      -- (performance mode, in a fight: the newest look waits for the fight's end)
    elseif job or fin then pending = j else job = j end   -- (a look's rays or its Finish running: this one waits)
    if not runner then runner = CreateFrame("Frame") end
    runner:SetScript("OnUpdate", Step)
    lastJob = j
    return true
end

-- Pencil.lua, twice a second: a new look when you step into a new 1/96 of the map or turn far enough. False: no
-- ground here to look over (off the ground grid): nothing is seen this tick, and the next tick tries again (Pencil.lua
-- does not fall back to the old sight; it ignores the answer).
local lastCell, lastFacing
function ns.SightLandWalk(mapID, u, v, w, h, taxi)
    local o = Cfg()
    local ok, f = pcall(GetPlayerFacing)
    f = ok and f or nil
    local cell = mapID .. ":" .. floor(u * FW) .. ":" .. floor(v * FH) .. (taxi and "t" or "")
    local turned = f and lastFacing and abs((f - lastFacing + pi) % (2 * pi) - pi) > rad(o.turn)
    if cell == lastCell and not turned then return true end
    lastCell, lastFacing = cell, f
    local started = Start(mapID, u, v, f, taxi)
    if not started then lastCell = nil end
    return started
end

-- the next walk's look is taken whatever (the bench's sliders, a test)
function ns.SightLandAgain() lastCell = nil end

-- Pencil.lua's LayBack: how long a newly seen square takes to come in (nil: the pencil's own second)
function ns.SightLandFade(mapID, sq)
    return fadeOf[FadeKey(mapID, sq)]
end

-- Pencil.lua's LayBack: the ground laid back in part over squares seen only faintly, and the square of grace round
-- them. hide: the squares laid back whole. Returns { [cover alpha] = { [square] = 1 } }, four steps, or nil.
local GRACE_POINT = 0.85   -- (the ground laid back this much round a tall thing seen alone)
function ns.SightLandFaint(mapID, hide)
    if not ns.SightLandOn(mapID) then return nil end
    -- (the bench's "every zone as if": the pretended looks' own record, Lab\LandPretend.lua's All("look"); none for
    -- this map (never found, all found, no walk here): no faint land, as it was before pretended looks)
    local pretend = ns.LandPretend and ns.LandPretend.On() and (ns.LandPretend.All("look") or NONE)
    local rec
    if pretend then rec = pretend[mapID] else rec = Rec(mapID) end
    if not (rec and rec.s and next(rec.s)) then return nil end
    local seen, off = pretend and (rec.seen or NONE) or ns.SightLandSeenRec(mapID), Outside(mapID)
    local cover, grace = {}, {}
    local points = rec.p or {}
    for sq, f in pairs(rec.s) do
        local a = 1 - f / 100
        local point = points[sq]
        if not hide[sq] and not off[sq] then
            if a >= 0.1 then cover[sq] = a end
            -- (its square of grace, unseen land beside it; round a tall thing seen alone, almost bare parchment, so
            -- only a soft spot round the drawing shows. A square of grace takes its CLEAREST seen neighbour, a firm one
            -- counting as clear: with the faintest, a far look seen later laid the ground back over land beside what
            -- you had just seen well, and took it off again at the next look, a strip blinking in and out. The user,
            -- 6 Dec: "Strip over southshore. Blinks in and out"; the trace: 13,9 2>1, then 1>2 the next second)
            local ga = point and max(a, GRACE_POINT) or (a >= 0.1 and a or 0)
            local c, r = (sq - 1) % GW, floor((sq - 1) / GW)
            for rr = max(0, r - 1), min(GH - 1, r + 1) do
                for cc = max(0, c - 1), min(GW - 1, c + 1) do
                    local j = rr * GW + cc + 1
                    if j ~= sq and not hide[j] and not rec.s[j] and not seen[j] and not off[j] then
                        grace[j] = min(grace[j] or 1, ga)
                    end
                end
            end
        end
    end
    for j, a in pairs(grace) do
        if a >= 0.1 then cover[j] = a end
    end
    local out
    for sq, a in pairs(cover) do
        local best, lv = 9, nil
        for _, l in ipairs(LEVELS) do
            if abs(l - a) < best then best, lv = abs(l - a), l end
        end
        out = out or {}
        out[lv] = out[lv] or {}
        out[lv][sq] = 1
    end
    return out
end

-- For As told and the rest: how firmly this character has seen the land at x, y (0..1), or nil
function ns.SightLandSeen(mapID, x, y)
    if not (x and y) or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    local sq = min(GH - 1, floor(y * GH)) * GW + min(GW - 1, floor(x * GW)) + 1
    -- (the test bench's "every zone as if": what the pencil was handed in memory, Lab\LandPretend.lua)
    local pretend = ns.LandPretend and ns.LandPretend.All("seen")
    if pretend then return pretend[mapID] and pretend[mapID][sq] and 1 or nil end
    if ns.SightLandOn(mapID) then
        -- (where this sight runs: what the pencil sketches now, and how firmly)
        local rec = Rec(mapID)
        local seen = rec and rec.seen
        if seen and seen[sq] then return (rec.s[sq] or 100) / 100 end
        return nil   -- (its own looks only: 2026-11-28)
    end
    -- (elsewhere, the pencil off or no ground: the old sight's record, whole)
    local shipped = WaymarkCharDB and WaymarkCharDB.pencilSeen and WaymarkCharDB.pencilSeen[mapID]
    if shipped and shipped[sq] then return 1 end
    return nil
end

-- a place's thing seen from afar: "far" (its own lines alone on the parchment), "sketched" (the land round it is), nil
function ns.SightLandThing(mapID, id)
    local rec = Rec(mapID)
    if rec and not rec.t[id] and rec.far and rec.far[id] then return "far" end   -- (past the haze: its drawing alone)
    if not (rec and rec.t[id]) then return nil end
    for _, t in ipairs(Tall(mapID)) do
        if t.id == id then
            local f = ns.SightLandSeen(mapID, t.u, t.v)
            return (f and f >= 0.5) and "sketched" or "far"
        end
    end
    return "far"
end

-- Far towers (7 Dec; the user's pick of five looks, "E, fading foot": mockups\sight\tower-in-haze.jpg). A painter's tower
-- whose top was in sight past the haze's cap (rec.far, Finish) is drawn alone on the parchment: only the painter's own
-- lines, in lead, breaking up in the paper's tooth toward the foot, the battlements whole. One texture a tower from one
-- atlas (Media\Pencil\SightFarTowers.blp: lead, the lines in its alpha, the tooth baked in), BLEND at FAR_ALPHA, no mask,
-- on the pencil's own frame over the unexplored ground and under the walked paint. Once the sketch holds the whole
-- drawing (every square of it that counts seen as land or a point: FarOnSketch), it fades out over FAR_FADE seconds
-- while the pencil's soft spot comes in over four; until then it stays over the part sketched, the same lines in register. A told place's sign As told lays on it (ns.ToldSignLaid): nothing drawn here.
-- Laid again only when the pencil lays the map (a hook on ns.PencilRefresh) or a look ends; the only per-frame work
-- is the fade while it eases. (dev hook) ns.SightFarTestOn(): the bench's "Far towers: as if seen from afar" (Lab\
-- SightLandDev.lua, in memory only): every drawing of the shown zone not on seen land.
local FAR_ALPHA, FAR_FADE = 0.62, 1.0
local FAR_FILE = ns.MEDIA .. "Pencil\\SightFarTowers"     -- (as Pencil.lua's own DIR)
local function FarTest() return ns.SightFarTestOn and ns.SightFarTestOn() and true or false end
local farTex, farState = {}, {}     -- [map .. ":" .. id] = texture; = { p (0..1 the ease's progress), to (0 or 1) }
local farRunner, farLaid, farSigns = nil, nil, {}

-- the signs of ns.PaintedSigns[map] that lie on a drawing's whole box (their numbers), worked out once
local function FarSigns(mapID, id, e)
    local key = mapID .. ":" .. id
    local s = farSigns[key]
    if not s then
        s = {}
        local list = ns.PaintedSigns and ns.PaintedSigns[mapID]
        for k = 3, #(list or {}) do
            local g = list[k]
            if type(g) == "table" and g[2] and g[2] < e.bx1 and g[4] > e.bx0 and g[3] < e.by1 and g[5] > e.by0 then s[#s + 1] = k - 2 end
        end
        farSigns[key] = s
    end
    return s
end

local function Ease(p) return p * p * (3 - 2 * p) end

local function FarTick(_, dt)
    local busy = false
    for key, st in pairs(farState) do
        if st.p ~= st.to then
            st.p = st.to > st.p and min(st.to, st.p + dt / FAR_FADE) or max(st.to, st.p - dt / FAR_FADE)
            local t = farTex[key]
            if t then
                t:SetAlpha(FAR_ALPHA * Ease(st.p))
                if st.p <= 0 then t:Hide() end
            end
            if st.p ~= st.to then busy = true end
        end
    end
    if not busy and farRunner then farRunner:SetScript("OnUpdate", nil) end
end

-- the squares of a drawing that count: its foot's (e.sq) and each square its whole box covers by a quarter or more. A
-- square the box only grazes (under a quarter: Stonewatch Keep's box reaches 2% into the square west of its own) holds
-- none of its lines. The foot counts alone, not its row or column across the box (Stonewatch Keep's foot lies on the
-- box's bottom edge, 8% into the row below: that row's other square is grazed only).
local GRAZE = 0.25
local function FarSquares(e)
    local fc, fr = (e.sq - 1) % GW, floor((e.sq - 1) / GW)
    local c0, c1 = max(0, floor(e.bx0 * GW + GRAZE)), min(GW - 1, floor(e.bx1 * GW - GRAZE))
    local r0, r1 = max(0, floor(e.by0 * GH + GRAZE)), min(GH - 1, floor(e.by1 * GH - GRAZE))
    if c0 > c1 then c0, c1 = fc, fc end   -- (a box under half a square wide across a line: its foot's column)
    if r0 > r1 then r0, r1 = fr, fr end
    local out = { e.sq }
    for r = r0, r1 do
        for c = c0, c1 do
            local i = r * GW + c + 1
            if i ~= e.sq then out[#out + 1] = i end
        end
    end
    return out
end

-- the pencil's sketch lays the painter's whole drawing: EVERY square of it that counts (FarSquares) is in the seen set
-- (seen land or a point). The far drawing and the sketch are the same lines in register, so a far drawing over a partly
-- sketched tower only firms its lines; it goes only when the sketch holds the whole of it. (Until 7 Dec one seen square
-- in or beside the box hid it, for the sketch's one-square spill: that hid the tower whenever seen land came near it,
-- and the spill from a faint square shows next to nothing. Westfall, Sentinel Hill from the junction south of it,
-- 7 Dec: the tower plain in the world, the map's land ending at its foot)
local function FarOnSketch(seen, e)
    for _, sq in ipairs(FarSquares(e)) do
        if not seen[sq] then return false end
    end
    return true
end

-- what to show on the shown map: { [id] = entry }, or nil when nothing of this runs
local function FarWanted(mapID)
    if not (mapID and ns.SightLandOn(mapID) and Cfg().things ~= false) then return nil end
    local list = ns.SightFarTowers and ns.SightFarTowers[mapID]
    if not list then return nil end
    local rec = Rec(mapID)
    local seen = rec and rec.seen or {}
    -- (the bench's "every zone as if", Lab\LandPretend.lua: the pencil sketches the pretended set, so that is the land
    -- judged here; the real far record draws nothing meanwhile, only the bench's own switch does)
    local pretend = ns.LandPretend and ns.LandPretend.All("seen")
    if pretend then
        seen = pretend[mapID] or {}
        -- (and the far towers the pretended looks recorded, All("look"); none: no far tower, as before)
        local look = ns.LandPretend.All("look")
        rec = look and look[mapID] or nil
    end
    local want = {}
    for k = 1, #list - 14, 15 do
        local id = list[k]
        local e = FarOf(mapID, id)
        local show
        if e and not FarOnSketch(seen, e) then
            if FarTest() then show = true
            -- (recorded far, and seen later as a point or as land inside the cap: kept until the sketch holds the whole
            -- drawing, or a 2 x 2 box whose top row is not seen loses its battlements)
            else show = rec and rec.far and rec.far[id] end
        end
        if show and ns.ToldSignLaid then
            for _, at in ipairs(FarSigns(mapID, id, e)) do
                if ns.ToldSignLaid(mapID, at) then show = false break end
            end
        end
        if show then want[id] = e end
    end
    return want
end

function ns.SightFarRefresh()
    local host = ns.PencilHostFrame and ns.PencilHostFrame()
    if not host then return end
    local map = BattlefieldMapFrame
    local mapID = host:IsShown() and map and map.GetMapID and map:GetMapID() or nil
    local want = mapID and FarWanted(mapID) or nil
    local W, H = host:GetWidth(), host:GetHeight()
    local laid = (want and mapID or "-") .. ":" .. floor((W or 0) + 0.5)
    local snap = farLaid ~= laid          -- (another map, another size, or the switch: at once, no fade)
    farLaid = laid
    local prefix = mapID and (mapID .. ":") or "-"
    local fading, retint = false, false
    for key, st in pairs(farState) do
        local id = key:sub(1, #prefix) == prefix and key:sub(#prefix + 1) or nil
        if not (want and id and want[id]) then
            if snap or not id then
                st.p, st.to = 0, 0
                if farTex[key] then farTex[key]:Hide() end
            elseif st.to ~= 0 then
                st.to = 0
                fading = true
            end
        end
    end
    for id, e in pairs(want or {}) do
        local key = prefix .. id
        local t = farTex[key]
        if not t then
            t = host:CreateTexture(nil, "OVERLAY", nil, -1)
            t:SetTexture(FAR_FILE, nil, nil, "LINEAR")
            t:SetBlendMode("BLEND")
            t:SetVertexColor(1, 1, 1)
            if t.SetSnapToPixelGrid then
                t:SetSnapToPixelGrid(false)
                t:SetTexelSnappingBias(0)
            end
            t:SetTexCoord(e.u0, e.u1, e.v0, e.v1)
            farTex[key] = t
        end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", host, "TOPLEFT", e.x0 * W, -e.y0 * H)
        t:SetSize((e.x1 - e.x0) * W, (e.y1 - e.y0) * H)
        local st = farState[key]
        if not st then
            st = { p = 0, to = 0 }
            farState[key] = st
        end
        if st.to ~= 1 then retint = true end   -- (new, or shown again after it went)
        st.to = 1
        if snap then st.p = 1 end
        if st.p ~= st.to then fading = true end
        t:SetAlpha(FAR_ALPHA * Ease(st.p))
        t:Show()
    end
    if fading then
        farRunner = farRunner or CreateFrame("Frame")
        farRunner:SetScript("OnUpdate", FarTick)
    end
    -- (a drawing laid new stands in its plain colour until MapHour's next tick: at night a light flash. This runs after
    -- PencilRefresh's own retint, so the hour's tint once more, only when one came in; never per frame)
    if retint and ns.UpdateMapHour then ns.UpdateMapHour() end
end

ns.SightFarOf = FarOf                -- (tools\sight_dry_run.lua)
ns.SightFarWanted = FarWanted
ns.SightFarSquares = FarSquares      -- (tools\sight_dry_run.lua, tools\sight_far_proof.py's replay)

if ns.PencilRefresh and hooksecurefunc then
    hooksecurefunc(ns, "PencilRefresh", function() ns.Safe("SightLand far towers", ns.SightFarRefresh) end)
end

-- this zone's sight (this file's record only, emptied: the old sight's record is never touched). The pencil's Forget
-- and Blank sheet (/pencil forget, blank), so a forgotten zone's seen land goes and a blank sheet is blank. A look in
-- flight or waiting for this zone is dropped, so it cannot put its squares back when it finishes. The empty record is
-- marked carried, so the old seen land is never carried in after it; none is made where the sight is not on and the
-- zone has no record (a character whose pencil is off gets none).
local function Forget(mapID)
    if job and job.map == mapID then job = nil end
    if pending and pending.map == mapID then pending = nil end
    if finJob and finJob.map == mapID then fin, finJob = nil, nil end   -- (a look between Finish's steps: nothing more of it)
    lastCell = nil
    if WaymarkCharDB and ((WaymarkCharDB.sightLand and WaymarkCharDB.sightLand[mapID]) or ns.SightLandOn(mapID)) then
        WaymarkCharDB.sightLand = WaymarkCharDB.sightLand or {}
        WaymarkCharDB.sightLand[mapID] = { s = {}, t = {}, seen = {}, seenV = 2, carried = 1 }
    end
    if ns.PencilSightAdd then ns.PencilSightAdd(mapID, nil, true) end
end
ns.SightLandForget = Forget

if CreateFrame then
    local events = CreateFrame("Frame")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:SetScript("OnEvent", function()
        if (job or pending or fin) and runner then
            runner:SetScript("OnUpdate", Step)      -- (the fight is over: the look that waited runs)
        end
    end)
end

-- (dev hook) What the dev copy's tail reads of this file (Lab\SightLandDev.lua: /sightland, the capture, the trace);
-- nothing that ships uses it
ns.SightLandInner = {
    Rec = Rec, Start = Start, Outside = Outside, LEVELS = LEVELS, GW = GW, GH = GH, FW = FW, FH = FH,
    LastJob = function() return lastJob end,
    -- (the bench's pretended land: is any look running or waiting; is this job still to run or running)
    Busy = function() return (job or pending or fin) and true or false end,
    Has = function(j) return j ~= nil and (j == job or j == pending or j == finJob) end,
    LastLook = function() return lastLook end,
    SetCell = function(cell, facing) lastCell, lastFacing = cell, facing end,     -- (a capture: the walk's next look waits)
    FarRelay = function() farLaid = nil ns.SightFarRefresh() end,                -- (the bench's far towers switched)
}


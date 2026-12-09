local _, ns = ...

-- Directions as a giver tells them (quest marks, the Lab; no build has this file). No game calls: the tools run it
-- over every quest (tools/told_every_quest.lua --tell).
--
-- The user, 27 Nov, sketching Darkshore's Tower of Althalaxx with the quill: "Go north, cross the bridge, tower to
-- the east ... plus the tower IF tower area not explored on map yet", and then: "it should be a natural way to
-- explain directions, but needs to be checked against quest text and location ... 'Head off North, follow the road
-- until the bridge, once across, look east' ... We need to place 3000 of them ... its not always 2 arrows and a
-- tower, its about the idea, not the spesifics".
--
-- So a way over the land's net (ToldWay.lua; the land job's net, desk/notes/told-land.md "For the pen") is told
-- the way a person tells it: in a few stretches, each one thing to do and the thing that ends it.
--   A stretch is legs of one kind going one way: along a road ("follow the road"), over open ground ("head north"),
--   down a pass. It ends where a person would say something next: a bridge (said as a moment between two stretches:
--   "to the bridge; once across, ..."; the net marks the legs either side of a bridge knot as bridge legs, the
--   crossing is the knot), a real turn, where the road is left for open ground, a gate. Short bits (under STRETCH yards) join a neighbour;
--   the turns among the giver's own streets are not told ("head north" is said of the way out of town).
--   What ends a stretch is named when the land names it: a place the way reaches or passes (the net's place
--   knots), a bridge, "the fork", the border of the next zone. The last stretch is told as where the place lies:
--   close by, "look east"; further, "head east to it".
-- The quest's words are checked against it: the winds the giver says ("northwest of here") against where the place
-- really lies from the giver, and the places the giver names that the way passes (they are said first).
--
-- ns.ToldTell.Tell(net, way, ctx) -> { stretches, text, flags }
--   ctx = { from = the giver's place's name or nil, to = the quest's place's name or nil, words = the quest's text }
--   stretch = { kind = "road" | "path" | "pass", wind, yards, first, last (knot numbers; last nil: the mark), leg0,
--               leg1 (the way's legs it covers, 1-based, a tail as #legs + 1), name, past, cross (it ends at a
--               bridge: the next is "once across") }
--   text   = the sentence, in plain words (mockups/voice-sheet.md: info is plain)
--   flags  = what disagrees: "words say north, the land says south-west"
local T = {}
ns.ToldTell = T

T.STRETCH = 120      -- yards: a stretch shorter than this is said with its neighbour
T.TOWN = 320         -- yards: what lies this near the giver is the giver's own streets, not told
T.TURN = 50          -- degrees: a turn this sharp is said
T.NEAR = 450         -- yards: a mark this near the last stretch's start is "look east", not "head east to it"
T.PAST = 90          -- yards: a place the way runs this near is passed
T.SAY = 4            -- things said at most: a giver says the few that matter, the rest is the road
T.SHORT = 250        -- yards: a way this short, or to the giver's own place, is not told (you can see it)

local WINDS = { "east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east" }
local CLASS = { road = "road", trail = "road", path = "path", bridge = "road", pass = "pass" }

local function Yards(net, ax, ay, bx, by)
    local dx, dy = (bx - ax) * net.yards, (by - ay) * net.yards / 1.5
    return math.sqrt(dx * dx + dy * dy)
end
-- the wind of a step on the map (x east, y south), one of eight
local function Wind(net, dx, dy)
    local a = math.atan2(dy / 1.5, dx)
    return WINDS[(math.floor(a / (math.pi / 4) + 0.5) % 8) + 1]
end
T.Wind = Wind
local function Angle(net, dx, dy) return math.atan2(dy / 1.5, dx) end
local function Turn(a, b) return math.abs((b - a + math.pi) % (2 * math.pi) - math.pi) end
-- a name without its "the", to match one way of writing it with another
local function Bare(n) return n and n:lower():gsub("^the ", "") or "" end

-- the way's legs as walked: { a, b (knots; b nil at the mark), kind, pts (flat, walking order), yards }
local function Walked(net, way)
    local W = ns.ToldWay
    local out = {}
    local function Add(leg, back, upTo)
        local f = W.LegPoints(net, leg)
        local pts = {}
        for k = 1, #f - 1, 2 do pts[#pts + 1] = { f[k], f[k + 1] } end
        if back then
            local r = {}
            for k = #pts, 1, -1 do r[#r + 1] = pts[k] end
            pts = r
        end
        local l = net.legs[leg]
        local a, b = back and l[2] or l[1], back and l[1] or l[2]
        local yards = W.LegLen(net, leg)
        if upTo then
            -- (a part of a leg: cut at that share of its length)
            local total, run = 0, 0
            for k = 2, #pts do total = total + Yards(net, pts[k - 1][1], pts[k - 1][2], pts[k][1], pts[k][2]) end
            local want, cut = total * upTo, { pts[1] }
            for k = 2, #pts do
                local seg = Yards(net, pts[k - 1][1], pts[k - 1][2], pts[k][1], pts[k][2])
                if run + seg >= want then
                    local u = seg > 0 and (want - run) / seg or 0
                    cut[#cut + 1] = { pts[k - 1][1] + (pts[k][1] - pts[k - 1][1]) * u, pts[k - 1][2] + (pts[k][2] - pts[k - 1][2]) * u }
                    break
                end
                cut[#cut + 1] = pts[k]
                run = run + seg
            end
            pts, b, yards = cut, nil, yards * upTo
        end
        out[#out + 1] = { a = a, b = b, kind = CLASS[l[5] or "path"] or "path", pts = pts, yards = yards, leg = #out + 1 }
    end
    for k, leg in ipairs(way.legs) do Add(leg, way.rev[k]) end
    if way.tail then
        local l = net.legs[way.tail.leg]
        Add(way.tail.leg, l[1] ~= way.tail.from, way.tail.t)
    end
    return out
end

-- a run of points' heading over its first or last stretch of about `yards`
local function Heading(net, pts, fromEnd, yards)
    local n = #pts
    if n < 2 then return 0 end
    local i0, run = fromEnd and n or 1, 0
    local d = fromEnd and -1 or 1
    local j = i0
    while j + d >= 1 and j + d <= n and run < yards do
        run = run + Yards(net, pts[j][1], pts[j][2], pts[j + d][1], pts[j + d][2])
        j = j + d
    end
    local a, b = pts[fromEnd and j or i0], pts[fromEnd and i0 or j]
    return Angle(net, b[1] - a[1], b[2] - a[2]), Wind(net, b[1] - a[1], b[2] - a[2])
end

function T.Tell(net, way, ctx)
    ctx = ctx or {}
    if not (net and way and ns.ToldWay) then return nil end
    if (way.len or 0) < T.SHORT or (ctx.to and ctx.from and Bare(ctx.to) == Bare(ctx.from)) then return nil end
    local legs = Walked(net, way)
    if #legs == 0 then return nil end
    local gx, gy = legs[1].pts[1][1], legs[1].pts[1][2]
    local last = legs[#legs].pts[#legs[#legs].pts]
    local mx, my = last[1], last[2]
    -- (where each leg starts, and whether it is still among the giver's streets)
    local function Far(p) return Yards(net, gx, gy, p[1], p[2]) end
    -- 1. stretches: a new one where the kind changes, at a bridge, or where the way turns hard
    local st = {}
    for k, l in ipairs(legs) do
        local cur = st[#st]
        local inA = cur and Heading(net, cur.pts, true, 150)
        local outA = Heading(net, l.pts, false, 150)
        local knot = net.knots[l.a]
        local atBridge = cur and knot and knot[4] == "bridge"
        local new = not cur or cur.kind ~= l.kind or atBridge
            or (inA and Turn(inA, outA) > math.rad(T.TURN))
            or (knot and knot[4] == "gate")
        if atBridge then cur.cross = true end
        if new then
            cur = { kind = l.kind, pts = {}, yards = 0, first = l.a, leg0 = k }
            st[#st + 1] = cur
        end
        for i, p in ipairs(l.pts) do
            if not (i == 1 and #cur.pts > 0) then cur.pts[#cur.pts + 1] = p end
        end
        cur.yards = cur.yards + l.yards
        cur.last, cur.leg1 = l.b, k
    end
    -- 2. the giver's own streets are not told: stretches that stay near the giver are dropped from the front
    while #st > 1 and Far(st[1].pts[#st[1].pts]) < T.TOWN and not st[1].cross do table.remove(st, 1) end
    -- 3. short bits join a neighbour, never across a bridge (it is the one thing everyone says)
    local i = 1
    while i <= #st do
        local s = st[i]
        if s.yards < T.STRETCH and #st > 1 then
            local into = (i < #st and not s.cross) and i + 1 or (i > 1 and not st[i - 1].cross and i - 1) or nil
            if into then
                local o = st[into]
                if into > i then
                    for k = 2, #o.pts do s.pts[#s.pts + 1] = o.pts[k] end
                    o.pts, o.first, o.leg0 = s.pts, s.first, s.leg0
                else
                    for k = 2, #s.pts do o.pts[#o.pts + 1] = s.pts[k] end
                    o.last, o.leg1, o.cross = s.last, s.leg1, s.cross
                end
                o.yards = o.yards + s.yards
                table.remove(st, i)
            else
                i = i + 1
            end
        else
            i = i + 1
        end
    end
    -- 3b. a long way is told in a few things: the stretches whose ends matter least go into their neighbours, the
    -- shortest pair first. A place the net names at the end is kept before a bare turn; a bridge is kept last, and
    -- of several bridges the last one stands longest
    local function Weight(k)
        local s = st[k]
        local kn = s.last and net.knots[s.last]
        if s.cross then return 1.5 + k / #st end      -- (the last bridge said before a place; an early one after)
        if kn and kn[4] == "place" and kn[3] ~= "" then return 2 end
        return 1
    end
    -- (two stretches the same kind and the same way, nothing to cross between them: one thing said)
    local function Wd(s) local a, b = s.pts[1], s.pts[#s.pts] return Wind(net, b[1] - a[1], b[2] - a[2]) end
    local function Same()
        local k = 1
        while k < #st do
            local a, b = st[k], st[k + 1]
            if not a.cross and a.kind == b.kind and Wd(a) == Wd(b) then
                for j = 2, #b.pts do a.pts[#a.pts + 1] = b.pts[j] end
                a.yards, a.last, a.leg1, a.cross = a.yards + b.yards, b.last, b.leg1, b.cross
                table.remove(st, k + 1)
            else
                k = k + 1
            end
        end
    end
    Same()
    while #st > T.SAY do
        local best, bw, by
        for k = 1, #st - 1 do
            local w = Weight(k)
            local y = st[k].yards + st[k + 1].yards
            if not best or w < bw or (w == bw and y < by) then best, bw, by = k, w, y end
        end
        local a, b = st[best], st[best + 1]
        for k = 2, #b.pts do a.pts[#a.pts + 1] = b.pts[k] end
        a.yards, a.last, a.leg1, a.cross = a.yards + b.yards, b.last, b.leg1, b.cross
        if a.kind ~= b.kind then a.kind = (a.yards >= b.yards) and a.kind or b.kind end
        table.remove(st, best + 1)
    end
    Same()
    -- 4. each stretch's wind (as a whole), what ends it, and a place it passes
    for k, s in ipairs(st) do
        local a, b = s.pts[1], s.pts[#s.pts]
        s.wind = Wind(net, b[1] - a[1], b[2] - a[2])
        local kn = s.last and net.knots[s.last]
        if not s.last then
            s.name = ctx.to
        elseif kn[4] == "place" and kn[3] ~= "" then
            s.name = kn[3]
        elseif s.cross then
            s.name = "the bridge"
        elseif kn[4] == "gate" and kn[3] ~= "" then
            s.name = kn[3]
            s.gate = true
        elseif kn[4] == "fork" and st[k + 1] then
            s.name = "the fork"      -- (where the way turns at a meeting of ways: "at the fork, turn north")
        end
        -- (a place the stretch passes on its way, named by the net: not where it ends, where the one before ended,
        -- the giver's place or the quest's)
        local before = st[k - 1] and st[k - 1].name
        for _, n in ipairs(net.knots) do
            local nm = n[3] and Bare(n[3])
            if n[4] == "place" and nm ~= "" and nm ~= Bare(s.name) and nm ~= Bare(before) and nm ~= Bare(ctx.from)
                and nm ~= Bare(ctx.to) then
                for j = 2, #s.pts - 1 do
                    if Yards(net, n[1], n[2], s.pts[j][1], s.pts[j][2]) < T.PAST then s.past = n[3] break end
                end
            end
            if s.past then break end
        end
    end
    -- 5. the words: "Head north along the road to the bridge; once across, look east: the Tower of Althalaxx." Two
    -- stretches the same way, nothing said between them, are one thing said: "head north-east, then follow the road"
    local parts = {}
    for k, s in ipairs(st) do
        local p
        local prev = st[k - 1]
        local across = prev and prev.cross
        local a0 = s.pts[1]
        local close = Yards(net, a0[1], a0[2], mx, my) < T.NEAR
        if k == #st and #st > 1 and prev.name and Bare(prev.name) == Bare(ctx.to) then
            p = nil       -- (the one before already reached it: "head south-east to Serpent's Coil", not again)
        elseif k == #st and close and #st > 1 then
            p = ctx.to and ("look " .. s.wind .. ": " .. ctx.to) or ("it lies " .. s.wind)
        elseif prev and prev.name == "the fork" then
            p = (s.kind == "road" and "take the road " or "turn ") .. s.wind
            if s.name then p = p .. " to " .. s.name end
        else
            local same = prev and not prev.cross and not prev.name and prev.wind == s.wind
            local wind = same and "" or (" " .. s.wind)
            p = s.kind == "road" and ("follow the road" .. wind) or s.kind == "pass" and ("take the pass" .. wind)
                or (same and "on over open ground" or ("head" .. wind))
            if s.past then p = p .. ", past " .. s.past end
            if s.name then p = p .. (s.gate and " to the road into " or " to ") .. s.name end
            if same then
                parts[#parts] = parts[#parts] .. ", then " .. p
                p = nil
            end
        end
        if p then
            if across then p = "once across, " .. p end
            parts[#parts + 1] = p
        elseif across and parts[#parts] then
            parts[#parts] = parts[#parts] .. " and cross it"
        end
    end
    if #parts == 0 then return nil end
    local text = table.concat(parts, "; ")
    text = text:sub(1, 1):upper() .. text:sub(2) .. "."
    if ctx.from then text = "From " .. ctx.from .. ", " .. text:sub(1, 1):lower() .. text:sub(2) end
    -- 6. against the quest's own words
    local flags = {}
    local words = (ctx.words or ""):lower():gsub("%-", "")
    local said
    for _, w in ipairs({ "northeast", "northwest", "southeast", "southwest", "north", "south", "east", "west" }) do
        if words:find("%f[%a]" .. w .. "%f[%A]") or words:find("%f[%a]" .. w .. "ern%f[%A]") then said = w break end
    end
    if said then
        local land = Wind(net, mx - gx, my - gy):gsub("%-", "")
        local idx = {}
        for k, w in ipairs(WINDS) do idx[(w:gsub("%-", ""))] = k end
        local d = math.abs(idx[said] - idx[land])
        if d > 4 then d = 8 - d end
        if d >= 2 then flags[#flags + 1] = ("the words say %s, the place lies %s of the giver"):format(said, WINDS[idx[land]]) end
        T.said = said
    end
    return { stretches = st, text = text, flags = flags, yards = way.len }
end

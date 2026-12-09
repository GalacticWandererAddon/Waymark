local _, ns = ...

-- The giver's way (the told map, the Lab; no build has this file). No game calls here: tools/told_way_test.lua runs
-- it outside the game. Part 2 of reports/2026-11-26 The told map, one loop.md. The user, 2026-11-26: "not following
-- the roads, but shaping the arrows to the land, like how they would be told", and "you can't say go south and you
-- draw the arrow across the ocean ... Obviously, the question giver means cross the bridge first".
--
-- A net (one a zone, baked by the land job; Westfall by hand once, now tools/told_net_hand.lua for the checks):
--   { yards = the map's width in yards,
--     knots = { { x, y, name }, ... }          0-1 of the map: named places, towns, bridges, fords, gates
--     legs  = { { a, b, bends }, ... } }       two knots, and up to three bend points { x, y, x, y, ... }
-- A way is the shortest run of legs from the knot by the giver to the told mark: { from, to, legs = { leg, ... },
-- rev = { true where a leg is walked b to a }, tail = { leg, from, t } (part of a last leg, when the mark lies
-- along a leg and not at a knot), len (yards) }. Found once, when you are told, and kept: it never follows you.
-- Fails safe: no net, the giver or the mark further than FAR yards from the net, or no run of legs: nil, no way.

local W = {}
ns.ToldWay = W
W.FAR = 300          -- yards: an end further than this from the net has no way
W.ALONG = 150        -- yards: a place this near a way goes with it
W.CAP = 24           -- legs on a map; past it only the leading quest's way
-- (a giver sends you by the road: a leg over open ground counts this much longer when the way is found. The land's
-- net marks each leg's kind; this file had ignored it, and Crown of the Earth went from Ban'ethil's bridge over the
-- hill, not along the road to its bend and north. The user, 28 Nov: "cut north at the roads bend")
W.OPEN = 1.6
local COST = { path = W.OPEN }

local function Yards(net, ax, ay, bx, by)
    local dx, dy = (bx - ax) * net.yards, (by - ay) * net.yards / 1.5   -- (a map is half again as wide as it is high)
    return math.sqrt(dx * dx + dy * dy)
end

-- a leg's points, a to b: { x, y, x, y, ... }
local function LegPoints(net, i)
    local leg = net.legs[i]
    local a, b = net.knots[leg[1]], net.knots[leg[2]]
    local p = { a[1], a[2] }
    for _, v in ipairs(leg[3] or {}) do p[#p + 1] = v end
    p[#p + 1] = b[1]
    p[#p + 1] = b[2]
    return p
end
W.LegPoints = LegPoints

local function LegLen(net, i)
    local leg = net.legs[i]
    if leg.len then return leg.len end
    -- (the land job's legs carry their length on foot, fourth: a winding path is longer than its points)
    if type(leg[4]) == "number" and leg[4] > 0 then
        leg.len = leg[4]
        return leg.len
    end
    local p, len = LegPoints(net, i), 0
    for k = 1, #p - 3, 2 do len = len + Yards(net, p[k], p[k + 1], p[k + 2], p[k + 3]) end
    leg.len = len
    return len
end
W.LegLen = LegLen

-- the nearest point of a leg to a spot: yards off, and how far along it (0 at a, 1 at b)
local function Foot(net, i, x, y)
    local p, total = LegPoints(net, i), LegLen(net, i)
    local best, bestT, run = math.huge, 0, 0
    for k = 1, #p - 3, 2 do
        local ax, ay, bx, by = p[k], p[k + 1], p[k + 2], p[k + 3]
        local seg = Yards(net, ax, ay, bx, by)
        local t = 0
        if seg > 0 then
            local ux, uy = (bx - ax) * net.yards, (by - ay) * net.yards / 1.5
            local vx, vy = (x - ax) * net.yards, (y - ay) * net.yards / 1.5
            t = math.max(0, math.min(1, (ux * vx + uy * vy) / (seg * seg)))
        end
        local d = Yards(net, x, y, ax + (bx - ax) * t, ay + (by - ay) * t)
        if d < best then best, bestT = d, total > 0 and (run + seg * t) / total or 0 end
        run = run + seg
    end
    return best, bestT
end

local function NearKnot(net, x, y)
    local best, at = math.huge, nil
    for k, n in ipairs(net.knots) do
        local d = Yards(net, x, y, n[1], n[2])
        if d < best then best, at = d, k end
    end
    return at, best
end

-- the length of the shortest run of legs from a knot to every other, and the leg each was reached by
local function Runs(net, from)
    local cost, via, open = { [from] = 0 }, {}, { [from] = true }
    while next(open) do
        local at, least
        for k in pairs(open) do
            if not least or cost[k] < least then at, least = k, cost[k] end
        end
        open[at] = nil
        for i, leg in ipairs(net.legs) do
            local to = (leg[1] == at and leg[2]) or (leg[2] == at and leg[1]) or nil
            if to then
                local c = least + LegLen(net, i) * (COST[leg[5]] or 1)
                if not cost[to] or c < cost[to] - 1e-9 then
                    cost[to], via[to], open[to] = c, i, true
                end
            end
        end
    end
    return cost, via
end

function W.Find(net, ax, ay, bx, by)
    if not (net and net.knots and net.legs and ax and ay and bx and by) then return nil end
    local from, off = NearKnot(net, ax, ay)
    if not from or off > W.FAR then return nil end
    -- (the mark: the nearest leg, and where along it)
    local leg, legOff, legT
    for i = 1, #net.legs do
        local d, t = Foot(net, i, bx, by)
        if not legOff or d < legOff then leg, legOff, legT = i, d, t end
    end
    if not leg or legOff > W.FAR then return nil end
    local cost, via = Runs(net, from)
    local a, b, len = net.legs[leg][1], net.legs[leg][2], LegLen(net, leg)
    local viaA = cost[a] and (cost[a] + legT * len)
    local viaB = cost[b] and (cost[b] + (1 - legT) * len)
    if not (viaA or viaB) then return nil end
    local last, tail, total
    if viaA and (not viaB or viaA <= viaB) then
        last, tail, total = a, { leg = leg, from = a, t = legT }, viaA
    else
        last, tail, total = b, { leg = leg, from = b, t = 1 - legT }, viaB
    end
    local legs, rev, at = {}, {}, last
    while at ~= from do
        local i = via[at]
        if not i then return nil end
        table.insert(legs, 1, i)
        local l = net.legs[i]
        table.insert(rev, 1, l[2] ~= at)      -- (walked b to a when it ends at a)
        at = (l[1] == at) and l[2] or l[1]
    end
    -- (a mark a few steps from a knot is that knot: whole legs only)
    if tail.t * len < 25 then
        tail = nil
    elseif (1 - tail.t) * len < 25 then
        legs[#legs + 1] = leg
        rev[#rev + 1] = tail.from ~= a
        last = (tail.from == a) and b or a
        tail = nil
    end
    if #legs == 0 and not tail then return nil end   -- (the mark is where the giver stands)
    return { from = from, to = last, legs = legs, rev = rev, tail = tail, len = total }
end

-- a way's points in walking order, for drawing: { x, y, x, y, ... }
function W.Points(net, way)
    local out = {}
    local function Add(p, back, upTo)
        local n = #p / 2
        local list = {}
        for k = 1, n do
            local j = back and (n - k + 1) or k
            list[#list + 1] = { p[j * 2 - 1], p[j * 2] }
        end
        if upTo then
            -- (cut at a share of the leg's length)
            local function Len(u, v) return math.sqrt((v[1] - u[1]) ^ 2 + ((v[2] - u[2]) / 1.5) ^ 2) end
            local total = 0
            for k = 1, #list - 1 do total = total + Len(list[k], list[k + 1]) end
            local want, run, cut = total * upTo, 0, { list[1] }
            for k = 1, #list - 1 do
                local seg = Len(list[k], list[k + 1])
                if run + seg >= want then
                    local t = seg > 0 and (want - run) / seg or 0
                    cut[#cut + 1] = { list[k][1] + (list[k + 1][1] - list[k][1]) * t, list[k][2] + (list[k + 1][2] - list[k][2]) * t }
                    break
                end
                cut[#cut + 1] = list[k + 1]
                run = run + seg
            end
            list = cut
        end
        for k, pt in ipairs(list) do
            if not (k == 1 and #out > 0) then
                out[#out + 1] = pt[1]
                out[#out + 1] = pt[2]
            end
        end
    end
    for n, i in ipairs(way.legs) do Add(LegPoints(net, i), way.rev[n]) end
    if way.tail then
        local l = net.legs[way.tail.leg]
        Add(LegPoints(net, way.tail.leg), l[1] ~= way.tail.from, way.tail.t)
    end
    return out
end

-- The tree: every way's legs as one set, each leg once. { legs = { [leg] = how many ways }, tails = { [leg ..
-- ":" .. from] = { leg, from, t (the longest) } }, count }
function W.Tree(ways)
    local tree = { legs = {}, tails = {}, count = 0 }
    for _, way in pairs(ways) do
        for _, i in ipairs(way.legs) do
            if not tree.legs[i] then tree.count = tree.count + 1 end
            tree.legs[i] = (tree.legs[i] or 0) + 1
        end
    end
    for _, way in pairs(ways) do
        local t = way.tail
        if t and not tree.legs[t.leg] then
            local key = t.leg .. ":" .. t.from
            local was = tree.tails[key]
            if not was then
                tree.tails[key] = { leg = t.leg, from = t.from, t = t.t }
                tree.count = tree.count + 1
            elseif t.t > was.t then
                was.t = t.t
            end
        end
    end
    return tree
end

-- does a spot go with a way: within ALONG yards of it
function W.Along(net, way, x, y, yards)
    yards = yards or W.ALONG
    for _, i in ipairs(way.legs) do
        if Foot(net, i, x, y) <= yards then return true end
    end
    if way.tail then
        local d, t = Foot(net, way.tail.leg, x, y)
        local l = net.legs[way.tail.leg]
        if l[1] ~= way.tail.from then t = 1 - t end
        if d <= yards and t <= way.tail.t + 0.05 then return true end
    end
    return false
end

-- do two ways go together: they share half the legs of the shorter
function W.Shares(a, b)
    if #a.legs == 0 or #b.legs == 0 then return false end
    local has, n = {}, 0
    for _, i in ipairs(a.legs) do has[i] = true end
    for _, i in ipairs(b.legs) do if has[i] then n = n + 1 end end
    return n * 2 >= math.min(#a.legs, #b.legs)
end

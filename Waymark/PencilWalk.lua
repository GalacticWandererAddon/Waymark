local _, ns = ...

-- The pencilled map: the ground you have walked, and what to paint for it. No game calls in this file
-- (tools\pencil_walk_test.lua runs it under plain Lua). The drawing is Pencil.lua.
--
-- A zone map is cut into GW x GH squares. A square is walked once you have stood within reach of its
-- middle. A walked square with an unwalked neighbour is on the rim; the rest are inside.
--   inside squares are painted as plain rectangles, runs of them joined along a row, and a whole
--     256 px tile of art in one piece when everything under it is inside;
--   rim squares are painted as a larger square through a soft round blot, so the colour ends in an
--     uneven blurred line and neighbouring blots run together.
-- A record is a table { [index] = true }, index = row * GW + column + 1, rows from the top.

local W = {}
ns.PencilWalk = W

W.GW, W.GH = 48, 32
W.BLOT = 3.0          -- a rim square's painted square, in squares across: wide, so its soft blot fades out well past the square

local GW, GH = W.GW, W.GH

function W.Index(col, row) return row * GW + col + 1 end

-- Stand at (u, v), 0..1 across and down the map, reaching ru and rv of the map's width and height.
-- Marks the squares whose middle is within reach, and always the one you stand in. Returns the new ones.
function W.Mark(rec, u, v, ru, rv)
    if not (u and v) or u < 0 or u > 1 or v < 0 or v > 1 then return nil end
    local col, row = math.min(GW - 1, math.floor(u * GW)), math.min(GH - 1, math.floor(v * GH))
    local new
    local nc, nr = math.ceil(ru * GW), math.ceil(rv * GH)
    for r = math.max(0, row - nr), math.min(GH - 1, row + nr) do
        for c = math.max(0, col - nc), math.min(GW - 1, col + nc) do
            local du, dv = ((c + 0.5) / GW - u) / ru, ((r + 0.5) / GH - v) / rv
            if (c == col and r == row) or du * du + dv * dv <= 1 then
                local i = W.Index(c, r)
                if not rec[i] then
                    rec[i] = true
                    new = new or {}
                    new[#new + 1] = i
                end
            end
        end
    end
    return new
end

-- Your own track (Lab only: Pencil.lua calls these only with the Lab's sight on; nothing that ships does). The user,
-- 6 Dec, Ashenvale: "When first made it was paint filling in around where walked. Atm its quite abit ahead of the
-- character". A rim square's blot is centred on the square's middle and sized in squares, and a square there is 120
-- yards (Elwynn's 72): the paint ran up to 190 yards ahead. So each square keeps the point of your track nearest its
-- middle (trail[index] = (dx + 100) * 1000 + dy + 100, dx, dy the offset from the middle in hundredths of a square),
-- and its blot is laid there, sized in yards. Same squares as W.Mark. Returns how far the kept points moved, in squares.
function W.Trail(trail, u, v, ru, rv)
    if not (u and v) or u < 0 or u > 1 or v < 0 or v > 1 then return 0 end
    local col, row = math.min(GW - 1, math.floor(u * GW)), math.min(GH - 1, math.floor(v * GH))
    local nc, nr = math.ceil(ru * GW), math.ceil(rv * GH)
    local moved = 0
    for r = math.max(0, row - nr), math.min(GH - 1, row + nr) do
        for c = math.max(0, col - nc), math.min(GW - 1, col + nc) do
            local du, dv = ((c + 0.5) / GW - u) / ru, ((r + 0.5) / GH - v) / rv
            if (c == col and r == row) or du * du + dv * dv <= 1 then
                local i = W.Index(c, r)
                local dx = math.max(-1, math.min(1, u * GW - c - 0.5))
                local dy = math.max(-1, math.min(1, v * GH - r - 0.5))
                -- (a square's point stays where it was first set: its blot is left where it fell, never moved on to a
                -- point nearer the middle. The user, 6 Dec: "i can really tell im just pushing a mask with
                -- autorecentering on my player char in front of me to reveal the paint"; asked whether each blot
                -- should stay where it fell: "Lets try leaving it")
                if not trail[i] then
                    trail[i] = (math.floor(dx * 100 + 0.5) + 100) * 1000 + math.floor(dy * 100 + 0.5) + 100
                    moved = moved + 1
                end
            end
        end
    end
    return moved
end

-- For W.Quads: where a rim square's blot goes and its size (k times W.BLOT): on its kept track point, k as asked. A
-- square with no point (seeded, filled by its piece of land, walked before) or beside an inside square stays as ever:
-- the inside squares are hard rectangles, and only a full blot on the middle covers the join.
function W.TrailRim(trail, state, k)
    return function(i, c, r)
        local p = trail[i]
        if not p then return end
        for dr = -1, 1 do
            for dc = -1, 1 do
                local cc, rr = c + dc, r + dr
                if cc >= 0 and cc < GW and rr >= 0 and rr < GH and state[W.Index(cc, rr)] == 2 then return end
            end
        end
        return c + 0.5 + math.floor(p / 1000) / 100 - 1, r + 0.5 + (p % 1000) / 100 - 1, k
    end
end

-- The holes (Lab only: Pencil.lua and SightLand.lua call it with the Lab's sight on). The user, 6 Dec: "I also
-- want there never to be any spot you CANT walk, or never will walk, to be left unpainted and unpencilled ... what it
-- does atm it filling in areas the second i arrive ... Without caring about the view. The thing we tried to focus on
-- with 'by place' was not leaving frustrating spots now showing or unpainted." So no piece fills because you arrived or
-- found an area: only a hole does. A hole is a patch of the zone's own land (land.cells > 0) not in `have`, every
-- side of it in `have` or off the zone (the sea, the next zone, the map's edge), no bigger than opt.max squares, with
-- at most opt.small squares you could stand on (cliffs, peaks, lakes: you cannot walk them; a corner of two squares
-- between them: you never would). Returns the holes, each a list of squares; `have` is not changed.
-- (the four sides, made once: SightLand.lua calls this at every look, and five tables a square was most of a look's
-- garbage, 7 Dec)
local SIDES = { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }
function W.Gaps(have, land, opt)
    W.Land(land)
    local small, most = opt and opt.small or 2, opt and opt.max or 24
    local done, out = {}, {}
    local function Open(i) return land.cells[i] and land.cells[i] > 0 and not have[i] end
    for start = 1, GW * GH do
        if Open(start) and not done[start] then
            local patch, walk, n = { start }, 0, 1
            done[start] = true
            while n <= #patch do
                local i = patch[n]
                n = n + 1
                if land.walkable[i] then walk = walk + 1 end
                local c, r = (i - 1) % GW, math.floor((i - 1) / GW)
                for _, d in ipairs(SIDES) do
                    local cc, rr = c + d[1], r + d[2]
                    if cc >= 0 and cc < GW and rr >= 0 and rr < GH then
                        local j = W.Index(cc, rr)
                        if Open(j) and not done[j] then
                            done[j] = true
                            patch[#patch + 1] = j
                        end
                    end
                end
            end
            if #patch <= most and walk <= small then out[#out + 1] = patch end
        end
    end
    return out
end

-- Every square whose middle lies in one of the boxes { left, top, right, bottom } (in art pixels) is walked:
-- what the game already calls explored, taken over once.
function W.Seed(rec, boxes, aw, ah)
    local cw, ch = aw / GW, ah / GH
    for _, b in ipairs(boxes) do
        for r = math.max(0, math.floor(b[2] / ch)), math.min(GH - 1, math.floor(b[4] / ch)) do
            for c = math.max(0, math.floor(b[1] / cw)), math.min(GW - 1, math.floor(b[3] / cw)) do
                local x, y = (c + 0.5) * cw, (r + 0.5) * ch
                if x >= b[1] and x <= b[3] and y >= b[2] and y <= b[4] then rec[W.Index(c, r)] = true end
            end
        end
    end
end

-- The ground between the areas: a square in no box at all belongs to the box nearest its middle, and is
-- walked once that area is found (boxes: every area's, { left, top, right, bottom, on = found }). So
-- mountains and shore no area covers fill with their neighbour, and a zone with every area found is whole.
function W.SeedNear(rec, boxes, aw, ah)
    local cw, ch = aw / GW, ah / GH
    for r = 0, GH - 1 do
        for c = 0, GW - 1 do
            local i = W.Index(c, r)
            if not rec[i] then
                local x, y = (c + 0.5) * cw, (r + 0.5) * ch
                local best, on
                for _, b in ipairs(boxes) do
                    local dx = math.max(b[1] - x, 0, x - b[3])
                    local dy = math.max(b[2] - y, 0, y - b[4])
                    local d = dx * dx + dy * dy
                    if d == 0 then best = 0 on = false break end     -- in a box: that area's own business
                    if not best or d < best then best, on = d, b.on end
                end
                if on then rec[i] = true end
            end
        end
    end
end

-- The same, from what each area really paints (Data\PencilCover.lua: cover = { sets, runs }): a square
-- is walked once any piece that paints it is found (found[piece's place in the zone's list] = true). Every
-- square has pieces (the bake gives bare ones their neighbour's), so a zone with every area found is whole.
local function Cells(cover)
    local cells = cover.cells
    if not cells then
        cells = {}
        local runs = cover.runs
        for i = 1, #runs, 2 do
            for _ = 1, runs[i + 1] do cells[#cells + 1] = runs[i] end
        end
        cover.cells = cells
    end
    return cells
end

function W.SeedCover(rec, cover, found)
    local cells = Cells(cover)
    local on = {}
    for s, set in ipairs(cover.sets) do
        for _, k in ipairs(set) do
            if found[k] then on[s] = true break end
        end
    end
    for i = 1, GW * GH do
        if on[cells[i]] then rec[i] = true end
    end
end

-- The zone's border (cover.edge, from the outline the pencil is cut to: 0 inside, 1 border, 2 outside).
local function Edge(cover)
    local e = cover and cover.edgeCells
    if e or not (cover and cover.edge) then return e end
    e = {}
    for i = 1, #cover.edge, 2 do
        for _ = 1, cover.edge[i + 1] do e[#e + 1] = cover.edge[i] end
    end
    cover.edgeCells = e
    return e
end

-- No pencil line left along the zone's border beside ground you have filled (the user, 2026-11-14: "This
-- penciled line is still showing between darkshore and felwood": the ridge on the border belonged to an
-- area not yet found). A border square within two squares of walked ground is walked too. One pass, from
-- the ground as it was: it does not creep along the border.
function W.SeedBorder(rec, cover)
    local e = Edge(cover)
    if not e then return false end
    local add
    for i = 1, GW * GH do
        if e[i] == 1 and not rec[i] then
            local c, r = (i - 1) % GW, math.floor((i - 1) / GW)
            local near = false
            for rr = math.max(0, r - 2), math.min(GH - 1, r + 2) do
                for cc = math.max(0, c - 2), math.min(GW - 1, c + 2) do
                    if rec[W.Index(cc, rr)] then near = true break end
                end
                if near then break end
            end
            if near then
                add = add or {}
                add[#add + 1] = i
            end
        end
    end
    if not add then return false end
    for _, i in ipairs(add) do rec[i] = true end
    return true
end

-- Takes the border squares out of a record again. (Until 2026-11-14 SeedBorder was run on the saved record at
-- every repaint, so each repaint walked the colour two squares farther along the border: the user saw the zone
-- fill by clicking a switch. The border is now filled on a copy, for the picture only; this cleans what the
-- old way left behind. What the game calls explored comes back by SeedCover, the rest by the border rule.)
function W.DropBorder(rec, cover)
    local e = Edge(cover)
    if not e then return end
    for i in pairs(rec) do
        if e[i] == 1 then rec[i] = nil end
    end
end

-- state[index]: 1 on the rim, 2 inside (the map's own edge is no neighbour: a square there can be inside;
-- nor is a square outside the zone's outline, when cover is given: no pencil is drawn there, so painted
-- ground ends at the outline instead of fading into a line of pencil along it)
-- (7 Dec: LayBack runs this at every look that finds new land, over every square not seen and again for each faint
-- level: W.Index is written out here (a neighbour of square i is i + dr * GW + dc), a square on the map's edge reads
-- its nine one by one and stops at its first open one, and one inside reads them in one test. The same states as before)
local floor = math.floor
function W.States(rec, cover)
    local e = Edge(cover)
    local state = {}
    for i in pairs(rec) do
        local c, r = (i - 1) % GW, floor((i - 1) / GW)
        local inside = true
        if c >= 1 and c <= GW - 2 and r >= 1 and r <= GH - 2 then
            local a, b = i - GW, i + GW
            if e then
                inside = (rec[a - 1] or e[a - 1] == 2) and (rec[a] or e[a] == 2) and (rec[a + 1] or e[a + 1] == 2)
                    and (rec[i - 1] or e[i - 1] == 2) and (rec[i] or e[i] == 2) and (rec[i + 1] or e[i + 1] == 2)
                    and (rec[b - 1] or e[b - 1] == 2) and (rec[b] or e[b] == 2) and (rec[b + 1] or e[b + 1] == 2) and true or false
            else
                inside = rec[a - 1] and rec[a] and rec[a + 1] and rec[i - 1] and rec[i] and rec[i + 1]
                    and rec[b - 1] and rec[b] and rec[b + 1] and true or false
            end
        else
            for rr = r - 1, r + 1 do
                if rr >= 0 and rr < GH then
                    local row = rr * GW + 1
                    for cc = c - 1, c + 1 do
                        if cc >= 0 and cc < GW then
                            local j = row + cc
                            if not rec[j] and not (e and e[j] == 2) then inside = false break end
                        end
                    end
                    if not inside then break end
                end
            end
        end
        state[i] = inside and 2 or 1
    end
    return state
end

-- W.States(rec, cover), made out of `state`, the states of a record that held every square of rec and the squares
-- listed in `gone`, and no other (rec's values all true, as Part's hide): `state` itself is changed into them and
-- returned. Only a square beside a gone one can have another state: the rest stay. (LayBack, 7 Dec: a look finding
-- new land takes a few squares off the ground put back, and working out all of it again was a good part of the
-- laying's Lua)
function W.StatesLess(rec, cover, state, gone)
    local e = Edge(cover)
    for n = 1, #gone do state[gone[n]] = nil end
    for n = 1, #gone do
        local g = gone[n]
        local gc, gr = (g - 1) % GW, floor((g - 1) / GW)
        for r = gr - 1, gr + 1 do
            for c = gc - 1, gc + 1 do
                local i = r * GW + c + 1
                if r >= 0 and r < GH and c >= 0 and c < GW and rec[i] then
                    -- (as W.States works a square out on the map's edge: its nine, one by one)
                    local inside = true
                    for rr = r - 1, r + 1 do
                        if rr >= 0 and rr < GH then
                            local row = rr * GW + 1
                            for cc = c - 1, c + 1 do
                                if cc >= 0 and cc < GW then
                                    local j = row + cc
                                    if not rec[j] and not (e and e[j] == 2) then inside = false break end
                                end
                            end
                            if not inside then break end
                        end
                    end
                    state[i] = inside and 2 or 1
                end
            end
        end
    end
    return state
end

-- Sighted land -----------------------------------------------------------------------------------------
-- (the user, 2026-11-14: "land you've seen, or atleast land you've been kind of near, rest staying
-- unexplored. Because a zone in full pencil is a bit overwhelming on the eye.")
-- What you see from where you stand, on the zone's baked ground (Data\PencilHeights.lua: FW x FH
-- cells, two a square each way):
--   everything within `near` yards, always: the land you are kind of near;
--   farther land when it lies well below you or stands well above you: each yard of difference in height
--     (past `clutter`, the trees and roofs between) reaches `gain` yards farther, out to `far`. So level
--     ground shows only what is near, a hilltop shows the valley, and a mountain shows from the plain;
--   and only with a clear line to it: the ground between, with its trees, must not stand in the way (the
--     land within `near` never does: you see past what is round you).
-- up: yards above the ground you are (a flight path). No heights for the zone: the near land only.
W.FW, W.FH = 96, 64
W.SIGHT = { near = 220, far = 900, gain = 12, clutter = 8, eye = 2.5, saddle = 80, share = 0.2 }
local FW, FH = W.FW, W.FH

local function Heights(h)
    local cells = h.cells
    if not cells then
        cells = {}
        local s, lv = h.s, h.lv
        for i = 1, #s do cells[i] = lv[s:byte(i) - 34] end
        h.cells = cells
    end
    return cells
end

-- The squares in sight from (u, v), 0..1 across and down a map zw by zh yards: { [index] = true }, or nil
-- off the map.
function W.Sight(h, u, v, zw, zh, up)
    if not (u and v) or u < 0 or u > 1 or v < 0 or v > 1 then return nil end
    local o = W.SIGHT
    local cells = h and Heights(h)
    local cw, ch = zw / FW, zh / FH
    local fc, fr = math.min(FW - 1, math.floor(u * FW)), math.min(FH - 1, math.floor(v * FH))
    local ground = cells and cells[fr * FW + fc + 1]
    local eye = ground and ground + o.eye + (up or 0)
    local reach = cells and o.far or o.near
    local nc, nr = math.ceil(reach / cw), math.ceil(reach / ch)
    local seen = {}
    for r = math.max(0, fr - nr), math.min(FH - 1, fr + nr) do
        for c = math.max(0, fc - nc), math.min(FW - 1, fc + nc) do
            local dx, dy = (c - fc) * cw, (r - fr) * ch
            local d = math.sqrt(dx * dx + dy * dy)
            local ok = d <= o.near
            if not ok and cells and d <= o.far then
                local there = cells[r * FW + c + 1]
                if d <= o.near + o.gain * (math.abs(there - eye) - o.clutter) then
                    local top = there + o.clutter
                    local n = math.max(math.abs(c - fc), math.abs(r - fr))
                    ok = true
                    for k = 1, n - 1 do
                        local t = k / n
                        if t * d > o.near then
                            local cc, rr = math.floor(fc + (c - fc) * t + 0.5), math.floor(fr + (r - fr) * t + 0.5)
                            if cells[rr * FW + cc + 1] + o.clutter > eye + (top - eye) * t + 0.01 then ok = false break end
                        end
                    end
                end
            end
            if ok then seen[W.Index(math.floor(c / 2), math.floor(r / 2))] = true end
        end
    end
    return seen
end

-- The squares within rc, rr squares (they need not be whole numbers) of walked ground, in the round: what a
-- character who walked here before Sighted land existed has been near.
-- With cover, walked squares outside the zone's outline are no ground to have been near from (a found area
-- fills out to the sheet's edge, over sea and the neighbouring zones: that is not land you stood on).
function W.Near(rec, rc, rr, cover)
    local seen = {}
    local e = cover and Edge(cover)
    local nc, nr = math.floor(rc), math.floor(rr)
    for i in pairs(rec) do
        local c, r = (i - 1) % GW, math.floor((i - 1) / GW)
        if e and e[i] == 2 then c = nil end
        if c then
        for y = math.max(0, r - nr), math.min(GH - 1, r + nr) do
            for x = math.max(0, c - nc), math.min(GW - 1, c + nc) do
                local dx, dy = (x - c) / rc, (y - r) / rr
                if dx * dx + dy * dy <= 1 then seen[W.Index(x, y)] = true end
            end
        end
        end
    end
    return seen
end

-- Which areas has that sighted? An area (a piece of the zone's art, by its place in the zone's list) is
-- sighted once you have seen a good part of it: W.SIGHT.share of the squares it paints, counted over
-- everything you have seen so far (`seen` is kept and added to: Pencil.lua). Squares outside the zone's
-- outline do not count. Returns the pieces not yet in `have`, or nil.
-- (It was "an eighth, six squares at most, in view at once": six squares at the edge of a large area sketched
-- all of it. The user, 2026-11-14, of a Westfall sketched to its far corner: "Can one really spot the lower
-- southeast from sentinel hill?")
function W.SightPieces(cover, seen, have)
    local cells, e = Cells(cover), Edge(cover)
    local size = cover.size
    if not size then
        size = {}
        for i = 1, GW * GH do
            if not (e and e[i] == 2) then
                for _, k in ipairs(cover.sets[cells[i]] or {}) do size[k] = (size[k] or 0) + 1 end
            end
        end
        cover.size = size
    end
    local count = {}
    for i in pairs(seen) do
        if not (e and e[i] == 2) then
            for _, k in ipairs(cover.sets[cells[i]] or {}) do count[k] = (count[k] or 0) + 1 end
        end
    end
    local new
    for k, n in pairs(count) do
        if not have[k] and n >= math.max(1, math.ceil((size[k] or 0) * W.SIGHT.share)) then
            new = new or {}
            new[#new + 1] = k
        end
    end
    return new
end

-- Only the part seen (the user, 2026-11-15, of whole areas sketched once a fifth of them was seen: "I thought
-- this was how it was supposed to work? not fill in big areas if i get closeish").
-- An area's sketch is still laid whole, and the part of it you have not seen is put back as the map was:
-- Pencil.lua lays the game's own ground over it, by the same squares and soft blots as the walked paint.
--   hide   the squares to put back: inside the outline, not seen, and no seen square beside them. (The one
--          square of grace is for the blots: a rim square's blot reaches a square past its own, so without it
--          the sketch would stop a square short of what you saw and a lone seen square would not show at all.)
--   show   the areas with anything to show: those that paint a square not hidden.
-- A seen square outside the outline is no ground to be beside.
function W.Unseen(cover, seen)
    local cells, e = Cells(cover), Edge(cover)
    local hide, show = {}, {}
    local sets = cover.sets
    -- (7 Dec, the same answer, lighter: W.Index written out; a square inside the map's edge reads its eight neighbours
    -- in one test, one on the edge one by one to the first seen; and a piece's list is gone through once a call, not
    -- once for every open square it paints)
    local listed = {}
    for i = 1, GW * GH do
        if not (e and e[i] == 2) then
            local open = seen[i]
            if not open then
                local c, r = (i - 1) % GW, floor((i - 1) / GW)
                if c >= 1 and c <= GW - 2 and r >= 1 and r <= GH - 2 then
                    local a, b = i - GW, i + GW
                    if e then
                        open = (seen[a - 1] and e[a - 1] ~= 2) or (seen[a] and e[a] ~= 2) or (seen[a + 1] and e[a + 1] ~= 2)
                            or (seen[i - 1] and e[i - 1] ~= 2) or (seen[i + 1] and e[i + 1] ~= 2)
                            or (seen[b - 1] and e[b - 1] ~= 2) or (seen[b] and e[b] ~= 2) or (seen[b + 1] and e[b + 1] ~= 2)
                    else
                        open = seen[a - 1] or seen[a] or seen[a + 1] or seen[i - 1] or seen[i + 1] or seen[b - 1] or seen[b]
                            or seen[b + 1]
                    end
                else
                    local c0, c1 = c > 0 and c - 1 or 0, c < GW - 1 and c + 1 or GW - 1
                    for rr = r > 0 and r - 1 or 0, r < GH - 1 and r + 1 or GH - 1 do
                        local row = rr * GW + 1
                        for cc = c0, c1 do
                            local j = row + cc
                            if seen[j] and not (e and e[j] == 2) then open = true break end
                        end
                        if open then break end
                    end
                end
            end
            if open then
                local s = cells[i]
                local set = sets[s]
                if set and not listed[s] then
                    listed[s] = true
                    for n = 1, #set do show[set[n]] = true end
                end
            else
                hide[i] = true
            end
        end
    end
    return hide, show
end

-- What to paint. sources: the zone's art as tiles { x, y, w, h, ... } in art pixels (the base tiles, then
-- each piece's, in the order they lie over one another). Returns a list of
--   { src = source, l, t, r, b [, cell = index, cx, cy] }   in art pixels
-- source by source, so laying them in this order keeps each piece over the ones under it. A quad with
-- `cell` is a rim square's: it goes through the blot centred at (cx, cy).
-- (7 Dec: LayBack runs this at every look that finds new land, for the ground put back and again for each faint level,
-- and it was most of the step's Lua. The same list as ever, quad for quad and number for number, in the same order:
-- the runs and rim squares are kept in flat lists by row instead of a table each, W.Index and Cut are written out, and
-- a tile visits only the rows of runs it can hold and the rows of rim squares whose blots reach down or up into it (a
-- row's highest top and lowest bottom tell; a row they rule out would cut nothing). Cut's math.max(a, b) is written
-- b > a and b or a, and math.min(a, b) b < a and b or a: what Lua 5.1's own give.)
local Q = { busy = false }      -- the lists below, kept from call to call (a call inside a call makes its own)
local function Lists()
    return { runL = {}, runT = {}, runR = {}, runB = {}, runA = {}, runZ = {},
             rimL = {}, rimT = {}, rimR = {}, rimB = {}, rimCell = {}, rimCx = {}, rimCy = {}, rimK = {},
             rimA = {}, rimZ = {}, rimTop = {}, rimBot = {}, rimRows = {}, has = {}, hiC = {}, need = {}, reuse = {} }
end
Q.lists = Lists()
local QuadsWith
function W.Quads(sources, state, aw, ah, rimAt)
    -- (an error leaves busy set: every later call then makes its own lists, as right, only not as light)
    if Q.busy then return QuadsWith(Lists(), sources, state, aw, ah, rimAt) end
    Q.busy = true
    local out, n = QuadsWith(Q.lists, sources, state, aw, ah, rimAt)
    Q.busy = false
    return out, n
end

-- W.Quads(sources, state, aw, ah) (no rimAt), and where each source's quads lie in it: seg = { out, a = {}, z = {} }, the
-- source si's quads being out[seg.a[si] .. seg.z[si]]. Returns out, seg (no rim count).
-- prev, gone: the seg of an earlier call with the same sources, aw and ah, for states that differ from these only on
-- the squares listed in gone and beside them (W.StatesLess). A source whose squares no gone square comes within two
-- of cuts what it cut then: its quads are taken over, the very tables; the rest are worked out as W.Quads does. (A
-- square of another state changes a source's quads only if it lies within one of the source's squares: a rim
-- square's blot, (c - 1) to (c + 2) squares across, cuts nothing from a source whose first square is c + 2 or more;
-- a run cut there ends or starts outside the source, which clips it the same; and a changed square lies beside a
-- gone one or is one. So two.)
function W.QuadsKept(sources, state, aw, ah, prev, gone)
    local seg = { a = {}, z = {} }
    local L
    if Q.busy then L = Lists() else L = Q.lists Q.busy = true end   -- (its own lists only inside another call)
    local out = QuadsWith(L, sources, state, aw, ah, nil, seg, prev, gone)
    if L == Q.lists then Q.busy = false end
    seg.out = out
    return out, seg
end

local function Span(src, cw, ch)
    local sr, sb = src.x + src.w, src.y + src.h
    return math.max(0, floor(src.x / cw)), math.min(GW - 1, math.ceil(sr / cw) - 1),
        math.max(0, floor(src.y / ch)), math.min(GH - 1, math.ceil(sb / ch) - 1)
end

function QuadsWith(L, sources, state, aw, ah, rimAt, seg, prev, gone)
    local cw, ch = aw / GW, ah / GH
    local blot = W.BLOT
    -- (W.QuadsKept: which sources take their quads over, and the rows the others need read)
    local reuse, need = nil, nil
    if prev then
        reuse, need = L.reuse, L.need
        for r = 0, GH - 1 do need[r] = false end
        for si = 1, #sources do
            local far = prev.a[si] ~= nil
            local c0, c1, r0, r1 = Span(sources[si], cw, ch)
            if far then
                for n = 1, #gone do
                    local g = gone[n]
                    local gc, gr = (g - 1) % GW, floor((g - 1) / GW)
                    if gc >= c0 - 2 and gc <= c1 + 2 and gr >= r0 - 2 and gr <= r1 + 2 then far = false break end
                end
            end
            reuse[si] = far
            if not far then
                for r = math.max(0, r0 - 2), math.min(GH - 1, r1 + 2) do need[r] = true end
            end
        end
    end
    -- runs of inside squares along each row, and the rim squares
    local runL, runT, runR, runB, runA, runZ = L.runL, L.runT, L.runR, L.runB, L.runA, L.runZ
    local rimL, rimT, rimR, rimB, rimCell, rimCx, rimCy, rimK = L.rimL, L.rimT, L.rimR, L.rimB, L.rimCell, L.rimCx, L.rimCy, L.rimK
    local rimA, rimZ, rimTop, rimBot, rimRows, has = L.rimA, L.rimZ, L.rimTop, L.rimBot, L.rimRows, L.has
    -- (the rows with any square in `state`, from its first square to its last: only that is read along. A faint level
    -- or the ghost has a few squares, and reading every square of the map for them was most of their cost. has[r]: the
    -- row's first column, hiC[r] its last; a square outside them has no state and gives nothing)
    local hiC = L.hiC
    for r = 0, GH - 1 do has[r] = false end
    for i in pairs(state) do
        local r = floor((i - 1) / GW)
        if r >= 0 and r < GH and i % 1 == 0 then     -- (a square's index is whole: the map's reading never asks another)
            local c = i - 1 - r * GW
            local lo = has[r]
            if not lo then
                has[r], hiC[r] = c, c
            elseif c < lo then
                has[r] = c
            elseif c > hiC[r] then
                hiC[r] = c
            end
        end
    end
    local nRun, nRim, nRR = 0, 0, 0
    for r = 0, GH - 1 do
        local row = r * GW + 1
        runA[r], rimA[r] = nRun + 1, nRim + 1
        local top, bot
        local c, last = GW, -1
        if has[r] and (not need or need[r]) then c, last = has[r], hiC[r] end
        while c <= last do
            local s = state[row + c]
            if s == 2 then
                local c0 = c
                while c + 1 < GW and state[row + c + 1] == 2 do c = c + 1 end
                nRun = nRun + 1
                runL[nRun], runT[nRun], runR[nRun], runB[nRun] = c0 * cw, r * ch, (c + 1) * cw, (r + 1) * ch
            elseif s == 1 then
                local cx, cy, k = (c + 0.5) * cw, (r + 0.5) * ch, nil
                -- (Lab only, W.TrailRim: the blot on your own track, sized in yards)
                -- (span: a blot gliding to a new place, Pencil.lua; the quad covers where it was and where it goes,
                -- { l, t, r, b } in squares, so no edge of it is cut off on the way)
                local tx, ty, tk, span
                if rimAt then tx, ty, tk, span = rimAt(row + c, c, r) end
                if tx then cx, cy, k = tx * cw, ty * ch, tk end
                local hw, hh = cw * blot / 2 * (k or 1), ch * blot / 2 * (k or 1)
                local l, t, rr, b = cx - hw, cy - hh, cx + hw, cy + hh
                if span then l, t, rr, b = span[1] * cw, span[2] * ch, span[3] * cw, span[4] * ch end
                -- (math.max(0, l) as Lua 5.1 gives it: l only if it is the greater; math.min(aw, rr): rr only if the smaller)
                l = l > 0 and l or 0
                t = t > 0 and t or 0
                rr = rr < aw and rr or aw
                b = b < ah and b or ah
                nRim = nRim + 1
                rimL[nRim], rimT[nRim], rimR[nRim], rimB[nRim] = l, t, rr, b
                rimCell[nRim], rimCx[nRim], rimCy[nRim], rimK[nRim] = row + c, cx, cy, k
                if not top or t < top then top = t end
                if not bot or b > bot then bot = b end
            end
            c = c + 1
        end
        runZ[r], rimZ[r] = nRun, nRim
        rimTop[r], rimBot[r] = top, bot
        if top then
            nRR = nRR + 1
            rimRows[nRR] = r
        end
    end
    local out, nOut = {}, 0
    for si = 1, #sources do
        local src = sources[si]
        if seg then seg.a[si] = nOut + 1 end
        if reuse and reuse[si] then
            local was = prev.out
            for i = prev.a[si], prev.z[si] do
                nOut = nOut + 1
                out[nOut] = was[i]
            end
        else
            local sx, sy = src.x, src.y
            local sr, sb = sx + src.w, sy + src.h
            -- is everything under this tile inside? Then the tile goes down whole.
            local c0, c1 = math.max(0, floor(sx / cw)), math.min(GW - 1, math.ceil(sr / cw) - 1)
            local r0, r1 = math.max(0, floor(sy / ch)), math.min(GH - 1, math.ceil(sb / ch) - 1)
            local whole = true
            for r = r0, r1 do
                local row = r * GW + 1
                for c = c0, c1 do
                    if state[row + c] ~= 2 then whole = false break end
                end
                if not whole then break end
            end
            if whole then
                nOut = nOut + 1
                out[nOut] = { src = src, l = sx, t = sy, r = sr, b = sb }
            else
                for r = r0, r1 do
                    for i = runA[r], runZ[r] do
                        local l, t, rr, b = runL[i], runT[i], runR[i], runB[i]
                        l = l > sx and l or sx
                        t = t > sy and t or sy
                        rr = rr < sr and rr or sr
                        b = b < sb and b or sb
                        if rr - l > 0.01 and b - t > 0.01 then
                            nOut = nOut + 1
                            out[nOut] = { src = src, l = l, t = t, r = rr, b = b }
                        end
                    end
                end
            end
            for n = 1, nRR do
                local r = rimRows[n]
                local top = rimTop[r]
                -- (a row is passed over only when no square of it can cut: its lowest bottom is no more than 0.01 below the
                -- tile's top, or its highest top no more than 0.01 above the tile's bottom; then b - t <= 0.01 for each)
                if rimBot[r] - sy > 0.01 and sb - top > 0.01 then
                    for i = rimA[r], rimZ[r] do
                        local l, t, rr, b = rimL[i], rimT[i], rimR[i], rimB[i]
                        l = l > sx and l or sx
                        t = t > sy and t or sy
                        rr = rr < sr and rr or sr
                        b = b < sb and b or sb
                        if rr - l > 0.01 and b - t > 0.01 then
                            nOut = nOut + 1
                            local k = rimK[i]
                            -- (no k: no field for it, as ever; a constructor naming k = nil would make the table larger)
                            if k == nil then
                                out[nOut] = { src = src, l = l, t = t, r = rr, b = b, cell = rimCell[i], cx = rimCx[i], cy = rimCy[i] }
                            else
                                out[nOut] = { src = src, l = l, t = t, r = rr, b = b, cell = rimCell[i], cx = rimCx[i], cy = rimCy[i], k = k }
                            end
                        end
                    end
                end
            end
        end
        if seg then seg.z[si] = nOut end
    end
    return out, nRim
end

-- Our own segments (the told map, Lab only: Data\ToldLand.lua, made by tools\told_land.py). Nothing above calls
-- these; Pencil.lua does only through the Lab's switch (ns.ToldLandOn), so the shipped pencil is as it was.
-- A segment is a piece of land you take in as one place: it ends where your feet or your eyes end, and the ground no
-- one stands on (peaks, cliff faces, lakes, the strip of sea) belongs to the walkable segment beside it.
-- land = { seg = runs, walk = runs, area = runs, n = { walkable squares a segment } } (runs: value, how many, row by
-- row). Expanded once: land.cells[i] (segment, 0 none), land.areas[i] (the game's area id), land.walkable[i],
-- land.members[s], land.near[s].
function W.Land(land)
    if land.cells then return land end
    local function Expand(runs)
        local out = {}
        for i = 1, #runs, 2 do
            for _ = 1, runs[i + 1] do out[#out + 1] = runs[i] end
        end
        return out
    end
    land.cells = Expand(land.seg)
    land.areas = land.area and Expand(land.area) or {}   -- (the game's area id a square: "which named area is this spot in")
    local wk = Expand(land.walk)
    land.walkable = {}
    for i = 1, GW * GH do land.walkable[i] = wk[i] == 1 end
    land.members, land.near = {}, {}
    for i = 1, GW * GH do
        local s = land.cells[i]
        if s and s > 0 then
            local m = land.members[s]
            if not m then m = {} land.members[s] = m end
            m[#m + 1] = i
            local c, r = (i - 1) % GW, math.floor((i - 1) / GW)
            for _, d in ipairs({ { 1, 0 }, { 0, 1 } }) do
                local cc, rr = c + d[1], r + d[2]
                if cc < GW and rr < GH then
                    local o = land.cells[W.Index(cc, rr)]
                    if o and o > 0 and o ~= s then
                        land.near[s] = land.near[s] or {}
                        land.near[o] = land.near[o] or {}
                        land.near[s][o], land.near[o][s] = true, true
                    end
                end
            end
        end
    end
    return land
end

function W.SegmentOf(land, i)
    W.Land(land)
    local s = land.cells[i]
    return s and s > 0 and s or nil
end

-- Fills whole segments into a walked record, by the told map's rules (reports\2026-11-26 The told map, one loop.md,
-- part 4). Only ever adds squares: nothing a character has painted is taken back. Returns the squares it added, or nil.
--   opt.share   a segment fills once this share of its walkable squares is walked (1/3 as it comes);
--   opt.at      { square, ... }: the segments these squares lie in fill (an area the game says you found where you
--               stand; a quest's counts filled while standing there);
--   opt.whole   every segment fills (the game says the whole zone is explored);
--   opt.areas   { [area id] = true }: each of these areas' own segments fill (their land.sa), or where an area has none,
--               the segment holding most of its squares (what the game already calls explored, taken over by place:
--               never its box with the bare ground nearest it);
--   opt.small   a segment of at most this many walkable squares fills once every segment beside it is filled
--               (none when nil): land boxed in by what you know is known.
function W.Segments(rec, land, opt)
    W.Land(land)
    opt = opt or {}
    local share = opt.share or 1 / 3
    local fill = {}
    if opt.whole then
        for s in pairs(land.members) do fill[s] = true end
    end
    for _, i in ipairs(opt.at or {}) do
        local s = land.cells[i]
        if s and s > 0 then fill[s] = true end
    end
    if opt.areas and next(opt.areas) then
        local own = {}
        for s, a in ipairs(land.sa or {}) do
            if opt.areas[a] and land.members[s] then
                fill[s] = true
                own[a] = true
            end
        end
        local most = {}
        for i = 1, GW * GH do
            local a, s = land.areas[i], land.cells[i]
            if a and opt.areas[a] and not own[a] and s and s > 0 then
                most[a] = most[a] or {}
                most[a][s] = (most[a][s] or 0) + 1
            end
        end
        for _, by in pairs(most) do
            local best, bn
            for s, n in pairs(by) do if not bn or n > bn then best, bn = s, n end end
            if best then fill[best] = true end
        end
    end
    local function Full(s)
        for _, i in ipairs(land.members[s]) do
            if not rec[i] then return false end
        end
        return true
    end
    for s, members in pairs(land.members) do
        if not fill[s] then
            local walked, n = 0, 0
            for _, i in ipairs(members) do
                if land.walkable[i] then
                    n = n + 1
                    if rec[i] then walked = walked + 1 end
                end
            end
            if n > 0 and walked >= math.max(1, math.ceil(share * n - 1e-9)) then fill[s] = true end
        end
    end
    local added
    local function Paint(s)
        for _, i in ipairs(land.members[s]) do
            if not rec[i] then
                rec[i] = true
                added = added or {}
                added[#added + 1] = i
            end
        end
    end
    for s in pairs(fill) do Paint(s) end
    -- small land boxed in by known land: until nothing more fills
    if opt.small then
        local more = true
        while more do
            more = false
            for s, members in pairs(land.members) do
                local n = 0
                for _, i in ipairs(members) do if land.walkable[i] then n = n + 1 end end
                if n <= opt.small and not Full(s) then
                    local all = land.near[s] and next(land.near[s]) ~= nil
                    for o in pairs(land.near[s] or {}) do
                        if not Full(o) then all = false break end
                    end
                    if all then
                        Paint(s)
                        more = true
                    end
                end
            end
        end
    end
    return added
end

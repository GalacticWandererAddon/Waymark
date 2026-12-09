local _, ns = ...

-- One translator between the frames our map layers count in (Lab; reports\2026-11-26 What we place on the map.md,
-- pick 6). The twin of tools\frames.py, the same sums; its header names the code each frame is copied from.
--   world   world yards: x runs north, y runs west (Data\Landmarks.lua, ns.Places)
--   map     the zone map's 0..1, u from the left, v from the top (PaintedNames, ToldStrokes, Monsters)
--   pct     the same, 0..100 (Camps.lua)
--   art     pixels of the zone's painting, 1002 x 668 (FogBank)
--   tenk    ten-thousandths of the zone's picture (NightLights)
--   relief  yards over the shaded land's box, x from its left, y from its top (NightHouses)
--   nightground  NightGround's grid: column, row (a height every 20 yards over the relief box)
--   square  the pencil's 48 x 32 squares: column, row, index = row * 48 + column + 1 (PencilCover, ToldLand, Water)
-- The box: Data\ReliefZones.lua's, else Data\Landmarks.lua's (the same numbers, Forever's map; both baked), else the
-- client's own (C_Map). Nothing here draws or changes a layer.
--   local F = ns.Frames
--   local u, v = F.WorldToMap(1436, wx, wy)
--   local col, row, index = F.Convert(1436, u, v, "map", "square")
--   local share, deep, hot = F.WaterAt(1436, u, v)     -- needs Lab\Data\Water.lua loaded (tools\water.py --bake)

local F = {}
ns.Frames = F

local ART_W, ART_H = 1002, 668
local GW, GH = 48, 32
local NIGHT_GRID = 20
F.ART_W, F.ART_H, F.GW, F.GH = ART_W, ART_H, GW, GH

local floor, max, min = math.floor, math.max, math.min

-- the box: minX, minY, maxX, maxY (world x at the bottom, y at the right, x at the top, y at the left)
local boxes = {}
function F.Box(map)
    local b = boxes[map]
    if b == nil then
        b = false
        local r = ns.ReliefZones and ns.ReliefZones[map]
        local z = ns.LandmarkData and ns.LandmarkData[map]
        if type(r) == "table" and r[4] then
            b = { r[1], r[2], r[3], r[4] }
        elseif z and z.box then
            b = { z.box[1], z.box[2], z.box[3], z.box[4] }
        elseif C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
            local ok, _, tl = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(0, 0))
            local ok2, _, br = pcall(C_Map.GetWorldPosFromMapPos, map, CreateVector2D(1, 1))
            if ok and ok2 and tl and br then
                local top, left = tl:GetXY()
                local bottom, right = br:GetXY()
                if top ~= bottom and left ~= right then b = { bottom, right, top, left } end
            end
        end
        boxes[map] = b
    end
    if b then return b[1], b[2], b[3], b[4] end
end

-- the zone map's width and height in yards (across, down)
function F.Size(map)
    local minX, minY, maxX, maxY = F.Box(map)
    if minX then return maxY - minY, maxX - minX end
end

-- world <-> map ----------------------------------------------------------------------------------------------------
function F.WorldToMap(map, wx, wy)
    local minX, minY, maxX, maxY = F.Box(map)
    if not minX then return end
    return (maxY - wy) / (maxY - minY), (maxX - wx) / (maxX - minX)
end

function F.MapToWorld(map, u, v)
    local minX, minY, maxX, maxY = F.Box(map)
    if not minX then return end
    return maxX - v * (maxX - minX), maxY - u * (maxY - minY)
end

-- map <-> pct, art, tenk --------------------------------------------------------------------------------------------
function F.MapToPct(map, u, v) return u * 100, v * 100 end
function F.PctToMap(map, x, y) return x / 100, y / 100 end
function F.MapToArt(map, u, v) return u * ART_W, v * ART_H end
function F.ArtToMap(map, px, py) return px / ART_W, py / ART_H end
function F.MapToTenK(map, u, v) return floor(u * 10000 + 0.5), floor(v * 10000 + 0.5) end
function F.TenKToMap(map, a, b) return a / 10000, b / 10000 end

-- map <-> relief yards, NightGround's grid ---------------------------------------------------------------------------
function F.MapToRelief(map, u, v)
    local minX, minY, maxX, maxY = F.Box(map)
    if not minX then return end
    return u * (maxY - minY), v * (maxX - minX)
end

function F.ReliefToMap(map, x, y)
    local minX, minY, maxX, maxY = F.Box(map)
    if not minX then return end
    return x / (maxY - minY), y / (maxX - minX)
end

-- (Python's round: a half goes to the even number, as night_ground.py counted the grid)
local function Round(x)
    local f = floor(x)
    local d = x - f
    if d > 0.5 or (d == 0.5 and f % 2 == 1) then return f + 1 end
    return f
end

-- columns, rows of the zone's NightGround grid (the baked file's own count where it has the zone)
function F.NightGroundSize(map)
    local g = ns.NightGround and ns.NightGround[map]
    if g then return g[1], g[2] end
    local w, h = F.Size(map)
    if w then return Round(w / NIGHT_GRID) + 1, Round(h / NIGHT_GRID) + 1 end
end

-- column, row (not rounded: 0 the box's left/top edge, columns - 1 its right/bottom)
function F.MapToNightGround(map, u, v)
    local cols, rows = F.NightGroundSize(map)
    if not cols then return end
    return u * (cols - 1), v * (rows - 1)
end

function F.NightGroundToMap(map, col, row)
    local cols, rows = F.NightGroundSize(map)
    if not cols then return end
    return col / (cols - 1), row / (rows - 1)
end

-- map <-> the pencil's squares (PencilWalk.lua) ----------------------------------------------------------------------
function F.SquareIndex(col, row) return row * GW + col + 1 end

function F.MapToSquare(map, u, v)
    local col = min(GW - 1, max(0, floor(u * GW)))
    local row = min(GH - 1, max(0, floor(v * GH)))
    return col, row, row * GW + col + 1
end

-- the middle of a square, from its index
function F.SquareToMap(map, index)
    local col, row = (index - 1) % GW, floor((index - 1) / GW)
    return (col + 0.5) / GW, (row + 0.5) / GH
end

-- any to any ----------------------------------------------------------------------------------------------------------
local TO = { world = F.WorldToMap, pct = F.PctToMap, art = F.ArtToMap, tenk = F.TenKToMap, relief = F.ReliefToMap,
    nightground = F.NightGroundToMap, map = function(_, u, v) return u, v end }
local FROM = { world = F.MapToWorld, pct = F.MapToPct, art = F.MapToArt, tenk = F.MapToTenK, relief = F.MapToRelief,
    nightground = F.MapToNightGround, map = function(_, u, v) return u, v end }
F.Frames = { "world", "map", "pct", "art", "tenk", "relief", "nightground", "square" }

-- a point from one frame to another. "square": to one gives column, row, index; from one, pass its index as a
function F.Convert(map, a, b, src, dst)
    local u, v
    if src == "square" then
        u, v = F.SquareToMap(map, a)
    else
        u, v = TO[src](map, a, b)
    end
    if not u then return end
    if dst == "square" then return F.MapToSquare(map, u, v) end
    return FROM[dst](map, u, v)
end

-- water, once (tools\water.py: Lab\Data\Water.lua) --------------------------------------------------------------------
-- unpacked on first ask: share[index] in tenths of the square that is water you cannot walk; deep[index] 1 when
-- the square's water is mostly too deep to wade; hot[index] in tenths that is lava or slime (where a zone has any)
local water = {}
local function Unpack(runs)
    local out, i = {}, 1
    for k = 1, #runs, 2 do
        for _ = 1, runs[k + 1] do
            out[i] = runs[k]
            i = i + 1
        end
    end
    return out
end

function F.Water(map)
    local w = water[map]
    if w == nil then
        local d = ns.Water and ns.Water[map]
        w = d and { share = Unpack(d.share), deep = Unpack(d.deep), hot = d.hot and Unpack(d.hot) or {} } or false
        water[map] = w
    end
    return w or nil
end

-- the share (0..1) of the square under u, v that is water you cannot walk, whether its water is deep, and the share
-- that is lava or slime; nothing when the zone's water is not baked or not loaded
function F.WaterAt(map, u, v)
    local w = F.Water(map)
    if not w then return end
    local _, _, i = F.MapToSquare(map, u, v)
    return (w.share[i] or 0) / 10, w.deep[i] == 1, (w.hot[i] or 0) / 10
end

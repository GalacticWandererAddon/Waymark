local _, ns = ...

-- The map's night, slice 4 (Lab, 26 Nov; out of the Lab with Night.lua, 7 Dec): your lamp lights the land from where you stand. The user, 24 Nov, of hunt
-- B's lamp (mockups\hunt-2026-11-24\b-lamp.jpg): "The playerlight adapting to the terrain. Do not let this detail slip
-- us. Pretty as fuck." Kept as B's lamp_lit() has it (mockups\night\night-lamp.jpg): at each point the slope turned to
-- you takes your light, the slope turned away and the shadow the land throws from your side go dark, under a round
-- fall-off, so the shadows swing as you walk. At a camp fire the light stays at the fire, warmer and wider, the rest
-- of the sheet a little darker. Dead, the map takes the game's ghost light (Night.lua), your lamp goes out, and
-- when you come back the map takes a breath of light, as the game flashes.
--
-- How: the shaded land's own layers (Media\Relief\<map>D0..D7 the slope that faces each of eight ways, C0..C7 the
-- shadow thrown by a light from each side, LT the steepness), cut to a box round you and each seen through a mask
-- round you. A point that lies at bearing s x 45 from you sees you at s x 45 + 180: its lit slope is D(s+4), its far
-- slope D(s), the shadow from your side C(s+4) (B's bearing_field runs from the point to the lamp). So eight sectors,
-- each three layers through one feathered wedge (LampWedge<s>: neighbours share a point by its angle, as B's
-- (1 - f, f)), the wedge holding the round fall-off; the steepness through the round mask; a faint flat glow. The
-- shade laid over (BLEND, as B's), the light added (ADD: B multiplied the fire's colour into the paint and added a
-- little, which the game cannot do; the added share here is B's added share and about what its multiply gave on
-- tonight's dark paint).
-- Cost: 27 textures and 11 masks at first on the night's own host (a sector's wedge at another fall-off is made the
-- first time it is wanted: at most 43 masks), laid again only when you move a few yards, change zone, or
-- the dark moves a step, looked at twice a second; nothing each frame. MapHour.lua's flat lamp rests while it is on.

local ART = (ns.MEDIA or "Interface\\AddOns\\Waymark\\Media\\") .. "Night\\"
local RELIEF = (ns.MEDIA or "Interface\\AddOns\\Waymark\\Media\\") .. "Relief\\"
-- walking and at a camp fire, as B's own two panels (b_lamp.py: walking reach 420, strength 1, flat 0.10, mul 0.85,
-- add 0.5, the lamp's colour; at a fire 520, 1.1, 0.14, mul 0.55, add 0.32, the ember's colour, the sheet 0.22
-- darker): reach (yards), strength, the flat glow, the light's colour, the light added, the rest of the sheet darker
-- The user in game, 26 Nov: "Lit up some, didnt lit up others as much as expected. Maybe floor for height should be
-- lowered, intensity up close but not reaching far?" So a shorter reach (B's 420 and 520 read as a wide wash with
-- dark blotches far off), the slopes turned to you brighter, and a core: close round you every ground takes the
-- light, flat or steep (core: its strength; coreShare: its reach, a share of the lamp's)
local WALK = { reach = 300, strength = 1.0, flat = 0.10, color = { 1, 184 / 255, 97 / 255 }, lit = 0.80, darker = 0,
               core = 0.22, coreShare = 0.40 }
local CAMP = { reach = 400, strength = 1.1, flat = 0.14, color = { 1, 150 / 255, 70 / 255 }, lit = 0.55, darker = 0.22,
               core = 0.26, coreShare = 0.45 }
local AWAY, CAST, STEEP = 1.25, 0.80 * 1.3, 0.16      -- (B's: the far slope, the thrown shadow, the steepness)
-- (B multiplies AWAY into each point before its clip, so the far slope reaches past what one layer at alpha 1 gives:
-- it is laid twice, the second at AWAY - 1, which comes within about a tenth of B's. critic-code, 26 Nov)
local NIGHT = { 8 / 255, 10 / 255, 22 / 255 }
local UMBER = { 90 / 255, 58 / 255, 30 / 255 }
local STEP = 0.5                           -- s between looks at where you stand
local MOVE = 3                             -- yards: a smaller move lays nothing again
local NEAR_FIRE = 25                       -- yards: within this of a fire, at a camp fire your light stays at it
local FIRE_KINDS = { fire = true, bonfire = true, brazier = true }
local STAND_FIRE = 10                      -- yards: standing this near a camp fire (no buff needed) is being at it
local CAMP_KINDS = { fire = true, bonfire = true }

-- Your lamp reads the ground (the user from the car, 26 Nov: "it needs to react pretty sensitively ... or else it's
-- going to be kind of like a vague shaped light that covers a vague area"). Each of the eight sectors walks out along
-- its bearing (three rays, 15 degrees apart) over the zone's heights (Data\NightGround.lua, every 20 yards):
-- a climb eats the light's reach, a way down lengthens it ("down the slope it should reach a little bit further, and
-- it should fade a little bit fainter ... up the slope it reaches a bit shorter and it stops a bit more abruptly"),
-- and past a crest it dies fast. Its fall-off follows: abrupt after a climb, a long faint tail down (LampWedge<s>p<f>,
-- never a line). A valley funnels it: a sector walled in on both sides takes more light ("It won't really climb that
-- far up the hillside, but it will concentrate it ... narrower ... brighter"). Zoomed in toward half, the light
-- gathers round you, and catches the buildings near you: a building's far side throws a shadow from your lamp, its
-- near wall takes the light (Data\NightHouses.lua; "maybe it would be cool, maybe not, but we don't really know
-- until we try"). Bench: the ground, its say (sense), the gathering, the buildings.
local GROUND_STEP = 10                     -- yards between the heights read along a bearing
local RAYS = { -15, 0, 15 }                -- degrees round each sector's middle
local UP, DOWN = 2.6, 0.9                  -- a yard up a slope of 0.3 costs 1.8 yards of reach; down one, 0.73
local STEEPEST_DOWN = 0.45                 -- (a cliff down lengthens it no more than a steep slope)
local OVER = 2.5                           -- past a crest (3 yards under the highest point on the way): a yard costs this more
local LONGEST, SHORTEST = 1.6, 0.3         -- a sector's reach, a share of the lamp's: all the way down, walled in
local FUNNEL = 0.8                         -- walled in on both sides, the way along the valley takes up to this much more
local GATHER_FROM, GATHER_AT = 0.15, 0.5   -- the map's zoom (0 out, 1 closest): the light starts to gather, gathered
local GATHERED = 1.25                      -- gathered, the light this much stronger (its reach shorter by the bench's share)
local HOUSES_MOST = 10                     -- the nearest buildings in your light that catch it
local SHADOW, WALL = 0.45, 0.28            -- a building's shadow (laid over in the shade), its lit wall (added)
local WALL_THICK = 12                      -- yards (a soft glow on the near side, not a line)

local function Cfg() return ns.NightCfg and ns.NightCfg() or {} end

-- Plain reckoning (tools\night_dry_run.lua) ------------------------------------------------------------------

-- the three layers a sector shows, by the relief's names: lit, away, cast
function ns.NightLampSector(s)
    return "D" .. ((s + 4) % 8), "D" .. s, "C" .. ((s + 4) % 8)
end

-- the lamp's box on the map (shares) and on the zone's picture (its texture coords), for a lamp at x, y (map shares),
-- reach in yards; l, r, t, b where the picture lies on the map; wide, tall the zone picture's yards
function ns.NightLampBox(x, y, reach, l, r, t, b, wide, tall)
    local rx = reach / (wide * (r - l))
    local ry = reach / (tall * (b - t))
    local x0, x1, y0, y1 = x - rx, x + rx, y - ry, y + ry
    return x0, y0, x1, y1, l + (r - l) * x0, l + (r - l) * x1, t + (b - t) * y0, t + (b - t) * y1
end

-- the shade's colour: the zone's own shade by day, most of the way to the night (B's mix(tones[0], NIGHT, 0.65))
function ns.NightLampShade(mapID)
    local tone = ns.ReliefTones and ns.ReliefTones[mapID]
    local own = tone and tone[1] or UMBER
    return { own[1] * 0.35 + NIGHT[1] * 0.65, own[2] * 0.35 + NIGHT[2] * 0.65, own[3] * 0.35 + NIGHT[3] * 0.65 }
end

-- one row of the zone's heights from tools\night_ground.py's letters: each the step from the one before (the row
-- starts from 0) in half yards, or '!' and three letters for the height itself. Yards, from the left; and how many
local LETTERS = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz+/"
local VAL = {}
for i = 1, #LETTERS do VAL[LETTERS:byte(i)] = i - 1 end
local BANG = ("!"):byte()
function ns.NightGroundDecode(s)
    local out, prev, i, k, len = {}, 0, 1, 0, #s
    while i <= len do
        local c = s:byte(i)
        if c == BANG then
            local a, b, d = s:byte(i + 1, i + 3)
            prev = VAL[a] * 4096 + VAL[b] * 64 + VAL[d] - 131072
            i = i + 4
        else
            prev = prev + VAL[c] - 32
            i = i + 1
        end
        k = k + 1
        out[k] = prev * 0.5
    end
    return out, k
end

-- a zone's heights to read: g = { cols, rows, { a string a row } } as Data\NightGround.lua has it. Rows are
-- unpacked as they are first read (round you: about fifty), never the whole zone at once (the Barrens' 172,000
-- heights in one go were a hitch as you crossed into it at night: critic-code, 26 Nov)
function ns.NightGroundOpen(g)
    return { cols = g[1], rows = g[2], src = g[3], row = {} }
end
local function Row(g, j)
    local r = g.row[j]
    if r == nil then
        local s = g.src[j + 1]
        local h, n
        if s then h, n = ns.NightGroundDecode(s) end
        r = (h and n == g.cols) and h or false
        g.row[j] = r
    end
    return r or nil
end

-- the height (yards) at X, Y yards over the zone's picture, between the four heights round it; nil off the picture
function ns.NightGroundAt(g, X, Y, wide, tall)
    local cx, cy = X / wide * (g.cols - 1), Y / tall * (g.rows - 1)
    if cx < 0 or cy < 0 or cx > g.cols - 1 or cy > g.rows - 1 then return nil end
    local i, j = math.min(math.floor(cx), g.cols - 2), math.min(math.floor(cy), g.rows - 2)
    local up, down = Row(g, j), Row(g, j + 1)
    if not (up and down) then return nil end
    local fx, fy = cx - i, cy - j
    return (up[i + 1] * (1 - fx) + up[i + 2] * fx) * (1 - fy) + (down[i + 1] * (1 - fx) + down[i + 2] * fx) * fy
end

-- the ground read round you, from H(X, Y) (yards; nil off the land) at X, Y, for a lamp reaching R0 yards, sense
-- the bench's say (1 as made, 0 the ground says nothing): for each sector 0..7 (0 the map's top, clockwise) its
-- reach in yards, its fall-off (0 abrupt .. 4 the longest, faintest tail; 2 the round lamp's) and its light (a share)
function ns.NightLampRead(H, X, Y, R0, sense)
    local reach, fall, gain = {}, {}, {}
    local h0 = H and H(X, Y)
    if not h0 or not sense or sense <= 0 then
        for s = 0, 7 do reach[s], fall[s], gain[s] = R0, 2, 1 end
        return reach, fall, gain
    end
    for s = 0, 7 do
        local sumR, sumRise = 0, 0
        for _, off in ipairs(RAYS) do
            local a = math.rad(s * 45 + off)
            local ux, uy = math.sin(a), -math.cos(a)
            local budget, d, prev, top, far = R0, 0, h0, h0, R0 * LONGEST
            while d < far do
                local nd = math.min(far, d + GROUND_STEP)
                local step = nd - d
                local h = H(X + ux * nd, Y + uy * nd) or prev
                local slope = (h - prev) / step
                local cost
                if slope >= 0 then cost = 1 + sense * UP * slope
                else cost = 1 - sense * DOWN * math.min(-slope, STEEPEST_DOWN) end
                if h > top then top = h
                elseif top - h > 3 and top > h0 + 3 then cost = cost + sense * OVER end
                cost = math.max(cost, 1 / LONGEST)
                if step * cost >= budget then
                    d = d + budget / cost
                    prev = h
                    break
                end
                budget, d, prev = budget - step * cost, nd, h
            end
            d = math.max(d, R0 * SHORTEST)
            sumR, sumRise = sumR + d, sumRise + (prev - h0)
        end
        reach[s] = sumR / #RAYS
        local m = sumRise / #RAYS / reach[s]             -- (the mean slope out to where the light ends)
        fall[s] = math.max(0, math.min(4, math.floor(2.5 - sense * m / 0.07)))
    end
    for s = 0, 7 do
        local o = reach[s] / R0
        local sides = (math.min(1, reach[(s + 2) % 8] / R0) + math.min(1, reach[(s + 6) % 8] / R0)) / 2
        -- (downhill fainter; uphill a little brighter only, its light caught short: the user asked for "shorter" and
        -- "more abruptly" there, not brighter. critic-code, 26 Nov)
        local g = (1 + FUNNEL * sense * (1 - sides) * math.min(1, o)) * math.max(0.8, math.min(1.1, o ^ -0.4))
        gain[s] = math.max(0.6, math.min(1.8, g))
    end
    return reach, fall, gain
end

-- how far the map's zoom has gathered your light: 0 zoomed out, 1 from about half in
function ns.NightLampGathered(zoom)
    local t = math.max(0, math.min(1, ((zoom or 0) - GATHER_FROM) / (GATHER_AT - GATHER_FROM)))
    return t * t * (3 - 2 * t)
end

-- your light at bearing deg (0 the map's top, clockwise) d yards from you: between the two sectors round it
function ns.NightLampAt(reach, gain, deg, d)
    local sf = (deg % 360) / 45
    local s0 = math.floor(sf) % 8
    local s1, f = (s0 + 1) % 8, sf - math.floor(sf)
    local R = reach[s0] * (1 - f) + reach[s1] * f
    local t = d / R
    if t >= 1 then return 0, R end
    return (1 - t * t) ^ 2 * (gain[s0] * (1 - f) + gain[s1] * f), R
end

-- Drawing -------------------------------------------------------------------------------------------------------

local tex, masks = {}, {}
local SECTOR_TEX = { "away", "again", "cast", "lit", "flat" }      -- (a sector's five textures, each through its wedge)
local made, shown = false, false
local laidKey, laidMode, why
local flashFrame, flashTex, flashLeft = nil, nil, 0

-- an error said once a session (ns.Report keeps each in the saved data: twice a second would fill it. critic-code)
local told = {}
local function Once(err)
    err = tostring(err)
    if told[err] or not ns.Report then return end
    told[err] = true
    pcall(ns.Report, "NightLamp", err)
end

local function Smooth(t)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    return t
end

-- a sector's wedge at a fall-off (0..4; 2 the plain picture): one mask each, made the first time it is wanted, its
-- picture set once here and never again (the walked paint, 6 Dec: a mask laid and shown, given a new picture at a
-- later laying, can leave the textures behind it drawing nothing though every Get says shown)
local function Wedge(host, s, f)
    local k = "w" .. s .. "p" .. f
    local m = masks[k]
    if not m then
        m = host:CreateMaskTexture()
        m:SetTexture(ART .. "LampWedge" .. s .. (f == 2 and "" or ("p" .. f)), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        masks[k] = m
    end
    return m
end

local function Make(host)
    if made then return end
    made = true
    for s = 0, 7 do Wedge(host, s, 2) end            -- (the plain fall-off first, as before; Lay moves a sector on)
    local round = host:CreateMaskTexture()
    round:SetTexture(ART .. "LampRound", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    masks.round = round
    local core = host:CreateMaskTexture()
    core:SetTexture(ART .. "LampRound", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    masks.core = core
    local hole = host:CreateMaskTexture()
    hole:SetTexture(ART .. "LampHole", "CLAMP", "CLAMP")      -- (its edge carries on outside: the rest of the sheet)
    masks.hole = hole
    local function T(name, blend, sub, mask)
        local t = Smooth(host:CreateTexture(nil, "ARTWORK", nil, sub))
        t:SetBlendMode(blend)
        t:AddMaskTexture(mask)
        t.lampMask = mask
        tex[name] = t
        return t
    end
    -- (over the night's light, BORDER, as B lit tonight's map; under the windows' bloom, ARTWORK 0, and the points)
    T("dark", "BLEND", -8, hole)
    for s = 0, 7 do
        T("away" .. s, "BLEND", -7, Wedge(host, s, 2))
        T("again" .. s, "BLEND", -7, Wedge(host, s, 2))
        T("cast" .. s, "BLEND", -7, Wedge(host, s, 2))
    end
    T("steep", "BLEND", -7, round)
    for s = 0, 7 do T("lit" .. s, "ADD", -6, Wedge(host, s, 2)) end
    -- (the faint flat glow in the sectors too, so it takes the ground's shape: a round one read as "a vague area")
    for s = 0, 7 do
        T("flat" .. s, "ADD", -6, Wedge(host, s, 2))
        tex["flat" .. s]:SetColorTexture(1, 1, 1, 1)
    end
    T("core", "ADD", -6, core)
    tex.dark:SetColorTexture(0, 0, 0, 1)
    tex.core:SetColorTexture(1, 1, 1, 1)
    -- the buildings near you: a shadow each (laid over in the shade) and a lit near wall (added); no mask
    for i = 1, HOUSES_MOST do
        local sh = Smooth(host:CreateTexture(nil, "ARTWORK", nil, -7))
        sh:SetBlendMode("BLEND")
        sh:SetTexture(ART .. "LampShadow", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        tex["shadow" .. i] = sh
        local wl = Smooth(host:CreateTexture(nil, "ARTWORK", nil, -6))
        wl:SetBlendMode("ADD")
        wl:SetTexture(ART .. "LampWall", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        tex["wall" .. i] = wl
    end
end

-- the zone's heights (one zone kept)
local ground = {}
local function Ground(mapID)
    local g = ns.NightGround and ns.NightGround[mapID]
    if not g then return nil end
    if ground.from ~= g then ground.from, ground.g = g, ns.NightGroundOpen(g) end
    return ground.g
end

-- a texture laid as a turned rectangle: o the yards (over the zone's picture) where its top left corner lies, e and f
-- the yards its width and its height run along; laid in the box round it, the picture turned inside by its coords
local function Turned(t, host, ox, oy, ex, ey, fx, fy, l, r, tp, b, wide, tall)
    local xs = { ox, ox + ex, ox + fx, ox + ex + fx }
    local ys = { oy, oy + ey, oy + fy, oy + ey + fy }
    local x0, x1 = math.min(xs[1], xs[2], xs[3], xs[4]), math.max(xs[1], xs[2], xs[3], xs[4])
    local y0, y1 = math.min(ys[1], ys[2], ys[3], ys[4]), math.max(ys[1], ys[2], ys[3], ys[4])
    local det = ex * fy - ey * fx
    if math.abs(det) < 1e-6 then return t:Hide() end
    local function UV(px, py)
        local dx, dy = px - ox, py - oy
        return (dx * fy - dy * fx) / det, (dy * ex - dx * ey) / det
    end
    local w, h = host:GetWidth(), host:GetHeight()
    t:ClearAllPoints()
    -- (l, r, tp, b: where the map's edges fall on the picture, Relief.lua's Coords; a picture share u is the map's
    -- (u - l) / (r - l), as Night.lua's ToMap. critic-code, 26 Nov: the first cut had it the wrong way round)
    t:SetPoint("TOPLEFT", host, "TOPLEFT", (x0 / wide - l) / (r - l) * w, -(y0 / tall - tp) / (b - tp) * h)
    t:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", (x1 / wide - l) / (r - l) * w, -(y1 / tall - tp) / (b - tp) * h)
    local a1, a2 = UV(x0, y0)
    local b1, b2 = UV(x0, y1)
    local c1, c2 = UV(x1, y0)
    local d1, d2 = UV(x1, y1)
    t:SetTexCoord(a1, a2, b1, b2, c1, c2, d1, d2)
    t:Show()
end

-- MapHour.lua's flat lamp rests while ours is drawn, and while you are dead (no lamp then)
local function Shown(on)
    if on == shown then return end
    shown = on
    if ns.UpdateMapHour then pcall(ns.UpdateMapHour) end
end

local function HideAll(reason)
    why = reason
    laidKey = nil
    if not shown then return end
    for _, t in pairs(tex) do t:Hide() end
    Shown(false)
end

-- is the player at a camp fire: Forever's camp aura or a fire's warmth (Cozy Fire), read on UNIT_AURA only
local atFire = false
local fireSpell                -- the aura's spell that last said "at a fire" (asked for by itself in a fight)
local function FireAura(name, spellId)
    local n = (name or ""):lower()
    return spellId == 7353 or n:find("cozy fire", 1, true) or n:find("campfire", 1, true) or n:find("camp fire", 1, true)
end

local function ReadAuras()
    local was = atFire
    local c = Cfg()
    if not c.on then
        atFire = false
        return was ~= atFire
    end
    local map, book = BattlefieldMapFrame, _G.WaymarkNotebook
    if not ((map and map:IsShown()) or (book and book:IsShown())) then return false end    -- (read as it opens)
    if (InCombatLockdown and InCombatLockdown()) or (UnitAffectingCombat and UnitAffectingCombat("player")) then
        -- (in a fight on Forever reading by index is refused: the aura that gave the last answer is asked for by its
        -- spell, which answers, on or off; Cozy Fire's too; else the last answer stays till the fight ends)
        local by = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
        if by then
            local spell = fireSpell or 7353
            local ok, a = pcall(by, spell)
            if ok then
                atFire = a ~= nil and true or (fireSpell == nil and atFire) or false
                if a then fireSpell = spell end
            end
        end
        return was ~= atFire
    end
    atFire, fireSpell = false, nil
    local get = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    for i = 1, 40 do
        local name, spellId
        if get then
            local ok, a = pcall(get, "player", i, "HELPFUL")
            if not ok or not a then break end
            name, spellId = a.name, a.spellId
        elseif UnitBuff then
            local n, _, _, _, _, _, _, _, _, id = UnitBuff("player", i)
            if not n then break end
            name, spellId = n, id
        else
            break
        end
        if FireAura(name, spellId) then
            atFire, fireSpell = true, spellId
            break
        end
    end
    return was ~= atFire
end

-- (Lab\NightFlicker.lua: a camp's warmth is a fire near you)
function ns.NightAtFire() return atFire end

-- the fire you sit at: the nearest fire of the night's own (baked, or placed by hand) within NEAR_FIRE yards, or nil
local function NearFire(mapID, x, y, wide, tall, l, r, t, b, within, which)
    within, which = within or NEAR_FIRE, which or FIRE_KINDS
    local best, bestD
    local function Try(u, v)
        local fx, fy = ns.NightToMap(u, v, l, r, t, b)
        local d = math.sqrt(((fx - x) * wide * (r - l)) ^ 2 + ((fy - y) * tall * (b - t)) ^ 2)
        if d < within and (not bestD or d < bestD) then best, bestD = { fx, fy }, d end
    end
    local pts, kinds = ns.NightPoints and ns.NightPoints[mapID] or {}, ns.NightKinds or {}
    for i = 1, #pts - 2, 3 do
        if which[kinds[pts[i]]] then Try(pts[i + 1] / 10000, pts[i + 2] / 10000) end
    end
    -- (the fires placed by hand: the Lab's store, Night.lua ns.NightLabCfg; none without the Lab)
    for _, f in ipairs(ns.NightFires and ns.NightLabCfg and ns.NightFires(ns.NightLabCfg().campFires) or {}) do
        if f.map == mapID then Try(f.x, f.y) end
    end
    return best
end

local function Dark()
    if not ns.MapHourTint then return 0 end
    local _, _, _, dark = ns.MapHourTint()
    return dark or 0
end

-- the lamp's state now: nil and why not; else mapID, the lamp's x, y on the map, the mode, the dark, the host and
-- where the zone's picture lies
local function State()
    local c = Cfg()
    if not c.on then return nil, "the night is off" end
    if c.lamp == false then return nil, "switched off" end
    if ns.NightGhost and ns.NightGhost() then return nil, "you are dead (no lamp then)" end
    local host = ns.NightHost and ns.NightHost()
    if not (host and host:IsShown()) then return nil, "the night is not shown on this map" end
    local map = BattlefieldMapFrame
    local mapID = map and map:IsShown() and map:GetMapID()
    local box = mapID and ns.ReliefZones and ns.ReliefZones[mapID]
    if not box then return nil, "no shaded land for this map" end
    -- (Ironforge, the Undercity: the painting does not lie where the land does, so the shaded land rests there)
    if ns.ReliefPaintedOff and ns.ReliefPaintedOff[mapID] then return nil, "the shaded land rests on this map" end
    local dark = Dark()
    if dark < 0.05 then return nil, "it is day" end
    local pos = C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(mapID, "player")
    local x, y
    if pos then x, y = pos:GetXY() end
    if not (x and y) or (x == 0 and y == 0) or x < 0 or x > 1 or y < 0 or y > 1 then return nil, "you are not on this map" end
    local l, r, t, b = 0, 1, 0, 1
    if ns.ReliefCoords then l, r, t, b = ns.ReliefCoords(mapID, box) end
    local wide, tall = box[4] - box[2], box[3] - box[1]
    local mode = WALK
    if atFire or ns.NightCampPretend then
        local f = NearFire(mapID, x, y, wide, tall, l, r, t, b)
        mode = CAMP
        if f then x, y = f[1], f[2] end
    else
        -- (the user in game, 26 Nov: "Map reacts when i sit at the campfire, not stand near, no buff from only nearby
        -- in forever". So standing by a camp fire the night knows is at a camp fire too; not a brazier: a town's
        -- streets would flick it on and off)
        local f = NearFire(mapID, x, y, wide, tall, l, r, t, b, STAND_FIRE, CAMP_KINDS)
        if f then mode, x, y = CAMP, f[1], f[2] end
    end
    return mapID, x, y, mode, dark, host, l, r, t, b, wide, tall
end

-- the last reading, for /night info
local lastRead

-- The painter's houses (Data\PaintedHouses.lua; without it, the game's
-- buildings, NightHouses, below. The painted names finder's one list, 26 Nov; Waymark main's
-- pick 1): his houses and towers, in the painting's 0-1, as NightHouses' yards over the shaded land's picture
-- ({ x, y, half wide, half tall, ... }), so the light catches the houses you see drawn and not the game's own,
-- which in Darkshire stand off them and threw their shadows on the painted road. Made once a zone and coords.
local paintedFor, paintedList
local function Painted(mapID, l, r, t, b, wide, tall)
    local src = ns.PaintedHouses and ns.PaintedHouses[mapID]
    if not src then return nil end
    local key = table.concat({ mapID, l, r, t, b, wide, tall }, ":")
    if paintedFor ~= key then
        paintedFor, paintedList = key, {}
        for i = 1, #src - 5, 6 do
            if src[i + 5] == "house" or src[i + 5] == "tower" then
                local x0, y0 = (l + (r - l) * src[i]) * wide, (t + (b - t) * src[i + 1]) * tall
                local x1, y1 = (l + (r - l) * src[i + 2]) * wide, (t + (b - t) * src[i + 3]) * tall
                local n = #paintedList
                paintedList[n + 1], paintedList[n + 2] = (x0 + x1) / 2, (y0 + y1) / 2
                paintedList[n + 3], paintedList[n + 4] = math.abs(x1 - x0) / 2, math.abs(y1 - y0) / 2
            end
        end
    end
    return paintedList
end
ns.NightLampPainted = Painted          -- (tools\night_dry_run.lua)

-- the buildings near you catch your light: a shadow thrown away from you, the near wall lit
local function Houses(mapID, X, Y, reach, gain, amount, mode, k, shade, host, l, r, t, b, wide, tall)
    -- (the painter's houses where the finder found them; the game's buildings with the bench's switch off, or
    -- where the painting has none)
    local list = Cfg().painted ~= false and Painted(mapID, l, r, t, b, wide, tall)
    if not list or #list == 0 then list = ns.NightHouses and ns.NightHouses[mapID] end
    local near = {}
    if list and amount > 0.02 then
        local far = 0
        for s = 0, 7 do far = math.max(far, reach[s]) end
        for i = 1, #list - 3, 4 do
            local dx, dy = list[i] - X, list[i + 1] - Y
            if math.abs(dx) < far and math.abs(dy) < far then
                local d = math.sqrt(dx * dx + dy * dy)
                if d < far and d > math.max(list[i + 2], list[i + 3]) then near[#near + 1] = { d, i } end
            end
        end
        table.sort(near, function(p, q) return p[1] < q[1] end)
    end
    local laid = 0
    for _, p in ipairs(near) do
        if laid >= HOUSES_MOST then break end
        local d, i = p[1], p[2]
        local hx, hy = list[i + 2], list[i + 3]
        local ux, uy = (list[i] - X) / d, (list[i + 1] - Y) / d
        local deg = math.deg(math.atan2(ux, -uy))
        local light, R = ns.NightLampAt(reach, gain, deg, d)
        if light > 0.04 then
            laid = laid + 1
            local px, py = -uy, ux                                    -- (across your light's way)
            local half = hx * math.abs(uy) + hy * math.abs(ux)        -- (half the building's width as you see it)
            local deep = hx * math.abs(ux) + hy * math.abs(uy)        -- (from its middle to its near wall)
            local long = math.max(deep * 2, math.min(R - d + deep, 3 * math.max(half, deep) + 10))
            local across = half / (0.27 + 0.19 * deep / long)        -- (the shadow as wide as the building)
            Turned(tex["shadow" .. laid], host, list[i] - px * across / 2, list[i + 1] - py * across / 2,
                px * across, py * across, ux * long, uy * long, l, r, t, b, wide, tall)
            tex["shadow" .. laid]:SetVertexColor(shade[1], shade[2], shade[3], math.min(1, SHADOW * light * amount * k))
            local cx, cy = list[i] - ux * deep, list[i + 1] - uy * deep
            local along = half * 2.2
            Turned(tex["wall" .. laid], host, cx - px * along / 2 - ux * WALL_THICK / 2, cy - py * along / 2 - uy * WALL_THICK / 2,
                px * along, py * along, ux * WALL_THICK, uy * WALL_THICK, l, r, t, b, wide, tall)
            tex["wall" .. laid]:SetVertexColor(mode.color[1], mode.color[2], mode.color[3], math.min(1, WALL * light * amount * k))
        end
    end
    for j = laid + 1, HOUSES_MOST do
        tex["shadow" .. j]:Hide()
        tex["wall" .. j]:Hide()
    end
    return laid
end

local function Lay()
    local mapID, x, y, mode, dark, host, l, r, t, b, wide, tall = State()
    if not mapID then return HideAll(x) end
    why = nil
    local c = Cfg()
    local map = BattlefieldMapFrame
    -- (how far in the map is zoomed, 0, then 1 from about half in: the light gathers by the bench's share; the
    -- buildings catch it by this alone, whatever the share)
    local gathered = ns.NightLampGathered(ns.ZoomFraction and ns.ZoomFraction(map) or 0)
    -- (again only on a move of a few yards, another zone or mode, a step of the dark or of the zoom's gathering)
    local key = table.concat({ mapID, math.floor(x * wide * (r - l) / MOVE), math.floor(y * tall * (b - t) / MOVE),
                               mode == CAMP and "camp" or "walk", math.floor(dark * 20), math.floor(gathered * 10 + 0.5),
                               l, r, t, b }, ":")
    if key == laidKey and shown then return end
    laidKey, laidMode = key, mode
    Make(host)
    local w, h = host:GetWidth(), host:GetHeight()
    -- the ground read round you (where the lamp stands, in yards over the zone's picture)
    local pull = (c.gather or 45) / 100 * gathered
    local R0 = mode.reach * (1 - pull)
    local X, Y = (l + (r - l) * x) * wide, (t + (b - t) * y) * tall       -- (Night.lua's ToPicture, in yards)
    local g = c.ground ~= false and Ground(mapID)
    local H = g and function(px, py) return ns.NightGroundAt(g, px, py, wide, tall) end
    local reach, fall, gain = ns.NightLampRead(H, X, Y, R0, (c.sense or 100) / 100)
    local far = 0
    for s = 0, 7 do far = math.max(far, reach[s]) end
    lastRead = { reach = reach, fall = fall, gain = gain, R0 = R0, gathered = gathered, ground = H and true }
    local function BoxAt(o, yards)
        local x0, y0, x1, y1 = ns.NightLampBox(x, y, yards, l, r, t, b, wide, tall)
        o:ClearAllPoints()
        o:SetPoint("TOPLEFT", host, "TOPLEFT", x0 * w, -y0 * h)
        o:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", x1 * w, -y1 * h)
    end
    -- (each sector's layers and mask cut to its own reach, its fall-off its own: no more drawn than shows. critic-
    -- code, 26 Nov. The steepness and the camp's hole to the lamp's own reach)
    -- (a fall-off that moves takes the sector's five textures to the wedge mask of that fall-off; no mask is given a
    -- new picture, see Wedge)
    for s = 0, 7 do
        local m = Wedge(host, s, fall[s])
        BoxAt(m, reach[s])
        for _, name in ipairs(SECTOR_TEX) do
            local t = tex[name .. s]
            local old = t.lampMask
            if old ~= m then
                if old then t:RemoveMaskTexture(old) end
                t:AddMaskTexture(m)
                t.lampMask = m
            end
        end
    end
    BoxAt(masks.round, R0)
    BoxAt(masks.hole, R0)
    -- (the core: the same round fall-off on a smaller box round you)
    BoxAt(masks.core, R0 * mode.coreShare)
    BoxAt(tex.core, R0 * mode.coreShare)
    local strong = 1 + (GATHERED - 1) * pull / 0.45
    tex.core:SetVertexColor(mode.color[1], mode.color[2], mode.color[3], mode.core * dark * strong)
    tex.core:Show()
    local shade = ns.NightLampShade(mapID)
    local k = mode.strength * dark * strong
    local u0, u1, v0, v1, R
    local function Layer(t, file, rr, g, bb, a)
        t:SetTexture(RELIEF .. mapID .. file, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
        t:SetTexCoord(u0, u1, v0, v1)
        BoxAt(t, R)
        t:SetVertexColor(rr, g, bb, math.min(1, a))
        t:Show()
    end
    for s = 0, 7 do
        local lit, away, cast = ns.NightLampSector(s)
        local ks = k * gain[s]
        R = reach[s]
        u0, u1, v0, v1 = select(5, ns.NightLampBox(x, y, R, l, r, t, b, wide, tall))
        Layer(tex["away" .. s], away, shade[1], shade[2], shade[3], AWAY * ks)
        Layer(tex["again" .. s], away, shade[1], shade[2], shade[3], (AWAY - 1) * ks)
        Layer(tex["cast" .. s], cast, shade[1], shade[2], shade[3], CAST * ks)
        Layer(tex["lit" .. s], lit, mode.color[1], mode.color[2], mode.color[3], mode.lit * ks)
        local flat = tex["flat" .. s]
        BoxAt(flat, R)
        flat:SetVertexColor(mode.color[1], mode.color[2], mode.color[3], math.min(1, mode.flat * dark * strong * gain[s]))
        flat:Show()
    end
    -- (the steepness on the lamp's own round box: the shade's share, as before)
    local _, _, _, _, su0, su1, sv0, sv1 = ns.NightLampBox(x, y, R0, l, r, t, b, wide, tall)
    tex.steep:SetTexture(RELIEF .. mapID .. "LT", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    tex.steep:SetTexCoord(su0, su1, sv0, sv1)
    BoxAt(tex.steep, R0)
    tex.steep:SetVertexColor(shade[1], shade[2], shade[3], math.min(1, STEEP * k))
    tex.steep:Show()
    lastRead.houses = Houses(mapID, X, Y, reach, gain, c.houses ~= false and gathered or 0, mode, k, shade, host,
        l, r, t, b, wide, tall)
    tex.dark:ClearAllPoints()
    tex.dark:SetAllPoints(host)
    tex.dark:SetAlpha(mode.darker * dark)
    tex.dark:SetShown(mode.darker > 0)
    -- (the client redraws a masked texture late after it moves or shows again, until the next zoom: ZoneArt.lua's
    -- lesson. Each mask taken off and put on again)
    for _, t in pairs(tex) do
        local m = t.lampMask
        if m then
            t:RemoveMaskTexture(m)
            t:AddMaskTexture(m)
        end
    end
    Shown(true)
end

-- MapHour.lua's flat lamp rests while this one is drawn, and while you are dead with the death light on
function ns.LabLampOn()
    return shown or (Cfg().lamp ~= false and ns.NightGhost and ns.NightGhost()) or false
end

function ns.NightLampRefresh()
    laidKey = nil
    local ok, err = pcall(Lay)
    if not ok then Once(err) end
end

-- /night info's line
function ns.NightLampInfo()
    if shown then
        local line = ("your lamp: drawn, %s, %d yards round you."):format(laidMode == CAMP and "at a camp fire" or "walking",
            lastRead and lastRead.R0 or (laidMode or WALK).reach)
        if lastRead and lastRead.ground then
            local ways, NAMES = {}, { "N", "NE", "E", "SE", "S", "SW", "W", "NW" }
            for s = 0, 7 do
                ways[#ways + 1] = ("%s %d%s"):format(NAMES[s + 1], lastRead.reach[s],
                    lastRead.gain[s] > 1.05 and "+" or lastRead.gain[s] < 0.95 and "-" or "")
            end
            line = line .. " It reads the ground: " .. table.concat(ways, ", ") .. " yards (+ brighter, - fainter)."
        else
            line = line .. " The ground says nothing here."
        end
        if lastRead and lastRead.gathered > 0 then
            line = line .. (" Gathered round you %d%%, %d buildings catch it."):format(lastRead.gathered * 100, lastRead.houses or 0)
        end
        return line
    end
    return "your lamp: not drawn" .. (why and (": " .. why) or "") .. "."
end

-- the breath of light as you come back from the dead (the game flashes as you take your body again)
local function Flash()
    local map = BattlefieldMapFrame
    if not (map and map:IsShown() and map.GetCanvas) or Cfg().death == false or not Cfg().on then return end
    if not flashFrame then
        flashFrame = CreateFrame("Frame", nil, map:GetCanvas())
        flashFrame:SetAllPoints(map:GetCanvas())
        flashFrame.bfiOwn, flashFrame.bfiNoHour = true, true
        flashTex = flashFrame:CreateTexture(nil, "OVERLAY")
        flashTex:SetAllPoints(flashFrame)
        flashTex:SetColorTexture(1, 1, 1, 1)
        flashTex:SetBlendMode("ADD")
        flashFrame:SetScript("OnUpdate", function(_, e)
            flashLeft = flashLeft - e
            if flashLeft <= 0 then flashFrame:Hide() return end
            flashTex:SetAlpha(0.45 * (flashLeft / 1.2) ^ 2)
        end)
    end
    -- (at "flash", the hour's lamp's level: over the land, under the ink and the pins)
    local level = ns.ArtLevel and ns.ArtLevel(map, "flash") or map:GetCanvas():GetFrameLevel() + 3
    if flashFrame:GetFrameLevel() ~= level then flashFrame:SetFrameLevel(level) end
    flashLeft = 1.2
    flashTex:SetAlpha(0.45)
    flashFrame:Show()
end

-- dead or alive again (an event, or the bench's pretend): the map's tint, the relief's tones, the night and the lamp
-- laid again; alive again, the breath of light
local wasGhost = false
function ns.NightGhostCheck()
    local ghost = ns.NightGhost and ns.NightGhost() or false
    if ghost == wasGhost then return end
    local back = wasGhost and not ghost
    wasGhost = ghost
    if ns.NightRefresh then ns.NightRefresh() end
    if ns.UpdateMapHour then pcall(ns.UpdateMapHour) end
    if ns.ReliefRefresh then pcall(ns.ReliefRefresh) end
    ns.NightLampRefresh()
    if back then pcall(Flash) end
end

local since, hooked = 0, false
local ticker = ns.TimedFrame and ns.TimedFrame("Night lamp") or CreateFrame("Frame")
ticker:RegisterUnitEvent("UNIT_AURA", "player")
ticker:RegisterEvent("PLAYER_ENTERING_WORLD")
ticker:RegisterEvent("PLAYER_DEAD")
ticker:RegisterEvent("PLAYER_ALIVE")
ticker:RegisterEvent("PLAYER_UNGHOST")
ticker:RegisterEvent("PLAYER_REGEN_ENABLED")           -- (the fight over: the auras read whole again)
ticker:SetScript("OnEvent", function(_, ev)
    if ev == "UNIT_AURA" or ev == "PLAYER_ENTERING_WORLD" or ev == "PLAYER_REGEN_ENABLED" then
        local ok, changed = pcall(ReadAuras)
        if ok and changed then ns.NightLampRefresh() end
        if ev ~= "PLAYER_ENTERING_WORLD" then return end
    end
    ns.NightGhostCheck()
end)
ticker:SetScript("OnUpdate", function(_, e)
    since = since + e
    if since < STEP then return end
    since = 0
    local map = BattlefieldMapFrame
    if not (WaymarkDB and map) then return end
    -- (laid at once as the map opens or turns to another zone: else for half a second the hour's flat lamp showed,
    -- or the old zone's slopes on the new zone's map. critic-code, 26 Nov)
    if not hooked and map.OnMapChanged then
        hooked = true
        hooksecurefunc(map, "OnMapChanged", function() C_Timer.After(0, ns.NightLampRefresh) end)
        map:HookScript("OnShow", function()
            C_Timer.After(0, function()
                pcall(ReadAuras)
                ns.NightLampRefresh()
            end)
        end)
    end
    -- (the map shut: nothing to put away, the canvas hides the host with it; MapHour's flat lamp stays resting)
    if not map:IsShown() then return end
    -- (dead or alive again, the death light switched, the night switched: a flag compared, work only on a change)
    ns.NightGhostCheck()
    local ok, err = pcall(Lay)
    if not ok then Once(err) end
end)

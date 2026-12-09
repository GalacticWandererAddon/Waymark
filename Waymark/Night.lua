local _, ns = ...

-- The map's night (Lab, 2026-11-24; out of the Lab 2026-12-07, Forever; Era leaves it out): after dusk the zone map
-- is lit by the world's own lights. The user, on the hunt's pictures: "Oh, yes, the maps night is amazing." Of the
-- light in the land: "Some lights maybe it doesn't make sense to show, they're not aesthetic, you know, but they need
-- to be in the land and reflect off the map." Notes: desk\notes\the-maps-night.md. Pictures: mockups\night\.
-- The move out (the user, 7 Dec: "Map night comes out of the lab now ... Leave the fire on the book, and the flame on
-- the map in the lab"): its settings are the addon's own, ns.db.night (BattlefieldInfo.lua DEFAULTS, the same as
-- DEFAULT here, which only stands in before the settings are read), carried over once from the Lab's store. What
-- stays in the Lab reads the Lab's store, WaymarkDB.lab.night (ns.NightLabCfg): a fire's light on the sheet
-- (Lab\NightFlicker.lua), the camp fires placed by hand, and /night, a developer's command registered only where
-- the Lab is loaded. Without the Lab none of them is there, and the night draws as its defaults say.
--
-- Three parts:
--   the light in the land   one baked picture a zone (Media\Night\L<uiMap>.blp, tools\night_bake.py): the light
--                           every lamp post, lantern, torch, brazier, camp fire and lava pool the game's terrain files
--                           place lays on the painted map, shaped by the shaded land's own layers (a slope turned to a
--                           light takes it, the land's own shadow stays dark). Added over the art and the shaded land;
--                           its strength is the hour's dark (MapHour.lua), so it comes on at dusk. One texture.
--   points                  a few of the lights drawn as small pale points, paler than any quest pin. Which ones is the
--                           user's pick of five (none, the road lamps, the fires, one a group, every light):
--                           Data\NightLights.lua. The same size on screen at any zoom; a point nearer than SPACING
--                           px to one already drawn is left out, so a small map is not crowded.
--   camp fires              the server's camp fires are not in the terrain files (and CMaNGOS' list is GPL): the user
--                           places them by hand, standing at one ("A camp fire here" on the test bench). Kept in
--                           WaymarkDB.lab.night.campFires as one line of text ("uiMap kind x y;..."), which
--                           tools\night_bake.py reads and bakes in; until then each is a warm pool of its own.
--                           (Placed in the dev copy only: the Lab's store, ns.NightLabCfg)
-- Slice 2 (the user's go, 26 Nov: "Yes, it can build all its parts into the lab"), each part its own picture, cut
-- to the part of the map it lights (Media\Night\V|G|S<uiMap>.blp, ns.NightLayers), each with its switch:
--   the lava                Burning Steppes' painted lava glows, and its light licks up the mountain's foot
--   the glows               the moonwells (the Twilight Grove's a silver bowl, the rest calm), Felwood's pools lit from
--                           their green hearts, Ashenvale's wisps, the portals, Sven's camp's fire
--   the city                Stormwind's gate, brightest at its opening, its light cast out past its towers; and the
--                           city's windows scattered on the painting
--   the lit houses          a window in each painted house the game says is lived in (ns.NightWindows), a warm point
--                           sized with the painting; Raven Hill only Morbent Fel's
--   one by one              each window and each point lights at its own moment as the dark comes, the inn first
-- Slice 3: each zone in its own sky (Data\NightSky.lua, tools\night_sky_bake.py): MapHour.lua's tint half the
-- way to the zone's own hue, and Relief.lua's lit slopes in the zone's sun, its shade in the zone's sky, from the
-- game's own light tables. Through two hooks there (ns.LabSkyTint, ns.LabSkyTones: the names kept from the Lab)
-- that do nothing without this file.
-- The fog (the fog session's, the user's "lit from below"): its pictures lie in this host's BACKGROUND, under the
-- night's light, laid by its ns.FogLay on a real change and put away by its ns.FogHide; it takes the night's light
-- scattered wide from Media\Lab\Night\U<uiMap>.blp (ns.NightUnderPath: the path and the zone's scale; the fog
-- and its under-light stay in the Lab, so without it there is none).
-- Slice 4 (NightLamp.lua): your lamp lights the land round you as hunt B's lamp, on this host; and the death
-- light: dead, MapHour's tint takes the game's ghost light (the relief keeps its own) (ns.NightGhost) and the world's
-- lights go out here.
-- Zone maps on Waymark's own map, with the hour on; rests in performance mode ("effects"), as the hour does.
-- Cost: one texture for the light, one a point (at most MAX_POINTS), one a fire not baked yet. Only on land you have
-- seen: the light and the parts in pieces by the pencil's squares (one a run of plain squares, one to four a square
-- on an edge, about 300 to 600 in a half-walked zone), laid again when a square is walked or seen. Laid when the zone, a
-- choice or the canvas's size changes; the light's strength follows the hour once a second; the points' size follows
-- a zoom, at most ten times a second.
-- /night (the dev copy only: registered where the Lab is loaded): on or off.
-- /night points none | road | fires | group | every. /night strength 0..100. /night size 60..160.
-- /night fire, /night bonfire: one where you stand. /night unfire: the nearest one away. /night fires: how many.
-- /night hour <0..24> | now: the map's own pretend hour (MapHour.lua). /night info.
-- /night lava | glows | city | windows | onebyone | sky | lamp | death: each part on or off.
-- /night ghost: the map as if you were dead (again: alive, with the game's breath of light). /night camp: as if at a
-- camp fire. A fire's light on the map's paper and the book (Lab\NightFlicker.lua): /night flicker, /night
-- flickerlook a | c | e, /night flickerfrom map | you, /night byfire (a pretend fire on your left). Your lamp reading
-- the ground (NightLamp.lua): /night ground, /night houses, /night sense 0..200, /night gather 0..80.
-- Only on land you have seen: /night seen (on or off), /night seendim 0..100 (the lights on land only sketched).

local DEFAULT = { on = true, points = "group", strength = 100, size = 100,
                  lava = true, glows = true, city = true, windows = true, onebyone = true, sky = false,
                  lamp = true, death = true,
                  ground = true, houses = true, painted = true, sense = 100, gather = 45, seen = true, seenDim = 40 }
-- (the Lab's own keys: the camp fires placed by hand and a fire's light on the sheet, Lab\NightFlicker.lua)
local LAB_DEFAULT = { campFires = "", flicker = true, flickerLook = "wash", flickerFrom = "map" }
local function Cfg()
    local c = ns.db and ns.db.night
    if not c then return DEFAULT end          -- (before the settings are read: nothing is drawn yet)
    -- carried over once from the Lab's store, where they lived until 7 Dec (dev copies and friends' builds only):
    -- the shipping keys only; the Lab's own stay there
    local old = WaymarkDB and WaymarkDB.lab and WaymarkDB.lab.night
    if old and not old.moved then
        for k in pairs(DEFAULT) do
            if old[k] ~= nil then c[k] = old[k] end
        end
        old.moved = true
    end
    for k, v in pairs(DEFAULT) do
        if c[k] == nil then c[k] = v end
    end
    return c
end
-- the Lab's store, where the Lab is loaded; else its defaults, read only (no fires placed, the sheet's light off
-- with its file)
local function LabC()
    if ns.LabCfg then return ns.LabCfg("night", LAB_DEFAULT) end
    return LAB_DEFAULT
end
ns.NightLabCfg = LabC
local wipe = wipe or function(t) for k in pairs(t) do t[k] = nil end return t end   -- (the game's; the dry runs')

local ART = (ns.MEDIA or "Interface\\AddOns\\Waymark\\Media\\") .. "Night\\"
local SPACING = 7            -- px on screen: a point nearer than this to one already drawn is left out
local MAX_POINTS = 400
local PX = 7                 -- a point's picture on screen, px (its bright middle is about a third of it)
local STEP = 0.1             -- s: the points follow a zoom no oftener than this
local PALE = 0.55            -- a point's colour, this much of the way to cream: paler than a quest's "!"
local WINDOW = 16            -- a lit window's picture, in the painting's own pixels (of 1002 across): it grows with a zoom
local PICTURE_W = 1002
-- slice 2's parts: the switch, the picture's letter, and the bench's words
local PARTS = { { key = "lava", letter = "V" }, { key = "glows", letter = "G" }, { key = "city", letter = "S" } }
local SWITCHES = { lava = "the painted lava", glows = "the glows (moonwells, pools, wisps, a camp's fire)",
                   city = "the city (Stormwind's gate and its windows)", windows = "the lit houses",
                   onebyone = "the lights going on one by one", sky = "each zone in its own sky",
                   lamp = "your lamp lighting the land", death = "the death light",
                   flicker = "a fire's light on the map's paper and the book",
                   ground = "your lamp reading the ground", houses = "the buildings catching your lamp",
                   painted = "the painter's houses catch your lamp (off: the game's buildings)",
                   seen = "the lights only on land you have seen" }
-- Slice 4's death light: the game's own (Light slot 4, LightParams 7571 the Eastern Kingdoms, 7570 Kalimdor, one key
-- all day: direct #5e99c6, ambient #1a3855, fog #00536f), as mockups\night\night-lamp.jpg drew it: the map's tint
-- toward its fog, its sun on the lit slopes, its sky in the shade
local DEATH_TINT = { 0.32, 0.52, 0.59 }
local ghostPretend = false     -- (the bench's "As if dead": not saved)
local CREAM = { 1, 242 / 255, 220 / 255 }
-- a light's own colour, as tools\night_bake.py KINDS (0..255), and what a hand-placed fire reaches, in yards
local COLOR = {
    beacon = { 255, 222, 150 }, bonfire = { 255, 140, 60 }, moonwell = { 180, 220, 255 }, purple = { 190, 110, 255 },
    green = { 120, 235, 110 }, blue = { 120, 160, 255 }, elf = { 165, 180, 255 }, spot = { 215, 228, 255 },
    fire = { 255, 150, 70 }, brazier = { 255, 160, 80 }, torch = { 255, 170, 90 }, post = { 255, 204, 130 },
    lantern = { 255, 204, 130 },
}
local REACH = { fire = 80, bonfire = 110 }
-- which kinds are points in each choice (group: one a group, from the data; every: all that may be)
local CHOICES = {
    none = {},
    road = { post = true, elf = true, spot = true, beacon = true },
    fires = { fire = true, bonfire = true, brazier = true, purple = true, green = true, moonwell = true },
}
local NAMES = { none = "no points", road = "the road lamps", fires = "the fires and braziers", group = "one a group",
                every = "every light" }

local function Say(s) print("|cffc8a86eWaymark|r: " .. s) end

-- Plain reckoning (tools\night_dry_run.lua) ------------------------------------------------------------------

-- how strong the night's light is at the hour's dark (0..1) and the player's strength (0..100): nothing by day,
-- a little at dusk, whole at night
function ns.NightAlpha(dark, strength)
    if not dark or dark <= 0.02 then return 0 end
    return math.min(1, dark) ^ 0.8 * math.max(0, math.min(100, strength or 100)) / 100
end

-- the points' alpha by the hour's dark: they come on after the light, once it is getting dark
function ns.NightPointAlpha(dark)
    local t = math.max(0, math.min(1, ((dark or 0) - 0.15) / 0.45))
    return 0.85 * t * t * (3 - 2 * t)
end

-- one by one: each light comes on at its own dark (0..1). A point's own moment from where it stands, the same each
-- night (between 0.20 and 0.62, as the pictures had it); a window's is baked (the inn first)
function ns.NightWhen(x, y)
    local v = math.sin(x * 12.9898 + y * 78.233) * 43758.5453
    return 0.20 + 0.42 * (v - math.floor(v))
end

function ns.NightOneAlpha(when, dark, top)
    local t = math.max(0, math.min(1, ((dark or 0) - when) / 0.07))
    return (top or 1) * t * t * (3 - 2 * t)
end

-- the windows a zone draws with these switches: { { x, y, when, kind }, ... } in shares of the picture (kind 1 a
-- house's, 2 a city's)
function ns.NightWindowList(uiMap, c)
    local out, w = {}, ns.NightWindows and ns.NightWindows[uiMap] or {}
    for i = 1, #w - 3, 4 do
        local kind = w[i + 3]
        if (kind == 1 and c.windows ~= false) or (kind == 2 and c.city ~= false) then
            out[#out + 1] = { x = w[i] / 10000, y = w[i + 1] / 10000, when = w[i + 2] / 1000, kind = kind }
        end
    end
    return out
end

-- Slice 3: a zone's own sky at an hour: its 9 numbers (the map's tint, the lit slopes', the shade's), between the
-- two half-hour keys either side. nil where the zone has none
function ns.NightSkyAt(mapID, hour)
    local d = ns.NightSky and ns.NightSky[mapID]
    if not d or #d < 9 * 48 then return end
    local k = (hour % 24) * 2
    local i = math.floor(k)
    local f, j = k - i, (i + 1) % 48
    local out = {}
    for n = 1, 9 do
        local a, b = d[i * 9 + n], d[j * 9 + n]
        out[n] = (a + (b - a) * f) / 1000
    end
    return out
end

-- (the hour on and effects not resting: else the map stays untinted, and the sky's or the death light's tones on the
-- shaded land lay navy spots on a bright map. critic-code, 26 Nov)
local function HourOn()
    local hour = ns.db and ns.db.mapHour
    return hour and hour.on and not (ns.Perf and ns.Perf("effects"))
end

local function SkyOn()
    local c = Cfg()
    return c and c.on and c.sky == true and HourOn()
end
ns.NightHourOn = HourOn        -- (Lab\NightFlicker.lua: a fire's light on the sheet rests with the hour)

-- dead or a ghost (or the bench's pretend), with the death light switched on
function ns.NightGhost()
    local c = Cfg()
    if not (c and c.on and c.death ~= false and HourOn()) then return false end
    return ghostPretend or (UnitIsDeadOrGhost and UnitIsDeadOrGhost("player")) or false
end

function ns.NightGhostPretend(on)
    if on ~= nil then ghostPretend = on and true or false end
    return ghostPretend
end

-- the zone's sky as a hue only: its colour at the brightness of the colour it stands in for. The user, 26 Nov, of the
-- sky taken whole: "This setting reaaally washes out the detail in the map and from the relief" (a light table's
-- colour is paler than the land's own shade, and the slopes lost their dark side)
local function Lum(a, b, c) return 0.299 * a + 0.587 * b + 0.114 * c end
local function SkyHue(r, g, b, s1, s2, s3)
    local ls = Lum(s1, s2, s3)
    if ls < 0.001 then return r, g, b end
    local k = Lum(r, g, b) / ls
    return math.min(1, s1 * k), math.min(1, s2 * k), math.min(1, s3 * k)
end
ns.NightSkyHue = SkyHue

-- the hooks MapHour.lua and Relief.lua call (each does nothing unless the night's sky or death light is on)
function ns.LabSkyTint(mapID, hour, r, g, b)
    if ns.NightGhost() then return DEATH_TINT[1], DEATH_TINT[2], DEATH_TINT[3] end
    if not SkyOn() then return r, g, b end
    local s = ns.NightSkyAt(mapID, hour)
    if not s then return r, g, b end
    return SkyHue(r, g, b, s[1], s[2], s[3])
end

-- base, role: the colour the shaded land would lay for this layer ("lit" or the shade): the sky gives it its hue only
function ns.LabSkyTones(mapID, hour, base, role)
    -- (dead, the shaded land keeps its own tones: the ghost's blue in its slopes the user did not love, 26 Nov; the
    -- map's tint alone takes the ghost light)
    if ns.NightGhost() then return end
    if not SkyOn() then return end
    local s = ns.NightSkyAt(mapID, hour)
    if not s then return end
    local lit, shade = { s[4], s[5], s[6] }, { s[7], s[8], s[9] }
    if base then
        local t = role == "lit" and lit or shade
        t[1], t[2], t[3] = SkyHue(base[1], base[2], base[3], t[1], t[2], t[3])
    end
    return lit, shade
end

-- the fog's: the night's light scattered wide (U<uiMap>.blp, on the zone's whole picture as the light lies) and the
-- zone's scale back to the light's own units. nil where the zone has none
-- (the fog's and its pictures stay in the Lab: Lab\Data\NightUnder.lua and Media\Lab\Night, nothing without it)
function ns.NightUnderPath(mapID)
    local scale = ns.NightUnder and ns.NightUnder[mapID]
    if not (scale and ns.LAB_MEDIA) then return end
    return ns.LAB_MEDIA .. "Night\\U" .. mapID, scale
end

-- a kind's point colour: its own, paled toward cream (worked out once a kind)
local paled = {}
function ns.NightPointColor(kind)
    kind = COLOR[kind] and kind or "post"
    local out = paled[kind]
    if not out then
        local c = COLOR[kind]
        out = {}
        for i = 1, 3 do out[i] = c[i] / 255 + (CREAM[i] - c[i] / 255) * PALE end
        paled[kind] = out
    end
    return out
end

-- the hand-placed fires from their line of text: { { map = uiMap, kind, x, y }, ... }, and the parts it could not
-- read, word for word: they are written back as they were, so nothing the player placed is ever lost
function ns.NightFires(text)
    local out, keep = {}, {}
    for part in (text or ""):gmatch("[^;]+") do
        local m, k, x, y = part:match("^%s*(%d+)%s+(%a+)%s+(%-?[%d.]+)%s+(%-?[%d.]+)%s*$")
        if m and COLOR[k] and tonumber(x) and tonumber(y) then
            out[#out + 1] = { map = tonumber(m), kind = k, x = tonumber(x), y = tonumber(y) }
        elseif part:find("%S") then
            keep[#keep + 1] = part
        end
    end
    return out, keep
end

function ns.NightFiresText(list, keep)
    local parts = {}
    for _, f in ipairs(list) do parts[#parts + 1] = ("%d %s %.4f %.4f"):format(f.map, f.kind, f.x, f.y) end
    for _, p in ipairs(keep or {}) do parts[#parts + 1] = p end
    return table.concat(parts, ";")
end

-- the points a choice draws on a zone: { { kind, x, y }, ... } in shares of the zone's picture, before thinning
function ns.NightPicked(uiMap, choice, fires)
    local out = {}
    if choice == "none" then return out end
    if choice == "group" then
        local g = ns.NightGroups and ns.NightGroups[uiMap] or {}
        for i = 1, #g - 2, 3 do out[#out + 1] = { "post", g[i] / 10000, g[i + 1] / 10000 } end
    else
        local want = CHOICES[choice]
        local pts, kinds = ns.NightPoints and ns.NightPoints[uiMap] or {}, ns.NightKinds or {}
        for i = 1, #pts - 2, 3 do
            local k = kinds[pts[i]]
            if k and (choice == "every" or (want and want[k])) then out[#out + 1] = { k, pts[i + 1] / 10000, pts[i + 2] / 10000 } end
        end
    end
    -- (a fire placed by hand is a fire: a point where fires are)
    if choice == "fires" or choice == "every" then
        for _, f in ipairs(fires or {}) do
            if f.map == uiMap then out[#out + 1] = { f.kind, f.x, f.y } end
        end
    end
    return out
end

-- thinning: in screen px (x, y already in px), a point nearer than spacing to one kept is left out; at most max
function ns.NightThin(list, spacing, max)
    local kept, cells = {}, {}
    local function Key(cx, cy) return cx * 100003 + cy end
    for _, p in ipairs(list) do
        if #kept >= max then break end
        local cx, cy = math.floor(p.px / spacing), math.floor(p.py / spacing)
        local near = false
        for dx = -1, 1 do
            for dy = -1, 1 do
                for _, q in ipairs(cells[Key(cx + dx, cy + dy)] or {}) do
                    local ex, ey = q.px - p.px, q.py - p.py
                    if ex * ex + ey * ey < spacing * spacing then near = true break end
                end
                if near then break end
            end
            if near then break end
        end
        if not near then
            kept[#kept + 1] = p
            local k = Key(cx, cy)
            cells[k] = cells[k] or {}
            table.insert(cells[k], p)
        end
    end
    return kept
end

-- Drawing ---------------------------------------------------------------------------------------------------

local host, light
local points, pools, windows, parts = {}, {}, {}, {}
local lit = { map = nil }         -- the painted windows lit now: { x, y, key }, on lit.map (By sight's window, below)
local laid, sized, lastAlpha
local mapFrame

local function Smooth(t)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    return t
end

local function Hide()
    if lit and lit.map then
        wipe(lit)
        ns.NightWindowsVersion = (ns.NightWindowsVersion or 0) + 1
    end
    if host and ns.FogHide then pcall(ns.FogHide, host) end
    if host and host:IsShown() then host:Hide() end
    laid, sized, lastAlpha = nil, nil, nil
end

local function Dark()
    if not ns.MapHourTint then return 0 end
    local _, _, _, dark = ns.MapHourTint()
    return dark or 0
end

local function CanvasScale(map)
    local s = map.GetCanvasScale and map:GetCanvasScale()
    if type(s) ~= "number" or s <= 0 then return 1 end
    return s
end

-- where the zone's picture lies on this client's map (as the shaded land's: Relief.lua's Coords)
local function Place(mapID)
    local box = ns.ReliefZones and ns.ReliefZones[mapID]
    if box and ns.ReliefCoords then return ns.ReliefCoords(mapID, box) end
    return 0, 1, 0, 1
end

local function Showing(map)
    local c = Cfg()
    if not (c.on and map and map:IsShown() and map.GetCanvas) then return false end
    local hour = ns.db and ns.db.mapHour
    if not (hour and hour.on) or (ns.Perf and ns.Perf("effects")) then return false end
    if ns.MapOnContinent and ns.MapOnContinent() then return false end
    local mapID = map:GetMapID()
    local info = mapID and C_Map.GetMapInfo(mapID)
    if not (info and Enum.UIMapType and info.mapType == Enum.UIMapType.Zone) then return false end
    return mapID
end

-- The data and the saved fires are in shares of the zone's picture; the picture lies on the map as the shaded
-- land's does: the map's left edge shows the picture at l, its right edge at r (Relief.lua's Coords, which gives
-- 0, 1, 0, 1 on Forever and a little off on Era). So a picture's share u is the map's (u - l) / (r - l).
local function ToMap(u, v, l, r, t, b) return (u - l) / (r - l), (v - t) / (b - t) end
local function ToPicture(x, y, l, r, t, b) return l + (r - l) * x, t + (b - t) * y end
ns.NightToMap, ns.NightToPicture = ToMap, ToPicture          -- (tools\night_dry_run.lua)

-- Only on land you have seen (the user, 26 Nov, on mockups\night\night-seen.jpg: "light on painted, fainter light on
-- sighted. Not white or grey light, just dimmer", and "Leave the player-arrow lamp out of it, dont connect it to
-- explored/not explored"). The world's lights, the lit windows and the hand-placed fires: whole on painted land
-- (walked; with the pencil off, what the game calls explored), the same warm light only dimmer where the land is
-- sketched, none on bare paper. Your lamp (NightLamp.lua) and the fog are not touched.
-- The light pictures go down by the pencil's own squares (48 x 32): each square has its share (1, the dim share, 0),
-- and between the squares' middles the share runs smoothly from one to the next (bilinear): where four squares
-- around agree, one plain piece; where they differ, a piece for each square with a share, through SeenTent (its share
-- of the light, two squares wide on its middle). The light is ADDED, so the shares must sum to exactly one: the
-- pencil's own overlapping blots summed to 2.5 to 3.7 times along every edge, a white band (critic-code, 26 Nov).
-- Laid again only when what is seen changes.
local seen = { key = nil }        -- painted, sighted: sets of the pencil's squares (sighted true: all); nil: all lit
local seenTex, seenMasks, seenN, seenM = {}, {}, 0, 0
local TENT = ART .. "SeenTent"

local function Dim() return math.max(0, math.min(100, tonumber(Cfg().seenDim) or 40)) / 100 end

-- what decides it now: "all" (everything lit, as before), or a key that changes when what is seen changes
local function SeenKey(mapID)
    if Cfg().seen == false or not ns.PencilWalk then return "all" end
    local k = ns.PencilSeenKey and ns.PencilSeenKey(mapID)
    if k then return "p" .. k end
    -- (the pencil not drawing this map: what the game calls explored is painted, the rest bare; nothing sketched.
    -- The map's setting that shows all land as explored lights it all)
    local e = ns.db and ns.db.explore
    if ns.IsShown and ns.IsShown("explore") and e and e.fogStyle == "full" then return "all" end
    if not (ns.ExploredOverlayKeys and ns.ZoneOverlays and ns.PencilCover and ns.PencilCover[mapID]) then return "all" end
    local keys, list = ns.ExploredOverlayKeys(mapID) or {}, {}
    for _, o in ipairs(ns.ZoneOverlays(mapID) or {}) do list[#list + 1] = keys[o.key] and "1" or "0" end
    return "e" .. mapID .. "|" .. table.concat(list)
end

local function SeenSquares(mapID, key)
    if key == "all" then return nil end
    if key:sub(1, 1) == "p" then return ns.PencilSeenSquares(mapID) end
    local keys, found = ns.ExploredOverlayKeys(mapID) or {}, {}
    for i, o in ipairs(ns.ZoneOverlays(mapID) or {}) do
        if keys[o.key] then found[i] = true end
    end
    local painted = {}
    ns.PencilWalk.SeedCover(painted, ns.PencilCover[mapID], found)
    return painted, {}
end

-- what the squares say, one letter a square (p painted, s sketched, a dot bare); "all" when everything is lit. The
-- night is laid again only when this changes (Update)
local sigRow = {}
local function SeenSig(painted, sighted)
    if not painted then return "all" end
    local n = ns.PencilWalk.GW * ns.PencilWalk.GH
    for i = 1, n do
        sigRow[i] = painted[i] and "p" or ((sighted == true or (sighted and sighted[i])) and "s" or ".")
    end
    for i = n + 1, #sigRow do sigRow[i] = nil end
    return table.concat(sigRow)
end

-- how much of the world's light shows at x, y (the map's shares): 1, the dim share, or 0
local function SeenAt(x, y)
    if not seen.painted then return 1 end
    local W = ns.PencilWalk
    local i = W.Index(math.max(0, math.min(W.GW - 1, math.floor(x * W.GW))), math.max(0, math.min(W.GH - 1, math.floor(y * W.GH))))
    if seen.painted[i] then return 1 end
    if seen.sighted == true or (seen.sighted and seen.sighted[i]) then return Dim() end
    return 0
end
ns.NightSeenAt = SeenAt

local function HideSeen()
    for i = 1, #seenTex do seenTex[i]:Hide() end
    for i = 1, #seenMasks do seenMasks[i]:Hide() end
    seenN, seenM = 0, 0
end

-- the light pictures (layers: { file, x0, y0, x1, y1 the map's shares it covers, u0, u1, v0, v1 its own coords
-- there }) laid by the squares' shares; each piece keeps its share for the hour's alpha
local function LaySeen(mapID, layers, w, h, alpha)
    HideSeen()
    if not seen.painted then return 0 end
    local W = ns.PencilWalk
    local GW, GH = W.GW, W.GH
    local aw, ah
    if ns.MapArtSize then aw, ah = ns.MapArtSize(mapID) end
    if not (aw and ah) then aw, ah = 1002, 668 end
    local sx, sy = w / aw, h / ah
    local cw, ch = aw / GW, ah / GH
    local dim = Dim()
    local painted, sighted = seen.painted, seen.sighted
    -- a square's share; one outside the map takes its nearest square's, so the share runs on flat to the edge
    local function Share(c, r)
        local i = W.Index(math.max(0, math.min(GW - 1, c)), math.max(0, math.min(GH - 1, r)))
        if painted[i] then return 1 end
        if sighted == true or (sighted and sighted[i]) then return dim end
        return 0
    end
    local masks = {}
    local function Tent(c, r)
        local k = r * (GW + 2) + c
        local m = masks[k]
        if not m then
            seenM = seenM + 1
            m = seenMasks[seenM]
            if not m then
                m = host:CreateMaskTexture()
                m:SetTexture(TENT, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
                seenMasks[seenM] = m
            end
            m:ClearAllPoints()
            m:SetPoint("CENTER", host, "TOPLEFT", (c + 0.5) * cw * sx, -(r + 0.5) * ch * sy)
            m:SetSize(2 * cw * sx, 2 * ch * sy)
            m:Show()
            masks[k] = m
        end
        return m
    end
    -- the pieces: { x0, y0, x1, y1 in art px, share, mask or nil }
    local pieces = {}
    for r = -1, GH - 1 do
        local y0, y1 = math.max(0, (r + 0.5) * ch), math.min(ah, (r + 1.5) * ch)
        local run                                           -- (plain cells of one share, side by side: one piece)
        for c = -1, GW - 1 do
            local x0, x1 = math.max(0, (c + 0.5) * cw), math.min(aw, (c + 1.5) * cw)
            local a, b, d, e = Share(c, r), Share(c + 1, r), Share(c, r + 1), Share(c + 1, r + 1)
            if a == b and a == d and a == e then
                if a > 0 and run and run[5] == a then
                    run[3] = x1
                else
                    run = nil
                    if a > 0 then
                        run = { x0, y0, x1, y1, a }
                        pieces[#pieces + 1] = run
                    end
                end
            else
                run = nil
                for _, k in ipairs({ { 0, 0, a }, { 1, 0, b }, { 0, 1, d }, { 1, 1, e } }) do
                    if k[3] > 0 then pieces[#pieces + 1] = { x0, y0, x1, y1, k[3], Tent(c + k[1], r + k[2]) } end
                end
            end
        end
    end
    for _, layer in ipairs(layers) do
        local lx0, lx1, ly0, ly1 = layer[2] * aw, layer[4] * aw, layer[3] * ah, layer[5] * ah
        local du, dv = (layer[7] - layer[6]) / (lx1 - lx0), (layer[9] - layer[8]) / (ly1 - ly0)
        for _, q in ipairs(pieces) do
            local x0, y0 = math.max(q[1], lx0), math.max(q[2], ly0)
            local x1, y1 = math.min(q[3], lx1), math.min(q[4], ly1)
            if x1 - x0 > 0.01 and y1 - y0 > 0.01 then
                seenN = seenN + 1
                local t = seenTex[seenN]
                if not t then
                    t = Smooth(host:CreateTexture(nil, "BORDER"))
                    t:SetBlendMode("ADD")
                    seenTex[seenN] = t
                end
                if t.file ~= layer[1] then
                    t:SetTexture(layer[1])
                    t.file = layer[1]
                end
                local mask = q[6]
                if t.seenMask ~= mask then
                    if t.seenMask then t:RemoveMaskTexture(t.seenMask) end
                    if mask then t:AddMaskTexture(mask) end
                    t.seenMask = mask
                end
                t:SetTexCoord(layer[6] + du * (x0 - lx0), layer[6] + du * (x1 - lx0), layer[8] + dv * (y0 - ly0), layer[8] + dv * (y1 - ly0))
                t:ClearAllPoints()
                t:SetPoint("TOPLEFT", host, "TOPLEFT", x0 * sx, -y0 * sy)
                t:SetSize((x1 - x0) * sx, (y1 - y0) * sy)
                t.share = q[5]
                t:SetVertexColor(1, 1, 1, alpha * q[5])
                t:Show()
            end
        end
    end
    return seenN
end

-- the points and the fires' pools, laid for this zone, choice and zoom, at the alphas the hour gives now
local function LayPoints(map, mapID, l, r, t, b, dark, poolA)
    local c = Cfg()
    local canvas = map:GetCanvas()
    local w, h = canvas:GetWidth(), canvas:GetHeight()
    local s = CanvasScale(map)
    local fires = ns.NightFires(LabC().campFires)
    local list = {}
    for _, p in ipairs(ns.NightPicked(mapID, c.points or "group", fires)) do
        local x, y = ToMap(p[2], p[3], l, r, t, b)
        -- (a light on bare paper is left out before the thinning, so it never hides a seen one beside it)
        if x >= 0 and x <= 1 and y >= 0 and y <= 1 and SeenAt(x, y) > 0 then
            list[#list + 1] = { kind = p[1], x = x, y = y, px = x * w * s, py = y * h * s }
        end
    end
    local kept = ns.NightThin(list, SPACING, MAX_POINTS)
    local size = PX * (c.size or 100) / 100 / s
    for i = 1, math.max(#kept, #points) do
        local tex = points[i]
        local p = kept[i]
        local f = p and SeenAt(p.x, p.y) or 0
        if p and f > 0 then
            if not tex then
                tex = Smooth(host:CreateTexture(nil, "OVERLAY"))
                tex:SetTexture(ART .. "Point")
                points[i] = tex
            end
            local col = ns.NightPointColor(p.kind)
            tex:SetVertexColor(col[1], col[2], col[3])
            tex:ClearAllPoints()
            tex:SetPoint("CENTER", host, "TOPLEFT", p.x * w, -p.y * h)
            tex:SetSize(size, size)
            tex.when = ns.NightWhen(p.x, p.y)
            tex.seen = f            -- (dimmer on land only sketched)
            -- (each at its own moment as the dark comes, or all together; a point made by this lay as faint as the rest)
            tex:SetAlpha(f * (c.onebyone ~= false and ns.NightOneAlpha(tex.when, dark, 0.85) or ns.NightPointAlpha(dark)))
            tex:Show()
        elseif tex then
            tex:Hide()
        end
    end
    -- the fires placed by hand and not baked yet: a warm pool of each (the bake's own light takes over once baked;
    -- a fire baked in is listed in the data, so it is skipped here)
    local box = ns.ReliefZones and ns.ReliefZones[mapID]
    local yards = (box and (box[4] - box[2]) or 3000) * (r - l)          -- (the map's own width in yards)
    local n = 0
    for _, f in ipairs(fires) do
        local fx, fy = ToMap(f.x, f.y, l, r, t, b)
        if f.map == mapID and SeenAt(fx, fy) > 0 and not (ns.NightBaked and ns.NightBaked[mapID] and ns.NightBaked[mapID][("%.4f %.4f"):format(f.x, f.y)]) then
            n = n + 1
            local pool = pools[n]
            if not pool then
                pool = Smooth(host:CreateTexture(nil, "BORDER"))
                pool:SetTexture(ART .. "Pool")
                pool:SetBlendMode("ADD")
                pools[n] = pool
            end
            local x, y = ToMap(f.x, f.y, l, r, t, b)
            local across = 2 * (REACH[f.kind] or 80) / yards * w
            local col = COLOR[f.kind] or COLOR.fire
            pool:SetVertexColor(col[1] / 255, col[2] / 255, col[3] / 255, 0.5)
            pool:ClearAllPoints()
            pool:SetPoint("CENTER", host, "TOPLEFT", x * w, -y * h)
            pool:SetSize(across, across)
            pool.seen = SeenAt(x, y)
            pool:SetAlpha(poolA * pool.seen)
            pool:Show()
        end
    end
    for i = n + 1, #pools do pools[i]:Hide() end
    return #kept, n
end

local shownPoints, shownPools, shownWindows, shownParts = 0, 0, 0, 0

-- slice 2's parts, each its own picture laid over the part of the map it lights
local function LayParts(mapID, l, r, t, b, w, h, alpha)
    local c = Cfg()
    local boxes = ns.NightLayers and ns.NightLayers[mapID] or {}
    local n = 0
    for _, part in ipairs(PARTS) do
        local box = boxes[part.key]
        local tex = parts[part.key]
        if box and c[part.key] ~= false then
            if not tex then
                tex = Smooth(host:CreateTexture(nil, "BORDER"))
                tex:SetBlendMode("ADD")
                parts[part.key] = tex
            end
            local x0, y0 = ToMap(box[1] / 10000, box[2] / 10000, l, r, t, b)
            local x1, y1 = ToMap(box[3] / 10000, box[4] / 10000, l, r, t, b)
            tex:SetTexture(ART .. part.letter .. mapID)
            tex.box = { ART .. part.letter .. mapID, x0, y0, x1, y1, 0, 1, 0, 1 }
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", host, "TOPLEFT", x0 * w, -y0 * h)
            tex:SetPoint("BOTTOMRIGHT", host, "TOPLEFT", x1 * w, -y1 * h)
            tex:SetVertexColor(1, 1, 1, alpha)   -- (as strong as the light now: a part laid on another map came up whole)
            tex:Show()
            n = n + 1
        elseif tex then
            tex:Hide()
            tex.box = nil
        end
    end
    return n
end

-- the lit windows: warm points in the painting, sized with it (a zoom grows them), each lit at its own moment
local function WindowAlpha(when, dark, oneByOne)
    if oneByOne then return ns.NightOneAlpha(when, dark, 1) end
    return ns.NightOneAlpha(0.30, dark, 1)
end

-- (each window two pictures, as the approved pictures drew it: a warm bloom ADDED round it, and the candle's core LAID
-- OVER the paint toward its colour. One texture added made the core a white dot with a hot ring: critic-code, 26 Nov)
local function WindowTex(kind, layer, blend, sub)
    local tex = Smooth(host:CreateTexture(nil, layer, nil, sub))
    tex:SetTexture(ART .. kind)
    tex:SetBlendMode(blend)
    return tex
end

-- By sight's window (Lab\BySight.lua; Waymark main's pick 3, "What we place on the map", the user's yes, 26 Nov):
-- where someone has work for you, By sight lights the night's own window on that painted house, a little warmer and
-- a little wider, in place of a light of its own. One window a house. ns.NightWindowNear tells By sight which window
-- is lit near a house of its; ns.NightSetWarm hands back the ones to warm. Only the colours change: nothing is laid
-- again for it.
local WARM_CORE, WARM_BLOOM, WARM_WIDE = { 1, 170 / 255, 80 / 255 }, { 1, 105 / 255, 25 / 255 }, 1.45
local CORE, BLOOM = { 1, 204 / 255, 128 / 255 }, { 1, 140 / 255, 50 / 255 }
local NEAR = 0.016                -- of the map: a giver's house and a painted window this near are one house
local warm, warmKey = {}, ""
ns.NightWindowsVersion = 0

local function Warmth(pair)
    local hot = warm[pair.key] and true or false
    local core, bloom = hot and WARM_CORE or CORE, hot and WARM_BLOOM or BLOOM
    pair.core:SetVertexColor(core[1], core[2], core[3])
    pair.bloom:SetVertexColor(bloom[1], bloom[2], bloom[3])
    local s = (pair.size or 0) * (hot and WARM_WIDE or 1)
    pair.bloom:SetSize(s, s)
end

-- the painted window lit now nearest x, y (the map's shares), within a house's reach: x, y, key; or nil
function ns.NightWindowNear(mapID, x, y)
    if lit.map ~= mapID or not (host and host:IsShown()) then return nil end
    local best, bd
    for _, w in ipairs(lit) do
        local dx, dy = (w.x - x) * 1.5, w.y - y
        local d = dx * dx + dy * dy
        if d <= NEAR * NEAR and (not bd or d < bd) then best, bd = w, d end
    end
    if best then return best.x, best.y, best.key end
end

-- the windows By sight warms (keys from NightWindowNear), or none
function ns.NightSetWarm(keys)
    local list = {}
    for _, k in ipairs(keys or {}) do list[#list + 1] = k end
    table.sort(list)
    local key = table.concat(list, ";")
    if key == warmKey then return end
    warmKey = key
    wipe(warm)
    for _, k in ipairs(list) do warm[k] = true end
    for _, pair in ipairs(windows) do
        if pair.key then Warmth(pair) end
    end
end
function ns.NightWarmCount()
    local n = 0
    for _ in pairs(warm) do n = n + 1 end
    return n
end

local function LayWindows(mapID, l, r, t, b, w, h, dark)
    local c = Cfg()
    local list = ns.NightWindowList(mapID, c)
    local size = WINDOW / PICTURE_W / math.max(0.05, r - l) * w
    local shown = 0
    wipe(lit)
    lit.map = mapID
    for i = 1, math.max(#list, #windows) do
        local pair, win = windows[i], list[i]
        local wx, wy
        if win then wx, wy = ToMap(win.x, win.y, l, r, t, b) end
        if win and SeenAt(wx, wy) > 0 then
            if not pair then
                -- (the core in OVERLAY -1: under the points, which are OVERLAY 0)
                pair = { bloom = WindowTex("WindowBloom", "ARTWORK", "ADD", 0), core = WindowTex("WindowCore", "OVERLAY", "BLEND", -1) }
                windows[i] = pair
            end
            local x, y = ToMap(win.x, win.y, l, r, t, b)
            pair.seen = SeenAt(x, y)
            local a = WindowAlpha(win.when, dark, c.onebyone ~= false) * pair.seen
            for _, tex in pairs({ pair.bloom, pair.core }) do
                tex:ClearAllPoints()
                tex:SetPoint("CENTER", host, "TOPLEFT", x * w, -y * h)
                tex:SetSize(size, size)
                tex:SetAlpha(a)
                tex:Show()
            end
            pair.when = win.when
            pair.key, pair.size = ("%.4f %.4f"):format(x, y), size
            Warmth(pair)
            lit[#lit + 1] = { x = x, y = y, key = pair.key }
            shown = shown + 1
        elseif pair then
            pair.bloom:Hide()
            pair.core:Hide()
            pair.key = nil
        end
    end
    ns.NightWindowsVersion = ns.NightWindowsVersion + 1
    return shown
end

local function Update(force)
    local map = mapFrame or BattlefieldMapFrame
    local mapID = Showing(map)
    if not mapID then return Hide() end
    local c = Cfg()
    -- (dead, the world's lights go out: the death light is the game's own, MapHour's tint and the relief's tones)
    local dark = ns.NightGhost() and 0 or Dark()
    local alpha = ns.NightAlpha(dark, c.strength)
    -- (by day nothing of the night shows; the host stays only for the fog, when it has some here)
    if alpha <= 0 and not (ns.FogActive and ns.FogActive(mapID)) then return Hide() end
    local canvas = map:GetCanvas()
    if not host then
        host = CreateFrame("Frame", nil, canvas)
        host:SetAllPoints(canvas)
        host.bfiOwn = true         -- (map art of ours: clear view cuts it to the zone)
        host.bfiNoHour = true      -- (the hour's tint stays off it: it is the night's light)
        light = Smooth(host:CreateTexture(nil, "BORDER"))
        light:SetBlendMode("ADD")
        light:SetAllPoints(host)
    end
    -- (3 is "flash": over the "wash", the shaded land's frames and where hunt C's valley mist would lie, so a lamp
    -- glows in the mist rather than under it. On live Forever both names land on one level: the night's notes,
    -- "Room for the valley mist")
    local level = ns.ArtLevel and ns.ArtLevel(map, 3) or canvas:GetFrameLevel() + 3
    if host:GetFrameLevel() ~= level then host:SetFrameLevel(level) end
    local l, r, t, b = Place(mapID)
    local s = CanvasScale(map)
    -- (what is seen: worked out again only when its key changes. The night lays by what the squares say, not by the
    -- pencil's key: that key moves on every firmer look at land already seen, the same squares, and laid it all again)
    local seenKey = SeenKey(mapID)
    if force or seen.key ~= seenKey .. (c.seenDim or 40) then
        seen.key = seenKey .. (c.seenDim or 40)
        seen.painted, seen.sighted = SeenSquares(mapID, seenKey)
        local sig = SeenSig(seen.painted, seen.sighted)
        if sig ~= seen.sig then
            seen.sig = sig
            seen.stamp = (seen.stamp or 0) + 1
        end
    end
    local key = table.concat({ mapID, math.floor(canvas:GetWidth()), c.points or "group", c.size or 100, LabC().campFires or "",
                               l, r, t, b, tostring(c.lava), tostring(c.glows), tostring(c.city), tostring(c.windows),
                               seen.stamp, c.seenDim or 40 }, ":")
    if force or key ~= laid then
        laid = key
        local w, h = canvas:GetWidth(), canvas:GetHeight()
        shownParts = LayParts(mapID, l, r, t, b, w, h, alpha)
        if ns.NightArt and ns.NightArt[mapID] and not seen.painted then
            light:SetTexture(ART .. "L" .. mapID)
            light:SetTexCoord(l, r, t, b)
            light:Show()
        else
            light:Hide()
        end
        -- (only on land you have seen: the light and the parts through the squares, in place of whole)
        if seen.painted then
            local layers = {}
            if ns.NightArt and ns.NightArt[mapID] then layers[1] = { ART .. "L" .. mapID, 0, 0, 1, 1, l, r, t, b } end
            for _, part in ipairs(PARTS) do
                local tex = parts[part.key]
                if tex and tex.box and tex:IsShown() then
                    layers[#layers + 1] = tex.box
                    tex:Hide()
                end
            end
            LaySeen(mapID, layers, w, h, alpha)
        else
            HideSeen()
        end
        shownWindows = LayWindows(mapID, l, r, t, b, w, h, dark)
        -- (the fog's pictures, in this host's BACKGROUND under the night's light: laid on a real change only)
        if ns.FogLay then pcall(ns.FogLay, host, mapID, l, r, t, b, w, h, dark) end
        sized = nil
    end
    local pointA, poolA = ns.NightPointAlpha(dark), math.min(1, alpha * 1.2)
    if sized ~= s then
        sized = s
        shownPoints, shownPools = LayPoints(map, mapID, l, r, t, b, dark, poolA)
    end
    if alpha ~= lastAlpha then
        lastAlpha = alpha
        light:SetVertexColor(1, 1, 1, alpha)
        for _, tex in pairs(parts) do tex:SetVertexColor(1, 1, 1, alpha) end
        for i = 1, seenN do seenTex[i]:SetVertexColor(1, 1, 1, alpha * (seenTex[i].share or 1)) end
        local one = c.onebyone ~= false
        for _, p in ipairs(points) do
            p:SetAlpha((p.seen or 1) * (one and p.when and ns.NightOneAlpha(p.when, dark, 0.85) or pointA))
        end
        for _, p in ipairs(windows) do
            local a = WindowAlpha(p.when or 0.3, dark, one) * (p.seen or 1)
            p.bloom:SetAlpha(a)
            p.core:SetAlpha(a)
        end
        for _, p in ipairs(pools) do p:SetAlpha(poolA * (p.seen or 1)) end
    end
    host:Show()
end

function ns.NightRefresh()
    laid, sized, lastAlpha = nil, nil, nil
    local ok, err = pcall(Update, true)
    if not ok and ns.Report then pcall(ns.Report, "Night", tostring(err)) end
end

-- a row of the settings window changed (BattlefieldInfo.lua ns.OnSettingChanged, group "night"): shown at once on
-- the open map. The strength only sets the alphas; the rest lays the night again, as /night does
function ns.NightSettingChanged(key)
    if key == "strength" then
        local ok, err = pcall(Update)
        if not ok and ns.Report then pcall(ns.Report, "Night", tostring(err)) end
        return
    end
    ns.NightRefresh()
    if key == "on" then
        -- (the hour's tint and the shaded land's tones take the sky and the death light, or let them go)
        if ns.UpdateMapHour then pcall(ns.UpdateMapHour) end
        if ns.ReliefRefresh then pcall(ns.ReliefRefresh) end
        if ns.NightGhostCheck then pcall(ns.NightGhostCheck) end
    end
    if ns.NightLampRefresh then ns.NightLampRefresh() end
end

-- slice 4's lamp lies on this host (Lab\NightLamp.lua): it is shown only where and when the night is
function ns.NightHost() return host end

local since, zoomSince, hooked, lastScale = 0, 0, false, nil
-- (a timed frame, where there is one: /bfi check's cost sums see the night's lays while a map zooms)
local ticker = ns.TimedFrame and ns.TimedFrame("Night tick") or CreateFrame("Frame")
ticker:SetScript("OnUpdate", function(_, e)
    since, zoomSince = since + e, zoomSince + e
    local map = BattlefieldMapFrame
    if not (WaymarkDB and map) then return end
    mapFrame = map
    if not hooked and map.OnMapChanged then
        hooked = true
        hooksecurefunc(map, "OnMapChanged", function() C_Timer.After(0, function() pcall(Update) end) end)
        map:HookScript("OnShow", function() pcall(Update) end)
    end
    if not map:IsShown() then return end
    -- (a zoom: the points keep their size on screen)
    if host and host:IsShown() and zoomSince >= STEP then
        local s = CanvasScale(map)
        if s ~= lastScale then
            lastScale, zoomSince = s, 0
            pcall(Update)
            return
        end
    end
    if since < 1 then return end
    since = 0
    if Cfg().on or (host and host:IsShown()) then pcall(Update) end
end)

-- Fires placed by hand --------------------------------------------------------------------------------------

-- where you stand, on the zone's own map: uiMap, x, y
local function Here()
    local mapID = C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    local guard = 0
    while mapID and guard < 5 do
        local info = C_Map.GetMapInfo(mapID)
        if not info then return end
        if info.mapType == Enum.UIMapType.Zone then break end
        if info.mapType and info.mapType < Enum.UIMapType.Zone then return end     -- (a continent or the world: no zone)
        mapID, guard = info.parentMapID, guard + 1
    end
    local pos = mapID and C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then return end
    local x, y = pos:GetXY()
    if not (x and y) or (x == 0 and y == 0) then return end
    -- (into the shares of the zone's picture: the bake works in those)
    local l, r, t, b = Place(mapID)
    local u, v = ToPicture(x, y, l, r, t, b)
    return mapID, u, v, x, y
end
ns.NightHere = Here            -- (Lab\NightFlicker.lua: the fire near you)

-- (the fires placed by hand are the Lab's: these three are /night's, which only the dev copy has)
local function Place1(kind)
    local mapID, u, v, x, y = Here()
    if not mapID then return Say("I can't tell where you stand on a zone map here.") end
    local c = LabC()
    local list, keep = ns.NightFires(c.campFires)
    list[#list + 1] = { map = mapID, kind = kind, x = u, y = v }
    c.campFires = ns.NightFiresText(list, keep)
    local n = 0
    for _, f in ipairs(list) do if f.map == mapID then n = n + 1 end end
    local info = C_Map.GetMapInfo(mapID)
    Say(("a %s placed where you stand (%s, %.1f %.1f): %d by hand in this zone. They are kept; the next bake lays them in the land."):format(
        kind == "bonfire" and "bonfire" or "camp fire", info and info.name or mapID, x * 100, y * 100, n))
    ns.NightRefresh()
end

local function Unplace()
    local mapID, x, y = Here()
    if not mapID then return Say("I can't tell where you stand on a zone map here.") end
    local c = LabC()
    local list, keep = ns.NightFires(c.campFires)
    local box = ns.ReliefZones and ns.ReliefZones[mapID]
    local wide, tall = box and (box[4] - box[2]) or 3000, box and (box[3] - box[1]) or 2000
    local best, bestD
    for i, f in ipairs(list) do
        if f.map == mapID then
            local d = math.sqrt(((f.x - x) * wide) ^ 2 + ((f.y - y) * tall) ^ 2)
            if not bestD or d < bestD then best, bestD = i, d end
        end
    end
    if not best or bestD > 60 then return Say("no fire placed by hand within 60 yards of you.") end
    table.remove(list, best)
    c.campFires = ns.NightFiresText(list, keep)
    Say(("the fire %d yards from you is taken away."):format(math.floor(bestD + 0.5)))
    ns.NightRefresh()
end

local function Count()
    local by = {}
    for _, f in ipairs(ns.NightFires(LabC().campFires)) do by[f.map] = (by[f.map] or 0) + 1 end
    local parts = {}
    for m, n in pairs(by) do
        local info = C_Map.GetMapInfo(m)
        parts[#parts + 1] = ("%s %d"):format(info and info.name or m, n)
    end
    table.sort(parts)
    Say(#parts == 0 and "no fires placed by hand yet." or ("fires placed by hand: " .. table.concat(parts, ", ") .. "."))
end

-- What it holds, in words -------------------------------------------------------------------------------------

local function Info()
    local map = BattlefieldMapFrame
    local c = Cfg()
    local mapID = map and map:IsShown() and map:GetMapID()
    local info = mapID and C_Map.GetMapInfo(mapID)
    local hour = ns.db and ns.db.mapHour
    local why
    if not c.on then why = "it is off (/night)"
    elseif not (hour and hour.on) then why = "the hour is off (The map's look: the colours follow the time of day)"
    elseif ns.Perf and ns.Perf("effects") then why = "performance mode rests it"
    elseif not mapID then why = "the map is shut"
    elseif not (info and info.mapType == Enum.UIMapType.Zone) then why = "this is not a zone map"
    elseif ns.NightAlpha(Dark(), c.strength) <= 0 then why = "it is day on the map (try /night hour 23)" end
    local name = info and info.name or "this map"
    local pts = ns.NightPoints and mapID and ns.NightPoints[mapID]
    Say(("%s: %s; %s, %d lights that may be points, points: %s, strength %d%%, size %d%%."):format(name,
        ns.NightArt and mapID and ns.NightArt[mapID] and "the light in the land is baked" or "no light baked here",
        why and ("not shown: " .. why) or ("shown at %d%%"):format(ns.NightAlpha(Dark(), c.strength) * 100),
        pts and math.floor(#pts / 3) or 0, NAMES[c.points or "group"] or c.points, c.strength or 100, c.size or 100))
    if host and host:IsShown() then
        Say(("drawn: 1 light, %d of slice 2's parts, %d windows, %d points (after thinning), %d fires not baked yet."):format(
            shownParts, shownWindows, shownPoints, shownPools))
    end
    if c.seen == false then
        Say("the lights show on all land, seen or not.")
    elseif seen.painted then
        local p, k = 0, 0
        for _ in pairs(seen.painted) do p = p + 1 end
        if seen.sighted == true then k = -1 else for i in pairs(seen.sighted or {}) do if not seen.painted[i] then k = k + 1 end end end
        Say(("only on land you have seen: %d squares painted (whole), %s sketched (at %d%%), %d pieces of light laid."):format(
            p, k < 0 and "the rest" or tostring(k), Dim() * 100, seenN))
    else
        Say("only on land you have seen: all of this map counts as seen (no pencil or explored data, or all shown as explored).")
    end
    local off = {}
    for _, k in ipairs({ "lava", "glows", "city", "windows", "onebyone", "sky", "lamp", "death", "flicker", "ground", "houses", "painted", "seen" }) do
        if (LAB_DEFAULT[k] ~= nil and LabC() or c)[k] == false then off[#off + 1] = SWITCHES[k] end
    end
    if #off > 0 then Say("switched off: " .. table.concat(off, ", ") .. ".") end
    if ns.NightLampInfo then Say(ns.NightLampInfo()) end
    if ns.NightFlickerInfo then Say(ns.NightFlickerInfo()) end
    if ns.NightGhost() then Say("the death light is on" .. (ghostPretend and " (as if dead: /night ghost)." or ".")) end
end

local function Command(msg)
    msg = (msg or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    local c, lab = Cfg(), LabC()
    local word, rest = msg:match("^(%S*)%s*(.-)$")
    if word == "" or word == "on" or word == "off" then
        if word == "" then c.on = not c.on else c.on = word == "on" end
        Say(c.on and "the map's night: on. After dusk the world's own lights light the zone map (the hour must be on)." or "the map's night: off.")
        -- (the hour's tint and the shaded land's tones take slice 3's sky and the death light, or let them go)
        ns.NightRefresh()
        if ns.UpdateMapHour then ns.UpdateMapHour() end
        if ns.ReliefRefresh then ns.ReliefRefresh() end
        if ns.NightGhostCheck then ns.NightGhostCheck() end
        if ns.NightLampRefresh then ns.NightLampRefresh() end
    elseif word == "points" then
        if NAMES[rest] then
            c.points = rest
            Say("points: " .. NAMES[rest] .. ".")
        else
            Say("/night points none, road, fires, group or every (now " .. (c.points or "group") .. ").")
        end
    elseif word == "strength" or word == "size" then
        local v = tonumber(rest)
        if v then
            if word == "strength" then c.strength = math.max(0, math.min(100, math.floor(v + 0.5)))
            else c.size = math.max(60, math.min(160, math.floor(v + 0.5))) end
            Say(word .. " " .. c[word] .. "%.")
        else
            Say("/night " .. word .. (word == "strength" and " 0 to 100" or " 60 to 160") .. " (now " .. (c[word] or 100) .. ").")
        end
    elseif word == "seendim" then
        local v = tonumber(rest)
        if v then
            c.seenDim = math.max(0, math.min(100, math.floor(v + 0.5)))
            Say(("on land only sketched, the lights at %d%%."):format(c.seenDim))
            ns.NightRefresh()
        else
            Say(("/night seendim 0 to 100 (now %d)."):format(c.seenDim or 40))
        end
    elseif word == "sense" or word == "gather" then
        local v = tonumber(rest)
        local top = word == "sense" and 200 or 80
        if v then
            c[word] = math.max(0, math.min(top, math.floor(v + 0.5)))
            Say((word == "sense" and "how much the ground steers your lamp: %d%%." or "zoomed in, your light gathers round you by %d%%."):format(c[word]))
            if ns.NightLampRefresh then ns.NightLampRefresh() end
        else
            Say(("/night %s 0 to %d (now %d)."):format(word, top, c[word] or (word == "sense" and 100 or 45)))
        end
    elseif word == "fire" or word == "bonfire" then
        return Place1(word)
    elseif word == "unfire" then
        return Unplace()
    elseif word == "fires" then
        return Count()
    elseif word == "hour" then
        if rest == "now" or rest == "" then
            if ns.MapHourPretend then ns.MapHourPretend(nil) end
            Say("the map follows the real hour again.")
        elseif tonumber(rest) then
            local h = math.max(0, math.min(24, tonumber(rest)))
            if ns.MapHourPretend then ns.MapHourPretend(h) end
            if ns.ReliefRefresh then ns.ReliefRefresh() end
            Say(("the map is shown as at %d:%02d. /night hour now: the real hour."):format(math.floor(h), (h % 1) * 60))
        end
    elseif word == "ghost" then
        -- (the bench: the map as if you were dead; off again, the breath of light as you come back)
        ghostPretend = not ghostPretend
        Say(ghostPretend and "as if dead: the death light (the map takes the game's ghost light, the lights go out)." or "alive again.")
        if ns.NightGhostCheck then ns.NightGhostCheck() end
    elseif word == "camp" then
        ns.NightCampPretend = not ns.NightCampPretend or nil
        Say(ns.NightCampPretend and "as if at a camp fire: your light stays at the nearest fire within 25 yards (or where you stand), warmer and wider." or "away from the fire again.")
        if ns.NightLampRefresh then ns.NightLampRefresh() end
    elseif word == "flickerlook" then
        local LOOK = { a = "wash", c = "shade", e = "paint", wash = "wash", shade = "shade", paint = "paint" }
        local WORDS = { wash = "A, a warm light added from the fire's side", shade = "C, the light and the far side in shade",
                        paint = "E, the paint itself lit by the fire" }
        if LOOK[rest] then
            lab.flickerLook = LOOK[rest]
            Say("a fire's light on the map: " .. WORDS[lab.flickerLook] .. ".")
        else
            return Say("/night flickerlook a, c or e (now " .. (lab.flickerLook or "wash") .. ").")
        end
        if ns.NightFlickerRefresh then ns.NightFlickerRefresh() end
    elseif word == "flickerfrom" then
        if rest == "map" or rest == "you" then
            lab.flickerFrom = rest
            Say(rest == "map" and "a fire's light comes from the fire's side on the map." or "a fire's light comes from where the fire is round you, as you face.")
        else
            return Say("/night flickerfrom map or you (now " .. (lab.flickerFrom or "map") .. ").")
        end
        if ns.NightFlickerRefresh then ns.NightFlickerRefresh() end
    elseif word == "byfire" then
        if ns.NightFirePretend then Say(ns.NightFirePretend()) end
        if ns.NightFlickerRefresh then ns.NightFlickerRefresh() end
    elseif SWITCHES[word] then
        if word == "flicker" then c = lab end          -- (the sheet's light: the Lab's own switch)
        if rest == "on" then c[word] = true elseif rest == "off" then c[word] = false else c[word] = c[word] == false end
        Say(SWITCHES[word] .. ": " .. (c[word] ~= false and "on" or "off") .. ".")
        if word == "sky" or word == "death" then
            if ns.UpdateMapHour then ns.UpdateMapHour() end
            if ns.ReliefRefresh then ns.ReliefRefresh() end
        end
        if (word == "lamp" or word == "death" or word == "ground" or word == "houses" or word == "painted") and ns.NightLampRefresh then
            ns.NightLampRefresh()
        end
        if word == "flicker" and ns.NightFlickerRefresh then ns.NightFlickerRefresh() end
    elseif word == "info" then
        return Info()          -- (words only: nothing to lay again)
    else
        return Say("/night: on or off. /night points none | road | fires | group | every. /night strength 0-100. /night size 60-160. /night fire | bonfire | unfire | fires. /night hour <h> | now. /night lava | glows | city | windows | onebyone | sky | lamp | death | flicker. /night ghost, /night camp: as if dead, as if at a fire. /night flickerlook a | c | e, /night flickerfrom map | you, /night byfire. /night ground | houses | painted, /night sense 0-200, /night gather 0-80. /night seen, /night seendim 0-100. /night info.")
    end
    ns.NightRefresh()
    if ns.RefreshControls then pcall(ns.RefreshControls) end   -- (the settings window's rows, if open)
end

-- /night is a developer's command (the test bench drives the night through it): registered only where the Lab is
-- loaded. The Lab's files load after this one, so it is asked once they all have
C_Timer.After(0, function()
    if not ns.LabCfg then return end
    SLASH_WAYMARKNIGHT1 = "/night"
    SlashCmdList.WAYMARKNIGHT = Command
end)

-- for the test bench: the point choices in order, and the one chosen
ns.NightChoices = { "none", "road", "fires", "group", "every" }
function ns.NightCfg() return Cfg() end

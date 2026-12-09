local _, ns = ...

-- The book's camps by firelight (built in the Lab 2026-12-06; out of the Lab 2026-12-08, at the user's word to a shot
-- of a camp at night: "Yes. Ship like this"; Forever, Era leaves it out with the night). After dusk each of the book's
-- campfires (Camps.lua) lights the land round it, the way the map's night lights its fires, and the flame's pale
-- tongue takes the ember's colour. The user's pick of 6 Dec, from mockups\book-camp\dusk-light-sharp.jpg: "Youre
-- right. redrawn is better." and "build it so": the redrawn fire with the STRONGER dusk light.
-- No halo disc, no flicker, no ping: the light is the map's night's own sums for one fire, shaped by the land.
--   the light    one picture a camp (Media\Camp\L_<id>.blp, Data\CampLights.lua: tools\camp_light_bake.py),
--                cut to the box it lights, added (ADD) over the land on a host at the night's level, its strength the
--                hour's dark (MapHour.lua). A camp whose place is not the one baked gets none (bake again).
--   the ember    Media\Camp\Ember.tga, the tongue the fire's drawing leaves pale, laid over the glyph in a camp
--                fire's colour (the night's COLOR.fire), 0.85 times the dark.
-- Shows with the map's night on ("The map's night", Night.lua's ns.NightCfg) and the map's hour on (not in performance
-- mode's "effects"), on a zone map, alive (dead, the world's lights go out with the night's death light). Players
-- have no switch of its own: those two are its switches. Cost: a texture a camp shown (three at most, the Barrens)
-- and one on each fire; laid when Camps.lua draws its fires, coloured again when the dark changes, looked at once a
-- second, never per frame.
-- Saved: nothing in a release (it is simply on). In the dev copy the test bench's switch ("The map's night" page)
-- still rules: WaymarkDB.lab.campLight.on.

local DEFAULT = { on = true }
-- (ns.LabCfg comes from a Lab file that loads after this one, and is not there at all in a release: asked at run time)
local function Cfg() return ns.LabCfg and ns.LabCfg("campLight", DEFAULT) or DEFAULT end

local ART = (ns.MEDIA or "Interface\\AddOns\\Waymark\\Media\\") .. "Camp\\"
local EMBER = { 1, 150 / 255, 70 / 255 }   -- a camp fire's colour (Night.lua COLOR.fire, tools\night_bake.py KINDS)
local EMBER_ALPHA = 0.85                   -- the tongue at full dark
local RATE = 1                             -- s between looks at the hour
local SAME = 0.05                          -- percent of the map: the camp's place and its baked one agree within this

local mapFrame, host
local lights = {}         -- textures, one a camp shown
local embers = {}         -- [button] = its ember texture
local laidAlpha            -- the strength last given (nil: not laid)
local laidLights, laidEmbers = 0, 0

-- Plain reckoning (tools\book_dry_run.lua) ------------------------------------------------------------------

-- how strong the light and the ember are at the hour's dark (0..1): nothing by day, whole at night
function ns.CampLightAlpha(dark)
    if not dark or dark <= 0.02 then return 0 end
    return math.min(1, dark)
end

-- a camp's baked light, if it was baked where the camp stands now: { uiMap, x, y, l, t, r, b } in shares of the map
function ns.CampLightFor(id, mapID, x, y)
    local row = ns.CampLights and ns.CampLights[id]
    if not (row and row[1] == mapID) then return nil end
    if math.abs(row[2] / 100 - x) > SAME or math.abs(row[3] / 100 - y) > SAME then return nil end
    return row[4] / 10000, row[5] / 10000, row[6] / 10000, row[7] / 10000
end

-- In game ---------------------------------------------------------------------------------------------------

local function Smooth(t)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    return t
end

local function Dark()
    if not ns.MapHourTint then return 0 end
    local _, _, _, dark = ns.MapHourTint()
    return dark or 0
end

-- the strength now (0: nothing shows)
local function Strength(map)
    if Cfg().on == false or not (map and map:IsShown()) then return 0 end
    -- (the map's night switched off: its fires go out, and the camps' light with them, as NightLamp.lua's lamp does)
    if ns.NightCfg and not ns.NightCfg().on then return 0 end
    local hour = ns.db and ns.db.mapHour
    if not (hour and hour.on) or (ns.Perf and ns.Perf("effects")) then return 0 end
    if ns.MapOnContinent and ns.MapOnContinent() then return 0 end
    if ns.NightGhost and ns.NightGhost() then return 0 end
    return ns.CampLightAlpha(Dark())
end

local function Colour(alpha)
    for _, t in ipairs(lights) do t:SetVertexColor(1, 1, 1, alpha) end
    for _, e in pairs(embers) do e:SetVertexColor(EMBER[1], EMBER[2], EMBER[3], EMBER_ALPHA * alpha) end
    laidAlpha = alpha
end

local function HideAll()
    for _, t in ipairs(lights) do t:Hide() end
    for _, e in pairs(embers) do e:Hide() end
    if host then host:Hide() end
    laidAlpha, laidLights, laidEmbers = nil, 0, 0
end

-- lay the light and the ember on the fires Camps.lua has drawn (on its draw, and when the dark first comes)
local function Lay()
    local map = mapFrame
    local alpha = Strength(map)
    local shown = alpha > 0 and ns.CampsShown and ns.CampsShown() or nil
    if not (shown and #shown > 0) then return HideAll() end
    local canvas = map:GetCanvas()
    local W, H = canvas:GetWidth(), canvas:GetHeight()
    if not (W and W > 0 and H and H > 0) then return HideAll() end
    if not host then
        host = CreateFrame("Frame", nil, canvas)
        host.bfiOwn = true       -- (map art of ours: clear view cuts it to the zone)
        host.bfiNoHour = true    -- (the hour's tint stays off it: it is the fire's light)
        host:EnableMouse(false)
    end
    host:SetParent(canvas)
    host:SetAllPoints(canvas)
    -- (the night's level, "flash": over the shaded land's frames, under the marks and every pin)
    local level = ns.ArtLevel and ns.ArtLevel(map, 3) or canvas:GetFrameLevel() + 3
    if host:GetFrameLevel() ~= level then host:SetFrameLevel(level) end
    host:Show()
    local mapID, n = map:GetMapID(), 0
    for _, e in pairs(embers) do e:Hide() end
    for _, c in ipairs(shown) do
        local b = c.button
        local e = embers[b]
        if not e then
            e = Smooth(b:CreateTexture(nil, "ARTWORK", nil, 1))
            e:SetTexture(ART .. "Ember")
            e:SetAllPoints(b.glyph)     -- (drawn in the fire's own box: it fills the tongue the fire leaves pale)
            embers[b] = e
        end
        e:Show()
        local l, t, r, bt = ns.CampLightFor(c.id, mapID, c.x, c.y)
        if l then
            n = n + 1
            local tex = lights[n]
            if not tex then
                tex = Smooth(host:CreateTexture(nil, "ARTWORK"))
                tex:SetBlendMode("ADD")
                lights[n] = tex
            end
            tex:SetTexture(ART .. "L_" .. c.id)
            tex:ClearAllPoints()
            tex:SetPoint("TOPLEFT", host, "TOPLEFT", l * W, -t * H)
            tex:SetSize((r - l) * W, (bt - t) * H)
            tex:Show()
        end
    end
    for k = n + 1, #lights do lights[k]:Hide() end
    laidLights, laidEmbers = n, #shown
    Colour(alpha)
end

-- (for /bfi check and the dry run) the lights and embers laid now, and their strength
function ns.CampLightInfo()
    return string.format("camp light: %d lights, %d embers, at %.2f", laidLights, laidEmbers, laidAlpha or 0),
        laidLights, laidEmbers, laidAlpha or 0
end

function ns.CampLightRefresh()
    if mapFrame then ns.Safe("CampLight", Lay) end
end

-- Camps.lua calls this after each draw of its fires
function ns.CampsDrawn(map)
    mapFrame = mapFrame or map
    ns.CampLightRefresh()
end

local ticker = ns.TimedFrame and ns.TimedFrame("Camp light tick") or CreateFrame("Frame")
local since = 0
ticker:SetScript("OnUpdate", function(_, e)
    since = since + e
    if since < RATE or not mapFrame then return end
    since = 0
    if not mapFrame:IsShown() then return end
    local alpha = Strength(mapFrame)
    if laidAlpha == nil then
        if alpha > 0 then ns.CampLightRefresh() end      -- (the dark came, or the hour or the switch was turned on)
    elseif alpha <= 0 then
        HideAll()
    elseif math.abs(alpha - laidAlpha) > 0.004 then
        Colour(alpha)
    end
end)

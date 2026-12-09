local _, ns = ...

-- Our own maps of Forever's nine new dungeons, which the game gives no map. Out of the Lab on 2026-12-07 (the user:
-- "move dungeonmaps out of the lab and into the addon for real"); Forever only.
-- The user, 2026-12-01: "Could we stitch the minimaps, like the minimap tiles from the dungeons together? ... that
-- would be a map, right? Because then you could just put the quest tags and info and stuff on that." and "We could
-- dress it, draw it ourselves so it matches accurately and looks like the minimap, so you can still tell where you
-- are." In game, the same day, of the Hall of Thanes: "Its good mate."
--
--   The art (Media\Dungeons): the dungeon's own minimap pictures stitched in true yards (tools\dungeon_stitch.py),
--   dressed (tools\dungeon_dress.py --finish) and cut into the 12 tiles a dungeon floor is laid from
--   (tools\dungeon_bake.py; tiles of 512 px, twice the game's own, so a zoomed-in map stays sharp).
--   How it gets on the map: a floor of ours in ns.MapDungeonMaps, the table Dungeon.lua reads the game's own
--   dungeon maps from. So everything a dungeon map has comes with it: the map inside, the look from outside
--   (the door on the zone map), ink, the book's spread for the dungeon.
--   A spot in world yards lands at: tools\.cache\dungeon_stitch\<instance>_canvas.json (halve it: the game's
--   canvas is 1002 x 668).
--
--   Still in the Lab (Lab\DungeonMaps.lua): the recorder of shots inside, what the game says about a room, the
--   /dungeonmaps test commands, the paused pencilled Hall.

if not ns.FOREVER then return end

-- on: our maps stand where the game has none. shadows: the hour's shadows on the five under the open sky.
-- No setting of a player's: a build has both on. The Lab's bench switches them for a test (ns.DungeonMapsSet).
local state = { on = true, shadows = true }

-- the dungeons that have a map of ours so far: one floor each
local OURS = { [3065] = "The Hall of Thanes", [2999] = "Ruins of Lordaeron", [2994] = "Alcaz Prison",
               [2998] = "Excavation Site: Wetlands", [2959] = "City of Dalaran", [2970] = "The Drowned City",
               [3039] = "Krol'dok Stronghold", [2974] = "Blackmaw Hold", [3001] = "The Shaper's Terrace" }

-- What the user's runs placed on our maps (the user, 2026-12-06, "Yes", to laying the Hall run's spots on our map):
-- each spot found from a shot's minimap (tools\dungeon_shots_place.py), 0-1 across the floor's 1002 x 668 picture.
-- Bosses go where the dungeon map's boss marks read them (ns.DungeonBosses: a spot placed by hand still wins), the
-- rest where its doors and chests come from (ns.DungeonObjects, floor 1). The Restless Dead's kills are gathered
-- within 30 yards, one mark a gathering (tools\dungeon_shots_place.py's json has every kill).
-- SHOT_OBJECTS: { instance, kind, x, y, name, note, role }; role "start" (a quest begins here), "end", "both" or
-- "goal" (an objective), for Quest marks: the pen, which draws them (the entry's .role; its 6th field is the count).
local SHOT_BOSSES = {
    -- (the Hall: where the user set them by hand after the run, 6 Dec: "I moved the bosses abit, since they got recorded
    -- where killed, not where pulled"; read from their saved ns.db.bossSpots[3065], so every player gets those spots)
    { 3065, "Faldrim Anvilmar", 0.4944, 0.6994 },
    { 3065, "Infurnus", 0.6354, 0.5849 },
    { 3065, "Plunder", 0.4922, 0.6200 },
    { 3065, "Durgen Dirgehammer", 0.4935, 0.3948 },
    -- (the Ruins: the run of 6 Dec, each boss where the fight BEGAN (the "pull" shot), not where he died. It is where
    -- the user's hunter stood at that moment, the party within some ten yards on the minimap. Each shot's minimap is
    -- laid on the stitch at its zoom's own width in yards and checked by eye. The Lordaeron Captain was not fought:
    -- no spot. The user, 7 Dec: "Get the ruins run positioned, quests, bosses. Skip the mob-dots from tracking for now")
    { 2999, "Witherfang", 0.6722, 0.3093 },
    { 2999, "The Butcher", 0.5779, 0.6502 },
    { 2999, "Viktor the Vile", 0.3383, 0.6268 },
    { 2999, "Bjork", 0.3613, 0.2389 },
    { 2999, "The Abandoned", 0.3838, 0.5029 },
    { 2999, "Rath'mael", 0.4312, 0.5461 },
}
local SHOT_OBJECTS = {
    { 3065, "npc", 0.4410, 0.6915, "Ghostly Attendant", "Gives and takes back: An Ancient Grudge", "both" },
    -- (the Ruins: the user's own shot as they took Abominable Creatures, 6 Dec 15:43, its minimap matched by eye
    -- and by the matcher with room round the map's edge; the two agree to some 12 yd)
    { 2999, "npc", 0.6009, 0.1472, "Captain Truman", "Gives and takes back: Abominable Creatures", "both" },
    -- (the run of 6 Dec. 16:11:57, Market Street: the whole party looted the Crest at a shield hanging on a tower, the
    -- game's tooltip over it "Crest of Lordaeron". 16:18:02, Lordaeron Graveyard: a body named Edward Heartweaver by a
    -- headstone, the game's own "!" at that spot on the minimap of every shot before, the letter handed over as the
    -- quest was taken. Bloodied Insignia has no mark: its first insignia and the ten after drop from any monster in
    -- there. The mob dots of the hunter's tracking: left out for now, the user's word above)
    -- (the shield hangs at one of five places. The user, 7 Dec, of the run's one mark: "this is one of four or five
    -- positions", then a picture of the Ruins' minimap with five red rings: "Red circles". That picture fitted onto our
    -- stitch, north up, one scale: three clean parts of it agree to a pixel, score 0.91; the third ring lies 9 yd from
    -- where the party looted it on 6 Dec (was 0.3603, 0.4794). Each ring's middle: a round tower, a gate, a doorway.
    -- "Sometimes here": Data\DungeonObjects.lua's own words for a thing that is at one of several places)
    { 2999, "quest", 0.3085, 0.2181, "Crest of Lordaeron", "A shield on a wall. Sometimes here\nStarts: Crest of Lordaeron", "start" },
    { 2999, "quest", 0.4071, 0.2724, "Crest of Lordaeron", "A shield on a wall. Sometimes here\nStarts: Crest of Lordaeron", "start" },
    { 2999, "quest", 0.3519, 0.4788, "Crest of Lordaeron", "A shield on a wall. Sometimes here\nStarts: Crest of Lordaeron", "start" },
    { 2999, "quest", 0.6425, 0.4842, "Crest of Lordaeron", "A shield on a wall. Sometimes here\nStarts: Crest of Lordaeron", "start" },
    { 2999, "quest", 0.5348, 0.5793, "Crest of Lordaeron", "A shield on a wall. Sometimes here\nStarts: Crest of Lordaeron", "start" },
    { 2999, "npc", 0.4488, 0.6224, "Edward Heartweaver", "A body by a headstone\nStarts: Remember That I Love You", "start" },
    { 3065, "quest", 0.4650, 0.3772, "The Treaty of Understanding", "A tablet on the ground\nStarts: The Treaty of Understanding", "start" },
    { 3065, "quest", 0.4463, 0.7156, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.4940, 0.7194, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.5498, 0.6796, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.6082, 0.7038, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    -- (the Reliquary's ten compartments: the user's blue pencil on a shot of our map, 6 Dec, "there are heirlooms in
    -- every one of these compartments marked in blue pencil"; the shot fitted onto our art, score 0.90)
    { 3065, "quest", 0.4851, 0.3556, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.5006, 0.3559, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.5121, 0.3649, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.4745, 0.3652, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.4690, 0.3832, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.5180, 0.3831, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.4685, 0.4025, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.5187, 0.4037, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.4741, 0.4212, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "quest", 0.5122, 0.4200, "Dwarven Heirloom", "For: Important Heirlooms", "goal" },
    { 3065, "mob", 0.4932, 0.8260, "Enraged Apparitions and Tormented Souls", "Kill for: The Restless Dead", "goal" },
    { 3065, "mob", 0.4435, 0.7261, "Enraged Apparitions and Tormented Souls", "Kill for: The Restless Dead", "goal" },
    { 3065, "mob", 0.4782, 0.6763, "Enraged Apparitions and Tormented Souls", "Kill for: The Restless Dead", "goal" },
    { 3065, "mob", 0.5120, 0.7127, "Enraged Apparitions and Tormented Souls", "Kill for: The Restless Dead", "goal" },
}
-- (the notes in Data\DungeonObjects.lua's own form, "what: quest", so the tooltip, the log's Dungeons page and the marks
-- know their quest. The user, 6 Dec: "Lets add the expected and our usual intercations with hovers, tooltips, titles
-- to these locations". And the two bosses' quests: '"Old ironforge incursion" head drops from Drugen. And "An ancient
-- grudge" from Faldrin' (Durgen Dirgehammer, Faldrim Anvilmar: the quests' own words))
ns.DungeonBossQuests = ns.DungeonBossQuests or {}
ns.DungeonBossQuests[3065] = ns.DungeonBossQuests[3065] or {
    ["Durgen Dirgehammer"] = "Drops Head of Durgen Dirgehammer: Old Ironforge Incursion",
    ["Faldrim Anvilmar"] = "Kill for: An Ancient Grudge",
}
-- (the Ruins, the run of 6 Dec: the head came into the bags the second The Butcher died, from creature 250660, whom the
-- quest calls The Baron)
ns.DungeonBossQuests[2999] = ns.DungeonBossQuests[2999] or {
    ["The Butcher"] = "Drops Head of the Baron: Abominable Creatures",
}
for _, b in ipairs(SHOT_BOSSES) do
    ns.DungeonBosses = ns.DungeonBosses or {}
    local t = ns.DungeonBosses[b[1]] or {}
    ns.DungeonBosses[b[1]] = t
    if t[b[2]] == nil then t[b[2]] = { 1, b[3], b[4] } end
end
for _, o in ipairs(SHOT_OBJECTS) do
    ns.DungeonObjects = ns.DungeonObjects or {}
    local t = ns.DungeonObjects[o[1]] or {}
    ns.DungeonObjects[o[1]] = t
    t[1] = t[1] or {}
    table.insert(t[1], { o[2], o[3], o[4], o[5], o[6], role = o[7] })   -- (role: not the 6th, which is the count)
end

-- Which quests are a dungeon's: the log's Dungeons page reads this (Lab\OneDungeons.lua). The user, 2026-12-01, of
-- the Hall's, the Ruins' and Dalaran's thin pages: "This is your job to fix." The first four dungeons' quests are
-- filed under a city, a zone or nowhere, so nothing in a quest's own row says where it is done: the ids are
-- Data\ForeverQuests.lua's, under its heading for each dungeon. The five newest have an area of their own (the
-- swept rows' sort); the Excavation Site has both.
ns.ForeverDungeonQuests = {
    -- (inside: quests taken in there whose giver no data places, so the page's "(found inside)" and the door's tooltip
    -- know it. The user, 6 Dec: "\"an ancient grudge\" doesnt say found inside yet, why not". The Ghostly Attendant, in
    -- the Hall, as the found notes say)
    -- (the rest, the quest data session's, 6 Dec, from AllTheThings and Wowhead's Forever pages: who gives it stands in
    -- there, or the note, key or necklace that starts it lies in there. Items in Data\ForeverQuests.lua's itemIn need
    -- no line here. tools/forever_dungeon_quests_check.lua)
    [3065] = { quests = { 96403, 96394, 96391, 96393, 98423, 96395 }, inside = { [96395] = true } },
    [2999] = { quests = { 92401, 92421, 95216, 92422, 95204, 97288, 97289, 97290, 97291, 97292,      -- the Horde's
                          95189, 95195, 95250, 92415, 95161 },                                       -- the Alliance's
               inside = { [95250] = true },                         -- (Captain Truman, just inside the entrance)
               -- (after: steps that come after the dungeon's own quest and are done outside: off the page. The user, 6 Dec,
               -- to "left off the page, or shown as grey (n after)?": "Leave them off". Kept in quests as the record)
               after = { [97289] = true, [97290] = true, [97291] = true, [97292] = true, [95161] = true } },
    [2959] = { quests = { 96984, 96986, 96988, 96987, 92489, 92456, 92458, 92457 } },
    -- (Past Due left it on 6 Dec: Scarlet Monastery's)
    [2998] = { quests = { 95647, 95772, 95646, 95810, 98824, 98815, 95809, 95697, 95682, 95664, 98823 },
               areas = { 16732 },
               inside = { [95795] = true, [95809] = true } },        -- (Dorin's brother, Caitlin's husband)
    -- (and by id, the steps the game files under the dungeon but gives no quest type, which the page's dungeon-or-raid
    -- test drops: Krol'dok's mould and mementos, Alcaz Prison's State Secrets. tools/forever_dungeon_quests_check.lua)
    [2970] = { areas = { 16550 } },
    [2974] = { areas = { 16554 }, inside = { [92067] = true, [92070] = true } },   -- (the Feathered Charm Necklace)
    -- (the Perfumed Note, Mason Connery at the end and his note, the Horde's Kor'kron steps)
    [2994] = { areas = { 16620 }, quests = { 96376, 96377, 96379 },
               inside = { [95263] = true, [96335] = true, [96337] = true, [95454] = true, [96369] = true },
               after = { [96376] = true, [96377] = true, [96379] = true, [95483] = true } },
    -- (the escort of Marcus Tilwell, the mould that starts Krol'dok Moulding)
    [3039] = { areas = { 16842 }, quests = { 94973, 94974, 94980, 94981, 94997, 94998 },
               inside = { [94969] = true, [95056] = true, [94973] = true, [94980] = true },
               after = { [94974] = true, [94981] = true, [94997] = true, [94998] = true } },
    [3001] = { areas = { 16985 }, inside = { [95790] = true } },     -- (the Partially Digested Journal Pages)
}

-- Where a spot in world yards lands on a map of ours, 0-1 across the floor's picture: the numbers are
-- tools\.cache\dungeon_stitch\<instance>_canvas.json's (its canvas is 2004 x 1336)
local PLACE = {
    [3065] = { ox = 570.0152380952381, oy = 84.01523809523809, ppy = 1.4355067155067156, maxX = 658.9227701822929, maxY = 291.2582651774101 },
    [2994] = { ox = 308.24018475750574, oy = 58.949191685912226, ppy = 4.936720554272518,
               maxX = -8700.165379842121, maxY = 3042.265329996746 },
    [2999] = { ox = 518.3662694775435, oy = 115.36626947754354, ppy = 1.9593033913840516, maxX = 1889.9000244140625, maxY = 485.6011047363281 },
    [2998] = { ox = 146.22712026832775, oy = 94.22712026832775, ppy = 1.536367992333493, maxX = -3493.333333333332, maxY = -1426.6666666666656 },
    [2959] = { ox = 440.31267605633803, oy = 80.31267605633803, ppy = 1.5053521126760563, maxX = 606.6666666666665, maxY = 673.3333333333333 },
    [2970] = { ox = 150.76705993393108, oy = 117.36394525719679, ppy = 1.0087777253421426, maxX = -12780.0, maxY = 3600.0 },
    [2974] = { ox = 135.43294401933144, oy = 155.18082964156264, ppy = 1.2913411196133708, maxX = 3873.3333333333344, maxY = 3973.3333333333344 },   -- (7 Dec: the mended inside sits 3% larger)
    [3039] = { ox = 375.2039949001275, oy = 101.2039949001275, ppy = 0.9084572885677858, maxX = -6593.333333333333, maxY = -3560.0 },
    [3001] = { ox = 170.7404958677686, oy = 201.32396694214876, ppy = 1.1041322314049589, maxX = -5310.0, maxY = -444.0 },
}
local function OnMap(inst, wx, wy)
    local p = PLACE[inst]
    if not (p and wx and wy) then return end
    local x, y = (p.ox + (p.maxY - wy) * p.ppy) / 2004, (p.oy + (p.maxX - wx) * p.ppy) / 1336
    if x >= 0 and x <= 1 and y >= 0 and y <= 1 then return x, y end
end
ns.DungeonMapsOnMap = OnMap

-- Where the bosses stand: nobody publishes it, the game's files do not hold it and Santiago Reyes' maps do not mark
-- it, and the game gives an addon no place inside an instance (the user, 2026-12-01: "It does not tell addons
-- this."), so nothing can note it by itself. A spot is placed by hand: /waymark bosses place works on a map of
-- ours as on any (Dungeon.lua's Spot reads ns.db.bossSpots). PLACE and OnMap stay for spots known in yards.

local floorsOf = {}   -- instance -> its one floor's tile list

local function Apply()
    if not ns.MapDungeonMaps then return end
    for inst in pairs(OURS) do
        local t = floorsOf[inst] or {}
        floorsOf[inst] = t
        for i = 1, 12 do t[i] = ns.MEDIA .. "Dungeons\\" .. inst .. "_pick_" .. i end
        if state.on then
            -- (ours = true: a map of ours, not the game's; never over a map the game has)
            local have = ns.MapDungeonMaps[inst]
            -- (named by the dungeon: with no name the map and the book said "Floor 1", the user 2026-12-02)
            if not have or have.ours then ns.MapDungeonMaps[inst] = { { tiles = t, name = OURS[inst] }, ours = true } end
        elseif ns.MapDungeonMaps[inst] and ns.MapDungeonMaps[inst].ours then
            ns.MapDungeonMaps[inst] = nil
        end
    end
end

-- Shadows by the hour, on a dungeon under the open sky. The idea put to the user, 2026-12-01 (the Ruins of
-- Lordaeron's walls throwing shadows that turn with the hour, as the lie of the land does on the zone maps):
-- "Yesyesyes!" Eight layers a dungeon (tools\dungeon_shadows.py, <instance>_C0 .. C7: the shadow its walls, towers
-- and roofs throw with the light in the north, north-east, east and so round; white, the strength in the alpha),
-- over the place the tool printed, in the floor canvas's own units. As Relief.lua lays the land's thrown shadows:
-- the two layers the light stands between, each by how near the light is to it. The light's bearing is the hour x
-- 15 degrees (east at 6, south at noon, west at 18), its strength Relief.lua's own (weaker by night).
-- Cost: eight textures on the one canvas, two of them shown; a look five times a second while a dungeon's map
-- shows, which compares two values and acts on a change (the light's step is five game minutes).
-- Not done: clear view cuts the floor's tiles and not these.
local SHADOWS = { [2999] = { x = 259.18, y = 57.68, w = 482.97, h = 552.03 },
                  [2998] = { x = 73.11, y = 47.11, w = 855.37, h = 573.45 },    -- (2998: the land's own ridges and hills)
                  [2959] = { x = 220.16, y = 40.16, w = 561.87, h = 587.09 },   -- (2959: the city's walls, towers and domes)
                  [3039] = { x = 187.60, y = 50.60, w = 626.84, h = 566.20 },   -- (3039: the valley's ridges)
                  [3001] = { x = 85.37, y = 100.66, w = 828.65, h = 463.74 } }  -- (3001: the terrace's rim of rock)
local SHADE = { 0.07, 0.06, 0.11, 0.55 }     -- (as tools\dungeon_shadows.py's TONE and STRENGTH)
local shade = { tex = {} }

local function ShadowsOff()
    if not shade.inst then return end
    for _, t in ipairs(shade.tex) do t:Hide() end
    shade.inst, shade.step = nil, nil
end

local function ShadowsNow()
    local canvas, key
    if ns.DungeonInkSurface then canvas, key = ns.DungeonInkSurface() end   -- (not "a and f()": that keeps one value)
    local inst = tonumber(key and key:match("^d(%d+):"))
    local s, c = inst and SHADOWS[inst], state
    local have = inst and ns.MapDungeonMaps and ns.MapDungeonMaps[inst]
    if not (s and c.on and c.shadows ~= false and have and have.ours) then return ShadowsOff() end
    local hour = (ns.MapHourNow and ns.MapHourNow() or 12) % 24
    local step = math.floor(hour * 12)
    if shade.inst == inst and shade.step == step then return end
    if not shade.tex[1] then
        for i = 1, 8 do
            local t = canvas:CreateTexture(nil, "ARTWORK", nil, 2)      -- (over the floor's tiles, under marks and ink)
            if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
            if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
            t:SetBlendMode("BLEND")
            shade.tex[i] = t
        end
    end
    if shade.inst ~= inst then
        for i = 1, 8 do
            local t = shade.tex[i]
            t:SetTexture(ns.MEDIA .. "Dungeons\\" .. inst .. "_C" .. (i - 1))
            t:ClearAllPoints()
            t:SetPoint("TOPLEFT", canvas, "TOPLEFT", s.x, -s.y)
            t:SetSize(s.w, s.h)
        end
    end
    shade.inst, shade.step = inst, step
    local k = 1
    if ns.ReliefLight then
        local _, _, strength = ns.ReliefLight(hour)
        k = strength or 1
    end
    local b = hour * 15 / 45
    local i, f = math.floor(b) % 8, b - math.floor(b)
    for n = 0, 7 do
        local w = (n == i and (1 - f)) or (n == (i + 1) % 8 and f) or 0
        local t = shade.tex[n + 1]
        if w > 0.004 then
            t:SetVertexColor(SHADE[1], SHADE[2], SHADE[3], SHADE[4] * k * w)
            t:Show()
        else
            t:Hide()
        end
    end
end
ns.DungeonMapsShadows = ShadowsNow      -- (the offline test)

local shadeClock = CreateFrame("Frame")
local shadeWait = 0
shadeClock:SetScript("OnUpdate", function(_, dt)
    shadeWait = shadeWait + (dt or 0)
    if shadeWait < 0.2 then return end
    shadeWait = 0
    ShadowsNow()
end)

-- the map on screen drawn again after a change: inside the dungeon, or looking at it from outside
local function Redraw()
    if IsInInstance and IsInInstance() then
        if ns.UpdateDungeon then ns.UpdateDungeon() end
    elseif ns.DungeonPreviewing and ns.DungeonPreviewing() then
        -- (only when it is one of ours that is looked at: another dungeon's map stays as it is)
        local key
        if ns.DungeonInkSurface then _, key = ns.DungeonInkSurface() end   -- (not "a and f()": that keeps one value)
        local inst = tonumber(key and key:match("^d(%d+):"))
        if not (inst and OURS[inst]) then return end
        if ns.EndDungeonPreview then ns.EndDungeonPreview() end
        if state.on and ns.PreviewDungeon then ns.PreviewDungeon(inst) end
    end
end

-- for the Lab's test commands: the dungeons that have a map, laying them again, the map on screen again, both switches
ns.DungeonMapsOurs = OURS
ns.DungeonMapsApply, ns.DungeonMapsRedraw = Apply, Redraw
function ns.DungeonMapsSet(on, shadows)
    state.on, state.shadows = on ~= false, shadows ~= false
    Apply()
    shade.step = nil
    ShadowsNow()
end

local login = CreateFrame("Frame")
login:RegisterEvent("PLAYER_LOGIN")
login:SetScript("OnEvent", function() Apply() end)

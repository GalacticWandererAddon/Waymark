local _, ns = ...

-- Doors, chests, switches, quest things and friendly NPCs on the dungeon map (Data\DungeonObjects.lua):
-- which door wants which key, which open with a fight, where the chests, switches, the things quests
-- send you to, and the quest givers, trainers and vendors are; also on the outside caves before it.
--  dungeon.objects = "icons":  a small round icon on each, its tooltip on hover
--                    "hidden": no icons, the tooltip still shows over the spot (so a quill mark
--                              drawn there carries it)
--                    "off":    nothing
--  dungeon.objectScale: the icons' size.
--  dungeon.allChests / allQuests: also the lesser chests (only sometimes there) and the quest things
--                    found all over a floor; patrols: the monsters that walk, their way in dots.
--  Only the QUEST pins show unless asked for (the user, 2026-11-14: "I want only Q pins showing on default"):
--  keyDoors (locked doors), chests, npcs (quest givers, trainers, vendors) and otherThings (a forge, a
--  mailbox, a rune, a machine) are each a switch that is off until ticked, as levers and fight doors were.
--  They have no line in the defaults or the presets: unset is off.
-- The lesser ones (a door that opens with the fight, a chest that's only sometimes there) are
-- smaller and fainter; several of the same thing close together are one icon with a count;
-- an icon that would sit on a boss marker moves aside.
-- With the quill in hand (Notebook.lua) a pin can be dragged where it belongs; right-click: put it
-- back, or hide it (ns.db.objectSpots, ns.db.objectHidden). With the quill the pins show even in
-- "hidden" (faintly), and a pin you hid shows fainter still, to bring it back.
-- A layer on the floor's canvas (ns.DungeonInkSurface, as the found notes' rings), in the
-- picture's own pixels, so the icons grow and shrink with the map; looked at a few times a second.
-- Otherwise hover only: clicks go through to the map and the quill.

local SHEET = ns.MEDIA .. "DungeonPins"
local CELLS = 16                                               -- (64 px cells, left to right)
local CELL = { locked = 0, event = 1, chest = 2, switch = 3, postbox = 4, fire = 5, rune = 6, gear = 7,
               quest = 8, npc = 9, patrol = 12, dot = 13 }  -- (10: the reticle, 11: the old easy-pull mark: unused)
-- a monster a quest sends you to wears the quest pin: a dungeon's (or cave's) quest is a quest
-- like any other here, and the reticle is never ours for slay quests (the user, 2026-11-02)
CELL.mob = CELL.quest
local DOT = 3                                                  -- a patrol's dots: size, and...
local DOT_GAP = 9                                              -- ...px between them, on the picture
local SIZE = 24                                                -- on the 1002 x 668 picture
local MINOR = 0.72                                             -- the lesser ones' size and...
local MINOR_ALPHA = 0.7                                        -- ...strength
-- the round pins at rest: a little fainter and a touch off their full colour, so they sit in the map; full
-- under the pointer (the user, 2026-11-14: "they stand out more than they need to". The pins, never the ink)
local REST_ALPHA, REST_TINT = 0.74, { 0.88, 0.85, 0.78 }
local BOSS_CLEAR = 20                                          -- px kept between an icon and a boss marker

-- Quest marks on our own dungeon maps (DungeonMaps.lua, ns.MapDungeonMaps[inst].ours; out of the Lab with the maps
-- on 7 Dec, the user: 'Place the pickups inside the dungeon as "!" the return just inside the entrance as "?" too.
-- Then move dungeonmaps out of the lab and into the addon for real'). The user's pick, 6 Dec, of mockups/told-marks/dungeon-quests/sheet-v3.jpg: "E is cool! We use the "!" and
-- "?" we use all other places." So no round pin there: a thing to collect is a small candle glow in place (the ten
-- Reliquary heirlooms each in its painted niche), where a quest's monsters walk a faint cold mist; where a quest is
-- taken a "!", where it is handed in a "?", the zone maps' own giver icons (Pin.lua's ns.DressQuestIcon: the icon
-- set, the level's colour) at the zone maps' size on screen (Pin.xml's 16, times ns.PinScale). Hover still says what
-- it is. An entry's .role (Lab/DungeonMaps.lua: "start", "end", "both", "goal") says which; without one, by its kind.
local GLOW = ns.MEDIA .. "DungeonGlow"                        -- (soft round, white: QuestGround.lua's blob)
local GIVER_PX = 16                                           -- the zone maps' giver pin (Pin.xml), on screen
local QUESTIE_ICONS = "Interface\\AddOns\\Questie\\Icons\\"   -- (as QuestData.lua hands the zone maps' givers)
-- a candle: a warm pool and a small bright heart, light added (canvas px of the 1002 x 668 picture: a niche is ~15)
local CANDLE = { size = 20, a = 0.30, c = { 0.94, 0.66, 0.47 } }
local CANDLE_CORE = { size = 7, a = 0.45, c = { 1.0, 0.88, 0.62 } }
-- the mist: three soft rounds a little apart (by the spot, so each gathering lies its own way), cold, faint
local MIST = { sizes = { 38, 30, 24 }, a = 0.20, c = { 0.50, 0.78, 0.86 }, spread = 7 }
local GOAL_HIT = { goal = 12, mist = 22 }                     -- the hover's reach, canvas px (niches lie 15 apart)

-- Story marks: a quest's mark drawn from its own story, on a map of ours (the Lab's, as E). The user's picks, 6 Dec,
-- of mockups/told-marks/dungeon-quests/story/sheet-hall-3.jpg (the stories: story/ideas.md):
--   The Restless Dead, B: "The tomb opened from inside; the cold walks north from it" (the user: "B restless dead is
--     REALLY good"): the south tomb's painted lid moved aside, its inside dark, cold light up the corridor, so E's
--     mist has a source.
--   The Treaty of Understanding, B: "Broken once, mended in gold"; the user: "Abit too white tablet", so its stone is
--     the painting's own tone round it, the gold mend still reading. Its "!" stands up and left of it (the sheet's
--     rule: "a little above the thing so the mark under it still shows"); the hover takes both.
--   Old Ironforge Incursion, C: "Durgen in his own forge-heat" (not the torn floor: "The texture doesnt fit well").
--   An Ancient Grudge, C: "the Attendant's broken words, dot dot dot, toward his Thane", "if you can manage not to hit
--     the walls with it": the dots go by the floor, through the door between the rooms (a path baked offline).
-- A painted one is two pictures over the floor's tiles at their own 2 px a unit (tools/dungeon_story_bake.py,
-- Media/DungeonStory; the small tablet at 3): the painting changed (BLEND) and its light (ADD, baked at 1 / STORY_LIT so it is lit
-- STORY_LIT times, as E's candles, while its quest is pointed at). On the canvas itself, as the Lab's shadows: under the
-- ink, the skulls and the marks. Shown while its quest is not done (a done quest leaves no story mark), as the goals'
-- lights while the map shows its things. Hover: the quest's own marks (the tablet, the souls' mist by the tomb, the
-- skulls) carry it; the drawings have none of their own (one spot, one tooltip).
-- (out of the Lab with our dungeon maps, 7 Dec; the user, asked whether the Hall's four drawings ship with the maps:
-- "Yes they come too")
local STORY_ART = ns.MEDIA .. "DungeonStory\\"
local STORY_LIT = 1.6
local WORDS = { c = { 0.75, 0.92, 1.0 }, a = 0.75, core = { 0.9, 1.0, 1.0 }, coreA = 0.6 }   -- (story2.broken_words)
local STORY = {
    [3065] = { [1] = {
        { quest = "The Restless Dead", art = "3065_tomb", box = { 462.0, 474.0, 64.0, 128.0 } },
        { quest = "The Treaty of Understanding", art = "3065_treaty", box = { 455.26, 241.30, 21.33, 21.33 },
          -- (its "!" off it, left and up: 0.35 of the icon's size and 3.4 units left, 0.56 of it up, so its glyph clears
          -- the stone at any zoom; the sheet's own: a 16-unit icon 9 left, 9 up)
          under = "The Treaty of Understanding", lift = { -0.35, 0.56, -3.4, 0 } },
        { quest = "Old Ironforge Incursion", art = "3065_forge", box = { 479.0, 241.0, 64.0, 64.0 } },
        -- (baked: tools/dungeon_story_bake.py, the walk grid's way from the Attendant to Faldrim, none nearer a wall
        -- than 1.5 units, each glow seen no further than 1.0 from its dot: x, y, glow, heart (canvas units), strength)
        { quest = "An Ancient Grudge", dots = {
            { 446.91, 457.03, 4.00, 1.60, 1.00 },
            { 448.59, 456.88, 3.02, 1.60, 0.94 },
            { 450.29, 456.88, 2.70, 1.50, 0.88 },
            { 455.39, 456.88, 2.70, 1.50, 0.81 },
            { 457.09, 456.88, 2.70, 1.50, 0.75 },
            { 458.79, 456.88, 2.70, 1.50, 0.69 },
            { 463.89, 456.88, 2.70, 1.50, 0.62 },
            { 465.59, 456.88, 2.70, 1.50, 0.56 },
        } },
    } },
}
ns.DungeonStoryMarks = STORY   -- (the offline check and the render read them)

local layer, sig
local pins, dots = {}, {}
local onCave = false  -- (on a minimap-style outside cave, Cave.lua, not the dungeon map)

local function Minor(o)
    return o[8] or o[1] == "event" or (o[5] or ""):find("^Sometimes here") ~= nil
end

local function Ours(inst)
    local m = inst and ns.MapDungeonMaps and ns.MapDungeonMaps[inst]
    return m and m.ours and true or false
end

-- what a thing is to a quest: "start", "end", "both", "goal" or nil (Lab/DungeonMaps.lua's .role; else by its kind)
local function Role(o)
    if o.role then return o.role end
    local k = o[1]
    if k == "npc" then return "both" end
    if k == "quest" then return (o[5] or ""):lower():find("starts the quest") and "start" or "goal" end
    if k == "mob" then return "goal" end
end
ns.DungeonObjectRole = Role

-- the quest a thing is for: a "For:" line, "Gives <quest>, ...", any "what: <quest>" line ("Kill for: The Restless
-- Dead", "Starts: ..."), else its own name (once a thing)
local questOf = setmetatable({}, { __mode = "k" })
local function QuestOf(o)
    local id = questOf[o]
    if id == nil then
        id = false
        if ns.QuestIdByName then
            for line in (o[5] or ""):gmatch("[^\n]+") do
                local q = line:match("^For:%s*(.+)$") or line:match("^Gives (.-), ") or line:match("^Gives (.-) and ")
                          or line:match("^Gives (.+)$")
                id = q and ns.QuestIdByName(q) or false
                if not id then
                    q = line:match("^[^:]+:%s*(.+)$")
                    id = q and ns.QuestIdByName(q) or false
                end
                if id then break end
            end
            if not id then id = ns.QuestIdByName(o[4]) or false end
        end
        questOf[o] = id
    end
    return id or nil
end

-- a giver's mark now: "!" (to take), "?" (to hand in), "?-" (in your log, not ready), or nil (nothing to do there),
-- and the quest. A quest our data does not know: "!" where one starts, "?" where one ends.
local function GiverMark(o, role)
    local id = QuestOf(o)
    if not id then return role == "end" and "?" or "!" end
    local QL = ns.QuestLogPretend or C_QuestLog
    local have = QL and QL.IsOnQuest and select(2, pcall(QL.IsOnQuest, id)) == true
    if have then
        if role == "start" then return nil, id end
        local ready = not (ns.ToldComplete and not ns.ToldComplete(id) and ns.ToldCarried and not ns.ToldCarried(id))
        return ready and "?" or "?-", id
    end
    if role == "end" then return nil, id end
    local done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and select(2, pcall(C_QuestLog.IsQuestFlaggedCompleted, id)) == true
    if done then return nil, id end
    return "!", id
end
ns.DungeonGiverMark = GiverMark

-- the giver's icon on screen: the zone maps' size, whatever the dungeon map's zoom (the layer grows with it)
local function GiverSize(p)
    local canvas = layer and layer:GetParent()
    local k = canvas and canvas:GetScale() or 1
    if not k or k <= 0 then k = 1 end
    local group = p.giverGroup or "questie"
    local own = ns.db and ns.db[group] and ns.db[group].scale
    return GIVER_PX * (ns.PinScale and ns.PinScale(group, own) or 1) / k
end

-- the light of a goal: a candle (a thing to take) or the mist (monsters to fight), on the pin's own frame
local function Seed(x, y) return (math.floor(x * 7919 + y * 104729) % 997) / 997 end
local function Lights(p, kind)
    p.lights = p.lights or {}
    local want = kind == "mist" and #MIST.sizes or 2
    for i = 1, math.max(want, #p.lights) do
        local t = p.lights[i]
        if i <= want and not t then
            t = p:CreateTexture(nil, "ARTWORK", nil, i)
            t:SetTexture(GLOW)
            t:SetBlendMode("ADD")
            p.lights[i] = t
        end
        if t then t:SetShown(i <= want) end
    end
    return p.lights
end
local function DrawLight(p, kind, x, y, strength)
    local L = Lights(p, kind)
    p.lightKind, p.lightStrength = kind, strength
    if kind == "mist" then
        local r = Seed(x, y) * 6.283
        for i, size in ipairs(MIST.sizes) do
            local t = L[i]
            local a = r + (i - 1) * 2.1
            local d = i == 1 and 0 or MIST.spread
            t:ClearAllPoints()
            t:SetPoint("CENTER", p, "CENTER", math.cos(a) * d, math.sin(a) * d)
            t:SetSize(size, size)
            t:SetVertexColor(MIST.c[1], MIST.c[2], MIST.c[3], MIST.a * strength)
        end
    else
        for i, spec in ipairs({ CANDLE, CANDLE_CORE }) do
            local t = L[i]
            t:ClearAllPoints()
            t:SetPoint("CENTER", p, "CENTER")
            t:SetSize(spec.size, spec.size)
            t:SetVertexColor(spec.c[1], spec.c[2], spec.c[3], spec.a * strength)
        end
    end
end
local function LightsOff(p)
    for _, t in ipairs(p.lights or {}) do t:Hide() end
    p.lightKind = nil
end

-- the story marks laid now (STORY's entries), and the canvas they are on
local storyShown, storyCanvas = {}, nil
local function StoryQuest(s) return ns.QuestIdByName and ns.QuestIdByName(s.quest) or nil end
local function StoryDone(s)
    local id = StoryQuest(s)
    return id and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
           and select(2, pcall(C_QuestLog.IsQuestFlaggedCompleted, id)) == true or false
end
local function StoryTex(file, blend, sub)
    local t = storyCanvas:CreateTexture(nil, "ARTWORK", nil, sub)   -- (over the tiles (and the shadows' 2), under the ink)
    if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
    if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
    if file then t:SetTexture(file) end
    t:SetBlendMode(blend)
    return t
end
-- its strength now: its quest pointed at (a mark, or the log's line) lights it STORY_LIT times
local function StoryLight(s, lit)
    local k = s.full * (lit and STORY_LIT or 1)
    if s.soak then s.soak:SetVertexColor(1, 1, 1, s.full) end
    if s.light then s.light:SetVertexColor(1, 1, 1, math.min(1, k / STORY_LIT)) end
    for i, d in ipairs(s.dots or {}) do
        local g, c = s.dotTex[i * 2 - 1], s.dotTex[i * 2]
        g:SetVertexColor(WORDS.c[1], WORDS.c[2], WORDS.c[3], math.min(1, WORDS.a * d[5] * k))
        c:SetVertexColor(WORDS.core[1], WORDS.core[2], WORDS.core[3], math.min(1, WORDS.coreA * d[5] * k))
    end
end
local function StoryHide(s)
    if s.soak then s.soak:Hide() end
    if s.light then s.light:Hide() end
    for _, t in ipairs(s.dotTex or {}) do t:Hide() end
end
local function StoryOff()
    for _, s in ipairs(storyShown) do StoryHide(s) end
    storyShown = {}
end
-- lay this floor's story marks (each once: its pictures made the first time), those whose quest is not done
local function StoryLay(canvas, marks, full)
    StoryOff()
    if storyCanvas and storyCanvas ~= canvas then   -- (another canvas: made again there)
        for _, list in pairs(STORY) do for _, fl in pairs(list) do for _, s in ipairs(fl) do
            s.soak, s.light, s.dotTex = nil, nil, nil
        end end end
    end
    storyCanvas = canvas
    for _, s in ipairs(marks or {}) do
        if not StoryDone(s) then
            s.questId, s.full = StoryQuest(s), full
            if s.art then
                local x, y, w, h = s.box[1], s.box[2], s.box[3], s.box[4]
                s.soak = s.soak or StoryTex(STORY_ART .. s.art .. "_soak", "BLEND", 3)
                s.light = s.light or StoryTex(STORY_ART .. s.art .. "_light", "ADD", 4)
                for _, t in ipairs({ s.soak, s.light }) do
                    t:ClearAllPoints()
                    t:SetPoint("TOPLEFT", canvas, "TOPLEFT", x, -y)
                    t:SetSize(w, h)
                    t:Show()
                end
            elseif s.dots then
                s.dotTex = s.dotTex or {}
                for i, d in ipairs(s.dots) do
                    for j, size in ipairs({ d[3], d[4] }) do
                        local n = i * 2 - 2 + j
                        local t = s.dotTex[n] or StoryTex(GLOW, "ADD", 4)
                        s.dotTex[n] = t
                        t:ClearAllPoints()
                        t:SetPoint("CENTER", canvas, "TOPLEFT", d[1], -d[2])
                        t:SetSize(size, size)
                        t:Show()
                    end
                end
            end
            storyShown[#storyShown + 1] = s
        end
    end
end
-- the story mark a giver stands over (its "!" lifted off it), by the giver's name
local function StoryUnder(name)
    for _, s in ipairs(storyShown) do if s.under == name then return s end end
end
-- a giver's icon on its pin, or lifted up-left off a story mark under it (the pin's hover then reaching it too)
local function PlaceGiver(p)
    local L = p.giverLift
    p.giver:ClearAllPoints()
    if L then
        local s = p.giverPx or 16
        local dx, dy = L[1] * s + (L[3] or 0), L[2] * s + (L[4] or 0)   -- (a share of its size, and canvas units)
        p.giver:SetPoint("TOPLEFT", p, "TOPLEFT", dx, dy)
        p.giver:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", dx, dy)
        p:SetHitRectInsets(math.min(0, dx), -math.max(0, dx), -math.max(0, dy), math.min(0, dy))
    else
        p.giver:SetAllPoints()
        p:SetHitRectInsets(0, 0, 0, 0)
    end
end

-- A pin's tooltip in our glass (One log on; OneLog.lua's ns.GlassTip). The user, 5 Dec: "Dont forget this. Our
-- pins in dungeon/cavers". The thing's name first, soft; a quest it is for ("For: Knowledge in the Deeps") as our
-- quest pins' row, its level, the gold name, the map's "!" or "?"; its other notes faint; "Hidden..." faint; the
-- clicks only with Shift. A quest our data does not know by that name keeps its line as written.
-- (6 Dec, the user: "Lets add the expected and our usual intercations with hovers, tooltips, titles to these
-- locations": any "what: quest" line is the quest's row too, its "what" ("Kill for", "Starts", "Drops Head of ...")
-- a faint line over it; "For:" says nothing over it, as before)
-- A quest's lights lit together, as a zone map's spots glow with the one pointed at (Pin.lua): the ten heirlooms'
-- candles, the dead's mist. The quest of the mark pointed at, or of the line pointed at in the log's Dungeons page
-- (OneDungeons.lua, ns.DungeonQuestMarksLight). The mark under the pointer keeps its own light (OnEnter).
local hoverQuest, logQuest, pointed
local function Lit(p)
    local q = hoverQuest or logQuest
    return (q and p.questId == q) and true or false
end
local function Relight()
    local n = 0
    for _, p in ipairs(pins) do
        if p:IsShown() and p.lightKind and p ~= pointed then
            local on = Lit(p)
            if on then n = n + 1 end
            DrawLight(p, p.lightKind, p.lx or 0, p.ly or 0, (p.full or 1) * (on and 1.6 or 1))
        end
    end
    -- (and the story marks: the tomb's cold, the forge's heat, the gold, the Attendant's words)
    local q = hoverQuest or logQuest
    for _, s in ipairs(storyShown) do
        local on = (q and s.questId == q) and true or false
        if on then n = n + 1 end
        StoryLight(s, on)
    end
    return n
end
-- (the log's Dungeons page: a quest's line pointed at lights its lights here; nil: out. How many it lit)
function ns.DungeonQuestMarksLight(id)
    if logQuest == id then
        local n = 0
        for _, p in ipairs(pins) do if id and p:IsShown() and p.lightKind and p.questId == id then n = n + 1 end end
        for _, s in ipairs(storyShown) do if id and s.questId == id then n = n + 1 end end
        return n
    end
    logQuest = id
    return Relight()
end
local function MenuHint(self)
    return self.hidden and "show it again" or self.questId and "quest details, put it back, or hide it" or "put it back, or hide it"
end
local function GlassTip(self)
    local shift = IsShiftKeyDown()
    local rows = { { text = self.name .. (self.n and ("  (" .. self.n .. ")") or ""), c = "soft", at = "left", size = 13 } }
    for line in (self.note or ""):gmatch("[^\n]+") do
        local what, quest = line:match("^([^:]+):%s*(.+)$")
        local id = quest and ns.QuestIdByName and ns.QuestIdByName(quest)
        if id and what ~= "For" then rows[#rows + 1] = { text = what, c = "faint", at = "left", wrap = true } end
        if id and ns.GlassQuestRow then
            local QL = ns.QuestLogPretend or C_QuestLog
            local have = QL and QL.IsOnQuest and select(2, pcall(QL.IsOnQuest, id)) == true
            local done = not have and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and select(2, pcall(C_QuestLog.IsQuestFlaggedCompleted, id)) == true
            -- (a quest done says "done" at the right, as on a door: its name stays gold, "Gold for quest title", 6 Dec)
            local r = ns.GlassQuestRow(id, have and "have" or done and "done" or nil, quest, done or nil)
            r.gap = 2
            rows[#rows + 1] = r
        else
            rows[#rows + 1] = { text = line, c = "faint", at = "left", wrap = true }
        end
    end
    if self.hidden then rows[#rows + 1] = { text = "Hidden. Only shows while the quill is out.", c = "faint", at = "left", wrap = true } end
    local lines = ns.HintLines and ns.HintLines({ { ns.QuillOut() and "Drag" or "Ctrl-drag", "move it" },
                                                  { "Right-click", MenuHint(self) } }) or {}
    if shift then
        for i, h in ipairs(lines) do rows[#rows + 1] = { text = h, c = "faint", at = "left", gap = i == 1 and 4 or nil } end
    end
    ns.ShiftRefresh(self, self:GetScript("OnEnter"))
    return ns.GlassTip(self, { kind = "object", rows = rows, shift = #lines > 0 and not shift,
                               map = ns.DungeonZoneMapID and ns.DungeonZoneMapID() or nil,
                               scale = ns.GlassTipScale and ns.GlassTipScale(self) or 1 })
end

local function Pin(i)
    local p = pins[i]
    if p then return p end
    p = CreateFrame("Frame", nil, layer)
    p.bfiTag = "object pin"
    p.tex = p:CreateTexture(nil, "ARTWORK")
    p.tex:SetAllPoints()
    p.tex:SetTexture(SHEET)
    p.count = p:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    p.count:SetPoint("CENTER", p, "TOPRIGHT", -3, -3)
    p.count:SetTextColor(1, 0.9, 0.6)
    p:EnableMouse(true)
    p:SetScript("OnEnter", function(self)
        self.tex:SetAlpha(self.full or 1)
        self.tex:SetVertexColor(1, 1, 1)
        if self.lightKind then DrawLight(self, self.lightKind, self.lx or 0, self.ly or 0, (self.full or 1) * 1.6) end  -- (pointed at: a little brighter)
        -- (its quest's other lights with it, and its line in the tracker, as a zone map's spot)
        pointed, hoverQuest = self, self.questId
        Relight()
        if self.questId and ns.HoverQuestGlow then ns.HoverQuestGlow(self.questId) end
        if ns.OneLog and ns.OneLog() and ns.GlassTip then
            local ok, done = pcall(GlassTip, self)
            if ok and done then
                if GameTooltip:IsOwned(self) then GameTooltip:Hide() end
                return
            end
            if not ok and ns.Log then ns.Log("The dungeon pin's glass tooltip failed, using the game's:", tostring(done)) end
        end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(self.name .. (self.n and ("  (" .. self.n .. ")") or ""), 1, 0.82, 0.3)
        for line in (self.note or ""):gmatch("[^\n]+") do GameTooltip:AddLine(line, 1, 1, 1, true) end
        if self.hidden then GameTooltip:AddLine("Hidden. Only shows while the quill is out.", 0.6, 0.8, 1, true) end
        local quill = ns.QuillOut()
        ns.Hints({ { quill and "Drag" or "Ctrl-drag", "move it" },
                   { "Right-click", MenuHint(self) } })
        GameTooltip:Show()
    end)
    p:SetScript("OnLeave", function(self)
        self.tex:SetAlpha((self.full or 1) * REST_ALPHA)
        self.tex:SetVertexColor(REST_TINT[1], REST_TINT[2], REST_TINT[3])
        if pointed == self then
            local was = hoverQuest
            pointed, hoverQuest = nil, nil
            Relight()
            if was and ns.HoverQuestGlow then ns.HoverQuestGlow(nil) end
        end
        if self.lightKind then DrawLight(self, self.lightKind, self.lx or 0, self.ly or 0, (self.full or 1) * (Lit(self) and 1.6 or 1)) end
        GameTooltip:Hide()
        if ns.GlassTipHide then ns.GlassTipHide(self) end
    end)
    -- (Controls.lua) picked up with Ctrl, or the quill out; right-click: its menu, quill or not;
    -- any other press is the map's under it (the quill's catcher, else the dungeon map: a drag pans)
    p:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" then return end
        if ns.PicksUp() then
            self.dragging = { GetCursorPosition() }
            GameTooltip:Hide()
            if ns.GlassTipHide then ns.GlassTipHide(self) end
            return
        end
        self.handed = true
        if onCave then return ns.CaveViewPress(true, button) end
        if not (ns.InkCatcherPress and ns.InkCatcherPress(true, button)) and ns.DungeonMapDown then ns.DungeonMapDown(button) end
    end)
    p:SetScript("OnMouseUp", function(self, button)
        local spots = ns.db.objectSpots
        if button == "LeftButton" and self.handed then
            self.handed = nil
            if onCave then return ns.CaveViewPress(false, button) end
            if not (ns.InkCatcherPress and ns.InkCatcherPress(false, button)) and ns.DungeonMapUp then ns.DungeonMapUp(button) end
            return
        end
        if button == "RightButton" then
            local fk, k = self.floorKey, self.key
            local hid = ns.db.objectHidden
            local function Hide(on)
                hid[fk] = hid[fk] or {}
                hid[fk][k] = on or nil
                sig = nil
            end
            local items = {}
            -- (its quest's page first, the words a zone map's quest pin has in its menu)
            local id = self.questId
            if id and ns.OpenQuest and not self.hidden then
                items[#items + 1] = { "quest details", function() ns.OpenQuest(id) end }
            end
            if self.hidden then
                items[#items + 1] = { "show it again", function() Hide(false) end }
            else
                if spots[fk] and spots[fk][k] then
                    items[#items + 1] = { "reset position", function() spots[fk][k] = nil; sig = nil end }
                end
                items[#items + 1] = { "hide this pin", function() Hide(true) end }
            end
            if ns.QuillMenu then ns.QuillMenu(items) end
        elseif self.dragging then
            local d = self.dragging
            self.dragging = false
            local cx, cy = GetCursorPosition()
            if math.abs(cx - d[1]) + math.abs(cy - d[2]) < 4 * UIParent:GetEffectiveScale() then sig = nil return end  -- (a click: no move)
            local x, y = self:GetCenter()
            local s = self:GetEffectiveScale() / layer:GetEffectiveScale()
            x, y = x * s - layer:GetLeft(), layer:GetTop() - y * s
            spots[self.floorKey] = spots[self.floorKey] or {}
            spots[self.floorKey][self.key] = { math.floor(x / 1002 * 10000 + 0.5) / 10000, math.floor(y / 668 * 10000 + 0.5) / 10000 }
            sig = nil
        end
    end)
    p:SetScript("OnUpdate", function(self)
        if not self.dragging then return end
        if not IsMouseButtonDown("LeftButton") then return end
        local cx, cy = GetCursorPosition()
        local s = layer:GetEffectiveScale()
        local x = math.max(0, math.min(1002, cx / s - layer:GetLeft()))
        local y = math.max(0, math.min(668, layer:GetTop() - cy / s))
        self:ClearAllPoints()
        self:SetPoint("CENTER", layer, "TOPLEFT", x, -y)
    end)
    pins[i] = p
    return p
end

-- the boss markers' spots on this floor (yours over the shipped ones, as Dungeon.lua), in picture px
local function BossSpots(inst, floor)
    local out = {}
    local mine = ns.db.bossSpots and ns.db.bossSpots[inst] or {}
    for name, s in pairs(ns.DungeonBosses and ns.DungeonBosses[inst] or {}) do
        if mine[name] == nil and s[1] == floor then out[#out + 1] = { s[2] * 1002, s[3] * 668 } end
    end
    for _, s in pairs(mine) do
        if s and s[1] == floor then out[#out + 1] = { s[2] * 1002, s[3] * 668 } end
    end
    return out
end

-- a spot moved straight away from any boss marker it would cover
local function Clear(x, y, bosses)
    for _ = 1, 3 do
        local moved = false
        for _, b in ipairs(bosses) do
            local dx, dy = x - b[1], y - b[2]
            local d = math.sqrt(dx * dx + dy * dy)
            if d < BOSS_CLEAR then
                if d < 0.5 then dx, dy, d = 1, 0, 1 end
                x, y = b[1] + dx / d * BOSS_CLEAR, b[2] + dy / d * BOSS_CLEAR
                moved = true
            end
        end
        if not moved then break end
    end
    return x, y
end

-- what this floor shows: its pins the settings let through, and a pin for each patrol (at the middle
-- of its way, carrying its tooltip)
local function Shown(c, list, patrols, ours)
    local out = {}
    for _, o in ipairs(list or {}) do
        local minor = Minor(o)
        local k = o[1]
        -- (on a map of ours an npc with a quest is a giver: its "!" or "?" shows as the zone maps' do, npcs ticked or not)
        if (k == "locked" and not c.keyDoors) or (k == "chest" and not c.chests) or (k == "npc" and not c.npcs and not (ours and Role(o)))
           or ((k == "postbox" or k == "fire" or k == "rune" or k == "gear") and not c.otherThings)
           or (k == "chest" and minor and not c.allChests) or ((k == "quest" or k == "mob") and minor and not c.allQuests)
           or k == "danger" or (k == "patrol" and c.patrols == false)
           or (k == "switch" and not c.switches) or (k == "event" and not c.fightDoors) then  -- (off at first: start small, the user)  -- ("danger": easy pulls, gone)
            -- (left out)
        else
            out[#out + 1] = o
        end
    end
    if c.patrols ~= false then
        for _, pt in ipairs(patrols or {}) do
            local w = pt[3]
            local m = math.floor(#w / 4) * 2 + 1            -- (its middle point)
            out[#out + 1] = { "patrol", w[m], w[m + 1], pt[1], pt[2] }
        end
    end
    return out
end

local function Dot(i)
    local d = dots[i]
    if d then return d end
    d = layer:CreateTexture(nil, "ARTWORK")
    d:SetTexture(SHEET)
    d:SetTexCoord(CELL.dot / CELLS, (CELL.dot + 1) / CELLS, 0, 1)
    d:SetVertexColor(0.85, 0.32, 0.22)
    dots[i] = d
    return d
end

-- each patrol's way as dots DOT_GAP px apart along it
local function DrawWays(patrols, scale, on)
    local n = 0
    if on then
        for _, pt in ipairs(patrols or {}) do
            local w, carry = pt[3], 0
            for j = 1, #w - 3, 2 do
                local x0, y0, x1, y1 = w[j] * 1002, w[j + 1] * 668, w[j + 2] * 1002, w[j + 3] * 668
                local len = math.sqrt((x1 - x0) ^ 2 + (y1 - y0) ^ 2)
                local t = carry
                while t < len do
                    n = n + 1
                    local d = Dot(n)
                    d:SetSize(DOT * scale, DOT * scale)
                    d:ClearAllPoints()
                    d:SetPoint("CENTER", layer, "TOPLEFT", x0 + (x1 - x0) * t / len, -(y0 + (y1 - y0) * t / len))
                    d:SetAlpha(0.7)
                    d:Show()
                    t = t + DOT_GAP * scale
                end
                carry = t - len
            end
        end
    end
    for i = n + 1, #dots do dots[i]:Hide() end
end

local function Hide()
    if layer then layer:Hide() end
    StoryOff()
    sig = nil
end

local function Update()
    local c = ns.db.dungeon
    local mode = c.objects or "icons"
    local scale = c.objectScale or 1
    local canvas, key = ns.DungeonInkSurface()
    onCave = false
    -- (else a dungeon's outside cave in the minimap style: Cave.lua; presses there are its view's)
    if not canvas and ns.CavePinSurface then
        canvas, key = ns.CavePinSurface()
        onCave = canvas ~= nil
    end
    local inst, floor = (key or ""):match("^d(%d+):(%w+)$")
    inst, floor = tonumber(inst), tonumber(floor) or floor  -- ("out", "out2": the outside caves)
    local list = inst and ns.DungeonObjects and ns.DungeonObjects[inst]
    list = list and list[floor]
    local patrols = inst and ns.DungeonPatrols and ns.DungeonPatrols[inst]
    patrols = patrols and patrols[floor]
    if mode == "off" or not (list or patrols) then return Hide() end
    if not layer then layer = CreateFrame("Frame", nil, canvas) end
    if layer:GetParent() ~= canvas then layer:SetParent(canvas) sig = nil end  -- (another surface: laid out again)
    local writing = ns.Quill and ns.Quill() and true or false
    for _, p in ipairs(pins) do if p.dragging then return end end  -- (not while one's being moved)
    -- (a map of ours: its givers' marks follow your log, so their state is part of what is drawn)
    local ours = not onCave and Ours(inst)
    local marks = ""
    if ours then
        local m = {}
        for _, o in ipairs(list or {}) do
            local role = Role(o)
            if role and role ~= "goal" then m[#m + 1] = tostring((GiverMark(o, role))) end
        end
        marks = table.concat(m, ",") .. ":" .. tostring(ns.db.questie and ns.db.questie.color)
                .. ":" .. (ns.PinScale and #m > 0 and string.format("%.2f", ns.PinScale("questie", ns.db.questie and ns.db.questie.scale)) or "")
    end
    -- (its story marks: each there while its quest is not done)
    local story = ours and STORY[inst] and STORY[inst][floor]
    if story then
        local m = {}
        for i, s in ipairs(story) do m[i] = StoryDone(s) and "d" or "s" end
        marks = marks .. ":" .. table.concat(m)
    end
    local s = key .. ":" .. mode .. ":" .. scale .. ":" .. tostring(writing) .. ":" .. tostring(c.allChests) .. tostring(c.allQuests)
              .. tostring(c.switches) .. tostring(c.fightDoors) .. tostring(c.keyDoors) .. tostring(c.chests) .. tostring(c.npcs) .. tostring(c.otherThings)
              .. tostring(c.patrols) .. ":" .. tostring(ours) .. ":" .. marks
    if s ~= sig then
        sig = s
        layer:ClearAllPoints()
        layer:SetPoint("TOPLEFT", canvas, "TOPLEFT")
        layer:SetSize(1002, 668)
        layer:SetFrameLevel(canvas:GetFrameLevel() + 6)  -- (over the found notes' rings and the ink)
        local bosses = BossSpots(inst, floor)
        local floorKey = inst .. ":" .. floor
        local mine = ns.db.objectSpots[floorKey] or {}
        local hidden = ns.db.objectHidden[floorKey] or {}
        list = Shown(c, list, patrols, ours)
        DrawWays(patrols, scale, c.patrols ~= false and (mode == "icons" or writing))
        if story and (mode == "icons" or writing) then StoryLay(canvas, story, (mode ~= "icons") and 0.5 or 1) else StoryOff() end
        local lq = hoverQuest or logQuest
        for _, s in ipairs(storyShown) do StoryLight(s, (lq and s.questId == lq) and true or false) end
        for i, o in ipairs(list) do
            local p = Pin(i)
            local minor = Minor(o)
            -- (a map of ours: a goal is light, a giver the zone maps' "!" or "?"; anything else, and every other map, the pin)
            local role = ours and Role(o)
            local look = role == "goal" and (o[1] == "mob" and "mist" or "goal") or role and "giver" or nil
            local size = SIZE * scale * (minor and MINOR or 1)
            if look == "goal" or look == "mist" then size = GOAL_HIT[look] * scale end
            p.giverPx = nil
            p:SetSize(size, size)
            p:SetFrameLevel(layer:GetFrameLevel() + (minor and 1 or 2))
            p:ClearAllPoints()
            p.floorKey, p.key = floorKey, string.format("%s@%.3f,%.3f", o[4], o[2], o[3])
            local moved = mine[p.key]
            local x, y
            -- (a light stays exactly where its thing lies, in its niche: only an icon steps aside from a boss)
            if moved then x, y = moved[1] * 1002, moved[2] * 668
            elseif look == "goal" or look == "mist" then x, y = o[2] * 1002, o[3] * 668
            else x, y = Clear(o[2] * 1002, o[3] * 668, bosses) end
            p:SetPoint("CENTER", layer, "TOPLEFT", x, -y)
            local cell = CELL[o[7] or o[1]] or 0
            p.tex:SetTexCoord(cell / CELLS, (cell + 1) / CELLS, 0, 1)
            p.hidden = hidden[p.key] and true or nil
            local see = mode == "icons" or writing
            p.tex:SetShown(see and not look)
            p.full = (minor and MINOR_ALPHA or 1) * ((mode ~= "icons") and 0.5 or 1) * (p.hidden and 0.35 or 1)
            local over = p.IsMouseOver and p:IsMouseOver()
            p.tex:SetAlpha(p.full * (over and 1 or REST_ALPHA))
            if over then p.tex:SetVertexColor(1, 1, 1) else p.tex:SetVertexColor(REST_TINT[1], REST_TINT[2], REST_TINT[3]) end
            p.lx, p.ly = x, y
            p.questId = QuestOf(o)   -- (its quest: lit with the others, the menu's "quest details")
            if (look == "goal" or look == "mist") and see then
                DrawLight(p, look, x, y, p.full * ((over or Lit(p)) and 1.6 or 1))
            else
                LightsOff(p)
            end
            if look == "giver" then
                local mark, id = GiverMark(o, role)
                if not p.giver then
                    p.giver = p:CreateTexture(nil, "ARTWORK", nil, 3)
                    p.giver:SetAllPoints()
                end
                local turnin = mark == "?" or mark == "?-"
                p.giverGroup = turnin and "turnins" or "questie"
                local art = ns.QuestieArt and ns.QuestieArt()
                if ns.DressQuestIcon then
                    ns.DressQuestIcon(p, p.giver, p.giverGroup, { id = id, level = id and ns.QuestLevelOf and ns.QuestLevelOf(id) or nil,
                        kind = art and "file" or nil, value = art and (QUESTIE_ICONS .. (turnin and "complete" or "available") .. ".blp") or nil,
                        l = 0, r = 1, t = 0, b = 1 })
                end
                if mark == "?-" then   -- (in your log, not ready: the "?" greyed, as the glass rows draw it)
                    p.giver:SetDesaturated(true)
                    p.giver:SetVertexColor(0.78, 0.78, 0.78, 1)
                end
                p.giver:SetAlpha(p.full)
                p.giver:SetShown(see and mark ~= nil)
                p.giverPx = GiverSize(p)
                p:SetSize(p.giverPx, p.giverPx)
                local under = see and mark ~= nil and StoryUnder(o[4])   -- (a story mark under it: the "!" lifted off it)
                p.giverLift = under and under.lift or nil
                PlaceGiver(p)
            elseif p.giver then
                p.giver:Hide()
                p.giverLift = nil
                PlaceGiver(p)
            end
            p.count:SetText(o[6] and o[6] > 1 and o[6] or "")
            p.count:SetShown(mode == "icons" or writing)
            p.name, p.note, p.n = o[4], o[5], o[6]
            p:SetShown(writing or not p.hidden)  -- (one you hid: only with the quill, to bring it back)
        end
        for i = #list + 1, #pins do pins[i]:Hide() end
    end
    layer:Show()
end

-- a boss's quest lines (Data\DungeonObjects.lua's DungeonBossQuests) into the open tooltip (Dungeon.lua's markers and list)
function ns.DungeonBossQuestLines(inst, name)
    local t = ns.DungeonBossQuests and ns.DungeonBossQuests[inst]
    local lines = t and name and t[name]
    if not lines then return end
    for line in lines:gmatch("[^\n]+") do GameTooltip:AddLine(line, 1, 0.82, 0.3, true) end
end

-- the dungeon map zoomed (Dungeon.lua's Layout): the givers' icons kept at the zone maps' size on screen
function ns.DungeonObjectsZoom()
    if not (layer and layer:IsShown()) then return end
    for _, p in ipairs(pins) do
        if p.giverPx and p:IsShown() then
            p.giverPx = GiverSize(p)
            p:SetSize(p.giverPx, p.giverPx)
            if p.giverLift then PlaceGiver(p) end
        end
    end
end

-- for /bfi check (Check.lua): what the layer shows now
function ns.DungeonObjectsShown()
    if not (layer and layer:IsShown()) then return 0 end
    local n = 0
    for _, p in ipairs(pins) do if p:IsShown() then n = n + 1 end end
    return n
end

C_Timer.NewTicker(0.3, ns.Timed("DungeonObjects tick", function()
    if ns.db and ns.db.dungeon and ns.DungeonInkSurface then Update() end
end))

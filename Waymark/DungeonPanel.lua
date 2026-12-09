local _, ns = ...

-- The dungeon panel (out of the Lab on 2026-12-07, One log's slice 3; Forever only, Era leaves it out). 2 Dec 2026.
-- What kills here (Dangers.lua's note) and the Bosses list (Dungeon.lua's slip) as ONE section: "the way through",
-- the bosses in the order walked on a thin road, each danger on the road before the boss it lies in front of (one that
-- comes when a boss falls: after him). The user, 2 Dec: "a little foldable quiet glass panel that has the 4 to 5 or 3
-- to 5 things that are most likely to kill you", "it needs to be able to come off. And it needs to be able to stay on
-- its own"; then of the two looks, "Yes, take the other out. "way through" wins."; of mockups/dungeon-panel/
-- way-through-1.jpg's "At rest", "Open" and "On its own": "Your pictures are looking nice with the dangers over
-- tracker there."
--
-- On wherever One log is (ns.OneLog()); the bench's hidden switch (ns.db.dungeonPanel.on, no settings row) can turn
-- it off. Off, or with the classic quest log: the note and the list as shipped. On, new replaces old: the note's card
-- and the Bosses slip stay in; on the dungeon's map only the count and the "!" are left, and a click on either brings
-- this section out.
--
-- Joined (the free tracker, One log on, its top not the quest panel's): the tracker's own first section, inside its
-- glass, as wide as it, its lines starting under it (Tracker.lua leaves the room ns.TrackerRoom asks; the room eases
-- with the section's own ease, so the quests glide). The user, of the side join: "Over/under is better." Joined, a
-- drag on its head moves the whole tracker (by the tracker's own head), the tracker's top rule is its red; "part
-- from the tracker" on its head's menu (the quest panel's own words) takes it out onto its own small glass with the red rule on top; alone, a drag by its head
-- to the tracker's top (a brass rule shows where) joins it again. Where it cannot join it stands alone. A drag on a line
-- of the road moves nothing: lines are for clicks. Outside a dungeon it shows only while a dungeon's map is up.
--
-- Its head is the tracker's own place head (the tracker's header font and size, spaced capitals, a diamond, a rule
-- fading out) in the note's dusty red, the dungeon's name, "n of m" at the right. A click on it folds and unfolds.
--   At rest (folded): the road from where you stand up to the next boss, he wearing a quiet "next"; if no danger lies
--     in that stretch, the first danger after him too. Never the worst of the whole dungeon.
--   Open: the road. Bosses behind you fold into one quiet line ("3 behind you"), the next five bosses with their
--     dangers, then one quiet line for the rest ("14 further in"); a click on either opens it. It takes what its road
--     needs; joined, the quests under it give way down to the zone's head and one quest. A divider at its foot (the
--     tracker's own kind) sets the most the open road takes (lab.openMax). Past that the wheel moves it a whole line at
--     a time, no line drawn cut, the tracker's small arrow where more lies above or below.
-- The look (3 Dec, panel D of mockups/dungeon-panel/boss-names-4.jpg, picked by the user; the numbers are
-- make_boss_names_4.py's): a boss's name in Felipa, copper, its first letter a drop capital standing on the road (no
-- ring, no skull: "D, the first letter"), the next boss the brightest, later ones a step calmer, the last boss 1.25
-- times with a thin rule and a small diamond under him. A danger's face is its line in the hand, the typed title not
-- shown ("dangers basically just repeating the handwritten title"); one with no hand line shows its title typed, in
-- bone. Two inks: the stretch you are in (up to the next boss, and his own stretch) in the note's red, every later
-- danger in a dried brown-red ("Too much reddish"). Rares as they were: blue, the log's ring.
--
-- The clicks (rules/controls.md): the head folds; a danger's click opens its words in place, again shuts them, one
-- open at a time (the order never moves); a boss's click shows him on the dungeon's map, his skull lit; Shift-click
-- on a boss, your note; a line's right-click its menu; the panel's menu on the head; a right-click on the bare glass
-- shuts the open words; a drag by the head moves it. No hover box at all: the user, "the hover tooltip box with all
-- the lettering is not needed ... Hover to see where on map"; pointing at a line lights it with the quest panel's
-- soft band ("the hoverglow on the lines in the panel however, they are hard and ugly. use same as in told-panel")
-- and lights its place on the dungeon's map.
-- Every rule of the note is read from Dangers.lua (ns.DangersParts), never copied here. What is saved for it is the
-- note's own (ns.db.dungeon: dangersOpen, dangersFolded, dangersLocked, dangersScale, dangersPlainHand); its own:
-- where it stands alone (ns.db.dungeonPanel.at), whether it is joined (join), the two quiet lines opened (behind,
-- further), its size picked by hand (sized), the open road's most (openMax), the dungeon last shown (last).
-- Cost: looked at ten times a second while it is up (four otherwise): a few comparisons; drawn only on a change.

local WHITE = "Interface\\Buttons\\WHITE8X8"
local LABART = ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")   -- (One log's pictures, out of the Lab 7 Dec)
-- (a boss's ring on the road: the log's own, 16 px drawn at 9, as its road has them (tools/road_art.py); a killed one
-- filled. The game's round mask, 64 px drawn at 8, was "still pixelated", the user 2 Dec)
local RING, DOT = LABART .. "RoadRing", LABART .. "PartyDot"
local ARROW = LABART .. "ScrollArrow"            -- (the tracker's own small "v" for more, OneLog.lua's scroll marks)
local PLAIN = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local HAND = (ns.MEDIA or "") .. "Fonts\\NothingYouCouldDo.ttf"
local DIAMOND = (ns.MEDIA or "") .. "World\\WorldDiamond"
local SWEEP = (ns.MEDIA or "") .. "World\\WorldSweep"
local STRIKE = (ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")) .. "Strike"

local RED = { 0.86, 0.40, 0.30 }                                  -- (the note's rust red: Dangers.lua's G_RED)
local HEADC, HEAD_LIT = { 0.82, 0.60, 0.48 }, { 0.96, 0.76, 0.62 }   -- (a head's words: the red, dusted; lit under the pointer)
local TEXT, SOFT, FAINT = { 0.91, 0.89, 0.85 }, { 0.66, 0.64, 0.58 }, { 0.46, 0.44, 0.40 }
local LEADC, RUST, BLUE = { 0.88, 0.69, 0.41 }, { 0.81, 0.48, 0.38 }, { 0.56, 0.69, 0.82 }
local LUCKY, PENCIL, ROADC = { 0.85, 0.73, 0.54 }, { 0.93, 0.90, 0.82 }, { 0.69, 0.55, 0.33 }
local GR, GG, GB, GA = 0.055, 0.06, 0.07, 0.78                    -- (the one glass: OneLog.lua)
local EDGE_L, EDGE_R, EDGE_B = 10, 18, 10                         -- (its soft edges, outside the box)
local LIGHT_A, TEXEL = 0.22, 1.35
local WIDTH = 276
local SOFT_IN = 0.3                                               -- (what comes fades in, the glass grows: the note's figure)
local NEAR = 36                                                   -- (how close its foot must come to the tracker's top to join)
local ROADX, NAMEX = 13, 26                                       -- (the road line and its rings; every name)
-- (the bosses' names: Felipa, copper; mockups/dungeon-panel/make_boss_names_4.py's colours. Their capitals 13.5 px at
-- the game's size in the picture, the quest titles' Friz there 12.7 px: Felipa's capitals are 0.76 of its size (its own
-- H), so its size is 1.4 times the tracker's quest size. The last boss 1.25 times; the drop capital 1.6 times the name)
local FELIPA = (ns.MEDIA or "") .. "Fonts\\Felipa-Regular.ttf"
local COPPER, COPPER_DEEP = { 0.871, 0.620, 0.447 }, { 0.729, 0.416, 0.251 }
local COPPER_LIT, COPPER_CALM = { 0.949, 0.698, 0.486 }, { 0.800, 0.573, 0.416 }
local BONE_T = { 0.784, 0.741, 0.647 }                            -- (typed words: a calm bone, a step under the names)
local DRIED, DRIED_A = { 0.690, 0.384, 0.290 }, 0.70              -- (a later danger: the hand's dried ink; 62 % drawn, a step up)
local NAME_K, LAST_K, DROP_K = 1.4, 1.25, 1.6
local FEL_CAP, FEL_FOOT = 0.76, 0.28                              -- (Felipa: its capitals' height, its baseline over its foot)
local AHEAD, SPARE = 5, 2                                         -- (bosses shown ahead; fewer left than SPARE after them: all)
-- (a quest at a boss, shown, never said: a small "!" after his name, the user's pick of 6 Dec, panel 3 of
-- mockups/dungeon-panel/quests-under-bosses-1.jpg with "!" for the bag: "This, but with "!" instead maybe. And some say
-- to show (not say) the boss has a quest, but you didnt pick it up". The game's own minimap "!" cut tight to its glyph
-- out of Forever's sheet (ObjectIconsAtlas, file 1121272, measured: the gold one 425-433 across, 520-538 down; under it
-- the game's grey one, 554-572, a quest not yet yours; 15 clear rows each side, nothing beside), 9 by 18 texels drawn
-- 0.8 of the name's capitals high (about 11 px): within twice its size. Another client: the gossip "!", greyed for one
-- not yet yours)
local BANG_FILE, BANG_ELSE, BANG_K = 1121272, "Interface\\GossipFrame\\AvailableQuestIcon", 0.8
local BANG_CUT = { held = { 425 / 1024, 434 / 1024, 520.5 / 1024, 538.5 / 1024 }, open = { 425 / 1024, 434 / 1024, 554.5 / 1024, 572.5 / 1024 } }
local bangSheet   -- (Forever's sheet is the one measured: its "?" stands where the log's cut of it was measured)
local function BangSheet()
    if bangSheet == nil then
        local info = C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestTurnin")
        bangSheet = (info and info.file == BANG_FILE) and true or false
    end
    return bangSheet
end

local panel
local rows = {}
local st = { room = 0, scroll = 0 }       -- what is drawn now: s (the state), join, t (the tracker), room, scroll
local anim = {}                           -- { hFrom, hTo, hT }: its height on its way
local last                                -- the signature last drawn
local P                                   -- ns.DangersParts
local Tick, Redraw, RoomStep              -- (below)

local function Cfg() return ns.db and ns.db.dungeon end
-- Its own saved state: ns.db.dungeonPanel (BattlefieldInfo.lua DEFAULTS; out of the Lab 7 Dec). at, join, sized,
-- openMax, behind, further, last: the player's own placement, kept across presets, setups and characters (Setups.lua
-- KEEP_IN). on: the bench's switch alone, no settings row: only `false` turns the panel off. Carried over once from
-- the Lab's store (WaymarkDB.lab.dungeonpanel, marked moved, never deleted): not `look`, `bosses` or `was` ("A" and
-- "B" both meant on, and the panel is on wherever One log is).
local CARRY = { "at", "join", "sized", "openMax", "behind", "further", "last" }
local SCRATCH = {}   -- (before the settings are read: nothing is saved there)
local readyOwn
local function Own()
    local c = ns.db and ns.db.dungeonPanel
    if type(c) ~= "table" then return SCRATCH end
    if not readyOwn then
        readyOwn = true
        local old = WaymarkDB and type(WaymarkDB.lab) == "table" and WaymarkDB.lab.dungeonpanel
        if type(old) == "table" and not old.moved then
            for _, k in ipairs(CARRY) do
                if old[k] ~= nil and c[k] == nil then c[k] = old[k] end
            end
            old.moved = true
        end
    end
    return c
end
ns.DungeonPanelCfg = Own   -- (the Lab's bench: Lab/TestBench.lua)
-- On wherever One log is (the user, 2 Dec: "'way through' wins"; with the classic quest log, and on Era, the old note
-- card and the Bosses slip as in 1.3.3), unless the bench switched it off.
local function IsOn()
    if not (ns.db and ns.OneLog and ns.OneLog()) then return false end
    return Own().on ~= false
end
function ns.DungeonPanelOn() return IsOn() end

local function Font(fs, font, size)
    if not (pcall(fs.SetFont, fs, font, size, "") and fs:GetFont()) then fs:SetFont(PLAIN, size, "") end
end
-- the tracker's own font for a kind of line ("header", "quest", "objective"; Tracker.lua's TextFor), with its shadow
local function TFont(fs, kind, more)
    local key, size, flags
    if ns.TrackerTextFor then key, size, flags = ns.TrackerTextFor(kind) end
    size = (size or (kind == "header" and 13 or kind == "objective" and 11 or 12)) + (more or 0)
    if not (key and ns.SetFontSafe and pcall(ns.SetFontSafe, fs, key, size, flags or "") and fs:GetFont()) then Font(fs, PLAIN, size) end
    fs:SetShadowColor(0, 0, 0, 1)
    fs:SetShadowOffset(1, -1)
    return size
end
local function Colour(fs, c, a) fs:SetTextColor(c[1], c[2], c[3], a or 1) end
local function Grad(x, way, c, a, z)
    x:SetVertexColor(1, 1, 1, 1)
    if not (CreateColor and x.SetGradient and pcall(x.SetGradient, x, way, CreateColor(c[1], c[2], c[3], a), CreateColor(c[1], c[2], c[3], z))) then
        x:SetVertexColor(c[1], c[2], c[3], (a + z) / 2)
    end
end
-- spaced capitals, as the tracker's place heads (OneLog.lua's Spaced)
local function Spaced(s)
    local t = s:upper():gsub("([%z\1-\127\194-\244][\128-\191]*)", function(ch) return ch == " " and "   " or ch .. " " end)
    return (t:gsub("%s+$", ""))
end
-- a frame's box in UIParent's units: left, top, width, height. into: a table to fill in place of a new one (the
-- tracker's box, read at each look: JoinTarget)
local function Box(f, into)
    if not (f and f.GetLeft and UIParent) then return nil end
    local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local l, t, w, h = f:GetLeft(), f:GetTop(), f:GetWidth(), f:GetHeight()
    if not (l and t and w and h) then return nil end
    if into then
        into[1], into[2], into[3], into[4] = l * s, t * s, w * s, h * s
        return into
    end
    return { l * s, t * s, w * s, h * s }
end

-- What it is about ---------------------------------------------------------------------------------------

-- a dungeon's bosses in the order walked, and its rares (the list's own names and kinds: Dungeon.lua). Asked
-- several times a look, so kept for a second: the list is built anew at each asking there.
local kept = {}
local function Bosses(inst)
    local c = Cfg()
    if not (ns.DungeonNames and c and c.bossList) then return {}, {} end   -- (the settings' "Boss list", read as the list reads it)
    local now = GetTime()
    if kept.inst == inst and now - (kept.at or 0) < 1 then return kept.main, kept.rare end
    local main, rare = {}, {}
    local names, kind = ns.DungeonNames(inst)
    for _, n in ipairs(names or {}) do
        if not kind[n] then main[#main + 1] = n elseif kind[n] == "rare" then rare[#rare + 1] = n end
    end
    kept.inst, kept.at, kept.main, kept.rare = inst, now, main, rare
    return main, rare
end
-- the quest "!" after each boss's name: "held" a quest done at him that you hold, not yet ready; else "open" one done
-- at him you can take now and have not; else none (ready, turned in, not yet yours: the log keeps those). One his drop
-- starts (An Unsent Letter) is one to take there, nothing to do at him once yours. The Dungeons page's own tie
-- (ns.DungeonQuestsAtBoss, OneDungeons.lua), asked again only when the log's quests change (its version)
local function QuestMarks(inst, bosses)
    local W = ns.WorldLog
    if not (ns.DungeonQuestsAtBoss and W) then return {} end
    local key = tostring(inst) .. ":" .. tostring(W.version) .. ":" .. table.concat(bosses, "|")
    if kept.qkey == key then return kept.q end
    local out = {}
    for _, b in ipairs(bosses) do
        local ok, list = pcall(ns.DungeonQuestsAtBoss, inst, b)
        for _, q in ipairs(ok and type(list) == "table" and list or {}) do
            if q.state == "held" and not (q.place and q.place.starts) then out[b] = "held"
            elseif q.state == "open" and not out[b] then out[b] = "open" end
        end
    end
    kept.qkey, kept.q = key, out
    return out
end
local function Has(inst)
    local c = Cfg()
    if c.dangers ~= false and P.List(inst) then return true end
    return #(Bosses(inst)) > 0
end
-- the dungeon whose map is up; else the one you stand in; else none. (Not the one last shown: after a reload in
-- Redridge it put up "Excavation Site", a dungeon nobody had chosen, kept from a map shown the day before. The user,
-- 2 Dec, shots/99.webp: "This appeared on reload.")
local function About()
    local over = ns.dungeonOverlay
    if ns.DungeonInkSurface and over and over:IsVisible() then
        local canvas, key = ns.DungeonInkSurface()
        local id = canvas and tonumber((tostring(key or ""):match("^d(%d+):")))
        if id and Has(id) then
            if Own().last ~= id then Own().last = id end
            return id
        end
    end
    if IsInInstance and IsInInstance() then
        local id = select(8, GetInstanceInfo())
        if id and Has(id) then
            if Own().last ~= id then Own().last = id end
            return id
        end
    end
    return nil
end
-- what the found notes say at a boss's spot: its number, its words (Notebook.lua)
local function FoundNote(inst, name)
    local s = P.BossSpot(inst, name)
    if s and ns.FoundNoteAt then return ns.FoundNoteAt(inst, s[1], s[2], s[3]) end
end

-- the road: the bosses in the order walked, a danger before the first boss it lies in front of (pastWith), one that
-- comes when a boss falls after him (after), one no boss ends before them all. { { kind, e | name }, ... }
local function Walk(list, bosses)
    local at, before, after, loose = {}, {}, {}, {}
    for i, n in ipairs(bosses) do at[n] = i end
    for _, e in ipairs(list or {}) do
        local first
        for _, b in ipairs(e.pastWith or {}) do
            if at[b] and (not first or at[b] < at[first]) then first = b end
        end
        if first then
            before[first] = before[first] or {}
            table.insert(before[first], e)
        else
            local a
            for _, b in ipairs(e.after or {}) do
                if at[b] and (not a or at[b] < at[a]) then a = b end
            end
            if a then
                after[a] = after[a] or {}
                table.insert(after[a], e)
            else
                loose[#loose + 1] = e
            end
        end
    end
    local seq = {}
    for _, e in ipairs(loose) do seq[#seq + 1] = { "danger", e } end
    for _, n in ipairs(bosses) do
        for _, e in ipairs(before[n] or {}) do seq[#seq + 1] = { "danger", e } end
        seq[#seq + 1] = { "boss", n }
        for _, e in ipairs(after[n] or {}) do seq[#seq + 1] = { "danger", e } end
    end
    return seq
end
-- where you stand on the road: the next boss alive (index in seq; nil: every boss is down), the first index of
-- the stretch you are in (after the last boss before him), and the next danger on the road from there
local function Where(seq, dead)
    local nextAt
    for i, it in ipairs(seq) do
        if it[1] == "boss" and not dead[it[2]] then nextAt = i break end
    end
    local from = 1
    for i = (nextAt or (#seq + 1)) - 1, 1, -1 do
        if seq[i][1] == "boss" then from = i + 1 break end
    end
    local nextDanger
    for i = from, #seq do
        if seq[i][1] == "danger" then nextDanger = seq[i][2] break end
    end
    -- (the stretch in the note's red: from here up to the boss after the next; every boss down, none)
    local redTo = from
    if nextAt then
        redTo = #seq + 1
        for i = nextAt + 1, #seq do
            if seq[i][1] == "boss" then redTo = i break end
        end
    end
    return nextAt, from, nextDanger, redTo
end

-- The tracker it is the first section of ----------------------------------------------------------------------

-- the free tracker it may join, its box, and how the quest panel hangs on it already. (Its box is one table filled
-- again at each asking, never a new one: asked at every look of the driver. Read at once by every caller, never kept)
local joinBox = {}
local function JoinTarget()
    if not (ns.OneLog and ns.OneLog() and ns.OneLogJoinState) then return nil end
    local dock, dockLeft, t = ns.OneLogJoinState()
    if not (t and t:IsShown()) then return nil end
    local tb = Box(t, joinBox)
    if not tb then return nil end
    return t, tb, dock, dockLeft
end
-- (the tracker's top is not free when the tracker is hung under the quest panel)
local function TopFree(dock) return dock ~= "under" end
-- joined now: the tracker (nil: it stands alone). Never placed by hand: joined.
local function Joined()
    local lab = Own()
    if lab.join == false then return nil end   -- (dragged out by hand)
    local t, tb, dock = JoinTarget()
    if not (t and TopFree(dock)) then return nil end
    return t, tb
end
-- while it is dragged: would it join if let go here (its foot near the tracker's top, or over the tracker's top part)
local function Near()
    local t, tb, dock = JoinTarget()
    local pb = t and panel and Box(panel)
    if not (pb and TopFree(dock)) then return nil, tb end
    local tl, tr, tt = tb[1], tb[1] + tb[3], tb[2]
    local pl, pr, pt, pf = pb[1], pb[1] + pb[3], pb[2], pb[2] - pb[4]
    if not (pl < tr and pr > tl) then return nil, tb end
    if math.abs(pf - tt) < NEAR or (pt > tt - NEAR and pt < tt + pb[4]) then return "in", tb end
    return nil, tb
end
-- (OneLog.lua: the tracker's top is taken, the quest panel may not hang over it)
function ns.DungeonPanelJoin() return (panel and panel:IsShown() and st.join) and "top" or nil end
-- (OneLog.lua's glass watch: joined, it lies inside the tracker's own box, so there is nothing to add)
function ns.DungeonPanelJoined() return nil end
-- (Tracker.lua: the room it leaves at its top for this section, in the tracker's units; 0 for any other frame)
function ns.TrackerRoom(frame)
    if not (st.t and frame == st.t) then return 0 end
    return st.room or 0
end

-- The glass ------------------------------------------------------------------------------------------------

-- its own glass, the one glass's recipe (OneLog.lua's Glass): a dark ground with soft edges outside the box,
-- and the red rule along the top. Joined it lays none: it is inside the tracker's glass.
local function BuildGlass(f)
    local own = {}
    local function Tex(layer, sub)
        local x = f:CreateTexture(nil, layer or "BACKGROUND", nil, sub or -1)
        x:SetTexture(WHITE)
        own[#own + 1] = x
        return x
    end
    local G = { GR, GG, GB }
    local back = Tex()
    back:SetVertexColor(GR, GG, GB, GA)
    back:SetAllPoints()
    local left = Tex()
    left:SetPoint("TOPRIGHT", f, "TOPLEFT")
    left:SetPoint("BOTTOMRIGHT", f, "BOTTOMLEFT")
    left:SetWidth(EDGE_L)
    Grad(left, "HORIZONTAL", G, 0, GA)
    local right = Tex()
    right:SetPoint("TOPLEFT", f, "TOPRIGHT")
    right:SetPoint("BOTTOMLEFT", f, "BOTTOMRIGHT")
    right:SetWidth(EDGE_R)
    Grad(right, "HORIZONTAL", G, GA, 0)
    local under = Tex()
    under:SetPoint("TOPLEFT", f, "BOTTOMLEFT")
    under:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT")
    under:SetHeight(EDGE_B)
    Grad(under, "VERTICAL", G, 0, GA)
    local ROWS, step = 6, EDGE_B / 6
    for i = 0, ROWS - 1 do
        local a = GA * (1 - (i + 0.5) / ROWS)
        local l = Tex()
        l:SetSize(EDGE_L, step)
        l:SetPoint("TOPRIGHT", f, "BOTTOMLEFT", 0, -i * step)
        Grad(l, "HORIZONTAL", G, 0, a)
        local r = Tex()
        r:SetSize(EDGE_R, step)
        r:SetPoint("TOPLEFT", f, "BOTTOMRIGHT", 0, -i * step)
        Grad(r, "HORIZONTAL", G, a, 0)
    end
    f.light = f:CreateTexture(nil, "BACKGROUND", nil, 4)
    own[#own + 1] = f.light
    f.light:SetTexture(SWEEP)
    f.light:SetAllPoints()
    f.light:SetVertexColor(RED[1] * 0.8, RED[2] * 0.8, RED[3] * 0.8, LIGHT_A)
    local rule = Tex("BORDER", 2)
    rule:SetVertexColor(RED[1], RED[2], RED[3], 0.95)
    rule:SetPoint("TOPLEFT")
    rule:SetPoint("TOPRIGHT")
    rule:SetHeight(1)
    local ruleL = Tex("BORDER", 2)
    ruleL:SetSize(EDGE_L, 1)
    ruleL:SetPoint("TOPRIGHT", f, "TOPLEFT")
    Grad(ruleL, "HORIZONTAL", RED, 0, 0.95)
    local ruleR = Tex("BORDER", 2)
    ruleR:SetSize(EDGE_R, 1)
    ruleR:SetPoint("TOPLEFT", f, "TOPRIGHT")
    Grad(ruleR, "HORIZONTAL", RED, 0.95, 0)
    f.ownGlass = own
end
local function OwnGlass()
    if not panel then return end
    local lent = st.join and true or false
    if panel.lent == lent then return end
    panel.lent = lent
    for _, x in ipairs(panel.ownGlass) do x:SetShown(not lent) end
end
local function Light(w, h)
    local u0 = 1 - math.min(1, (w + EDGE_R) / TEXEL / 256)
    local um = 1 - EDGE_R / TEXEL / 256
    panel.light:SetTexCoord(u0, um, 0, math.min(1, h / TEXEL / 512))
end

-- The room in the tracker ------------------------------------------------------------------------------------

-- (the room follows the section's height while that eases; joining or parting it eases by itself over the same
-- 0.3 s. Each step moves the tracker's lines, Tracker.lua's ns.TrackerRoomMoved, nothing else is laid again)
local roomer = CreateFrame("Frame")
roomer:Hide()
local function RoomWant()
    if not (st.join and panel and panel:IsShown() and not panel.moving) then return 0 end
    return math.max(0, (panel:GetHeight() or 0) - (st.overlap or 0))
end
RoomStep = function(dt)
    local want = RoomWant()
    local was = st.room or 0
    if anim.hT and st.join and not st.roomT then
        st.room = want                      -- (the section's own ease: the room goes with it)
    elseif math.abs(want - was) > 0.05 then
        if st.roomTo ~= want then st.roomFrom, st.roomTo, st.roomT = was, want, 0 end
        st.roomT = (st.roomT or 0) + (dt or 0)
        local k = math.min(1, st.roomT / SOFT_IN)
        k = k * k * (3 - 2 * k)
        st.room = st.roomFrom + (st.roomTo - st.roomFrom) * k
        if k >= 1 then st.roomT, st.roomTo = nil, nil end
    else
        st.room, st.roomT, st.roomTo = want, nil, nil
    end
    if math.abs((st.room or 0) - was) > 0.01 and ns.TrackerRoomMoved then pcall(ns.TrackerRoomMoved) end
    if math.abs(RoomWant() - (st.room or 0)) < 0.05 and not anim.hT then roomer:Hide() else roomer:Show() end
end
roomer:SetScript("OnUpdate", function(_, e) RoomStep(e) end)

-- Dragging, and where it stands ----------------------------------------------------------------------------

local function Locked() local c = Cfg() return c and c.dangersLocked end
local drag = CreateFrame("Frame")
drag:Hide()
local splice, hint
local function HideRules()
    if splice then splice:SetAlpha(0) splice:Hide() end
    if hint then hint:SetAlpha(0) hint:Hide() end
end
-- (while it is dragged: a faint rule on the tracker's top that can take it, lit when let go there would join: the
-- quest panel's own way of showing a join)
drag:SetScript("OnUpdate", function()
    if not (panel and panel.moving) then return end
    -- (moved by our own hand, as the tracker's head moves it (Tracker.lua's DragStart): the cursor's travel added to
    -- where it was, kept in reach. The game's StartMoving on a frame clamped to the screen "threw it up and to the left
    -- on the grab", the tracker's own finding; the user, 2 Dec, of this panel: "offset it ... from cursor")
    local g = st.grab
    if g then
        local x, y = GetCursorPosition()
        local nl = math.max(40 - g.w, math.min(g.sw - 40, g.l + (x - g.cx) / g.s))
        local nt = math.max(24, math.min(g.sh, g.t + (y - g.cy) / g.s))
        panel:ClearAllPoints()
        panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", nl, nt)
    end
    if not ns.OneLogRule then return end
    local kind, tb = Near()
    local t, _, dock = JoinTarget()
    if not (tb and t and TopFree(dock)) then HideRules() return end
    if not hint then
        hint = ns.OneLogRule()
        splice = ns.OneLogRule({ 0.95, 0.72, 0.42 })
    end
    local f = kind and splice or hint
    local other = kind and hint or splice
    other:SetAlpha(0)
    other:Hide()
    f:Lay(false)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", tb[1], tb[2])
    f:SetSize(math.max(1, tb[3]), kind and 2 or 1)
    f:SetAlpha(kind and 1 or 0.46)
    f:Show()
end)
-- (a short record of each drag, its start and its end, for /bfi check: the cursor, its top left, its scale and
-- UIParent's, joined or alone. The user, 2 Dec, a second report of a drag fault: "Clicking it then offset it by the
-- amount shown in pic 6, from cursor, reload fixed it." Kept until the cause is seen in a record.)
local function Record(what)
    local cx, cy = GetCursorPosition and GetCursorPosition()
    local rec = st.rec or {}
    st.rec = rec
    rec[#rec + 1] = string.format("%s: cursor %.0f,%.0f; at %.1f,%.1f; scale %.3f (UI %.3f); %s",
        what, cx or -1, cy or -1, panel:GetLeft() or -1, panel:GetTop() or -1, panel:GetEffectiveScale() or -1,
        UIParent:GetEffectiveScale() or -1, st.join and "joined" or "alone")
    while #rec > 4 do table.remove(rec, 1) end
end
-- the tracker's own head (Tracker.lua's header): joined, a drag on the section's head is a drag on the tracker
local function TrackerHead() return st.join and st.t and st.t.oneHeader or nil end
local function DragStart(self)
    if not (panel and self and self.line and self.line.kind == "head") then return end   -- (the body never drags)
    local th = TrackerHead()
    if th then
        -- (joined: the whole tracker moves, exactly as by its own head)
        local fn = th:GetScript("OnDragStart")
        if fn then fn(th) end
        st.trackerDrag = th
        return
    end
    if Locked() or panel.moving then return end
    panel.moving = true
    -- (taken by the hand, it holds still: its height settles now, never grows under the hand, and it is pinned to
    -- the screen where it stands. The user, 2 Dec: "a bug that pushed it to top of the screen and fought me moving it")
    if anim.hT then
        anim.hT = nil
        panel:SetHeight(anim.hTo)
    end
    local l, t = panel:GetLeft(), panel:GetTop()
    if not (l and t) then panel.moving = nil return end
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
    local cx, cy = GetCursorPosition()
    local s = panel:GetEffectiveScale()
    local k = UIParent:GetEffectiveScale() / s
    st.grab = { l = l, t = t, cx = cx, cy = cy, s = s, w = panel:GetWidth() or WIDTH,
                sw = UIParent:GetWidth() * k, sh = UIParent:GetHeight() * k }
    Record("drag start")
    drag:Show()
end
local function DragStop()
    local th = st.trackerDrag
    if th then
        st.trackerDrag = nil
        local fn = th:GetScript("OnDragStop")
        if fn then fn(th) end
        return
    end
    if not (panel and panel.moving) then return end
    local kind = Near()
    st.grab = nil
    panel.moving = nil
    drag:Hide()
    HideRules()
    Record("drag end")
    local lab = Own()
    -- (where it stands alone, in UIParent's units: its own size and the tracker's differ)
    local b = Box(panel)
    if b then lab.at = { b[1], b[2] } end
    lab.join = kind and "in" or false   -- (alone, let go on the tracker's top: it joins)
    Redraw()
end
local function Drags(f)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", DragStart)
    f:SetScript("OnDragStop", DragStop)
end

local function Place(t)
    if panel.moving then return end
    local lab = Own()
    panel:ClearAllPoints()
    if t then
        -- (the tracker's first section: inside its box, over its own glass and lines, its words where the tracker's
        -- header's are; the tracker's own lines start under the room it leaves)
        panel:SetFrameStrata(t:GetFrameStrata())                                   -- (our own frame: the dungeon panel)
        panel:SetFrameLevel(math.min(9960, t:GetFrameLevel() + 8))                 -- (our own frame: the dungeon panel)
        local pad = t.onePad or 6
        panel:SetPoint("TOPLEFT", t, "TOPLEFT", pad - 7, -(pad - 6))
    else
        -- Over the map when the map is up, as the note it stands for (Dangers.lua's PlaceCard has the story: under
        -- the map's border frame the pointer never reached it). Only this panel's own layer is set; the map's is read.
        local map = BattlefieldMapFrame
        local border = map and map.BorderFrame
        if map and map:IsShown() and type(border) == "table" and border.GetFrameStrata then
            panel:SetFrameStrata(border:GetFrameStrata())                          -- (our own frame: the dungeon panel)
            panel:SetFrameLevel(math.min(9960, border:GetFrameLevel() + 22))       -- (our own frame: the dungeon panel)
        else
            panel:SetFrameStrata("MEDIUM")                                         -- (our own frame: the dungeon panel)
        end
        local k = panel:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if lab.at then
            panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", lab.at[1] / k, lab.at[2] / k)
        else
            panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30 / k, -462 / k)       -- (left, under the party)
        end
    end
    panel.close:SetFrameLevel(panel:GetFrameLevel() + 5)                           -- (our own frame: the dungeon panel's x, kept over its lines)
    panel.body:SetFrameLevel(panel:GetFrameLevel() + 1)                            -- (our own frame: the dungeon panel's scrolled lines)
end

-- its width as the tracker's first section: the tracker's, less its pad (in the tracker's units, which are its own)
local function SectionWidth(t)
    local pad = t.onePad or 6
    return math.max(160, (t:GetWidth() or WIDTH) - (pad - 7) - pad)
end
-- its scale and width standing alone. Sized by hand on its own menu (lab.sized): that size, at its own width. Never
-- sized: as it was joined, the tracker's scale and the section's width, so parting it changes no letter and no width.
-- (Only lab.sized counts: dangersScale is also the old note's own size, Dangers.lua's menu, and read here it shrank
-- the parted panel. The user, 7 Dec, shot 32: "Parting places it over, also it changes its size.")
local function AloneSize(c)
    if Own().sized then return c.dangersScale or 1, WIDTH end
    local _, _, tt = nil, nil, nil
    if ns.OneLogJoinState then _, _, tt = ns.OneLogJoinState() end
    if tt and tt.GetEffectiveScale then
        return tt:GetEffectiveScale() / UIParent:GetEffectiveScale(), SectionWidth(tt)
    end
    return 1, WIDTH
end
-- where it lands when parted by its menu: clear of the tracker, beside it on the side facing the screen's middle,
-- top edges level, a small gap (the two glasses' soft edges just meeting), kept on the screen. In UIParent's units,
-- as lab.at is kept (DragStop)
local GAP = 20
local function BesideTracker(t)
    local tb, pb = Box(t), Box(panel)
    local c = Cfg()
    if not (tb and pb and c) then return pb and { pb[1], pb[2] } or nil end
    local s, w = AloneSize(c)
    local pw = w * s
    local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
    local left
    if tb[1] + tb[3] / 2 < sw / 2 then left = tb[1] + tb[3] + GAP else left = tb[1] - GAP - pw end
    left = math.max(0, math.min(sw - pw, left))
    local top = math.max(math.min(pb[4], sh), math.min(sh, tb[2]))
    return { left, top }
end

-- Menus ----------------------------------------------------------------------------------------------------

Redraw = function()
    last = nil
    if Tick then Tick() end
end
local function Both()   -- (a change the note and the list must hear of too)
    if P then P.Refresh() end
    if ns.DungeonListRefresh then pcall(ns.DungeonListRefresh) end
    Redraw()
end
-- (the head's right-click. The user, 3 Dec: "Consider the wording, and consider what is needed here and not". No
-- show less / all: a click on the head does it. Lock and size only standing alone: joined, the tracker's own rule.
-- One style: lower case, as the game's menus here. The book's author's lines last, each "dev: ", in a fainter ink)
local function PanelMenu()
    if not ns.QuillMenu then return end
    local c, lab, s = Cfg(), Own(), st.s
    if not c then return end
    local items = {}
    if s and s.inst then
        items[#items + 1] = { "this dungeon's map", function() P.OpenMap(s.inst) end }
    end
    items[#items + 1] = { "handwriting in plain type", function()
        c.dangersPlainHand = not c.dangersPlainHand or nil
        Redraw()
    end, on = c.dangersPlainHand and true or false }
    if st.join then
        items[#items + 1] = { "part from the tracker", function()   -- (the quest panel's own words for leaving the tracker, OneLog.lua; a drop on its top joins again)
            -- (beside the tracker, never where it lay inside it: kept there, it stood over the tracker's first rows)
            local at = st.t and BesideTracker(st.t) or nil
            if at then lab.at = at end
            lab.join = false
            Redraw()
        end }
    else
        if JoinTarget() then
            items[#items + 1] = { "join the tracker", function()
                lab.join = nil
                Redraw()
            end }
        end
        local sizes = {}
        for k, sz in ipairs(P.SIZES) do
            sizes[k] = { sz[1], function()
                lab.sized = true   -- (a size chosen here stays; never chosen, it stands at the tracker's own scale)
                P.SetScale(sz[2])
                Redraw()
            end, on = (c.dangersScale or 1) == sz[2] }
        end
        items[#items + 1] = { "size", function() end, sub = sizes }
        items[#items + 1] = { c.dangersLocked and "unlock" or "lock in place", function()
            c.dangersLocked = not c.dangersLocked or nil
        end }
    end
    items[#items + 1] = { "put away", function()   -- (back by a click on the count on the dungeon's map)
        c.dangersOpen = false
        Both()
    end }
    -- (the book's author only: Dangers.lua's menu gives "dev: add a danger" under ns.BOOK_AUTHOR, to THIS panel's
    -- dungeon, its words and faint ink at their one home there)
    if s and s.list then P.Menu(nil, items, s.inst) end
    ns.QuillMenu(items)
end
function ns.DungeonPanelMenu() PanelMenu() end

-- a danger's own menu: its place on the map; the book's author, its words (Dangers.lua's own lines)
local function DangerMenu(inst, e)
    if not ns.QuillMenu then return false end
    local items = {}
    if e.spots and e.spots[1] then
        items[#items + 1] = { "its place on the map", function() P.OpenMap(inst, e.spots[1][1]) end }
    end
    P.Menu(e, items, inst)   -- (the author's lines, for this panel's dungeon)
    if #items == 0 then return false end
    ns.QuillMenu(items)
    return true
end
local function BossMenu(inst, name)
    if not ns.QuillMenu then return end
    local s = P.BossSpot(inst, name)
    -- (first, as a danger's menu starts: the user, 3 Dec, "consider these too")
    local first = { "its place on the map", function() P.OpenMap(inst, s and s[1]) end }
    -- (the dungeon's map up on this dungeon: the boss's whole menu, the map's own, under that line)
    if ns.DungeonMapShown and ns.DungeonMapShown() and P.Shown() == inst and ns.DungeonBossMenu then
        ns.DungeonBossMenu(name, first)
        return
    end
    local items = { first }
    if ns.DungeonOwnNote then
        items[#items + 1] = { ns.DungeonOwnNote(inst, name) and "your note on it" or "a note on it", function() ns.DungeonOwnNote(inst, name, true) end }
    end
    if s and FoundNote(inst, name) and ns.OpenNotebook then
        items[#items + 1] = { "found notes on this boss", function() ns.OpenNotebook(inst, s[1]) end }
    end
    if ns.HasBossLoot and ns.OpenBossLoot and ns.HasBossLoot(inst, name) then   -- (as the skull's menu has it)
        items[#items + 1] = { "what they carry", function() ns.OpenBossLoot(inst, name) end }
    end
    ns.QuillMenu(items)
end
-- a right-click where nothing lights: the words opened under a danger shut
local function StepBack()
    if P.State() then P.Follow() Redraw() end
end
-- the floor a danger is on, for its link: the floor shown when it has a place there, else its first place's
local function FloorOf(e)
    local _, floor = P.Shown()
    for _, sp in ipairs(e.spots) do if sp[1] == floor then return floor end end
    return e.spots[1] and e.spots[1][1]
end
-- Showing where it is: the line pointed at, else the danger open, else the boss last clicked, lights its place on
-- the dungeon's map: a danger's marks (the note's own hover: P.Hover, and its "!" beside the book's ring it lies at,
-- Dangers.lua's DrawMarks), a boss's skull, or the skull of the boss a danger lies at (ns.DungeonBossLight). Never a
-- page turn.
local function LightBoss()
    -- (and the glow round a danger's book mark: its row or its link pointed at, never merely open; Dangers.lua's
    -- glow, on its own marks' frame. The user, 3 Dec: "this line has a hover and direction but doesnt light up the
    -- mark". Asked each tick: it draws only on a change)
    if P and P.Glow then P.Glow(st.hoverE, st.s and st.s.inst) end
    if not (ns.DungeonBossLight and P) then return end
    local s, name = st.s, nil
    local inst, floor = P.Shown()
    if s and inst == s.inst then
        local e = st.hoverE
        if not e and not st.hoverBoss and s.open and s.list then
            for _, x in ipairs(s.list) do if x.key == s.open then e = x end end
        end
        if e then
            for _, sp in ipairs(e.spots or {}) do
                if sp.boss and sp[1] == floor then name = sp.boss break end
            end
        else
            name = st.hoverBoss or st.litBoss
        end
    end
    ns.DungeonBossLight(name)
end

-- Rows -----------------------------------------------------------------------------------------------------

-- the quest panel's soft light under a line pointed at (WorldPanel.lua's SoftBand, as the tracker's with One log),
-- its words a shade up; never a hard band
local function Lit(r, on)
    if on and not r.band and ns.SoftBand then r.band = ns.SoftBand(r, 1, { 1, 0.93, 0.78 }, 0.08) end
    if r.band then
        if on then r.band:Lay(r:GetWidth() or 0) end
        r.band:SetShown(on)
    end
    local k = on and 0.3 or 0
    local c = r.base
    if c then r.text:SetTextColor(c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k) end
    c = r.capBase
    if c then r.cap:SetTextColor(c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k) end
end
local function RowEnter(self)
    local line, s = self.line, st.s
    if not (line and s) or panel.moving then return end
    if line.kind == "head" then
        Colour(self.text, HEAD_LIT)
        return
    end
    Lit(self, true)
    if line.kind == "danger" then
        st.hoverE = line.e
        P.Hover(line.e)
    elseif line.kind == "boss" then
        st.hoverBoss = line.name
    end
    LightBoss()
end
local function RowLeave(self)
    local line = self.line
    -- (onto its own link, "its place on the map": still the row's; the game may tell the row's leave after the link's
    -- enter, and that took the light away)
    if line and line.kind == "danger" and self.go:IsShown() and self:IsMouseOver() then return end
    if line and line.kind == "head" then Colour(self.text, HEADC) return end
    Lit(self, false)
    if line and line.kind == "danger" then
        st.hoverE = nil
        P.Hover(nil)
    elseif line and line.kind == "boss" then
        st.hoverBoss = nil
    end
    LightBoss()
end
local function RowClick(self, button)
    local line, s, c = self.line, st.s, Cfg()
    if not (line and s and c) then return end
    if line.kind == "head" then
        if button == "RightButton" then PanelMenu() return end
        c.dangersFolded = not c.dangersFolded or nil
        Redraw()
    elseif line.kind == "fold" then
        if button == "RightButton" then PanelMenu() return end
        Own()[line.id] = not Own()[line.id] or nil
        Redraw()
    elseif line.kind == "danger" then
        if button == "RightButton" then
            if not DangerMenu(s.inst, line.e) then StepBack() end
            return
        end
        P.Open(s.inst, line.e)   -- (its words under it, or shut; the order and the map's page stay)
        Redraw()
    elseif line.kind == "boss" then
        if button == "RightButton" then BossMenu(s.inst, line.name) return end
        if IsShiftKeyDown() and ns.DungeonOwnNote then ns.DungeonOwnNote(s.inst, line.name, true) return end
        -- (him on the dungeon's map: the map opened at his floor if it is shut or elsewhere, his skull lit)
        local spot = P.BossSpot(s.inst, line.name)
        st.litBoss = line.name
        P.OpenMap(s.inst, spot and spot[1])
        LightBoss()
    end
end

local function Row(i)
    local r = rows[i]
    if r then return r end
    r = CreateFrame("Button", nil, panel.body)
    r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    Drags(r)
    r.dia = r:CreateTexture(nil, "ARTWORK")            -- (a head's diamond, or its dash when folded)
    r.rule = r:CreateTexture(nil, "ARTWORK")           -- (a head's rule, fading out)
    r.rule:SetTexture(WHITE)
    r.rule:SetHeight(1)
    Grad(r.rule, "HORIZONTAL", RED, 0.55, 0)
    r.bang = r:CreateFontString(nil, "OVERLAY")        -- (his rating, on the road)
    r.bang:SetJustifyH("CENTER")
    r.text = r:CreateFontString(nil, "OVERLAY")
    r.text:SetJustifyH("LEFT")
    r.text:SetJustifyV("TOP")
    r.cap = r:CreateFontString(nil, "OVERLAY")         -- (a boss's first letter: the drop capital on the road)
    r.cap:SetJustifyH("LEFT")
    r.cap:SetShadowColor(0, 0, 0, 1)
    r.cap:SetShadowOffset(1, -1)
    -- (the last boss's rule: a hair of copper swelling to its middle and fading at both ends, a small diamond there)
    r.ul = r:CreateTexture(nil, "ARTWORK")
    r.ul:SetTexture(WHITE)
    r.ul:SetHeight(1)
    Grad(r.ul, "HORIZONTAL", COPPER, 0, 0.6)
    r.ur = r:CreateTexture(nil, "ARTWORK")
    r.ur:SetTexture(WHITE)
    r.ur:SetHeight(1)
    Grad(r.ur, "HORIZONTAL", COPPER, 0.6, 0)
    r.loz = r:CreateTexture(nil, "ARTWORK", nil, 1)
    r.loz:SetTexture(DIAMOND)
    r.loz:SetSize(4.5, 4.5)
    r.loz:SetVertexColor(COPPER[1], COPPER[2], COPPER[3], 0.9)
    r.right = r:CreateFontString(nil, "OVERLAY")
    r.right:SetJustifyH("RIGHT")
    r.strike = r:CreateTexture(nil, "OVERLAY")         -- (the pencil's stroke: OneLog.lua's art)
    r.nodeOut = r:CreateTexture(nil, "ARTWORK", nil, 1)   -- (a boss's ring on the road)
    r.nodeOut:SetTexture(RING)
    if r.nodeOut.SetSnapToPixelGrid then r.nodeOut:SetSnapToPixelGrid(false) r.nodeOut:SetTexelSnappingBias(0) end
    r.w = r:CreateFontString(nil, "OVERLAY")           -- (his own words, in his hand)
    r.w:SetJustifyH("LEFT")
    r.w:SetSpacing(2)
    r.tip = r:CreateFontString(nil, "OVERLAY")         -- (what to do)
    r.tip:SetJustifyH("LEFT")
    r.tip:SetSpacing(2)
    r.mark = r:CreateFontString(nil, "OVERLAY")        -- (your own note on a boss: a red asterisk)
    Font(r.mark, HAND, 15)
    Colour(r.mark, RED)
    r.mark:SetText("*")
    r.qbang = r:CreateTexture(nil, "OVERLAY")         -- (a quest at a boss: the game's "!" after his name)
    if r.qbang.SetSnapToPixelGrid then r.qbang:SetSnapToPixelGrid(false) r.qbang:SetTexelSnappingBias(0) end
    -- (at the foot of a danger's opened words, the dungeon's map up: one quiet link to its place, turning to its floor)
    -- (in the log's link ink, the family's rule (AsToldPanel.lua's LINK, LINK_LIT): in the body's own SOFT it read as
    -- more of the danger's words, the user's shot, 7 Dec)
    r.go = CreateFrame("Button", nil, r)
    r.go:RegisterForClicks("LeftButtonUp")
    r.go.ink, r.go.inkLit = { 0.84, 0.66, 0.38 }, { 0.94, 0.78, 0.50 }
    r.go.t = r.go:CreateFontString(nil, "OVERLAY")
    Font(r.go.t, PLAIN, 10)
    Colour(r.go.t, r.go.ink)
    r.go.t:SetPoint("TOPLEFT")
    r.go.t:SetText("its place on the map")
    r.go:SetSize((r.go.t:GetStringWidth() or 100) + 4, 14)
    r.go:SetScript("OnClick", function()
        local line, s = r.line, st.s
        if not (line and s and line.e) then return end
        P.OpenMap(s.inst, FloorOf(line.e))
        if P.Swell then P.Swell(line.e, s.inst) end   -- (one slow swell at its mark, on the page it turned to)
        Redraw()
    end)
    r.go:SetScript("OnEnter", function()
        Lit(r, true)
        Colour(r.go.t, r.go.inkLit)
        if r.line and r.line.e then
            st.hoverE = r.line.e
            P.Hover(r.line.e)
            LightBoss()
        end
    end)
    r.go:SetScript("OnLeave", function()
        Colour(r.go.t, r.go.ink)
        -- (back onto its own row, or the link hidden and shown again by a redraw under the pointer: still pointed at)
        if r:IsMouseOver() then return end
        Lit(r, false)
        st.hoverE = nil
        P.Hover(nil)
        LightBoss()
    end)
    r.go:Hide()
    r:SetScript("OnEnter", RowEnter)
    r:SetScript("OnLeave", RowLeave)
    r:SetScript("OnClick", RowClick)
    rows[i] = r
    return r
end

-- the pencil's stroke across a line's words (OneLog.lua's Stroke: one of four strokes, kept for the line)
-- (one stroke: n of a line's strokes, from x along w, its middle y under the font string's top)
local function Stroke(r, n, key, fs, x, y, w, size)
    if w < 6 then return end
    local tx = n == 1 and r.strike or (r.strikes and r.strikes[n])
    if not tx then
        r.strikes = r.strikes or {}
        tx = r:CreateTexture(nil, "OVERLAY")
        r.strikes[n] = tx
    end
    local k = (#tostring(key) + n - 1) % 4
    tx:SetTexture(STRIKE)
    tx:SetTexCoord(0, 1, k / 4, (k + 1) / 4)
    tx:SetVertexColor(PENCIL[1], PENCIL[2], PENCIL[3], 0.9)
    tx:ClearAllPoints()
    tx:SetPoint("LEFT", fs, "TOPLEFT", x - 4, -y)
    tx:SetSize(w + 9, math.max(10, size * 0.95))
    tx:Show()
end
-- the pencil's stroke across a line's words, one a line when they wrap (the picture strikes each line of a hand line)
local function Strike(r, key)
    local fs = r.text
    local _, size = fs:GetFont()
    size = size or 12
    local box = fs:GetWidth() or 9999
    local rest = fs:GetStringWidth() or 0
    local n = fs.GetNumLines and fs:GetNumLines() or 1
    n = math.max(1, math.min(n, 4))
    local step = n > 1 and (fs:GetStringHeight() or size) / n or 0
    for i = 1, n do
        local w = i < n and math.min(rest, box * 0.95) or math.min(rest, box)
        Stroke(r, i, key, fs, 0, size * 0.6 + (i - 1) * step, w, size)
        rest = math.max(0, rest - w)
    end
end
-- (a boss's face, for the quest log's way through to wear as this panel does (OneDungeons.lua, WorldPanel.lua's
-- Render): its numbers, colours and the pencil's stroke, read here, never copied. The user, 7 Dec, "for bosses, try 1")
ns.DungeonBossFace = { font = FELIPA, lastK = LAST_K, dropK = DROP_K, cap = FEL_CAP, foot = FEL_FOOT,
                       lit = COPPER_LIT, calm = COPPER_CALM, rule = COPPER, diamond = DIAMOND, Stroke = Stroke }

-- his line in the hand (or in plain type, the note's own setting), at the size of a quest's objective line
local function HandLine(fs)
    local c = Cfg()
    if c and c.dangersPlainHand then
        TFont(fs, "objective")
        Colour(fs, SOFT)
    else
        local _, size = nil, nil
        if ns.TrackerTextFor then _, size = ns.TrackerTextFor("objective") end
        Font(fs, HAND, (size or 11) + 3)   -- (the hand's letters are small for their size: + 3 reads as the line's)
        Colour(fs, RED)
    end
end

-- one line laid on its row; its height
local function Lay(r, line, s, width)
    local k = line.kind
    r.dia:Hide() r.rule:Hide() r.bang:Hide() r.right:Hide() r.strike:Hide() r.nodeOut:Hide()
    r.w:Hide() r.tip:Hide() r.go:Hide() r.mark:Hide() r.qbang:Hide()
    r.qkind = nil
    r.cap:Hide() r.ul:Hide() r.ur:Hide() r.loz:Hide()
    for _, tx in pairs(r.strikes or {}) do tx:Hide() end
    r.inline, r.base, r.capBase, r.mid, r.gap = nil, nil, nil, nil, nil
    r.clickable = k ~= "lucky" and k ~= "say"
    r:EnableMouse(r.clickable)
    r.text:ClearAllPoints()
    r.text:SetAlpha(1)
    if r.band then r.band:SetShown(false) end
    if k == "head" then
        local size = TFont(r.text, "header", -1)   -- (the tracker's place heads: its header's font, a size down)
        r.text:SetWordWrap(false)
        r.text:SetWidth(0)
        r.text:SetText(Spaced(line.text))
        Colour(r.text, HEADC)
        r.text:SetPoint("TOPLEFT", 19, -5)
        if line.folded then
            r.dia:SetTexture(WHITE)
            r.dia:SetSize(6, 1.5)
        else
            r.dia:SetTexture(DIAMOND)
            r.dia:SetSize(6, 6)
        end
        r.dia:SetVertexColor(RED[1], RED[2], RED[3], 0.95)
        r.dia:ClearAllPoints()
        r.dia:SetPoint("RIGHT", r.text, "LEFT", -5, 0)
        r.dia:Show()
        r.rule:ClearAllPoints()
        r.rule:SetPoint("LEFT", r.text, "RIGHT", 8, 0)
        -- (the count at the right, clear of the x that shows at the corner when it stands alone; the name stops short
        -- of the count at any head size, never under it. The user, of the tracker's own head: "Overlap.")
        local edge = s.joined and -10 or -24
        local rightW = 0
        if line.right and line.right ~= "" then
            TFont(r.right, "objective", -1)
            Colour(r.right, HEADC, 0.9)
            r.right:SetText(line.right)
            r.right:ClearAllPoints()
            r.right:SetPoint("RIGHT", r, "TOPRIGHT", edge, -5 - size * 0.55)
            r.right:Show()
            rightW = (r.right:GetStringWidth() or 0) + 10
            r.rule:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
        else
            r.rule:SetPoint("RIGHT", r, "RIGHT", edge, 0)
        end
        -- (a long name takes the rule's room first, then its letters close up, then the game cuts it: "EXCAVATION
        -- SITE: W..." was cut while the rule still ran. The user, shots/99.webp)
        local room = width - 19 + edge - rightW
        local w = r.text:GetStringWidth() or 0
        r.rule:SetShown(w + 40 < room)
        if w > room then
            r.text:SetText(line.text:upper())
            if (r.text:GetStringWidth() or 0) > room then r.text:SetWidth(math.max(30, room)) end
        end
        return size + 12
    elseif k == "fold" then
        -- (a quiet line for the road behind you, or the rest of it ahead: a click opens it)
        local size = TFont(r.text, "objective")
        r.text:SetWordWrap(false)
        r.text:SetWidth(0)
        r.text:SetText(line.text)
        r.base = line.id == "behind" and FAINT or SOFT
        Colour(r.text, r.base)
        r.text:SetPoint("TOPLEFT", NAMEX, -3)
        -- (no pencil through it: its words say behind you already. The user, 6 Dec, shot 176: "strike over \"behind you\"")
        r.dia:SetTexture(WHITE)
        r.dia:SetSize(5, 1.2)
        r.dia:SetVertexColor(ROADC[1], ROADC[2], ROADC[3], 0.8)
        r.dia:ClearAllPoints()
        r.dia:SetPoint("CENTER", r, "TOPLEFT", ROADX, -3 - size * 0.55)
        r.dia:Show()
        return size + 8
    elseif k == "danger" then
        local e = line.e
        local size = TFont(r.text, "quest")
        -- (two inks: the stretch you are in the note's red, a later danger and its marks the dried brown-red)
        local ink, inkA = RED, 1
        if line.later then ink, inkA = DRIED, DRIED_A end
        Font(r.bang, HAND, size + 4)
        Colour(r.bang, ink)
        r.bang:SetText(string.rep("!", e.level or 1))   -- (his own rating, never a count; on the road itself)
        r.bang:ClearAllPoints()
        r.bang:SetPoint("CENTER", r, "TOPLEFT", ROADX + 0.5, -3 - size * 0.55)
        r.bang:SetAlpha(line.past and 0.4 or inkA)
        r.bang:Show()
        r.mid, r.gap = 3 + size * 0.55, (size + 4) * 0.55 + 2   -- (the road breaks this far above and below the marks)
        r.text:SetWordWrap(true)
        r.text:SetWidth(width - NAMEX - 14)
        local dev = ns.BOOK_AUTHOR and (e.edited and "  *" or "") or ""
        local now = line.live and "Now: " or ""
        -- (its face: his line in the hand, the typed title not shown. The user: "dangers basically just repeating the
        -- handwritten title.. Maybe the handwritten should be the thing showing". None written: the title, typed, in
        -- bone, never in the hand and never red)
        if e.w and e.w ~= "" then
            HandLine(r.text)
            r.text:SetText(now .. e.w .. dev)
            if not (Cfg() or {}).dangersPlainHand then r.base = ink else r.base = SOFT end
            r.text:SetAlpha(line.past and 0.5 or inkA)
        else
            r.text:SetText(now .. e.title .. dev)
            r.base = BONE_T
            r.text:SetAlpha(line.past and 0.5 or line.later and 0.6 or 1)
        end
        Colour(r.text, r.base)
        r.text:SetPoint("TOPLEFT", NAMEX, -3)
        local h = math.max(size + 6, (r.text:GetStringHeight() or 12) + 6)
        if line.past then Strike(r, e.key) end
        -- (its words under it: the one opened by a click, and "now" by itself: what to do, then its place)
        r.inline = (s.open ~= nil and e.key == s.open) or line.live or false
        if r.inline then
            TFont(r.tip, "objective")
            Colour(r.tip, BONE_T)
            r.tip:SetWidth(width - NAMEX - 14)
            r.tip:SetText((e.tip and e.tip ~= "") and e.tip or (ns.BOOK_AUTHOR and "(nothing written yet: right-click)" or ""))
            r.tip:ClearAllPoints()
            r.tip:SetPoint("TOPLEFT", r, "TOPLEFT", NAMEX, -h - 2)
            r.tip:Show()
            h = h + (r.tip:GetStringHeight() or 12) + 6
            if e.spots[1] and P.Shown() == s.inst then   -- (this dungeon's map up: its place, at the foot)
                r.go:ClearAllPoints()
                r.go:SetPoint("TOPLEFT", r, "TOPLEFT", NAMEX, -h + 2)
                r.go:Show()
                h = h + 15
            end
        end
        return h
    elseif k == "boss" and not line.rare then
        -- (a boss: his name in Felipa, copper; his first letter a drop capital centred on the road, its foot on the
        -- name's baseline, the rest set tight beside it. Never a ring or a skull: the user picked "D, the first letter")
        local q = TFont(r.text, "quest")
        local n = q * NAME_K * (line.last and LAST_K or 1)
        local d = n * DROP_K
        Font(r.text, FELIPA, n)
        Font(r.cap, FELIPA, d)
        local first = line.name:match("^[%z\1-\127\194-\244][\128-\191]*") or ""
        r.cap:SetText(first)
        r.text:SetWordWrap(false)
        local cw = r.cap:GetStringWidth() or d * 0.7
        local x0 = ROADX - cw / 2
        local xr = x0 + cw * 0.96                          -- (as the picture sets it: "Rhahk'Zor" one word)
        local base = 1 + FEL_CAP * d                       -- (the baseline, down from the row's top)
        r.cap:ClearAllPoints()
        r.cap:SetPoint("BOTTOMLEFT", r, "TOPLEFT", x0, -(base + FEL_FOOT * d))
        r.text:SetWidth(math.max(40, width - xr - 50))
        r.text:SetText(line.name:sub(#first + 1))
        r.text:SetPoint("BOTTOMLEFT", r, "TOPLEFT", xr, -(base + FEL_FOOT * n))
        -- (the next boss the brightest copper, later ones a small step calmer, the last always full; his capital the
        -- deeper copper, the next one's lit)
        r.base = line.next and COPPER_LIT or line.last and COPPER or COPPER_CALM
        r.capBase = line.next and COPPER_LIT or COPPER_DEEP
        Colour(r.text, r.base)
        Colour(r.cap, r.capBase)
        r.text:SetAlpha(line.dead and 0.5 or 1)
        r.cap:SetAlpha(line.dead and 0.5 or 1)
        r.cap:Show()
        r.mid, r.gap = base - FEL_CAP * d / 2, FEL_CAP * d / 2 + 1.5   -- (the road breaks around his capital)
        local sw = math.min(r.text:GetStringWidth() or 0, r.text:GetWidth() or 9999)
        local h = base + 0.22 * n + 2
        -- (a quest at him: the gold "!" one you hold, the grey one you could take and have not; after his name with a
        -- small gap, its middle on his letters' (his capitals', as "next" stands), never the drop capital's)
        local after = xr + sw
        if line.quest then
            local forever = BangSheet()
            local bh = FEL_CAP * n * BANG_K
            local bw = forever and bh / 2 or bh
            local quiet = line.quest == "open"
            local cut = forever and BANG_CUT[line.quest] or nil
            r.qbang:SetTexture(forever and BANG_FILE or BANG_ELSE)
            if cut then r.qbang:SetTexCoord(cut[1], cut[2], cut[3], cut[4]) else r.qbang:SetTexCoord(0, 1, 0, 1) end
            if r.qbang.SetDesaturated then r.qbang:SetDesaturated(quiet and not forever) end
            r.qbang:SetSize(bw, bh)
            r.qbang:ClearAllPoints()
            r.qbang:SetPoint("CENTER", r, "TOPLEFT", after + n * 0.22 + bw / 2, -(base - FEL_CAP * n / 2))
            r.qbang:SetAlpha((quiet and (forever and 0.75 or 0.55) or 1) * (line.dead and 0.5 or 1))
            r.qbang:Show()
            r.qkind = line.quest
            after = after + n * 0.22 + bw
        end
        if line.last then
            -- (the destination: a thin rule under him, a small diamond at its middle)
            local y = base + 4
            local x1 = xr + sw + 6
            local mid = (NAMEX + x1) / 2
            local a = line.dead and 0.5 or 1
            r.ul:ClearAllPoints()
            r.ul:SetPoint("TOPLEFT", r, "TOPLEFT", NAMEX, -y)
            r.ul:SetWidth(math.max(1, mid - NAMEX))
            r.ur:ClearAllPoints()
            r.ur:SetPoint("TOPLEFT", r, "TOPLEFT", mid, -y)
            r.ur:SetWidth(math.max(1, x1 - mid))
            r.loz:ClearAllPoints()
            r.loz:SetPoint("CENTER", r, "TOPLEFT", mid, -y - 0.5)
            r.ul:SetAlpha(a) r.ur:SetAlpha(a) r.loz:SetAlpha(a)
            r.ul:Show() r.ur:Show() r.loz:Show()
            h = y + 6
        end
        if line.dead then
            local _, size = r.text:GetFont()
            Stroke(r, 1, line.name, r.text, x0 - xr + 2, (size or n) * 0.6, sw + (xr - x0) - 2, size or n)
        end
        if ns.DungeonOwnNote and ns.DungeonOwnNote(s.inst, line.name) then
            r.mark:ClearAllPoints()
            r.mark:SetPoint("BOTTOMLEFT", r, "TOPLEFT", after + 2, -(base + 1))
            r.mark:Show()
        end
        if line.word then
            TFont(r.right, "objective", -1)
            Colour(r.right, SOFT)
            r.right:SetText(line.word)
            r.right:ClearAllPoints()
            r.right:SetPoint("RIGHT", r, "TOPRIGHT", -14, -(base - FEL_CAP * n / 2))
            r.right:Show()
        end
        return h
    elseif k == "boss" then
        -- (a rare, as he was: blue, the log's ring, "if we're lucky" over him)
        local size = TFont(r.text, "quest")
        r.nodeOut:SetTexture(line.dead and DOT or RING)   -- (dead: the ring filled in)
        r.nodeOut:SetVertexColor(BLUE[1], BLUE[2], BLUE[3], 0.85)
        r.nodeOut:ClearAllPoints()
        r.nodeOut:SetPoint("CENTER", r, "TOPLEFT", ROADX, -3 - size * 0.55)
        r.nodeOut:SetSize(9, 9)
        r.nodeOut:Show()
        r.text:SetWordWrap(false)
        r.text:SetWidth(width - NAMEX - 50)
        r.text:SetText(line.name)
        r.base = BLUE
        Colour(r.text, r.base)
        r.text:SetAlpha(line.dead and 0.5 or 1)
        r.text:SetPoint("TOPLEFT", NAMEX, -3)
        if line.dead then Strike(r, line.name) end
        local sw = math.min(r.text:GetStringWidth() or 0, r.text:GetWidth() or 9999)
        if ns.DungeonOwnNote and ns.DungeonOwnNote(s.inst, line.name) then
            r.mark:ClearAllPoints()
            r.mark:SetPoint("TOPLEFT", r, "TOPLEFT", NAMEX + sw + 2, -1)
            r.mark:Show()
        end
        if line.word then
            TFont(r.right, "objective", -1)
            Colour(r.right, SOFT)
            r.right:SetText(line.word)
            r.right:ClearAllPoints()
            r.right:SetPoint("RIGHT", r, "TOPRIGHT", -14, -3 - size * 0.55)
            r.right:Show()
        end
        return size + 8
    elseif k == "lucky" then
        local _, size = nil, nil
        if ns.TrackerTextFor then _, size = ns.TrackerTextFor("objective") end
        Font(r.text, HAND, (size or 11) + 2)   -- (the one line still in a hand: the wanderer's aside over the rares)
        r.text:SetWordWrap(false)
        r.text:SetWidth(0)
        r.text:SetText("if we're lucky")
        Colour(r.text, LUCKY, 0.85)
        r.text:SetPoint("TOPLEFT", NAMEX, -3)
        return (size or 11) + 8
    end
    local size = TFont(r.text, "objective")
    r.text:SetWordWrap(false)
    r.text:SetWidth(0)
    r.text:SetText(line.text or "")
    Colour(r.text, SOFT)
    r.text:SetPoint("TOPLEFT", NAMEX, -3)
    return size + 8
end

-- The lines ---------------------------------------------------------------------------------------------------

local function Lines(s)
    local out = {}
    local inst, lab = s.inst, Own()
    local lastBoss = s.bosses[#s.bosses]
    local function Danger(e, i)
        local live = P.Live(inst, e)
        local past = not live and P.Past(inst, e)
        -- (past the stretch you are in: the dried ink. Live or passed: as they were)
        local later = not (live or past) and not (i and i >= s.from and i < (s.redTo or s.from))
        out[#out + 1] = { kind = "danger", key = "d:" .. tostring(e.key), e = e, live = live, past = past, later = later }
    end
    local function Boss(name, rare)
        out[#out + 1] = { kind = "boss", key = "b:" .. name, name = name, rare = rare, road = not rare,
                          last = not rare and name == lastBoss or nil, quest = not rare and s.quest and s.quest[name] or nil,
                          dead = s.dead[name] or false, next = name == s.nextBoss }
        -- (no "next" at his right: the struck names before him tell it. The user, 6 Dec: "\"next\" is redundant. Strike
        -- tells it")
    end
    local function Item(i) local it = s.seq[i] if it[1] == "boss" then Boss(it[2]) else Danger(it[2], i) end end
    out[1] = { kind = "head", key = "h:way", id = "way", text = s.name ~= "" and s.name or "The way through", right = s.count, folded = s.less }
    local seq, nextAt, from = s.seq, s.nextAt, s.from
    if s.less then
        -- (at rest: the road from where you stand to the next boss; no danger in that stretch: the first after him)
        if not nextAt then
            out[#out + 1] = { kind = "say", key = "s:done", text = "Every boss is down." }
            return out
        end
        local any = false
        for i = from, nextAt do
            Item(i)
            if seq[i][1] == "danger" then any = true end
        end
        if not any then
            for i = nextAt + 1, #seq do
                if seq[i][1] == "danger" then Danger(seq[i][2], i) break end
            end
        end
        return out
    end
    -- (open: the bosses behind you folded into one quiet line, a click opens it)
    local behind = 0
    for i = 1, from - 1 do if seq[i][1] == "boss" then behind = behind + 1 end end
    if behind > 0 then
        out[#out + 1] = { kind = "fold", key = "f:behind", id = "behind", open = lab.behind and true or false,
                          text = behind .. " behind you" }
        if lab.behind then for i = 1, from - 1 do Item(i) end end
    end
    -- (then the road ahead: the next five bosses with their dangers; the rest one quiet line, unless only a few are left)
    local count, stop = 0, #seq
    for i = from, #seq do
        if seq[i][1] == "boss" then
            count = count + 1
            if count == AHEAD then stop = i break end
        end
    end
    local rest = 0
    for i = stop + 1, #seq do if seq[i][1] == "boss" then rest = rest + 1 end end
    if rest <= SPARE then stop = #seq end
    for i = from, stop do Item(i) end
    if stop < #seq then
        out[#out + 1] = { kind = "fold", key = "f:further", id = "further", open = lab.further and true or false,
                          text = rest .. " further in" }
        if lab.further then for i = stop + 1, #seq do Item(i) end end
    end
    if #s.rares > 0 then
        out[#out + 1] = { kind = "lucky", key = "l" }
        for _, n in ipairs(s.rares) do Boss(n, true) end
    end
    return out
end

-- Drawing --------------------------------------------------------------------------------------------------

local function Animate(_, e)
    local busy = false
    for _, r in ipairs(rows) do
        if r.fadeT then
            r.fadeT = r.fadeT + e
            local k = math.min(1, r.fadeT / SOFT_IN)
            r:SetAlpha(r.out and 0 or k)   -- (a line scrolled out of the window stays unseen)
            if k >= 1 then r.fadeT = nil else busy = true end
        end
        if r.moreT then
            r.moreT = r.moreT + e
            local k = math.min(1, r.moreT / SOFT_IN)
            r.w:SetAlpha(k)
            r.tip:SetAlpha(k)
            r.go:SetAlpha(k)
            if k >= 1 then r.moreT = nil else busy = true end
        end
    end
    if anim.hT then
        anim.hT = anim.hT + e
        local k = math.min(1, anim.hT / SOFT_IN)
        local done = k >= 1
        k = k * k * (3 - 2 * k)
        panel:SetHeight(anim.hFrom + (anim.hTo - anim.hFrom) * k)
        if done then anim.hT = nil else busy = true end
        RoomStep(e)
    end
    if not busy then panel:SetScript("OnUpdate", nil) end
end

-- the lines under the head, moved by the wheel a whole line at a time when the road is taller than the section may
-- be: a line that does not fit whole is not drawn (the user, 2 Dec, shots/106.png: "hard edge on text there"), and
-- where more lies above or below, the tracker's own small arrow says so at that edge ("No indicator you can scroll")
local segs = {}
local function Scrolled()
    local s = st.s
    if not s then return end
    local top = st.headH or 0
    local view = st.viewH or 0
    local max = math.max(0, (st.bodyH or 0) - view)
    st.scroll = math.max(0, math.min(st.scroll or 0, max))
    local above, below = false, false
    local marks = {}   -- (the road's rings and danger marks shown, top to bottom: { y on the body, its gap })
    for _, r in ipairs(rows) do
        if r:IsShown() and r.y and r.line and r.line.kind ~= "head" then
            local rt = -(r.y) - top                -- (its top, down from the body's top, before the scroll)
            local rb = rt + (r:GetHeight() or 0)
            -- (a line taller than the whole window, an opened danger's words, shows from its top: the arrow says more)
            local whole = rt >= st.scroll - 0.5 and (rb <= st.scroll + view + 0.5 or math.abs(rt - st.scroll) < 0.5)
            if rt < st.scroll - 0.5 then above = true end
            if rb > st.scroll + view + 0.5 then below = true end
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", panel.body, "TOPLEFT", 0, -(rt - st.scroll))
            r.out = not whole
            r:SetAlpha(whole and (r.fadeT and r:GetAlpha() or 1) or 0)
            r:EnableMouse(whole and r.clickable or false)
            if whole and r.mid then marks[#marks + 1] = { rt - st.scroll + r.mid, r.gap, r.line.kind } end
        end
    end
    -- (the road: a thin line between the first boss shown and the last, broken a little above and below each ring and
    -- each danger's marks, which stand on it whole, in front. The user: ""!!!" sits behind them")
    local first, last
    for i, m in ipairs(marks) do
        if m[3] == "boss" then first = first or i last = i end
    end
    local n = 0
    if first and last and last > first then
        for i = first, last - 1 do
            local a, b = marks[i], marks[i + 1]
            local y1, y2 = a[1] + a[2], b[1] - b[2]
            if y2 - y1 > 1 then
                n = n + 1
                local seg = segs[n]
                if not seg then
                    seg = panel.body:CreateTexture(nil, "BORDER")
                    seg:SetTexture(WHITE)
                    seg:SetVertexColor(ROADC[1], ROADC[2], ROADC[3], 0.75)
                    segs[n] = seg
                end
                seg:ClearAllPoints()
                seg:SetPoint("TOPLEFT", panel.body, "TOPLEFT", ROADX - 0.5, -y1)
                seg:SetSize(1, y2 - y1)
                seg:Show()
            end
        end
    end
    for i = n + 1, #segs do segs[i]:Hide() end
    panel.up:SetShown(above)
    panel.down:SetShown(below)
end
-- the wheel: one whole line up or down
local function Wheel(delta)
    local s = st.s
    if not (s and st.capped) then return end
    local top = st.headH or 0
    local tops = {}
    for _, r in ipairs(rows) do
        if r:IsShown() and r.y and r.line and r.line.kind ~= "head" then tops[#tops + 1] = -(r.y) - top end
    end
    table.sort(tops)
    local now, to = st.scroll or 0, nil
    if delta < 0 then
        for _, t in ipairs(tops) do if t > now + 0.5 then to = t break end end
    else
        for i = #tops, 1, -1 do if tops[i] < now - 0.5 then to = tops[i] break end end
        to = to or 0
    end
    if to then
        st.scroll = to
        Scrolled()
    end
end

-- the divider at the section's foot, as the tracker's own between it and the quest panel (OneLog.lua's Sizer:
-- a rule that shows under the pointer, a drag sets the height, a right-click lets it go). Dragged, the open road takes
-- at most that height, kept for every character (lab.openMax); never dragged: what it needs. The user, 2 Dec: "no way
-- to adjust the panels height"
local function BuildSizer()
    local b = CreateFrame("Button", nil, panel)
    b:SetHeight(9)
    b:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 0, -5)
    b:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, -5)
    b:SetFrameLevel(panel:GetFrameLevel() + 6)   -- (our own frame: the dungeon panel's divider, over its lines)
    b:RegisterForClicks("RightButtonUp")
    if ns.OneLogRule then
        b.rule = ns.OneLogRule()
        b.rule:SetParent(b)
        b.rule:SetFrameStrata(panel:GetFrameStrata())   -- (our own frame: the divider's rule, in the panel's strata)
        b.rule:ClearAllPoints()
        b.rule:SetPoint("LEFT", b, "LEFT", 8, 0)
        b.rule:SetPoint("RIGHT", b, "RIGHT", -8, 0)
        b.rule:SetHeight(1)
        b.rule:Lay(false)
        b.rule:Show()
    else
        b.rule = b:CreateTexture(nil, "OVERLAY")
        b.rule:SetTexture(WHITE)
        b.rule:SetVertexColor(ROADC[1], ROADC[2], ROADC[3], 1)
        b.rule:SetPoint("LEFT", b, "LEFT", 8, 0)
        b.rule:SetPoint("RIGHT", b, "RIGHT", -8, 0)
        b.rule:SetHeight(1)
    end
    b.rule:SetAlpha(0)
    b:SetScript("OnEnter", function(self) self.rule:SetAlpha(0.9) end)
    b:SetScript("OnLeave", function(self) if not self.sizing then self.rule:SetAlpha(0) end end)
    b:SetScript("OnMouseDown", function(self, button) if button == "LeftButton" then self.sizing = true end end)
    b:SetScript("OnMouseUp", function(self)
        self.sizing = nil
        if not self:IsMouseOver() then self.rule:SetAlpha(0) end
    end)
    b:SetScript("OnClick", function()   -- (a right-click: back to what the road needs)
        Own().openMax = nil
        Redraw()
    end)
    b:SetScript("OnUpdate", function(self)
        if not self.sizing then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            self.sizing = nil
            return
        end
        local topY, fs = panel:GetTop(), panel:GetEffectiveScale()
        local _, y = GetCursorPosition()
        if not (topY and y and fs and fs > 0) then return end
        local h = math.floor(topY - y / fs + 0.5)
        local least = (st.headH or 20) + 40
        h = math.max(least, h)
        if st.need and h >= st.need - 2 then h = nil end   -- (dragged down past its last line: what it needs again)
        if Own().openMax ~= h then
            Own().openMax = h
            -- (the section follows the hand in the same frame, as the tracker's own divider does (OneLog.lua's
            -- Sizer): no ease, no row laid again; only its height, the window over the rows and the tracker's room.
            -- It ran the whole redraw a step, every row laid anew, and a 0.3 s ease started again from wherever the
            -- last one was: the user, 3 Dec, "slow, sluggish")
            local s = st.s
            local full = st.need or 0
            local cap = math.min(s and s.cap or full, h or full)
            local ph = math.min(full, math.max((st.headH or 0) + 40, cap))
            anim.hT = nil
            panel:SetHeight(ph)
            st.viewH = ph - 6 - (st.headH or 0)
            st.capped = full > ph
            panel:EnableMouseWheel(st.capped)
            if not st.capped then st.scroll = 0 end
            Scrolled()
            Light(panel:GetWidth() or WIDTH, ph)
            local want = RoomWant()
            if math.abs(want - (st.room or 0)) > 0.01 then
                st.room, st.roomT, st.roomTo = want, nil, nil
                if ns.TrackerRoomMoved then pcall(ns.TrackerRoomMoved) end
            end
        end
    end)
    b:Hide()
    panel.sizer = b
end

local function Build()
    panel = CreateFrame("Frame", nil, UIParent)
    panel:SetFrameStrata("MEDIUM")   -- (our own frame: the dungeon panel)
    panel:SetSize(WIDTH, 60)
    panel:EnableMouse(true)          -- (a click between lines is not one on the world)
    panel:SetMovable(true)
    -- (the map's "BOSSES n of m" count only brings this panel out: while it is up the count goes (Dungeon.lua's
    -- UpdateList asks ns.DungeonPanelShown). The user, 6 Dec: "Only purpose would be to open the danges/bosses panel
    -- now. Maybe no use showing if the panel is open?")
    -- (and the "!" beside it, Dangers.lua's tab, goes and comes back with it, by the same test. The user, 7 Dec: "Same
    -- with the bosses slip. Atm only the bosses slip hides")
    local function Count()
        if ns.DungeonListRefresh then pcall(ns.DungeonListRefresh) end
        if ns.DangersParts and ns.DangersParts.Refresh then pcall(ns.DangersParts.Refresh) end
    end
    panel:SetScript("OnShow", Count)
    panel:SetScript("OnHide", Count)
    panel:SetClampedToScreen(true)
    panel:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then StepBack() end
    end)
    panel:SetScript("OnMouseWheel", function(_, delta) Wheel(delta) end)
    BuildGlass(panel)
    -- the lines under the head: clipped, so the road scrolls under the head when it is taller than the section may be
    panel.body = CreateFrame("Frame", nil, panel)
    panel.body:SetPoint("TOPLEFT")
    panel.body:SetPoint("BOTTOMRIGHT")
    if panel.body.SetClipsChildren then panel.body:SetClipsChildren(true) end
    -- more above, more below: the tracker's own small arrow, at the top and the foot of the road
    panel.up = panel:CreateTexture(nil, "OVERLAY")
    panel.up:SetTexture(ARROW)
    panel.up:SetTexCoord(0, 1, 1, 0)
    panel.up:SetSize(10, 10)
    panel.up:SetVertexColor(0.73, 0.55, 0.32, 0.9)
    panel.up:Hide()
    panel.down = panel:CreateTexture(nil, "OVERLAY")
    panel.down:SetTexture(ARROW)
    panel.down:SetSize(10, 10)
    panel.down:SetVertexColor(0.73, 0.55, 0.32, 0.9)
    panel.down:SetPoint("BOTTOM", panel, "BOTTOM", 0, -1)
    panel.down:Hide()
    BuildSizer()
    -- put away: an x at its corner, there only while the pointer is on it and it stands alone
    local close = CreateFrame("Button", nil, panel)
    close:SetSize(16, 16)
    close:SetPoint("TOPRIGHT", -4, -4)
    close:SetFrameLevel(panel:GetFrameLevel() + 5)   -- (our own frame: the dungeon panel's x, over its lines)
    close.x = close:CreateFontString(nil, "OVERLAY")
    Font(close.x, PLAIN, 11)
    Colour(close.x, FAINT)
    close.x:SetPoint("CENTER")
    close.x:SetText("x")
    close:SetScript("OnClick", function()
        Cfg().dangersOpen = false
        Both()
    end)
    close:SetScript("OnEnter", function(self) Colour(self.x, TEXT) end)
    close:SetScript("OnLeave", function(self) Colour(self.x, FAINT) end)
    close:Hide()
    panel.close = close
    panel:Hide()
end

local function Draw(s)
    local first = not panel:IsShown()   -- (just brought out: as it is, nothing fades)
    local lines = Lines(s)
    local width = s.width
    panel:SetScale(s.scale)
    panel:SetWidth(width)
    local y, moving = -2, false
    local openTop, openBottom
    for i, line in ipairs(lines) do
        local r = Row(i)
        local fresh = not first and not (r:IsShown() and r.key == line.key)
        local wasInline = not fresh and r.inline
        r.key, r.line = line.key, line
        local h = Lay(r, line, s, width)
        if first then
            r.fadeT, r.moreT = nil, nil
            r:SetAlpha(1)
            r.w:SetAlpha(1)
            r.tip:SetAlpha(1)
            r.go:SetAlpha(1)
        elseif fresh then
            r.fadeT, r.moreT = 0, nil
            r:SetAlpha(0)
            r.w:SetAlpha(1)
            r.tip:SetAlpha(1)
            r.go:SetAlpha(1)
        elseif r.inline and not wasInline then
            r.moreT = 0
            r.w:SetAlpha(0)
            r.tip:SetAlpha(0)
            r.go:SetAlpha(0)
        end
        if r.fadeT or r.moreT then moving = true end
        r:SetSize(width, h)
        r:SetParent(line.kind == "head" and panel or panel.body)
        -- (a danger's marks in front of the road's rings above and below it: its line one up. Our own frames)
        r:SetFrameLevel(panel.body:GetFrameLevel() + (line.kind == "danger" and 2 or 1))   -- (our own frame: a line of the dungeon panel)
        r:ClearAllPoints()
        if line.kind == "head" then
            r:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, y)
            st.headH = -(y - h)
        end
        if line.kind == "danger" and s.open and line.e.key == s.open then openTop, openBottom = -y, -y + h end
        r.y = y
        r:Show()
        y = y - h
    end
    for i = #lines + 1, #rows do
        local r = rows[i]
        r.key, r.line, r.fadeT, r.moreT, r.inline, r.y = nil, nil, nil, nil, nil, nil
        r:Hide()
    end
    -- (as tall as the road needs, never past s.cap: past it the wheel scrolls the road under the head, a whole line at a
    -- time. Open, a height dragged at its divider is the most it takes)
    local full = -y + 6
    st.need = full
    local cap = s.cap or full
    if not s.less and Own().openMax then cap = math.min(cap, Own().openMax) end
    local h = math.min(full, math.max(st.headH + 40, cap))
    st.bodyH = full - 6 - st.headH
    st.viewH = h - 6 - st.headH
    panel.body:ClearAllPoints()
    panel.body:SetPoint("TOPLEFT", panel, "TOPLEFT", 0, -st.headH)
    panel.body:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", 0, 4)
    panel.up:ClearAllPoints()
    -- (its ink in the gap between the head's words and the body's top: hung from 3 over the body it reached 4.5 px
    -- into it and touched the first line's tall letters, "seek" of a hand line, the user's shot 7 Dec. Its middle 5 over
    -- the body's top: the ink 2.5 to 7.5 over it, the head's words ~11 over)
    panel.up:SetPoint("CENTER", panel, "TOPLEFT", width / 2, -st.headH + 5)
    panel:EnableMouseWheel(full > h)
    st.capped = full > h
    -- (a danger just opened that does not fit: the road scrolls so its title is the window's top line)
    if s.open ~= st.wasOpen then
        st.wasOpen = s.open
        if openTop and st.capped then
            local t, b = openTop - st.headH, openBottom - st.headH
            if t < (st.scroll or 0) or b > (st.scroll or 0) + st.viewH then st.scroll = t end
        end
    end
    if not st.capped then st.scroll = 0 end
    Scrolled()
    panel.sizer:SetShown(not s.less)   -- (at rest no divider: nothing to size)
    local from = not first and panel:GetHeight() or nil
    if not from or math.abs(from - h) < 0.5 then
        anim.hT = nil
        panel:SetHeight(h)
    elseif not (anim.hT and anim.hTo == h) then
        anim.hFrom, anim.hTo, anim.hT = from, h, 0
    end
    Light(width, h)
    if moving or anim.hT then panel:SetScript("OnUpdate", Animate) end
end

local function Away()
    if panel and panel:IsShown() then panel:Hide() end
    st.s, st.join, st.hoverE, st.hoverBoss, last = nil, nil, nil, nil, nil
    if ns.DungeonBossLight then ns.DungeonBossLight(nil) end
    if P and P.Glow then P.Glow(nil) end
    if (st.room or 0) > 0 then RoomStep(0) end
end

-- its size, as the tracker's first section or standing alone: scale, width, its cap, the overlap of the tracker's head
local function Size(c, t)
    local scale, width = AloneSize(c)
    local cap
    if t then
        -- (the tracker's first section: its units, its width less its pad, at most half of its room)
        scale = t:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local pad = t.onePad or 6
        width = SectionWidth(t)
        -- (open, it takes what the road needs; the quests under it give way down to the zone's head and one quest.
        -- The user, shots/105 to 108: two and a half lines shown, "not even fitting all of one danger")
        local most = ns.TrackerSpace and ns.TrackerSpace() or nil
        if most then
            local _, hs = nil, nil
            local _, qs = nil, nil
            if ns.TrackerTextFor then _, hs = ns.TrackerTextFor("header") _, qs = ns.TrackerTextFor("quest") end
            local keep = (hs or 13) + 5 + 2 * ((qs or 12) + 6) + 2 * pad + 6
            cap = math.max(60, most - keep)
        end
        return scale, width, cap, 4   -- (the tracker's header starts a little under the section's foot: the room is its height less this)
    end
    cap = UIParent:GetHeight() * 0.8 / scale
    return scale, width, cap, 0
end

-- What a driver's look reads that costs nothing (plain values: no table, no string made), as the last full build saw
-- them, and when (at). All the same and that build under SEEN_FOR old: the driver's look skips the costly rest (the
-- list, the bosses, the kills, the quest marks, the road, the signature) and keeps st.s. A change nobody clicked for
-- (a boss falls, a quest is taken) shows at most SEEN_FOR later; anything clicked calls Tick() itself, in full at once.
-- (The code critic, release review 8 Dec: the whole state was built anew ten times a second through every fight.)
local seen = {}
local SEEN_FOR = 0.5
local function Seen(c, inst, t, tb, scale, width, cap, picked, details, sInst, sFloor, own, mapUp)
    local k = seen
    return k.at ~= nil and GetTime() - k.at < SEEN_FOR
        and k.inst == inst and k.t == t and k.scale == scale and k.width == width and k.cap == cap
        and k.b1 == (tb and tb[1]) and k.b2 == (tb and tb[2]) and k.b3 == (tb and tb[3]) and k.b4 == (tb and tb[4])
        and k.open == c.dangersOpen and k.dangers == c.dangers and k.folded == c.dangersFolded
        and k.plain == c.dangersPlainHand and k.bossList == c.bossList
        and k.picked == picked and k.details == details and k.sInst == sInst and k.sFloor == sFloor
        and k.behind == own.behind and k.further == own.further and k.join == own.join and k.mapUp == mapUp
end
local function Saw(c, inst, t, tb, scale, width, cap, picked, details, sInst, sFloor, own, mapUp)
    local k = seen
    k.at = GetTime()
    k.inst, k.t, k.scale, k.width, k.cap = inst, t, scale, width, cap
    k.b1, k.b2, k.b3, k.b4 = tb and tb[1], tb and tb[2], tb and tb[3], tb and tb[4]
    k.open, k.dangers, k.folded, k.plain, k.bossList = c.dangersOpen, c.dangers, c.dangersFolded, c.dangersPlainHand, c.bossList
    k.picked, k.details, k.sInst, k.sFloor = picked, details, sInst, sFloor
    k.behind, k.further, k.join, k.mapUp = own.behind, own.further, own.join, mapUp
end

-- driven: the driver's look (it may skip the costly rest, Seen); any other caller builds it in full at once
Tick = function(driven)
    local c = Cfg()
    P = ns.DangersParts
    if not (c and P and IsOn()) then Away() return end
    if panel and panel.moving then return end
    local inst = c.dangersOpen ~= false and About() or nil
    if not inst then Away() return end
    local t, tb = Joined()
    local scale, width, cap, overlap = Size(c, t)
    local picked, details = P.State()
    local sInst, sFloor = P.Shown()
    local own = Own()
    local mapUp = BattlefieldMapFrame and BattlefieldMapFrame:IsShown() and true or false
    if driven == true and last and st.s and panel
       and Seen(c, inst, t, tb, scale, width, cap, picked, details, sInst, sFloor, own, mapUp) then
        -- (nothing cheap has changed: only what must stay smooth, on the kept state)
        local on = panel:IsShown() and panel:IsMouseOver() and true or false
        panel.close:SetShown(on and not t)
        OwnGlass()
        LightBoss()
        RoomStep(0)
        return
    end
    local list = c.dangers ~= false and P.List(inst) or nil
    local bosses, rares = Bosses(inst)
    if not list and #bosses == 0 then Away() return end
    if not panel then Build() end
    -- (the pointer on it shows its x, and nothing else: nothing folds or unfolds under a passing pointer)
    local on = panel:IsShown() and panel:IsMouseOver() and true or false
    panel.close:SetShown(on and not t)
    st.overlap = overlap
    local s = { inst = inst, list = list, bosses = bosses, rares = rares, less = c.dangersFolded and true or false,
                scale = scale, width = width, cap = cap, joined = t ~= nil, dead = {} }
    s.open = details and picked or nil   -- (the danger whose words are open under it)
    local killed = 0
    for _, n in ipairs(bosses) do
        local dead = ns.DungeonKilled and ns.DungeonKilled(inst, n) or false
        s.dead[n] = dead
        if dead then killed = killed + 1 end
    end
    for _, n in ipairs(rares) do s.dead[n] = ns.DungeonKilled and ns.DungeonKilled(inst, n) or false end
    s.quest = QuestMarks(inst, bosses)
    s.seq = Walk(list, bosses)
    s.nextAt, s.from, s.nextDanger, s.redTo = Where(s.seq, s.dead)
    s.nextBoss = s.nextAt and s.seq[s.nextAt][2] or nil
    s.count = killed .. " of " .. #bosses
    local info = ns.DungeonEntranceInfo and ns.DungeonEntranceInfo(inst)
    s.name = info and info[1] or ""
    local sig = { tostring(inst), s.name, tostring(s.less), tostring(s.open), tostring(scale), tostring(c.dangersPlainHand),
                  tostring(t ~= nil), string.format("%.0f:%.0f", width, cap or 0), tostring(own.behind), tostring(own.further),
                  tostring(sInst), tostring(sFloor), tostring(s.nextDanger and s.nextDanger.key),
                  tostring(mapUp),
                  tostring(tb and string.format("%.0f:%.0f", tb[1], tb[2])) }
    for _, n in ipairs(bosses) do sig[#sig + 1] = (s.dead[n] and "x" or "o") .. (s.quest[n] == "held" and "!" or s.quest[n] == "open" and "i" or "") end
    for _, n in ipairs(rares) do sig[#sig + 1] = s.dead[n] and "X" or "O" end
    for _, e in ipairs(list or {}) do sig[#sig + 1] = P.Live(inst, e) and "n" or P.Past(inst, e) and "p" or "-" end
    sig = table.concat(sig, ":")
    st.s = s
    if sig ~= last then
        last = sig
        st.join = t and "in" or nil
        if t then st.t = t end
        Draw(s)
        Place(t)
        panel:Show()
    end
    Saw(c, inst, t, tb, scale, width, cap, picked, details, sInst, sFloor, own, mapUp)
    OwnGlass()
    LightBoss()
    RoomStep(0)
end

-- (its own frame, not the map's: it stays up with the map shut)
local driver, since = CreateFrame("Frame"), 0
driver:SetScript("OnUpdate", function(_, e)
    since = since + e
    if since < ((panel and panel:IsShown()) and 0.1 or 0.25) then return end
    since = 0
    if not ns.db then return end   -- (before the settings are read: nothing)
    local ok, err = pcall(Tick, true)   -- (the driver's look: Tick's Seen may skip the costly rest)
    if not ok and ns.Log then ns.Log("Dungeon panel:", tostring(err)) end
end)

-- The switch, and what the map's count and "!" ask ------------------------------------------------------------

-- the bench's switch: on (true, "on"; "A" and "B" are taken as on) or off (the note and the list as shipped). The
-- hidden ns.db.dungeonPanel.on: no settings row; One log off (the classic quest log) keeps it off whatever this says
function ns.DungeonPanelSet(on)
    on = on == true or on == "on" or on == "A" or on == "B"
    Own().on = on
    local c = Cfg()
    if c and on then c.dangersOpen = true end   -- (switched on: out, so there is something to see)
    P = ns.DangersParts
    Both()
    return on and "The dungeon panel is on: the way through, on the tracker or on its own."
        or "The dungeon panel is off: What kills here and the Bosses list as shipped."
end
-- up on the screen now (the map's count stands aside while it is)
function ns.DungeonPanelShown() return (panel and panel:IsShown()) and true or false end
-- brought out (the map's count; the "!" is Dangers.lua's own tab and its own toggle)
function ns.DungeonPanelOut()
    local c = Cfg()
    if not c then return end
    c.dangersOpen = true
    Both()
end
-- for /bfi check: where it is (Dangers.lua's line carries it)
function ns.DungeonPanelInfo()
    if not IsOn() then return "the dungeon panel: off" end
    local lab = Own()
    local at = "not shown"
    if panel and panel:IsShown() then at = string.format("at %.0f, %.0f, %.0f wide, %.0f high", panel:GetLeft() or -1, panel:GetTop() or -1, panel:GetWidth() or -1, panel:GetHeight() or -1) end
    return string.format("the dungeon panel: %s; in the tracker: %s (kept: %s, room %.0f), its own place: %s; about %s; drags: %s",
        at, tostring(st.join), tostring(lab.join), st.room or 0,
        lab.at and string.format("%.0f, %.0f", lab.at[1], lab.at[2]) or "never set", tostring(st.s and st.s.inst),
        st.rec and table.concat(st.rec, " | ") or "none yet")
end

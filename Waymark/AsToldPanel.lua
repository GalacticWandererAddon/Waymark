local _, ns = ...

-- As told, the panel (the Lab; first mock-up mockups\as-told-panel.html, the user 2026-11-11: "Feels right!").
-- A small dark panel with a gold rule that tells the story of the quest that leads (ns.ToldLead in AsTold.lua),
-- in the giver's own words, without the quest log open. The user's rules: it must belong in a modern UI, be
-- calm, never jump about, carry no detail clutter. Always on its dark glass: "text only, no backdrop" was an
-- option until 2026-11-15 (the user: "unusable. Remove it. Always backdrop"); a saved "off" is ignored.
--
-- How it reads (the user's own design, 2026-11-13, after the first look in game; mock-up
-- mockups\as-told-reading.html, "Mockup is good", and their rules the same hour):
--     always   the quest's name, its count ("3 of 12"), and the story: the sentences that carry it, three lines
--              at most (AsToldLabels.lua: every quest read once, a letter a sentence; a quest not yet read
--              shows how the giver began)
--     details  the whole telling but for the chaff, in the giver's order, flavour and all, the ask and the way
--              in the way's colour; what the game asks in its one line; who gave it; the chain's earlier steps
--              with what the giver said at the end (words the game's own log throws away). They show while the
--              pointer is on the panel; a left click keeps them there until the next click; a quest held from
--              the menu shows them too; and for 25 s after a quest is taken. Standing at the quest's place does
--              NOT unfold them (it only makes that quest lead, when none is held).
--     list     the wheel on the panel unfolds your other quests under it (those that speak of where you stand
--              first; beside a name the place its giver named). The pointer marks a name, a left click selects
--              it, a right click holds it until handed in. The list folds when the pointer leaves.
--   A bare "Done." is never shown ("its useless... just a checkmark"); a finished quest says who to go back to.
--   When it changes by itself: a quest taken, handed in or dropped, a new place entered. Never while walking.
--   Never under the pointer either (the user, 2026-11-15, reading it while walking out of a town: "the quest in
--   focus while hovering tries to fade out of focus, or even switches"): a place entered while the pointer is
--   on the panel counts when the pointer leaves. The count is the quest's place among your quests, the newest
--   first, wherever you stand (it was its place in the list, which puts the quests of where you stand first:
--   "11 of 12 in town but 1 of 12 1 step later").
--   What the pointer brings fades in softly (0.3 s) with the rest standing still; so does a small change with
--   the same quest leading (the "more quests here" line at a town's edge); another quest leading fades out and
--   in. The glass is full under every letter and fades out beyond them. In a fight the panel stays
--   as it is ("I dont really want as told to fold when in combat. Need a choice"): stepping aside is in its menu.
--
--   Controls (the one scheme, Controls.lua): click = keep the details open, or let them fold; wheel = your
--   other quests; right-click = its menu; Ctrl-drag = move it; Shift-click = the quest's link into the chat.
--   With One log (28 Nov): right-click on the quest's name or the panel's head = its menu, elsewhere a step
--   back (the list folds, kept details fold); on something said for a while (a slip, the closing words, a page read
--   back, a retelling) a click on a row that goes somewhere goes there, elsewhere holds it, and a right-click ends it.
--   /told next and /told prev lead with the next quest (for a macro, a key or a gamepad button); /told list.
--   Nothing here is protected: in a fight the drag and the menu are simply ignored.
--
--   The words are the quest's own, picked, never rewritten: how it began = the quest text's first sentences;
--   the way = the sentences that say where (AsToldRead.lua). A quest that reads badly this way wants a line
--   written for it; none are yet.

--   The giver's warning (2026-11-24, the user: "easy. build it, pack it, ship it", and "Maybe astold panel
--   better" than a line of its own low on the screen): where a giver warns you of what lies ahead ("Vagash lurks
--   just above the ranch here, but be warned, he is deadly."), that sentence stands under the story for a while
--   as you come to the quest's ground, once a session. In plain ink: no red. Only a sentence that was read and
--   kept as a warning (Data\AsToldWarnings.lua); AsTold.lua says when you have come to the ground.

local W, PAD = 300, 14
local OPEN_FOR = 25          -- seconds a newly taken quest keeps its details open
local NEXT_FOR = 8           -- and one brought up by /told next
local WARN_FOR = 20          -- and the giver's warning, as you come to the quest's ground
local EDGE = 18              -- the glass fades out over this much at the right, beyond the words (36 until 2026-11-15: "longer than it has to be")
local FADE, GROW = 0.3, 0.45
local SOFT_IN = 0.3          -- what the pointer brings fades in over this ("soft but not too slow": the user)
local TEXT = { 0.91, 0.89, 0.85 }
local SOFT = { 0.66, 0.64, 0.58 }
local FAINT = { 0.46, 0.44, 0.40 }
local WAY = { 0.85, 0.81, 0.71 }
local GOLD = { 0.73, 0.55, 0.32 }
-- (what the game asks, under the telling: a warm parchment gold, and its small heading in the rule's gold. A
-- player, 2026-11-17: "can you change the text a bit for the Asked section so that it stands out a little more?
-- Maybe change the font color?" It was the way's pale colour under a grey heading, a shade off the telling.)
local ASK = { 0.96, 0.84, 0.58 }
local DONE_GREEN = { 0.56, 0.78, 0.50 }
-- (a link, as the log's page actions are coloured, and lit under the pointer as they are: WorldPanel.lua ActButtons)
-- (lit a little only: The user, 28 Nov: "hoverglow look inconsistent with the log. (hard edges left and right on the hover), too harsh in general. Text lights up too much and hoverglow too strong.")
local LINK, LINK_LIT = { 0.84, 0.66, 0.38 }, { 0.94, 0.78, 0.50 }   -- (a finished quest's turn-in in the list: a calm green, One log's "row")
local FONT = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"

local function Cfg() return ns.ToldCfg() end

local panel, body, back, rule, mark, watch
local light, lightR     -- (the log's light in the glass: One log's "light", OneLog.lua)
local litId             -- (the link under the pointer: lit, as the log's links are)
local lines = {}
local openUntil = 0     -- the details stay open until then
local pairOff          -- (the pointer gone on to the tracker the panel is together with: OneLog.lua)
local hover, pinned, listOpen
local hidden            -- "hide for now": until the next quest is taken
local fighting
local shownSig
local spans = {}        -- rows that can be clicked, as laid: { top, bottom, id }
local leadFoot          -- where the panel's own quest ends, as laid (its list or its "also" line below it)
local markId            -- the name under the pointer in the list
local beforeOpen        -- the quest whose "before this" is unfolded: the names alone till then
local warnId, warnUntil = nil, 0   -- the quest whose giver's warning stands under its story, and until when
local say               -- something said for a while in place of the quest that leads: { fn, till } (ns.ToldPanelSay)
local function Aside()
    if not (fighting and Cfg().fight == "aside") then return false end
    -- (One log, 1 Dec: a quest you picked by hand keeps its panel in a fight, and so does a panel together
    -- with the tracker, which never stood aside: half of one glass going looked broken. The user: "tracker shouldnt.
    -- Panel neither if picked manually or attached maybe")
    if ns.OneLog and ns.OneLog() then
        if ns.OneLogTogether and ns.OneLogTogether() then return false end
        local id = ns.ToldLeadId and ns.ToldLeadId()
        if id and ns.ToldLeadHow and ns.ToldLeadHow(id) ~= "follows" then return false end
    end
    return true
end

-- Words -------------------------------------------------------------------------------------------------------

local function Clean(s)
    return (tostring(s or ""):gsub("%s+", " "):gsub("^ ", ""):gsub(" $", ""))
end

-- the sentences of a text, in order (the one splitter: AsToldLabels.lua, the labels count by it)
local Sentences = ns.ToldSentences

-- the story of a quest at rest: the sentences read as its story; for a quest nobody has read, how it began
local function StoryOf(id, q)
    local labelled, read = ns.ToldLabelled(id, q.text)
    if read then
        local s = ns.ToldPart(labelled, "S")
        -- (a stage direction whose closing ">" sits in a sentence not shown: the lone "<" goes)
        if s:find("<", 1, true) and not s:find(">", 1, true) then s = s:gsub("<", "") end
        if s ~= "" then return s end
    end
    return nil
end

-- The giver's directions, made easy to find (the user, 27 Nov: "highlighting or in some way making the sentence the
-- giver uses, in the paneltext more readable"). A sentence the reader found a place or a way in (AsToldRead.lua's
-- tellings: what the map marks), or labelled the way, is the directions: written at the telling's full strength
-- (it was a shade dimmer than the story), its winds and the places it names in the directions' gold.
local DIRS = "|cfff0c674"
local OURS = { 0.94, 0.78, 0.45 }      -- (the way told by us, where the giver said none: the directions' gold, whole)
local WIND_WORDS = { "north", "south", "east", "west" }
local function WayOf(id)
    local names, said = {}, {}
    for _, it in ipairs(ns.ToldNow and ns.ToldNow() or {}) do
        if it.id == id then
            for _, t in ipairs(it.tellings or {}) do
                local p = t.place
                if p and p.name and #p.name > 2 then names[#names + 1] = p.name end
                if t.said then said[Clean(t.said)] = true end
            end
            break
        end
    end
    return names, said
end
-- (the Lab's, while it is tried: Lab/ToldStroke.lua's switch "waylit". No build has the Lab: there it stays off)
local function Lighting() return ns.ToldMapOn and ns.ToldMapOn("waylit") or false end
-- The giver's directions on a row of their own: only the part that says where, from its last "to <do>" before the
-- place ("...press you into service to deliver a message to the Grove of the Ancients in Darkshore, due south of
-- Auberdine" -> "Deliver a message to the Grove ... of Auberdine."). The user, 29 Nov: "Pretty lengthy extention just
-- for the delivery line ... woulda been enough". No such "to" before the place: the sentence as it is.
local NOT_DO = { the = true, a = true, an = true, this = true, that = true, these = true, those = true, your = true,
    my = true, his = true, her = true, its = true, their = true, our = true, me = true, him = true, them = true,
    us = true, you = true, it = true, where = true, here = true, there = true }
local function Short(sentence, names)
    local low, first = sentence:lower(), nil
    for _, n in ipairs(names) do
        local a = low:find(n:lower(), 1, true)
        if a and (not first or a < first) then first = a end
    end
    for _, w in ipairs(WIND_WORDS) do
        local a = low:find("%f[%a]" .. w .. "%f[%A]")
        if a and (not first or a < first) then first = a end
    end
    if not first then return sentence end
    local from
    for a, word in sentence:sub(1, first - 1):gmatch("%f[%a]()to (%l+)") do
        if not NOT_DO[word] then from = a + 3 end
    end
    if not from or from >= first then return sentence end
    local s = sentence:sub(from)
    return s:sub(1, 1):upper() .. s:sub(2)
end
local function Lit(sentence, names)
    local low, spans = sentence:lower(), {}
    for _, w in ipairs(WIND_WORDS) do
        local at = 1
        while true do
            local a, b = low:find("%f[%a]" .. w .. "[%a%-]*", at)
            if not a then break end
            local word = low:sub(a, b)
            -- (north, northern, northeast, north-east, northwards: a wind; "Northshire", "Westfall": a name)
            local rest = word:sub(#w + 1):gsub("^%-", "")
            if rest == "" or rest == "ern" or rest == "ward" or rest == "wards" or rest == "east" or rest == "west"
                or rest == "eastern" or rest == "western" then
                -- ("to the northwest of here": the words around a wind are the directions too)
                local a2 = low:sub(1, a - 1):find("to the $") or low:sub(1, a - 1):find("the $") or a
                local b2 = select(2, low:find("^ of here", b + 1)) or b
                spans[#spans + 1] = { a2, b2 }
            end
            at = b + 1
        end
    end
    for _, n in ipairs(names) do
        local a, b = low:find(n:lower(), 1, true)
        if a then spans[#spans + 1] = { a, b } end
    end
    if #spans == 0 then return sentence end
    table.sort(spans, function(x, y) return x[1] < y[1] end)
    local out, at = {}, 1
    for _, sp in ipairs(spans) do
        if sp[1] >= at then
            out[#out + 1] = sentence:sub(at, sp[1] - 1)
            out[#out + 1] = DIRS .. sentence:sub(sp[1], sp[2]) .. "|r"
            at = sp[2] + 1
        end
    end
    out[#out + 1] = sentence:sub(at)
    return table.concat(out)
end

-- the whole telling but for the chaff, in the giver's order; the ask and the way in the way's colour, and a new
-- line where the giver turns from telling to asking for good: before the last run of ask and way sentences. (A
-- way sentence in the middle of the telling gets no break: Cave Mushrooms names its cave in the second sentence,
-- and the line broke there, after one sentence, 2026-11-14.)
-- lit: a sentence to light (the giver's warning while its time runs: in the full telling it has no row of its own)
local function Telling(id, q, lit)
    local kept = {}
    for _, e in ipairs((ns.ToldLabelled(id, q.text))) do
        if e[2] ~= "X" then kept[#kept + 1] = e end
    end
    local turn = #kept + 1
    while turn > 1 and (kept[turn - 1][2] == "A" or kept[turn - 1][2] == "W") do turn = turn - 1 end
    local out = {}
    local names, said = WayOf(id)
    for i, e in ipairs(kept) do
        local lead = (i == 1 and "") or (i == turn and "\n") or " "
        local ask = e[2] == "A"
        local s = e[1]
        if lit and s == lit then s = "|cfff5d694" .. s .. "|r"            -- (the ask's warm colour)
        elseif Lighting() and (e[2] == "W" or said[Clean(s)]) then s = Lit(s, names)   -- (the directions)
        elseif ask or e[2] == "W" then s = "|cffd9cfb5" .. s .. "|r" end
        out[#out + 1] = lead .. s
    end
    return table.concat(out)
end

-- how it began: the first sentences of the giver's words, up to about max letters
local function Began(q, max)
    local out, n = "", 0
    for _, s in ipairs(Sentences(q.text)) do
        if n > 0 and #out + #s > max then break end
        out = (n > 0 and (out .. " ") or "") .. s
        n = n + 1
        if n >= 2 then break end
    end
    return out
end

local function First(text)
    return Sentences(text)[1] or ""
end

-- What to say -------------------------------------------------------------------------------------------------
-- A list of rows: { text, size, colour, indent, gap, id, side, sideColour, maxLines, font, more }
-- (id: a row that can be clicked, a quest's id; side: a few words at the row's right, in sideColour; font: another
-- hand than the panel's own, for the Lab's remarks in your character's hand; more: a word for the Lab, "strike"
-- for a row its pencil strikes through: OneLog.lua's ns.ToldLaid)

-- (lvl: { level, its colour }, a column of its own before the words, two digits wide: the list of your other quests)
local function Row(rows, text, size, colour, indent, gap, id, side, sideColour, maxLines, font, more, lvl)
    -- (a game text Forever keeps secret (a quest's objectives in a dungeon, in and after a fight): no row. Compared, it
    -- threw, and the panel was never shown: a quest picked from the tracker came up only when its 8 s of details ran
    -- out. The play record and the error list, 6 Dec; the user: "Bloodied shows up picked, but it took A LONG time")
    if issecretvalue and (issecretvalue(text) or issecretvalue(side)) then return end
    if text and text ~= "" then rows[#rows + 1] = { text, size, colour, indent or 0, gap or 0, id, side, sideColour, maxLines, font, more, lvl } end
end

local function From(q)
    local who, where = q.who, q.where
    if who and where then return who .. "  \194\183  " .. where end
    return who or where
end

-- every quest in the list's order: those that speak of where you stand, then the rest, the newest first
local function Order()
    local out, seen = {}, {}
    for _, it in ipairs(ns.ToldHere()) do out[#out + 1] = it seen[it.id] = true end
    local nHere = #out
    for _, it in ipairs(ns.ToldNow()) do
        if not seen[it.id] then out[#out + 1] = it end
    end
    return out, nHere
end
local function IndexOf(order, id)
    for i, it in ipairs(order) do
        if it.id == id then return i end
    end
end

-- the place a quest's giver named, in a few words (not the one you stand in)
local function Named(it, here)
    -- (only what the map would mark: a town to go back to, or a place only spoken of, is not where it sends you.
    -- The user, 2026-11-15, The Absent Minded Prospector: "It says ironforge... giver and objective is in
    -- darkshore": "At the academy in Ironforge everyone knew".)
    local what = ns.AsToldMarks(it.tellings, it.q.text, it.q.obj, it.id)
    for i, t in ipairs(it.tellings) do
        local name = t.place and t.place.name
        local says
        if not what[i] then
            -- (nothing on the map for it)
        elseif t.kind == "place" then says = name
        elseif t.kind == "dir" and t.dir then says = name and (t.dir .. " of " .. name) or ("to the " .. t.dir)
        elseif t.kind == "part" and t.dir and name then says = "the " .. t.dir .. " of " .. name end
        if says and says ~= here then return says end
    end
end

-- (the user, 2026-11-13: "Pointer on the panel shows details, clicking holds the details there... details
-- showing too when held. Being at the quest spot does not unfold details")
local function Detailed(it)
    -- (one log: a pick rests as any quest, its details under the pointer; a hold once kept them open, and a pick is a
    -- hold now)
    return (hover or pinned or (Cfg().hold == it.id and not (ns.OneLog and ns.OneLog())) or GetTime() < openUntil) and true or false
end

-- A finished quest in One log's voice: { line, back, font, colour }, or nil (DoneLine.lua)
local function Finished(id, q)
    if not ns.ToldDone then return nil end
    local ok, fin = pcall(ns.ToldDone, id, q)
    return ok and type(fin) == "table" and fin or nil
end

-- What a quest asks as lines, { text, done } each, where One log says it so (OneLog.lua)
local function Asks(id, where)
    if not ns.ToldObjectives then return nil end
    local ok, list = pcall(ns.ToldObjectives, id, where)
    return ok and type(list) == "table" and list or nil
end

-- (OneLog.lua, "row": the panel says a quest as the log does. Its name in its level's colour, in the
-- game's difficulty colours; the level itself left out. The user, 28 Nov, from mockups/one-look/one-look-2.jpg:
-- "A and B we try. drop the questlevel number in the panel.")
local function LogRow() return ns.OneLog and ns.OneLog("row") end
-- (One log on, OneLog.lua: the panel's small polish needs no switch of its own. The user, 28 Nov: "dont make every
-- small change into a switch please. This isnt wild experimenting, we're just improving UI bit by bit here")
local function One() return ns.OneLog and ns.OneLog() end
-- Closed, and it stays closed (One log; kept with As told's settings, panelShut). The user, 30 Nov: "you need
-- to be able to actually close the panel, and the panel not appearing until you tell it to. Because now it will auto
-- reappear ... But it shouldn't be digging in the settings." Picked from mockups/closed-panel/closed-panel-1.jpg: "I
-- agree with A when its paired with tracker. When its not tho, maybe C? Or just desc in log to bringback?" Since 7 Dec
-- it folds the same way together with the tracker or apart from it: its title line alone, where the panel stands, a
-- dash at the line's end; a click on the line opens it, a right-click is its menu, and a drag moves it folded. The
-- user, 7 Dec: "I meant folding the panel alone. We can already fold the tracker ... With a folded panel, only title
-- shows. But there should be a way to unfold panel with a click, right", and of the panel apart (it was gone there):
-- "Fold there too". "read on the panel" (the log's page, the tracker's menu) still opens it on that quest. Nothing
-- else opens it: not a quest taken, not a pick, not something said for a while.
local function Shut() return (One() and Cfg().panelShut) and true or false end
local function LevelColour(id)
    local QL = ns.QuestLogPretend or C_QuestLog
    local lvl
    if QL and QL.GetLogIndexForQuestID and QL.GetInfo then
        local ok, i = pcall(QL.GetLogIndexForQuestID, id)
        local info = ok and i and QL.GetInfo(i)
        lvl = info and info.level
    end
    if (not lvl or lvl <= 0) and ns.QuestLevelOf then
        local ok, l = pcall(ns.QuestLevelOf, id)
        if ok then lvl = l end
    end
    if lvl and lvl > 0 and GetQuestDifficultyColor then
        local ok, c = pcall(GetQuestDifficultyColor, lvl)
        if ok and c and c.r then
            -- (One log: the game's red calmer, as in the log's lists; OneLog.lua)
            if ns.OneLogLevelColour then return { ns.OneLogLevelColour(c.r, c.g, c.b) }, lvl end
            return { c.r, c.g, c.b }, lvl
        end
    end
    return GOLD
end
-- (what is asked, as the log has it: a step in under the story)
local function AskIndent() return LogRow() and 12 or 0 end

-- A small head (ASKED, DONE, BEFORE THIS ...). With One log on (OneLog.lua), in the log's page's own dress:
-- a brass diamond, spaced capitals, a rule fading out after them (WorldPanel.lua's Head). The user, 28 Nov, of
-- mockups/one-look/one-look-2.jpg, D: "D is good".
local function Head(rows, text, colour, gap, id, side, sideColour)
    if One() then
        -- (plain small capitals since 1 Dec: spaced capitals say a place, and none of the panel's heads is one. The
        -- user, to "spaced capitals only for a place, plain small capitals for a label like ASKED FOR": "Agree to
        -- these.")
        Row(rows, text, 10, GOLD, 0, gap, id, side, sideColour, nil, nil, "head")
    else
        Row(rows, text, 10, colour, 0, gap, id, side, sideColour)
    end
end

-- always: the name, the count, how it began
local function Main(rows, it, detailed)
    local q, id = it.q, it.id
    -- (its place among your quests, the newest first: not the list's order, which changes with where you stand)
    local order = ns.ToldNow()
    local nth = #order > 1 and IndexOf(order, id)
    -- (One log, ns.ToldMore("leadmark"): the name in the rule's gold, and after it how the quest came to lead:
    -- nothing while it follows where you stand, a hollow ring when picked from the list, a gold dot when held. The
    -- user, 2026-11-27, from mockups/as-told-names/lead.jpg: "A, the mark. At the end of the name, not in front.
    -- Name is currently in grey, maybe it should be same gold as the ruler above the panel.")
    local row = LogRow()
    local name, nameColour = (q.title or ""):upper(), SOFT
    -- (a quest's own telling has its title in the gold of the log's page and of every title told back; a quest named
    -- in a list has its level's colour, as the log's list and the tracker. (the pass of 28 Nov, "do they do as i expect", the user: "A fail on the pass would be title having gold in one showing, and not in another. Another fail would be wording the same thing differently."))
    if row then name, nameColour = q.title or "", { 1, 0.82, 0 } end
    if ns.ToldMore and ns.ToldMore("leadmark") then
        if not row then nameColour = GOLD end
        local how = ns.ToldLeadHow and ns.ToldLeadHow(id) or "follows"
        local c = math.floor(GOLD[1] * 255) .. ":" .. math.floor(GOLD[2] * 255) .. ":" .. math.floor(GOLD[3] * 255)
        -- (its own small art, tools/lead_mark_art.py: the map's 64 px ring lost its line at 9 px, "Picked doesnt
        -- show circle"; a plain dot held was "a little uninspiering". Three shapes, the bench picks.)
        if how ~= "follows" then
            local shape = ns.OneLogCfg and ns.OneLogCfg().leadShape or "Star"   -- (the bench's, ns.db.onelog: nil the star)
            if shape ~= "Seal" and shape ~= "Lozenge" then shape = "Star" end
            name = name .. "  |T" .. (ns.ONELOG_MEDIA or (ns.MEDIA .. "OneLog\\")) .. "LeadMark" .. shape .. (how == "held" and "Held" or "Picked")
                   .. ":11:11:0:0:32:32:0:32:0:32:" .. c .. "|t"
        end
    end
    -- (One log: no "1 of 5" beside the name: read as a step of a chain, and no place to count your quests. The user, 29
    -- Nov: "Just drop it. bad place to show how many quests one has")
    Row(rows, name, row and 13 or 10, nameColour, 0, 0, "title", (nth and not One()) and (nth .. " of " .. #order) or nil, GOLD)
    if rows.nameOnly then return end   -- (folded: its title line alone, Shut above)
    -- (A story that was picked by reading is never cut: its length was set when it was picked, 200 letters,
    -- which is four or five lines here. The user, of a story cut at three lines: "its not mathching picked
    -- length either". Only the unread fallback is held, to five lines.)
    local text, cap
    if detailed then
        -- (the giver's warning while its time runs: lit where it stands in the telling. A quest held on the panel
        -- always shows the telling, so without this its warning was never marked at all: the code critic, 2026-11-24)
        local lit = (warnId == id and GetTime() < warnUntil and ns.ToldWarning) and (ns.ToldWarning(id, q.text)) or nil
        text = Telling(id, q, lit)
    else
        text = StoryOf(id, q)
        if not text then text, cap = Began(q, 210), 5 end
    end
    -- (the directions: the giver's own sentence that says where, lit; at rest, where the story leaves it out or
    -- would cut it at its fold, on a row of its own under it, never cut. Where the giver says no way at all, the
    -- way as a giver would tell it, worked out over the land (Lab/ToldTell.lua). The user, 27 Nov: "ours when the
    -- giver doesnt say, and the givers lit when they do, but sometimes their directions are buried under the
    -- panels fold when not picked")
    local dirs, ours
    if Lighting() then
        local names, said = WayOf(id)
        local warn = ns.ToldWarning and ns.ToldWarning(id, q.text) or nil     -- (said in its own row)
        local found = false
        for _, e in ipairs((ns.ToldLabelled(id, q.text))) do
            local sn = e[1]
            if (e[2] == "W" or said[Clean(sn)]) and e[2] ~= "X" then
                found = true
                if not detailed and sn ~= warn then
                    local at = text:find(sn, 1, true)
                    if at and not cap then
                        text = text:sub(1, at - 1) .. Lit(sn, names) .. text:sub(at + #sn)
                    else
                        dirs = Lit(Short(sn, names), names)
                    end
                end
                break
            end
        end
        if not found and ns.ToldTellOf then
            local ok, t = pcall(ns.ToldTellOf, id)
            if ok and type(t) == "string" then ours = t end
        end
    end
    if text == "" then text = First(q.obj) end
    -- (DoneLine.lua: a finished quest changes voice. The giver's words stand back, your own line
    -- says the deed, then the way back. Where One log is.)
    local fin = not detailed and Finished(id, q)
    -- (OneLog.lua: what is asked as lines with your tally strokes, each struck when done. A finished
    -- quest then needs no story at rest: the struck lines, your line, the way back.)
    local asks = not detailed and Asks(id, "rest") or nil
    -- (One log: together with the tracker, and the tracker showing this quest's objectives, they are said
    -- there once, in the panel's lettering, for every quest it lists. The user, 29 Nov: "objectives show twice ... we
    -- keep the one on the tracker, in the panels lettering. Because if not, one would only be able to see the
    -- objective of the picked or held quest")
    if asks and not fin and ns.OneLogTrackerShows and ns.OneLogTrackerShows(id) then asks = nil end
    if not (fin and asks) then Row(rows, text, 12, fin and FAINT or TEXT, 0, 3, nil, nil, nil, cap) end
    if not fin then
        if dirs then Row(rows, dirs, 12, TEXT, 0, 4) end
        if ours then Row(rows, ours, 12, OURS, 0, 4) end
    end
    for i, o in ipairs(asks or {}) do
        -- (what is asked in one colour, at rest as opened, and on the log's page: the user, 28 Nov, "Color of ovbjective
        -- inconsistent")
        Row(rows, o[1], 12, o[2] and FAINT or (One() and ASK or SOFT), AskIndent(), i == 1 and (fin and 3 or 6) or 2, nil, nil, nil, nil, nil, o[2] and "strike" or nil)
    end
    if fin then
        if fin.line then Row(rows, fin.line, fin.size or 19, fin.colour or SOFT, 0, 5, nil, nil, nil, nil, fin.font) end
        if fin.back then Row(rows, fin.back, 12, ASK, 0, 5) end
    -- (the deed is done: who to go back to, at rest too, in the words the details use. Where One log is,
    -- ns.ToldMore, AsToldMore.lua (out of the Lab 7 Dec 2026).)
    elseif not detailed and q.who and ns.ToldMore and ns.ToldMore("done") and ns.ToldComplete(id) then
        Row(rows, "Back to " .. q.who .. (q.where and (", at " .. q.where) or "") .. ".", 12, ASK, 0, 6)
    end
end

-- what the panel says of a quest at rest: its story, or for a quest nobody has read, how it began (the Lab's
-- story so far walks these)
function ns.ToldRestText(id, q)
    if not q then return nil end
    return StoryOf(id, q) or Began(q, 210)
end

-- The giver's warning, for a while after you came to the quest's ground. A warning that is one of the story's
-- own sentences is said above already, and the full telling holds every sentence: nothing is said twice.
local function Warned(rows, it)
    if warnId ~= it.id or GetTime() >= warnUntil or not ns.ToldWarning then return end
    local s, letter = ns.ToldWarning(it.id, it.q.text)
    if not s or letter == "S" then return end
    Head(rows, "WARNING", GOLD, 8)
    Row(rows, s, 12, TEXT, 0, 3)
end

-- The head over what is asked, with the heads in the log's dress: what kind of asking it is. Kills, or the game's
-- own sentence (a delivery, a word to carry, a place to find): ASKED TO; things alone: ASKED FOR; kills and things
-- together: ASKED TO (the things then read "Bring ...", OneLog.lua); anything else, a standing to earn: ASKED.
-- The user, 28 Nov: "\"Asked for\" on fetch? \"asked to\" for slain, and explore? Which else? What about combinations?
-- Either way, alot better than just \"asked\"".
local function AskedHead(asks, id)
    if not One() then return "ASKED" end
    if ns.OneLogAskedWord and id then return ns.OneLogAskedWord(id):upper() end
    if not asks or #asks == 0 then return "ASKED TO" end
    local kill, fetch, other
    for _, o in ipairs(asks) do
        local t = o[3]
        if t == "monster" then kill = true elseif t == "item" or t == "object" then fetch = true else other = true end
    end
    if other then return "ASKED" end
    return kill and "ASKED TO" or "ASKED FOR"
end

-- on demand, under the whole telling: what the game asks in its one line, who gave it, the chain
local function Details(rows, it)
    local q, id = it.q, it.id
    local asked
    local fin = Finished(id, q)
    local asks = Asks(id, "pointer")
    if fin then
        -- (One log: your own line for the deed, then the way back)
        Head(rows, "DONE", GOLD, 8)
        for i, o in ipairs(asks or {}) do Row(rows, o[1], 12, FAINT, AskIndent(), i == 1 and 3 or 2, nil, nil, nil, nil, nil, "strike") end
        if fin.line then Row(rows, fin.line, fin.size or 19, fin.colour or SOFT, 0, 3, nil, nil, nil, nil, fin.font) end
        if fin.back then Row(rows, fin.back, 12, ASK, 0, 4) end
        asked = ""
    elseif ns.ToldComplete(id) and q.who then
        asked = "Back to " .. q.who .. (q.where and (", at " .. q.where) or "") .. "."
    else
        asked = Clean(q.obj)
    end
    -- (an open quest the tracker it is together with shows: what is asked is said there, not again here. Above.)
    if not fin and not ns.ToldComplete(id) and ns.OneLogTrackerShows and ns.OneLogTrackerShows(id) then asked = "" end
    if asked ~= "" then
        -- (a finished quest's way back, where no finished line is made, stays plainly ASKED)
        Head(rows, (ns.ToldComplete(id) and q.who) and "ASKED" or AskedHead(asks, id), GOLD, 8)
        if asks and not ns.ToldComplete(id) then
            -- (One log: the lines themselves, with your strokes, in place of the game's sentence)
            for i, o in ipairs(asks) do
                Row(rows, o[1], 12, o[2] and FAINT or ASK, AskIndent(), i == 1 and 3 or 2, nil, nil, nil, nil, nil, o[2] and "strike" or nil)
            end
        else
            Row(rows, asked, 12, ASK, 0, 3)
        end
    end
    -- (One log on: who gave it stands first, under what is asked; the story so far and where in its chain this step
    -- is then stand together. The user, 28 Nov: "The givers name has a place on this panel page, but its not between
    -- the chains steps and total steps")
    local from = From(q)
    local one = One()
    -- (in the log's page's words: "From Athridas Bearmantle, Teldrassil.")
    -- (not on a finished quest: the way back names the giver already. The user, 28 Nov, of a finished quest's details: "This doubeling of giver and \"back to\" will repeat alot. The \"?\" doesnt fit there either. Remove the \"from\" part when a quest is done")
    if one and (q.who or q.where) and not (fin or ns.ToldComplete(id)) then
        Row(rows, "From " .. (q.who or q.where) .. ((q.who and q.where) and (", " .. q.where) or "") .. ".", 11, SOFT, 0, 8)
    end
    local before = ns.ToldBefore(id)
    if #before > 0 then
        -- (folded, the quests' names alone; a click on the head unfolds what they told. The user, 2026-11-22: "the
        -- \"before this\" part is too long unprompted. Maybe a click on before this to unfold more there")
        -- (OneLog.lua: the slip never grows past its own quest. One row, and a click on it opens the
        -- log at this quest, where the chain is told. Where One log is.)
        local door = ns.OneLog and ns.OneLog("door")
        local open = beforeOpen == id
        -- (One log on: what came before has one name everywhere, the log's, the closing words', the flight's: "the story
        -- so far". The user, 28 Nov: "in the log and closing words, the retelling is called \"the story so far\". Here we
        -- call it \"Before this ----- 2 steps\" for example. Whats a good solution here?")
        if door then
            Head(rows, One() and "THE STORY SO FAR" or "BEFORE THIS", FAINT, 8, "log", #before .. (#before == 1 and " step" or " steps") .. (ns.OneLog("pages") and "" or ", in the log"), GOLD)
        else
            Head(rows, "BEFORE THIS", FAINT, 8, "before", open and "fold" or "unfold", FAINT)
        end
        for i = (door and 0 or #before), 1, -1 do
            local b = ns.ToldQuest(before[i])
            if b then
                Row(rows, (b.title or ""):upper(), 10, SOFT, 0, 4)
                if open then
                    Row(rows, StoryOf(before[i], b) or First(b.text), 11, SOFT, 8, 2)
                    if b.last then Row(rows, First(b.last), 11, SOFT, 8, 2) end
                end
            end
        end
    end
    local ahead, step = ns.ToldAhead(id)
    -- (no "more to come" anywhere: the step says where it stands, the last says so, as the closing words do. The user,
    -- 28 Nov, of "The first step of a chain --- more to come": "same thing said twice in the same line", then of
    -- "Step 4 of a chain, more to come": "Remove all these more to come")
    local chain
    if step and step > 1 then
        chain = (ahead == 0) and "THE LAST STEP OF A CHAIN" or ("STEP " .. step .. " OF A CHAIN")
    elseif ahead and ahead > 0 then
        chain = "THE FIRST STEP OF A CHAIN"
    end
    if one then
        Row(rows, chain, 10, FAINT, 0, #before > 0 and 3 or 8)
        -- (the quest's own page in the log, a link at the foot. The user, 28 Nov: "missing way to open a quest in the
        -- log, actually")
        -- (the menus' own words for the same thing: one thing said one way. The user, 29 Nov, of "the quest's page, in
        -- the log": "I wonder if just \"show in the log\" is better here?", then the menus' words: "Sure")
        Row(rows, " ", 10, FAINT, 0, 6, "page", "open quest in the log", GOLD)
        return
    end
    local foot = from and from:upper() or nil
    if chain then foot = foot and (foot .. "\n" .. chain) or chain end
    Row(rows, foot, 10, FAINT, 0, 8)
end

-- the other quests, under the one that leads
-- an errand: a thing the giver handed you to carry, or a word to bring (the data's "Deliver", "Speak"). The game may
-- call it complete from the start; it is not done until it is handed in.
local function Errand(id)
    if not ns.QuestKind then return false end
    local ok, word = pcall(ns.QuestKind, id)
    return ok and (word == "Deliver" or word == "Speak") or false
end
-- finished as the panel's list and its "Also" line count it: complete, and with One log not an errand still to carry
local function Finished(id) return ns.ToldComplete(id) and not (One() and Errand(id)) end

-- The other quests in the list, in its order. One log (the user, 29 Nov, "Yes, build them"):
--   together with the tracker: only what the tracker does not show (said once, as what is asked); so neither order
--     nor a tracked mark can disagree with it
--   apart: the tracked ones first, in the tracker's own order, then the rest as before
--   the finished ones last, an errand not finished till handed in (the user, 28 Nov: "Sort completed to the bottom.
--     Dont include errand quests that arent really done")
local function Others(lead)
    local order, nHere = Order()
    local seq = {}
    local shows = One() and ns.OneLogTrackerLists
    for i, it in ipairs(order) do
        if it.id ~= lead.id and not (shows and ns.OneLogTrackerLists(it.id)) then
            seq[#seq + 1] = { it = it, i = i, done = Finished(it.id) }
        end
    end
    if One() then
        local tracked = ns.TrackedQuests and ns.TrackedQuests() or {}
        local rank = {}
        for k, r in ipairs(ns.trackerRows or {}) do
            if r.kind == "quest" and r.quest and r.quest.id and r:IsShown() and not rank[r.quest.id] then rank[r.quest.id] = k end
        end
        local mine, open, fin = {}, {}, {}
        for _, e in ipairs(seq) do
            e.tracked = tracked[e.it.id] and true or nil
            if e.done then fin[#fin + 1] = e elseif e.tracked then mine[#mine + 1] = e else open[#open + 1] = e end
        end
        table.sort(mine, function(a, b)
            local x, y = rank[a.it.id] or 1e6, rank[b.it.id] or 1e6
            if x ~= y then return x < y end
            return a.i < b.i
        end)
        seq = mine
        for k, e in ipairs(open) do e.after = (k == 1 and #mine > 0) seq[#seq + 1] = e end
        for k, e in ipairs(fin) do e.first = (k == 1) seq[#seq + 1] = e end
    end
    return seq, nHere
end
local TRACKED = "  |TInterface\\Buttons\\UI-CheckBox-Check:12:12:0:-1|t"   -- (the log's tracked mark)

local function List(rows, lead)
    local seq, nHere = Others(lead)
    local here = ns.ToldHereName()
    local first = true
    for k, e in ipairs(seq) do
        local it, i = e.it, e.i
        do
            -- (its head: open, the log's diamond; a click on it folds the list again)
            if first then Head(rows, "YOUR OTHER QUESTS", FAINT, 9, One() and "also" or nil) end
            -- (done: that word in place of the place; the way is back to the one who asked)
            local done = e.done
            local gap = first and 3 or (((not One() and nHere > 0 and i == nHere + 1) or e.first or e.after) and 9 or 4)
            local side, sideColour = done and "done" or Named(it, here), FAINT
            -- (One log's "row": a finished quest names its turn-in spot, the place alone, in a calm green. The
            -- user, 28 Nov: "Maybe quests that are completed get a calm green text instead of the grey ... two of them
            -- just say \"done\" while others say where to hand in, why?", and of the giver named with it: "naming just
            -- the turn-in spot is alot better". The giver only where no place is known.)
            if done and One() and (it.q.where or it.q.who) then
                side = it.q.where or it.q.who
                sideColour = DONE_GREEN
            end
            -- (a finished one's name in its level's colour as the rest: its turn-in spot in green says it. The user, 28 Nov,
            -- "Titles dont need to be green here. Turn-in spot is enough")
            -- (1 Dec: the level's colour on the level, in a column of its own as the log's list has it, the name in the
            -- panel's own ink. The user, to "colour on the level number, not the name": "Agree to these.")
            local lc, lv = LevelColour(it.id)
            Row(rows, (it.q.title or "") .. ((One() and e.tracked) and TRACKED or ""), 12, TEXT, 0, gap, it.id, side, sideColour, nil, nil, nil,
                One() and { lv and lv > 0 and tostring(lv) or "", lc } or nil)
            first = false
        end
    end
end

-- the place a quest's giver named for it, as the map marks it (the first such), or nil
local function PlaceOf(it)
    local ok, what = pcall(ns.AsToldMarks, it.tellings, it.q.text, it.q.obj, it.id)
    if not (ok and type(what) == "table") then return nil end
    for i, t in ipairs(it.tellings or {}) do
        if what[i] and t.kind == "place" and t.place and t.place.name then return t.place.name end
    end
end
-- "Also here: Tumors, Tears of the Moon" (the quest shown is of where you stand), "Also at the Oracle Glade: Crown of
-- the Earth" (it is of another place): the others there by name, two at most and how many more; nil when none.
-- Finished ones are left out: they wait at their turn-in, not there. The user, 29 Nov: "I'm thinking perhaps \"also
-- at wellspring lake\" shouldnt show other completed quests"
local function AlsoLine(it)
    local others, where = {}, nil
    local here = false
    for _, o in ipairs(ns.ToldHere()) do if o.id == it.id then here = true end end
    if here then
        for _, o in ipairs(ns.ToldHere()) do
            if o.id ~= it.id and not Finished(o.id) then others[#others + 1] = o end
        end
    else
        where = PlaceOf(it)
        if not where then return nil end
        for _, o in ipairs(ns.ToldNow()) do
            if o.id ~= it.id and not Finished(o.id) and PlaceOf(o) == where then others[#others + 1] = o end
        end
    end
    if #others == 0 then return nil end
    local names = {}
    for k = 1, math.min(2, #others) do names[k] = others[k].q.title or "" end
    local list = table.concat(names, ", ")
    if #others > 2 then list = list .. " and " .. (#others - 2) .. " more" end
    return (here and "Also here: " or ("Also at " .. where .. ": ")) .. list
end

local function Rows()
    local rows = {}
    -- (folded: the title line of the quest you are on, nothing said for a while; no quest to name, nothing)
    if Shut() then
        say = nil
        local it = ns.ToldLead and ns.ToldLead()
        if not it then return rows, "rest" end
        rows.nameOnly = true
        Main(rows, it, false)
        rows.nameOnly = nil
        rows.leadEnd = #rows
        return rows, "shut"
    end
    -- (something said for a while in place of the quest that leads: ns.ToldPanelSay, the Lab's pieces)
    if say then
        -- (under the pointer it stays: nothing changes while it is read)
        if GetTime() < say.till or hover or say.held then
            local ok = pcall(say.fn, function(...) Row(rows, ...) end)
            if ok and #rows > 0 then return rows, "say" end
            rows = {}
        end
        say = nil
    end
    local it = ns.ToldLead and ns.ToldLead()
    if not it then return rows, "rest" end
    local detailed = Detailed(it)
    Main(rows, it, detailed)
    if detailed then Details(rows, it) else Warned(rows, it) end
    -- (One log: a remark in your character's own hand, under the story at rest. Remarks.lua.)
    if not detailed and ns.ToldRemark and not Finished(it.id, it.q) then
        local ok, remark, colour, font = pcall(ns.ToldRemark, it.id)
        if ok and remark then Row(rows, remark, 19, colour or SOFT, 0, 6, nil, nil, nil, nil, font) end   -- (15 was too small and thin beside the giver's words: the first look in game, 2026-11-24)
    end
    rows.leadEnd = #rows   -- (the panel's own quest ends here: Lay marks it, a Shift-click below is not on it)
    if listOpen then
        List(rows, it)
    else
        -- the other quests that share this ground: how many, in one quiet line (the user, 2026-11-13: "also here
        -- takes up so much space. 5 more quests here, or something in that muted grey is ok at the bottom")
        -- (One log: the line names them, and only where the panel's quest is: "Also here: ..." where you stand, "Also
        -- at <place>: ..." for a quest of another place; a click unfolds the list. The user, 28 Nov, of "1 more quest
        -- here" under a quest from elsewhere: "What does this mean", then "Yes. Or it goes \"1 more quest there\" but
        -- both need to supply the info of which other quests are there, how?")
        -- (taken off with One log on: the tracker beside it lists the quests there, the wheel all of them. The user,
        -- 29 Nov: "Its alot of text, and Im unsure about it in general. Im standing in auberdine, but it says also here
        -- grove of the ancients, and thats far away south", then "Lets just take the \"also here\" off too")
        if One() then
            -- (folded: the list's head alone, a dash before it and how many under it, as a folded place in the log;
            -- a click or the wheel opens it. The user, 29 Nov, of the list: "there is no way of telling it exists,
            -- unless you try to scroll the panel, and we want to avoid tooltips here with instructions")
            local n = #Others(it)
            if n > 0 then
                local spaced = ("YOUR OTHER QUESTS"):gsub("([%z\1-\127\194-\244][\128-\191]*)", function(ch) return ch == " " and "   " or ch .. " " end)
                Row(rows, (spaced:gsub("%s+$", "")), 10, GOLD, 0, 9, "also", tostring(n), FAINT, nil, nil, "fold")
            end
        else
            local also = 0
            for _, o in ipairs(ns.ToldHere()) do
                if o.id ~= it.id then also = also + 1 end
            end
            if also > 0 then Row(rows, also .. (also == 1 and " more quest here" or " more quests here"), 10, FAINT, 0, 6) end
        end
    end
    return rows, (listOpen and "list") or (detailed and "open") or "rest"
end

-- The frame ---------------------------------------------------------------------------------------------------

local anim = {}   -- { fadeFrom, fadeTo, fadeT, hFrom, hTo, hT, after }
local function Animate(_, e)
    local busy = false
    if anim.fadeT then
        anim.fadeT = anim.fadeT + e
        local k = math.min(1, anim.fadeT / FADE)
        body:SetAlpha(anim.fadeFrom + (anim.fadeTo - anim.fadeFrom) * k)
        if k >= 1 then
            anim.fadeT = nil
            local nxt = anim.after
            anim.after = nil
            if nxt then nxt() end
        end
        busy = true
    end
    if anim.inT then
        anim.inT = anim.inT + e
        local k = math.min(1, anim.inT / SOFT_IN)
        for _, l in ipairs(lines) do
            if l.fresh and l:IsShown() then
                l:SetAlpha(k)
                if l.side then l.side:SetAlpha(k) end
                if l.lvl then l.lvl:SetAlpha(k) end
            end
        end
        if k >= 1 then anim.inT = nil end
        busy = true
    end
    if anim.hT then
        anim.hT = anim.hT + e
        local k = math.min(1, anim.hT / (anim.hDur or GROW))
        k = k * k * (3 - 2 * k)
        panel:SetHeight(anim.hFrom + (anim.hTo - anim.hFrom) * k)
        if k >= 1 then anim.hT = nil end
        busy = true
    end
    if anim.aT then
        anim.aT = anim.aT + e
        local k = math.min(1, anim.aT / 0.5)
        panel:SetAlpha(anim.aFrom + (anim.aTo - anim.aFrom) * k)
        if k >= 1 then
            anim.aT = nil
            if anim.aTo <= 0 then panel:Hide() end
        end
        busy = true
    end
    if not busy then panel:SetScript("OnUpdate", nil) end
end
local function Run() panel:SetScript("OnUpdate", Animate) end

local function PanelAlpha(to)
    if to > 0 and not panel:IsShown() then
        panel:SetAlpha(0)
        panel:Show()
    end
    if math.abs(panel:GetAlpha() - to) < 0.01 then
        if to <= 0 then panel:Hide() end
        return
    end
    anim.aFrom, anim.aTo, anim.aT = panel:GetAlpha(), to, 0
    Run()
end

-- the mark behind the name under the pointer (no laying again: the pointer only moves this)
local function PlaceMark()
    if not mark then return end
    for _, sp in ipairs(spans) do
        if (listOpen and markId and sp[3] == markId) or (litId ~= nil and sp[3] == litId and sp.link) then
            mark:Lay(sp[1] - 2, sp[2] + 2)
            mark:Show()
            return
        end
    end
    mark:Hide()
end

-- The log's light in the glass, at the log's own measure (a texel of the sweep about 1.35 of the panel's units, from
-- the top right), tinted with the colour of the zone you stand in (ns.WorldZoneTint, WorldPanel.lua). A little
-- stronger than the log's 0.38: the panel's glass is thinner. The user, 28 Nov: "A and B we try".
local LIGHT_A, TEXEL = 0.5, 1.35
local function Light(h)
    if not light then return end
    -- (its glass lent to the one glass it shares with the tracker: OneLog.lua draws the light there)
    if ns.toldGlassAway then light:Hide() lightR:Hide() return end
    local tint = ns.OneLog and ns.OneLog("light") and ns.WorldZoneTint and ns.WorldZoneTint()
    if not tint then light:Hide() lightR:Hide() return end
    local u0 = 1 - math.min(1, (W + EDGE) / TEXEL / 256)
    local um = 1 - EDGE / TEXEL / 256
    local v = math.min(1, (h or panel:GetHeight() or 60) / TEXEL / 512)
    local r, g, b = tint[1] * 0.8, tint[2] * 0.8, tint[3] * 0.8
    light:SetTexCoord(u0, um, 0, v)
    light:SetVertexColor(r, g, b, LIGHT_A)
    lightR:SetTexCoord(um, 1, 0, v)
    local c1 = CreateColor and CreateColor(r, g, b, LIGHT_A)
    local c2 = CreateColor and CreateColor(r, g, b, 0)
    if not (c1 and lightR.SetGradient and pcall(lightR.SetGradient, lightR, "HORIZONTAL", c1, c2)) then lightR:SetVertexColor(r, g, b, LIGHT_A / 2) end
    light:Show()
    lightR:Show()
end
ns.ToldPanelLight = function() if panel then Light() end end
-- its own glass, rules and light shown (true) or lent to the one glass it shares with the tracker (false: the Lab's
-- one log, OneLog.lua, together with the tracker)
function ns.ToldPanelGlass(on)
    on = on and true or false
    if (ns.toldGlassAway or false) == (not on) then return end
    ns.toldGlassAway = (not on) or nil
    if not (back and back.parts) then return end
    for _, t in ipairs(back.parts) do t:SetShown(on) end
    Light()
end

-- the link under the pointer: its words a shade up, the soft band under it; nil lets it go
local function SetLit(id)
    litId = id
    for _, l in ipairs(lines) do
        if l.side and l.linkId ~= nil then
            local c = (l.linkId == litId) and LINK_LIT or LINK
            l.side:SetTextColor(c[1], c[2], c[3])
        end
    end
    PlaceMark()
end

local function Lay(rows)
    -- (One log: hung under the tracker, its first line nearer the top, the tracker's last line just above.
    -- OneLog.lua)
    local y = (ns.OneLogPanelUnder and ns.OneLogPanelUnder()) and 7 or PAD
    spans = {}
    leadFoot = nil
    for i, r in ipairs(rows) do
        local l = lines[i]
        if not l then
            l = body:CreateFontString(nil, "ARTWORK")
            l:SetJustifyH("LEFT")
            l:SetWordWrap(true)
            lines[i] = l
        end
        y = y + r[5]
        local sideW = 0
        if r[7] then
            if not l.side then
                l.side = body:CreateFontString(nil, "ARTWORK")
                l.side:SetJustifyH("RIGHT")
            end
            local sc = r[8] or FAINT
            -- (a row that goes somewhere: its words in the links' colour, lit under the pointer, as in the log)
            if One() and r[6] and r[6] ~= "title" and type(r[6]) ~= "number" then sc = (litId == r[6]) and LINK_LIT or LINK end
            l.side:SetFont(FONT, 10, "")
            l.side:SetTextColor(sc[1], sc[2], sc[3])
            l.side:SetShadowColor(0, 0, 0, 0)
            l.side:SetShadowOffset(1, -1)
            l.side:SetText(r[7])
            l.side:ClearAllPoints()
            l.side:SetPoint("TOPRIGHT", body, "TOPRIGHT", -(EDGE + PAD), -(y + (r[2] > 10 and 2 or 0)))
            l.side:Show()
            sideW = (l.side:GetStringWidth() or 60) + 10
        elseif l.side then
            l.side:Hide()
        end
        -- (another hand for this row: where the font cannot be set, the panel's own. SetFont answers false
        -- without an error then, and the line would keep the font of whatever row it held before.)
        local set = false
        l.linkId = (One() and r[6] and r[6] ~= "title" and type(r[6]) ~= "number") and r[6] or nil
        if r[10] then
            local ok, took = pcall(l.SetFont, l, r[10], r[2], "")
            set = ok and took ~= false and l:GetFont() ~= nil
        end
        if not set then l:SetFont(FONT, r[2], "") end
        -- (a head in the log's dress: the diamond before it, the rule after; its words a diamond's room in)
        local head = r[11] == "head" or r[11] == "fold"
        local indent = r[4] + (head and 11 or 0)
        -- (a level in its own column, right-aligned and two digits wide, so the names line up)
        local lv = r[12]
        if lv then
            if not l.lvl then
                l.lvl = body:CreateFontString(nil, "ARTWORK")
                l.lvl:SetJustifyH("RIGHT")
                l.lvl:SetWordWrap(false)
            end
            l.lvl:SetFont(FONT, r[2], "")
            l.lvl:SetShadowColor(0, 0, 0, 0)
            l.lvl:SetText("88")
            local col = math.ceil(l.lvl:GetStringWidth() or 14) + 1
            l.lvl:SetText(lv[1])
            l.lvl:SetTextColor(lv[2][1], lv[2][2], lv[2][3])
            l.lvl:SetWidth(col)
            l.lvl:ClearAllPoints()
            l.lvl:SetPoint("TOPLEFT", body, "TOPLEFT", PAD + indent, -y)
            l.lvl:SetAlpha(1)
            l.lvl:Show()
            indent = indent + col + 5
        elseif l.lvl then
            l.lvl:Hide()
        end
        if head and not l.dia then
            l.dia = body:CreateTexture(nil, "ARTWORK")
            l.dia:SetTexture(ns.MEDIA .. "World\\WorldDiamond")
            l.dia:SetSize(5, 5)
            l.dia:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.95)
            l.hrule = body:CreateTexture(nil, "ARTWORK")
            l.hrule:SetTexture("Interface\\Buttons\\WHITE8X8")
            l.hrule:SetHeight(1)
            local c1 = CreateColor and CreateColor(GOLD[1], GOLD[2], GOLD[3], 0.6)
            local c2 = CreateColor and CreateColor(GOLD[1], GOLD[2], GOLD[3], 0)
            if not (c1 and l.hrule.SetGradient and pcall(l.hrule.SetGradient, l.hrule, "HORIZONTAL", c1, c2)) then
                l.hrule:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.35)
            end
        end
        l:SetTextColor(r[3][1], r[3][2], r[3][3])
        l:SetShadowColor(0, 0, 0, 0)
        l:SetSpacing(r[2] >= 11 and 2 or 0)
        if l.SetMaxLines then l:SetMaxLines(r[9] or 0) end
        l:SetWidth(W - 2 * PAD - indent - sideW)
        -- (fresh: these words were not on this line a moment ago)
        l.fresh = not (l:IsShown() and l.txt == r[1])
        l.txt = r[1]
        l:SetAlpha(1)
        if l.side then l.side:SetAlpha(1) end
        l:SetText(r[1])
        l:ClearAllPoints()
        l:SetPoint("TOPLEFT", body, "TOPLEFT", PAD + indent, -y)
        l:Show()
        if head then
            local sw = l:GetStringWidth() or 0
            -- (folded: a dash, as a folded place in the log; open: the diamond)
            local fold = r[11] == "fold"
            if l.dia.fold ~= fold then
                l.dia.fold = fold
                l.dia:SetTexture(fold and "Interface\\Buttons\\WHITE8X8" or (ns.MEDIA .. "World\\WorldDiamond"))
                l.dia:SetSize(fold and 6 or 5, fold and 1.5 or 5)
            end
            l.dia:ClearAllPoints()
            l.dia:SetPoint("RIGHT", l, "TOPLEFT", -5, -(r[2] / 2))
            l.dia:Show()
            l.hrule:ClearAllPoints()
            l.hrule:SetPoint("LEFT", l, "TOPLEFT", sw + 8, -(r[2] / 2))
            l.hrule:SetWidth(math.max(1, W - 2 * PAD - indent - sideW - sw - 12))
            l.hrule:Show()
        elseif l.dia then
            l.dia:Hide()
            l.hrule:Hide()
        end
        local top = y
        y = y + (l:GetStringHeight() or r[2])
        if r[6] then spans[#spans + 1] = { top, y, r[6], link = r[6] ~= "title" and (say ~= nil or type(r[6]) ~= "number") } end
        if i == rows.leadEnd then leadFoot = y end
    end
    for i = #rows + 1, #lines do
        lines[i]:Hide()
        if lines[i].side then lines[i].side:Hide() end
        if lines[i].lvl then lines[i].lvl:Hide() end
        if lines[i].dia then lines[i].dia:Hide() lines[i].hrule:Hide() end
    end
    PlaceMark()
    Light(y + PAD)
    -- (One log's pencil: a stroke through a row marked "strike". OneLog.lua.)
    if ns.ToldLaid then pcall(ns.ToldLaid, lines, rows, body) end
    return y + PAD
end

local function Sig(rows)
    local t = {}
    for _, r in ipairs(rows) do t[#t + 1] = r[1] .. "\2" .. (r[7] or "") .. "\2" .. (r[9] or "") .. "\2" .. (r[11] or "") end
    return table.concat(t, "\1")
end

-- quick: the pointer did it, so the words that stay stand still and the new ones fade in softly; otherwise
-- all the words fade out, change, and fade in
local Build
local function Show(now, quick)
    if not panel then Build() end
    local c = Cfg()
    local rows = Rows()
    if ns.ToldPanelSign then ns.ToldPanelSign() end
    -- (ns.toldPanelAway: One log grew the panel into the log, OneLog.lua; it is back when the log shuts)
    -- (folded, together with the tracker or apart: its title line shows, Shut above. It was gone apart till 7 Dec.)
    if not (c.on and c.panel ~= false) or hidden or ns.toldPanelAway or #rows == 0 then
        shownSig = nil
        PanelAlpha(0)
        return
    end
    local sig = Sig(rows)
    if sig == shownSig and panel:IsShown() then
        Light()   -- (another zone, the same words: its colour)
        if not Aside() then PanelAlpha(1) end
        return
    end
    local first = not shownSig or not panel:IsShown() or now
    shownSig = sig
    local function Swap()
        local h = Lay(rows)
        anim.inT = nil
        if first then
            panel:SetHeight(h)
        else
            anim.hFrom, anim.hTo, anim.hT, anim.hDur = panel:GetHeight(), h, 0, nil
        end
        anim.fadeFrom, anim.fadeTo, anim.fadeT = body:GetAlpha(), 1, 0
        Run()
    end
    if quick and not first then
        anim.fadeT, anim.after = nil, nil
        body:SetAlpha(1)
        local h = Lay(rows)
        for i = 1, #rows do
            local l = lines[i]
            if l.fresh then
                l:SetAlpha(0)
                if l.side then l.side:SetAlpha(0) end
                if l.lvl then l.lvl:SetAlpha(0) end
            end
        end
        anim.inT = 0
        anim.hFrom, anim.hTo, anim.hT, anim.hDur = panel:GetHeight(), h, 0, SOFT_IN
        Run()
    elseif first then
        body:SetAlpha(0)
        Swap()
    else
        anim.fadeFrom, anim.fadeTo, anim.fadeT, anim.after = body:GetAlpha(), 0, 0, Swap
        Run()
    end
    PanelAlpha(Aside() and 0.06 or 1)
end

-- Choosing ----------------------------------------------------------------------------------------------------

-- the row under the pointer: its id
local function Under()
    if not (GetCursorPosition and panel and panel.GetEffectiveScale) then return end
    local x, y = GetCursorPosition()
    local s = panel:GetEffectiveScale()
    local top = panel:GetTop()
    if not (x and s and s > 0 and top) then return end
    local dy = top - y / s
    for _, sp in ipairs(spans) do
        if dy >= sp[1] - 2 and dy <= sp[2] + 2 then return sp[3] end
    end
end

-- the pointer on the panel's own quest: from its top down to where its telling ends (not its list, not the line under it)
local function OnLead()
    if not (GetCursorPosition and panel and panel.GetEffectiveScale and leadFoot) then return true end
    local _, y = GetCursorPosition()
    local s = panel:GetEffectiveScale()
    local top = panel:GetTop()
    if not (y and s and s > 0 and top) then return true end
    return top - y / s <= leadFoot + 4
end

-- the panel's head: the gold rule and the margin under it, above the first row
local function AtHead()
    if not (GetCursorPosition and panel and panel.GetEffectiveScale) then return false end
    local _, y = GetCursorPosition()
    local s = panel:GetEffectiveScale()
    local top = panel:GetTop()
    if not (y and s and s > 0 and top) then return false end
    return (top - y / s) < PAD + 1
end

local OpenFor
local function Pick(id, hold)
    if hold then ns.ToldSetLead(id, true, false) else ns.ToldSetLead(id) end
    listOpen, markId, pinned = nil, nil, nil
    -- (a quest picked, from the tracker or the wheel, brings the panel back from "hide for now". The user, 6 Dec:
    -- "Clicking it doesnt show it in the panel if the panel hid")
    hidden = nil
    -- (the list folds and the panel shrinks away from under the pointer: a name far down, a short quest. The
    -- quest you just picked keeps its details a few seconds all the same. The user, 2026-11-15: "panel escapes
    -- the mouse hover and goes to at rest on that quest".)
    OpenFor(NEXT_FOR)
    Show(nil, true)
end

local function OpenList()
    if listOpen or #Order() < 2 then return end
    -- (One log, together with the tracker: nothing to open when the tracker shows all the others)
    local lead = ns.ToldLead and ns.ToldLead()
    if One() and lead and #Others(lead) == 0 then return end
    listOpen = true
    hidden = nil
    Show(nil, true)
end

local function Enter()
    hover = true
    if watch then watch:Show() end
    Show(nil, true)
end
local function Leave()
    if litId ~= nil then SetLit(nil) end
    if ns.TrackerPanelHover then pcall(ns.TrackerPanelHover, nil) end
    if not hover and not listOpen then return end
    -- (a name's ground lit on the map from the list goes out with the pointer)
    if markId and ns.HoverQuestGlow then pcall(ns.HoverQuestGlow, nil) end
    hover, listOpen, markId = nil, nil, nil
    if watch then watch:Hide() end
    -- (a place entered while the pointer was here counts from now; the panel hears of it from there)
    if ns.ToldSettle and ns.ToldSettle() then return end
    Show(nil, true)
end
-- the pointer is on the panel: someone is reading it
function ns.ToldPanelBusy()
    return ((hover or (say and say.held)) and panel and panel:IsShown()) and true or false
end
-- what is said is held by a click (a right-click ends it): AsToldMore.lua's story so far keeps its page then
function ns.ToldPanelHeld() return (say and say.held) and true or false end
-- hold what is being said (true) as a click does, or let it go (AsToldMore.lua's story so far read by hand)
function ns.ToldPanelHold(on) if say then say.held = on and true or nil end end
-- the pointer on the panel itself (not on the tracker it is together with)
function ns.ToldPanelUnder() return (panel and panel:IsShown() and panel:IsMouseOver()) and true or false end

OpenFor = function(seconds)
    openUntil = GetTime() + seconds
    if C_Timer and C_Timer.After then
        local mine = openUntil
        C_Timer.After(seconds + 0.1, function()
            if openUntil == mine then Show() end
        end)
    end
end

-- lead with the next quest (d = -1) or the one before (1), in the count's order: for a macro, a key, a gamepad
function ns.ToldPanelNext(d)
    local order = ns.ToldNow()
    local lead = ns.ToldLead()
    -- (the panel at rest has no quest: the key starts at the log's first. One log's rest, 6 Dec)
    if not lead and #order > 0 then
        ns.ToldSetLead(order[1].id)
    elseif #order < 2 or not lead then return
    else
        local at = IndexOf(order, lead.id) or 1
        ns.ToldSetLead(order[((at - 1 - (d or -1)) % #order) + 1].id)
    end
    pinned, hidden = nil, nil
    OpenFor(NEXT_FOR)
    Show(nil, true)
end
function ns.ToldPanelList()
    if listOpen then
        listOpen, markId = nil, nil
        Show(nil, true)
    else
        OpenList()
    end
end
function ns.ToldPanelPick(id, hold) Pick(id, hold) end
-- close it (true) or open it (false); kept
function ns.ToldPanelShut(on)
    if not One() then return end
    Cfg().panelShut = on and true or nil
    listOpen, markId, pinned = nil, nil, nil
    Show(nil, true)
end
function ns.ToldPanelIsShut() return Shut() end
-- asked back from a quest ("read on the panel"): open, on that quest
function ns.ToldPanelOpen(id, hold)
    Cfg().panelShut = nil
    hidden = nil
    if id then Pick(id, hold) else Show(nil, true) end
end
-- The sign at the end of the title: the heads' diamond under the pointer while open (a click closes), their dash while
-- closed. A field of the panel, laid by Show.
function ns.ToldPanelSign()
    local b = panel and panel.shutSign
    if not b then return end
    local shut = Shut()
    if not One() or say or not (shut or hover) then b:Hide() return end
    if shut then
        b.art:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.art:SetSize(6, 1.5)
    else
        b.art:SetTexture(ns.MEDIA .. "World\\WorldDiamond")
        b.art:SetSize(5, 5)
    end
    if b:IsMouseOver() then b.art:SetVertexColor(1, 0.82, 0, 1) else b.art:SetVertexColor(0.78, 0.60, 0.32, 0.95) end
    b:Show()
end
-- (what came before, unfolded or folded on the quest that leads, as a click on "before this": for the dry run)
function ns.ToldPanelBefore()
    local it = ns.ToldLead and ns.ToldLead()
    if not it then return end
    beforeOpen = beforeOpen ~= it.id and it.id or nil
    Show(nil, true)
end
-- (the pointer and the click, for the test outside the game)
function ns.ToldPanelHover(on) if on then Enter() else Leave() end end
-- a click on what is being said for a while (under: the row's id under the pointer, if it has one). On a row that
-- goes somewhere (a quest in the level-up slip, "the story so far, in the log"), there; anywhere else it is held, and
-- stays past its time (a click again lets it go on). A right-click ends it (ns.ToldPanelSayEnd). The user, 28 Nov: "Level up slip. Should be able to click it to see these quests in the log. Closing words. Clicking it should hold or \"pick\" it ... clicking \"the story so far\" links to that questchains \"story so far\" in the log", and "Maybe we consider right click to exit sequenses or pages like this? And the menu only on quest title header or frame header".
-- (keep: it is not ended by going somewhere either, its own click is told: the retelling. The user, 27 Nov: "clicking
-- the panel takes you out of it and back to the picked quest")
function ns.ToldPanelSayClick(under)
    if not say then return end
    if under ~= nil and say.click then
        if say.keep then pcall(say.click, under) return end
        local go = say.click
        say = nil
        Show(nil, true)
        pcall(go, under)
        return
    end
    say.held = (not say.held) or nil
    if not say.held then
        say.till = GetTime() + 3
        if say.tick and C_Timer and C_Timer.After then C_Timer.After(3.1, say.tick) end
    end
end
-- a right-click on what is being said: it ends, and whatever told it stops too (a retelling, pages read back)
function ns.ToldPanelSayEnd()
    local s = say
    if not s then return false end
    say = nil
    Show(nil, true)
    if s.over then pcall(s.over) end
    return true
end
-- the wheel on the panel: your other quests; while something said for a while has pages (the Lab's reading back
-- of a chain), a notch turns a page
function ns.ToldPanelWheel(d)
    if say and say.wheel then pcall(say.wheel, d) return end
    OpenList()
end
function ns.ToldPanelPin()
    pinned = (not pinned) or nil
    Show(nil, true)
end

local function Menu()
    if not ns.QuillMenu or (InCombatLockdown and InCombatLockdown()) then return end
    local c = Cfg()
    local it = ns.ToldLead()
    local items = {}
    -- (first, as in the tracker's menu: the user, 28 Nov, "\"Open quest in the log\" on both. Both first option on the
    -- dropdown")
    if it and One() and ns.OpenQuest then
        items[#items + 1] = { "open quest in the log", function()
            local ok, grew = pcall(ns.OneLogGrow or error, it.id)
            if not (ok and grew) then pcall(ns.OpenQuest, it.id) end
        end }
    end
    if it then
        -- (one log: one kind of pick, kept till let go. Said as what happens, never "pick": the user, 29 Nov, "\"let go\" is
        -- bad wording here. Noone but us know we even call it picking"; "back to automatic" is their own, 2026-11)
        local one = One()
        if c.hold == it.id then
            items[#items + 1] = { "back to automatic", function()
                if one and ns.ToldUnpick then ns.ToldUnpick() else ns.ToldSetLead(nil, false) end
                Show()
            end }
        elseif not one then
            -- (One log has no "keep this quest" here since 1 Dec: a click on the quest's words keeps it, and the menu
            -- said the same thing twice. The user: "after changing our systems, we don't really need hold, right?")
            items[#items + 1] = { "hold this quest", function() ns.ToldSetLead(it.id, true, false) Show() end }
        end
        local ahead = ns.ToldAhead(it.id)
        if ahead and ahead > 0 and not (c.hold == it.id and c.holdChain) then
            items[#items + 1] = { one and "keep this chain" or "hold this chain", function() ns.ToldSetLead(it.id, true, true) Show() end }
        end
    end
    -- (the Lab's retelling plays: the menu ends it, as a click no longer does)
    if ns.Retelling and ns.Retelling() and ns.RetellStop then
        items[#items + 1] = { "stop telling it back", function() ns.RetellStop() end }
    end
    if One() then
        -- (it folds to its title line and a click on that line opens it, with the tracker or apart: the menu says so.
        -- The user, 7 Dec, of this menu: "Option to fold the panel to just zonetitle maybe? Clearer wordings for the
        -- menu too.", then "I meant folding the panel alone ... With a folded panel, only title shows. But there
        -- should be a way to unfold panel with a click, right"; apart, "Fold there too")
        items[#items + 1] = { Shut() and "unfold the panel" or "fold the panel", function() ns.ToldPanelShut(not Shut()) end }
    else
        items[#items + 1] = { "hide for now", function() hidden = true Show() end }
    end
    -- (no "reset position" and no "fade out in combat" here since 7 Dec: both are on the settings' As told page ("Put
    -- the panel back", "In combat"). The user, of this menu: "Fade out in combat. Better placed in settings.", "Reset
    -- position, not needed from here. If you can click it you can move it")
    -- (One log's rows: writing your own line for a finished quest. DoneLine.lua's ns.ToldMenuMore.)
    if ns.ToldMenuMore and it then pcall(ns.ToldMenuMore, items, it) end
    -- (One log: docked to the tracker, the way apart. OneLog.lua)
    if ns.OneLogDockMenu then pcall(ns.OneLogDockMenu, items) end
    ns.QuillMenu(items)
end

-- Its size and its place. One size for all of it, letters, width and glass together (told.scale, 80 to 160, the
-- settings' "Panel size"; the user, 2026-11-15: "Some might want it bigger, some might need bigger letters to
-- read", and of one slider for both: "Yes, one slider"). Its top right corner stays where it was put (told.panelAt,
-- in the screen's measure), so it grows down and to the left.
local function Place()
    local s = math.max(0.8, math.min(1.6, (tonumber(Cfg().scale) or 100) / 100))
    panel:SetScale(s)
    panel:ClearAllPoints()
    -- (One log: hung on the tracker's side, OneLog.lua)
    if ns.OneLogDockPanel then
        local ok, docked = pcall(ns.OneLogDockPanel, panel)
        if ok and docked then return end
    end
    local at = Cfg().panelAt
    if at then
        panel:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", at[1] / s, at[2] / s)
    else
        panel:SetPoint("TOPRIGHT", UIParent, "RIGHT", -40 / s, -40 / s)
    end
end
function ns.ToldPanelPlace() if panel then Place() end end

Build = function()
    panel = CreateFrame("Frame", "WaymarkToldPanel", UIParent)
    panel.bfiTag = "As told panel"
    -- (the user, 2026-11-13: "Extend shadow, letter sitting outside it to the right". The words are W wide; the
    -- glass is full under all of them and fades out over EDGE beyond.)
    panel:SetSize(W + EDGE, 60)
    panel:SetFrameStrata("LOW")
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    -- (the game keeps a named, movable frame's place of its own once it has been dragged, and puts it back
    -- from its middle: the panel then grew up as well as down. The user, 2026-11-15. Its place is ours alone.)
    if panel.SetDontSavePosition then panel:SetDontSavePosition(true) end
    if panel.SetUserPlaced then pcall(panel.SetUserPlaced, panel, false) end
    Place()
    -- Dark glass, soft on every side but the top, where the gold rule is its edge (the user, 2026-11-15, of the
    -- hard left and bottom beside the faded right: "it looks abit unsymmetrical ... all sides fade, left and bot
    -- just a tiny bit? You consider and decide"). The right fades over EDGE as before; the left over 10 px and
    -- the bottom over 8, both OUTSIDE the panel's own box, so the words keep their margin; the rule fades out
    -- with the glass at both ends. The two lower corners are four thin rows each, so the two fades multiply
    -- instead of meeting in a seam. Where the client has no gradient call the glass keeps its hard edges.
    local GR, GG, GB, GA = 0.055, 0.06, 0.07, 0.78
    local SOFT_L, SOFT_B, ROWS = 10, 8, 4
    local parts = {}
    local function Piece(layer)
        local t = panel:CreateTexture(nil, layer or "BACKGROUND")
        t:SetColorTexture(1, 1, 1, 1)
        parts[#parts + 1] = t
        return t
    end
    -- (from a to b: left to right, or bottom to top)
    local function Grad(t, way, r, g, b, a, z)
        local ok
        if t.SetGradient and CreateColor then ok = pcall(t.SetGradient, t, way, CreateColor(r, g, b, a), CreateColor(r, g, b, z)) end
        if not ok and t.SetGradientAlpha then ok = pcall(t.SetGradientAlpha, t, way, r, g, b, a, r, g, b, z) end
        return ok
    end
    back = Piece()
    back:SetPoint("TOPLEFT")
    back:SetPoint("BOTTOMRIGHT", -EDGE, 0)
    back:SetColorTexture(GR, GG, GB, GA)
    back.parts = parts
    local edge = Piece()
    edge:SetPoint("TOPLEFT", back, "TOPRIGHT")
    edge:SetPoint("BOTTOMRIGHT")
    local soft = Grad(edge, "HORIZONTAL", GR, GG, GB, GA, 0)
    if not soft then edge:SetColorTexture(GR, GG, GB, GA) end
    rule = Piece("BORDER")
    rule:SetPoint("TOPLEFT")
    rule:SetPoint("TOPRIGHT", -EDGE, 0)
    rule:SetHeight(1)
    rule:SetColorTexture(GOLD[1], GOLD[2], GOLD[3], 0.95)
    if soft then
        local left = Piece()
        left:SetPoint("TOPRIGHT", panel, "TOPLEFT")
        left:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", -SOFT_L, 0)
        Grad(left, "HORIZONTAL", GR, GG, GB, 0, GA)
        local under = Piece()
        under:SetPoint("TOPLEFT", panel, "BOTTOMLEFT")
        under:SetPoint("TOPRIGHT", back, "BOTTOMRIGHT")
        under:SetHeight(SOFT_B)
        Grad(under, "VERTICAL", GR, GG, GB, 0, GA)
        local step = SOFT_B / ROWS
        for i = 0, ROWS - 1 do
            local a = GA * (1 - (i + 0.5) / ROWS)
            local l = Piece()
            l:SetSize(SOFT_L, step)
            l:SetPoint("TOPRIGHT", panel, "BOTTOMLEFT", 0, -i * step)
            Grad(l, "HORIZONTAL", GR, GG, GB, 0, a)
            local r = Piece()
            r:SetSize(EDGE, step)
            r:SetPoint("TOPLEFT", back, "BOTTOMRIGHT", 0, -i * step)
            Grad(r, "HORIZONTAL", GR, GG, GB, a, 0)
        end
        local ruleL = Piece("BORDER")
        ruleL:SetSize(SOFT_L, 1)
        ruleL:SetPoint("TOPRIGHT", panel, "TOPLEFT")
        Grad(ruleL, "HORIZONTAL", GOLD[1], GOLD[2], GOLD[3], 0, 0.95)
        local ruleR = Piece("BORDER")
        ruleR:SetSize(EDGE, 1)
        ruleR:SetPoint("TOPLEFT", rule, "TOPRIGHT")
        Grad(ruleR, "HORIZONTAL", GOLD[1], GOLD[2], GOLD[3], 0.95, 0)
    end
    -- (the log's light, One log's "light": the world map log's own sweep (Media/World/WorldSweep.tga) in the zone's
    -- colour, over the glass and under the words; the part over the right's fade fades with it. Laid in Light.)
    light = panel:CreateTexture(nil, "BACKGROUND", nil, 4)
    light:SetTexture(ns.MEDIA .. "World\\WorldSweep")
    light:SetPoint("TOPLEFT", back, "TOPLEFT")
    light:SetPoint("BOTTOMRIGHT", back, "BOTTOMRIGHT")
    light:Hide()
    lightR = panel:CreateTexture(nil, "BACKGROUND", nil, 4)
    lightR:SetTexture(ns.MEDIA .. "World\\WorldSweep")
    lightR:SetPoint("TOPLEFT", back, "TOPRIGHT")
    lightR:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT")
    lightR:Hide()
    body = CreateFrame("Frame", nil, panel)
    body:SetAllPoints()
    -- (under the pointer: the log's own soft band, a warm light fading in at the left and out to the right, faint
    -- (WorldPanel.lua SoftBand, 0.08). It was a gold block with hard ends. The user, 28 Nov: "hoverglow look inconsistent with the log. (hard edges left and right on the hover), too harsh in general. Text lights up too much and hoverglow too strong.")
    do
        local parts, c, a = {}, { 1, 0.93, 0.78 }, 0.08
        local function Piece(from, to, a1, a2)
            local tx = body:CreateTexture(nil, "BACKGROUND")
            tx:SetTexture("Interface\\Buttons\\WHITE8X8")
            local c1 = CreateColor and CreateColor(c[1], c[2], c[3], a1)
            local c2 = CreateColor and CreateColor(c[1], c[2], c[3], a2)
            if not (c1 and tx.SetGradient and pcall(tx.SetGradient, tx, "HORIZONTAL", c1, c2)) then tx:SetVertexColor(c[1], c[2], c[3], (a1 + a2) / 2) end
            tx.from, tx.to = from, to
            tx:Hide()
            parts[#parts + 1] = tx
        end
        Piece(0, 0.1, 0, a)
        Piece(0.1, 0.55, a, a)
        Piece(0.55, 1, a, 0)
        mark = {}
        function mark:Lay(top, bottom)
            local w = W - 2 * (PAD - 6)
            for _, tx in ipairs(parts) do
                tx:ClearAllPoints()
                tx:SetPoint("TOPLEFT", body, "TOPLEFT", PAD - 6 + w * tx.from, -top)
                tx:SetPoint("BOTTOMRIGHT", body, "TOPLEFT", PAD - 6 + w * tx.to, -bottom)
            end
        end
        function mark:Show() for _, tx in ipairs(parts) do tx:Show() end end
        function mark:Hide() for _, tx in ipairs(parts) do tx:Hide() end end
    end

    -- while the pointer is on the panel: which name it is over, and a second look that it has not left
    -- (the panel changes size under the pointer, and a leave can go unsaid). Twenty times a second, only then.
    watch = CreateFrame("Frame", nil, panel)
    watch:Hide()
    local since = 0
    watch:SetScript("OnUpdate", function(_, e)
        since = since + e
        if since < 0.05 then return end
        since = 0
        if panel.IsMouseOver and not panel:IsMouseOver() then
            -- (on the tracker it is together with: still open, what lit here goes out, the tracker lights its own)
            if ns.OneLogPairOver and ns.OneLogPairOver() then
                if litId ~= nil then SetLit(nil) end
                if markId then markId = nil PlaceMark() end
                if not pairOff then pairOff = true pcall(ns.TrackerPanelHover or error, nil) end
                return
            end
            -- (the tracker it hangs on just changed and moved it: a moment's wait, the pointer may be where it was)
            if ns.OneLogJustMoved and ns.OneLogJustMoved() then return end
            pairOff = nil
            Leave()
            return
        end
        pairOff = nil
        local under = Under()
        if listOpen then
            local id = type(under) == "number" and under or nil
            if id ~= markId then
                markId = id
                PlaceMark()
                -- (pointing at a quest lights its ground on the map, as in the log and the tracker)
                if One() and ns.HoverQuestGlow then pcall(ns.HoverQuestGlow, id) end
            end
        end
        -- (the quest pointed at, a name in the list or the panel's own title: the tracker lights its row as its own
        -- hover does. The user, 28 Nov: "When hovering a title in the panel, the trackers own styled hoverhighlight should trigger on the relevant quest, shown in the tracker, when hovered on the panel")
        if One() and ns.TrackerPanelHover then
            local q = (listOpen and markId) or (under == "title" and ns.ToldLead() and ns.ToldLead().id) or nil
            pcall(ns.TrackerPanelHover, q)
        end
        -- (a link under the pointer lights, as the log's links do, the list unfolded or not; off it, it lets go. The
        -- user, 28 Nov: "hover gets stuck", then "Unfolded, no hover on quests page in the log")
        if One() then
            local link = false
            for _, sp in ipairs(spans) do if sp[3] == under and sp.link then link = true end end
            local id = link and under or nil
            if id ~= litId then SetLit(id) end
        end
    end)

    -- A plain drag moves it (2026-11-15): it was Ctrl and drag, which nothing on the panel says, and the panel
    -- is on from the first login ("How do players know how to move the astold", the user on a clean install).
    -- The button held and the pointer moved a few pixels: a drag, and the click that would have opened or
    -- folded it does nothing. Ctrl and drag still moves it at once.
    local moving
    local grab = CreateFrame("Frame", nil, panel)
    grab:Hide()
    grab:SetScript("OnUpdate", function(self)
        if moving or not (IsMouseButtonDown and IsMouseButtonDown("LeftButton")) then self:Hide() return end
        local x, y = GetCursorPosition()
        if math.abs(x - self.x) + math.abs(y - self.y) > 8 then
            self:Hide()
            if InCombatLockdown and InCombatLockdown() then return end
            moving = true
            if ns.OneLogDockDrag then pcall(ns.OneLogDockDrag, "panel") end   -- (OneLog.lua: docking)
            panel:StartMoving()
        end
    end)
    panel:SetScript("OnMouseDown", function(self, button)
        if button ~= "LeftButton" or (InCombatLockdown and InCombatLockdown()) then return end
        if IsControlKeyDown and IsControlKeyDown() then
            moving = true
            if ns.OneLogDockDrag then pcall(ns.OneLogDockDrag, "panel") end
            self:StartMoving()
            return
        end
        grab.x, grab.y = GetCursorPosition()
        grab:Show()
    end)
    panel:SetScript("OnMouseUp", function(self, button)
        grab:Hide()
        if moving then
            moving = nil
            self:StopMovingOrSizing()
            -- (kept by its top right corner, so it grows downward from where it was put)
            local r, t = self:GetRight(), self:GetTop()
            if r and t then
                -- (its own measure is the screen's divided by its size: kept in the screen's)
                local s = self:GetScale() or 1
                Cfg().panelAt = { r * s, t * s }
                if self.SetUserPlaced then pcall(self.SetUserPlaced, self, false) end
                -- (let go against the tracker's side: they join, OneLog.lua; it places both)
                if ns.OneLogDockDrop then pcall(ns.OneLogDockDrop, "panel") end
                Place()
                -- (folded, it stays folded, dragged off the tracker or onto it: apart it no longer vanishes, 7 Dec)
            end
            return
        end
        local under = Under()
        -- (folded, its title line alone, with the tracker or apart: a click opens it, a right-click is its menu)
        if Shut() then
            if button == "RightButton" then Menu() elseif button == "LeftButton" then ns.ToldPanelShut(false) end
            return
        end
        if button == "RightButton" then
            -- (what is said for a while, a slip, the closing words, a retelling, a page read back: it ends)
            -- (on a quest named in it, the level-up slip's: that quest's menu, the slip stays; anywhere else it ends, a
            -- step back as elsewhere. The user, 29 Nov: "right click to closing the slip is maybe bad. Intuition could be
            -- to rightclick > open details. but then its gone")
            if say and type(under) == "number" and ns.QuillMenu then
                local id = under
                local items = { { "open quest in the log", function() if ns.OpenQuest then pcall(ns.OpenQuest, id) end end } }
                if ns.FindQuestOnMap then items[#items + 1] = { "find on map", function() pcall(ns.FindQuestOnMap, id) end } end
                if ns.TrackedQuests and ns.WorldLog and ns.WorldLog.ToggleTrack and GetQuestLogIndexByID
                    and (GetQuestLogIndexByID(id) or 0) > 0 then
                    local on = ns.TrackedQuests()[id]
                    items[#items + 1] = { on and "stop tracking" or "track", function() pcall(ns.WorldLog.ToggleTrack, id) end }
                end
                ns.QuillMenu(items)
                return
            end
            if say then ns.ToldPanelSayEnd() return end
            -- (on a name in the list: hold that quest until it is handed in)
            if listOpen and type(under) == "number" then Pick(under, true) return end
            -- (the menu on the quest's name or the panel's head; anywhere else a step back, as in the log: the list
            -- folds, or details kept open by a click fold. The user, 28 Nov: "the menu only on quest title header or frame
            -- header".)
            if under == "title" or AtHead() then Menu() return end
            if listOpen then
                listOpen, markId = nil, nil
                Show(nil, true)
            elseif pinned then
                pinned = nil
                Show(nil, true)
            end
            return
        end
        if button ~= "LeftButton" then return end
        -- (something is being said for a while: a click ends it, and the quest that leads is back. Where what
        -- is said has somewhere to go, the click goes there: One log's turned in page opens the log.)
        if say then
            ns.ToldPanelSayClick(under)
            return
        end
        local it = ns.ToldLead()
        if not it then return end
        if IsShiftKeyDown and IsShiftKeyDown() then
            -- (One log: as the log and the game's own log do it, tracked, or a link while the chat box is open; the
            -- quest under the pointer, a name in the list too. The user, 28 Nov: "Shift clicking should track the quest
            -- hovered")
            local id = (One() and type(under) == "number") and under or it.id
            -- (the panel's own quest only from its own part of the panel: not from the list's open space or the line
            -- under it. The user, 29 Nov: "Its an open space in the panel, but its so far away from that quest, that it
            -- doesnt feel right. Keep it to the area of the picked quest")
            if One() and id == it.id and not OnLead() then return end
            local chat = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
            if One() and not chat and ns.WorldLog and ns.WorldLog.ToggleTrack then
                pcall(ns.WorldLog.ToggleTrack, id)
                return
            end
            local link = GetQuestLink and GetQuestLink(id)
            if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
            return
        end
        -- (One log's one row for what came before: its steps are read back here a page each, or the log opens at
        -- this quest. OneLog.lua.)
        if under == "page" then
            -- (One log: the log grows out of the panel, OneLog.lua; else it opens as before)
            local ok, grew = pcall(ns.OneLogGrow or error, it.id)
            if not (ok and grew) and ns.OpenQuest then pcall(ns.OpenQuest, it.id) end
            return
        end
        if under == "log" then
            if ns.OneLogBefore then pcall(ns.OneLogBefore, it.id) end
            return
        end
        -- (on "before this": what came before unfolds or folds, the details stay as they are)
        -- (the line of the others there: the list unfolds, they come first in it)
        if under == "also" then
            -- (the list's head: folded, it opens; open, it folds again)
            if listOpen then
                listOpen, markId = nil, nil
                if One() and ns.HoverQuestGlow then pcall(ns.HoverQuestGlow, nil) end
                Show(nil, true)
            else
                OpenList()
            end
            return
        end
        if under == "before" and not listOpen then
            beforeOpen = beforeOpen ~= it.id and it.id or nil
            Show(nil, true)
            return
        end
        if listOpen then
            -- (a name: that quest; anywhere else: the list folds, nothing changed)
            if type(under) == "number" then
                Pick(under)
            else
                listOpen, markId = nil, nil
                Show(nil, true)
            end
            return
        end
        -- (on the quest itself: its details stay open after the pointer leaves, or fold again. A quest that came by
        -- itself is picked by the click too, as from the list: the user, 2026-11-27, "Picked only shows if i switch
        -- to another quest and back, not if i leftclick a quest that showed there by itself".)
        -- (a picked quest clicked again lets go: the panel follows where you are again. The user, 27 Nov: "a quest you
        -- click to pick, clicking it again doesnt \"un-pick\" it")
        -- (One log, 1 Dec: left on a name reads the quest one size up, as a tracker's title turns the panel to it and a
        -- line of the log opens its page. So the panel's name opens the quest's page in the log; picking and letting go
        -- stay on a click on the quest's words under it, below. The user, to "Should a click on the panel's title open
        -- the quest's page, with picking and letting go moved to a click on the quest's words under it?": "Yes, for
        -- sure!")
        if One() and under == "title" then
            local ok, grew = pcall(ns.OneLogGrow or error, it.id)
            if not (ok and grew) and ns.OpenQuest then pcall(ns.OpenQuest, it.id) end
            return
        end
        local how = ns.ToldLeadHow and ns.ToldLeadHow(it.id)
        if how == "picked" and ns.ToldUnpick then
            pinned = nil
            ns.ToldUnpick()
            Show(nil, true)
            return
        end
        if how == "follows" then ns.ToldSetLead(it.id) end
        pinned = (not pinned) or nil
        Show(nil, true)
    end)
    panel:EnableMouseWheel(true)
    panel:SetScript("OnMouseWheel", function(_, d) ns.ToldPanelWheel(d) end)
    panel:SetScript("OnEnter", function()
        Enter()
        -- (the panel has no tooltip of its own: its hints were written into whichever tooltip stood open, "(Hold
        -- Shift)" on a player's. The user, 2026-11-15. Its controls are on the settings page.)
    end)
    -- (the sign at the title's end: ns.ToldPanelSign. The pointer on it is still on the panel)
    do
        local b = CreateFrame("Button", nil, panel)
        b:SetSize(18, 16)
        b:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -EDGE - 2, -PAD + 1)
        b:SetFrameLevel(panel:GetFrameLevel() + 3)   -- (our own: the panel's small button, over its words)
        b.art = b:CreateTexture(nil, "OVERLAY")
        b.art:SetPoint("CENTER")
        b:SetScript("OnEnter", function(self)
            self.art:SetVertexColor(1, 0.82, 0, 1)
            if not hover then Enter() end
        end)
        b:SetScript("OnLeave", function(self)
            self.art:SetVertexColor(0.78, 0.60, 0.32, 0.95)
            if panel:IsMouseOver() then return end
            local f = panel:GetScript("OnLeave")
            if f then f(panel) end
        end)
        b:SetScript("OnClick", function() ns.ToldPanelShut(not Shut()) end)
        b:Hide()
        panel.shutSign = b
    end
    panel:SetScript("OnLeave", function()
        if panel.shutSign and panel.shutSign:IsShown() and panel.shutSign:IsMouseOver() then return end
        -- (the steps of a page read back, OneLog.lua's small buttons at the title's right: still on the panel)
        if ns.OneLogStepsOver and ns.OneLogStepsOver() then return end
        -- (One log: together with the tracker it is one panel, the pointer on the tracker is still here;
        -- the watch lets go when it leaves both. OneLog.lua. The user, 29 Nov: "moving the mouse down to hover
        -- something on the tracker folds it back. This feels wrong, as when attached, its the same panel")
        if ns.OneLogPairOver and ns.OneLogPairOver() then return end
        -- (moved out from under a still pointer by the tracker it hangs on: the watch waits a moment, then decides)
        if ns.OneLogJustMoved and ns.OneLogJustMoved() then return end
        Leave()
    end)
    panel:Hide()
end

-- What happened (from AsTold.lua) -----------------------------------------------------------------------------

function ns.ToldPanelEvent(kind, id, leadChanged)
    if not WaymarkDB then return end
    if kind == "fight" then
        fighting = true
        if listOpen then
            listOpen, markId = nil, nil
            Show(nil, true)
        end
        if panel and panel:IsShown() and Aside() then PanelAlpha(0.06) end
        return
    elseif kind == "calm" then
        fighting = nil
        Show()
        return
    end
    -- (a click keeps one quest's details open: another quest leading lets go of it)
    if leadChanged then pinned = nil end
    if kind == "taken" then
        hidden = nil
        pinned = nil
        -- (a new quest: whatever was being said makes way for it; the giver's closing words stay their time, the new
        -- quest under them, as a quest is often taken right after one is handed in. The user, 29 Nov: "Turn-ins panel
        -- page close when picking up a new quest ... Let it stay abit longer, so one has time to start running, see
        -- it, and catch it with a hover. Right click closes it")
        if not (say and say.stays) then say = nil end
        OpenFor(OPEN_FOR)
    elseif kind == "warn" and id then
        -- (you have come to the ground of a quest whose giver warned you: AsTold.lua)
        warnId, warnUntil = id, GetTime() + WARN_FOR
        if C_Timer and C_Timer.After then
            local mine = warnUntil
            C_Timer.After(WARN_FOR + 0.1, function()
                if warnUntil == mine then Show(nil, true) end
            end)
        end
    end
    -- (the Lab's pieces hear of everything too: a chain's closing words at a hand-in. No build has them.)
    if ns.ToldPanelHeard then pcall(ns.ToldPanelHeard, kind, id, leadChanged) end
    -- (the same quest leads: what changed is small, a count or the "more quests here" line. The words that stay
    -- stand still.)
    Show(nil, not leadChanged)
end

function ns.ToldPanelToggle()
    local c = Cfg()
    if Shut() then
        ns.ToldPanelOpen()
        print("|cffc8a86eWaymark|r: The As told panel is shown.")
        return
    end
    if hidden then
        hidden = nil
    else
        c.panel = not (c.panel ~= false)
    end
    Show()
    -- (with no quest to show the panel stays unseen: say so, and no more than we know)
    local empty = (c.panel ~= false) and not (ns.ToldLead and ns.ToldLead())
    print("|cffc8a86eWaymark|r: " .. (empty and "The As told panel is on. It shows when you have a quest with directions."
          or (c.panel ~= false) and "The As told panel is shown." or "The As told panel is hidden."))
end

-- Something said for a while in place of the quest that leads, in the panel's own letters (the Lab's pieces: a
-- chain's closing words, the story so far on a flight). fn(Row) lays its rows with the panel's Row(text, size,
-- colour, indent, gap, id, side, sideColour, maxLines); a click on the panel, a quest taken or the time ends it.
-- seconds nil: stop saying. The colours, for the caller: ns.ToldPanelInk. Under the pointer it stays, and a few
-- seconds after (the user, 2026-11-24: a telling that went back to the held quest while being read). click: where
-- a click on it goes, after it is ended (it is told which row was under the pointer). wheel: what a notch of the
-- wheel does while it is said.
ns.ToldPanelInk = { text = TEXT, soft = SOFT, faint = FAINT, way = WAY, gold = GOLD, ask = ASK, link = LINK, linkLit = LINK_LIT }
-- A quest's title in what the panel tells back (the story so far, the retelling, a step read back, a turn-in's closing
-- words): text, size, colour. With One log's "row", in its own case in the game's title gold, the log's, never its
-- level's colour; else in grey capitals as it shipped. The user, 28 Nov, of the retelling: "Quest title in \"tell back
-- the chain\" still grey. Make it gold like titles color, no level color on title in story so far".
local TITLE_GOLD = { 1, 0.82, 0 }
function ns.ToldPanelTitle(title)
    if One() then return title or "", 13, TITLE_GOLD end
    return (title or ""):upper(), 10, SOFT
end
-- over: what ends the telling behind it, when a right-click ends what is said (a retelling, pages read back).
function ns.ToldPanelSay(fn, seconds, click, wheel, keep, over)
    if not (fn and seconds) then
        if say then say = nil Show(nil, true) end
        return
    end
    local mine = { fn = fn, till = GetTime() + seconds, click = click, wheel = wheel, keep = keep, over = over }
    say = mine
    Show()
    if C_Timer and C_Timer.After then
        local function Over()
            if say ~= mine or mine.held then return end
            if hover then
                mine.till = GetTime() + 3
                C_Timer.After(3.1, Over)
                return
            end
            say = nil
            Show()
        end
        mine.tick = Over
        C_Timer.After(seconds + 0.1, Over)
    end
end
function ns.ToldPanelSaying() return say and true or false end
-- what is being said stays its time when a quest is taken (the giver's closing words: AsToldMore.lua)
function ns.ToldPanelStays() if say then say.stays = true end end
-- Can the giver's warning be read if it is said now? Not while the panel is hidden for now, saying something
-- else, or in a fight (where it stays as it is, or is faded out). AsTold.lua asks before it uses the warning up.
function ns.ToldPanelCanWarn()
    local c = Cfg()
    if not (c.on and c.panel ~= false) or hidden or say or fighting or Shut() then return false end
    return true
end

-- /told story: the details, kept open (the chain's earlier steps are in them)
function ns.ToldPanelStory()
    pinned = true
    hidden = nil
    Show()
end

-- (for the test outside the game: what the panel reads now, and "rest", "open" or "list")
function ns.ToldPanelLines()
    local out, sides, more, indents = {}, {}, {}, {}
    local rows, mode = Rows()
    for _, r in ipairs(rows) do
        out[#out + 1] = r[1] sides[#sides + 1] = r[7] or "" more[#more + 1] = r[11] or "" indents[#indents + 1] = r[4] or 0
    end
    return out, mode, sides, more, indents
end

local _, ns = ...

-- As told, the pass of 2026-11-24 (out of the Lab with One log on 2026-12-07, slice 2; Forever only, Era leaves it
-- out. On only where One log is, ns.OneLog: with the classic quest log As told acts as it shipped).
-- The user, that night: "Consider any futher improvements to the presentation, how it can be used, and how we
-- tell wow's stories in it. the \"no-pin\" questing would take a GREAT step, if we actually managed to mark
-- directions and areas on the map, that are good marks, every single time. Also do a pass on just the general
-- control and presentation of the panel", and going to bed: "IF, you think of a new twists, a new idea, or a
-- better version of one while you are working. Just make it, and let me test it tomorrow morning!"
-- Every piece is fixed on as the user plays them, but umber (off): their switches went with the move out of the Lab
-- ("dont make every small change into a switch please"). The mark after a picked or held quest takes its shape from
-- ns.db.onelog.leadShape (the bench's, no settings row; nil is the star: AsToldPanel.lua).
--
--   marks    the leading quest's map marks go round its real ground, named in the giver's words (AsTold.lua)
--   range    and a quest whose giver named no place gets its ground pencilled too, named by what lives there
--   name     the name before the land: on land you have not uncovered a told place is its pencilled name alone,
--            no ring; the land draws in when you get there, and the ring with it (AsTold.lua, Collect and Draw)
--   ground   the quest whose ground you stand on leads the panel (AsTold.lua, Arrive)
--   nearest  the quest whose ground is nearest leads, not the newest taken (AsTold.lua, NearestLead)
--   done     a finished quest says who to go back to, at rest too (AsToldPanel.lua, Main)
--   closing  the giver's closing words stay on the panel for a while after a turn-in: the game's own log throws
--            them away, and they are often the best line of the quest
--   wing     on a flight the story so far passes by in the panel, a telling at a time: the chain's earlier
--            steps with what was said at each turn-in, then the quest you are on. For a quest with no chain
--            behind it, the giver's whole telling, a few sentences at a time (the flavour the story leaves out).
--            The user on Told on the wing: "Maybe not just flightpaths either? A recap that walks the story
--            abit", so /toldmore back tells it back anywhere.
--   rim      a written place name gets the painter's pale rim, darker letters and a size up (AsTold.lua, Rim)
--   umber    and its letters in a dark brown nearer the painter's ink, not graphite (off, fixed)
-- The dev commands (/toldmore back | stop | warn | show | last) are in the Lab: Lab/OneLogPartsDev.lua.

local FIXED = { marks = true, range = true, name = true, ground = true, nearest = true, done = true, closing = true, wing = true,
                rim = true, umber = false, leadmark = true }
local CLOSE_FOR = 20   -- (14 till 29 Nov: a quest taken right after cut it short, and the user wanted time to run and see it)

-- (what is on, read only: no Lab table now. leadShape: One log's, ns.db.onelog.leadShape, nil the star)
function ns.ToldMoreCfg()
    local c = { on = ns.OneLog and ns.OneLog() and true or false }
    for k, v in pairs(FIXED) do c[k] = v end
    local o = ns.OneLogCfg and ns.OneLogCfg()
    c.leadShape = o and o.leadShape or "Star"
    return c
end

-- (the switches for marks on the map are quest marks' own, on its bench tab: where its file is (ns.ToldMapOn, the Lab's
-- Quest marks) these three follow it, as before the move. The user, 27 Nov: "Still some overlap in the questmark system.
-- Three different configurations of astold and told marks on/off, giving three different mark results on the map")
local MARKS = { marks = true, range = true, name = true }
function ns.ToldMore(key)
    if not WaymarkDB then return false end
    if MARKS[key] and ns.ToldMapOn then return true end
    if not (ns.OneLog and ns.OneLog()) then return false end
    return FIXED[key] == true
end

-- the first sentences of a text, up to about max letters (two at least where they are short)
local function Lead(text, max)
    local out, n = "", 0
    for _, s in ipairs(ns.ToldSentences and ns.ToldSentences(text) or { text }) do
        if n > 0 and #out + #s > max then break end
        out = (n > 0 and (out .. " ") or "") .. s
        n = n + 1
    end
    return out
end

-- The giver's closing words --------------------------------------------------------------------------------
local function Closing(id)
    local q = ns.ToldQuest and ns.ToldQuest(id)
    if not (q and q.last and q.last ~= "" and ns.ToldPanelSay) then return end
    local ink = ns.ToldPanelInk
    local text = Lead(q.last, 230)
    if text == "" then return end
    local ahead, step = nil, nil
    if ns.ToldAhead then ahead, step = ns.ToldAhead(id) end
    local foot = q.who and q.who:upper() or nil
    if ahead == 0 and step and step > 1 then
        foot = (foot and (foot .. "\n") or "") .. "THE LAST STEP OF A CHAIN"
        if ns.PencilSound then ns.PencilSound() end
    end
    -- (OneLog.lua: a click on the turned in page opens the log at this quest, where it is kept. The user,
    -- 2026-11-24: "Maybe hovering/clicking when astold is on turned in page should show \"the story so far\"?
    -- Now it just jumps to whatever quest is originally held there.")
    local door = ns.OneLog and ns.OneLog("door") and ns.OneLogOpen
    ns.ToldPanelSay(function(Row)
        local t, size, colour = ns.ToldPanelTitle(q.title)
        Row(t, size, colour, 0, 0, nil, "turned in", ink.gold)
        Row(text, 12, ink.text, 0, 3)
        -- (who gave it and where in its chain on rows of the whole width, the link on its own row under them: beside
        -- the link they had half the width and ran three lines high. The user, 29 Nov: "\"last step of a chain\" on a
        -- turn-in slide ... runs 3 lines high". The words stay the details' own, one thing said one way.)
        if foot then Row(foot, 10, ink.faint, 0, 8) end
        if door then Row(" ", 10, ink.faint, 0, foot and 2 or 8, "story", "the story so far, in the log", ink.gold) end
    end, CLOSE_FOR, door and function(under) if under == "story" then ns.OneLogOpen(id) end end or nil)
    -- (a quest taken now does not end them: AsToldPanel.lua's "taken")
    if ns.ToldPanelStays then ns.ToldPanelStays() end
    -- (a click on the words holds them; on "the story so far" the chain opens in the log, its story so far. The
    -- user, 28 Nov: "Closing words. Clicking it should hold or \"pick\" it ... clicking \"the story so far\" links
    -- to that questchains \"story so far\" in the log")
end

function ns.ToldPanelHeard(kind, id)
    if kind == "done" and id and ns.ToldMore("closing") then Closing(id) end
    -- (the pencil's sound, where one was kept and its switch is on: Lab/Sounds.lua)
    if kind == "warn" and ns.PencilSound then ns.PencilSound() end
end

-- The story so far -----------------------------------------------------------------------------------------
-- beats: { title, text, last (said at the turn-in) }
local function Beats(id)
    local out = {}
    local q = ns.ToldQuest and ns.ToldQuest(id)
    if not (q and ns.ToldRestText) then return out end
    local before = ns.ToldBefore and ns.ToldBefore(id) or {}     -- (the nearest first)
    for i = #before, 1, -1 do
        local b = ns.ToldQuest(before[i])
        if b then
            local text = ns.ToldRestText(before[i], b)
            if text and text ~= "" then out[#out + 1] = { title = b.title, text = text } end
            if b.last and b.last ~= "" then out[#out + 1] = { title = b.title, text = Lead(b.last, 230), last = true } end
        end
    end
    if #out > 0 then
        local text = ns.ToldRestText(id, q)
        if text and text ~= "" then out[#out + 1] = { title = q.title, text = text } end
        return out
    end
    -- (no chain behind it: the giver's story and flavour, a few sentences at a time, without the ask and the
    -- way. Only when there is flavour the panel leaves out at rest: otherwise it would say the same again.)
    local rest = ns.ToldRestText(id, q) or ""
    local labelled = ns.ToldLabelled and ns.ToldLabelled(id, q.text) or {}
    local flavour = false
    for _, e in ipairs(labelled) do
        if e[2] == "F" then flavour = true break end
    end
    if not flavour then return out end
    local chunk
    for _, e in ipairs(labelled) do
        if e[2] == "S" or e[2] == "F" then
            if chunk and #chunk + #e[1] > 210 then
                out[#out + 1] = { title = q.title, text = chunk }
                chunk = nil
            end
            chunk = chunk and (chunk .. " " .. e[1]) or e[1]
        end
    end
    if chunk then out[#out + 1] = { title = q.title, text = chunk } end
    if #out == 1 and out[1].text == rest then return {} end
    return out
end
ns.ToldStoryBeats = Beats

local walk   -- { beats, i, gen, reading, cx, cy, again }
local Step
-- Held by a click, or the wheel turned on it, the telling becomes the story so far to read: no more turning of its own,
-- the wheel turns its pages (a notch up the page before, a notch down the next, past the last the first again, as the
-- panel's own story so far), a right-click ends it. The user, 29 Nov: "Clicking to hold it should put it into the story so
-- far mode, where one can scroll it, yeah?"
local function Wheel(d)
    local w = walk
    if not w then return end
    w.reading = true
    local i = w.i + ((d or 0) > 0 and -1 or 1)
    if i < 1 then return end
    if i > #w.beats then i = 1 end
    w.i = i - 1
    Step()
end
Step = function()
    local w = walk
    if not w then return end
    w.i = w.i + 1
    w.gen = (w.gen or 0) + 1
    local gen = w.gen
    local b = w.beats[w.i]
    if not b then
        walk = nil
        if ns.ToldPanelSay then ns.ToldPanelSay(nil) end
        return
    end
    local ink = ns.ToldPanelInk
    local n, total = w.i, #w.beats
    -- (where the pointer is as this page comes: it has to move onto the panel to keep it)
    -- (the same page again for a reader: the first page's place kept, so a reader who has stopped moving keeps it)
    if w.again then w.again = nil elseif GetCursorPosition then w.cx, w.cy = GetCursorPosition() end
    local seconds = math.max(6, math.min(16, 4 + #b.text * 0.06))
    -- (the next part's clock is set before this one is said: it must run out before the panel's own does; read with
    -- the wheel, no clock: the pages turn by hand)
    if not w.reading and C_Timer and C_Timer.After then
        C_Timer.After(seconds, function()
            if walk ~= w or w.gen ~= gen or w.reading then return end
            -- (a right-click on the panel ended what was being said: the telling stops there)
            if ns.ToldPanelSaying and not ns.ToldPanelSaying() then walk = nil return end
            -- (held by a click: the story so far to read, the wheel its pages, Wheel above)
            if ns.ToldPanelHeld and ns.ToldPanelHeld() then w.reading = true return end
            -- (under a pointer that was moved onto it, the part being read stays: the next comes once the pointer has
            -- left. A pointer resting where it was when the page came, on a flight, is no reader: the telling goes on.
            -- The user, 29 Nov: "Went to \"a story so far\" on the flightpath, but didnt scroll past the first slide")
            local reading = false
            if ns.ToldPanelUnder and ns.ToldPanelUnder() and GetCursorPosition then
                local x, y = GetCursorPosition()
                reading = not (w.cx and math.abs(x - w.cx) < 2 and math.abs(y - w.cy) < 2)
            end
            if reading and w.i < #w.beats then
                w.i = w.i - 1
                w.again = true
            end
            Step()
        end)
    end
    ns.ToldPanelSay(function(Row)
        Row("THE STORY SO FAR", 10, ink.gold, 0, 0, nil, total > 1 and (n .. " of " .. total) or nil, ink.faint)
        local t, size, colour = ns.ToldPanelTitle(b.title)
        Row(t, size, colour, 0, 6, nil, b.last and "turned in" or nil, ink.faint)
        Row(b.text, 12, b.last and ink.way or ink.text, 0, 3)
    end, seconds + 0.6, nil, Wheel, nil, function() walk = nil end)
    -- (read by hand: the page stays until the wheel turns it or a right-click ends it)
    if w.reading and ns.ToldPanelHold then ns.ToldPanelHold(true) end
end

-- tell the story so far of a quest (the one that leads, when none is named). Returns how many beats it has.
function ns.ToldTellBack(id)
    local it = ns.ToldLead and ns.ToldLead()
    id = id or (it and it.id)
    if not (id and ns.ToldPanelSay) then return 0 end
    local beats = Beats(id)
    if #beats == 0 then return 0 end
    walk = { beats = beats, i = 0 }
    Step()
    return #beats
end
function ns.ToldTellStop()
    if walk then
        walk = nil
        if ns.ToldPanelSay then ns.ToldPanelSay(nil) end
    end
end

-- on a flight: a second after the game takes the reins (a fear or a cart does not count: only a taxi)
local air = CreateFrame("Frame")
air:RegisterEvent("PLAYER_CONTROL_LOST")
air:RegisterEvent("PLAYER_CONTROL_GAINED")
local flying
air:SetScript("OnEvent", function(_, event)
    if not WaymarkDB then return end
    if event == "PLAYER_CONTROL_LOST" then
        if not (C_Timer and C_Timer.After) then return end
        C_Timer.After(1.5, function()
            if flying or not (UnitOnTaxi and UnitOnTaxi("player")) then return end
            if not ns.ToldMore("wing") then return end
            local c = ns.ToldCfg and ns.ToldCfg()
            if not (c and c.on and c.panel ~= false) then return end
            flying = true
            pcall(ns.ToldTellBack)
        end)
    else
        if flying then
            flying = nil
            pcall(ns.ToldTellStop)
        end
    end
end)

-- (the closing words of the quest turned in last, said again: for looking at it without a turn-in)
function ns.ToldClosingAgain()
    local best, at
    local book = WaymarkCharDB and WaymarkCharDB.told and WaymarkCharDB.told.quests or {}
    for id, q in pairs(book) do
        if q.done and q.last and q.last ~= "" and (not at or q.done > at) then best, at = id, q.done end
    end
    if best then Closing(best) return true end
    return false
end

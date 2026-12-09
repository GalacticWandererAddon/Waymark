local _, ns = ...

-- A quest's page in the world map's log, three small things (out of the Lab with One log on 2026-12-07, slice 2;
-- Forever only, Era leaves it out. On only where One log is (ns.OneLog): with the classic quest log the page is as
-- it shipped. The three hooks are in WorldPanel.lua's PageLines, each asking ns.QuestPageMore).
-- The user, 2026-11-24, on "Asked, at it, done": "Love it! Good for the log!"; on the deed's tally strokes: "I
-- see the vision in the log, COOL"; and before, on a turned-in quest's page having no text: "i also like filling
-- the hole that turned in quests dont have their quest info there."
--
--   tally    a count is drawn as tally strokes, four and a slash, in place of "3/10": a stroke is added when one
--            counts, and no number flips. The whole is said once, small: "of 10". A count over thirty, or of
--            one, stays as the game writes it.
--   kept     a quest you have turned in keeps its Description: the giver's words, from what As told kept of
--            your own telling, else from the quest's words (QuestWords.lua).
--   tenses   under the Description, where they were caught: what the giver said when you came back before it
--            was done (the Lab's recorder keeps it), and, once turned in, what they said at the turn-in (As told
--            keeps it, the recorder too). The game's own log throws both away. (Without the Lab's recorder,
--            Lab/QuestRecord.lua, only what As told kept.)
--
-- All three are fixed on, as the user plays them (their switches in the Lab's questpage table went with the move:
-- "dont make every small change into a switch please").

local function On()
    return ns.OneLog and ns.OneLog() and true or false
end
-- (what is on, read only: no Lab table now)
function ns.QuestPageCfg() return { on = On(), tally = true, kept = true, tenses = true } end

-- Tally strokes ------------------------------------------------------------------------------------------------
local SHEET = (ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")) .. "Tally"
-- (a cell's side. Its ink is 22 of the sheet's 32 rows: at 18 the strokes stand 12 high beside capitals of 8, and lines
-- under each other stay clear. Was 15. The user, 30 Nov, of the sheet mockups/quest-tip/quest-tip-2.jpg: "I agree 18")
local SIZE = 18
local PALE, DIM = { 232, 226, 214 }, { 122, 118, 110 }
local MAX = 30

local function Cell(k, c)
    -- (a picture in a line of text: height, width, no offset, the sheet's size, the cell's edges, its colour)
    return ("|T%s:%d:%d:0:0:256:32:%d:%d:0:32:%d:%d:%d|t"):format(SHEET, SIZE, SIZE, (k - 1) * 32, k * 32, c[1], c[2], c[3])
end
local function Strokes(n, c)
    local out = {}
    for _ = 1, math.floor(n / 5) do out[#out + 1] = Cell(5, c) end
    if n % 5 > 0 then out[#out + 1] = Cell(n % 5, c) end
    return table.concat(out)
end

-- "Kobold Vermin slain: 3/10" (and "3/10 Kobold Vermin slain") as strokes; anything else as it is
local function Tally(text, done)
    if type(text) ~= "string" then return text end
    local what, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)$")
    if not what then have, need, what = text:match("^(%d+)%s*/%s*(%d+)%s+(.+)$") end
    have, need = tonumber(have), tonumber(need)
    if not (what and have and need) or need < 2 or need > MAX or have > need then return text end
    -- (the user, 2026-11-24, on the first look: the strokes read, 'but the "of 6" now looks kinda out of place.
    -- Maybe rewriting the objective and adding the tallys after it.' So the line says how many it asks, as a
    -- ledger does, and the strokes follow: "6 Gnarlpine Ambusher slain  ||".)
    -- (a kill line in the giver's tense where the One log's pencil strikes it: "Slay 6 Gnarlpine Ambusher". 27 Nov)
    local words = ns.OneLogSlay and ns.OneLogSlay(what, need) or (need .. " " .. what)
    if have == 0 then return words end
    -- (strokes where up to ten are asked, a number above: OneLog.lua's one rule, 30 Nov)
    if ns.OneLogCounted then return words .. "  " .. ns.OneLogCounted(have, need, done) end
    return words .. "  " .. Strokes(have, done and DIM or PALE)
end
ns.QuestPageTally = Tally
ns.QuestPageStrokes = Strokes      -- (n, { r, g, b } in 0..255: OneLog.lua's lines in the slip and the tracker)

-- A count as a number in the pencil's hand: the clock's heavier Felipa, a picture a digit, in a line of text as the
-- strokes are and as tall as they are (Media/OneLog/TallyDigits.tga, tools/tally_digits.py, which prints DIGIT: each
-- digit's left and right edge on the 256 x 32 sheet). The user's pick C, 30 Nov: "I agree 18 and C for tally".
local DIGITS = (ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")) .. "TallyDigits"
-- ("/" too, for "6/20" in the map's tooltip: the user, 5 Dec. The sheet is 512 wide since)
local DIGIT = { [0] = { 0, 14 }, [1] = { 25, 33 }, [2] = { 50, 64 }, [3] = { 75, 88 }, [4] = { 100, 115 }, [5] = { 125, 139 }, [6] = { 150, 164 }, [7] = { 175, 188 }, [8] = { 200, 212 }, [9] = { 225, 239 }, ["/"] = { 250, 262 } }
function ns.QuestPageDigits(n, c, dy)
    local out = {}
    for ch in tostring(n):gmatch("[%d/]") do
        local e = DIGIT[tonumber(ch) or ch]
        -- (dy: up by that much, the map's tooltip's smaller line, OneLog.lua's Counted)
        out[#out + 1] = ("|T%s:%d:%d:0:%d:512:32:%d:%d:0:32:%d:%d:%d|t"):format(DIGITS, SIZE, math.floor((e[2] - e[1]) * SIZE / 32 + 0.5), tonumber(dy) or 0, e[1], e[2], c[1], c[2], c[3])
    end
    return table.concat(out)
end

-- The page's questions -----------------------------------------------------------------------------------------
local function TurnedIn(id)
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted then
        local ok, v = pcall(C_QuestLog.IsQuestFlaggedCompleted, id)
        return ok and v and true or false
    end
    if IsQuestFlaggedCompleted then
        local ok, v = pcall(IsQuestFlaggedCompleted, id)
        return ok and v and true or false
    end
    return false
end

-- what = "tally": a (an objective's line), b (it is done) -> the line to show
--        "kept":  a (the quest) -> true when a quest not in your log shows its Description all the same
--        "tenses": a (the quest), b (it is in your log), lines, Head, colour -> lines added under the Description
function ns.QuestPageMore(what, a, b, lines, Head, colour)
    if what == "tally" then
        if not On("tally") then return a end
        return Tally(a, b)
    elseif what == "kept" then
        return On("kept") and TurnedIn(a)
    elseif what == "tenses" then
        if not (On("tenses") and type(lines) == "table" and Head) then return end
        local seen = WaymarkQuestDB and WaymarkQuestDB.seen
        local w = seen and seen.whole and seen.whole[a]
        local told = ns.ToldQuest and ns.ToldQuest(a)
        local Fill = ns.QuestWordsFill or function(s) return s end
        local function Add(head, text)
            if type(text) ~= "string" or text == "" then return end
            lines[#lines + 1] = Head(head)
            lines[#lines + 1] = { text = Fill(text):gsub("%$[Bb]", "\n"), colour = colour, size = 12, wrap = true, indent = 6 }
        end
        -- (your character's own remark on this quest, where one was made: Remarks.lua)
        local remark = ns.ToldRemark and ns.ToldRemark(a)
        if remark then lines[#lines + 1] = { text = "\"" .. remark .. "\"", colour = { 0.80, 0.76, 0.66 }, size = 12, wrap = true, indent = 6 } end
        Add("Before it was done", w and w.prog)
        if not b and TurnedIn(a) then Add("When you turned it in", (told and told.last) or (w and w.done)) end
    end
end

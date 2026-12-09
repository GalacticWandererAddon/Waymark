local _, ns = ...

-- A finished quest in As told changes voice (out of the Lab with One log on 2026-12-07, slice 2; Forever only, Era
-- leaves it out). The user, 2026-11-24, with a shot
-- of the panel saying "Back to Sentinel Shayla Nightbreeze, at Teldrassil." on a finished bounty: "What else
-- could we do on a completed quest in as:told? ... I was thinking like, if the details read something like
-- \"I've slain the furbolg\" / Back to Sentinel...", then: "The way back should be easy, because we should know
-- where we picked the quest up anyways. Most quests return to the giver, and if not, its not really a return.
-- Yeah build it, implement a system for me to rewrite lines or add something to them, so i can do that while i
-- quest."
--
--   The giver's words stand back (dimmed, at rest). Under them one line of YOUR OWN, in your character's hand
--   (the book's hand for what you write, as the remarks), then the way back.
--   Your line, as it comes: made from the game's own words for what was asked, so it is true every time
--     ("Gnarlpine Fang, all fifteen."). It is plain on purpose: a ledger's line until you write a better one.
--   Your line, rewritten (the dev copy only since 7 Dec, the user: "Yes dev only"; ns.DoneLineWrite is still there
--     for /doneline write): right-click the panel, "dev: write my line for this quest". What is written is kept for the
--     quest (WaymarkDB.doneLines[questID], the whole account: a table of its own beside the settings, which no
--     setup, preset or character's settings touch, Setups.lua EXCLUDE), shown from then on, and can be gathered
--     later into lines that ship. An empty line gives the made one back. Until 7 Dec they were kept in the Lab's
--     WaymarkDB.lab.doneline.lines: copied once from there (OneLog.lua's carry; the old table is kept, marked moved).
--   The way back: "Back to <the giver>, <where you took it>." Where a quest is handed to someone else (the quest
--     data's turn-in), "On to <them>.": that is no return. The zone's own name is never given as the place.
--
-- On only where One log is and its remarks are (ns.OneLog("remarks"), ns.db.onelog.remarks: off turns off this line
-- and your own remarks, Remarks.lua). The made line and the own line are both fixed on, as the user plays them.
-- The dev commands (/doneline write | show | list) are in the Lab: Lab/OneLogPartsDev.lua.

local function On() return ns.OneLog and ns.OneLog("remarks") and true or false end

-- the player's own lines, the account's: { [questID] = "words" }
local function Lines()
    if ns.OneLogCfg then ns.OneLogCfg() end   -- (the one-time copy from the Lab's table runs first: OneLog.lua)
    if type(WaymarkDB) ~= "table" then return {} end
    local t = WaymarkDB.doneLines
    if type(t) ~= "table" then
        t = {}
        WaymarkDB.doneLines = t
    end
    return t
end
ns.DoneLineLines = Lines
-- (what is on, read only: no Lab table now. lines: the player's own, as above)
function ns.DoneLineCfg() return { on = On(), made = true, own = true, lines = Lines() } end

-- (Nothing You Could Do at 17, settled 29 Nov after the bench: "Its either Nothing you could do size 17, or kalam 17 for the
-- finished line btw. Kalam more readable, but nothing you could do is fine too, and prettier. I say we go with nothing
-- you could do". Reenie Beanie at 19 was "a tiny bit hard to read")
local function Hand()
    return (ns.MEDIA or "") .. "Fonts\\NothingYouCouldDo.ttf", 17
end
ns.DoneLineHand = Hand
local PENCIL = { 0.80, 0.80, 0.78 }
local NUMBERS = { "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve",
                  "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen", "twenty" }
-- (a quest shown as finished, to look at it: /doneline show, the Lab's ns.DoneLinePretend (Lab/OneLogPartsDev.lua), nil
-- in a build. The panel's lines, OneLog.lua, treat a pretended quest as finished too: else a fetched thing showed in
-- print above the same words in the hand. The user's shot, 27 Nov: "Mature Fel Moss" over "Mature Fel Moss, in hand.")
local function Pretend(id) return ns.DoneLinePretend and ns.DoneLinePretend(id) or false end

local function Count(n) return NUMBERS[n] or tostring(n) end

-- the made line: the game's own words for each thing asked, and how many
local function Made(id)
    -- (the one rule for what a quest asks, AsTold.lua's ns.QuestAsks, 27 Nov)
    local list = ns.QuestAsks and ns.QuestAsks(id)
    if not list then return nil end
    local parts = {}
    for _, o in ipairs(list) do
        local text = type(o.text) == "string" and o.text or ""
        -- (a kill is struck in the giver's tense above it, OneLog.lua: your hand says only the rest. A quest of
        -- kills alone has no made line. The user, 27 Nov: "Strike, in the givers tense ... no own hand, for slay
        -- quests", then of a fetch quest, "One would either strike, or write")
        if ns.OneLogStruck and ns.OneLogStruck(text) then text = "" end
        -- ("Gnarlpine Fang: 15/15", and the other way the game may write it, "15/15 Gnarlpine Fang")
        local what = text:match("^(.-):%s*%d+%s*/%s*%d+$") or text:match("^%d+%s*/%s*%d+%s+(.+)$") or text
        what = what:gsub("^%s+", ""):gsub("%s+$", "")
        local n = tonumber(o.numRequired) or 0
        if what ~= "" then
            if n > 1 then
                parts[#parts + 1] = what .. ", all " .. Count(n) .. "."
            elseif o.type == "item" then
                parts[#parts + 1] = what .. ", in hand."
            else
                parts[#parts + 1] = what:gsub("%.$", "") .. "."
            end
        end
    end
    if #parts == 0 then return nil end
    if #parts > 2 then return "All " .. Count(#parts) .. " of it is done." end
    return table.concat(parts, " ")
end
ns.DoneLineMade = Made

-- the "?" after the way back: the log's own turn-in icon where the client has it (as the log's page and the tracker
-- show it), else the written one. (the pass of 28 Nov, "do they do as i expect", the user: "A fail on the pass would be title having gold in one showing, and not in another. Another fail would be wording the same thing differently.")
local function Mark()
    -- (cut to its glyph where the client has Forever's sheet: no faint line over and under it, WorldPanel.lua)
    local mark = ns.TurninMark and ns.TurninMark(13, 6, 0)
    if mark then return mark end
    if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo("QuestTurnin") then return "|A:QuestTurnin:13:13:6:0|a" end
    return "  |cffffd100?|r"
end

-- the way back
local function Back(id, q)
    local who = q and q.who
    local to
    if ns.QuestEnds then
        local ok, ends = pcall(ns.QuestEnds, id)
        to = ok and type(ends) == "table" and ends.to and ends.to.name or nil
    end
    -- (no "?" in the panel: The user, 28 Nov, of a finished quest's details: "This doubeling of giver and \"back to\" will repeat alot. The \"?\" doesnt fit there either. Remove the \"from\" part when a quest is done". The log's page adds the game's own icon itself.)
    if to and who and to ~= who then return "On to " .. to .. "." end
    who = who or to
    if not who then return nil end
    local where = q and q.where
    if where and q.map and C_Map and C_Map.GetMapInfo then
        local info = C_Map.GetMapInfo(q.map)
        if info and info.name == where then where = nil end     -- (the zone's own name says nothing)
    end
    -- (OneLog.lua: the game's own sign for "hand this in", after the way back. The user, 2026-11-24, on the
    -- pencil against the "?": "does it have to be either or. \"?\" after \"bring x-ting to soand so\" Is an
    -- option maybe.")
    return "Back to " .. who .. (where and (", " .. where) or "") .. "."
end

-- As told's panel asks: is this quest finished, and what is said then? { line, back, font, colour, own }
function ns.ToldDone(id, q)
    if not On() then return nil end
    if not (Pretend(id) or (ns.ToldComplete and ns.ToldComplete(id))) then return nil end
    local own = Lines()[id]
    if own == "" then own = nil end
    local made = not own and Made(id) or nil
    local font, size = Hand()
    return { line = own or made, back = Back(id, q), font = font, size = size, colour = PENCIL, own = own and true or false }
end

local function Redraw()
    if ns.ToldSettingChanged then pcall(ns.ToldSettingChanged) end
end

-- write the line of a quest (finished or not: it is kept for when it is)
local function Write(id, title)
    if not ns.Ask then return end
    ns.Ask({
        text = "Your line for when " .. (title or "this quest") .. " is done",
        sub = "In your own hand, under the giver's words. Leave it empty for the line as it comes.",
        edit = Lines()[id] or Made(id) or "",
        maxLetters = 140,
        ok = "Write it",
        onAccept = function(words)
            words = (words or ""):gsub("^%s+", ""):gsub("%s+$", "")
            Lines()[id] = words ~= "" and words ~= (Made(id) or "") and words or nil
            Redraw()
        end,
    })
end
ns.DoneLineWrite = Write

-- the panel's right-click menu: one row of ours, the book's author's only (ns.BOOK_AUTHOR, DevCommands.lua: the dev
-- copy; a build has none). The user, 7 Dec, of the panel's menu: "\"write my line\" thats dev only?", then "Yes dev
-- only"; their ask of 24 Nov was "a system for me to rewrite lines". Worded as the other author's rows, "dev: " in
-- fainter ink (Dangers.lua's menu). A line a player wrote before this still shows: ns.ToldDone reads it as ever.
function ns.ToldMenuMore(items, it)
    if not (ns.BOOK_AUTHOR and On() and it and it.id) then return end
    local done = ns.ToldComplete and ns.ToldComplete(it.id)
    items[#items + 1] = { "dev: " .. (done and "rewrite my line for this quest" or "write my line for when it is done"), function()
        Write(it.id, it.q and it.q.title)
    end, color = { 0.46, 0.44, 0.40 } }
end

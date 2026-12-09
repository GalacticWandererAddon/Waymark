local _, ns = ...

-- One log (out of the Lab on 2026-12-07; Forever only, Era leaves it out). The tracker, the As told panel and the quest log as one quest at
-- different sizes: the line, the slip, the page. From the joint brainstorm of 2026-11-24 (the Quests, world map
-- and As told sessions; reports/2026-11-24 The quest log, As told and the tracker as one.md), the user's pick
-- from its sheet: "A with F, lets try it." A is the ladder, F "print is theirs, pencil is yours".
-- The user's words behind each part:
--   the door    "Also shot of unfolded in a quest chain. Suddenly quite alot of text for that panel, maybe better
--               is tabs, slides? Or in the questlog, gathered as a chain in a scrolling window?" BEFORE THIS in
--               the panel is one row, and a click on it opens the log at the quest. The slip keeps its pointer
--               (the whole telling of its own quest) and its wheel (your other quests): "does that mean one
--               can't browse astolds stories easily while running around etc?" It must not.
--   turned in   "Maybe hovering/clicking when astold is on turned in page should show \"the story so far\"? Now
--               it just jumps to whatever quest is originally held there." What is said for a while stays under
--               the pointer, and a click on the turned in page opens the log at that quest.
--   ticks       "F is cool. Could even show in astold or the tracker. The ticks, then striking the objective when
--               done. Needs less text like that even. One option to explore". What a quest asks is its objective
--               lines with tally strokes, each struck through by the pencil when done: in the slip (under the
--               pointer in place of the ask's sentence, and at rest), and in the tracker.
--   the ?       "unsure, does it have to be either or. \"?\" after \"bring x-ting to soand so\" Is an option
--               maybe." The pencil says what you did, the game's "?" where to go: both are kept.
--   pages       later the same afternoon: "The dots and scrolling to read segments of a chain sounds nice, but we
--               would need a good alternative to browse different quests from our log in the astold panel ...
--               being able to read each step and telling piece by piece in astold, a small nonoffensive window,
--               while playing and questing, sounds nice. It should however not change the markings on the map I
--               think. Its just for rereading the story". So the wheel keeps its job (your other quests), and a
--               click on BEFORE THIS turns the slip to the step before, a page a step; THERE the wheel turns the
--               pages. The quest you are on does not change, so nothing on the map does. Past the newest page,
--               or a click, and the slip is your quest again. The dots are the log's own diamonds.
--   one quest   the quest you are on is the same in all: the tracker underlines it in pencil, and a click on
--               another title there makes that one the quest you are on.
-- The log's own part (opening on the quest you are on, the chain as one scroll, the stroke on its page) is the
-- world map session's, behind ns.OneLog("chain") and ns.OneLog("page").
-- The dev commands (/onelog on | off | numbers | glass | draw) and the bench's pretend-quests listener stay in the Lab:
-- Lab/OneLogDev.lua.
--
-- Its settings: ns.db.onelog (BattlefieldInfo.lua DEFAULTS). numbers: counts as a number, no strokes (the Quest
-- tracker page's "Counts"). dock, dockLeft, show: the joined pair's place and height, as the player left them. on: the bench's and
-- /onelog's own switch, no settings row: only `false` turns One log off. Carried over once from the Lab's store
-- (WaymarkDB.lab.onelog, marked moved, never deleted): dock, dockLeft, show and numbers. Not `on` and not the
-- fourteen parts' switches: every part is on, as the user plays them (the user, 7 Dec: "The old log is just subpar to
-- this one tbh, so no need to keep that version around at all").

-- Slice 2 (7 Dec: QuestPage.lua, DoneLine.lua, AsToldMore.lua, Remarks.lua out of the Lab with it): remarks, the one
-- real setting of those parts (a settings row to come): false turns off both the finished quest's line (DoneLine.lua)
-- and your own remarks (Remarks.lua). Two keys of the bench's alone, no settings row (Setups.lua KEEP_IN, as `on`):
-- leadShape, the mark after a picked or held quest in the panel (nil the star; "Seal", "Lozenge": AsToldPanel.lua),
-- and searchLook, the map's search (nil One log's look; "info" the info panel's; "plain" as it shipped: Search.lua).
-- Every other piece of those four files is fixed on (the user: "dont make every small change into a switch please").

local CARRY = { "dock", "dockLeft", "show", "numbers" }
local FALLBACK = { numbers = false }   -- (before the settings are read: read only, never written)
-- The one-time copy of slice 2, from the Lab's tables of those parts (each marked moved, never deleted):
--   lab.toldmore.leadShape  Seal or Lozenge kept; Star is nil, the star as it comes
--   lab.searchlook.look     "info" kept; "onelog" is nil, the look as it comes; nil (the Lab's own default, which was
--                           the search as it shipped: Search.lua's Look gave nil for it) is "plain", so a dev who
--                           never picked a look keeps the one they saw
--   lab.doneline.on, lab.remarks.on   either false: remarks = false
--   lab.doneline.lines      the player's own written lines, into WaymarkDB.doneLines (DoneLine.lua), the account's
--                           own table beside the settings; a line already there is never overwritten
--   lab.questpage           nothing to carry (its three pieces are fixed on): marked moved
local function CarryParts(c)
    local lab = WaymarkDB and type(WaymarkDB.lab) == "table" and WaymarkDB.lab
    if not lab then return end
    local t = lab.toldmore
    if type(t) == "table" and not t.moved then
        if t.leadShape == "Seal" or t.leadShape == "Lozenge" then c.leadShape = t.leadShape end
        t.moved = true
    end
    t = lab.searchlook
    if type(t) == "table" and not t.moved then
        if t.look == "info" then c.searchLook = "info" elseif t.look == nil then c.searchLook = "plain" end
        t.moved = true
    end
    t = lab.doneline
    if type(t) == "table" and not t.moved then
        if t.on == false then c.remarks = false end
        if type(t.lines) == "table" then
            local home = WaymarkDB.doneLines
            if type(home) ~= "table" then
                home = {}
                WaymarkDB.doneLines = home
            end
            for id, line in pairs(t.lines) do
                if type(line) == "string" and line ~= "" and home[id] == nil then home[id] = line end
            end
        end
        t.moved = true
    end
    t = lab.remarks
    if type(t) == "table" and not t.moved then
        if t.on == false then c.remarks = false end
        t.moved = true
    end
    t = lab.questpage
    if type(t) == "table" and not t.moved then t.moved = true end
end
local readyCfg
local function Cfg()
    local c = ns.db and ns.db.onelog
    if type(c) ~= "table" then return FALLBACK end
    if not readyCfg then
        readyCfg = true
        local old = WaymarkDB and type(WaymarkDB.lab) == "table" and WaymarkDB.lab.onelog
        if type(old) == "table" and not old.moved then
            for _, k in ipairs(CARRY) do
                if old[k] ~= nil then c[k] = old[k] end
            end
            old.moved = true
        end
        CarryParts(c)
    end
    return c
end
ns.OneLogCfg = Cfg   -- (the Lab's bench and /onelog: Lab/OneLogDev.lua, Lab/TestBench.lua)
-- The switch. Off where the player has the old-school quest log (the settings' "Your quest log: Classic", Purist's;
-- the user, 7 Dec: "but keep oldschool as choice"), and where the bench switched it off. Every part answers on, but
-- "numbers", the player's own pick.
-- Which log is the player's: ns.QuestLogKind (WorldAlone.lua), which follows the map's kind, since "Use the world
-- map" and "Your quest log" are one choice in two places (Options.lua MapKinds). So the big map without the world
-- map is the classic log too, whatever worldLog.logKind was last saved as. The saved key alone only where that
-- function is missing (a check that loads this file by itself).
function ns.OneLog(key)
    local db = ns.db
    if not db then return false end
    local kind = ns.QuestLogKind
    if kind then
        if kind() == "classic" then return false end
    elseif db.worldLog and db.worldLog.logKind == "classic" then
        return false
    end
    local c = Cfg()
    if c.on == false then return false end
    if key == "numbers" then return c.numbers == true end
    if key == "remarks" then return c.remarks ~= false end   -- (the finished quest's line and your own remarks)
    return true
end
-- A setting of One log's changed (the settings rows "Counts" and "Your own remarks on quests", OptionsQuests.lua;
-- /onelog, Lab/OneLogDev.lua): the panel, the tracker and the log drawn again at once. Once, on the change.
function ns.OneLogChanged()
    if ns.ToldSettingChanged then pcall(ns.ToldSettingChanged) end
    if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    local W = ns.WorldLog
    if W and W.Bump then pcall(W.Bump) end
    -- (the log's own part, WorldPanel.lua: it draws again when a switch flips)
    if ns.WorldPanelChanged then pcall(ns.WorldPanelChanged) end
end

local STRIKE = (ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")) .. "Strike"
-- (the map's own hand in a pale warm pencil, in the tracker, the panel and the log: the user's pick of 29 Nov, "B with C"
-- (mockups/told-marks/tracker-marks.jpg). Was a grey grain pencil, 0.80)
local PENCIL = { 0.93, 0.90, 0.82 }
local PALE, DIM = { 237, 230, 209 }, { 122, 118, 110 }
-- (the quest you are on: a warm glow behind its icon; its title struck when it is done. No arrow for a delivery, and no
-- strike on the others: the "?" says ready. The user, 29 Nov)
-- (Quest marks' art: its folder once it has left the Lab, ns.MARKS_MEDIA; asked at the first draw, when every file is in)
local GLOW
local function GlowArt()
    if not GLOW then GLOW = (ns.MARKS_MEDIA or ns.LAB_MEDIA or ((ns.MEDIA or "") .. "Lab\\")) .. "GroundGlow" end
    return GLOW
end
-- where the picture's middle sits in its square, as shares of it (right, down): the game's cursor art leaves room for the
-- pointer at the top left, so the bag's middle is low and right (measured from the art's ink, 29 Nov). The glow behind
-- the icon is set there: "Does it miss a little on the bag?"
local MIDDLE = { ["Interface\\Cursor\\Buy"] = { 0.089, 0.070 }, ["Interface\\Cursor\\Interact"] = { 0.077, 0.076 },
                 ["Interface\\Cursor\\Inspect"] = { 0.053, -0.041 }, ["Interface\\Cursor\\Speak"] = { 0.026, -0.014 } }
-- (for Quest marks' pinned halo, Lab/ToldStroke.lua, so it sits on the same middle as the glow here: one table, 30 Nov)
function ns.OneLogIconMiddle(spec) return type(spec) == "table" and spec.path and MIDDLE[spec.path] or nil end
-- (the other icons set to the ready "?": their middle on its middle, their ink as tall as its. The bag stood 3 px low and a
-- fifth taller. The user, 29 Nov: "Does the bag look a little off center/scale to you with the '?'?") The "?" as the
-- tracker cuts it: its middle as shares of its square (right, down), its height; each picture's ink height, its pointer
-- hidden (measured from the art, 29 Nov). The sword is left as it is: thin and slanted, it reads small already.
local QMID, QH = { 0.048, -0.053 }, 27 / 32
local INK_H = { ["Interface\\Cursor\\Buy"] = 1.0, ["Interface\\Cursor\\Interact"] = 0.857, ["Interface\\Cursor\\Inspect"] = 0.938 }

local function Strokes(n, done)
    return ns.QuestPageStrokes and ns.QuestPageStrokes(n, done and DIM or PALE) or tostring(n)
end
-- How far along, after the words: your tally strokes where up to ten are asked, a number above. Quest marks' verdict,
-- 30 Nov ("15 bandanas reads faster as a number"), and the user to it: "Yeah, good point." The number in the strokes'
-- own pale, so it reads as the same thing. One rule for the panel, the tracker and the log's page (ns.OneLogCounted).
-- The number is in the pencil's hand, a picture a digit (QuestPage.lua's ns.QuestPageDigits): the user's pick C of
-- mockups/quest-tip/quest-tip-2.jpg, 30 Nov. "Maybe we switch, maybe a setting": the bench's "numbers" writes a
-- number from one up, no strokes at all (off as it comes).
local TALLY_MAX = 10
-- where = "pointer": the map's glass tooltip, whose line is smaller than the tracker's: the digit stood low there. The
-- user, 5 Dec, of "20 Rabid Thistle Bear 4": "count in the tooltip. The one we have now, centered."
-- In the map's tooltip it is always how many of how many, "6/20", in the same hand, strokes or not: the user, 5 Dec, "I
-- changed my mind on the count on tooltips. Lets go with numbers. The look we have but 6/20, etc. Tally stacks as is on
-- tracker".
local function Counted(have, need, done, where)
    local tip = where == "pointer"
    if not tip and (need or 0) <= TALLY_MAX and not ns.OneLog("numbers") then return Strokes(have, done) end
    local c = done and DIM or PALE
    if ns.QuestPageDigits then return ns.QuestPageDigits(tip and (have .. "/" .. need) or have, c, tip and 2 or 0) end
    return ("|cff%02x%02x%02x%d|r"):format(c[1], c[2], c[3], have)
end
ns.OneLogCounted = Counted

-- "Befouled Webwood: 3/8" (or "3/8 Befouled Webwood") -> what, have, need
local function Count(text)
    local what, have, need = text:match("^(.-):%s*(%d+)%s*/%s*(%d+)$")
    if not what then have, need, what = text:match("^(%d+)%s*/%s*(%d+)%s+(.+)$") end
    return what, tonumber(have), tonumber(need)
end

-- A kill line, for the pencil to strike. One to slay, in the giver's tense: "Ursal the Mauler slain" -> "Slay Ursal the
-- Mauler". The user, 27 Nov: "Striking a setence in past tense conflicts. It like saying \"no i didn't do that one\"",
-- then "Strike, in the givers tense \"Slay ursal the mauler\" no own hand, for slay quests. Keep own hand for other types"
-- A counted one, how many it asks first, as a thing to gather is written and as the tracker always wrote it:
-- "6 Gnarlpine Ambusher slain" (was "Slay 6 Gnarlpine Ambusher"). The user, 30 Nov night: "a solution could be a rewrite
-- of slay quests. \"20 Harvest Watchers Slain III\" So the ask is on the left, together with gathering asks." The
-- game's own name, not made plural: a rule for plurals writes "Wolfs". Done, the pencil strikes it up to "slain" and
-- leaves that word standing (ns.OneLogStrikeWords), so the strike does not read "not slain".
-- nil: not a kill line, an other client's words, or the pencil off.
local ENGLISH = (GetLocale and GetLocale() or "enUS"):sub(1, 2) == "en"
function ns.OneLogSlay(what, need)
    if not (ENGLISH and type(what) == "string" and ns.OneLog("pencil")) then return nil end
    local who = what:match("^(.-) slain$")
    if not who or who == "" then return nil end
    if (tonumber(need) or 0) >= 2 then return need .. " " .. who .. " slain" end
    return "Slay " .. who
end
-- what the pencil strikes of a line's words: a counted kill's "slain" is left standing after the stroke
function ns.OneLogStrikeWords(words)
    if type(words) ~= "string" then return words end
    return (words:gsub("^(%d+ .+) slain$", "%1"))
end
-- a kill with nothing to count ("Slay Ursal the Mauler") is an order; a counted one is a thing asked for
local function IsOrder(o)
    if o.type ~= "monster" then return false end
    local n = tonumber(o.numRequired)
    if not n and type(o.text) == "string" then
        local _, _, need = Count(o.text)
        n = need
    end
    return (n or 1) < 2
end
-- A finished quest: a kill line is struck (the deed is done); any other line goes into your own hand instead (a thing
-- fetched is not done till it is handed in, so it is not struck: "Horn of Vorlus, in hand."). True: this line of a
-- finished quest is said by the hand line (DoneLine.lua's Made), not as a struck line. The user, 27 Nov, on the
-- fetch quest's "Horn of Vorlus" struck above "Horn of Vorlus, in hand.": "One would either strike, or write, I
-- think", then, to "kills struck, the rest in your hand": "Lets try it".
function ns.OneLogInHand(text)
    if not (ns.OneLog("pencil") and type(text) == "string") then return false end
    local what, _, need = Count(text)
    return ns.OneLogSlay(what or text, need) == nil
end
-- the other half: this line is struck when done (a kill, the pencil on), so the hand line leaves it out
function ns.OneLogStruck(text)
    if type(text) ~= "string" then return false end
    local what, _, need = Count(text)
    return ns.OneLogSlay(what or text, need) ~= nil
end

-- What a quest asks, a line each: { text, done }. where: "rest" or "pointer". nil: the panel says it as before.
-- What kind of asking a quest is, said the same in the panel and on the log's page: "Asked for" (things, and kills
-- with a number: "20 Harvest Watcher slain" is a thing asked for, 30 Nov), "Asked to" (one to slay, "Slay Ursal the
-- Mauler", or nothing to count: the game's own sentence, a delivery, a place to find; things beside one to slay then
-- read "Bring ..."), "Asked" for anything else.
-- The game's red for a quest far above you, calmer in a list: it read as an error. One value for the log, the panel
-- and the tracker. The user, 30 Nov, of the search's red titles: "I agree, too bright maybe."
function ns.OneLogLevelColour(r, g, b)
    if ns.OneLog() and r and r > 0.9 and g < 0.3 and b < 0.3 then return 0.84, 0.42, 0.34 end
    return r, g, b
end

-- A quest's name in a list: one calm ink, the level's colour on the level beside it (the log's lists, the tracker,
-- the panel's list, the map's tooltip). The user, 1 Dec, to "colour on the level number, not the name. This goes
-- against your 28 Nov rule that a list is in level colours": "Agree to these." A failed quest keeps its red.
local NAME_INK = { 0.92, 0.90, 0.85 }
function ns.OneLogNameInk(failed)
    if failed or not ns.OneLog() then return nil end
    return NAME_INK
end

function ns.OneLogAskedWord(id)
    local list = id and ns.QuestAsks and ns.QuestAsks(id)
    if not list or #list == 0 then return "Asked to" end
    local order, fetch, other
    for _, o in ipairs(list) do
        if o.type == "monster" then
            if IsOrder(o) then order = true else fetch = true end
        elseif o.type == "item" or o.type == "object" then fetch = true else other = true end
    end
    if other then return "Asked" end
    return order and "Asked to" or "Asked for"
end

function ns.ToldObjectives(id, where)
    if not (ns.OneLog("ticks") and (where ~= "rest" or ns.OneLog("rest"))) then return nil end
    -- (what it asks by the one rule every part shares, AsTold.lua's ns.QuestAsks: the summary Forever ticks on a quest
    -- with nothing to count is not a line, so it is never struck. The user, 27 Nov, on The Glowing Fruit)
    local list = id and ns.QuestAsks and ns.QuestAsks(id)
    if not list then return nil end
    local out = {}
    local finished = (ns.ToldComplete and ns.ToldComplete(id)) or (ns.DoneLinePretend and ns.DoneLinePretend(id))
    -- (one to slay and things to bring in one quest: the things are said in the giver's tense too, "Bring Mature Fel
    -- Moss", so they read after the panel's "ASKED TO". The user, 28 Nov: "\"Asked for\" on fetch? \"asked to\" for
    -- slain, and explore? Which else? What about combinations?" Kills with a number are things asked for since 30 Nov:
    -- beside them alone nothing is "brought")
    local kill, fetch
    for _, o in ipairs(list) do
        if IsOrder(o) then kill = true elseif o.type == "item" or o.type == "object" then fetch = true end
    end
    -- ("Bring" before the game's own words reads only in English: a German client would get "Bring 8 Wolfsfleisch".
    -- Review 2, 30 Nov)
    local bring = ENGLISH and kill and fetch
    for _, o in ipairs(list) do
        local text = type(o.text) == "string" and o.text or ""
        if finished and ns.OneLogInHand(text) then text = "" end   -- (said in your hand instead, not struck)
        if text ~= "" then
            -- (Pretend, /doneline show: every line counts as done, struck too. The user, 27 Nov: "Slay 8" was not struck
            -- when the bench made the quest finished)
            local done = (o.finished or (ns.DoneLinePretend and ns.DoneLinePretend(id))) and true or false
            local what, have, need = Count(text)
            local slay = ns.OneLogSlay(what or text, need)   -- (a kill line in the giver's tense)
            if bring and not slay and (o.type == "item" or o.type == "object") then
                if what and need and need >= 2 then slay = "Bring " .. need .. " " .. what
                elseif what then slay = "Bring " .. what
                else slay = "Bring " .. text end
            end
            if what and need and need >= 2 and have <= need then
                -- (how many it asks, as a ledger does, and your strokes after it; a number where more than ten are asked)
                text = (slay or (need .. " " .. what)) .. (have > 0 and ("  " .. Counted(have, need, done, where)) or "")
            elseif what and need == 1 then
                text = slay or what
            elseif slay then
                text = slay
            end
            out[#out + 1] = { text, done, o.type }
        end
    end
    return #out > 0 and out or nil
end

-- A pencil stroke across (or under) the words of a line -----------------------------------------------------------
local measure
local function Words(fs, text)
    -- (the words alone: the tally's pictures after them are not struck)
    local words = tostring(text or ""):gsub("%s*|T.-|t", ""):gsub("%s*|cff%x%x%x%x%x%x%d+|r$", "")   -- (nor the number that stands for them above ten)
    words = ns.OneLogStrikeWords(words)   -- (nor a counted kill's "slain")
    if words == text then return math.min(fs:GetStringWidth() or 0, fs:GetWidth() or 9999) end
    if not measure then measure = UIParent:CreateFontString(nil, "ARTWORK") measure:Hide() end
    local file, size, flags = fs:GetFont()
    if not file then return fs:GetStringWidth() or 0 end
    measure:SetFont(file, size, flags or "")
    measure:SetText(words)
    return math.min(measure:GetStringWidth() or 0, fs:GetWidth() or 9999)
end
-- (tex: made by the caller on the line's own frame; key: which of the four strokes, kept for one line)
local function Stroke(tex, fs, text, key, under)
    local _, size = fs:GetFont()
    size = size or 12
    local w = Words(fs, text)
    if w < 6 then tex:Hide() return end
    local k = (tonumber(key) or 0) % 4
    tex:SetTexture(STRIKE)
    tex:SetTexCoord(0, 1, k / 4, (k + 1) / 4)
    tex:SetVertexColor(PENCIL[1], PENCIL[2], PENCIL[3], under and 0.75 or 0.9)
    tex:ClearAllPoints()
    tex:SetPoint("LEFT", fs, "TOPLEFT", -4, -(size * (under and 1.12 or 0.6)))
    tex:SetSize(w + 9, math.max(10, size * 0.95))     -- (a stroke is a tenth of its picture's height: about a pixel and a bit)
    tex.fullW, tex.band = w + 9, k                    -- (for the pencil at work, below: the strike run across)
    tex:Show()
end

-- The slip: after its rows are laid (AsToldPanel.lua's Lay). A row whose eleventh field is "strike" is struck; one
-- whose eleventh is "steps" (a page read back) gets a click on each of its steps (StepsLaid, below).
local StepsLaid
function ns.ToldLaid(lines, rows, body)
    if StepsLaid then StepsLaid(lines, rows, body) end
    local pencil = ns.OneLog("pencil")
    for i, l in ipairs(lines) do
        local r = rows[i]
        local s = l.oneStrike
        if r and r[11] == "strike" and pencil then
            if not s then
                s = body:CreateTexture(nil, "OVERLAY")
                l.oneStrike = s
            end
            Stroke(s, l, r[1], i + #tostring(r[1]))
        elseif s then
            s:Hide()
        end
    end
end

-- Open the log at a quest: the chain as one scroll where the log has it, else the quest's page.
function ns.OneLogOpen(id)
    if not (id and ns.OneLog("door")) then return false end
    if ns.OneLog("chain") and ns.WorldPanelOpenChain then
        local ok, shown = pcall(ns.WorldPanelOpenChain, id)
        if ok and shown then return true end
    end
    if ns.OpenQuest then
        local ok = pcall(ns.OpenQuest, id)
        return ok
    end
    return false
end

-- Reading a chain back in the slip, a step a page ---------------------------------------------------------------------
local READ_FOR = 25
-- the chain's steps as the log marks them: its engraved diamond (the world map session's, shipped), brass for a
-- step turned in, gold for the one you are on; the page being read is the larger one
local DIAMOND = (ns.MEDIA or "") .. "World\\WorldDiamond"
-- (the steps' pieces at the title's right, in order: each diamond, the air between, then "step i of n". lit: the piece
-- under the pointer, a shade up as the panel's links are; the words at rest in the links' ink, so they show they go
-- somewhere. Kept apart so a click on each can be laid over it: ns.ToldLaid)
local function Diamonds(at, total, lit)
    local out = {}
    for i = 1, total do
        local size = i == at and 12 or 8
        local c = i == total and (lit == i and "255:230:110" or "255:209:0") or (lit == i and "240:199:128" or "186:140:82")
        out[#out + 1] = { ("|T%s:%d:%d:0:0:32:32:0:32:0:32:%s|t"):format(DIAMOND, size, size, c), step = i }
        out[#out + 1] = { i < total and " " or "  " }
    end
    local words = "step " .. at .. " of " .. total
    local ink = ns.ToldPanelInk
    local litInk = lit == "next" and ink and ink.linkLit
    if litInk then words = ("|cff%02x%02x%02x%s|r"):format(litInk[1] * 255, litInk[2] * 255, litInk[3] * 255, words) end
    out[#out + 1] = { words, step = "next" }
    return out
end
local function Joined(parts, from)
    local t = {}
    for k = from or 1, #parts do t[#t + 1] = parts[k][1] end
    return table.concat(t)
end
local reading          -- { id, steps (the oldest first), i; lit: the step piece under the pointer }
local Page
local function ReadClick(under)
    local r = reading
    reading = nil
    -- (on the page's foot: all of it, in the log; anywhere else the slip is your quest again)
    if under == "log" and r then ns.OneLogOpen(r.steps[r.i] or r.id) end
end
-- (the one way a step turns, by the wheel or a click: to step i. Past the steps read back is the quest you are on, the
-- last diamond: its own page is the panel's, so the reading ends there, as a right-click ends it)
local function Turn(i)
    local r = reading
    if not (r and i and i >= 1) then return end
    if i > #r.steps then
        if ns.ToldPanelSayEnd then ns.ToldPanelSayEnd() end
        return
    end
    r.i = i
    Page()
end
local function ReadWheel(d)
    local r = reading
    if not r then return end
    -- (a notch up: the step before; a notch down: the one after, and past the newest the first again: a right-click
    -- ends it. The user, 28 Nov: "scrolling past the last step takes you out of reteeling. but its easy do to by accident, and now we have rightclick to return/exit. So make it loop back to 1 instaed")
    local i = r.i + ((d or 0) > 0 and -1 or 1)
    if i < 1 then return end
    if i > #r.steps then i = 1 end
    Turn(i)
end
-- a click on the steps at the title's right: a diamond, that step; the words "step i of n", the next (after the last
-- step read back, the quest you are on). The user, 7 Dec: "I dont know how to move from step 1 to 2 in 'the story so far'"
local function ReadStep(which)
    local r = reading
    if not r then return end
    Turn(which == "next" and r.i + 1 or which)
end
-- the small buttons laid over those pieces (ns.ToldLaid): only while a page is read, over its title's row
local stepBtns = {}
local function StepsOver()
    for _, b in ipairs(stepBtns) do if b:IsShown() and b:IsMouseOver() then return true end end
    return false
end
-- (AsToldPanel.lua's leave: the pointer on one of these is still on the panel)
function ns.OneLogStepsOver() return StepsOver() end
local function StepLight(which)
    local r = reading
    if not r or r.lit == which then return end
    r.lit = which
    local l = r.sideLine
    if l and l.side and l.side:IsShown() then l.side:SetText(Joined(Diamonds(r.i, #r.steps + 1, which))) end
end
local function StepBtn(i, body)
    local b = stepBtns[i]
    if b then return b end
    b = CreateFrame("Button", nil, body)
    b:RegisterForClicks("LeftButtonUp")
    b:EnableMouseWheel(true)
    b:SetScript("OnClick", function(self) ReadStep(self.step) end)
    b:SetScript("OnMouseWheel", function(_, d) if ns.ToldPanelWheel then ns.ToldPanelWheel(d) end end)
    -- (a right-click is the panel's: the page is put away)
    b:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" and ns.ToldPanelSayEnd then ns.ToldPanelSayEnd() end
    end)
    -- (it takes the mouse from the panel under it: the panel keeps its light, and its leave runs only off the panel)
    b:SetScript("OnEnter", function(self)
        if ns.ToldPanelHover then ns.ToldPanelHover(true) end
        StepLight(self.step)
    end)
    b:SetScript("OnLeave", function(self)
        if reading and reading.lit == self.step then StepLight(nil) end
        local p = body:GetParent()
        if p and p.IsMouseOver and p:IsMouseOver() then return end
        local f = p and p.GetScript and p:GetScript("OnLeave")
        if f then f(p) end
    end)
    stepBtns[i] = b
    return b
end
-- (each piece's place: measured from the right, where the words end; the buttons a little wider and taller than the
-- ink, the air between two diamonds shared by both)
StepsLaid = function(lines, rows, body)
    local r, n = reading, 0
    local row, l
    if r then
        for i, rw in ipairs(rows) do
            if rw[11] == "steps" then row, l = rw, lines[i] break end
        end
    end
    if row and l and l.side and l.side:IsShown() then
        r.sideLine = l
        local parts = Diamonds(r.i, #r.steps + 1, r.lit)
        if r.lit then l.side:SetText(Joined(parts)) end
        if not measure then measure = UIParent:CreateFontString(nil, "ARTWORK") measure:Hide() end
        local file, size, flags = l.side:GetFont()
        if file then measure:SetFont(file, size, flags or "") end
        local function W(from)
            if from > #parts then return 0 end
            measure:SetText(Joined(parts, from))
            return measure:GetStringWidth() or 0
        end
        local h = (l.side:GetStringHeight() or 10) + 4
        for k, p in ipairs(parts) do
            if p.step then
                local right, left = W(k + 1), W(k)
                local padR = (k < #parts) and 2 or 0
                n = n + 1
                local b = StepBtn(n, body)
                b.step = p.step
                b:SetFrameLevel(body:GetFrameLevel() + 3)   -- (our own: the panel's small buttons, over its words)
                b:ClearAllPoints()
                b:SetPoint("TOPRIGHT", l.side, "TOPRIGHT", -(right - padR), 2)
                b:SetSize(math.max(6, left - right + padR + 2), h)
                b:Show()
            end
        end
    end
    for k = n + 1, #stepBtns do stepBtns[k]:Hide() end
end
Page = function()
    local r = reading
    local sid = r and r.steps[r.i]
    local b = sid and ns.ToldQuest and ns.ToldQuest(sid)
    if not b then reading = nil return false end
    local ink = ns.ToldPanelInk
    local text = (ns.ToldRestText and ns.ToldRestText(sid, b)) or ""
    local last = type(b.last) == "string" and b.last ~= "" and ns.ToldSentences and ns.ToldSentences(b.last)[1] or nil
    local total = #r.steps + 1
    ns.ToldPanelSay(function(Row)
        local t, size, colour = ns.ToldPanelTitle(b.title)
        -- ("steps": its pieces get a click each, ns.ToldLaid)
        Row(t, size, colour, 0, 0, nil, Joined(Diamonds(r.i, total)), ink.link or ink.gold, nil, nil, "steps")
        Row(text, 12, ink.text, 0, 3)
        if last then Row(last, 12, ink.way, 0, 4) end
        Row(b.who and b.who:upper() or " ", 10, ink.faint, 0, 8, "log", "the story so far, in the log", ink.gold)
    end, READ_FOR, ReadClick, ReadWheel, nil, function() reading = nil end)
    return true
end
-- a click on the slip's BEFORE THIS row
function ns.OneLogBefore(id)
    if not (id and ns.OneLog("door")) then return false end
    if ns.OneLog("pages") and ns.ToldBefore and ns.ToldPanelSay and ns.ToldPanelInk then
        local before = ns.ToldBefore(id) or {}         -- (the nearest first)
        if #before > 0 then
            local steps = {}
            for i = #before, 1, -1 do steps[#steps + 1] = before[i] end
            reading = { id = id, steps = steps, i = #steps }
            if Page() then return true end
        end
    end
    return ns.OneLogOpen(id)
end
function ns.OneLogReading() return reading and reading.steps[reading.i] or nil end

-- The tracker's line ---------------------------------------------------------------------------------------------
-- a count as how many it asks and your strokes ("Befouled Webwood", "3/8" -> "8 Befouled Webwood", strokes)
function ns.TrackerObjective(name, count, done)
    if not ns.OneLog("tticks") then return name, count end
    local have, need = tostring(count or ""):match("^(%d+)%s*/%s*(%d+)$")
    have, need = tonumber(have), tonumber(need)
    if not need or have > need then return name, count end
    if need == 1 then return name, nil end           -- (one thing: its name, struck when you have it)
    return need .. " " .. name, have > 0 and Counted(have, need, done) or nil
end

local function LeadId()
    local it = ns.ToldLead and ns.ToldLead()
    return it and it.id or nil
end

-- The tracker in the log's hand. The user, 29 Nov, of the ideas page (mockups/one-look/ideas-3.html, 1C): "This is a
-- nobrainer, we should do this too". With One log on, no switch of its own (polish, not an experiment):
--   its heads as the log's places (WorldPanel.lua's Head): a brass diamond, spaced capitals, a rule fading out after
--   them; a folded one a dash, as a rested place in the log. The zone's name the same, a size up.
--   a finished quest's turn-in spot in the panel's calm green (the panel's list, DONE_GREEN), not the game's bright one
--   the pointer on a title (or the panel's, ns.TrackerPanelHover): the log's soft band under the quest and its lines,
--   the title a shade up, not white (the log's hover: "never a block")
-- The levels stay a column at the left, right-aligned, as the log's list has them.
local BRASS, LOG_GREEN = { 0.73, 0.55, 0.32 }, { 0.56, 0.78, 0.50 }
local ASKED = { 0.96, 0.84, 0.58 }   -- (what is asked, as the quest panel writes it: AsToldPanel.lua's ASK)
local HEAD_WORDS, HEAD_LIT = { 0.85, 0.70, 0.42 }, { 0.96, 0.82, 0.55 }   -- (the tracker's head, and lit under the pointer)
local DIAMOND = (ns.MEDIA or "") .. "World\\WorldDiamond"
-- Inside a dungeon or raid the tracker's heads, the glass's rule and its light take the dungeon panel's red
-- (DungeonPanel.lua's HEADC, HEAD_LIT, RED, LIGHT_A); the quests' lines keep theirs. Our proposal, 5 Dec:
-- "inside an instance, its heads and glass take the dungeon panel's red". The user: "you're damn straight hahah, we
-- try." (Red on heads, rule and light only: "Too much reddish" when everything went red.)
local DUN = { words = { 0.82, 0.60, 0.48 }, lit = { 0.96, 0.76, 0.62 }, mark = { 0.86, 0.40, 0.30 }, light = 0.22 }
function ns.OneLogInDungeon()
    if not (IsInInstance and ns.OneLog()) then return false end
    local inside, kind = IsInInstance()
    return (inside and (kind == "party" or kind == "raid")) and true or false
end
local function Spaced(s)
    local t = s:upper():gsub("([%z\1-\127\194-\244][\128-\191]*)", function(ch) return ch == " " and "   " or ch .. " " end)
    return (t:gsub("%s+$", ""))
end
-- the diamond (or dash) before the words and the rule fading out after them, on a row or the header (ink: their
-- colour, brass, or the dungeon's red inside an instance)
-- (strength: the rule's, 1 or nil as ever; less on the tracker's head in a zone with no quest tracked, TrackerHeadMore)
local function Engrave(f, fs, folded, big, ink, strength)
    ink = ink or BRASS
    strength = strength or 1
    if not f.oneDia then
        f.oneDia = f:CreateTexture(nil, "ARTWORK")
        f.oneRule = f:CreateTexture(nil, "ARTWORK")
        f.oneRule:SetTexture("Interface\\Buttons\\WHITE8X8")
        f.oneRule:SetHeight(1)
    end
    if f.oneInk ~= ink or f.oneStrength ~= strength then
        f.oneInk, f.oneStrength = ink, strength
        f.oneRule:SetVertexColor(1, 1, 1, 1)
        local c1 = CreateColor and CreateColor(ink[1], ink[2], ink[3], 0.6 * strength)
        local c2 = CreateColor and CreateColor(ink[1], ink[2], ink[3], 0)
        if not (c1 and f.oneRule.SetGradient and pcall(f.oneRule.SetGradient, f.oneRule, "HORIZONTAL", c1, c2)) then
            f.oneRule:SetVertexColor(ink[1], ink[2], ink[3], 0.3 * strength)
        end
    end
    if folded then
        f.oneDia:SetTexture("Interface\\Buttons\\WHITE8X8")
        f.oneDia:SetSize(6, 1.5)
    else
        f.oneDia:SetTexture(DIAMOND)
        f.oneDia:SetSize(big and 6 or 5, big and 6 or 5)
    end
    f.oneDia:SetVertexColor(ink[1], ink[2], ink[3], 0.95)
    f.oneDia:ClearAllPoints()
    f.oneDia:SetPoint("RIGHT", fs, "LEFT", -5, 0)
    f.oneDia:Show()
    local sw = math.min(fs:GetStringWidth() or 0, fs:GetWidth() or 0)
    f.oneRule:ClearAllPoints()
    f.oneRule:SetPoint("LEFT", fs, "LEFT", sw + 8 + (f.oneCrestW or 0), 0)
    f.oneRule:SetPoint("RIGHT", f, "RIGHT", big and -18 or 0, 0)
    f.oneRule:SetShown(sw + 40 < (f:GetWidth() or 0))
    return sw
end
local function Unengrave(f)
    if f.oneDia then f.oneDia:Hide() f.oneRule:Hide() end
end

-- Another zone's head in the tracker's header's letters: its font file and spaced capitals, at 0.85 of the header's
-- size (whatever the user's settings make that) and 0.8 of its words' strength, the same hue; the air above every
-- zone's head and above the label over the quests not yet taken, HEAD_AIR, from the foot of the line above to the
-- head's letters. The user, 7 Dec, of mockups/tracker-heads/tracker-heads-1.png: "1 Header's letters" (the zone
-- names in two faces, the other zones' tight under the line above, the quests to take with no head of their own).
-- (font: the header's as TrackerHeadMore last dressed it; HeadAsLog reads it: the header is laid before the list)
-- (airShut: the air above a zone's head that stands right under a FOLDED zone's head, so folded zones lie close as
-- a list. The user, 7 Dec, of three folded zones 14 apart: "They are spaced far when minimized. we can compact that
-- abit to save footprint". A head under an open zone's quests, and the label, keep the full air.)
local HEADS = { font = nil, size = 0.85, strength = 0.8, air = 14, airShut = 6, label = 0.75, labelCount = "|cff757066" }
-- (Tracker.lua's Draw: the air above a zone's head and the label, with One log on; nil: as before.
-- shutAbove: the line above is a folded zone's head)
function ns.OneLogHeadAir(shutAbove)
    if not ns.OneLog() then return nil end
    return shutAbove and HEADS.airShut or HEADS.air
end

-- a sub-zone's head (and "Not tracked (3)", and another zone's name) as a place's in the log
local function HeadAsLog(row, kind)
    local raw = row.text:GetText() or ""
    local name, n = raw:match("^(.-)%s*%((%d+)%)$")
    name = name or raw
    local folded
    if kind == "untracked" then
        folded = not (ns.db and ns.db.tracker and ns.db.tracker.showUntracked)
    else
        folded = n ~= nil   -- (a heading shows its count only when folded)
    end
    local zone = kind == "area" and row.zoneHead and true or false   -- (another zone's head: its name)
    local font, size, flags = row.text:GetFont()
    local hf = HEADS.font
    if zone and hf and hf[1] then
        -- (the header's letters, a step smaller and dimmer; strength by SetAlpha, Tracker.lua's Line sets it back)
        row.text:SetFont(hf[1], math.max(8, math.floor(hf[2] * HEADS.size + 0.5)), hf[3] or "")
        row.text:SetAlpha(HEADS.strength)
    elseif font then
        row.text:SetFont(font, math.max(9, (size or 11) - 1), flags or "")   -- (strength: Line's, full)
    end
    -- (spaced capitals say a place; the head over quests you do not track is a label: plain small capitals, 1 Dec)
    row.text:SetText((kind == "untracked" and name:upper() or Spaced(name)) .. (n and ("   |cff8a7f6a" .. n .. "|r") or ""))
    local dun = ns.OneLogInDungeon()
    local c = dun and DUN.words or zone and HEAD_WORDS or BRASS
    row.text:SetTextColor(c[1], c[2], c[3])
    row.text:ClearAllPoints()
    row.text:SetPoint("TOPLEFT", 11, -1)
    if row.rule then row.rule:Hide() end
    local sw = Engrave(row, row.text, folded, nil, dun and DUN.mark or BRASS)
    if row.SetHitRectInsets then row:SetHitRectInsets(0, math.max(0, (row:GetWidth() or 0) - sw - 11), 0, 0) end
end

-- the tracker's header (Tracker.lua's DrawHeader): the zone's name engraved, its count quiet after it
function ns.TrackerHeadMore(header, zone, count, map)
    header.text:ClearAllPoints()
    if not ns.OneLog() then
        header.text:SetPoint("TOPLEFT")
        header.text:SetAlpha(1)   -- (dim only with One log, below)
        Unengrave(header)
        header.oneCrestW = nil
        for _, t in ipairs(header.oneCrest or {}) do t:Hide() end
        if header.oneDiaBtn then header.oneDiaBtn:Hide() end
        return
    end
    local font, size, flags = header.text:GetFont()
    if font then header.text:SetFont(font, math.max(10, (size or 13) - 1), flags or "") end
    -- (the other zones' heads wear these letters, HeadAsLog)
    local hf = HEADS.font or {}
    hf[1], hf[2], hf[3] = font, math.max(10, (size or 13) - 1), flags or ""
    HEADS.font = hf
    -- (no quest tracked here: the zone's name alone, no "0", its words and rule dim; Tracker.lua writes no "No tracked
    -- quests here" under it. The user, 7 Dec, to "The empty zone is one quiet line": "yes please". The strength is set
    -- every draw, both ways: full again the moment a quest here is tracked. The hover's lift only changes the colour)
    local empty = tonumber(count) == 0
    local after = empty and "" or ("    |cff9a8c6a" .. (count or "") .. "|r")
    header.text:SetAlpha(empty and 0.55 or 1)
    header.text:SetText(Spaced(zone or "") .. after)
    local dun = ns.OneLogInDungeon()
    header.oneMark = dun and DUN.mark or BRASS   -- (the diamond's, the rule's and the sign's ink)
    local c = header.oneLit and (dun and DUN.lit or HEAD_LIT) or (dun and DUN.words or HEAD_WORDS)
    header.text:SetTextColor(c[1], c[2], c[3])
    header.text:SetPoint("TOPLEFT", 12, -2)
    if header.rule then header.rule:Hide() end
    -- (every quest's objectives folded: a dash, as a folded place in the log. The user, 29 Nov: "should close the
    -- diamond into a \"-\" too")
    -- (the zone's people's crest right after the name and its count, small, the rule starting after it: the log's foot
    -- and the rail wear the same crests, WorldPanel.lua's W.crests. The user, 5 Dec, of mockups/one-look/head-crest-1.jpg:
    -- "try one in darkshore, option 1" (A, "After the count"). A zone with no crest (the compass's) shows none)
    header.oneCrestW = nil
    for _, t in ipairs(header.oneCrest or {}) do t:Hide() end
    -- (a long name: its letters close up, then plain, until it ends before what stands after it)
    local function Fit(room)
        if (header.text:GetStringWidth() or 0) <= room then return end
        local up = (zone or ""):upper()
        for _, form in ipairs({ (up:gsub(" ", "   ")), up }) do
            header.text:SetText(form .. after)
            if (header.text:GetStringWidth() or 0) <= room then return end
        end
    end
    do
        local W, crest, m = ns.WorldLog, nil, map
        for _ = 1, 4 do
            if not (m and W and W.crestOf and W.crests) then break end
            if W.crestOf[m] then crest = W.crests[W.crestOf[m]] break end
            local info = C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(m)
            if not info or (info.mapType or 0) <= 2 then break end
            m = info.parentMapID
        end
        -- (hidden: the user, 6 Dec, "SW crest really doesnt work in the tracker. Too detailed", then, the simpler badges
        -- shelved ("cba developing these today"), "Hide the emblems from tracker btw". The log's foot and the rail keep
        -- theirs. Kept behind ns.TrackerHeadCrest for a badge another day: mockups/one-look/badges-1.png)
        if ns.TrackerHeadCrest and crest and W.PutCrest and crest.box then
            if not header.oneCrest then
                header.oneCrest = {}
                for i = 1, 4 do header.oneCrest[i] = header:CreateTexture(nil, "ARTWORK", nil, 2) end
            end
            local _, fsize = header.text:GetFont()
            -- (1.7 x the head's letters, was 1.3: the user, 6 Dec, "Room for a bigger crest on the tracker header?". Then
            -- 2.35, 28 px at 12 pt: "Some crests are hard to make out detail on for this size", and of the sheet
            -- mockups/one-look/head-crest-2.png, "Try G first?" (the crest larger, standing past the letters))
            local h = math.floor((fsize or 12) * 2.35 + 0.5)
            local b = crest.box
            local w = (b[3] - b[1]) * h / (b[4] - b[2])
            -- (a long name: its letters close up until the crest fits before the fold's dash at the right; it ran past
            -- the dash to the edge. The user, 6 Dec, of the head in Stormwind City: "Crest misplaced in SW.")
            local room = (header:GetWidth() or 0) - 12 - 7 - w - 22
            if room > 0 then Fit(room) end
            local sw = math.min(header.text:GetStringWidth() or 0, header.text:GetWidth() or 0)
            local th = header.text:GetStringHeight() or fsize or 12
            -- (still no room with the letters closed: no crest, never one over the dash or past the edge)
            if room > 0 and sw <= room then
                -- (its middle 3 px under the letters' middle: at 28 px it touched the glass's top rule. The user, 6 Dec:
                -- "Touching top rule tho, could need a few pixels nudge down")
                W.PutCrest(header, header.oneCrest, crest, 12 + sw + 7 + w / 2, -(5 + th / 2), h, "TOPLEFT", 1)
                -- (the rail's brighter brass: small, the dark crests go to mud)
                for _, t in ipairs(header.oneCrest) do if t:IsShown() then t:SetVertexColor(1, 0.84, 0.55, 0.85) end end
                header.oneCrestW = math.ceil(w) + 5
            end
        end
        -- (no crest drawn: the name and its count still end before the fold's dash. The fit above ran only with a
        -- crest; the user, 6 Dec, of RUINS OF LORDAERON's head: "the minus is hitting the title, again")
        if not header.oneCrestW then Fit((header:GetWidth() or 0) - 12 - 22) end
    end
    Engrave(header, header.text, ns.TrackerAllFolded and ns.TrackerAllFolded() or false, true, header.oneMark, empty and 0.55 or 1)
    if header.oneMenu then header.oneMenu:Ink(header.oneMenu:IsMouseOver()) end
    -- (drawn again with the head's sign up: the rule still ends at the sign, HeadSign below)
    if header.oneMenu and header.oneMenu:IsShown() and header.oneRule then
        header.oneRule:SetPoint("RIGHT", header.oneMenu, "LEFT", -2, 0)
    end
    -- (the diamond is a button of its own: every quest's objectives shut, or open again, Tracker.lua's
    -- ns.TrackerFoldAll. The user, 29 Nov: "clicking tracker header folds/unfolds titles as now. But clicking the
    -- diamond to its left, opens and closes the objectives of every tracked quest". Under the pointer it goes gold.)
    if not header.oneDiaBtn then
        local b = CreateFrame("Button", nil, header)
        b:SetSize(14, 14)
        b:RegisterForClicks("LeftButtonUp")
        b:SetScript("OnClick", function() if ns.TrackerFoldAll then ns.TrackerFoldAll() end end)
        b:SetScript("OnEnter", function()
            if header.oneDia then header.oneDia:SetVertexColor(1, 0.82, 0, 1) end
        end)
        b:SetScript("OnLeave", function()
            local m = header.oneMark or BRASS
            if header.oneDia then header.oneDia:SetVertexColor(m[1], m[2], m[3], 0.95) end
        end)
        header.oneDiaBtn = b
    end
    header.oneDiaBtn:ClearAllPoints()
    header.oneDiaBtn:SetPoint("CENTER", header.oneDia, "CENTER")
    header.oneDiaBtn:SetFrameLevel(header:GetFrameLevel() + 2)
    header.oneDiaBtn:Show()
    -- (drawn again by its own click while the pointer is still on it: it stays lit. The user: "It also loses its
    -- hoverglow when clicked, which is not what we want")
    if header.oneDiaBtn:IsMouseOver() then header.oneDia:SetVertexColor(1, 0.82, 0, 1) end
end
-- the pointer on the tracker's head (Tracker.lua's header OnEnter/OnLeave): no tooltip, its words a shade up, as the
-- log's links light (true: done here). The user, 29 Nov: "Remove this tooltip. Indicate the hover in another way"
-- The head's small sign, under the pointer: three short lines left of the fold's dash. A click opens the head's menu
-- (ns.TrackerHeadMenu): the order of the list, the closed panel's way back, the rest of its right-click menu. The
-- user, 30 Nov: "Maybe the sign on C \"Gone, sign on tracker\" could be a menu for sortingoptions? By level, proxim,
-- order aquired\"?"
local function HeadSign(header, on)
    local b = header.oneMenu
    -- (the rule after the name ends at the sign while the sign shows, and runs on to its old end when it goes: it ran
    -- straight through the sign. The user, 2 Dec, mockups/dungeon-panel/shots/87.png: "Overlap.")
    local function RuleTo(sign)
        local rl = header.oneRule
        if not (rl and header.text) then return end
        local sw = math.min(header.text:GetStringWidth() or 0, header.text:GetWidth() or 0)
        rl:ClearAllPoints()
        rl:SetPoint("LEFT", header.text, "LEFT", sw + 8 + (header.oneCrestW or 0), 0)
        if sign then rl:SetPoint("RIGHT", sign, "LEFT", -2, 0) else rl:SetPoint("RIGHT", header, "RIGHT", -18, 0) end
    end
    if not (on and CreateFrame and ns.TrackerHeadMenu) then
        if b and not b:IsMouseOver() then
            b:Hide()
            RuleTo(nil)
        end
        return
    end
    if not b then
        b = CreateFrame("Button", nil, header)
        b:SetSize(18, 16)
        b.lines = {}
        for i, w in ipairs({ 9, 9, 6 }) do
            local t = b:CreateTexture(nil, "OVERLAY")
            t:SetTexture("Interface\\Buttons\\WHITE8X8")
            t:SetSize(w, 1)
            t:SetPoint("TOPLEFT", 4, -2 - i * 3)
            b.lines[i] = t
        end
        function b:Ink(lit)
            for _, t in ipairs(self.lines) do
                local m = header.oneMark or BRASS
                if lit then t:SetVertexColor(1, 0.82, 0, 1) else t:SetVertexColor(m[1], m[2], m[3], 0.95) end
            end
        end
        -- (the pointer on the sign is still on the head: its words stay lit, and go out when it leaves by the sign)
        b:SetScript("OnEnter", function(self)
            self:Ink(true)
            ns.TrackerHeadLight(header, true)
        end)
        b:SetScript("OnLeave", function(self)
            self:Ink(false)
            if not header:IsMouseOver() then ns.TrackerHeadLight(header, false) end
        end)
        b:SetScript("OnClick", function() ns.TrackerHeadMenu() end)
        header.oneMenu = b
    end
    b:ClearAllPoints()
    -- (left of the fold's dash, which grows with the head's size: a fixed -16 lay over the dash at a large head)
    if header.fold and header.fold:GetText() then
        b:SetPoint("RIGHT", header.fold, "LEFT", -4, 0)
    else
        b:SetPoint("RIGHT", header, "RIGHT", -16, 0)
    end
    b:SetFrameLevel((header:GetFrameLevel() or 0) + 3)   -- (our own: the head's small button, over the head)
    b:Ink(b:IsMouseOver())
    b:Show()
    RuleTo(b)
end
function ns.TrackerHeadLight(header, on)
    if not ns.OneLog() then return false end
    header.oneLit = on or nil
    local dun = header.oneMark == DUN.mark   -- (as the head was last drawn: inside an instance, the dungeon's red)
    local c = on and (dun and DUN.lit or HEAD_LIT) or (dun and DUN.words or HEAD_WORDS)
    if header.text then header.text:SetTextColor(c[1], c[2], c[3]) end
    HeadSign(header, on and true or false)
    return true
end

-- the quest under the pointer (or the panel's): its rows' bands; nil when none
local litId
-- The fold sign: at the end of a quest's title line while the pointer is on that quest, the heads' own sign (a
-- diamond while its objectives show, a dash while they rest). A click on it shows or hides that quest's objectives;
-- the title then only picks. The user, 30 Nov: "Take a look at the controlscheme on the tracker for showing/hiding
-- objectives. 1 click to pick into panel, click nr 2 shows/hides objectives. Thats messy and feels off.
-- Shift-rightclick is good but its hard to find. Other solutions?", then to the sign: "Yup, you know it. Build away."
local function FoldSign(r, on)
    local b = r.oneFold
    local q = r.quest
    if not (on and r.kind == "quest" and q and q.id and not q.untracked and CreateFrame) then
        if b then b:Hide() end
        return
    end
    if not b then
        b = CreateFrame("Button", nil, r)
        b:SetSize(18, 16)
        b.art = b:CreateTexture(nil, "OVERLAY")
        b.art:SetPoint("CENTER")
        -- (the pointer on the sign is still on the quest: the line's own enter and leave run, so its light and the
        -- map's stay, and go when the pointer leaves by the sign)
        b:SetScript("OnEnter", function(self)
            self.over = true
            self.art:SetVertexColor(1, 0.82, 0, 1)
            local f = r:GetScript("OnEnter")
            if f then pcall(f, r) end
        end)
        b:SetScript("OnLeave", function(self)
            self.over = nil
            self.art:SetVertexColor(BRASS[1], BRASS[2], BRASS[3], 0.95)
            local f = r:GetScript("OnLeave")
            if f then pcall(f, r) end
        end)
        b:SetScript("OnClick", function()
            local quest, c = r.quest, ns.db and ns.db.tracker
            if not (quest and quest.id and c) then return end
            c.folded = c.folded or {}
            c.folded[quest.id] = not c.folded[quest.id] or nil
            if ns.UpdateTracker then ns.UpdateTracker(true) end
            if ns.WorldPanelChanged then pcall(ns.WorldPanelChanged) end
        end)
        r.oneFold = b
    end
    b:ClearAllPoints()
    b:SetPoint("RIGHT", r, "RIGHT", -1, 0)
    b:SetFrameLevel((r:GetFrameLevel() or 0) + 3)   -- (our own: the line's small button, over its line)
    local c = ns.db and ns.db.tracker
    if c and c.folded and c.folded[q.id] then
        b.art:SetTexture("Interface\\Buttons\\WHITE8X8")
        b.art:SetSize(6, 1.5)
    else
        b.art:SetTexture(DIAMOND)
        b.art:SetSize(5, 5)
    end
    if b.over then b.art:SetVertexColor(1, 0.82, 0, 1) else b.art:SetVertexColor(BRASS[1], BRASS[2], BRASS[3], 0.95) end
    b:Show()
end
local function Band(r, on)
    FoldSign(r, on)
    if on and not r.oneBand and ns.SoftBand then r.oneBand = ns.SoftBand(r, 1, { 1, 0.93, 0.78 }, 0.08) end
    if not r.oneBand then return end
    if on then r.oneBand:Lay(r:GetWidth() or 0) end
    r.oneBand:SetShown(on)
end
-- the pointer on a quest's title, or the panel's (Tracker.lua's OnEnter / OnLeave / ns.TrackerPanelHover): true when
-- done here (One log on); else the tracker lights it white as it did
function ns.TrackerLight(row, on)
    if not (ns.OneLog() and row.quest) then return false end
    -- (named for the hover lag's record, /toldmap lag: the tracker's own lights under the pointer. A name only, 30 Nov)
    local t0 = debugprofilestop and ns.CostAdd and debugprofilestop()
    local id = row.quest.id
    if on then litId = id elseif litId == id then litId = nil end
    for _, r in ipairs(ns.trackerRows or {}) do
        if r.quest and r.quest.id == id and r:IsShown() then Band(r, on and true or false) end
    end
    local c = row.color
    if c then
        local k = on and 0.35 or 0
        row.text:SetTextColor(c[1] + (1 - c[1]) * k, c[2] + (1 - c[2]) * k, c[3] + (1 - c[3]) * k)
    end
    if t0 then ns.CostAdd("Hover: tracker's lights", t0) end
    return true
end

-- The game's icons, seated and hushed (the user, 29 Nov, of mockups/told-marks/game-icon-tweaks.jpg: "We should do B C
-- and D"). B: a soft shadow under each, the same picture in black a pixel down and right, so it sits on the glass over
-- bright ground. C: the other quests' icons taken toward the pencil (part grey, warm, a little faint); the quest you are
-- on, ringed, in full colour. Rows are reused: off puts the icon back as the game drew it.
-- The glow behind the quest you are on, on a frame of its own behind the list: the list scrolls, and a scroll frame
-- cuts whatever its lines draw past its edge, so the glow (half an icon past the icon) ended in a straight line under
-- the last line (the user, 29 Nov, read it as "the panel is on top of it again"; the old ring was cut the same way, "Its
-- still cut alittle"). Its own frame reaches the glow's reach past the list's ends and cuts only there, so a line
-- scrolled out of the list takes its glow with it. Under the list's lines (the icon is drawn over it), over the glass.
local function GlowHost(row)
    local content = row.GetParent and row:GetParent()
    local scroll = content and content.GetParent and content:GetParent()
    local frame = scroll and scroll.GetParent and scroll:GetParent()
    if not (frame and scroll.GetFrameLevel and CreateFrame) then return row end
    local host = frame.oneGlowHost
    if not host then
        host = CreateFrame("Frame", nil, frame)
        host:EnableMouse(false)
        if host.SetClipsChildren then host:SetClipsChildren(true) end
        host.inner = CreateFrame("Frame", nil, host)
        host.inner:SetAllPoints(host)
        host.inner:EnableMouse(false)
        frame.oneGlowHost = host
        -- (not the list's child: it goes when the list goes, folded or empty)
        if scroll.HookScript then
            scroll:HookScript("OnHide", function() host:Hide() end)
            scroll:HookScript("OnShow", function() host:Show() end)
        end
        host:SetShown(scroll:IsShown())
    end
    host:ClearAllPoints()
    host:SetPoint("TOPLEFT", scroll, "TOPLEFT", 0, 20)
    host:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", 0, -20)
    local level = math.max(frame:GetFrameLevel() + 1, (content:GetFrameLevel() or 2) - 1)
    host:SetFrameLevel(level)
    host.inner:SetFrameLevel(level)
    return host.inner
end

-- The icon set to the "?" (QMID, INK_H above). Tracker.lua lays it at its square, RIGHT at the column; this keeps that
-- place and size and works from them, so a second call without a new layout lands the same. Off: back to the square.
local function Remask(row, icon, spec)
    local crop = type(spec) == "table" and spec.crop
    if ns.CursorMask then ns.CursorMask(row, icon, type(spec) == "table" and spec.mask and true or false, crop and crop[2], crop and crop[4]) end
end

local function Fit(row, on)
    local icon, spec = row.icon, row.iconSpec
    if not (icon and icon.GetPoint and icon.GetHeight) then return end
    local p, rel, rp, x, y = icon:GetPoint(1)
    local fit = row.oneFit
    if p == "RIGHT" then
        fit = fit or {}
        row.oneFit = fit
        fit.s, fit.rel, fit.rp, fit.x, fit.y, fit.on, fit.spec = icon:GetHeight(), rel, rp, x, y, false, spec
    elseif not (fit and fit.on and fit.spec == spec) then
        if fit then fit.on = false end       -- (laid out anew some other way: the "?" by its own middle)
        return
    end
    local mid = on and type(spec) == "table" and spec.path and MIDDLE[spec.path] or nil
    local s = fit.s or 18
    if not mid then
        if fit.on then
            icon:SetSize(s, s)
            icon:ClearAllPoints()
            icon:SetPoint("RIGHT", fit.rel, fit.rp, fit.x, fit.y)
            fit.on = false
            Remask(row, icon, spec)
        end
        return
    end
    local k = math.min(1, QH / (INK_H[spec.path] or QH))
    icon:SetSize(s * k, s * k)
    icon:ClearAllPoints()
    icon:SetPoint("CENTER", fit.rel, fit.rp, fit.x - s / 2 + (QMID[1] - mid[1] * k) * s, fit.y - (QMID[2] - mid[2] * k) * s)
    fit.on = true
    Remask(row, icon, spec)
end

local function Seat(row, on, full)
    local icon, sh = row.icon, row.oneShade
    if not on then
        if sh then sh:Hide() end
        if row.oneHushed and icon then
            icon:SetVertexColor(1, 1, 1, 1)
            if icon.SetDesaturation then pcall(icon.SetDesaturation, icon, 0) elseif icon.SetDesaturated then icon:SetDesaturated(false) end
            row.oneHushed = nil
        end
        return
    end
    local spec = row.iconSpec
    if not sh then
        sh = row:CreateTexture(nil, "ARTWORK")
        row.oneShade = sh
    end
    local layer, sub = icon:GetDrawLayer()
    sh:SetDrawLayer(layer or "ARTWORK", math.max(-8, (sub or 0) - 1))
    local crop
    if type(spec) == "table" and spec.atlas then
        sh:SetTexCoord(0, 1, 0, 1)
        sh:SetAtlas(spec.atlas)
    elseif type(spec) == "table" then
        crop = spec.crop or { 0, 1, 0, 1 }
        sh:SetTexture(spec.path)
        sh:SetTexCoord(crop[1], crop[2], crop[3], crop[4])
    else
        sh:SetTexture(spec)
        sh:SetTexCoord(0, 1, 0, 1)
    end
    local w, h = icon:GetSize()
    sh:SetSize((w or 18) * 1.06, (h or 18) * 1.06)
    sh:ClearAllPoints()
    sh:SetPoint("CENTER", icon, "CENTER", 1, -1.5)
    sh:SetVertexColor(0, 0, 0, 0.55)
    if ns.CursorMask then ns.CursorMask(row, sh, type(spec) == "table" and spec.mask and true or false, crop and crop[2], crop and crop[4]) end
    sh:Show()
    if full then
        icon:SetVertexColor(1, 1, 1, 1)
        if icon.SetDesaturation then pcall(icon.SetDesaturation, icon, 0) elseif icon.SetDesaturated then icon:SetDesaturated(false) end
    else
        if icon.SetDesaturation then pcall(icon.SetDesaturation, icon, 0.55) elseif icon.SetDesaturated then icon:SetDesaturated(true) end
        icon:SetVertexColor(0.97, 0.93, 0.84, 0.86)
    end
    row.oneHushed = true
end

-- (the pencil over the words, as in the panel: on the row's own layer the game's text was drawn over the strike. The
-- user, 29 Nov: "put the strike on top of the objective text, atm its under")
local function OnTop(row)
    if not (row.GetFrameLevel and CreateFrame) then return row end
    if not row.oneTop then
        row.oneTop = CreateFrame("Frame", nil, row)
        row.oneTop:SetAllPoints(row)
        row.oneTop:EnableMouse(false)
    end
    local want = (row:GetFrameLevel() or 0) + 2
    if row.oneTop:GetFrameLevel() ~= want then row.oneTop:SetFrameLevel(want) end
    return row.oneTop
end
-- Tracker.lua's Draw: is this quest done, though the game does not say so yet? Every thing it asks finished (the one
-- rule, ns.QuestAsks, so a delivery ticked from the start is never done) : true, and the tracker folds its
-- objectives into the way back and its title is struck. The user, 29 Nov, of The Great Tree Provides done with its
-- objectives still listed: "Objectives close and a strike on the questtitle when complete". nil: as the game says.
function ns.TrackerDone(q)
    if not (q and q.id and not q.complete and not q.failed and ns.OneLog() and ns.QuestAsks) then return nil end
    local asks = ns.QuestAsks(q.id)
    if not (asks and #asks > 0) then return nil end
    for _, o in ipairs(asks) do
        if not o.finished then return nil end
    end
    return true
end

-- after a line is laid (Tracker.lua's Line): a finished objective and a finished quest's title are struck, the
-- quest you are on is underlined
function ns.TrackerLineMore(row, kind, quest, extra)
    if ns.OneLogOwnDrag then ns.OneLogOwnDrag(row, kind, quest) end   -- (your own order: a title takes a drag)
    -- (the log's hand, above: heads, the turn-in spot's green, the band of the quest under the pointer)
    if (kind == "area" or kind == "untracked") and ns.OneLog() then
        HeadAsLog(row, kind)
    elseif extra and extra.takeHead and ns.OneLog() then
        -- (the label over the quests not yet taken, Tracker.lua's Draw: plain small capitals set close (spaced out it
        -- would read as one more zone), the header's font file at 0.75 of its size, in the quest panel's foot line's
        -- ink (AsToldPanel.lua's "YOUR OTHER QUESTS": its words GOLD, the count FAINT); no diamond, no rule, no click)
        Unengrave(row)
        local hf = HEADS.font
        local _, size, flags = row.text:GetFont()
        local base = (hf and hf[2]) or (size or 11) + 1
        pcall(row.text.SetFont, row.text, (hf and hf[1]) or STANDARD_TEXT_FONT, math.max(8, math.floor(base * HEADS.label + 0.5)),
            (hf and hf[3]) or flags or "")
        row.text:SetText((row.text:GetText() or ""):upper() .. "  " .. HEADS.labelCount .. tostring(extra.takeHead) .. "|r")
        row.text:SetTextColor(BRASS[1], BRASS[2], BRASS[3])
        row.text:SetAlpha(1)
    else
        -- (a row that was a head before is a quest's line now: its diamond and rule go. The user, 29 Nov, of rules
        -- running out from quest titles and a diamond under a "?": "extending out from the quest titles, which we
        -- don't need")
        Unengrave(row)
    end
    if ns.OneLog() and kind == "objective" and extra and type(extra.flashKey) == "string" and extra.flashKey:find(":done$") then
        row.color, row.countColor = LOG_GREEN, LOG_GREEN
        row.text:SetTextColor(LOG_GREEN[1], LOG_GREEN[2], LOG_GREEN[3])
        if row.count then row.count:SetTextColor(LOG_GREEN[1], LOG_GREEN[2], LOG_GREEN[3]) end
    elseif kind == "objective" and quest and extra and not extra.done and ns.OneLogTogether and ns.OneLogTogether() then
        -- (together with the panel: what is asked in the panel's lettering, its font and its asked colour; the panel
        -- then leaves it to the tracker, AsToldPanel.lua. The user, 29 Nov: "we keep the one on the tracker, in the
        -- panels lettering")
        local _, size, flags = row.text:GetFont()
        pcall(row.text.SetFont, row.text, STANDARD_TEXT_FONT, size or 12, flags or "")
        row.color = ASKED
        row.text:SetTextColor(ASKED[1], ASKED[2], ASKED[3])
    end
    Band(row, (ns.OneLog() and quest and litId ~= nil and quest.id == litId) and true or false)
    local strike, under = false, false
    if ns.OneLog() and quest then
        if kind == "objective" then
            strike = (extra and extra.done and ns.OneLog("pencil")) and true or false
        elseif kind == "quest" then
            -- (done as As told counts it: a quest with nothing to count, called complete from the moment it is taken,
            -- is not struck. The Glowing Fruit, 27 Nov)
            local done = quest.complete
            if done and ns.ToldComplete and quest.id and not quest.doneByAsks then done = ns.ToldComplete(quest.id) end
            -- (struck only on the quest you are on: the "?" says ready, the strike says "this one, done". The user, 29
            -- Nov: "Maybe we just drop that [the dotted arrow of a delivery], and the strike, and show only the strike on
            -- picked quests? Leaving the '?' to show completed.")
            strike = (done and ns.OneLog("pencil") and LeadId() == quest.id) and true or false
            -- (one mark a title: a struck title is not underlined as well. The user, 27 Nov: a finished quest
            -- clicked in the tracker "looks like a doublestrike".)
            -- (the quest you are on is ringed at its icon, struck or not: the ring is not on the title, so it is no
            -- double strike. The user, 29 Nov: "Picking a completed quest, nothing")
            under = (ns.OneLog("mark") and LeadId() == quest.id) and true or false
        end
    end
    local text = row.text:GetText() or ""
    if strike then
        if not row.oneStrike then row.oneStrike = OnTop(row):CreateTexture(nil, "OVERLAY") end
        Stroke(row.oneStrike, row.text, text, (quest.id or 0) + #text)
        -- (one mark a line: the strike says done, no tick or count after it as well)
        -- (the game's tick after it, not the tally: the strokes stay. The user, 29 Nov: "It should keep the tallymarks")
        if kind == "objective" and row.count and (row.count:GetText() or ""):find("ReadyCheck", 1, true) then row.count:SetText("") end
    elseif row.oneStrike then
        row.oneStrike:Hide()
    end
    -- (the quest you are on: its icon ringed by hand, as the map circles its place; where it has no icon, underlined)
    local ringed = false
    local seated = kind == "quest" and quest and not quest.complete and row.icon and row.icon:IsShown() and row.iconSpec
        and ns.ToldMapOn and ns.ToldMapOn("on") and true or false
    Fit(row, seated)
    if row.oneRing then row.oneRing:Hide() end           -- (the ring on the row itself, before the glow's own frame)
    if under and row.icon and row.icon:IsShown() then
        if not row.oneGlow then
            row.oneGlow = GlowHost(row):CreateTexture(nil, "ARTWORK")
            -- (on another frame: it goes when its line goes, a line the tracker no longer needs)
            if row.HookScript then row:HookScript("OnHide", function() row.oneGlow:Hide() end) end
        end
        local ring, w = row.oneGlow, row.icon:GetWidth() or 14
        local iw = w
        -- (a glyph cut out of its square, the "?": the square's size, as every other icon's; one set to the "?" too)
        local spec = row.iconSpec
        if type(spec) == "table" and spec.h then w = (row.icon:GetHeight() or w) / spec.h end
        if row.oneFit and row.oneFit.on and row.oneFit.s then w = row.oneFit.s end
        -- (a warm glow behind the icon, never over it: the pale ring "cuts the icon sometimes". Of the gold ring and the
        -- glow behind, tried in game, the user, 29 Nov: "Gold glow is the one")
        local mid = type(spec) == "table" and MIDDLE[spec.path] or nil
        ring:ClearAllPoints()
        ring:SetPoint("CENTER", row.icon, "CENTER", mid and mid[1] * iw or 0, mid and -mid[2] * iw or 0)
        ring:SetTexture(GlowArt())
        ring:SetTexCoord(0, 1, 0, 1)
        ring:SetBlendMode("ADD")
        ring:SetVertexColor(1, 0.84, 0.5, 0.7)
        ring:SetSize(w * 2.0, w * 2.0)
        ring:Show()
        ringed = true
    elseif row.oneGlow then
        row.oneGlow:Hide()
    end
    -- (the ready "?" as the game draws it, never hushed or shadowed: the user, 29 Nov, "Revert the changes you did to the
    -- '?' to make it more muted. We want them as they were")
    Seat(row, seated, quest and LeadId() == quest.id)
    if under and not ringed and not strike then
        if not row.oneUnder then row.oneUnder = OnTop(row):CreateTexture(nil, "OVERLAY") end
        Stroke(row.oneUnder, row.text, text, (quest.id or 0) + 1, true)
    elseif row.oneUnder then
        row.oneUnder:Hide()
    end
    -- (the dotted arrow after a delivery's title, dropped 29 Nov: the "?" says it)
    if row.oneCarry then row.oneCarry:Hide() end
end

-- The pencil at work (1 Dec) ------------------------------------------------------------------------------------
-- "Print is theirs, pencil is yours", and until now the pencil never moved: a count that went up made the old
-- tracker's line flash gold and the new stroke was simply there. The user, 1 Dec, to "I would draw the stroke in, run
-- the strike left to right, write a new quest's line in, and drop the flash": "COOL! Build one to see in game".
-- In the tracker, with One log and its pencil on:
--   a stroke   the newest stroke of the tally is drawn top to foot (the slash of a five from left to right). The
--              tally is pictures inside a line of text and a picture there cannot be drawn in part, so for that
--              quarter second the last cell of the text is an empty one and two pictures on the row lay the cell
--              instead: the strokes that stood, and the new one growing. Each cell of Media/OneLog/Tally.tga is drawn
--              by hand, so the old strokes of cell 3 are not quite cell 2's: the cell that is laid is the new one.
--   a strike   runs from left to right across a finished line (after its last stroke, where it has a tally).
--   a line     a quest just taken, and the turn-in line of a quest just finished, are written in from the left: the
--              game's own way of bringing a giver's words in (SetAlphaGradient).
-- Tracker.lua's UpdateFlash asks every frame while a line's moment lasts (age: seconds since; nil: over), and does
-- not flash when this answers true. Rows are reused and laid again at any time, so every frame is worked out from
-- what the row holds then; Rest puts back whatever was borrowed.
do
    local DRAW, SLASH, RUN, WRITE = 0.28, 0.36, 0.35, 0.55
    local NEW_AT = { 4, 10, 15, 21 }    -- (where stroke 1 to 4 begins in its 32 px cell; measured from the sheet)
    local CELL = "|T([^|]-Tally):(%d+):(%d+):0:0:256:32:(%d+):(%d+):0:32:(%d+):(%d+):(%d+)|t$"
    local function Out(k) k = math.max(0, math.min(1, k)) return 1 - (1 - k) * (1 - k) end   -- (quick, then settling)
    local function Tex(row, name)
        if not row[name] then row[name] = OnTop(row):CreateTexture(nil, "OVERLAY") end
        return row[name]
    end
    local function Gradient(fs, start, len)
        if fs and fs.SetAlphaGradient then pcall(fs.SetAlphaGradient, fs, start, len) end
    end
    local function Lay(tex, path, c, l, r, t, b, w, h, count, x, top)
        tex:SetTexture(path)
        tex:SetTexCoord(l / 256, r / 256, t, b)
        tex:SetVertexColor(c[1], c[2], c[3], 1)
        tex:SetSize(math.max(0.01, w), math.max(0.01, h))
        tex:ClearAllPoints()
        tex:SetPoint("TOPLEFT", count, "RIGHT", x, top)
        tex:Show()
    end
    -- everything borrowed, back: the count's own text, the two pictures away, the strike whole, the words whole
    local function Rest(row)
        local p = row.onePen
        if not p then return end
        row.onePen = nil
        if p.blank and row.count and row.count:GetText() == p.blank then row.count:SetText(p.final) end
        if row.onePenA then row.onePenA:Hide() end
        if row.onePenB then row.onePenB:Hide() end
        local s = row.oneStrike
        if p.struck and s and s.fullW then
            s:SetWidth(s.fullW)
            s:SetTexCoord(0, 1, s.band / 4, (s.band + 1) / 4)
        end
        if p.wrote then Gradient(row.text, 100000, 1) end
    end
    -- the newest stroke of a tally; returns how long its drawing takes (nil: this line has no tally)
    local function Tally(row, p, age)
        local count = row.count
        if not (count and count:IsShown()) then return nil end
        local txt = count:GetText() or ""
        if p.blank and txt == p.blank then txt = p.final end
        local at, _, path, h, w, l, r, cr, cg, cb = txt:find(CELL)
        if not at then return nil end
        h, w, l, r = tonumber(h), tonumber(w), tonumber(l), tonumber(r)
        local k = math.floor(r / 32 + 0.5)
        if k < 1 or k > 5 or r - l ~= 32 then return nil end
        local dur = k == 5 and SLASH or DRAW
        if age >= dur then
            if p.blank and count:GetText() == p.blank then count:SetText(p.final) end
            p.blank = nil
            if row.onePenA then row.onePenA:Hide() end
            if row.onePenB then row.onePenB:Hide() end
            return dur
        end
        local blank = txt:sub(1, at - 1) .. ("|T%s:%d:%d:0:0:256:32:160:192:0:32:%s:%s:%s|t"):format(path, h, w, cr, cg, cb)
        p.final, p.blank = txt, blank
        if count:GetText() ~= blank then count:SetText(blank) end
        local q = Out(age / dur)
        local c = { tonumber(cr) / 255, tonumber(cg) / 255, tonumber(cb) / 255 }
        local A, B = Tex(row, "onePenA"), Tex(row, "onePenB")
        if k < 5 then
            local x0 = NEW_AT[k]
            -- (the strokes that stood, whole; the new one from its top down)
            Lay(A, path, c, l, l + x0, 0, 1, w * x0 / 32, h, count, -w, h / 2)
            Lay(B, path, c, l + x0, l + 32, 0, q, w * (32 - x0) / 32, h * q, count, -w + w * x0 / 32, h / 2)
        else
            -- (the slash crosses all four: the five from the left as far as it has come, the four beyond it)
            local x = 32 * q
            Lay(A, path, c, 96 + x, 128, 0, 1, w * (32 - x) / 32, h, count, -w + w * x / 32, h / 2)
            Lay(B, path, c, 128, 128 + x, 0, 1, w * x / 32, h, count, -w, h / 2)
        end
        return dur
    end

    function ns.OneLogPencilAt(row, age)
        if not (ns.OneLog() and ns.OneLog("pencil")) then Rest(row) return false end
        local key = row.flashKey
        if not age or type(key) ~= "string" then Rest(row) return true end
        local p = row.onePen
        -- (another line on this row, or the same line counting again before its second was out: from the start)
        if not p or p.key ~= key or age < (p.age or 0) then
            Rest(row)
            p = { key = key }
            row.onePen = p
        end
        p.age = age
        if p.over then return true end
        local busy = false
        if key:find(":new$") or key:find(":done$") then
            local n = #(row.text:GetText() or "")
            if age < WRITE and n > 0 then
                p.wrote = true
                Gradient(row.text, math.floor((n + 4) * age / WRITE), 26)
                busy = true
            end
            if age < 0.1 and not p.said then
                p.said = true
                if ns.PencilSound then pcall(ns.PencilSound) end
            end
        else
            local from = Tally(row, p, age) or 0
            if age < from then busy = true end
            local s = row.oneStrike
            if s and s:IsShown() and s.fullW then
                if age < from + RUN then
                    p.struck = true
                    local q = Out((age - from) / RUN)
                    s:SetWidth(math.max(0.01, s.fullW * q))
                    s:SetTexCoord(0, q, s.band / 4, (s.band + 1) / 4)
                    busy = true
                    if age >= from and not p.said then
                        p.said = true
                        if ns.PencilSound then pcall(ns.PencilSound) end
                    end
                end
            end
        end
        if not busy then
            Rest(row)
            row.onePen = { key = key, age = age, over = true }
        end
        return true
    end
end

-- Your own order, and quests still to take (1 Dec) -----------------------------------------------------------------
-- The user: "currently you cannot really sort the tracker into the order you want to do quests", and "It would kind
-- of be interesting if you could track other things ... quests not even picked up yet"; to "your own order, as a
-- fourth order (drag a title)" and "a quest not yet taken as a 'to take' line in the tracker": "Yeah, easy, lets have
-- it."
--   your own order   a quest's title in the tracker is dragged up or down; a brass rule shows where it will stand.
--                    Letting go writes the order (tracker.ownOrder) and makes it the list's order ("in your own
--                    order" in the head's menu, with the other three). In that order nothing trades places as you
--                    walk, the places' headings stand back, and a finished quest stays where you put it. A title
--                    moves within its own section: in focus, the zone you stand in, or another zone's (6 Dec; before,
--                    only the zone you stand in took a drag).
--   your zones' order (6 Dec) another zone's head is dragged up or down the same way; letting go writes the zones'
--                    order (tracker.zoneOrder, names). The user: "can we make it so click-hold and dragging a subzone
--                    lets one reorganize them in the tracker?" The zone you stand in stays first, under the tracker's
--                    head as ever; a zone never placed comes after the placed ones, A-Z.
--   to take          a quest not in your log is noted from the log (its menu or its page: "track"). It stands at
--                    the tracker's foot while you are in its giver's zone, in the links' brass, "From X." under it;
--                    a click opens its page, a right-click its menu. Taken, it is tracked as any quest and the note
--                    goes; turned in, the note goes.
do
    local function T() return ns.db and ns.db.tracker end
    local LINK = { 0.84, 0.66, 0.38 }

    -- the list `ids` with `id` moved to stand before the entry now at `target` (#ids + 1: last); nil: no change
    function ns.OneLogOwnMoved(ids, id, target)
        local from
        for i, v in ipairs(ids) do if v == id then from = i end end
        if not from or target == from or target == from + 1 then return nil end
        local out = {}
        for i, v in ipairs(ids) do if i ~= from then out[#out + 1] = v end end
        table.insert(out, target > from and target - 1 or target, id)
        return out
    end

    -- the zones' saved order `saved` with `name` moved to stand before the head now at `target` of the heads on screen
    -- `shown` (#shown + 1: after the last). The zones not on screen keep their places among the rest; a zone on screen
    -- never placed joins the order as it stands now. nil: no change
    function ns.OneLogZoneMoved(saved, shown, name, target)
        local from
        for i, v in ipairs(shown) do if v == name then from = i end end
        if not from or target == from or target == from + 1 then return nil end
        local full, seen = {}, {}
        for _, v in ipairs(saved or {}) do
            if type(v) == "string" and not seen[v] then seen[v] = true full[#full + 1] = v end
        end
        for _, v in ipairs(shown) do if not seen[v] then seen[v] = true full[#full + 1] = v end end
        local out = {}
        for _, v in ipairs(full) do if v ~= name then out[#out + 1] = v end end
        local at
        local anchor = shown[target] or shown[#shown]
        for i, v in ipairs(out) do if v == anchor then at = i end end
        if not at then return nil end
        if not shown[target] then at = at + 1 end   -- (after the last head on screen)
        table.insert(out, at, name)
        return out
    end
    -- Tracker.lua's Collect: each placed zone's place (name -> 1, 2, ..); nil: none placed, or One log off (A-Z)
    function ns.OneLogZoneRank()
        local t = T()
        if not (ns.OneLog() and t and type(t.zoneOrder) == "table" and t.zoneOrder[1]) then return nil end
        local rank = {}
        for i, v in ipairs(t.zoneOrder) do if rank[v] == nil then rank[v] = i end end
        return rank
    end

    -- a quest's section of the tracker: in focus, the zone you stand in, or another zone's (6 Dec: "Reorder for quests
    -- doesnt seem to, even tho they used to? Maybe its only on for the zone we're currently in?" A title moves among its
    -- own section's titles, so it lands where the drop line showed)
    local function Section(q)
        if ns.IsFocused and ns.IsFocused(q.id) then return "focus" end
        return q.otherZone or "here"
    end
    local function Titles(sec)   -- the quests' title lines on screen, from the top down (sec: of that section only)
        local out = {}
        for _, r in ipairs(ns.trackerRows or {}) do
            if r:IsShown() and r.kind == "quest" and r.quest and r.oneDrag and r:GetTop()
               and (not sec or Section(r.quest) == sec) then out[#out + 1] = r end
        end
        table.sort(out, function(a, b) return a:GetTop() > b:GetTop() end)
        return out
    end
    local function Heads()       -- other zones' heads on screen, from the top down
        local out = {}
        for _, r in ipairs(ns.trackerRows or {}) do
            if r:IsShown() and r.kind == "area" and r.zoneHead and r.oneDrag and r:GetTop() then out[#out + 1] = r end
        end
        table.sort(out, function(a, b) return a:GetTop() > b:GetTop() end)
        return out
    end
    -- the lowest line of the list, in its own measure (zones: the last zone's lines, not the quests to take under them, nor their label)
    local function Foot(zones)
        local low
        for _, r in ipairs(ns.trackerRows or {}) do
            if r:IsShown() and r:GetBottom() and not (zones and (r.take or r.takeHead)) then low = math.min(low or r:GetBottom(), r:GetBottom()) end
        end
        return low
    end
    local function Target(list, zones)  -- before which title (or head) the pointer stands (#list + 1: after the last)
        local _, y = GetCursorPosition()
        for i, r in ipairs(list) do
            local s = r:GetEffectiveScale()
            local nextTop = list[i + 1] and list[i + 1]:GetTop() or (Foot(zones) or r:GetBottom())
            if y > (r:GetTop() + nextTop) / 2 * s then return i end
        end
        return #list + 1
    end
    local drag, zdrag, rule, dsec   -- (a quest's id and its section, or a zone's name, while it is held)
    local function Rule()
        if rule then return rule end
        rule = CreateFrame("Frame", nil, UIParent)
        rule:SetFrameStrata("TOOLTIP")
        rule.t = rule:CreateTexture(nil, "OVERLAY")
        rule.t:SetTexture("Interface\\Buttons\\WHITE8X8")
        rule.t:SetVertexColor(0.96, 0.82, 0.55, 0.95)
        rule.t:SetAllPoints()
        rule:SetScript("OnUpdate", function(self, elapsed)
            if not (drag or zdrag) then self:Hide() return end
            -- (the button let go where no drag's end came, the tracker hidden under the hand: put away, nothing moved)
            if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
                self.upFor = (self.upFor or 0) + (elapsed or 0)
                if self.upFor > 0.3 then drag, zdrag = nil, nil self:Hide() return end
            else
                self.upFor = 0
            end
            local zones = zdrag ~= nil
            local list = zones and Heads() or Titles(dsec)
            if #list == 0 then return end
            local i = Target(list, zones)
            local r = list[math.min(i, #list)]
            local k = r:GetEffectiveScale() / UIParent:GetEffectiveScale()
            local y = (i <= #list and r:GetTop() + (zones and 3 or 1) or (Foot(zones) or r:GetBottom()) - 2) * k
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", r:GetLeft() * k, y)
            self:SetSize(math.max(20, r:GetWidth() * k), 2)
        end)
        return rule
    end
    local function Start(self)
        if not (ns.OneLog() and self.oneDrag) then return end
        if self.kind == "area" and self.zoneHead then
            zdrag, drag = self.zoneHead, nil
        elseif self.quest then
            drag, zdrag, dsec = self.quest.id, nil, Section(self.quest)
        else
            return
        end
        Rule().upFor = 0
        Rule():Show()
    end
    local function Stop()
        local id, zone, sec = drag, zdrag, dsec
        drag, zdrag, dsec = nil, nil, nil
        if rule then rule:Hide() end
        local t = T()
        if zone and t then
            local list = Heads()
            local shown = {}
            for i, r in ipairs(list) do shown[i] = r.zoneHead end
            local moved = ns.OneLogZoneMoved(t.zoneOrder, shown, zone, Target(list, true))
            if not moved then return end
            t.zoneOrder = moved
            if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
            return
        end
        if not (id and t) then return end
        local list = Titles(sec)
        local ids = {}
        for i, r in ipairs(list) do ids[i] = r.quest.id end
        local moved = ns.OneLogOwnMoved(ids, id, Target(list))
        if not moved then return end
        -- (the whole order: every title on screen top down, then the quests not on screen in the order they had; the
        -- held section's places then take its new order. Each section keeps its own titles' order, the others too)
        local full, seen, inSec = {}, {}, {}
        for _, v in ipairs(ids) do inSec[v] = true end
        for _, r in ipairs(Titles()) do
            local v = r.quest.id
            if not seen[v] then seen[v] = true full[#full + 1] = v end
        end
        -- (a quest turned in never shows a title again: its id is left out, so the order has a ceiling. A quest not in
        -- the log may be one not taken yet: it stays. 8 Dec, the release review)
        local Done = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted
        for _, v in ipairs(t.ownOrder or {}) do
            if not seen[v] and not (Done and Done(v)) then seen[v] = true full[#full + 1] = v end
        end
        local k = 0
        for i, v in ipairs(full) do
            if inSec[v] then k = k + 1 full[i] = moved[k] end
        end
        t.ownOrder, t.sort = full, "own"
        if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    end
    -- a quest's title line takes a drag while One log is on, and another zone's head (Tracker.lua's lines are reused:
    -- asked at every line laid; a head's zone name, row.zoneHead, is set by Tracker.lua's Line before this)
    function ns.OneLogOwnDrag(row, kind, quest)
        if not row.RegisterForDrag then return end
        local title = kind == "quest" and quest and not quest.untracked
        local head = kind == "area" and row.zoneHead
        local on = (ns.OneLog() and (title or head)) and true or false
        if row.oneDrag == on then return end
        row.oneDrag = on
        if on then row:RegisterForDrag("LeftButton") else row:RegisterForDrag() end
        if on and not row.oneDragSet then
            row.oneDragSet = true
            row:SetScript("OnDragStart", Start)
            row:SetScript("OnDragStop", Stop)
        end
    end

    -- quests still to take
    local facts = {}
    function ns.OneLogTakeNoted(id)
        local t = T()
        return (t and t.toTake and t.toTake[id]) and true or false
    end
    function ns.OneLogTakeNote(id, on)
        local t = T()
        if not (t and id) then return end
        t.toTake = t.toTake or {}
        if on == nil then on = not t.toTake[id] end
        t.toTake[id] = on and true or nil
        if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    end
    -- the noted quests whose giver stands in the zone you are in (or is not known): for Tracker.lua's foot
    function ns.OneLogToTake()
        local t, W = T(), ns.WorldLog
        if not (ns.OneLog() and W and t and t.toTake and next(t.toTake)) then return nil end
        local here = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        here = here and W.ZoneMap and W.ZoneMap(here) or here
        local out = {}
        for id in pairs(t.toTake) do
            if W.IsDone(id) then
                t.toTake[id] = nil
            elseif W.IsHeld(id) then
                -- (taken: tracked as any quest, the note goes)
                t.toTake[id] = nil
                if ns.TrackedQuests and W.ToggleTrack and not ns.TrackedQuests()[id] then pcall(W.ToggleTrack, id) end
            else
                local f = facts[id]
                if not f then
                    local who, map = W.Giver(id)
                    local lvl = tonumber(ns.QuestLevelOf and ns.QuestLevelOf(id)) or 0
                    local r, g, b = 1, 0.82, 0
                    if lvl > 0 and GetQuestDifficultyColor then
                        local ok, c = pcall(GetQuestDifficultyColor, lvl)
                        if ok and c and c.r then r, g, b = ns.OneLogLevelColour(c.r, c.g, c.b) end
                    end
                    f = { id = id, title = W.Title(id), who = who, map = map, level = lvl > 0 and tostring(lvl) or nil,
                          levelColor = { r, g, b }, color = LINK, from = who and ("From " .. who .. ".") or "Not taken yet." }
                    facts[id] = f
                end
                if not f.map or f.map == here then out[#out + 1] = f end
            end
        end
        table.sort(out, function(a, b)
            if (tonumber(a.level) or 0) ~= (tonumber(b.level) or 0) then return (tonumber(a.level) or 0) < (tonumber(b.level) or 0) end
            return a.title < b.title
        end)
        return out
    end
    function ns.OneLogTakeClick(id, button)
        if button == "RightButton" then
            if not ns.QuillMenu then return end
            local items = { { "open quest in the log", function() if ns.OpenQuest then pcall(ns.OpenQuest, id) end end } }
            if ns.FindQuestOnMap then items[#items + 1] = { "find on map", function() pcall(ns.FindQuestOnMap, id) end } end
            items[#items + 1] = { "stop tracking", function() ns.OneLogTakeNote(id, false) end }
            return ns.QuillMenu(items)
        end
        if ns.OpenQuest then pcall(ns.OpenQuest, id) end
    end
end

-- Who in the party has the quest too (1 Dec) ----------------------------------------------------------------------
-- The user, to "Who in the party has the quest. A small dot a member by the title. Nothing reads this today": "THIS we
-- need". The game answers it for the four of a party (not a raid: its quests are not shared there). A dot a member
-- after the quest's name, in the member's class colour, in the tracker and the log's lists; their names in words on
-- the log's page and under the pointer on the tracker's title. What a member has DONE of it the game does not tell.
-- Asked many times a draw, so kept per quest until the party or a member's log changes.
do
    local DOT = (ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")) .. "PartyDot"
    local kept = {}
    local function Has(unit, id)
        local QL = ns.QuestLogPretend or C_QuestLog
        if QL and QL.IsUnitOnQuest then
            local ok, on = pcall(QL.IsUnitOnQuest, unit, id)
            if ok then return on and true or false end
        end
        -- (an older client asks by the quest's line in your own log)
        if IsUnitOnQuest and GetQuestLogIndexByID then
            local ok, i = pcall(GetQuestLogIndexByID, id)
            if ok and i and i > 0 then
                local ok2, on = pcall(IsUnitOnQuest, i, unit)
                return ok2 and on and true or false
            end
        end
        return false
    end
    -- the members who have it: { name, r, g, b } each; an empty list alone or in a raid
    function ns.OneLogParty(id)
        local out = kept[id]
        if out then return out end
        out = {}
        if id and ns.OneLog() and IsInGroup and IsInGroup() and not (IsInRaid and IsInRaid()) and UnitExists then
            for i = 1, 4 do
                local u = "party" .. i
                if UnitExists(u) and Has(u, id) then
                    local _, class = UnitClass(u)
                    local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
                    out[#out + 1] = { UnitName(u) or "?", c and c.r or 0.8, c and c.g or 0.8, c and c.b or 0.8 }
                end
            end
        end
        if id then kept[id] = out end
        return out
    end
    -- after a quest's name in a list: a dot a member, or ""
    function ns.OneLogPartyDots(id)
        local list = ns.OneLogParty(id)
        if #list == 0 then return "" end
        if not list.dots then
            local t = { "  " }
            for _, m in ipairs(list) do
                t[#t + 1] = ("|T%s:8:8:0:0:16:16:0:16:0:16:%d:%d:%d|t"):format(DOT, m[2] * 255, m[3] * 255, m[4] * 255)
            end
            list.dots = table.concat(t)
        end
        return list.dots
    end
    -- in words: "Anna has this quest too.", "Anna and Borin have this quest too."; nil when nobody has
    function ns.OneLogPartyLine(id)
        local list = ns.OneLogParty(id)
        local n = #list
        if n == 0 then return nil end
        if n == 1 then return list[1][1] .. " has this quest too." end
        local names = {}
        for i = 1, n - 1 do names[i] = list[i][1] end
        return table.concat(names, ", ") .. " and " .. list[n][1] .. " have this quest too."
    end
    -- the party changed, or a member's log did: asked anew, and the lists drawn again (once for a burst of events).
    -- In a raid (a battleground is one) ns.OneLogParty asks no unit and answers none: an event there clears what is
    -- kept and draws again only when a member's dot or line was showing (the group just became a raid), else nothing.
    -- In a 40-man battleground the roster and the members' logs change all the time: each was a redraw of the tracker
    -- and the log half a second later (the release review's code critic, 8 Dec)
    local soon
    function ns.OneLogPartyChanged()
        local had = next(kept) ~= nil
        if IsInRaid and IsInRaid() then
            if not had then return end
            local showing = false
            for _, list in pairs(kept) do if #list > 0 then showing = true break end end
            kept = {}
            if soon or not showing then return end
        else
            kept = {}
            if soon or not (had or (IsInGroup and IsInGroup())) then return end
        end
        if not (C_Timer and C_Timer.After) then return end
        soon = true
        C_Timer.After(0.5, function()
            soon = nil
            if not ns.OneLog() then return end
            if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
            if ns.WorldPanelChanged then pcall(ns.WorldPanelChanged) end
        end)
    end
    if CreateFrame then
        local f = CreateFrame("Frame")
        for _, e in ipairs({ "GROUP_ROSTER_UPDATE", "UNIT_QUEST_LOG_CHANGED", "PLAYER_ENTERING_WORLD" }) do
            if f.RegisterEvent then pcall(f.RegisterEvent, f, e) end
        end
        -- (a member's log counts only for the units ns.OneLogParty asks: not the player, a target, a nameplate, a raid's)
        local ASKED = { party1 = true, party2 = true, party3 = true, party4 = true }
        if f.SetScript then
            f:SetScript("OnEvent", function(_, e, unit)
                if e == "UNIT_QUEST_LOG_CHANGED" and not ASKED[unit] then return end
                ns.OneLogPartyChanged()
            end)
        end
    end
end

-- a click on a quest's title in the tracker: when it is not the quest you are picked on, it becomes that (true: the
-- click is used up); clicked again, it lets go.
function ns.TrackerPick(id)
    if not (id and ns.OneLog("pick") and ns.ToldPanelPick and ns.ToldNow) then return false end
    -- (6 Dec, the user: "We have leftclick on a quest in the tracker to "pick" it in the panel. I think a repeated
    -- left click should release it too". The quest picked by hand lets go, as a click on the map's quest does
    -- (AsTold.lua): the panel follows where you are again. The quest you are on only by where you stand: a click
    -- picks it, below)
    if LeadId() == id and ns.ToldLeadHow and ns.ToldLeadHow(id) ~= "follows" and ns.ToldUnpick then
        ns.ToldUnpick()
        if ns.UpdateTracker then ns.UpdateTracker(true) end
        return true
    end
    -- (before: a click on the quest you were on did nothing, 30 Nov: "1 click to pick into panel, click nr 2
    -- shows/hides objectives. Thats messy and feels off". Its objectives stay the fold sign's, Shift and right-click's
    -- and the menu's; the second click is the letting go now)
    for _, it in ipairs(ns.ToldNow()) do
        if it.id == id then
            -- (its words go up into the panel's title as it turns: the same line, grown, below)
            if ns.OneLogTitleUp then pcall(ns.OneLogTitleUp, id) end
            ns.ToldPanelPick(id)
            if ns.UpdateTracker then ns.UpdateTracker(true) end
            return true
        end
    end
    return false
end

-- The same line, grown ------------------------------------------------------------------------------------------
-- (1A of the ideas page, mockups/one-look/ideas-3.html. The user, 29 Nov, asked whether the panel becomes the log or
-- only looks like it: "Real log. Rightclick shrinks to panel again only from that quest's page for that opening".)
-- The quest panel opens the log alone at a quest's page: a pane of glass grows from the panel's box to the log's,
-- the quest's title travels from the panel's title onto the page's and takes its size, then the real log is there.
-- A right-click on that page, in that opening, runs it back into the panel and the log closes (WorldPanel.lua's
-- LogBack asks ns.OneLogShrink). With the log already up it turns to the page as before, no growing. A click on a
-- tracker title that makes it the quest you are on sends its title up into the panel the same way (no glass).
-- The house's motion: 0.45 s for a size, eased, nothing bounces.
local GROW_T = 0.45
local grown            -- { id }: the log alone opened by the panel at this quest's page, this opening
local ghost
-- a frame's (or text's) box in UIParent's units: left, top, width, height. into: a table to fill in place of a new one
-- (the glass watch's, every frame: never kept past the frame)
local function Box(f, into)
    if not (f and f.GetLeft and UIParent) then return nil end
    local s = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local l, t, w, h = f:GetLeft(), f:GetTop(), f:GetWidth(), f:GetHeight()
    if not (l and t and w and h) then return nil end
    if into then
        into[1], into[2], into[3], into[4] = l * s, t * s, w * s, h * s
        return into, s
    end
    return { l * s, t * s, w * s, h * s }, s
end
local function Ghost()
    if ghost then return ghost end
    ghost = CreateFrame("Frame", nil, UIParent)
    ghost:SetFrameStrata("DIALOG")
    ghost.glass = ghost:CreateTexture(nil, "BACKGROUND")
    ghost.glass:SetAllPoints()
    ghost.glass:SetColorTexture(0.055, 0.07, 0.04, 0.86)
    ghost.rule = ghost:CreateTexture(nil, "ARTWORK")
    ghost.rule:SetColorTexture(0.77, 0.60, 0.23, 0.8)
    ghost.rule:SetHeight(1)
    ghost.rule:SetPoint("TOPLEFT")
    ghost.rule:SetPoint("TOPRIGHT")
    ghost.title = ghost:CreateFontString(nil, "OVERLAY")
    ghost.title:SetJustifyH("LEFT")
    ghost.title:SetWordWrap(false)
    ghost.title:SetShadowColor(0, 0, 0, 1)
    ghost.title:SetShadowOffset(1, -1)
    ghost:Hide()
    return ghost
end
local function Ease(k) return k < 0.5 and 2 * k * k or 1 - (2 - 2 * k) ^ 2 / 2 end
-- the glass from box a to box b (nil: no glass), the title from ta to tb ({ x, y, size, colour }); then done()
local function Travel(a, b, ta, tb, text, font, done)
    local g = Ghost()
    g.glass:SetShown(a ~= nil)
    g.rule:SetShown(a ~= nil)
    g.title:SetText(text or "")
    local t = 0
    local function At(k)
        local function L(x, y) return x + (y - x) * k end
        if a then
            g:ClearAllPoints()
            g:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", L(a[1], b[1]), L(a[2], b[2]))
            g:SetSize(math.max(1, L(a[3], b[3])), math.max(1, L(a[4], b[4])))
        else
            g:ClearAllPoints()
            g:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", tb[1], tb[2])
            g:SetSize(1, 1)
        end
        pcall(g.title.SetFont, g.title, font or STANDARD_TEXT_FONT, math.max(6, L(ta[3], tb[3])), "")
        local c1, c2 = ta[4], tb[4]
        g.title:SetTextColor(L(c1[1], c2[1]), L(c1[2], c2[2]), L(c1[3], c2[3]))
        g.title:ClearAllPoints()
        g.title:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", L(ta[1], tb[1]), L(ta[2], tb[2]))
    end
    At(0)
    g:SetAlpha(1)
    g:Show()
    g:SetScript("OnUpdate", function(self, e)
        t = t + e
        At(Ease(math.min(1, t / GROW_T)))
        if t >= GROW_T then
            self:SetScript("OnUpdate", nil)
            self:Hide()
            if done then pcall(done) end
        end
    end)
end
-- the log comes in under the glass's last place, quickly (it is there already, at alpha 0)
local function Reveal(f)
    if not f then return end
    local t = 0
    local fader = Ghost().fader or CreateFrame("Frame")
    Ghost().fader = fader
    fader:SetScript("OnUpdate", function(self, e)
        t = t + e
        local k = math.min(1, t / 0.15)
        f:SetAlpha(k)
        if k >= 1 then self:SetScript("OnUpdate", nil) end
    end)
end
local TITLE_GOLD = { 1, 0.82, 0 }
local function PanelTitleAt(box, s)   -- (the panel's title: its padding in, at its title size)
    return { box[1] + 14 * s, box[2] - 9 * s, 13 * s, TITLE_GOLD }
end
local function PageTitleAt(id, fallback)
    local fs = ns.WorldPanelPageTitle and ns.WorldPanelPageTitle()
    local box, s = Box(fs)
    if not box then return { fallback[1] + 24, fallback[2] - 40, 16, TITLE_GOLD } end
    local font, size = fs:GetFont()
    size = (size or 16) * s
    -- (the page writes the level first, "[9]  ": the title lands after it)
    local level = ns.QuestLevelOf and ns.QuestLevelOf(id)
    local skip = 0
    if level then
        local g = Ghost()
        pcall(g.title.SetFont, g.title, font or STANDARD_TEXT_FONT, size, "")
        g.title:SetText("[" .. level .. "]  ")
        skip = g.title:GetStringWidth() or 0
    end
    return { box[1] + skip, box[2], size, TITLE_GOLD }, font
end

-- the panel's link and menu item "open quest in the log": true when it grew the log out of the panel
function ns.OneLogGrow(id)
    local W = ns.WorldLog
    if not (id and ns.OneLog() and W and W.Alone and W.AloneOpen and W.Parts and C_Timer) then return false end
    if W.Alone() or (ns.WorldMapUp and ns.WorldMapUp()) then return false end   -- (up already: it turns to the page)
    local pf = _G.WaymarkToldPanel
    local from, ps = Box(pf and pf:IsShown() and pf or nil)
    if not from then return false end
    if not (pcall(ns.OpenQuest, id) and W.Alone()) then return false end
    local log = W.Parts()
    if not log then return true end
    log:SetAlpha(0)
    grown = { id = id }
    -- (the panel goes while its log is up: both on screen say the same thing twice. The user, 29 Nov: "we hide the
    -- panel while the log is open from that state, escape or right click, shrinks the log down to the panel again")
    ns.toldPanelAway = true
    if ns.ToldSettingChanged then pcall(ns.ToldSettingChanged) end
    C_Timer.After(1.5, function() if log:GetAlpha() < 1 and not (ghost and ghost:IsShown()) then log:SetAlpha(1) end end)   -- (never left unseen)
    local title = W.Title and W.Title(id) or ""
    C_Timer.After(0, function()   -- (the page laid out a frame later)
        local to = Box(log)
        if not to then log:SetAlpha(1) return end
        local tb, font = PageTitleAt(id, to)
        Travel(from, to, PanelTitleAt(from, ps), tb, title, font, function() Reveal(log) end)
    end)
    return true
end

-- the panel back from being the log: shown again, fading in as the glass comes down into it (from: the log's box)
local function PanelBack(from, ta, font, title)
    ns.toldPanelAway = nil
    if ns.ToldSettingChanged then pcall(ns.ToldSettingChanged) end
    local pf = _G.WaymarkToldPanel
    local to, ps = Box(pf and pf:IsShown() and pf or nil)
    if from and ta and to then Travel(from, to, ta, PanelTitleAt(to, ps), title, font) end
end

-- WorldPanel.lua's LogBack, on a quest's page: the panel grew the log at this page in this opening, so it goes back
-- into the panel and the log closes (true). Anything else: false, and the log steps back as it always did.
function ns.OneLogShrink(page)
    local W = ns.WorldLog
    if not (grown and grown.id == page and W and W.Alone and W.Alone() and W.AloneClose) then return false end
    pcall(W.AloneClose)   -- (shrinks it: below)
    return true
end

-- The log the panel grew, shut any way (Escape, its X, L, a controller's B, the right-click above): it shrinks back
-- into the panel. W.AloneClose wrapped here, once: every way the log alone shuts calls it by name. The map opened
-- with M takes the log beside it instead (no AloneClose): the panel then simply comes back (the watch, below).
do
    local W = ns.WorldLog
    if W and W.AloneClose and not W.oneLogWrapped then
        local close = W.AloneClose
        W.oneLogWrapped = true
        W.AloneClose = function(...)
            local was = grown and W.Alone and W.Alone() and grown or nil
            local from, ta, font, title
            if was then
                grown = nil
                from = Box(W.Parts and W.Parts())
                if from then ta, font = PageTitleAt(was.id, from) end
                title = W.Title and W.Title(was.id) or ""
            end
            local r = close(...)
            if was then PanelBack(from, ta, font, title) end
            return r
        end
    end
end

-- a tracker title that became the quest you are on: its words go up into the panel's title (ns.TrackerPick)
function ns.OneLogTitleUp(id)
    local pf = _G.WaymarkToldPanel
    local to, ps = Box(pf and pf:IsShown() and pf or nil)
    if not to then return end
    for _, r in ipairs(ns.trackerRows or {}) do
        if r.kind == "quest" and r.quest and r.quest.id == id and r:IsShown() and r.text then
            local box, s = Box(r.text)
            if not box then return end
            local font, size = r.text:GetFont()
            local c = r.color or TITLE_GOLD
            Travel(nil, nil, { box[1], box[2], (size or 12) * s, c }, PanelTitleAt(to, ps), r.text:GetText() or "", font)
            return
        end
    end
end

-- the tracker's underline follows the quest you are on (it changes with the ground you walk onto)
local seenLead
local watch = CreateFrame("Frame")
local since = 0
watch:SetScript("OnUpdate", function(_, e)
    since = since + e
    if since < 0.5 then return end
    since = 0
    -- (the log the panel grew, closed any way: that opening is over)
    -- (the map opened with M takes the log beside it: the panel comes back. The user, 29 Nov, unsure: "clicking M,
    -- with the log open, something to consider is if the panel goes back or not at that point". Back: the log is the
    -- map's now, not the panel's page.)
    if grown and not (ns.WorldLog and ns.WorldLog.Alone and ns.WorldLog.Alone()) then
        grown = nil
        PanelBack()
    elseif ns.toldPanelAway and not grown then
        PanelBack()   -- (never left away)
    end
    if not ns.db then return end
    local id = ns.OneLog("mark") and LeadId() or nil
    if id ~= seenLead then
        seenLead = id
        if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    end
end)

-- The panel and the tracker together ------------------------------------------------------------------------------
-- (the user, 29 Nov, of the ideas page: "A: seam that closes. This drag could make it into C. D. The tracker into the
-- panel. Doing the D dock could turn it into B. We can have both." And: "No to the drawer, it makes the panel an
-- acessory to the tracker.") Not "docked": that word is the map's (the user, 29 Nov: "should we call it something
-- else? Because docked is, the map"). Said "together" here; the player reads only "part from the tracker".
--   side   the panel let go against the tracker's side hangs there, top to top: one glass, two columns (C). The
--          panel dragged away: they part.
--   under  the tracker let go by its head on the panel hangs under it, as wide as its glass, the panel heading it (B).
--          Dragged out by its head: they part. The tracker glides with the panel as the panel grows.
-- One glass under both, the panel's own: its colour, its soft edges, its brass rule across the top, the zone's light
-- (the panel lends its glass while together, ns.ToldPanelGlass). The user, 29 Nov: "it should match the backdrop,
-- identically and to the panel". As tall as the lines are, not the tracker's frame. No seam while dragging (the
-- user: "probably no seam, to be honest"). Only with One log on and the tracker on its own (not attached to the
-- map). The panel's menu: "part from the tracker". Saved: onelog.dock ("over" / "side" / "under"), dockLeft.
-- Joined as it comes (slice 4 of the move out of the Lab, 7 Dec; the user: "the tracker shown, joined, in Simple,
-- Creator's and Questing"): dock nil reads as "over", the panel under the tracker, wherever the tracker is shown and
-- on its own and the panel is on. A pair parted by hand (dragged apart, the menu's "part from the tracker", or a
-- tracker lost off the screen) saves dock = false, which stays parted across reloads; let go together again saves the
-- kind. A tracker attached to the map or hidden is never joined.
local NEAR = 36            -- (screen pixels: how close the edges must come)
local PANEL_EDGE = 18      -- (AsToldPanel.lua's EDGE: the glass fading out right of the panel's words)
local function AsItComes()
    local db = ns.db
    local t, told = db and db.tracker, db and db.told
    if t and t.shown and t.detached and told and told.on and told.panel ~= false then return "over" end
    return nil
end
local function Dock()
    if not ns.OneLog() then return nil end
    local d = Cfg().dock
    if d == nil then return AsItComes() end
    return d or nil
end
local function Free() return ns.db and ns.db.tracker and ns.db.tracker.detached and _G.WaymarkTracker or nil end

-- AsToldPanel.lua's Place: the panel hung on the tracker's side (true), else placed as before
function ns.OneLogDockPanel(panel)
    local d = Dock()
    local t = (d == "side" or d == "over") and Free()
    if not t then return false end
    if select(2, t:GetPoint(1)) == panel then return false end   -- (never hung on what hangs on it)
    panel:ClearAllPoints()
    if d == "over" then
        -- (the panel hung under the tracker, as wide as it is: its own growing moves nothing but its foot. The user,
        -- 29 Nov, of the tracker under the panel: "makes things move around. Alot! Lets try it the other way around too")
        -- (a little air under the tracker's last line: the panel's top cut it. The user, 29 Nov: "Top of panel
        -- cutting bottom tracker title")
        -- (tucked up into the tracker's own bottom padding: the gap was the two paddings, the user 29 Nov: "Red area can
        -- shrink, when panel is attached to tracker, and give lower quest on tracker more space")
        panel:SetPoint("TOPLEFT", t, "BOTTOMLEFT", 0, (t.onePad or 6) - 2)
    elseif Cfg().dockLeft then
        panel:SetPoint("TOPRIGHT", t, "TOPLEFT", PANEL_EDGE, 0)
    else
        panel:SetPoint("TOPLEFT", t, "TOPRIGHT", 0, 0)
    end
    return true
end
-- Tracker.lua's Place, on its own: the tracker hung under the panel, as wide as the panel's glass (true)
function ns.OneLogDockTracker(frame)
    local p = Dock() == "under" and _G.WaymarkToldPanel
    if not p then return false end
    if select(2, p:GetPoint(1)) == frame then return false end   -- (never hung on what hangs on it)
    frame:ClearAllPoints()
    frame:SetPoint("TOPLEFT", p, "BOTTOMLEFT", 0, 0)
    local w = ((p:GetWidth() or 300) - PANEL_EDGE) * p:GetEffectiveScale() / frame:GetEffectiveScale()
    frame:SetWidth(math.max(120, w))
    return true
end

-- the foot of the tracker's lines on screen (its frame keeps the height it was given unless the panel hangs under it)
local function LinesFoot(t, tb)
    local low = tb[2] - 30
    for _, r in ipairs(ns.trackerRows or {}) do
        if r:IsShown() then
            local b = Box(r)
            if b then low = math.min(low, b[2] - b[4]) end
        end
    end
    return math.max(tb[2] - tb[4], low - 8)
end
-- what a let-go near the other joins: "side" (and true for the panel at the tracker's left), "under" (the tracker
-- under the panel) or "over" (the panel under the tracker); nil when none. Edge to edge, whichever is dragged and
-- wherever it is held: the nearest pair of edges within NEAR wins. (Was: a dragged panel tested its top edge only,
-- and a dragged tracker a point by its head, where the pointer holds it. The user, 30 Nov: "If you drag the panel not
-- at the upper edge of its frame, you won't even get the connecting line ... It seems like it follows the cursor
-- position and not the actual frame edge.")
local function Near(who)
    -- (only a dragged panel joins: a tracker set down beside the panel stays its own. The user, 30 Nov: "Maybe we let
    -- only a paneldrag connect them. that way avoid addicental connects being frustrating when positioning them near
    -- eachother")
    if who ~= "panel" then return nil end
    if Dock() then return nil end   -- (still together: the one dragged carries the other)
    local t, p = Free(), _G.WaymarkToldPanel
    if not (ns.OneLog() and t and t:IsShown() and p and p:IsShown()) then return nil end
    local tb, pb = Box(t), Box(p)
    if not (tb and pb) then return nil end
    local ps = p:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local tLeft, tRight, tTop, tFoot = tb[1], tb[1] + tb[3], tb[2], LinesFoot(t, tb)
    local pLeft, pRight, pTop, pFoot = pb[1], pb[1] + pb[3] - PANEL_EDGE * ps, pb[2], pb[2] - pb[4]
    local best, kind, left = NEAR, nil, nil
    local function Try(d, k, l)
        d = math.abs(d)
        if d < best then best, kind, left = d, k, l end
    end
    -- (an edge of the tracker the dungeon panel hangs on is taken: DungeonPanel.lua, "left", "right" or "top")
    local taken = ns.DungeonPanelJoin and ns.DungeonPanelJoin() or nil
    -- (side by side: the two overlap top to bottom)
    if pTop > tFoot and pFoot < tTop then
        if taken ~= "right" then Try(pLeft - tRight, "side", false) end
        if taken ~= "left" then Try(pRight - tLeft, "side", true) end
    end
    -- (one above the other: the two overlap across)
    if pLeft < tRight and pRight > tLeft then
        Try(pTop - tFoot, "over")    -- (the panel's top at the foot of the tracker's lines)
        if taken ~= "top" then Try(pFoot - tTop, "under") end   -- (the panel's foot at the tracker's top)
    end
    return kind, left
end

local function Replace()
    -- (one leaving the other stays where it is on screen: its own place is taken from there, not from before)
    local p, t = _G.WaymarkToldPanel, _G.WaymarkTracker
    if p and Dock() ~= "side" and Dock() ~= "over" and t and select(2, p:GetPoint(1)) == t and ns.ToldCfg then
        local r, top, s = p:GetRight(), p:GetTop(), p:GetScale() or 1
        if r and top then ns.ToldCfg().panelAt = { r * s, top * s } end
    end
    if t and Dock() ~= "under" and p and select(2, t:GetPoint(1)) == p and ns.db and ns.db.tracker then
        local l, top = t:GetLeft(), t:GetTop()
        local s = t:GetEffectiveScale() / UIParent:GetEffectiveScale()
        if l and top then ns.db.tracker.pos = { x = l * s, y = top * s } end
    end
    if ns.ToldPanelPlace then pcall(ns.ToldPanelPlace) end
    if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    -- (the panel says what is asked again, or leaves it to the tracker: ns.OneLogTrackerShows)
    if ns.ToldSettingChanged then pcall(ns.ToldSettingChanged) end
end
-- While a drag comes near, a rule where they would join: the panel's own brass rule, one pixel, fading out at both
-- ends, across the tracker's foot (over), along the panel's foot (under) or down the edge (side); it fades in over
-- 0.3 s and goes at the let-go. The user, 29 Nov: "Lets add a rule line where the splice is when dragging them" (a
-- bright seam was turned down before: "either no seam or the seam is ... like one of the rules")
-- (30 Nov: the rule lies on the one that stays, never on the one dragged, and that one wears a faint rule on each
-- edge that can take the other for the whole drag, so it shows where they join before the drag is near. The user:
-- "dragging either the tracker or the frame, should highlight the rule for splicing them on the other, so it shows
-- visually". Before, three of the six joins drew the rule on the dragged one, and nothing showed until 36 px.)
-- (30 Nov, later: both a third brighter, the faint rules 0.35 to 0.46 and the lit edge's brass lifted by 1.3. The
-- user: "Could up the glow on the rule highlighting when dragging panel 30% maybe.")
local HINT = 0.46
local function Rule(c)
    local f = CreateFrame("Frame", nil, UIParent)
    f:SetFrameStrata("HIGH")
    c = c or { 0.73, 0.55, 0.32 }
    f.a = f:CreateTexture(nil, "OVERLAY")
    f.b = f:CreateTexture(nil, "OVERLAY")
    for _, t in ipairs({ f.a, f.b }) do t:SetTexture("Interface\\Buttons\\WHITE8X8") end
    function f:Lay(vertical)
        if self.vertical == vertical then return end
        self.vertical = vertical
        local way = vertical and "VERTICAL" or "HORIZONTAL"
        -- (a vertical gradient runs bottom to top: the lower half rises, the upper half falls)
        for k, t in ipairs({ self.a, self.b }) do
            local from, to = k == 1 and 0 or 0.95, k == 1 and 0.95 or 0
            t:SetVertexColor(1, 1, 1, 1)
            if not (CreateColor and t.SetGradient and pcall(t.SetGradient, t, way, CreateColor(c[1], c[2], c[3], from), CreateColor(c[1], c[2], c[3], to))) then
                t:SetVertexColor(c[1], c[2], c[3], 0.6)
            end
            t:ClearAllPoints()
        end
        if vertical then
            self.a:SetPoint("BOTTOMLEFT") self.a:SetPoint("TOPRIGHT", self, "RIGHT")
            self.b:SetPoint("TOPLEFT") self.b:SetPoint("BOTTOMRIGHT", self, "RIGHT")
        else
            self.a:SetPoint("TOPLEFT") self.a:SetPoint("BOTTOMRIGHT", self, "BOTTOM")
            self.b:SetPoint("TOPRIGHT") self.b:SetPoint("BOTTOMLEFT", self, "BOTTOM")
        end
    end
    f:SetAlpha(0)
    f:Hide()
    return f
end
-- (the dungeon panel's own join with the tracker, DungeonPanel.lua: the same rule while it is dragged, and what
-- it must know of this pair: how the quest panel hangs, at which side, and the tracker standing free)
ns.OneLogRule = Rule
function ns.OneLogJoinState() return Dock(), Cfg().dockLeft, Free() end
local splice, hints
local function Splice()
    if not splice then splice = Rule({ 0.95, 0.72, 0.42 }) end
    return splice
end
local function Hints()   -- (the left, right, top and foot of the one that stays)
    if not hints then hints = { Rule(), Rule(), Rule(), Rule() } end
    return hints
end
local dragging
local spliceWatch = CreateFrame("Frame")
spliceWatch:Hide()
spliceWatch:SetScript("OnUpdate", function(self, e)
    local f = Splice()
    local kind, left = Near(dragging)
    local t, p = Free(), _G.WaymarkToldPanel
    local apart = dragging == "panel" and not Dock() and ns.OneLog() and t and t:IsShown() and p and p:IsShown()
    local tb, pb = apart and Box(t) or nil, apart and Box(p) or nil
    local sl, sr, st, sf   -- (the one that stays: its left, right, top and foot on the screen)
    if tb and pb then
        if dragging == "panel" then
            sl, sr, st, sf = tb[1], tb[1] + tb[3], tb[2], LinesFoot(t, tb)
        else
            local ps = p:GetEffectiveScale() / UIParent:GetEffectiveScale()
            sl, sr, st, sf = pb[1], pb[1] + pb[3] - PANEL_EDGE * ps, pb[2], pb[2] - pb[4]
        end
    end
    local hs = Hints()
    if sl then
        local at = self.at
        if not (at and at[1] == sl and at[2] == sr and at[3] == st and at[4] == sf) then
            self.at = { sl, sr, st, sf }
            local w, h = math.max(1, sr - sl), math.max(1, st - sf)
            for i, r in ipairs(hs) do
                r:ClearAllPoints()
                r:Lay(i <= 2)
                if i <= 2 then
                    r:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", i == 1 and sl or sr, st)
                    r:SetSize(1, h)
                else
                    r:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sl, i == 3 and st or sf)
                    r:SetSize(w, 1)
                end
                r:Show()
            end
        end
    end
    local ha = math.max(0, math.min(HINT, hs[1]:GetAlpha() + (sl and 1 or -1) * HINT * e / 0.3))
    for _, r in ipairs(hs) do
        r:SetAlpha(ha)
        if ha <= 0 then r:Hide() end
    end
    if kind and sl then
        f:ClearAllPoints()
        if kind == "side" then
            -- (left: the panel at the tracker's left. The tracker's left edge, or the panel's right one)
            local x
            if dragging == "panel" then x = left and sl or sr else x = left and sr or sl end
            f:Lay(true)
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, st)
            f:SetSize(2, math.max(1, st - sf))
        else
            -- (over: the panel's top at the tracker's foot. under: the panel's foot at the tracker's top)
            local y
            if dragging == "panel" then y = kind == "over" and sf or st else y = kind == "over" and st or sf end
            f:Lay(false)
            f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sl, y)
            f:SetSize(math.max(1, sr - sl), 2)
        end
        f:Show()
    end
    local a = math.max(0, math.min(1, f:GetAlpha() + ((kind and sl) and 1 or -1) * e / 0.3))
    f:SetAlpha(a)
    if a <= 0 then f:Hide() end
end)

-- a drag begins (AsToldPanel.lua, Tracker.lua's DragStart): the one dragged out of the pair parts from it
function ns.OneLogDockDrag(who)
    local d = Dock()
    -- (parted by hand: false, kept parted across reloads; nil would read as joined, Dock)
    if (who == "panel" and (d == "side" or d == "over")) or (who == "tracker" and d == "under") then Cfg().dock = false end
    dragging = who
    spliceWatch:Show()
end
-- the drag let go: together when near (true), and both placed again
function ns.OneLogDockDrop(who)
    dragging = nil
    spliceWatch:Hide()
    if splice then splice:SetAlpha(0) splice:Hide() end
    if hints then for _, r in ipairs(hints) do r:SetAlpha(0) r:Hide() end end
    spliceWatch.at = nil
    local kind, left = Near(who)
    if kind then
        Cfg().dock = kind
        Cfg().dockLeft = left and true or nil
    end
    Replace()
    return kind ~= nil
end
-- together, and the tracker shows this quest's objectives (AsToldPanel.lua leaves them to it then)
function ns.OneLogTrackerShows(id)
    local t = Dock() and Free()
    if not (id and t and t:IsVisible()) then return false end
    for _, r in ipairs(ns.trackerRows or {}) do
        if r.kind == "objective" and r.quest and r.quest.id == id and r:IsShown() then return true end
    end
    return false
end
-- together, and the tracker lists this quest (AsToldPanel.lua's list leaves it out then: said once)
function ns.OneLogTrackerLists(id)
    local t = Dock() and Free()
    if not (id and t and t:IsVisible()) then return false end
    for _, r in ipairs(ns.trackerRows or {}) do
        if r.kind == "quest" and r.quest and r.quest.id == id and r:IsShown() then return true end
    end
    return false
end
-- the panel hangs under the tracker (Tracker.lua's Draw: the tracker as tall as its lines, so the panel starts there)
function ns.OneLogTrackerFits()
    -- (any way together: the pair sizes itself, the tracker as tall as its lines; Tracker.lua drops its grip)
    return (Dock() and Free()) and true or false
end
-- Together, how much of the tracker shows is the player's: a divider along its foot (the seam, with the panel under
-- it), dragged up or down; the rest scrolls with the wheel, and a small brass arrow says where more lines lie. A
-- right-click on the divider: all its lines again. Kept (onelog.show, the tracker's height in its own units). The
-- user, 30 Nov, of a tracker with 17 quests over the panel: "What if we just have a way, (a divider that shows on
-- hover? Something else?), that lets you size how much of the tracker shows, while they are connected? A small small
-- bronze arrow to indicate scroll, maybe. That way, we can have many quests tracked, but dont have to have the panel
-- be 1 mile long." The divider's rule shows under the pointer only.
-- The order of the list never changes for it: the quest you are on is brought into view by a glide of the list
-- (ns.TrackerShowQuest, when it changes and the pointer is not on the tracker), never by a new sort.
local sizer
local function Sizer(t)
    if sizer then return sizer end
    local b = CreateFrame("Button", nil, t)
    b:SetHeight(9)
    b:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT", 0, 0)
    b:SetPoint("BOTTOMRIGHT", t, "BOTTOMRIGHT", 0, 0)
    b:SetFrameLevel((t:GetFrameLevel() or 0) + 20)   -- (our own: the tracker's divider, over the tracker's own rows)
    b:RegisterForClicks("RightButtonUp")
    b.rule = Rule()
    b.rule:SetParent(b)
    do   -- (our own rule, in the tracker's own strata: Rule() makes its rules high, for the drag)
        local st = t.GetFrameStrata and t:GetFrameStrata()
        if st then b.rule:SetFrameStrata(st) end
    end
    b.rule:ClearAllPoints()
    b.rule:SetPoint("LEFT", b, "LEFT", 8, 0)
    b.rule:SetPoint("RIGHT", b, "RIGHT", -8, 0)
    b.rule:SetHeight(1)
    b.rule:Lay(false)
    b.rule:Show()
    -- (the height set here is the tracker's own too: pulled apart it keeps what it showed, where it took its corner
    -- grip's old height back. The user, 30 Nov: "The tracker resize is great. It should save the new height as the
    -- tracker's height when unpaired or not?" One way only: the grip's height, set apart, does not come back into
    -- the pair, which stays as tall as its lines until the divider is used (the user, 29 Nov, of the grip's height
    -- in the pair: "The second quest objective of the lowest quest in the tracker hides behind a scroll").)
    local function Keep()
        local c, h = ns.db and ns.db.tracker, t:GetHeight()
        if c and h and h > 0 then c.freeHeight = math.max(60, math.min(1000, math.floor(h + 0.5))) end
    end
    b:SetScript("OnEnter", function(self) self.rule:SetAlpha(0.9) end)
    b:SetScript("OnLeave", function(self) if not self.sizing then self.rule:SetAlpha(0) end end)
    b:SetScript("OnMouseDown", function(self, button) if button == "LeftButton" then self.sizing = true end end)
    b:SetScript("OnMouseUp", function(self)
        if self.sizing then Keep() end
        self.sizing = nil
        if not self:IsMouseOver() then self.rule:SetAlpha(0) end
    end)
    b:SetScript("OnClick", function()
        Cfg().show = nil
        if ns.TrackerFitHeight then ns.TrackerFitHeight() end
        Keep()
    end)
    b:SetScript("OnUpdate", function(self)
        if not self.sizing then return end
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then
            self.sizing = nil
            return
        end
        local top, fs = t:GetTop(), t:GetEffectiveScale()
        local _, y = GetCursorPosition()
        if not (top and y and fs and fs > 0) then return end
        local h = top - y / fs + 4
        local want = t.oneWant or h
        Cfg().show = (h < want - 6) and math.max(90, h) or nil   -- (dragged down past its last line: all of it again)
        if ns.TrackerFitHeight then ns.TrackerFitHeight() end
    end)
    sizer = b
    return b
end
local marks
function ns.OneLogScrollMarks(frame, scroll, y, max)
    local on = Dock() and Free() == frame
    if not marks then
        if not on then return end
        marks = {}
        for i = 1, 2 do
            local m = frame:CreateTexture(nil, "OVERLAY")
            m:SetTexture((ns.ONELOG_MEDIA or ((ns.MEDIA or "") .. "OneLog\\")) .. "ScrollArrow")
            m:SetSize(10, 10)
            m:SetVertexColor(BRASS[1], BRASS[2], BRASS[3], 0.9)
            marks[i] = m
        end
        marks[1]:SetTexCoord(0, 1, 1, 0)   -- (the same arrow, pointing up)
        marks[1]:SetPoint("BOTTOM", scroll, "TOP", 0, -4)
        marks[2]:SetPoint("BOTTOM", frame, "BOTTOM", 0, -1)
    end
    marks[1]:SetShown(on and y > 0.5 and true or false)
    marks[2]:SetShown(on and max - y > 0.5 and true or false)
end
-- Together, how tall the tracker may be (Tracker.lua's Draw, and ns.TrackerFitHeight as the panel grows): never past
-- the screen's foot, and with the panel hung under it, the panel's height left free there. The game holds the panel
-- on the screen, so under a tracker that reached the foot it was pushed up over the tracker's last lines. The user,
-- 30 Nov: "Gets lengthy with lots tracked, and doubles on itself when it hits the frame edge". The tracker keeps its
-- top; its last lines scroll (the wheel), as a tracker on its own does at its grip's height.
function ns.OneLogTrackerCap(frame, wanted)
    local d = Dock()
    if not (d and wanted and frame and Free() == frame) then return wanted end
    Sizer(frame):Show()
    -- (never under three lines; the dungeon panel's room at the tracker's top is not added on top of the user's height:
    -- the panel's section is held to that height less the zone's head and a quest, DungeonPanel.lua)
    local least = 90
    local show = Cfg().show
    if show then wanted = math.min(wanted, math.max(least, show)) end
    local top, fs = frame:GetTop(), frame:GetEffectiveScale()
    if not (top and fs and fs > 0) then return wanted end
    -- (8 px of air: the panel grows a few pixels a frame as it unfolds, and this is read a frame behind it)
    local room = top * fs - 8
    local p = d == "over" and _G.WaymarkToldPanel
    if p and p:IsShown() and p:GetHeight() then
        room = room - p:GetHeight() * p:GetEffectiveScale() + ((frame.onePad or 6) - 2) * fs
    end
    return math.min(wanted, math.max(least, room / fs))   -- (never taller than its lines, never under three lines)
end
-- the panel hung under the tracker (AsToldPanel.lua's Lay: its first line nearer its top, the tracker just above)
function ns.OneLogPanelUnder()
    return (Dock() == "over" and Free()) and true or false
end
-- the tracker's width with the panel hung under it: the panel's glass, one column (Tracker.lua's Place); nil otherwise
function ns.OneLogTrackerWidth(frame)
    local p = Dock() == "over" and Free() and _G.WaymarkToldPanel
    if not (p and p:GetWidth()) then return nil end
    return math.max(120, (p:GetWidth() - PANEL_EDGE) * p:GetEffectiveScale() / frame:GetEffectiveScale())
end
-- together with the tracker (Tracker.lua: no band under its words then)
function ns.OneLogTogether()
    return (Dock() and Free()) and true or false
end
-- The tracker lies on One log's glass: together with the panel, and since 1 Dec on its own too, wherever it stands
-- free. The panel, the map's tooltip and the log had the dark glass with the zone's light; the tracker apart still wore
-- its old background and a band under its words. The user, to "The tracker on its own lacks the family's glass":
-- "Yes, need it". Tracker.lua then draws no background, border or band of its own. Attached to the map it is as it was.
function ns.OneLogTrackerOnGlass()
    return (ns.OneLog() and Free()) and true or false
end
-- the pointer on the tracker the panel is together with (AsToldPanel.lua: still the panel, nothing folds)
function ns.OneLogPairOver()
    local t = Dock() and Free()
    return (t and t:IsVisible() and t:IsMouseOver()) and true or false
end

-- The tracker's fold as the panel moves (Tracker.lua's head click). The panel: words fade over 0.3 s, its height eases
-- over 0.45 s (AsToldPanel.lua's FADE and GROW, smoothstep). Folding: the list fades out, then the height comes in;
-- unfolding: the height goes out and the list fades in behind it. True: done here.
local FOLD_FADE, FOLD_GROW = 0.3, 0.45
local folder = CreateFrame("Frame")
function ns.TrackerFoldMotion(frame, scroll, collapsed, toggle)
    if not (ns.OneLog() and frame and scroll) then return false end
    local function Ease(k) return k * k * (3 - 2 * k) end
    local function Height(from, after)
        local to = frame:GetHeight()
        if not (from and to) or math.abs(from - to) < 1 then if after then after() end return end
        frame:SetHeight(from)
        frame.oneFolding = true   -- (the one glass follows the frame, not the lines, meanwhile: TrackerFoot)
        local t = 0
        folder:SetScript("OnUpdate", function(self, e)
            t = t + e
            local k = Ease(math.min(1, t / FOLD_GROW))
            frame:SetHeight(from + (to - from) * k)
            if after and t >= FOLD_GROW * 0.35 then local a = after after = nil a() end
            if t >= FOLD_GROW then
                self:SetScript("OnUpdate", nil)
                frame:SetHeight(to)
                frame.oneFolding = nil
            end
        end)
    end
    local function Fade(a, b, done)
        local t = 0
        scroll:SetAlpha(a)
        local f = scroll.oneFader or CreateFrame("Frame")
        scroll.oneFader = f
        f:SetScript("OnUpdate", function(self, e)
            t = t + e
            local k = math.min(1, t / FOLD_FADE)
            scroll:SetAlpha(a + (b - a) * k)
            if k >= 1 then self:SetScript("OnUpdate", nil) if done then done() end end
        end)
    end
    local from = frame:GetHeight()
    if collapsed then
        -- (unfolding: out to its height, the words coming in behind it)
        toggle()
        scroll:SetAlpha(0)
        Height(from, function() Fade(0, 1) end)
    else
        -- (folding: the words go first, then it comes in)
        Fade(1, 0, function()
            toggle()
            scroll:SetAlpha(1)
            Height(from)
        end)
    end
    return true
end

-- the panel's menu: a way apart that a player can read
function ns.OneLogDockMenu(items)
    if not Dock() then return end
    items[#items + 1] = { "part from the tracker", function()
        Cfg().dock = false   -- (parted by hand: stays parted, Dock)
        Replace()
    end }
end

-- the one glass: the panel's own recipe (AsToldPanel.lua's Build and Light) laid under both, in UIParent's measure
local GR, GG, GB, GA = 0.055, 0.06, 0.07, 0.78
local BRASS_RULE = { 0.73, 0.55, 0.32 }
local LIGHT_A, TEXEL = 0.5, 1.35
local glass
local function Glass()
    if glass then return glass end
    local g = CreateFrame("Frame", nil, UIParent)
    g:SetFrameStrata("BACKGROUND")
    g:SetFrameLevel(1)
    local function Tex(layer, sub)
        local x = g:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
        x:SetTexture("Interface\\Buttons\\WHITE8X8")
        return x
    end
    local function Grad(x, way, c, a, z)
        x:SetVertexColor(1, 1, 1, 1)
        if not (CreateColor and x.SetGradient and pcall(x.SetGradient, x, way, CreateColor(c[1], c[2], c[3], a), CreateColor(c[1], c[2], c[3], z))) then
            x:SetVertexColor(c[1], c[2], c[3], (a + z) / 2)
        end
    end
    local G = { GR, GG, GB }
    g.back = Tex()
    g.back:SetVertexColor(GR, GG, GB, GA)
    g.back:SetAllPoints()
    g.left = Tex()
    g.left:SetPoint("TOPRIGHT", g, "TOPLEFT")
    g.left:SetPoint("BOTTOMRIGHT", g, "BOTTOMLEFT")
    g.left:SetWidth(10)
    Grad(g.left, "HORIZONTAL", G, 0, GA)
    g.right = Tex()
    g.right:SetPoint("TOPLEFT", g, "TOPRIGHT")
    g.right:SetPoint("BOTTOMLEFT", g, "BOTTOMRIGHT")
    g.right:SetWidth(PANEL_EDGE)
    Grad(g.right, "HORIZONTAL", G, GA, 0)
    g.under = Tex()
    g.under:SetPoint("TOPLEFT", g, "BOTTOMLEFT")
    g.under:SetPoint("TOPRIGHT", g, "BOTTOMRIGHT")
    g.under:SetHeight(10)
    Grad(g.under, "VERTICAL", G, 0, GA)
    -- (the two lower corners in thin rows, each fading both ways, as the panel's own: the side fades and the foot's
    -- met in a notch with hard edges. The user, 29 Nov: "Bottom edges of the glass panel getting kinda hard and
    -- cornery when tracker is attached ... visible on light background")
    local ROWS, step = 6, 10 / 6
    for i = 0, ROWS - 1 do
        local a = GA * (1 - (i + 0.5) / ROWS)
        local l = Tex()
        l:SetSize(10, step)
        l:SetPoint("TOPRIGHT", g, "BOTTOMLEFT", 0, -i * step)
        Grad(l, "HORIZONTAL", G, 0, a)
        local r = Tex()
        r:SetSize(PANEL_EDGE, step)
        r:SetPoint("TOPLEFT", g, "BOTTOMRIGHT", 0, -i * step)
        Grad(r, "HORIZONTAL", G, a, 0)
    end
    g.rule = Tex("BORDER")
    g.rule:SetVertexColor(BRASS_RULE[1], BRASS_RULE[2], BRASS_RULE[3], 0.95)
    g.rule:SetPoint("TOPLEFT")
    g.rule:SetPoint("TOPRIGHT")
    g.rule:SetHeight(1)
    g.ruleL = Tex("BORDER")
    g.ruleL:SetSize(10, 1)
    g.ruleL:SetPoint("TOPRIGHT", g, "TOPLEFT")
    Grad(g.ruleL, "HORIZONTAL", BRASS_RULE, 0, 0.95)
    g.ruleR = Tex("BORDER")
    g.ruleR:SetSize(PANEL_EDGE, 1)
    g.ruleR:SetPoint("TOPLEFT", g, "TOPRIGHT")
    Grad(g.ruleR, "HORIZONTAL", BRASS_RULE, 0.95, 0)
    g.light = g:CreateTexture(nil, "BACKGROUND", nil, 4)
    g.light:SetTexture((ns.MEDIA or "") .. "World\\WorldSweep")
    g.light:SetAllPoints()
    g.lightR = g:CreateTexture(nil, "BACKGROUND", nil, 4)
    g.lightR:SetTexture((ns.MEDIA or "") .. "World\\WorldSweep")
    g.lightR:SetAllPoints(g.right)
    g:Hide()
    glass = g
    return g
end
-- the zone's light in it, at the panel's measure (k: the panel's size against UIParent's); inside an instance (dun)
-- the dungeon panel's low red light in its place
local function GlassLight(g, w, h, k, dun)
    local tint = ns.OneLog("light") and (dun and DUN.mark or ns.WorldZoneTint and ns.WorldZoneTint())
    if not tint then g.light:Hide() g.lightR:Hide() return end
    local la = dun and DUN.light or LIGHT_A
    local u0 = 1 - math.min(1, (w / k + PANEL_EDGE) / TEXEL / 256)
    local um = 1 - PANEL_EDGE / TEXEL / 256
    local v = math.min(1, h / k / TEXEL / 512)
    local r, gg, b = tint[1] * 0.8, tint[2] * 0.8, tint[3] * 0.8
    g.light:SetTexCoord(u0, um, 0, v)
    g.light:SetVertexColor(r, gg, b, la)
    g.lightR:SetTexCoord(um, 1, 0, v)
    g.lightR:SetVertexColor(1, 1, 1, 1)
    local c1 = CreateColor and CreateColor(r, gg, b, la)
    local c2 = CreateColor and CreateColor(r, gg, b, 0)
    if not (c1 and g.lightR.SetGradient and pcall(g.lightR.SetGradient, g.lightR, "HORIZONTAL", c1, c2)) then g.lightR:SetVertexColor(r, gg, b, la / 2) end
    g.light:Show()
    g.lightR:Show()
end
-- the tracker's lines' foot on screen (not its frame's, which keeps the height it was given)
local function TrackerFoot(t, tb, into)
    if t.oneFolding then return tb[2] - tb[4] end   -- (folding or unfolding: the frame's own foot, easing)
    local low = tb[2] - 30
    for _, r in ipairs(ns.trackerRows or {}) do
        if r:IsShown() then
            local b = Box(r, into)
            if b then low = math.min(low, b[2] - b[4]) end
        end
    end
    return math.max(tb[2] - tb[4], low - 8)
end
local glassWatch = CreateFrame("Frame")
local panelTop, movedAt = nil, 0
-- the panel was moved by the tracker it hangs on a moment ago (AsToldPanel.lua: it waits before folding). The user,
-- 29 Nov: "When untracking a quest from the panels fold down with shiftclick. The tracker gets shorter, panel
-- follows, mouse ends up outside, and the panel folds shut. Either we need a delay, or some other solution."
function ns.OneLogJustMoved()
    return Dock() ~= nil and GetTime() - movedAt < 1.2
end
local glassSince, lostFor = 0, 0
-- (the glass is laid only when something it follows moved: the two frames' places and sizes, their alphas, the
-- tracker's lines, the zone. Every frame it reads only where the two frames are; twice a second it also measures the
-- tracker's lines and asks the zone. Was: every frame it measured every line, asked the zone's tint and laid the glass
-- (review 2, 30 Nov). tools/onelog_glass_check.lua counts it; /onelog glass times it in game.)
glassWatch.seen = {}
-- the one glass is laid and the dungeon panel's box is in it (that panel lays no glass of its own then)
function ns.OneLogGlassHolds()
    return (glass and glass:IsShown() and glassWatch.seen.xl ~= nil) and true or false
end
glassWatch.cost = { on = false }
ns.OneLogGlassCost = glassWatch.cost   -- (/onelog glass, Lab/OneLogDev.lua, times the watch through it)
-- (into or out of an instance: looked at on the next frame, not at the next half second, so the red comes and goes at
-- once; the tracker's heads are drawn again by Tracker.lua's own events)
glassWatch:RegisterEvent("PLAYER_ENTERING_WORLD")
glassWatch:RegisterEvent("ZONE_CHANGED_NEW_AREA")
glassWatch:SetScript("OnEvent", function() glassSince = 0.5 end)
-- (Near and Bare are made once here, not at every frame: the release review's code critic, 8 Dec, "a closure a frame".
-- Bare and the boxes' two tables are fields of the watch: no new local in this file's main chunk)
local GlassSame
do
local function Near(a, b) return a and b and math.abs(a - b) < 0.01 end
GlassSame = function(s, tb, pb, pa, ta, foot, k, xb)
    if not (Near(s.l, tb[1]) and Near(s.t, tb[2]) and Near(s.w, tb[3]) and Near(s.h, tb[4]) and Near(s.foot, foot)
            and Near(s.pa, pa) and Near(s.ta, ta) and Near(s.k, k)) then return false end
    if (xb ~= nil) ~= (s.xl ~= nil) then return false end
    if xb and not (Near(s.xl, xb[1]) and Near(s.xt, xb[2]) and Near(s.xw, xb[3]) and Near(s.xh, xb[4])) then return false end
    if (pb ~= nil) ~= (s.pl ~= nil) then return false end
    return not pb or (Near(s.pl, pb[1]) and Near(s.pt, pb[2]) and Near(s.pw, pb[3]) and Near(s.ph, pb[4]))
end
end
-- (the panel lends its glass only once the one glass is laid, below: never left bare. The user, 29 Nov: "With the
-- tracker on, panel is seethrough, and no tracker on my screen")
glassWatch.Bare = function()
    if glass then glass:Hide() end
    if ns.ToldPanelGlass then pcall(ns.ToldPanelGlass, true) end
end
glassWatch.tb, glassWatch.pb, glassWatch.rb = {}, {}, {}   -- (the tracker's, the panel's and a line's box, filled again each frame)
glassWatch:SetScript("OnUpdate", function(self, e)
    -- (every frame while together, so the glass follows the panel's growing; twice a second otherwise)
    glassSince = glassSince + e
    if not (glass and glass:IsShown()) and glassSince < 0.5 then return end
    local tick = glassSince >= 0.5
    if tick then glassSince = 0 end
    local cost = self.cost
    local c0 = cost.on and debugprofilestop and debugprofilestop()
    local t, p = _G.WaymarkTracker, _G.WaymarkToldPanel
    local free = Free()
    local d = free and Dock() or nil
    -- (on its own, 1 Dec: the same glass under the tracker alone; the panel keeps its own and is not looked at here)
    local alone = (free and not d and ns.OneLog()) and true or false
    if alone then
        p = nil
        if sizer then sizer:Hide() end
    end
    if not ((d or alone) and t) then
        if sizer then sizer:Hide() end
        if glass then glass:Hide() end
        if ns.ToldPanelGlass and ns.toldGlassAway then pcall(ns.ToldPanelGlass, true) end
        return
    end
    -- (put back together after a reload, when one was built before the other)
    if (d == "side" or d == "over") and p and select(2, p:GetPoint(1)) ~= t then
        if ns.ToldPanelPlace then pcall(ns.ToldPanelPlace) end
    elseif d == "under" and p and select(2, t:GetPoint(1)) ~= p and not t.bfiMoving then
        if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    end
    local Bare = self.Bare
    -- (a tracker that is up but has no place on the screen, hung on what it cannot hang on: back on its own, so it
    -- is never lost)
    -- (for two seconds on end: just after a reload a frame has no place for a moment)
    if t:IsShown() and not Box(t, self.tb) and not t.bfiMoving then
        lostFor = lostFor + 0.5
        if lostFor >= 2 then
            lostFor = 0
            Cfg().dock = false   -- (parted: nil would join it again at once, Dock)
            Replace()
        end
        Bare()
        return
    end
    lostFor = 0
    -- (the panel moved by the tracker's change, not by the pointer: noted, so the panel waits a moment before it takes
    -- the pointer as gone, ns.OneLogJustMoved)
    local ptop = p and p:GetTop()
    if ptop and panelTop and math.abs(ptop - panelTop) > 1 and not dragging then movedAt = GetTime() end
    panelTop = ptop
    local pOn = p and p:IsVisible() and p:GetAlpha() > 0.05
    local tOn = t:IsVisible() and t:GetAlpha() > 0.05
    local tb = tOn and Box(t, self.tb) or nil
    if not tb then Bare() return end
    -- (the tracker's lines reach this far under its top: measured twice a second, or when its frame changed size, or
    -- while it folds; between, the lines move with the frame)
    local s = self.seen
    -- (the quest you are on changed: brought into view in a tracker made short, unless the pointer is on the tracker)
    if tick then
        local lead = LeadId()
        if lead ~= s.lead then
            s.lead = lead
            if lead and ns.TrackerShowQuest and not t:IsMouseOver() then ns.TrackerShowQuest(lead) end
        end
    end
    local fold = t.oneFolding
    if tick or fold or not s.depth or s.foldWas or not (s.w and math.abs(s.w - tb[3]) < 0.01 and math.abs(s.h - tb[4]) < 0.01) then
        s.depth = tb[2] - TrackerFoot(t, tb, self.rb)
        s.map = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
        s.lit = ns.OneLog("light")
        s.dun = ns.OneLogInDungeon()   -- (inside a dungeon or raid: the red light and rule)
    end
    s.foldWas = fold
    local foot = tb[2] - s.depth
    local k = pOn and p:GetEffectiveScale() / UIParent:GetEffectiveScale() or 1
    local pb = pOn and Box(p, self.pb) or nil
    local pa, ta = pOn and p:GetAlpha() or 0, t:GetAlpha()
    -- (the dungeon panel hung on the tracker, DungeonPanel.lua: its box lies on this glass too, one glass under
    -- all of them; that panel then lays none of its own, ns.OneLogGlassHolds)
    local xb = ns.DungeonPanelJoined and ns.DungeonPanelJoined() or nil
    local laidFor = s.mapLaid == s.map and s.litLaid == s.lit and s.dunLaid == s.dun
    -- (the dungeon panel the tracker's first section, DungeonPanel.lua: the glass's top rule is its dusty red, gold
    -- again when it leaves. The user, 2 Dec: "Top golden rule stays the trackers, doesnt give way to red". And inside
    -- a dungeon or raid, 5 Dec, with the heads and the light)
    if glass then
        local red = (s.dun or (ns.DungeonPanelJoin and ns.DungeonPanelJoin() == "top")) and true or false
        if glass.ruleRed ~= red then
            glass.ruleRed = red
            local c = red and { 0.86, 0.40, 0.30 } or BRASS_RULE
            glass.rule:SetVertexColor(c[1], c[2], c[3], 0.95)
            for _, x in ipairs({ { glass.ruleL, 0, 0.95 }, { glass.ruleR, 0.95, 0 } }) do
                x[1]:SetVertexColor(1, 1, 1, 1)
                if not (CreateColor and x[1].SetGradient and pcall(x[1].SetGradient, x[1], "HORIZONTAL", CreateColor(c[1], c[2], c[3], x[2]), CreateColor(c[1], c[2], c[3], x[3]))) then
                    x[1]:SetVertexColor(c[1], c[2], c[3], 0.5)
                end
            end
        end
    end
    if laidFor and glass and glass:IsShown() and GlassSame(s, tb, pb, pa, ta, foot, k, xb) then
        if c0 then cost.frames = cost.frames + 1 cost.checkMs = cost.checkMs + debugprofilestop() - c0 end
        if ns.ToldPanelGlass then pcall(ns.ToldPanelGlass, not pOn) end
        return
    end
    s.l, s.t, s.w, s.h, s.foot, s.pa, s.ta, s.k = tb[1], tb[2], tb[3], tb[4], foot, pa, ta, k
    if pb then s.pl, s.pt, s.pw, s.ph = pb[1], pb[2], pb[3], pb[4] else s.pl, s.pt, s.pw, s.ph = nil, nil, nil, nil end
    if xb then s.xl, s.xt, s.xw, s.xh = xb[1], xb[2], xb[3], xb[4] else s.xl, s.xt, s.xw, s.xh = nil, nil, nil, nil end
    s.mapLaid, s.litLaid, s.dunLaid = s.map, s.lit, s.dun
    -- (something moved or grew: the tracker's height again, so the panel under it keeps its room. No redraw.)
    -- (while the pair is dragged too: held against the screen's foot the panel lay over the tracker until the
    -- let-go. The user, 30 Nov: "Textoverlap still visible for abit when hitting frame")
    -- (dragged, it only gives way: it grows again at the let-go, Tracker.lua's Draw)
    if d and ns.TrackerFitHeight and not fold then ns.TrackerFitHeight(t.bfiMoving) end
    local l, r, top, bottom = tb[1], tb[1] + tb[3], tb[2], foot
    if pb then
        l, r = math.min(l, pb[1]), math.max(r, pb[1] + pb[3] - PANEL_EDGE * k)
        top, bottom = math.max(top, pb[2]), math.min(bottom, pb[2] - pb[4])
    end
    if xb then
        l, r = math.min(l, xb[1]), math.max(r, xb[1] + xb[3])
        top, bottom = math.max(top, xb[2]), math.min(bottom, xb[2] - xb[4])
    end
    local g = Glass()
    g:ClearAllPoints()
    g:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, top)
    g:SetSize(math.max(1, r - l), math.max(1, top - bottom))
    -- (the panel's glass fades in and out with it: the one glass follows its alpha where the panel leads it)
    g:SetAlpha(pOn and math.max(pa, ta) or ta)
    GlassLight(g, r - l, top - bottom, k, s.dun)
    g:Show()
    if ns.ToldPanelGlass then pcall(ns.ToldPanelGlass, not pOn) end
    if c0 then cost.frames = cost.frames + 1 cost.lays = cost.lays + 1 cost.layMs = cost.layMs + debugprofilestop() - c0 end
end)
-- A quest tooltip in the log's look ----------------------------------------------------------------------------------
-- The same glass is every map tooltip in the log's look (5 Dec): the quest pins' and quest ground's (Pin.lua), drawn by
-- one drawer, ns.GlassTip, from rows of a few kinds (a head, a quest's row, a faint line). The user picked "a slice of
-- the tracker" (mockups/tooltips/tooltips-2.jpg, its top row), then: "Tooltip footprint is important and precious, we
-- want to keep them tight and trim. Some details can hide behind shift mod if needed. Esp control tips." So no line
-- says "(Hold Shift)": a small faint SHIFT at the right end of the rule says Shift has more.
do
    local tip
    local GLASS, GLASS_A = { 0.055, 0.06, 0.07 }, 0.9
    -- (the light: the log's sweep, Media/World/WorldSweep, its upper part laid over the whole glass; a texel of it is
    -- LIGHT_TEXEL of the tooltip's units down, so a small tooltip still has the bright band in it)
    local LIGHT_A, LIGHT_TEXEL, SOFT_R = 0.5, 0.6, 14
    local SOFT, FAINT = { 0.80, 0.77, 0.70 }, { 0.52, 0.50, 0.46 }
    -- (tight: the user, 5 Dec, "We really really dont want our tooltips larger than they have to be", and "I still
    -- feel there is room to tighten the spacing of the tootlips even more". Was 12, 9)
    local PADX, PADY, MINW, MAXW = 10, 6, 150, 300
    local RULE_GOLD, RULE_A = { 1, 0.82, 0.2 }, 0.85
    -- (the inks a caller may name in its rows, so the tip's colours stay in this one file)
    -- (copper: a boss's name, as the dungeon panel's; hand: the book's red hand line; dungeon: the dungeon panel's dusty
    -- red, for a dungeon's rule; low: a skill too low, the game's red; gold: a quest's name, the game's)
    local INK = { soft = SOFT, faint = FAINT, head = HEAD_WORDS, name = NAME_INK, brass = BRASS, green = LOG_GREEN,
                  copper = { 0.95, 0.70, 0.49 }, hand = { 0.84, 0.36, 0.30 }, dungeon = { 0.72, 0.32, 0.24 },
                  low = { 1, 0.25, 0.25 }, gold = { 1, 0.82, 0 } }
    local function Ink(c) return (type(c) == "string" and INK[c]) or (type(c) == "table" and c) or SOFT end
    local function Tex(layer)
        local x = tip:CreateTexture(nil, layer or "BACKGROUND")
        x:SetTexture("Interface\\Buttons\\WHITE8X8")
        return x
    end
    local function Grad(x, way, c, a, z)
        x:SetVertexColor(1, 1, 1, 1)
        if not (CreateColor and x.SetGradient and pcall(x.SetGradient, x, way, CreateColor(c[1], c[2], c[3], a), CreateColor(c[1], c[2], c[3], z))) then
            x:SetVertexColor(c[1], c[2], c[3], (a + z) / 2)
        end
    end
    local function Build()
        tip = CreateFrame("Frame", nil, UIParent)
        tip:SetFrameStrata("TOOLTIP")
        tip:EnableMouse(false)
        tip:SetClampedToScreen(true)
        local back = Tex()
        back:SetVertexColor(GLASS[1], GLASS[2], GLASS[3], GLASS_A)
        back:SetAllPoints()
        -- (soft on every side but the top, where the gold rule is its edge: the panel's glass)
        local l = Tex()
        l:SetPoint("TOPRIGHT", tip, "TOPLEFT")
        l:SetPoint("BOTTOMRIGHT", tip, "BOTTOMLEFT")
        l:SetWidth(8)
        Grad(l, "HORIZONTAL", GLASS, 0, GLASS_A)
        local r = Tex()
        r:SetPoint("TOPLEFT", tip, "TOPRIGHT")
        r:SetPoint("BOTTOMLEFT", tip, "BOTTOMRIGHT")
        r:SetWidth(SOFT_R)
        Grad(r, "HORIZONTAL", GLASS, GLASS_A, 0)
        tip.light = tip:CreateTexture(nil, "BACKGROUND", nil, 4)
        tip.light:SetTexture((ns.MEDIA or "") .. "World\\WorldSweep")
        tip.light:SetAllPoints()
        tip.lightR = tip:CreateTexture(nil, "BACKGROUND", nil, 4)
        tip.lightR:SetTexture((ns.MEDIA or "") .. "World\\WorldSweep")
        tip.lightR:SetAllPoints(r)
        local u = Tex()
        u:SetPoint("TOPLEFT", tip, "BOTTOMLEFT")
        u:SetPoint("TOPRIGHT", tip, "BOTTOMRIGHT")
        u:SetHeight(8)
        Grad(u, "VERTICAL", GLASS, 0, GLASS_A)
        -- (the two lower corners in thin rows, each fading both ways, as the panel's glass does: the side fades and
        -- the foot's met in a notch, a hard step. The user, 5 Dec: "bottom corners still have this hard step")
        local ROWS = 8
        for i = 0, ROWS - 1 do
            local a = GLASS_A * (1 - (i + 0.5) / ROWS)
            local cl = Tex()
            cl:SetSize(8, 8 / ROWS)
            cl:SetPoint("TOPRIGHT", tip, "BOTTOMLEFT", 0, -i * 8 / ROWS)
            Grad(cl, "HORIZONTAL", GLASS, 0, a)
            local cr = Tex()
            cr:SetSize(SOFT_R, 8 / ROWS)
            cr:SetPoint("TOPLEFT", tip, "BOTTOMRIGHT", 0, -i * 8 / ROWS)
            Grad(cr, "HORIZONTAL", GLASS, a, 0)
        end
        -- (the top: the glass a square to its very edge, the brass rule lying on it and fading to a point at both
        -- ends, as our panels' rule. The user, 5 Dec, of the first look in game: "Toprule kinda makes a blocky backing
        -- in its corners, and its a hard edge", then "Make it fade into a point, and keep the backdrop a continious
        -- square lining up with the rest of the tooltip, ruler on top of it." Before: a soft band over the top, wider
        -- than the glass (its ends the blocks at the corners), and a rule starting at full strength)
        tip.rule = Tex("ARTWORK")
        tip.rule:SetHeight(1)
        -- (full strength across the glass, its points over the feathered sides, as the panel's own rule: it faded
        -- from the middle on and was lost. The user, 5 Dec: "Top is improved. It does however dissapear in the right
        -- half")
        tip.rule:SetVertexColor(RULE_GOLD[1], RULE_GOLD[2], RULE_GOLD[3], RULE_A)
        tip.ruleL = Tex("ARTWORK")
        tip.ruleL:SetHeight(1)
        tip.ruleL:SetWidth(8)
        tip.ruleL:SetPoint("TOPRIGHT", tip, "TOPLEFT")
        Grad(tip.ruleL, "HORIZONTAL", RULE_GOLD, 0, RULE_A)
        tip.ruleR = Tex("ARTWORK")
        tip.ruleR:SetHeight(1)
        Grad(tip.ruleR, "HORIZONTAL", RULE_GOLD, RULE_A, 0)
        -- (Shift has more to say: its word at the rule's end, the rule stopping short of it)
        tip.shift = tip:CreateFontString(nil, "OVERLAY")
        tip.shift:SetWordWrap(false)
        tip.dia = tip:CreateTexture(nil, "ARTWORK")
        tip.dia:SetTexture(DIAMOND)
        tip.dia:SetSize(5, 5)
        tip.dia:SetVertexColor(BRASS[1], BRASS[2], BRASS[3], 0.95)
        tip.head = tip:CreateFontString(nil, "OVERLAY")
        tip.head:SetJustifyH("LEFT")
        tip.head:SetWordWrap(false)
        -- (a crowd's head: the count at the right, a brass rule fading between, as the tracker's head)
        tip.count = tip:CreateFontString(nil, "OVERLAY")
        tip.count:SetJustifyH("RIGHT")
        tip.count:SetWordWrap(false)
        tip.headRule = Tex("ARTWORK")
        tip.headRule:SetHeight(1)
        Grad(tip.headRule, "HORIZONTAL", BRASS, 0.6, 0)
        -- (a place's name underlined, as the map's own names are: brass, fading to a point at both ends. The user,
        -- 5 Dec: "Header for placenames with and underline, where the underline/placename is where the tooltip comes
        -- from")
        tip.underL = Tex("ARTWORK")
        tip.underL:SetHeight(1)
        Grad(tip.underL, "HORIZONTAL", BRASS, 0, 0.7)
        tip.underR = Tex("ARTWORK")
        tip.underR:SetHeight(1)
        Grad(tip.underR, "HORIZONTAL", BRASS, 0.7, 0)
        tip.rows = {}
        -- (it follows the pointer, laid again only when the pointer moved; it goes with the map it belongs to)
        tip:SetScript("OnUpdate", function(self)
            local host = self.host
            if not (host and host.IsVisible and host:IsVisible()) then self:Hide() return end
            -- (a right-click's menu up: it is what is read now. The user, 5 Dec, of the menu opening behind the
            -- tooltip, to "hide the tooltip while a menu is open": "Do this, sounds good.")
            if ns.QuillMenuShown and ns.QuillMenuShown() then self:Hide() return end
            if not GetCursorPosition then return end
            local x, y = GetCursorPosition()
            if x == self.cx and y == self.cy then return end
            self.cx, self.cy = x, y
            local s = self:GetEffectiveScale()
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x / s + 18, y / s - 14)
        end)
        tip:Hide()
    end
    local function Line(i)
        local r = tip.rows[i]
        if not r then
            r = { fs = tip:CreateFontString(nil, "OVERLAY"), lvl = tip:CreateFontString(nil, "OVERLAY"), tick = tip:CreateTexture(nil, "ARTWORK"),
                  mk = tip:CreateFontString(nil, "OVERLAY"), rt = tip:CreateFontString(nil, "OVERLAY"),
                  icon = tip:CreateTexture(nil, "ARTWORK") }
            r.fs:SetJustifyH("LEFT")
            r.fs:SetJustifyV("TOP")
            r.lvl:SetJustifyH("RIGHT")
            r.lvl:SetWordWrap(false)
            r.tick:SetTexture("Interface\\Buttons\\WHITE8X8")
            r.mk:SetJustifyH("LEFT")
            r.mk:SetWordWrap(false)
            r.rt:SetJustifyH("RIGHT")
            r.rt:SetWordWrap(false)
            tip.rows[i] = r
        end
        return r
    end
    local function LevelOf(id)
        local ok, lvl = pcall(ns.QuestLevelOf or error, id)
        lvl = ok and tonumber(lvl) or nil
        local r, g, b = 1, 0.82, 0
        if lvl and lvl > 0 and GetQuestDifficultyColor then
            local okc, c = pcall(GetQuestDifficultyColor, lvl)
            if okc and c and c.r then r, g, b = ns.OneLogLevelColour(c.r, c.g, c.b) end
        end
        return lvl and lvl > 0 and lvl or nil, r, g, b
    end
    -- the zone's light in the glass (w, h: the tooltip's size); the panel's switch turns it off here too
    local function Light(w, h, map)
        local tint = ns.OneLog("light") and ns.WorldZoneTint and ns.WorldZoneTint(map)
        if not tint then tip.light:Hide() tip.lightR:Hide() return end
        local um = w / (w + SOFT_R)
        local v = math.min(1, h / LIGHT_TEXEL / 512)
        local r, g, b = tint[1] * 0.8, tint[2] * 0.8, tint[3] * 0.8
        tip.light:SetTexCoord(0, um, 0, v)
        tip.light:SetVertexColor(r, g, b, LIGHT_A)
        tip.lightR:SetTexCoord(um, 1, 0, v)
        local c1 = CreateColor and CreateColor(r, g, b, LIGHT_A)
        local c2 = CreateColor and CreateColor(r, g, b, 0)
        if not (c1 and tip.lightR.SetGradient and pcall(tip.lightR.SetGradient, tip.lightR, "HORIZONTAL", c1, c2)) then tip.lightR:SetVertexColor(r, g, b, LIGHT_A / 2) end
        tip.light:Show()
        tip.lightR:Show()
    end
    local function Under(f, parent)
        for _ = 1, 40 do
            if not f then return false end
            if f == parent then return true end
            f = f.GetParent and f:GetParent()
        end
        return false
    end
    -- (a pin of the small map under a dungeon's map or a cave's: not seen, so nothing said, as the place's tip. A pin
    -- of the cave view itself still speaks)
    -- (the dungeon map's own pins, its skulls, the book's rings, the dangers' marks, its things, lie on that map
    -- itself, ns.dungeonOverlay: seen, so they speak)
    local function Unseen(host)
        local bf = BattlefieldMapFrame
        if not (bf and Under(host, bf)) then return false end
        if ns.DungeonMapShown and ns.DungeonMapShown() then return not Under(host, ns.dungeonOverlay) end
        local cv = ns.caveView
        return (cv and cv.IsVisible and cv:IsVisible() and not Under(host, cv)) and true or false
    end

    -- host: the frame it speaks for (it goes when that hides). spec:
    --   kind   "place" (Quest marks' place, below), "pin", "ground": which one holds the glass now
    --   head   { text, spaced = true (spaced capitals, a place), count = "3 quests" } or nil: no head words
    --   rows   { quest = true, text, lvl, lvlC, tick = { r, g, b } or mark = "!", markC, right, rightC }: a quest's row
    --          { text, c = ink or { r, g, b }, wrap = true, at = "left", gap = px }: a line under it (at "left": from
    --          the glass's edge, else under the name), one line unless wrap
    --          any row also: right = words at the right (rightC its ink, rightSize), font = a file for its words (the
    --          book's hand), icon = { file, coords = { l, r, t, b } } or a function(tex) dressing it, set before the
    --          words and centred on the line (iconSize, 13 by default)
    --   head   also: font = a file (a boss's or a camp's name in the book's hand), c = its ink, plain = true (as
    --          written, no capitals), dia = false (no diamond), wrap = true (a long one goes on to a second line)
    --   a quest's row may take c too: its name in that ink instead of the gold (a quest done, faint)
    --   rule   an ink for the brass rule ("dungeon": the dungeon panel's dusty red)
    --   shift  true: Shift has more to say (SHIFT at the rule's end)
    --   map    the zone for the light; scale the tip's own (pins.tipScale); cost, t0 the hover cost record's name, start
    -- True when it answered (drawn, or nothing to say there).
    function ns.GlassTip(host, spec)
        if not (host and type(spec) == "table" and type(spec.rows) == "table" and CreateFrame and UIParent) then return false end
        local t0 = spec.t0 or (debugprofilestop and ns.CostAdd and debugprofilestop())
        if not tip then Build() end
        local kind = spec.kind or "pin"
        if ns.QuillMenuShown and ns.QuillMenuShown() then
            tip:Hide()
            return true
        end
        if kind ~= "place" and Unseen(host) then
            tip:Hide()
            return true
        end
        local FONT = STANDARD_TEXT_FONT
        -- (Shift held: every line whole, wrapped, never cut. The user, 5 Dec, of "Top of Gelkak's Key, Middle of Gelkak's
        -- K..." still cut with Shift down: "Cut lines are not finished, even with shift held. the ... kinda promises that?")
        local whole = IsShiftKeyDown and IsShiftKeyDown() and true or false
        -- (a line's whole width: GetStringWidth on this client is held to the width the string had before, so a
        -- reused row measured short and its name was cut with room to spare. The user, 5 Dec, of "17 Cave Mushroo..."
        -- under Cliffspring River: "Whats up with this one tho?")
        local function Wide(fs) return (fs.GetUnboundedStringWidth and fs:GetUnboundedStringWidth()) or fs:GetStringWidth() or 0 end
        local rows, head = spec.rows, spec.head
        local wide = 0
        if head then
            if not (head.font and pcall(tip.head.SetFont, tip.head, head.font, tonumber(head.size) or 10, "")) then
                tip.head:SetFont(FONT, tonumber(head.size) or 10, "")
            end
            tip.head:SetWidth(0)
            -- (a long head may wrap: a camp's line in the book's hand, "Sentinel Hill, Westfall · three days from
            -- Lakeshire", is wider than the glass may be)
            tip.head:SetWordWrap(head.wrap and true or false)
            local words = tostring(head.text or "")
            tip.head:SetText((head.plain and words) or (head.spaced and Spaced(words)) or words:upper())
            local hc = head.c and Ink(head.c) or HEAD_WORDS
            tip.head:SetTextColor(hc[1], hc[2], hc[3])
            wide = Wide(tip.head) + (head.dia == false and 2 or 12)
            if head.count then
                tip.count:SetFont(FONT, 10, "")
                tip.count:SetText(tostring(head.count))
                tip.count:SetTextColor(FAINT[1], FAINT[2], FAINT[3])
                wide = wide + 30 + Wide(tip.count)
            end
        end
        -- the level's column, two digits wide, so the names line up; a "!" or "?" before it a little wider than a tick
        local probe = Line(1)
        probe.lvl:SetFont(FONT, 13, "")
        probe.lvl:SetText("88")
        local col = math.ceil(Wide(probe.lvl) or 16) + 1
        local lead = 7
        for _, s in ipairs(rows) do
            if s.quest and s.dress then lead = 15 break end
            if s.quest and s.mark then lead = 10 end
        end
        local nameAt, aimAt = lead + col + 4, lead + col + 4 + 4
        local function At(s) return s.quest and nameAt or (s.at == "left" and 0) or aimAt end
        local rw = {}
        for i, s in ipairs(rows) do
            local r = Line(i)
            if not (s.font and pcall(r.fs.SetFont, r.fs, s.font, s.size or (s.quest and 13) or 11.5, "")) then
                r.fs:SetFont(FONT, s.quest and 13 or (s.size or 11.5), "")
            end
            r.fs:SetWidth(0)
            r.fs:SetWordWrap(false)
            r.fs:SetText(s.text or "")
            rw[i] = 0
            if s.right and s.right ~= "" then
                r.rt:SetFont(FONT, tonumber(s.rightSize) or 10.5, "")
                r.rt:SetText(s.right)
                rw[i] = math.ceil(Wide(r.rt))
            end
            wide = math.max(wide, At(s) + (s.icon and not s.quest and ((s.iconSize or 13) + 4) or 0) + Wide(r.fs) + (rw[i] > 0 and rw[i] + 12 or 0))
        end
        local W = math.max(MINW, math.min(MAXW, math.ceil(wide)))
        local y = PADY
        if head then
            local hx = head.dia == false and 0 or 10
            tip.dia:ClearAllPoints()
            tip.dia:SetPoint("CENTER", tip, "TOPLEFT", PADX + 2, -(y + 5))
            tip.dia:SetShown(head.dia ~= false)
            tip.head:ClearAllPoints()
            tip.head:SetPoint("TOPLEFT", PADX + hx, -y)
            tip.head:Show()
            if head.count then
                tip.count:ClearAllPoints()
                tip.count:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -PADX, -y)
                tip.count:Show()
                local cw = tip.count:GetStringWidth() or 0
                tip.head:SetWidth(math.max(1, math.min(math.ceil(tip.head:GetStringWidth() or 0) + 1, W - 10 - cw - 24)))
                tip.headRule:ClearAllPoints()
                tip.headRule:SetPoint("LEFT", tip.head, "RIGHT", 6, 0)
                tip.headRule:SetPoint("RIGHT", tip.count, "LEFT", -6, 0)
                tip.headRule:Show()
            else
                tip.head:SetWidth(W - hx)
                tip.count:Hide()
                tip.headRule:Hide()
            end
            -- (a large head in the book's hand takes its own height)
            y = y + math.max(15, math.floor((tip.head:GetStringHeight() or 0) + 2))
            if head.underline then
                -- (under the name and a little past it, its middle the brightest)
                local uw = math.ceil(math.min(tip.head:GetStringWidth() or 0, W - 10)) + 16
                tip.underL:ClearAllPoints()
                tip.underL:SetPoint("TOPLEFT", tip, "TOPLEFT", PADX + 2, -(y - 1))
                tip.underL:SetWidth(math.floor(uw / 2))
                tip.underR:ClearAllPoints()
                tip.underR:SetPoint("TOPLEFT", tip.underL, "TOPRIGHT")
                tip.underR:SetWidth(uw - math.floor(uw / 2))
                tip.underL:Show()
                tip.underR:Show()
                y = y + 3
            else
                tip.underL:Hide()
                tip.underR:Hide()
            end
        else
            tip.dia:Hide()
            tip.head:Hide()
            tip.count:Hide()
            tip.headRule:Hide()
            tip.underL:Hide()
            tip.underR:Hide()
        end
        for i, s in ipairs(rows) do
            local r = Line(i)
            y = y + (s.gap or ((s.quest and i > 1) and 2 or 0))
            if s.quest then
                local lc = s.lvlC or SOFT
                r.lvl:SetFont(FONT, 13, "")
                r.lvl:SetText(s.lvl and tostring(s.lvl) or "")
                r.lvl:SetTextColor(lc[1], lc[2], lc[3])
                r.lvl:ClearAllPoints()
                r.lvl:SetPoint("TOPLEFT", PADX + lead, -y)
                r.lvl:SetWidth(col)
                r.lvl:Show()
                if s.tick then
                    r.tick:SetVertexColor(s.tick[1], s.tick[2], s.tick[3], 0.95)
                    r.tick:SetSize(2, 11)
                    r.tick:ClearAllPoints()
                    r.tick:SetPoint("TOPLEFT", PADX, -(y + 1))
                    r.tick:Show()
                else
                    r.tick:Hide()
                end
                -- (the map's own pin art for a "!" or "?", dressed as the pin is: Pin.lua's ns.DressQuestIcon. The
                -- user, 5 Dec: "Use the same design as the icons used on map and in our log")
                local dressed = false
                if s.dress then
                    r.icon:ClearAllPoints()
                    r.icon:SetSize(13, 13)
                    r.icon:SetPoint("TOPLEFT", PADX - 1, -y)
                    dressed = pcall(s.dress, r.icon) and true or false
                end
                r.icon:SetShown(dressed)
                if s.mark and not dressed then
                    local mc = s.markC or HEAD_WORDS
                    r.mk:SetFont(FONT, 13, "")
                    r.mk:SetText(s.mark)
                    r.mk:SetTextColor(mc[1], mc[2], mc[3])
                    r.mk:ClearAllPoints()
                    r.mk:SetPoint("TOPLEFT", PADX, -y)
                    r.mk:Show()
                else
                    r.mk:Hide()
                end
            else
                r.lvl:Hide()
                r.tick:Hide()
                r.mk:Hide()
                r.icon:Hide()
            end
            if rw[i] > 0 then
                local rc = Ink(s.rightC or FAINT)
                r.rt:SetTextColor(rc[1], rc[2], rc[3])
                r.rt:ClearAllPoints()
                r.rt:SetPoint("TOPRIGHT", tip, "TOPRIGHT", -PADX, -(y + (s.quest and 2 or 1)))
                r.rt:Show()
            else
                r.rt:Hide()
            end
            local at = At(s)
            -- (a line's own icon before its words, centred on the line: the townsfolk's, a herb's. The user, 5 Dec:
            -- "townsfolk get icons. Make sure its centered on the line")
            local iconW = 0
            if s.icon and not s.quest then
                local isz = tonumber(s.iconSize) or 13
                local ok = false
                if type(s.icon) == "function" then
                    r.icon:SetTexCoord(0, 1, 0, 1)
                    ok = pcall(s.icon, r.icon) and true or false
                elseif type(s.icon) == "table" and s.icon.file then
                    ok = pcall(r.icon.SetTexture, r.icon, s.icon.file) and true or false
                    local tc = s.icon.coords
                    if tc then r.icon:SetTexCoord(tc[1], tc[2], tc[3], tc[4]) else r.icon:SetTexCoord(0, 1, 0, 1) end
                    r.icon:SetVertexColor(1, 1, 1, 1)
                    if r.icon.SetDesaturated then r.icon:SetDesaturated(false) end   -- (a grey "?" laid here before)
                end
                if ok then
                    iconW = isz + 4
                    r.icon:SetSize(isz, isz)
                    r.icon:ClearAllPoints()
                    r.icon:SetPoint("RIGHT", r.fs, "LEFT", -4, 0)
                    r.icon:Show()
                end
            end
            r.fs:ClearAllPoints()
            r.fs:SetPoint("TOPLEFT", PADX + at + iconW, -y)
            r.fs:SetWidth(math.max(1, W - at - iconW - (rw[i] > 0 and rw[i] + 8 or 0)))
            r.fs:SetWordWrap((s.wrap or whole) and true or false)
            -- (a quest's name in the game's gold, as the tracker's, the level in its colour before it. The user, 5 Dec:
            -- "quest title color. Golden? ... Golden and level in the color added instead? I think that reads easier".
            -- It was calm white since 1 Dec)
            -- (a quest's row in an ink of its own where the caller says: a quest done, faint, on a dungeon's door)
            local ink = s.quest and (s.c and Ink(s.c) or TITLE_GOLD) or Ink(s.c)
            r.fs:SetTextColor(ink[1], ink[2], ink[3])
            r.fs:Show()
            y = y + math.max(s.quest and 14 or 12, math.floor((r.fs:GetStringHeight() or 0) + 1))
        end
        for i = #rows + 1, #tip.rows do
            local r = tip.rows[i]
            r.fs:Hide()
            r.lvl:Hide()
            r.tick:Hide()
            r.mk:Hide()
            r.icon:Hide()
            r.rt:Hide()
        end
        -- (the rule's ink: brass, or the caller's. The user, 5 Dec, of a dungeon's door: "dungeon gets the red rule one")
        local rc = spec.rule and Ink(spec.rule) or RULE_GOLD
        if tip.ruleInk ~= rc then
            tip.ruleInk = rc
            tip.rule:SetVertexColor(rc[1], rc[2], rc[3], RULE_A)
            Grad(tip.ruleL, "HORIZONTAL", rc, 0, RULE_A)
            Grad(tip.ruleR, "HORIZONTAL", rc, RULE_A, 0)
        end
        tip.rule:ClearAllPoints()
        tip.rule:SetPoint("TOPLEFT", tip, "TOPLEFT")
        tip.ruleR:ClearAllPoints()
        if spec.shift then
            tip.shift:SetFont(FONT, 7.5, "")
            tip.shift:SetText(Spaced("shift"))
            tip.shift:SetTextColor(FAINT[1], FAINT[2], FAINT[3], 0.9)
            -- (in the bottom right corner, under the last line, where Shift's lines would come: the rule runs whole.
            -- The user, 5 Dec, of SHIFT cutting the rule short: "Move SHIFT down, I agree.")
            tip.shift:ClearAllPoints()
            tip.shift:SetPoint("BOTTOMRIGHT", tip, "BOTTOMRIGHT", -6, 4)
            tip.shift:Show()
        else
            tip.shift:Hide()
        end
        tip.ruleR:SetWidth(SOFT_R)
        tip.ruleR:SetPoint("TOPLEFT", tip, "TOPRIGHT")
        tip.rule:SetPoint("TOPRIGHT", tip, "TOPRIGHT")
        -- (room for it under the last line, unless that line ends short of it and has nothing at its right: then it
        -- sits beside the line's foot)
        if spec.shift then
            local n = #rows
            local last = rows[n]
            local free = false
            -- (any line with words at its right keeps SHIFT under it: since the other kinds came a plain line can have
            -- them too. The user, 5 Dec, of a townsfolk pin: "the shift on top of vendor line")
            if last and not (last.right and last.right ~= "") and not last.wrap then
                local r = Line(n)
                local ends = PADX + At(last) + (last.icon and not last.quest and ((tonumber(last.iconSize) or 13) + 4) or 0) + (r.fs:GetStringWidth() or 0)
                free = ends + 10 < W + PADX * 2 - 6 - (tip.shift:GetStringWidth() or 30)
            end
            if not free then y = y + 6 end
        end
        local scale = tonumber(spec.scale) or 1
        if math.abs((tip:GetScale() or 1) - scale) > 0.001 then tip:SetScale(scale) end
        tip:SetSize(W + PADX * 2, y + PADY - 1)
        Light(W + PADX * 2, y + PADY - 1, spec.map)
        tip.kind, tip.host, tip.cx, tip.cy = kind, host, nil, nil
        tip:Show()
        if t0 then ns.CostAdd(spec.cost or "Hover: quest tip", t0) end
        return true
    end
    -- the host whose glass is up, and which kind it is; nil when none is
    function ns.GlassTipHost()
        if tip and tip:IsShown() then return tip.host, tip.kind end
    end
    -- the place the pointer is on, said again when a pin's or ground's glass over it goes (one glass frame: theirs
    -- took its place, and Quest marks lays a place's tooltip only when the pointer moves to another place). The
    -- code critic, 5 Dec. Cleared when Quest marks hides the place's tooltip
    local keptPlace
    -- the glass goes, unless it is a place's (Quest marks hide their own): host nil, whoever's it is; else only host's
    function ns.GlassTipHide(host)
        if tip and tip:IsShown() and tip.kind ~= "place" and (host == nil or tip.host == host) then
            tip:Hide()
            local k = keptPlace
            if k and k[1] and k[1].IsVisible and k[1]:IsVisible() and ns.OneLogQuestTip then ns.OneLogQuestTip(k[1], k[2], k[3], k[4], k[5]) end
        end
    end

    -- A place pointed at on the map, with the quests there (Quest marks' Lab/ToldStroke.lua calls it from its Tip, and
    -- keeps its own, the game's tooltip, where this answers false): the panel's dark glass, a head as the log's (a
    -- diamond, small caps), each quest as a list names it (its level a column, the name calm), what it still asks
    -- under it in the panel's words with your tally strokes, and before each the colour of its marks on the map. The
    -- user, 30 Nov, of the game's tooltip there: "Needs some heavy facelifting. Lets try to make a onelog inspired
    -- tooltip. Clean, quiet, informative. Fallback is our old tooltip for hovering quests."
    -- ids: the quests; cols[id] = { r, g, b } of its marks; map: the zone the map shows (for the light in the glass).
    -- Nothing takes the mouse; it follows the pointer.
    -- After the first picture of it (30 Nov): "Good start. It gets the zones log backdrop gradient perhaps? Tighter
    -- header, dont want it too big." So the log's sweep of light is in its glass, in the colour of the zone the map
    -- shows, and the head is plain small capitals, not spaced ones: three short quests made it near 300 wide.
    function ns.OneLogQuestTip(host, name, ids, cols, map)
        if not (ns.OneLog() and host and type(ids) == "table" and #ids > 0 and CreateFrame and UIParent) then return false end
        -- (a dungeon's map or a cave's lies over the zone: its places are not seen, so nothing is said of them.
        -- The user, 1 Dec, a place of Westfall named over Ragefire Chasm's map: "Tooltip from westfall showing
        -- through while browsing". Answered as done, so the caller does not put the game's tooltip up instead)
        if (ns.DungeonMapShown and ns.DungeonMapShown()) or (ns.caveView and ns.caveView.IsVisible and ns.caveView:IsVisible()) then
            if tip and tip.kind == "place" then tip:Hide() end
            return true
        end
        keptPlace = { host, name, ids, cols, map }
        -- (a pin's or quest ground's glass is up: theirs, as the game's tooltip of a pin always was)
        if tip and tip:IsShown() and tip.kind ~= "place" and tip.host and tip.host.IsVisible and tip.host:IsVisible() then return true end
        -- (named for the hover lag's record, /toldmap lag: desk/cards/hovering-a-quest-lags.md)
        local t0 = debugprofilestop and ns.CostAdd and debugprofilestop()
        -- what there is to say: a quest's line, then what it still asks
        local say = {}
        for _, id in ipairs(ids) do
            local lvl, r, g, b = LevelOf(id)
            local title = (ns.WorldLog and ns.WorldLog.Title and ns.WorldLog.Title(id)) or ("Quest " .. id)
            local done = ns.ToldComplete and ns.ToldComplete(id)
            if done and ns.TurninMark then
                local ok, m = pcall(ns.TurninMark, 11, 4, 0)
                if ok and type(m) == "string" then title = title .. m end
            end
            say[#say + 1] = { quest = true, text = title, lvl = lvl, lvlC = { r, g, b }, tick = cols and cols[id] }
            local ok, list = pcall(ns.ToldObjectives or error, id, "pointer")
            if ok and type(list) == "table" then
                for _, o in ipairs(list) do
                    if not o[2] or done then say[#say + 1] = { text = o[1], c = o[2] and FAINT or SOFT, wrap = true } end
                end
            else
                local ok2, asks = pcall(ns.QuestAsks or error, id)
                for _, o in ipairs(ok2 and type(asks) == "table" and asks or {}) do
                    if type(o) == "table" and o.text and o.text ~= "" and not o.finished then say[#say + 1] = { text = o.text, c = SOFT, wrap = true } end
                end
            end
        end
        return ns.GlassTip(host, { kind = "place", head = { text = name, underline = true }, rows = say, map = map, cost = "Hover: quest tip", t0 = t0 })
    end
    function ns.OneLogQuestTipHide()
        keptPlace = nil
        if tip and tip.kind == "place" then tip:Hide() end
    end
    function ns.OneLogQuestTipShown() return (tip and tip:IsShown() and tip.kind == "place") and true or false end
end

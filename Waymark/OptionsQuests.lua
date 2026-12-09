local _, ns = ...

-- Settings pages: Quests, As told, Quest tracker, Quest log, Townsfolk.
-- Moved here from Options.lua as they were (Housekeeping, 2026-12-02), so a session reads only the pages it
-- works on. The settings window, its widgets and the quick options stay in Options.lua, which hands its
-- helpers over in ns.OptionsParts. The pages' order in the list is the load order in Waymark.toc.
local P = ns.OptionsParts
local CONTENT_W = P.CONTENT_W
local Column = P.Column
local FONT_TIP = P.FONT_TIP
local HALF = P.HALF
local MapKinds = P.MapKinds
local PAGES = P.PAGES
local Trimmed = P.Trimmed
-- One log (OneLog.lua): the tracker, the As told panel and the quest log as one; off on Era and with the classic quest
-- log. Its two rows show only while it is on, and the rows it overrides are left out then, as the pages leave out what
-- does not apply (the user, 7 Dec: "Settings: two rows only ... yeah"). Their settings stay saved. The quest log's
-- kind rebuilds the pages (MapKinds.SetWorld), so a page built with it on or off is never stale.
local function One() return (ns.OneLog and ns.OneLog()) and true or false end

PAGES[#PAGES + 1] = { key = "quests", label = "Quests", build = function(p)
    local a = Column(p, 0, 0, HALF)
    local questie = ns.QuestieArt()
    local function Docked() return ns.Docked and ns.Docked() end
    -- (our pins, in whose look: the givers' and turn-ins' Icons; spots always take Questie's)
    local function OurPins()
        local spots = ns.IsShown("spots") or ns.SpotsAsGround()
        if not (spots or ns.IsShown("questie") or ns.IsShown("turnins")) then return "No quest pins on" end
        if not questie then return "Waymark's pins" end
        if ns.db.questie.iconSet ~= "modern" then return "Waymark's pins with Questie's icons" end
        return spots and ns.SpotsQuestieArt() and "Waymark's pins, with Questie's look" or "Waymark's pins"
    end
    if questie then
        a:Header("Quest tooltips")
        a:Radio("questie", "tooltip", {
            { false, "Waymark's", "Waymark's tooltips on its pins." },
            { true, "Questie's", "Questie's tooltips on Waymark's pins. Right-click still gives details." },
        })
    else
        a:Header("Showing now")
    end
    local rows = { { function() return Docked() and "Map and minimap" or "The map" end, OurPins } }
    if questie then
        rows[2] = { function() return Docked() and "Questie's pins" or "Round minimap" end,
            function() return Docked() and "Hidden while docked" or "Questie's pins, by its own settings" end }
        rows[3] = { "Tooltips", function() return ns.db.questie.tooltip and "Questie's" or "Waymark's" end }
    end
    a:StatusBox(questie and "Showing now" or nil, rows, ns.FOREVER
        and "The game's own ! and ? still show on the minimap. Turn off Track Quests in the minimap's tracking menu to hide them." or nil)
    a:Header("Which pins")
    a:CheckWith("Quest givers", ns.QuestGiversOn, function(v)
        ns.SetQuestGivers(v)
        ns.RefreshControls()
    end, nil, ns.ToggleIcon("questie"), { { "questie", "shown" }, { "turnins", "shown" } })
    a:Tip("Where you pick quests up and turn them in.")
    -- (one tick for both: the two rows for pick-ups and turn-ins alone are out of the settings, "1 toggle is
    -- enough for all of these right?", the user 2026-11-15. The two settings stay, and the map's own
    -- Turn-ins button still switches that half.)
    a:CheckWith("Quest objectives", ns.ObjectivesOn, function(v)
        ns.SetObjectives(v)
        ns.RefreshControls()
    end, nil, ns.ToggleIcon("objview"))
    a:Tip("Where your quest mobs, items and places are.")
    local looks = {}
    looks[#looks + 1] = { "waymark", "Waymark's" }
    if ns.QuestieArt() then looks[#looks + 1] = { "questie", "Questie's" } end
    if ns.FOREVER then looks[#looks + 1] = { "yours", "Blizzard's" } end
    if #looks > 1 then
        a:Choice("Look", nil, nil, looks, ns.ObjectiveLook, function(v)
            ns.SetObjectives(ns.ObjectivesOn(), v)
            ns.RefreshControls()
        end)
        a:Tip("Waymark's: coloured dots where the mobs are, or icons (below). Questie's: Questie's icons, with your Questie settings. Blizzard's: the game's own markers and quest areas.", "With advanced settings on, each layer has its own switch.")
    end
    a:Requires(function() return ns.ObjectiveLook() == "waymark" end)
    a:CheckWith("Objective icons", function() return ns.db.objectivePins end, function(v)
        ns.SetObjectivePins(v)
        ns.RefreshControls()
    end, nil, ns.ToggleIcon("spots"))
    a:Tip("Icons instead of dots: a sword or a bag on each spot.")
    a:Requires()
    a:Advanced(true)
    a:Advanced()
    a:Header("Look of givers and turn-ins", ns.ToggleIcon("questie"))
    a:Requires("questie", "shown")
    a:Check("Colour by quest difficulty", "questie", "color")
    a:CheckWith("Low-level (grey) quests", ns.GetTrivialQuests, ns.SetTrivialQuests)
    a:Tip("Grey quest givers: quests far below your level.")
    a:Button("Show hidden quests again", function()
        if ns.UnhideQuests then ns.UnhideQuests() end
    end)
    a:Tip("Right-click a quest giver and pick hide to hide its quests; this brings them all back (also /waymark unhide).")
    a:Requires()
    -- (one look for both: turn-ins copy these, ns.ShareQuestLook)
    a:Requires(function() return ns.IsShown("questie") or ns.IsShown("turnins") end)
    a:Advanced(true)
    a:Slider("Opacity", 0, 1, 0.05, "questie", "alpha")
    a:Slider("Size", 0.2, 2, 0.05, "questie", "scale")
    a:Choice("Icons", "questie", "iconSet", {
        { "questie", "Questie's" }, { "modern", "Modern" },
    })
    if questie then
        a:Note("Changes the icons only. The pins stay where Waymark puts them.")
    else
        a:Tip("Questie's: its round icons where Questie is installed; without it, the modern \"!\" and \"?\".")
    end
    a:Advanced()
    a:Check("Quest progress on tooltips", "questie", "unitTips")
    a:Tip("Hover a mob or item your quests need to see the quest and your progress (Kobold Vermin slain: 3/10). With Questie installed, Questie shows this instead.")
    a:Requires()
    a:Advanced(true)
    -- (the pins of Waymark's look with Objective icons, and of Questie's: whose icons is the Look's to say)
    a:Header("Objective pins", ns.ToggleIcon("spots"))
    a:Requires("spots", "shown")
    a:Slider("Opacity", 0, 1, 0.05, "spots", "alpha")
    a:Slider("Size", 0.2, 2, 0.05, "spots", "scale")
    a:Check("A colour per quest", "spots", "color")
    a:Tip("Each quest gets its own colour, so you can tell quests apart.")
    a:Slider("Spots of one objective at least", 0, 150, 5, "spots", "spacing", "%d yd apart", "off")
    a:Tip("Mobs that stand close together share one pin.")
    a:Slider("At most, per objective", 0, 40, 1, "spots", "maxPer", "%d pins", "no limit")
    a:Tip("With more spots than this, only the most spread-out ones show, so the whole area is still covered.")
    a:Requires()
    -- The quest marks (QuestMarks.lua, out of the Lab 2026-12-07): As told's marks on the map and the objective dots as
    -- one block. Its eye is ground.shown (the map button "Quest marks"); "Drawn as" is ground.marks. Where the marks'
    -- code is left out (Era's build) the block is the objective dots it was.
    local marks = ns.ToldMapOn and true or false
    -- (the quest marks are the quests' main look now: their block shows without "Advanced", as the objective dots'
    -- did not; the rows below it are advanced again, as before)
    if marks then a:Advanced() end
    a:Header(marks and "Quest marks" or "Objective dots", ns.ToggleIcon("ground"))
    a:Tip(marks and "Your quests on the map. A tick under each quest's place, dots or hatching where its mobs and items spawn. Hover one to see which quest it's for."
        or "Coloured areas on the map where your quest mobs and items are. Hover one to see what's there and which quest it's for.")
    a:Requires("ground", "shown")
    if marks then
        a:Choice("Drawn as", "ground", "marks", { { true, "Ticks, dots and hatching" }, { false, "Dots only" } })
        a:Tip("Ticks, dots and hatching: each quest is a tick under its place's name. Hover or click the tick for its dots, or for hatching where its mobs spawn over a wide area. Dots only: coloured dots for every quest.")
    end
    a:Slider("Opacity", 0, 1, 0.05, "ground", "alpha")
    a:Check("Fade other quests while one is highlighted", "ground", "hush")
    a:Tip("Hovering a quest in the tracker, the log or on the map highlights it in gold. With this on, your other quests fade while it's highlighted.")
    -- (the dots' own: only for Dots only, where the marks' colour rule is not in charge)
    local function DotsOnly() return ns.db.ground.shown and not (marks and ns.db.ground.marks ~= false) end
    a:Requires(DotsOnly)
    a:Check("Coloured", "ground", "color")
    a:Tip("Off: every quest's dots in one red.")
    a:Requires(function() return DotsOnly() and ns.db.ground.color end)
    a:Choice("Colour by", "ground", "colorBy", { { "quest", "Each quest" }, { "type", "Quest type" } })
    a:Tip("Each quest: a colour per quest. Quest type: kill red, gather green, use blue, explore purple, escort teal.")
    a:Requires(DotsOnly)
    a:Check("One dot for quests not in view", "ground", "quiet")
    a:Tip("Shows all the dots only for the quest you're hovering or have open. Other quests get one dot each. Off: every dot for every quest.")
    if marks then
        local function Ticks() return ns.db.ground.shown and ns.db.ground.marks ~= false end
        a:Requires(Ticks)
        a:Check("Directions on land you have not seen", "ground", "ways")
        a:Tip("Draws the way a quest giver described, over unexplored parts of the map.")
        if ns.ToldTickRowSize then
            -- (the tick row: per character, as its diamond's menu keeps it; its place is never in a preset)
            a:Note("Quests with no one place on this map: their ticks sit in a row beside it. Drag the row's diamond to move it.")
            a:Choice("Size", nil, nil, { { "s", "Small" }, { "m", "Medium" }, { "l", "Large" } },
                function() return ns.ToldTickRowSize() end, function(v) ns.ToldTickRowSize(v) end)
            a:CheckWith("Locked", function() return ns.ToldTickRowLocked() end,
                function(v) ns.ToldTickRowLocked(v) end)
            a:Tip("The row can't be dragged by accident. Right-click its diamond to lock or unlock it there too.")
            a:Button("Bring the tick row back", function()
                if ns.ToldTickRowBack then print("|cff9fd4ffWaymark|r " .. ns.ToldTickRowBack()) end
            end)
            a:Tip("Puts the row back where it started, beside the map.")
        end
    end
    a:Requires()
    if marks then a:Advanced(true) end
    if ns.FOREVER then
        a:Header("Blizzard's objective markers", ns.ToggleIcon("questMarkers"))
        if ns.QuestieKeepsObjectivesOff() then a:Note("Questie's theme keeps these and the quest areas off. Choose its Blizzard theme to use them.") end
        a:Check("Show", "objectives", "shown")
        a:Requires("objectives", "shown")
        a:Slider("Opacity", 0, 1, 0.05, "objectives", "alpha")
        a:Slider("Size", 0.2, 2, 0.05, "objectives", "scale")
        a:Requires()
        a:Header("Blizzard's quest areas (blue zones)", ns.ToggleIcon("questAreas"))
        a:Check("Show", "areas", "shown")
        a:Requires("areas", "shown")
        a:Slider("Opacity", 0, 1, 0.05, "areas", "alpha")
        a:Requires()
    end
    a:Header("Pin filters")
    a:Check("Objectives of tracked quests only", "outside", "trackedOnly")
    a:Tip(ns.FOREVER and "Objective spots and the game's objective markers only for the quests you track." or "Objective spots only for the quests you track.")
    a:Button("Go to: Hide pins in unexplored land", function() ns.ShowOption("explore", "hideQuests") end)
    a:Header("Quest data")
    a:Choice("Quests from", "questie", "source", {
        { "own", "Waymark's own" }, { "both", "Waymark's, filled from QuestieDB" }, { "questiedb", "QuestieDB" },
    })
    a:Tip("Waymark's own: built in, no other addon needed. Filled from QuestieDB: Waymark's data, with QuestieDB filling the gaps. QuestieDB: QuestieDB only. The last two need QuestieDB installed. Townsfolk use the same source. Changing it needs a /reload.")
    a:Button("Reload now", function() ReloadUI() end)

    a:Advanced()

    local b = Column(p, HALF, 0, HALF)
    b:Header("Learned quest givers")
    b:Check("Show", "learned", "shown")
    -- (the quest data in use, by name: "Quests from" above; a change takes a /reload,
    -- which builds this page again)
    local from = ns.QuestSourceName and ns.QuestSourceName()
    local data = from == "QuestieDB" and "QuestieDB" or from == "both" and "Waymark's data and QuestieDB" or "Waymark's data"
    b:Tip("Quest givers you've talked to are remembered, on all your characters. Fills in quests " .. data .. " is missing, like Forever's new ones.")
    b:Requires("learned", "shown")
    b:Advanced(true)
    b:Choice("Which quests", "learned", "mode", {
        { "gaps", "Only ones " .. data .. " lacks" }, { "all", "All you've learned" },
    })
    b:Tip("\"Only ones " .. data .. " lacks\" fills its gaps. \"All you've learned\" shows the rest too, but never a second pin for a quest Quest givers or Turn-ins already show.")
    b:Slider("Opacity", 0, 1, 0.05, "learned", "alpha")
    b:Slider("Size", 0.2, 2, 0.05, "learned", "scale")
    b:Requires()
    b:Check("Keep learning", "learned", "record")
    b:Advanced()
    b:Button("Your learned quests", function() if ns.ToggleLearnedWindow then ns.ToggleLearnedWindow() end end)
    b:Tip("A list of everything you've learned, by zone. You can share it or import someone else's from there.", "Also: /waymark learned")
    b:Live(function()
        if not ns.LearnedStats then return "" end
        local givers, quests, here, mobs = ns.LearnedStats()
        return string.format("Known: %d quest givers, %d quests (%d on this map), %d mob spots", givers, quests, here, mobs or 0)
    end)
    b:Button("Forget all of it (Shift-click)", function()
        if IsShiftKeyDown() then ns.ForgetLearned() end
    end)
    b:Note("Forever's new quests are still being gathered. If you'd like to help, share what you've learned from the Setups page.")
end }

-- As told (AsTold.lua, AsToldPanel.lua; out of the Lab for 1.3): a tab of its own among the quest pages, and a
-- line on Start here beside the other ways to quest. The page follows its session's mock-up
-- (mockups/as-told-settings.html): the panel, the places on the map, how the panel is worked, and the two
-- switches that leave only the giver's words. Only in a build that carries it (BuildPanel drops it otherwise).
PAGES[#PAGES + 1] = { key = "told", label = "As told", build = function(p)
    local a = Column(p, 0, 0, CONTENT_W)
    a:Note("Your quest as its giver told it, on a small panel. The places they named show on the map with the quest marks, on the Quests page.")
    a:Header("As told")
    a:Check("Show", "told", "on")
    a:Tip("A small panel with your quest in the quest giver's own words.", "Also: /told")
    a:Requires("told", "on")
    a:Check("The story panel", "told", "panel")
    a:Tip("Your current quest in the giver's own words. It shows a line or two until you hover it.")
    -- (the panel is always on its dark glass: "text only, no backdrop" removed 2026-11-15, the user: "unusable")
    -- (the panel's own rows grey out with the panel off: the user, 2026-11-15)
    local function PanelOn() return ns.db.told.on and ns.db.told.panel ~= false and true or false end
    -- (its marks on the map went to the quest marks, 7 Dec: "Mark the places on the map", "Name the places", the
    -- marks' opacity and lettering size with them. Settings > Quests > Quest marks)
    a:Requires()

    a:Header("Using the panel")
    a:Note("Hover: the full text, and what you need to do.")
    a:Note("Click: keep it open, or shrink it again.")
    a:Note("Wheel: your other quests; click one to read it.")
    -- (One log on: right-click is the menu only on the quest's name or the panel's top, a step back elsewhere, and the
    -- menu has no "hold this quest" or "hide for now" (AsToldPanel.lua's Menu and OnMouseUp): the note says what that
    -- menu does have, in its own words)
    if One() then
        a:Note("Right-click the quest's name: its menu. Open the quest in the log, fold the panel.")
    else
        a:Note("Right-click: its menu. Hold a quest, hide it for now.")
    end
    a:Note("Drag: moves it.")
    -- (its place, its size and what it does in combat are set here only: the panel's own menu had "reset position"
    -- and "fade out in combat" till 7 Dec, the user: "Better placed in settings". AsToldPanel.lua's ns.ToldPanelPlace)
    a:Requires(PanelOn)
    a:Button("Put the panel back", function()
        if ns.ToldCfg then ns.ToldCfg().panelAt = nil end
        if ns.ToldPanelPlace then ns.ToldPanelPlace() end
    end)
    a:Tip("Where it stood before you moved it, at the right of the screen.")
    -- (one size for letters, width and glass together: the user, 2026-11-15, "Yes, one slider")
    a:SliderWith("Panel size", 80, 160, 5,
        function() return (ns.ToldCfg and tonumber(ns.ToldCfg().scale)) or 100 end,
        function(v)
            if ns.ToldCfg then ns.ToldCfg().scale = v end
            if ns.ToldPanelPlace then ns.ToldPanelPlace() end
        end, "%d%%")
    a:Tip("Makes the whole panel and its text bigger or smaller.")
    a:Choice("In combat", nil, nil, { { "stay", "Stays" }, { "aside", "Fades out" } },
        function() return ns.ToldCfg and ns.ToldCfg().fight == "aside" and "aside" or "stay" end,
        function(v) if ns.ToldCfg then ns.ToldCfg().fight = v == "aside" and "aside" or nil end end)
    a:Tip("Fades out: the panel goes faint while you are in combat and comes back after.")
    a:Requires()
    if One() then
        -- (onelog.remarks: the finished quest's line and the player's own remarks; off, both silent. The user, 27 Nov:
        -- "just a brief and VERY short remark + on/off")
        a:CheckWith("Your own remarks on quests", function() return ns.db.onelog.remarks ~= false end, function(v)
            ns.db.onelog.remarks = v and true or false
            if ns.OneLogChanged then ns.OneLogChanged() end
        end)
        a:Tip("A short line in your character's own hand on some quests, and one when a quest is done.")
    else
        -- (One log has no "hold this quest": a click on the quest keeps it, AsToldPanel.lua's menu. The note goes with it)
        a:Header("Which quest it shows")
        a:Note("The panel shows the quest for the place you're in, or else the one you picked up last. To keep one quest on it, right-click the panel and pick \"hold this quest\". It stays until you turn it in or pick \"back to automatic\".")
    end
    -- (a button here, "Follow the quest I'm on", did what the panel's menu does: out, the user 2026-11-15)
    a:Header("Go by the words alone")
    a:Note("As told is for reading your way to a quest. If that's all you want, turn these two off. They're the same switches as on their own tabs.")
    a:CheckWith("Quest objectives on the map", function() return ns.ObjectivesOn() end,
        function(v) ns.SetObjectives(v) ns.RefreshControls() end)
    a:Tip("Untick: your quests' places aren't marked on the map.")
    a:Check("Quest tracker", "tracker", "shown")
end }

PAGES[#PAGES + 1] = { key = "tracker", label = "Quest tracker", build = function(p)
    local T = function() return ns.db.tracker end
    local a = Column(p, 0, 0, HALF)
    a:Header("Quest tracker", ns.ToggleIcon("tracker"))
    a:Check("Show the quest tracker", "tracker", "shown")
    a:Tip("Your tracked quests with something to do in this zone, and their objectives.", "Right-click: view details, find on map. Shift-click: stop tracking, or with chat open, link it. Hover: its areas light up. Wheel: scroll.")
    -- (hideGameTracker: false, true (while ours shows) or "always")
    a:Choice("The game's quest tracker", "tracker", "hideGameTracker", {
        { "show", "Shown" }, { "with", "Hidden while this one shows" }, { "always", "Hidden always" },
    }, function()
        local v = T().hideGameTracker
        return v == "always" and "always" or v and "with" or "show"
    end, function(v)
        T().hideGameTracker = v == "always" and "always" or v == "with"
        ns.OnSettingChanged("tracker", "hideGameTracker")
    end)
    a:Tip("The game's own tracker, under the minimap. Hidden while this one shows: back when the map or this tracker closes. Hidden always: gone even then.")
    a:Requires("tracker", "shown")
    a:Choice("Click a quest", "tracker", "click", {
        { "fold", "Fold its objectives" }, { "details", "Open its details" }, { "map", "Open the game's map" },
    }, function() return T().click or "fold" end, function(v)
        T().click = v ~= "fold" and v or nil
    end)
    a:Tip("Its details: your quest log. The game's map: the world map with the quest beside it; with a controller, its objectives fold instead.")
    a:Check("Attach to the map", "tracker", "detached", true)  -- (ticked: not detached)
    a:Tip("Attached, it moves, fades and hides with the map. Off, it goes anywhere and stays open when the map closes.", "Off: drag its edge or zone name to move it, its corner to size it.")
    -- (One log: on its own the tracker lies on One log's glass, so its background, shade and border rows below are left
    -- out then; the page is built again when this changes)
    if One() and a.last then a.last:HookScript("OnClick", function() if ns.RebuildOptionsPages then ns.RebuildOptionsPages() end end) end
    local free = One() and T().detached and true or false
    a:Requires(function() return T().shown and T().detached end)
    a:Check("Lock it in place", "tracker", "locked")
    a:Tip("No moving or sizing it. Also in the menu on its zone name (right-click).")
    a:Requires(function() return T().shown and not T().detached end)
    a:Choice("Where", "tracker", "attach", {
        { "below", "Below the map" }, { "above", "Above the map" }, { "left", "Left of the map" },
        { "right", "Right of the map" },
    })
    a:Requires("tracker", "shown")
    a:Slider("Width", 140, 800, 5, "tracker", "width", "%d")
    a:Tip("Beside the map (left or right of it) or detached. Above or below the map it's as wide as the map.")
    -- (One log's dragged order, "own", named while One log is on. With the classic log a saved "own" reads as nearest
    -- first (Tracker.lua's Collect), and the row shows its first choice, "Nearest first", for a value not among them)
    local order = {
        { "distance", "Nearest first" }, { "alpha", "Alphabetically" }, { "area", "By sub-zone name" },
        { "level", "By level" }, { "log", "As in the quest log" },
    }
    local orderOne = { unpack(order) }
    orderOne[#orderOne + 1] = { "own", "In your own order" }
    a:Choice("Order", "tracker", "sort", function() return One() and orderOne or order end)
    a:Tip("Nearest first: quests about as near keep their places, so the list doesn't jump about as you walk.")
    a:Check("Finished quests last", "tracker", "finishedLast")
    a:Check("Buttons for quest items", "tracker", "itemButtons")
    a:Check("Sub-zone headings", "tracker", "groupByArea")
    a:Tip("Each quest under the area its nearest objective is in (Kharanos, Coldridge Valley...); quests with nothing here go under Elsewhere.")
    a:Check("Objectives under each quest", "tracker", "objectives")
    a:Indent(true)
    a:Check("Hide finished objectives", "tracker", "hideDoneObjectives")
    a:Check("Counts in a column at the right", "tracker", "countColumn")
    a:Tip("On: \"Harvest Watcher  13/20\", with the counts lined up on the right. Off: \"- Harvest Watcher slain: 13/20\", as the game writes it.")
    a:Requires(function() return T().shown and T().countColumn ~= false end)
    a:Choice("Finished objectives", "tracker", "doneCount", {
        { "count", "Grey, count kept" }, { "tick", "Grey, a tick for the count" },
    })
    a:Requires("tracker", "shown")
    a:Indent()
    if One() then
        -- (onelog.numbers: the counts in the tracker, the panel and the log. The user, 30 Nov: "Maybe we switch, maybe a
        -- setting")
        a:Requires()
        a:Choice("Counts", nil, nil, { { "tally", "Tally strokes" }, { "numbers", "Numbers" } },
            function() return ns.db.onelog.numbers and "numbers" or "tally" end, function(v)
                ns.db.onelog.numbers = v == "numbers"
                if ns.OneLogChanged then ns.OneLogChanged() end
            end)
        a:Requires("tracker", "shown")
    end
    a:Check("Name who takes a finished quest in", "tracker", "turninName")
    a:Tip("A finished quest shows who to turn it in to and where. Needs QuestieDB. Off: \"Ready for turn-in\".")
    a:Requires(function() return T().shown and T().turninName ~= false end)
    a:Indent(true)
    a:Choice("As", "tracker", "turninStyle", {
        { "place", "Gryan Stoutmantle, Sentinel Hill" }, { "prefix", "Turn in: Gryan Stoutmantle" },
        { "where", "Sentinel Hill" },
    })
    a:Indent()
    a:Requires("tracker", "shown")
    a:Advanced(true)
    a:Slider("Tallest before it scrolls", 80, 600, 10, "tracker", "maxHeight", "%d px")
    a:Tip("A longer list scrolls with the mouse wheel.")
    a:Advanced()
    a:Requires()

    local b = Column(p, HALF, 0, HALF)
    b:Header("Which quests")
    b:Requires("tracker", "shown")
    b:Choice("Finished quests", "tracker", "finished", {
        { "show", "Show them" }, { "hide", "Hide them" }, { "only", "Only them" },
    })
    b:Check("Hide low-level (grey) quests", "tracker", "hideGrey")
    b:Check("Hide elite quests", "tracker", "hideElite")
    b:Check("Hide dungeon and raid quests", "tracker", "hideDungeon")
    b:Check("Hide group quests", "tracker", "hideGroup")
    b:Check("Only quests you track", "tracker", "onlyTracked")
    b:Tip("Only quests you've tracked. Off: every quest you can do in this zone.")
    b:Check("Track quests as you accept them", "tracker", "autoTrack")
    b:Tip("Tracks every quest as soon as you accept it.")
    b:Check("Hide it where there are none", "tracker", "hideEmpty")
    b:Choice("Quests in other zones", "tracker", "otherZones", {
        { "always", "Always" }, { "continent", "Only when the map shows a continent" }, { "off", "Never" },
    })
    b:Tip("Tracked quests from other zones, listed under their zone's name after this zone's quests.")
    b:Requires()

    -- the look, under both columns
    local y = math.min(a.y, b.y) - 10
    local pct = function(v) return string.format("%d%%", v * 100 + 0.5) end
    local d = Column(p, 0, y, HALF)
    d:Header("Look")
    d:Requires("tracker", "shown")
    d:Check("Same text as the quest log", "tracker", "textAsLog")
    d:Tip("Uses the same fonts and sizes as the classic quest log. Off: set them below.")
    d:Requires(function() return T().shown and not T().textAsLog end)
    d:Slider("Quest name size", 8, 20, 1, "tracker", "fontSize", "%d")
    d:Requires("tracker", "shown")
    d:TextPart("Sub-zone headings", "tracker", "textSub")
    d:Tip("The sub-zone headings over its quests (and Elsewhere). Its own either way. ", FONT_TIP)
    d:Check("Quest icons", "tracker", "icons")
    d:Tip("A small icon for what each objective wants: kill, collect, use, an event, turn in. Questie's where it's installed, else the game's.")
    d:Check("Titles coloured by difficulty", "tracker", "levelColors")
    d:Tip("Off: every title in gold, as in the game's tracker.")
    d:Check("Levels in a column of their own", "tracker", "levelColumn")
    d:Tip("\"12+  The Killing Fields\": the level (with + for elite or group, D dungeon, R raid) in a column before the title, so the titles line up. Off: \"[12+] The Killing Fields\".")
    d:Requires(function() return T().shown and T().levelColumn ~= false end)
    d:Indent(true)
    d:Check("Gold titles, coloured levels", "tracker", "goldTitles")
    d:Indent()
    d:Requires("tracker", "shown")
    -- (One log writes the headings as the log's places: OneLog.lua's HeadAsLog)
    if not One() then
        d:Check("Quiet sub-zone headings", "tracker", "quietHeadings")
        d:Tip("Sub-zone headings in dim capitals with a thin rule, so they stand apart from the quest titles.")
    end
    d:Check("Flash an objective as it counts up", "tracker", "flashProgress")
    d:Tip("A line flashes white when you get a kill or an item for it, or when the quest is done.")
    d:Advanced(true)
    d:Requires(function() return T().shown and not T().textAsLog end)
    d:Choice("Quest title font", "tracker", "titleFont", ns.FontChoices)
    d:Tip("", FONT_TIP)
    d:Choice("Objective font", "tracker", "textFont", ns.FontChoices)
    d:Tip("", FONT_TIP)
    d:Slider("Zone name size", 8, 24, 1, "tracker", "headerSize", "%d")
    d:Slider("Objective size", 8, 18, 1, "tracker", "objSize", "%d")
    d:Choice("Outline", "tracker", "outline", {
        { "none", "None" }, { "outline", "Thin" }, { "thick", "Thick" },
    })
    d:Requires("tracker", "shown")
    d:Check("Drop shadow", "tracker", "shadow")
    if not One() then d:Check("Gold rule under the zone name", "tracker", "headerArt") end   -- (One log: no rule, TrackerHeadMore)
    d:Advanced()
    d:Requires()
    local e = Column(p, HALF, y, HALF)
    e:Header("Spacing and fading")
    e:Requires("tracker", "shown")
    -- (on its own with One log it lies on One log's glass: no background, shade or border of its own, Tracker.lua's Draw)
    if not free then
        e:Slider("Background opacity", 0, 1, 0.05, "tracker", "bgAlpha", pct, "none")
        e:Slider("Soft shade behind the text", 0, 1, 0.05, "tracker", "textShade", pct, "none")
    end
    e:Advanced(true)
    e:Slider("Between lines", 0, 8, 1, "tracker", "lineGap", "%d px")
    e:Slider("Between quests", 0, 20, 1, "tracker", "questGap", "%d px")
    e:Advanced()
    e:Check("Fade when the mouse isn't on it", "tracker", "fadeOut")
    e:Requires("tracker", "fadeOut")
    e:Advanced(true)
    e:Slider("Faded to", 0, 100, 5, "tracker", "fadeAlpha", "%d%%")
    e:Advanced()
    e:Requires()
    -- its border: the map border's styles
    e:Header("Border")
    e:Requires("tracker", "shown")
    if ns.FramesRows then ns.FramesRows(e, "tracker") end   -- (a frame set round it: from Header & border, 2026-11-16)
    -- (Wood and Gold trimmed from the tracker's list, the user 2026-11-15: "Gold is just classic dialog with
    -- a tint". Still drawn for a player who has one saved, and listed for them alone so the box is not blank)
    local styles = { { "map", "Same as the map's" }, { "dialog", "Classic dialog" }, { "tooltip", "Tooltip" },
                     { "line", "Thin line" }, { "none", "None" } }
    local had = ns.db.tracker.borderStyle
    if had == "gold" then table.insert(styles, 3, { "gold", "Gold" }) end
    if not free then
        e:Choice("Style", "tracker", "borderStyle", styles)
        e:Tip("Same as the map's: copies the map's border so the two match. The settings below are for the other styles.")
        e:Advanced(true)
        e:Check("Joined to the map's border", "tracker", "joinBorders")
        e:Tip("When attached, the tracker and the map share one border. Doesn't work with the game's own map border.")
        e:Slider("Thickness", 0.5, 2, 0.05, "tracker", "borderSize", "%.2fx")
        e:Slider("Distance from the tracker", -12, 20, 1, "tracker", "borderGap", "%d px")
        e:Choice("Colour", "tracker", "borderColor", {
            { "natural", "As drawn" }, { "gold", "Gold" }, { "bronze", "Bronze" },
            { "silver", "Silver" }, { "dark", "Dark" }, { "class", "My class colour" },
        })
        e:Advanced()
    end
    e:Requires()
end }

-- the quest window (Tracker.lua): how it opens, where it sits, what's on it
PAGES[#PAGES + 1] = { key = "questlog", label = "Quest log", build = function(p)
    local q = function() return ns.db.questlog end
    local attached = function() return q().shown and not q().detached end
    local a = Column(p, 0, 0, HALF)
    a:Header("Quest log")
    -- new or classic (with the world map only): one pick; the new one's rows are its key and a way to its look,
    -- the classic one's are all the rest of this page (the user: "we hide its settings for tuning it unless its
    -- enabled. Its either or, new log or classic log")
    -- new or classic: one pick with "Use the world map" (MapKinds.SetWorld). New: the world map and its log, whose
    -- rows are its keys and a way to its look. Classic: the big map and the classic rows, the old big map's rules
    -- (the user, 2026-11-22: "we hide its settings for tuning it unless its enabled"; "With classic ticked, worldmap
    -- is off. if classic log on, old bigmap rules apply")
    if MapKinds.Here() then
        a:Choice("Your quest log", nil, nil, { { "new", "New" }, { "classic", "Classic" } },
            function() return MapKinds.World() and "new" or "classic" end, function(v) MapKinds.SetWorld(v == "new") end)
        a:Tip("New: Waymark's world map and its quest log. Classic: the big map and the classic quest log (below), as before.")
        a:Note("Classic comes with the big map.")   -- (said plainly: Waymark main for the user, 2026-11-23)
    end
    if MapKinds.NewLog() then
        a:CheckWith(MapKinds.LLabel(), MapKinds.TakesL, function(v)
            MapKinds.SetTakesL(v)
            if ns.RebuildOptionsPages then ns.RebuildOptionsPages() end
        end)
        a:Tip(MapKinds.L_TIP)
        -- (L opens the world map with the log: the user, 2026-11-22, "Yes make". Only with L on the log; the quest
        -- log session's switch, WorldAlone.lua W.LOpensMap / SetLOpensMap)
        local W = ns.WorldLog
        if MapKinds.TakesL() and W.SetLOpensMap then
            local key = W.QuestKeyName and W.QuestKeyName() or "The quest log key"
            a:CheckWith(key .. " opens the world map with it", W.LOpensMap, W.SetLOpensMap)
            a:Tip("Off: " .. key .. " opens the log alone, and " .. MapKinds.MapKeyWords() .. " in it opens the map.")
        end
        a:Note("How it looks and what it shows: the World map page, and the cog on the map.")
        a:Button("Go to: World map", function() if ns.OpenOptionsPage then ns.OpenOptionsPage("bigworld") end end)
        return
    end
    -- ("the classic quest log", the pick's own word: "Waymark's quest log" read as the new one. Waymark main, 2026-11-23)
    a:Check("Use the classic quest log", "questlog", "shown")
    a:Tip("A quest's page beside the map: objectives, description, rewards and buttons. Off: the game's quest log instead.", "Right-click a quest in the tracker: view details.")
    a:Requires("questlog", "shown")
    a:Check("Also from its pins on the map", "questlog", "fromPins")
    a:Tip("Clicking a quest's pin or area on the map opens its page. Highlighting the quest moves to the right-click menu.")
    -- (with the window's own settings, not its buttons: moved here 2026-11-03)
    a:Check("Light up its spots and areas while open", "questlog", "glow")
    a:Tip("Highlights the open quest's spots and turn-in on the map, like hovering it in the tracker.")
    -- (with the big map, in a release: "Open it with the big map". The quest log key's two rows are the classic
    -- log's; the new log has its own one above)
    -- (with the world map there is no classic window: Classic is the big map)
    if not MapKinds.World() then
        a:Check("Open it with the big map", "questlog", "withBig")
        a:Tip("The quest log opens beside the map when the map goes big, and closes when it goes small. The big map leaves room for it.")
    end
    a:Check("Open it with the quest log key", "questlog", "keyL")
    a:Tip("While the map shows, your quest log key (L) opens this window instead of the game's quest log.")
    a:Check("Replace the game's quest log", "questlog", "replaceGame")
    a:Tip("Your quest log key opens this window, map or not, and the game's quest log stays closed.")
    -- (your whole log at the window's top is always there now: no switch, 2026-11-03)
    a:Check("Your zone's quests first", "questlog", "listHereFirst")
    a:Tip("Lists your quests at the top of the window. Click a zone to fold it, Shift-click to track or untrack all its quests. Drag the line under the list to resize it.")
    a:Check("Fold other zones at first", "questlog", "listFoldOthers")
    a:Tip("The zone you're in starts open, the others folded. A zone you fold or open yourself stays that way (until you change this).")
    a:Check("Levels in difficulty colours", "questlog", "listLevelColors")
    a:Tip("Grey, green, yellow, orange, red, as the game colours quests, toned darker on the parchment.")
    -- (the log's share: dragging the line under it; Escape always closes the window. No settings, 2026-11-03)
    a:Requires()

    a:Header("Placement")
    a:Requires("questlog", "shown")
    a:Check("Attach to the map", "questlog", "detached", true)  -- (ticked: not detached)
    a:Tip("Attached, it sits beside the map. Off, you place it anywhere: drag its top bar to move it, its bottom-right corner to scale it, its bottom edge for its height.")
    a:Requires(attached)
    a:Choice("Side", "questlog", "side", {
        { "auto", "Whichever has room (right first)" }, { "right", "Right of the map" }, { "left", "Left of the map" },
    })
    a:Check("Match the map's height", "questlog", "matchHeight")
    a:Tip("As tall as the map. Off: set its height below, or drag its bottom edge.")
    a:Requires(function() return attached() and q().matchHeight end)
    a:Indent(true)
    a:Check("Reach down past the tracker", "questlog", "pastTracker")
    a:Tip("With the tracker below the map: down to the tracker's bottom.")
    a:Indent()
    a:Requires(attached)
    a:Advanced(true)
    a:Check("Shadow in the seam", "questlog", "seam")
    a:Slider("Gap from the map", -6, 20, 1, "questlog", "gap", "%d px")
    a:Advanced()
    a:Requires(function() return q().shown and (q().detached or not q().matchHeight) end)
    a:Slider("Height", 260, 900, 10, "questlog", "height", "%d")
    a:Tip("When it doesn't match the map's height, or is detached.")
    a:Requires("questlog", "shown")
    a:Slider("Size", 0.6, 2, 0.05, "questlog", "scale", "%.2fx")
    a:Tip("1x: as big as the rest of your interface. Detached, its corner grip sets this too.")
    a:Requires(function() return q().shown and q().detached end)
    a:Check("Only while the map shows", "questlog", "onlyWithMap")
    a:Tip("Off: it stays open when the map closes, until you close it.")
    a:Check("Lock it in place", "questlog", "locked")
    -- (lost off the screen: back where the game's quest log opens, still on its own)
    a:Button("Reset position", function()
        q().pos = { 16, UIParent:GetHeight() - 104 }
        ns.OnSettingChanged("questlog", "detached")
        ns.RefreshControls()
    end)
    a:Tip("Lost it off the screen? Back to the top left, where the game's quest log opens.")
    a:Requires()

    local b = Column(p, HALF, 0, HALF)
    b:Header("On the page")
    b:Requires("questlog", "shown")
    b:Check("Objectives", "questlog", "objectives")
    b:Check("Description", "questlog", "description")
    b:Check("Rewards panel", "questlog", "rewards")
    b:Check("Level and type by the title", "questlog", "levelTag")
    b:Tip("[12] for its level; Elite, Dungeon, Raid or Group where it's one.")
    b:Check("Quest chain", "questlog", "chain")
    b:Tip("Every step of the quest's chain, with the ones you've done ticked. Click a step you don't have yet to read about it. Needs QuestieDB.")
    -- (QuestWords.lua, out of the Lab for 1.3: only in a build that carries it)
    if ns.QuestWords then
        b:Check("The giver's words for steps you don't have yet", "questlog", "chainWords")
        b:Tip("For a chain step you don't have yet, shows what its quest giver says.")
        b.last.bfiDep = function() return ns.db.questlog.chain and true or false end
    end
    b:Check("Who gave it and who takes it", "questlog", "people")
    b:Tip("From QuestieDB: the names of the quest's giver and of who takes it in, with their zones.")
    b:Advanced(true)
    b:Check("Quest ID", "questlog", "questID")
    b:Advanced()
    b:Requires()

    -- (which of the page's four buttons show: fine-tuning, all four on in every preset)
    b:Advanced(true)
    b:Header("Buttons")
    b:Requires("questlog", "shown")
    b:Check("Abandon", "questlog", "abandon")
    b:Check("Share", "questlog", "share")
    b:Check("Track", "questlog", "track")
    b:Check("Focus", "questlog", "focus")
    b:Requires()
    b:Advanced()

    local pct = function(v) return string.format("%d%%", v * 100 + 0.5) end
    b:Header("Look")
    b:Requires("questlog", "shown")
    b:Choice("Page", "questlog", "paper", {
        { "parchment", "Parchment (Forever's quest log)" }, { "dark", "Dark, as the tracker" },
    })
    -- (the log list's look, here with the page's since 2026-11-03)
    b:Choice("Quest list", "questlog", "logStyle", {
        { "leather", "Leather" }, { "classic", "Classic dark list" }, { "parchment", "Plain parchment" },
    })
    b:Tip("The list of your quests at the top. Leather: a dark brown pane, cream text. Classic dark list: as the game's own log, gold titles on black. Plain parchment: the page's own colours (on the Dark page, the tracker's).")
    b:Requires(function() return q().shown and q().logStyle == "parchment" and q().paper == "dark" end)
    b:Check("Gold quest titles", "questlog", "listGoldTitles")
    b:Tip("With the Dark page: the quest titles in the game's gold, white when selected, instead of light grey.")
    b:Requires("questlog", "shown")
    b:Slider("Opacity", 0.3, 1, 0.05, "questlog", "alpha", pct)
    b:Advanced(true)
    b:Check("Fade when the mouse isn't on it", "questlog", "fadeOut")
    b:Requires("questlog", "fadeOut")
    b:Slider("Faded to", 0, 100, 5, "questlog", "fadeAlpha", "%d%%")
    b:Advanced()
    b:Requires()

    -- its frame: its own, or the map border's styles
    b:Header("Border")
    b:Requires("questlog", "shown")
    b:Choice("Style", "questlog", "borderStyle", Trimmed({
        { "own", "The quest log's own" }, { "dialog", "Classic dialog" },
        { "gold", "Gold" }, { "tooltip", "Tooltip" }, { "wood", "Wood" }, { "line", "Thin line" }, { "none", "None" },
    }, ns.db.questlog.borderStyle))
    b:Advanced(true)
    b:Slider("Thickness", 0.5, 2, 0.05, "questlog", "borderSize", "%.2fx")
    b:Slider("Distance from the window", -12, 20, 1, "questlog", "borderGap", "%d px")
    b:Choice("Colour", "questlog", "borderColor", {
        { "natural", "As drawn" }, { "gold", "Gold" }, { "bronze", "Bronze" },
        { "silver", "Silver" }, { "dark", "Dark" }, { "class", "My class colour" },
    })
    b:Advanced()
    b:Requires()

    -- each part of the window's text: font, size, outline (colours: the look); fine-tuning
    b:Advanced(true)
    b:Header("Quest log text")
    b:Note("Each part of the window's text: its font, size and a thin outline. The colours come from the log look and the page. The tracker can follow these too (Quest tracker page).")
    b:SubHeader("In the log list")
    b:Requires("questlog", "shown")
    -- (no outline on plain parchment with the Parchment page: it smudged the ink)
    local inkOk = function() return not (q().logStyle == "parchment" and q().paper ~= "dark") end
    b:TextPart("\"Quest Log\" heading", "questlog", "textHead", inkOk)
    b:Tip("The heading over the list, and its quest count. ", FONT_TIP)
    b:TextPart("Zone names", "questlog", "textZone", inkOk)
    b:Tip("The zone headings in the list (no outline on plain parchment).", FONT_TIP)
    b:TextPart("Quest names in the list", "questlog", "textQuest", inkOk)
    b:Tip("Each quest in the list, its level and (Complete) too. ", FONT_TIP)
    b:SubHeader("On the quest's page")
    b:Requires("questlog", "shown")
    b:TextPart("Quest title", "questlog", "textTitle")
    b:Tip("The quest's name at the top of its page. ", FONT_TIP)
    b:TextPart("Section headings", "questlog", "textSect")
    b:Tip("Description and Quest chain. ", FONT_TIP)
    b:TextPart("Quest details", "questlog", "textDetail")
    b:Tip("The short summary, the objectives and the description. ", FONT_TIP)
    b:TextPart("Small print", "questlog", "textSmall")
    b:Tip("Level and part of the chain, From and To, notes. ", FONT_TIP)
    b:TextPart("Quest chain steps", "questlog", "textChain")
    b:Tip("Each step of the chain (the level and \"in your log\" a little smaller).", FONT_TIP)
    b:Requires()
    b:Advanced()
end }

local function TypeCheck(col, label, key)
    col:CheckWith(label,
        function() return ns.db.townsfolk.types[key] end,
        function(v)
            ns.db.townsfolk.types[key] = v or nil
            ns.OnSettingChanged("townsfolk", "types")
        end, true)
end

PAGES[#PAGES + 1] = { key = "people", label = "Townsfolk", build = function(p)
    local types = ns.TOWNSFOLK_TYPES or { services = {}, vendors = {} }
    local trainers = { ["Class Trainer"] = true, ["Weapon Master"] = true, ["Portal Trainer"] = true }
    local a = Column(p, 0, 0, HALF)
    a:Header("Townsfolk", ns.ToggleIcon("townsfolk"))
    a:Check("Show", "townsfolk", "shown")
    a:Tip("Uses the same data as quests (Quests page), plus the townsfolk you've learned by talking to them.")
    a:Requires("townsfolk", "shown")
    a:Slider("Opacity", 0, 1, 0.05, "townsfolk", "alpha")
    a:Requires()
    -- which ones, and how big: by place
    a:Header("Which townsfolk, and how big")
    -- One list, and a switch for the place it is for: the open world, towns, capitals. It opens on the place
    -- you stand in, so a tick changes the map in front of you. (Towns and capitals had their own lists on the
    -- Towns page, behind advanced: a tick here did nothing in a town. "SO easily missed", the user 2026-11-15.)
    -- ns.folkPlace: the place picked on this page (nil: where you stand).
    local VIEW = { town = "townView", city = "cityView" }
    local function Standing()
        local map = BattlefieldMapFrame
        local onCity = map and map.GetMapID and ns.CITY_MAPS and ns.CITY_MAPS[map:GetMapID()]
        if onCity or (ns.InCityView and ns.InCityView()) then return "city" end
        if ns.InTownView and ns.InTownView() then return "town" end
        return "world"
    end
    local function Place() return ns.folkPlace or Standing() end
    local function Own() local v = VIEW[Place()] return v and ns.db[v].ownTypes and v or nil end
    local function List() local v = Own() return v and ns.TownTownsfolk(v) or ns.db.townsfolk end
    local function Changed(key) ns.OnSettingChanged(Own() or "townsfolk", key) end
    -- (three tabs, not a dropdown: "Dropdown is not hitting it for me", the user 2026-11-15. The Size under
    -- them is that place's, said by the tab: on its own above it changed with where you stood, unsaid.)
    local here = Standing()
    local tabs = {}
    local function TabLook()
        for _, b in ipairs(tabs) do
            local on = b.place == Place()
            if on then b.text:SetTextColor(1, 1, 1) else b.text:SetTextColor(1, 0.82, 0) end
            b.under:SetShown(on)
        end
    end
    do
        local tx = a:Left() + 4
        for _, t in ipairs({ { "world", "The open world" }, { "town", "Towns" }, { "city", "Capitals" } }) do
            local b = CreateFrame("Button", nil, p)
            b.place = t[1]
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            b.text:SetText(t[2] .. (t[1] == here and "  |cff4ddf4d(you are here)|r" or ""))
            -- (the town view's and the city view's own icons, as on the map's buttons and the Towns tab)
            local icon = t[1] ~= "world" and ns.ToggleIcon and ns.ToggleIcon(t[1])
            if icon then
                local tex = b:CreateTexture(nil, "OVERLAY")
                tex:SetSize(16, 16)
                tex:SetPoint("LEFT", 8, 1)
                if not ns.SetIconArt(b, tex, icon) and icon:find("\\Icons\\", 1, true) then
                    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                end
                b.text:SetPoint("LEFT", tex, "RIGHT", 5, 0)
                b:SetSize(b.text:GetStringWidth() + 24 + 21, 24)
            else
                b.text:SetPoint("CENTER", 0, 1)
                b:SetSize(b.text:GetStringWidth() + 24, 24)
            end
            b:SetPoint("TOPLEFT", p, "TOPLEFT", tx, a.y)
            b.under = b:CreateTexture(nil, "ARTWORK")
            b.under:SetColorTexture(1, 0.82, 0, 0.9)
            b.under:SetPoint("BOTTOMLEFT", 6, 0)
            b.under:SetPoint("BOTTOMRIGHT", -6, 0)
            b.under:SetHeight(2)
            b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            b:SetScript("OnClick", function()
                ns.folkPlace = t[1]
                TabLook()
                ns.RefreshControls()
            end)
            tabs[#tabs + 1] = b
            tx = tx + b:GetWidth() + 6
        end
        TabLook()
        a.y = a.y - 32
    end
    a:SliderWith("Size", 0.2, 2, 0.05,
        function()
            local v = VIEW[Place()]
            return v and ns.db[v].sizes.townsfolk or ns.db.townsfolk.scale
        end,
        function(value)
            local v = VIEW[Place()]
            if v then
                ns.db[v].sizes.townsfolk = value
                ns.OnSettingChanged(v, "sizes")
            else
                ns.db.townsfolk.scale = value
                ns.OnSettingChanged("townsfolk", "scale")
            end
        end, "%.2fx")
    a:Tip("How big townsfolk are drawn in the place picked above.")
    a:Requires(function() return Place() ~= "world" end)
    a:CheckWith("The same kinds as the open world", function() return VIEW[Place()] ~= nil and not Own() end, function(on)
        local v = VIEW[Place()]
        if not v then return end
        ns.db[v].ownTypes = not on
        ns.OnSettingChanged(v, "ownTypes")
        ns.RefreshControls()
    end)
    a:Requires(function()
        if VIEW[Place()] then return Own() ~= nil end
        return ns.IsShown("townsfolk")
    end)
    local function Folk(label, key)
        a:CheckWith(label, function() return List().types[key] end, function(v)
            List().types[key] = v or nil
            Changed("types")
        end, true)
    end
    a:Grid(3)
    a:SubHeader("Trainers")
    Folk("Profession trainers", "professions")
    a:Indent(true)
    a:CheckWith("Only your professions", function() return List().myProfessionsOnly end, function(v)
        List().myProfessionsOnly = v and true or false
        Changed("myProfessionsOnly")
    end, true)
    a:Indent()
    for _, t in ipairs(types.services) do
        if trainers[t.key] then Folk(t.label, t.key) end
    end
    a:SubHeader("Services")
    for _, t in ipairs(types.services) do
        if not trainers[t.key] then Folk(t.label, t.key) end
    end
    a:SubHeader("Vendors")
    for _, t in ipairs(types.vendors) do Folk(t.label, t.key) end
    a:Grid()
    a:Advanced(true)
    a:Requires()
    a:Choice("A spirit healer is drawn as", "townsfolk", "graveMark", {
        { "stone", "A headstone" }, { "game", "The game's icon" },
    })
    a:Advanced()
    a:Note("Food, drink and ammo follow your level: no more than 20 levels below it.")

    -- merging and learned townsfolk (Townsfolk.lua)
    local m = Column(p, 0, nil, HALF)
    m:Header("Less clutter")
    m:Requires("townsfolk", "shown")
    m:Slider("Merge same type within", 0, 100, 5, "townsfolk", "mergeYards", "%d yd", "off")
    m:Tip("Townsfolk of the same type this close together share one pin; its tooltip lists them all. Off: one pin each.")
    m:Check("Different types too", "townsfolk", "mergeKinds")
    m:Tip("A smith, an armourer and a cook side by side share one pin as well, showing the first type in the list; its tooltip lists each of them.")
    m:Requires()
    local l = Column(p, HALF, nil, HALF)
    l:Header("Learned townsfolk")
    l:Check("Keep learning", "townsfolk", "record")
    l:Tip("Vendors, trainers and flight masters you talk to are remembered, on all your characters.")
    l:Check("Show them on the map", "townsfolk", "useLearned")
    l:Tip("Shows the ones you've learned too. No NPC is shown twice.")
    l:Live(function()
        if not ns.LearnedTownsfolkStats then return "" end
        local n, here = ns.LearnedTownsfolkStats()
        return string.format("Known: %d townsfolk (%d on this map)", n, here)
    end)
    l:Button("Forget all of them (Shift-click)", function()
        if IsShiftKeyDown() then ns.ForgetLearnedTownsfolk() end
    end)
end }

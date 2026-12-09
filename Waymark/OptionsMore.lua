local _, ns = ...

-- Settings pages: Boats & zeppelins, You & your group, Rares, The book & map ink, Exploration, Caves & dungeons, Context profiles, Your presets & sharing, Combat bars, Dev, Themes (not done), the Lab's pages.
-- Moved here from Options.lua as they were (Housekeeping, 2026-12-02), so a session reads only the pages it
-- works on. The settings window, its widgets and the quick options stay in Options.lua, which hands its
-- helpers over in ns.OptionsParts. The pages' order in the list is the load order in Waymark.toc.
local P = ns.OptionsParts
local CONTENT_W = P.CONTENT_W
local CYCLE = P.CYCLE
local Column = P.Column
local CreateCheck = P.CreateCheck
local HALF = P.HALF
local INK_HEAD = P.INK_HEAD
local INK_SOFT = P.INK_SOFT
local Ink = P.Ink
local Needs = P.Needs
local PAGES = P.PAGES
local ROW_W = P.ROW_W
local RedButton = P.RedButton
local Setting = P.Setting
local UnfoundRows = P.UnfoundRows
local controls = P.controls

-- Boats, zeppelins and the tram (Transports.lua): a page of their own since 2026-11-13. They are ink on
-- the map, not pins, and were on the Townsfolk page before. (Forever releases only: tools/build_era_release.py)
PAGES[#PAGES + 1] = { key = "traversal", label = "Boats & zeppelins", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Boats & zeppelins")
    a:Check("Show", "transports", "shown")
    a:Tip("Inked on the map itself: the tram at its stops, and on a continent's map a dotted line along the way each boat and zeppelin goes.")
    a:Requires("transports", "shown")
    a:Check("Boats", "transports", "boats")
    a:Check("Zeppelins & skyships", "transports", "zeppelins")
    a:Check("The tram", "transports", "trams")
    a:Check("On the continent map too", "transports", "continent")
    a:Check("Dotted routes", "transports", "routes")
    a:Tip("On a continent's map, zoomed out: the sea lanes and where they go.")
    -- (Boats.lua, out of the Lab for 1.3: only in a build that carries it)
    if ns.BoatsRefresh then
        a:Check("Boats where they are", "transports", "live")
        a:Tip("Once you have ridden a boat or zeppelin, its ship is drawn on the map where the boat is now.")
        a:Check("A dotted wake behind them", "transports", "wake")
        a.last.bfiDep = function() return ns.db.transports.live and true or false end
        -- (the moving ships' own size: "Size" below never touched them, a player on CurseForge 2026-11-16)
        a:Slider("Ships & zeppelins: size", 0.5, 3, 0.05, "transports", "shipScale", "%.2fx")
        a.last.bfiDep = function() return ns.db.transports.live and true or false end
    end
    a:Check("Anchors & pennants", "transports", "marks")
    a:Tip("A small anchor at each pier and a pennant at each zeppelin tower.")
    a:Slider("Anchors, pennants & tram: size", 0.2, 2, 0.05, "transports", "scale")
    -- (nothing to size with the anchors off and the tram off)
    a.last.bfiDep = function() local t = ns.db.transports return (t.marks or t.trams) and true or false end
    a:Slider("Opacity", 0, 1, 0.05, "transports", "alpha")
    a:Requires()
end }

PAGES[#PAGES + 1] = { key = "group", label = "You & your group", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Player & group")
    a:Check("Show", "party", "shown")
    a:Tip("Hiding these also hides your own arrow: the game draws them together.")
    a:Slider("Opacity", 0, 1, 0.05, "party", "alpha")
    -- (docked over the minimap the arrow's size does not follow this: greyed there, and said so only then.
    -- "We know why, but they dont", the user 2026-11-15)
    local function NotDocked() return not (ns.Docked and ns.Docked()) end
    a:Requires(NotDocked)
    a:Slider("Player arrow", 0, 48, 1, "mapFrame", "arrowSize", "%d", "game default")
    a:Requires()
    if not NotDocked() then a:Note("The arrow's size can't be changed while the map is docked over the minimap.") end
    a:Check("Classic map arrow", "cave", "classicArrow")
    a:Tip("The classic world map's arrow for you, on the zone map and in caves.")
    a:Slider("Group icons", 0, 32, 1, "mapFrame", "groupSize", "%d", "game default")
    a:Header("Group members")
    a:Check("Dots in class colours", "party", "classColors")
    a:Check("Tooltips on hover", "party", "hover")
    a:Tip("Name, level, health and distance. Several members close together share one tooltip.")

    local b = Column(p, HALF, 0, HALF)
    b:Header("Line to party member", ns.ToggleIcon("line"))
    b:Check("Show", "line", "shown")
    b:Requires("line", "shown")
    b:Slider("Opacity", 0.1, 1, 0.05, "line", "alpha")
    b:Slider("Thickness", 1, 8, 1, "line", "thickness", "%d")
    b:Requires()
end }

-- rares, and gathering nodes (TomTom's waypoints: left
-- off the pages until they show on this map; Waypoints.lua and its settings are kept)
PAGES[#PAGES + 1] = { key = "rares", label = ns.GatherPulled() and "Rares & treasures" or "Rares & gathering nodes", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header(Needs("Rares & treasures", "RareScanner"), ns.ToggleIcon("rares"))
    a:Check("Show", "rares", "shown")
    a:Tip("What shows follows RareScanner's own world map filters.")
    a:Requires("rares", "shown")
    a:Advanced(true)
    a:Slider("Opacity", 0, 1, 0.05, "rares", "alpha")
    a:Slider("Size", 0.2, 2, 0.05, "rares", "scale")
    a:Check("RareScanner's own icons", "rares", "rsIcons")
    a:Requires()

    a:Advanced()
    a:Header("Rares & chests (built in)", ns.ToggleIcon("wilds"))
    a:Check("Show", "wilds", "shown")
    a:Tip("Where each rare is, its level and what it drops." .. (ns.WILDS_TREASURE and " Also where chests can spawn." or "") .. " No respawn timers; RareScanner has those.")
    a:Requires("wilds", "shown")
    a:Check("Rares", "wilds", "rares")
    a:Check("Rare elites", "wilds", "elites")
    if ns.WILDS_TREASURE then  -- (off for 1.2, Wilds.lua)
        a:Check("Treasure chest spots", "wilds", "treasure")
        a:Tip("Every spot a chest can spawn. Some zones have dozens, so it's off by default.")
    end
    a:Advanced(true)
    a:Check("A rare's path while hovered", "wilds", "paths")
    do  -- (unset: the coin on Forever, the dragons on Era, as Wilds.lua draws it)
        local get, set = Setting("wilds", "look")
        a:Choice("Rare mark", "wilds", "look", {
            { "coin", ns.FOREVER and "The game's (dark coin, white star)" or "The game's (gold star)" },
            { "dragon", "Classic dragons (silver rare, gold elite)" },
        }, function() return get() or (ns.FOREVER and "coin" or "dragon") end, set)
    end
    a:Slider("Size", 10, 28, 1, "wilds", "size", "%d")
    a:Requires()
    a:Advanced()
    a:Check("Boss loot: \"what they carry\" in boss menus", "wilds", "bossLoot")
    a:Tip("A boss's own loot with drop chances, then its quest items. No world drops.")

    -- (from the Townsfolk tab, where it sat between the pins' rows and their list: "placement?", the user
    -- 2026-11-15. It is about what the water gives, as the nodes are.)
    if ns.SetupFishing then
        a:Header("Fisherman's mode")
        a:Check("Show", "fishing", "shown")
        a:Tip("Colours the water by how well you can fish there. Green: no fish get away. Yellow: some do. Red: most do. The header also shows the zone's fishing level.")
        a:Requires("fishing", "shown")
        a:Slider("Strength", 0.2, 1, 0.05, "fishing", "alpha")
        a:Requires()
    end
    local b = Column(p, HALF, 0, HALF)
    if ns.GatherPulled() then
        b:Header("Gathering nodes")
        b:Note("Needs the GatherMate2 addon: with it on, its nodes show on the map, and the switches appear here.")
        return
    end
    b:Header("Gathering nodes", ns.ToggleIcon("gather"))
    b:Check("Show", "gather", "shown")
    b:Requires("gather", "shown")
    b:Advanced(true)
    b:Slider("Opacity", 0, 1, 0.05, "gather", "alpha")
    b:Slider("Size", 0.2, 2, 0.05, "gather", "scale")
    b:Advanced()
    local ownNodes = ns.GatherOwnData and ns.GatherOwnData()  -- (no Waymark_Nodes in Forever's release)
    if ns.AddonPresent("GatherMate2") then
        if ownNodes then
            b:Choice("Nodes from", "gather", "source", {
                { "gathermate", "GatherMate2" }, { "own", "Waymark" },
            })
            b:Tip("GatherMate2: its database and its node filters, shown on this map and the minimap. Waymark: its own data, with what you gather added.")
        end
        b:Choice("Look", "gather", "look", {
            { "ink", "Waymark's marks" }, { "gathermate", "GatherMate2's icons" },
        })
        b:Tip("Waymark's marks: a small drawing for each herb, ore, chest or fish. GatherMate2's icons: on its own nodes only.")
        b:Check("Follow GatherMate's own rules", "gather", "follow")
        b:Tip("Also hides what GatherMate2's own filters hide, like nodes for a profession you don't have.")
    else
        b:Note(ownNodes and "With GatherMate2 installed, you can show its nodes here instead of Waymark's."
            or "Needs GatherMate2: install it and its nodes show here in Waymark's marks.")
    end
    b:Check("Only what you can gather", "gather", "canGather")
    b:Tip("Hides herbs and ore your skill can't gather yet. Without the profession, none of its nodes show.")
    b:Advanced(true)
    b:Check("Colour by skill-up chance", "gather", "tint")
    b:Tip("Marks take the trade skill colours: orange, yellow, green and grey by your skill, red when it's too low.")
    b:Check("Fade spots you've never gathered", "gather", "fadeUnseen")
    b:Check("Show on the minimap", "gather", "minimap")
    b:Tip("The nearest spots, on the game's minimap. With the map as your minimap, they're on it anyway.")
    b:Slider("Ring distance", 50, 240, 5, "gather", "ringYards", "%d yards")
    b:Tip("While you track herbs or ore, nearby spots become rings. A dot inside the ring means the node is up. An empty ring means it isn't.")
    b:Advanced()
    b:SubHeader("Node types")   -- (part of this section, not one of its own)
    for _, t in ipairs(ns.GATHER_TYPES or {}) do
        b:CheckWith(t.label,
            function() return ns.db.gather.types[t.key] end,
            function(v)
                ns.db.gather.types[t.key] = v or nil
                ns.OnSettingChanged("gather", "types")
            end)
    end
    b:Button("Show hidden node types again", function()
        wipe(ns.db.gather.off)
        ns.OnSettingChanged("gather", "off")
    end)
    b:Tip("Right-clicking a mark hides that kind of node. This brings them all back.")
    if ns.AddonPresent("GatherMate2") then
        b:Button("Copy your GatherMate2 nodes", function()
            local n = ns.ImportGatherMate and ns.ImportGatherMate()
            print("Waymark: " .. tostring(n or 0) .. " GatherMate2 nodes copied to your own spots.")
        end)
        b:Tip("Adds your GatherMate2 nodes to Waymark's. Only do this once, or they're counted twice.")
    end
    b:Requires()
end }

-- your own marks on the maps, and the found notes' book (Ink.lua, Notebook.lua)
PAGES[#PAGES + 1] = { key = "ink", label = "The book & map ink", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Your map ink", ns.ToggleIcon("quill"))
    a:Check("On the map", "ink", "shown")
    a:Tip("Routes, marks and notes you drew on the zone maps. The ink button on the map switches it.", "Ctrl-drag a mark to move it (with the quill out, just drag); right-click it for more.")
    a:Check("Dungeons too", "ink", "dungeons")
    a:Tip("The ink button hides your ink on dungeon floors as well. Off: it stays on them whatever the button says.")
    a:Requires("ink", "shown")
    a:Slider("Opacity", 0.1, 1, 0.05, "ink", "alpha")
    a:Slider("Note size", 0.6, 1.6, 0.1, "ink", "textSize", "%.1f")
    a:Requires()
    a:Button("Take up the quill", function() if ns.QuillToggle then ns.QuillToggle() end end)
    a:Tip("Opens the quill's bar: draw routes and marks and write notes on the map.", "Also: Shift-click the ink button on the map, or /waymark ink. Again: put it down.")
    a:Header("The book", ns.ToggleIcon("book"))
    a:Choice("What's in the book", "notebook", "kind", {
        { "story", "The wanderer's story" }, { "notes", "Notes only" }, { "blank", "Blank journal" },
    })
    a:Tip("Notes only: the dungeon tips, maps and quest lines, without the story. Blank: empty pages of your own. Changing it hides pages, it deletes nothing.")
    a:CheckWith("Book button on the map",
        function() return ns.db.toggles.list.book end,
        function(v)
            ns.db.toggles.list.book = v and true or false
            ns.OnSettingChanged("toggles", "list")
        end, true, ns.MEDIA .. "BookIcon")
    a:Tip("Click it to open the book, right-click for more. There's also a key: Esc > Options > Keybindings > AddOns > Waymark.")
    a:Button("Open the book", function() if ns.ToggleNotebook then ns.ToggleNotebook() end end)
    a:Button("Reset the whole book", function() if ns.AskBookReset then ns.AskBookReset() end end)
    a:Button("Bring back what was reset", function() if ns.BookBack then ns.BookBack(true) end end)
    a:Tip("A reset sets your words and ink aside. Nothing is deleted. To reset one page, use the quill's bar.")
    -- (the book's campsites on the zone maps, Camps.lua: only in a build that carries it. On or off, and the ones
    -- a right-click hid brought back: the user, 2026-11-14)
    if ns.SetupCamps then
        a:CheckWith("Campsites on the map",
            function() return ns.db.notebook.camps ~= false end,
            function(v) ns.db.notebook.camps = v and true or false end)
        a:Button("Bring back hidden campsites", function() if ns.CampDev then ns.CampDev("show") end end)
        a:Tip("A small campfire where each page was written. Click one for its page, right-click to hide it.")
    end
    a:Tip("Pages someone left about the dungeons. Their numbered rings show on the dungeon maps.", "Click the stamp in a dungeon map's corner for its page. /waymark notes opens the book too.")
end }

PAGES[#PAGES + 1] = { key = "explore", label = "Exploration", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Unexplored land")
    UnfoundRows(a)   -- (the same rows as on The map's look)
    -- (its settings have no row of their own now: named here so "its settings" from the map's button, and a
    -- reset of this page, still find the page)
    p.bfiKeys = p.bfiKeys or {}
    for _, k in ipairs({ { "explore", "shown" }, { "explore", "fogAlpha" }, { "pencil", "on" } }) do table.insert(p.bfiKeys, k) end
    a:Header("Pins in unexplored land")
    a:Check("Hide quest pins there", "explore", "hideQuests")
    a:Check("Hide townsfolk, rares, nodes there", "explore", "hideOthers")
    a:Header("Discoveries")
    a:Check("Gold flash where you discover an area", "explore", "flash")
    a:Live(function()
        local map = BattlefieldMapFrame
        local id = map and map:GetMapID()
        -- (called plainly: "a and f()" would keep only its first result)
        if not (ns.ExplorationProgress and id) then return "This map: nothing to explore" end
        local pct, n, total = ns.ExplorationProgress(id)
        if not pct then return "This map: nothing to explore" end
        local info = C_Map.GetMapInfo(id)
        return string.format("%s: %d%% explored (%d of %d areas)", info and info.name or "This map", pct, n, total)
    end)
    local b = Column(p, HALF, 0, HALF)
    b:Header("Area names")
    b:Check("Name the area under the cursor", "explore", "hoverNames")
    b:Tip("On a continent: the zone under the cursor, with its level range.")
    b:Requires("explore", "hoverNames")
    b:Choice("Where", "explore", "hoverWhere", {
        { "top", "Top of the map" },
        { "cursor", "At the cursor" },
    })
    b:Check("Keep unexplored names a secret", "explore", "hideUnexplored")
    b:Tip("Over an area you haven't explored, no name shows. Off: its name in grey.")
    b:Advanced(true)
    b:Slider("Text size", 10, 24, 1, "explore", "hoverSize", "%d")
    b:Advanced()
    b:Requires()
end }

PAGES[#PAGES + 1] = { key = "dungeon", label = "Caves & dungeons", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Caves (open world)")
    a:Check("Cave view", "cave", "enabled")
    a:Tip("Inside a cave the map shows the cave: the game's own cave map where there is one, or a minimap-style map.")
    a:Advanced(true)
    a:Check("Switch to the game's cave maps", "dungeon", "followMaps")
    a:Tip("Switches to the game's own cave or dungeon map where it has one.")
    a:Requires("cave", "enabled")
    a:Check("Blizzard's cave maps", "cave", "blizzardMaps")
    a:Tip("Where a cave has one, the game's own map of it.")
    a:Check("Minimap style in every cave", "cave", "minimapStyleEverywhere")
    a:Check("Switch button in caves", "cave", "styleButton")
    a:Tip("A button on the map to switch between the two kinds of cave map, where a cave has both.")
    a:Check("Keep the cave still", "cave", "still")
    a:Tip("The whole cave fitted to the map; only your arrow moves.")
    a:Advanced(true)
    a:Slider("Cave view zoom", 0.3, 8, 0.1, "cave", "zoom", "%.1f px per yard")
    a:Slider("Arrow size", 10, 40, 1, "cave", "arrowSize", "%d px")
    a:Advanced()
    a:Requires()
    a:Header("Dungeon entrances", ns.ToggleIcon("dungeons"))
    a:Check("On the zone map (click one: its map)", "dungeons", "shown")
    a:Tip("Right-click the dungeon's map (not on a boss or a pin) to return to the zone.")
    a:Requires("dungeons", "shown")
    a:Check("On continent maps too", "dungeons", "continent")
    a:Tip("Every dungeon entrance on the continent map, drawn smaller. On the world map too.")
    a:Advanced(true)
    a:Slider("Size", 0.4, 2, 0.05, "dungeons", "scale")
    a:Advanced()
    a:Requires()

    if ns.DungeonsOff then return end
    local b = Column(p, HALF, 0, HALF)
    b:Header("Inside dungeons")
    b:Check("Show the dungeon's map", "dungeon", "fallback")
    b:Tip("The game's own art of the dungeon, with its bosses.", "Wheel: zoom. Drag: pan. Right-click: whole map. < >: floors.")
    b:Requires("dungeon", "fallback")
    -- (the settings pass, 2026-11-15, "clean this up": it was seventeen rows in one run. Now the map itself,
    -- then its bosses and dangers, then what else is marked inside as a short checklist in two parts.)
    b:Check("Opens as you go in", "dungeon", "showInside")
    b:Choice("View", "dungeon", "view", {
        { "art", "Map (boss markers)" },
        { "minimap", "Minimap (your arrow)" },
    })
    b:Tip("Map: the dungeon's map with its bosses. Minimap: your minimap shown large inside the map window.")
    b:SubHeader("Bosses and dangers")
    b:Check("Boss markers", "dungeon", "bosses")
    b:Tip("Numbered in kill order, with a red X once killed.")
    b:Check("Boss list", "dungeon", "bossList")
    -- (with the new log the bosses stand in the dungeon panel while it is out, and down the map's left side only while
    -- it is not: the tips say what holds in both. The release review, 8 Dec)
    local one = ns.OneLog and ns.OneLog()
    if one then
        b:Tip("The bosses in kill order, marked as they die.")
    else
        b:Tip("The bosses in kill order down the map's left side, ticked as they die.", "Click a name: its floor. Click the title: fold it.")
    end
    if ns.DangersSet then
        b:CheckWith("What kills here", function() return ns.DangersOn() end, function(v) ns.DangersSet(v) end)
        if one then
            b:Tip("Marks on a dungeon's map and a list of the pulls and casts that wipe groups, with the bosses. Open it from the ! on the map.", "Off: the !, the marks and the list are all gone.")
        else
            b:Tip("Marks on a dungeon's map and a note beside it for the pulls and casts that wipe groups. Open it from the ! tab.", "Off: the tab, the marks and the note are all gone.")
        end
    end
    b:SubHeader("Also marked inside")
    b:Choice("Shown as", "dungeon", "objects", {
        { "icons", "Icons" },
        { "hidden", "Hidden (tooltip on hover)" },
        { "off", "Off" },
    })
    b:Tip("Quest spots always; the rest as ticked below. Hidden: no icons, but the tooltip still shows over the spot.", "With the quill: drag a pin to move it, right-click to put it back or hide it.")
    local function Marks() return ns.db.dungeon.fallback and ns.db.dungeon.objects ~= "off" end
    b:Requires(Marks)
    b:Grid(2)
    b:SubHeader("The way through")
    b:Check("Locked doors", "dungeon", "keyDoors")
    b:Tip("Doors that want a key, and which key.")
    b:Check("Doors a fight opens", "dungeon", "fightDoors")
    b:Tip("Doors shut until the fight near them is won.")
    b:Check("Levers", "dungeon", "switches")
    b:Tip("The levers and switches that open a way.")
    b:Check("Patrols", "dungeon", "patrols")
    b:Tip("Patrols and their paths, as dotted lines.")
    b:SubHeader("What is in there")
    b:Check("Chests", "dungeon", "chests")
    b:Tip("The chests that always spawn in the same spot.")
    b:Requires(function() return Marks() and ns.db.dungeon.chests end)
    b:Check("The random ones too", "dungeon", "allChests")
    b:Tip("Also the chests that only sometimes spawn in a spot (one of several, picked at random).")
    b:Requires(Marks)
    b:Check("Friendly NPCs", "dungeon", "npcs")
    b:Tip("Quest givers, trainers and vendors inside.")
    b:Check("Forges, mailboxes", "dungeon", "otherThings")
    b:Tip("The other things marked inside: a forge, a mailbox, a rune, a machine.")
    b:Check("Every quest spot", "dungeon", "allQuests")
    b:Tip("Also the quest things found all over a floor. Off: only the ones that stand out.")
    b:Grid()
    b:Advanced(true)
    b:Slider("Icon size", 0.5, 2, 0.05, "dungeon", "objectScale")
    b:Advanced()
    b:Requires("dungeon", "fallback")
    if ns.DungeonMobs then                                 -- (dev only: not shipped, tools\build_era_release.py)
        b:Check("Mob dots (dev)", "dungeon", "devMobs")
        b:Tip("A small dot where each mob is. Hover: its name and level.", "Hold Shift: what to watch for, and what it casts.")
    end
    if ns.DungeonWhere then                                -- (not on Forever: the names it needs are hidden there, DungeonWhere.lua)
        b:Check("Where you are (a guess)", "dungeon", "where")
        b:Tip("The game doesn't tell addons where you are in a dungeon. Waymark guesses from the mobs you've fought and lights up that part of the map.")
    end
    b:Requires()
end }

-- when each context is on (Profiles.lua's Matches)
local PROFILE_WHEN = {
    combat = "While you're in combat.",
    battleground = "Inside a battleground or an arena.",
    dungeon = "Inside a dungeon or a raid.",
    city = "In a capital, or a town while town view is on (else where you rest).",
}

-- One table: the layers down the left, a column per context (Show / Hide / -
-- each), so the contexts read side by side at the window's width
PAGES[#PAGES + 1] = { key = "profiles", label = "Context profiles", advancedOnly = true, build = function(p)
    local LAYERS = {
        { "questie", "Quest givers" }, { "turnins", "Turn-ins" }, { "spots", "Objective spots" },
        { "objectives", "Objectives (the game's)" }, { "areas", "Quest areas (the game's)" },
        { "learned", "Learned quest givers" }, { "tracker", "Quest tracker" },
        { "townsfolk", "Townsfolk" }, { "dungeons", "Dungeon entrances" }, { "party", "Player & group" },
        { "rares", "Rares & treasures" }, { "gather", "Gathering nodes" }, { "line", "Line to party member" },
        { "explore", "Unexplored land" }, { "detail", "Close-up detail" }, { "zoneName", "Header" },
        { "coords", "Coordinates" }, { "clock", "Clock" },
    }
    ns.DropNoGameLayers(LAYERS, 1)
    local order = ns.PROFILE_ORDER or {}
    local w = Column(p, 0, 0, CONTENT_W)
    w:Note("In combat, a dungeon, a battleground or a town, each layer can be shown, hidden or left alone (-). If two apply at once, the one further left wins. Your normal settings don't change.")
    w:Live(function()
        local k = ns.ActiveProfileKey and ns.ActiveProfileKey()
        return "Active now: " .. (k and ns.PROFILE_LABELS[k] or "none")
    end)
    w:Header("Contexts")

    local left = w:Left()
    local LABEL_W = 180
    local colW = math.floor((ROW_W - left - LABEL_W) / math.max(1, #order))
    local function ColX(i) return left + LABEL_W + (i - 1) * colW end
    local function Tip(owner, title, text)
        owner:HookScript("OnEnter", function()
            GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
            GameTooltip:SetText(title, 1, 0.82, 0)
            if text and text ~= "" then GameTooltip:AddLine(text, 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end

    -- the contexts' names over their columns (two lines where they need them)
    local headH = 0
    local heads = {}
    for i, key in ipairs(order) do
        local fs = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        Ink(p, fs, INK_HEAD)
        fs:SetWidth(colW - 6)
        fs:SetJustifyH("CENTER")
        -- (one long word: broken by hand, as the column is narrower than it)
        fs:SetText(key == "battleground" and "Battle-\ngrounds" or ns.PROFILE_LABELS[key])
        heads[i] = fs
        headH = math.max(headH, fs:GetStringHeight())
    end
    for i, key in ipairs(order) do
        heads[i]:SetPoint("BOTTOM", p, "TOPLEFT", ColX(i) + colW / 2, w.y - headH)
        local hover = CreateFrame("Frame", nil, p)
        hover:SetAllPoints(heads[i])
        hover:EnableMouse(true)
        Tip(hover, ns.PROFILE_LABELS[key], PROFILE_WHEN[key])
    end
    w.y = w.y - headH - 8

    local ROW = 24
    local n = 0
    -- a row: its label at the left, a faint band behind every other one
    local function Row(label, tip)
        n = n + 1
        if n % 2 == 0 then
            local band = p:CreateTexture(nil, "BACKGROUND")
            band:SetColorTexture(1, 1, 1, 0.04)
            band:SetPoint("TOPLEFT", p, "TOPLEFT", left - 4, w.y)
            band:SetSize(ROW_W - left + 4, ROW)
        end
        local fs = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        Ink(p, fs)
        fs:SetPoint("LEFT", p, "TOPLEFT", left, w.y - ROW / 2)
        fs:SetWidth(LABEL_W - 8)
        fs:SetJustifyH("LEFT")
        fs:SetWordWrap(false)
        fs:SetText(label)
        if tip then
            local hover = CreateFrame("Frame", nil, p)
            hover:SetAllPoints(fs)
            hover:EnableMouse(true)
            Tip(hover, label, tip)
        end
    end
    local function On(key) return function() return ns.db.profiles[key].enabled end end

    -- Enabled, then Hide the map: a box per context
    for _, r in ipairs({ { "enabled", "Enabled", "Use this context's column while it's on." },
                         { "hideMap", "Hide the map", "The whole map hidden while this context is on." } }) do
        Row(r[2], r[3])
        for i, key in ipairs(order) do
            local c = CreateCheck(p, "",
                function() return ns.db.profiles[key][r[1]] end,
                function(v) ns.db.profiles[key][r[1]] = v ns.OnSettingChanged("profiles", r[1]) end)
            c:SetSize(22, 22)
            c:SetPoint("CENTER", p, "TOPLEFT", ColX(i) + colW / 2, w.y - ROW / 2)
            Tip(c, ns.PROFILE_LABELS[key] .. ": " .. r[2], r[1] == "enabled" and PROFILE_WHEN[key] or r[3])
            if r[1] == "hideMap" then c.bfiDep = On(key) end
        end
        w.y = w.y - ROW
    end
    local rule = p:CreateTexture(nil, "ARTWORK")
    rule:SetColorTexture(1, 0.82, 0, 0.25)
    rule:SetPoint("TOPLEFT", p, "TOPLEFT", left, w.y - 3)
    rule:SetSize(ROW_W - left, 1)
    w.y = w.y - 8
    n = 0

    -- each layer: Show, Hide or - per context (a click goes round the three)
    local function IndexOf(v)
        for i, s in ipairs(CYCLE) do if s[1] == v then return i end end
        return 1
    end
    for _, l in ipairs(LAYERS) do
        Row(l[2])
        for i, key in ipairs(order) do
            local b = RedButton(p, colW - 14, 20)
            b:SetSize(colW - 14, 20)
            b:SetPoint("CENTER", p, "TOPLEFT", ColX(i) + colW / 2, w.y - ROW / 2)
            local function Get() return ns.db.profiles[key].layers[l[1]] end
            b.Refresh = function() b:SetText(CYCLE[IndexOf(Get())][2]) end
            b:SetScript("OnClick", function()
                ns.db.profiles[key].layers[l[1]] = CYCLE[IndexOf(Get()) % 3 + 1][1]
                ns.OnSettingChanged("profiles", "layers")
                b.Refresh()
            end)
            Tip(b, ns.PROFILE_LABELS[key] .. ": " .. l[2], "Show, Hide, or - to leave it as you set it. Click to go round them.")
            b.bfiDep = On(key)
            controls[#controls + 1] = b
            b.Refresh()
        end
        w.y = w.y - ROW
    end
end }

-- A button that replaces or removes something for good asks once: the first click turns it into "Sure?",
-- the second does it; the pointer leaving takes the question back. For Forget. (Load and Copy replace every
-- setting of the character in one click: they keep a backup first, Setups.lua, and do not ask.)
local function AskTwice(b, label, fn)
    b:SetText(label)
    local sure
    b:SetScript("OnClick", function()
        if not sure then
            sure = true
            b:SetText("Sure?")
            return
        end
        sure = nil
        b:SetText(label)
        fn()
    end)
    b:HookScript("OnLeave", function()
        sure = nil
        b:SetText(label)
    end)
end

PAGES[#PAGES + 1] = { key = "setups", label = "Your presets & sharing", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Save as a preset")
    a:Note("Your settings are saved per character. A preset of your own is a named copy of them, including positions and sizes. It also shows as a card on Start here.")
    local nameBox = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    nameBox:SetSize(170, 20)
    nameBox:SetPoint("TOPLEFT", a:Left() + 6, a.y - 4)
    nameBox:SetAutoFocus(false)
    local save = RedButton(p)
    save:SetSize(100, 22)
    save:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)
    save:SetText("Save")
    a.y = a.y - 34

    a:Header("Your presets")
    -- the list: a row per setup with Load, Export and Delete
    local ROWS = 9
    local rows = {}
    for i = 1, ROWS do
        local r = CreateFrame("Frame", nil, p)
        r:SetSize(HALF - 10, 22)
        r:SetPoint("TOPLEFT", a:Left(), a.y - (i - 1) * 24)
        r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        Ink(p, r.text)
        r.text:SetPoint("LEFT")
        r.text:SetWidth(260)
        r.text:SetJustifyH("LEFT")
        r.text:SetWordWrap(false)
        local function Btn(label, w, anchor, fn)
            local b = RedButton(r)
            b:SetSize(w, 20)
            b:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
            b:SetText(label)
            b:SetScript("OnClick", function() fn(r.name) end)
            return b
        end
        -- (no question: what you had is kept as a backup first, Setups.lua)
        r.load = Btn("Load", 50, r.text, function(n) ns.LoadSetup(n) ns.RefreshControls() end)
        r.export = Btn("Export", 56, r.load, function(n) ns.ShowExport(n) end)
        -- (two clicks, as on Start here: one click took a preset for good, the user 2026-11-16. The
        -- pointer leaving the button takes the question back.)
        r.delete = Btn("Delete", 56, r.export, function(n)
            if r.sure ~= n then
                r.sure = n
                r.delete:SetText("Sure?")
                return
            end
            r.sure = nil
            ns.DeleteSetup(n)
            if ns.lastSetup == n then ns.lastSetup = nil end
            ns.RefreshControls()
            ns.RebuildOptionsPages()
        end)
        r.delete:HookScript("OnLeave", function()
            r.sure = nil
            r.delete:SetText("Delete")
        end)
        rows[i] = r
    end
    a.y = a.y - ROWS * 24
    local empty = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    Ink(p, empty, INK_SOFT)
    empty:SetPoint("TOPLEFT", rows[1], "TOPLEFT", 0, -4)
    empty:SetText("None yet.")
    local list = CreateFrame("Frame", nil, p)
    list.Refresh = function()
        local names = ns.SetupNames()
        for i, r in ipairs(rows) do
            r.name = names[i]
            r.sure = nil
            r.delete:SetText("Delete")
            r:SetShown(names[i] ~= nil)
            -- (the one loaded last, as other addons mark the current profile)
            if names[i] then
                r.text:SetText(names[i] == ns.lastSetup and ("|cff4ddf4d" .. names[i] .. " (current)|r") or names[i])
            end
        end
        empty:SetShown(#names == 0)
    end
    controls[#controls + 1] = list
    save:SetScript("OnClick", function()
        if ns.SavePresetAs(nameBox:GetText()) then
            nameBox:SetText("")
            nameBox:ClearFocus()
            ns.RefreshControls()
            ns.RebuildOptionsPages()  -- (its card on Start here)
        end
    end)
    nameBox:SetScript("OnEnterPressed", function() save:Click() end)

    local b = Column(p, HALF, 0, HALF)
    b:Header("Your other characters")
    b:Note("Each character keeps its own settings, changes and all. Copy takes another character's settings exactly as it last logged out.")
    -- a row per character with Copy and Forget
    local CHAR_ROWS = 6
    local chars = {}
    for i = 1, CHAR_ROWS do
        local r = CreateFrame("Frame", nil, p)
        r:SetSize(HALF - 10, 22)
        r:SetPoint("TOPLEFT", b:Left(), b.y - (i - 1) * 24)
        r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        Ink(p, r.text)
        r.text:SetPoint("LEFT")
        r.text:SetWidth(170)
        r.text:SetJustifyH("LEFT")
        r.text:SetWordWrap(false)
        r.copy = RedButton(r)
        r.copy:SetSize(50, 20)
        r.copy:SetPoint("LEFT", r.text, "RIGHT", 4, 0)
        r.copy:SetText("Copy")
        r.copy:SetScript("OnClick", function() ns.CopyCharacter(r.name) ns.RefreshControls() end)
        r.forget = RedButton(r)
        r.forget:SetSize(56, 20)
        r.forget:SetPoint("LEFT", r.copy, "RIGHT", 4, 0)
        AskTwice(r.forget, "Forget", function() ns.ForgetCharacter(r.name) ns.RefreshControls() end)
        chars[i] = r
    end
    b.y = b.y - CHAR_ROWS * 24
    local noChars = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    Ink(p, noChars, INK_SOFT)
    noChars:SetPoint("TOPLEFT", chars[1], "TOPLEFT", 0, -4)
    noChars:SetText("None yet: a character shows here once it has logged out.")
    local charList = CreateFrame("Frame", nil, p)
    charList.Refresh = function()
        local names = ns.CharacterNames()
        for i, r in ipairs(chars) do
            r.name = names[i]
            r:SetShown(names[i] ~= nil)
            if names[i] then r.text:SetText(ns.CharacterLabel and ns.CharacterLabel(names[i]) or names[i]) end
        end
        noChars:SetShown(#names == 0)
    end
    controls[#controls + 1] = charList
    b:Header("Import and export")
    b:Button("Import", function() ns.ShowImport() end)
    b:Button("Export the settings in use", function() ns.ShowExport() end)
    b:Button("Share learned quests and mobs", function() if ns.ShowLearnedExport then ns.ShowLearnedExport() end end)
    b:Tip("The quest givers, quests and mob spots learned as you play, as a string. Whoever imports it (Import...) adds them to theirs.")
    b:Note("Export gives you a text string to copy and paste anywhere, like other addons' profiles. Import lets you paste one in.")
    b:Note("Your boss notes, placed boss spots and map markings stay yours: they're not part of a setup.")
end }
-- work in progress, kept apart from the finished settings
-- Waymark: Combat's page (its own addon: it fills the page in, Combat\Waymark_Combat\Menus.lua)
PAGES[#PAGES + 1] = { key = "combat", label = "Combat bars", build = function(p)
    WaymarkCombat.BuildSettings(Column(p, 0, 0, CONTENT_W))
    WaymarkCombat.RefreshSettings = ns.RefreshControls
end }

PAGES[#PAGES + 1] = { key = "dev", label = "Dev", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("AI-upscaled map art")
    a:Check("Sharp map art (upscaled)", "detail", "sharpArt")
    a:Tip("The zone maps drawn from the Waymark_MapArt folder's upscaled pictures instead of the game's own. Made from WoW Forever's maps, so on other clients they may not line up.")
    a:Live(function()
        return ns.MapArtAvailable and ns.MapArtAvailable() and "Installed: Waymark_MapArt"
            or "Not installed: the Waymark_MapArt folder"
    end)

    if ns.MapLifeSettings then ns.MapLifeSettings(a) end  -- (DevMapLife.lua: not in releases)

    -- every command (DevBar.lua's list), a section a group, in the one column: two columns' buttons
    -- landed on top of each other where the window is narrow
    for _, e in ipairs(ns.DevCommands or {}) do
        if e.group then
            a:Header(e.group)
        elseif ns.DevCommandHere(e) then
            a:Button(e[1], function() ns.RunDevCommand(e) end)
            a:Tip(ns.DevCommandText(e) .. ": " .. e[3])
        end
    end
    a:Note("Also: /waymark quest <id> and /route why <name> (their boxes are on the command bar), /waymark <number> (the map's scale, 0.3-3).")
end }

-- the Lab's pages (Lab\Lab.lua, never in a release): what's held for 1.3, in one place
-- Themes and the unfinished frames (Frames.lua builds it; a Lab page since 2026-11-15, the finished frames are
-- rows on Header & borders)
PAGES[#PAGES + 1] = { key = "labframes", label = "Themes (not done)", build = function(p)
    if ns.FramesLabPage then ns.FramesLabPage(Column(p, 0, 0, CONTENT_W)) end
end }

for _, page in ipairs({ { "lab", "What's in here" }, { "labminimap", "Minimap look" }, { "labhorizon", "The ground" } }) do
    PAGES[#PAGES + 1] = { key = page[1], label = page[2], build = function(p)
        if ns.LabPage then ns.LabPage(page[1], Column(p, 0, 0, CONTENT_W)) end   -- (Options.lua drops these pages without it)
    end }
end

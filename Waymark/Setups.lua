local addonName, ns = ...

-- Saved setups: snapshots of all your settings under a name (ns.db.setups), to
-- switch between and to share as a text string. A setup only changes when you save it.
-- Each character also keeps its own settings: saved as it logs out (ns.db.characters),
-- loaded again when it logs in, and copyable to another character.
-- The string is shaped like other addons' profile strings (WeakAuras, BetterBlizzFrames,
-- Plater): "!BFI:1!", then the settings written out as a plain table, compressed with
-- LibDeflate and made printable (letters, digits and brackets: one line, safe in chat
-- or a .txt). It's read back by our own small reader, never run as code. The old
-- "BFI1:" strings (the table as it is) are still read.

local PREFIX, OLD_PREFIX = "!BFI:1!", "BFI1:"
-- what's been learned as you play (Learn.lua): quest givers, their quests, monster spots
local LEARNED_PREFIX = "!BFIL:1!"
local LibDeflate = LibStub("LibDeflate")

-- not part of a setup: per-run and learned data, and the setups themselves
local EXCLUDE = { addonScale = true,  -- (Waymark size: follows your screen, not a setup or character)
                  welcome = true,  -- (seen once, whatever setup or character: Welcome.lua)
                  perf = true,  -- (performance mode: this PC's, whatever setup is loaded)
                  puristWas = true,  -- (the quest layers Purist switched off: SetRows)
                  setups = true, characters = true, dungeonRun = true, blockedLog = true, towns = true,
                  diag = true, lastErrors = true,  -- (/bfi check's results)
                  devArtOff = true,  -- (/bfi devart, Art.lua)
                  -- your own things on the maps, kept whatever setup is loaded
                  bossSpots = true, bossNotes = true, inkMarks = true, bossOrder = true,
                  notebook = true,  -- (the found notes: your pages, marks, the book's place)
                  objectSpots = true, objectHidden = true,  -- (dungeon pins you moved or hid)
                  -- (what you have seen as you played, not settings: a boat's sightings by realm (Boats.lua) and the
                  -- places you have stood in (Places.lua). Left out of this list, both were copied into every setup and
                  -- character's settings and written back empty when one was loaded: the user's boats, gone, 2026-11-16)
                  boatFixes = true, places = true,
                  -- (the same kind, found by the health check, 2026-11-25: the dungeon doors you have walked through
                  -- (Learn.lua) and the fishing levels you met in Forever's new zones (FishingMap.lua). Each login
                  -- put back the logging-in character's own old copy, and a setup loaded put back the setup's)
                  entrances = true, fishingLearned = true,
                  -- (records and reports, not settings, as diag and blockedLog above: the dungeon-where recording,
                  -- the author's camp and danger edits not yet baked, the block reports and the cost log)
                  whereLog = true, campEdits = true, dangerEdits = true, blockedHistory = true, costLog = true,
                  report = true, reportWhen = true, firstTouch = true, firstTouchWhen = true, firstWrite = true,
                  recordsMerged = true,  -- (MergeRecords below: done once for the account)
                  optionsWindow = true,  -- (the settings window's own state: folds, last page)
                  beforeCleared = true, questieBoth = true,
                  myPresets = true,  -- (your presets: names of setups, kept with the setups)  -- (SetupSetups: the old "Before ..." setups cleared, once)
                  doneLines = true,  -- (the lines you wrote for finished quests, the account's: DoneLine.lua, One log)
                  zoneShapes = true,  -- (dev: ZoneArt.lua's measurements)
                  cutEdits = true, cutEditsBeforeRestore = true, cutRestored = true }  -- (dev: CutEdit.lua)
-- inside a group: also yours, kept when a setup is loaded (quests you hid, folds)
local KEEP_IN = { questie = { hidden = true, source = true }, tracker = { folded = true, foldedAreas = true },
                  questlog = { zoneOpen = true },
                  -- (the world map's and its log's own place, size and fit: where you left them, whatever setup is
                  -- loaded; else the log alone went back to its first place and the map was fitted anew. The code
                  -- critic, 2026-11-22)
                  worldLog = { alonePos = true, aloneH = true, mapH = true, mapFit = true, shut = true, logAt = true,
                               stickCheck = true },
                  -- (One log's joined pair, the panel and the tracker: how they are joined and how tall, OneLog.lua.
                  -- The bench's own switch too: a loaded setup never switches it back)
                  onelog = { dock = true, dockLeft = true, show = true, on = true, leadShape = true, searchLook = true },
                  -- (the dungeon panel's own place, DungeonPanel.lua; the bench's switch too)
                  dungeonPanel = { at = true, join = true, sized = true, openMax = true, behind = true, further = true,
                                   last = true, on = true } }

local function Copy(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = Copy(x) end
    return t
end

-- What a setup and a character's settings hold: only settings, the defaults' own groups and the few below. Until
-- 2026-11-30 they held everything not in EXCLUDE, so any record a file forgot to list there was swapped for the
-- character's old copy at each login (the boats, 16 Nov; the dungeon doors, 25 Nov). A record added now is the
-- account's by itself. Settings kept outside DEFAULTS: (the objectives' look and which Questie look waited,
-- BattlefieldInfo.lua; the border and header per place, PlaceLooks.lua; the preset you are on; the map buttons you
-- moved, MapControls.lua)
-- (Not the Lab's table: its switches, the author's keep-or-scrap verdicts and its traces are the account's, as a
-- bench switch set on one character holds on the next. The code critic, 30 Nov.)
local SETTING_EXTRA = { objectiveLook = true, objectivePins = true, questieLookWas = true, placeLooks = true,
                        presetBase = true, buttonPos = true }
local function IsSetting(k)
    return not EXCLUDE[k] and (ns.DEFAULTS[k] ~= nil or SETTING_EXTRA[k] == true)
end
local ClearSizesIn   -- (below, by the shipped sizes)

local function Snapshot()
    local s = {}
    for k, v in pairs(ns.db) do
        if IsSetting(k) then s[k] = Copy(v) end
    end
    for g, keys in pairs(KEEP_IN) do
        for k in pairs(keys) do
            if type(s[g]) == "table" then s[g][k] = nil end
        end
    end
    return s
end

-- Applying -----------------------------------------------------------------

-- every part of the addon takes its settings afresh
function ns.ApplyAll()
    pcall(ns.ShareQuestLook)
    for _, ch in ipairs({
        { nil, "scale" }, { nil, "searchButton" }, { "questie", "shown" }, { "waypoints", "shown" }, { "rares", "shown" },
        { "townsfolk", "shown" }, { "mapFrame" }, { "zoom" }, { "detail" }, { "line" },
        { "gather", "shown" }, { "dungeon" }, { "zoneName" }, { "cave" }, { "profiles" },
        { "explore" }, { "border" }, { "learned", "shown" }, { "dungeons", "shown" }, { "toggles" }, { "party", "classColors" }, { "clearView" },
        -- (the rest, so a loaded setup or preset shows at once, not after a /reload)
        { "tracker" }, { "questlog", "shown" }, { "townView", "enabled" }, { "townView", "types" }, { "cityView", "types" },
        { "collapse" }, { "clickThrough" }, { "dock" }, { "browse" }, { "ink" }, { "pins" }, { "gather", "types" },
        { "relief" }, { "pencil" }, { "mapHour", "on" }, { "told" }, { "frames" }, { "clock" },
        -- (the map's night: laid again at once with the loaded switches; without this it followed by its own tick,
        -- up to a second later)
        { "night", "on" },
    }) do
        pcall(ns.OnSettingChanged, ch[1], ch[2])
    end
    for _, g in ipairs({ "questie", "turnins", "spots", "objectives", "townsfolk", "rares", "gather" }) do
        pcall(ns.ApplyScales, g)
    end
    -- (the world map and its log: L follows the loaded aloneL at once, the window its frame and column)
    if ns.WorldLog and ns.WorldLog.AloneApplyKey then pcall(ns.WorldLog.AloneApplyKey) end
    if ns.WorldPanelResized then pcall(ns.WorldPanelResized) end
    pcall(ns.RedrawAll)
end

local function Apply(s)
    -- (the world map up: closed its own way first, as a preset does (ApplyWhole); the kind may change below)
    if ns.CloseWorldMap then pcall(ns.CloseWorldMap) end
    local kindWas = ns.MapKind and ns.MapKind()
    local kept = {}
    for g, keys in pairs(KEEP_IN) do
        for k in pairs(keys) do
            if type(ns.db[g]) == "table" and ns.db[g][k] ~= nil then
                kept[g] = kept[g] or {}
                kept[g][k] = ns.db[g][k]
            end
        end
    end
    -- (settings only, both ways: a record in an old snapshot is not put back, and the account's records stay)
    for k in pairs(ns.db) do
        if IsSetting(k) then ns.db[k] = nil end
    end
    for k, v in pairs(s) do
        if IsSetting(k) then ns.db[k] = Copy(v) end
    end
    for g, t in pairs(kept) do
        ns.db[g] = ns.db[g] or {}
        for k, v in pairs(t) do ns.db[g][k] = v end
    end
    ns.ClockFirstTime(ns.db)   -- (a setup or character saved before the clock)
    -- (a setup or character saved before 1.3.2 has no world map settings: BattlefieldInfo.lua ns.WorldLogFromBefore,
    -- Purist's big map, the new log on L for who had the old one on L. Here, not only at InitDB: each character's own
    -- settings are applied over the account's at every load (SetupSetups). The code critic, 2026-11-22)
    -- (asked of what was loaded, s: the kept place and size above already made a worldLog table)
    if type(s.worldLog) ~= "table" and ns.WorldLogFromBefore then ns.WorldLogFromBefore(ns.db) end
    -- (and one saved before the quest marks left the Lab, 2026-12-07: what it showed is kept, BattlefieldInfo.lua)
    if ns.QuestMarksFromBefore then ns.QuestMarksFromBefore(ns.db) end
    ns.CopyDefaults(ns.db, ns.DEFAULTS)
    ns.keepSizeOff = true  -- (its scale and its sizes as saved: ns.SetScale)
    pcall(ns.ApplyAll)
    ns.keepSizeOff = nil
    -- (another kind than before: what follows it told, once the map is set up; at load Setup reads it fresh)
    local map = BattlefieldMapFrame
    if map and map.WaymarkDone and ns.MapKindChanged and ns.MapKind() ~= kindWas then pcall(ns.MapKindChanged) end
end

-- Named setups ------------------------------------------------------------------

function ns.SetupNames()
    local names = {}
    for name in pairs(ns.db.setups) do names[#names + 1] = name end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    return names
end

function ns.SaveSetup(name)
    name = name and strtrim(name) or ""
    if name == "" then return false end
    ns.db.setups[name] = Snapshot()
    ns.lastSetup = name  -- (what you have is that setup now: "(current)" on the Setups page)
    return true
end

-- Loading a preset of your own, or copying another character's settings, replaces every setting in one
-- click. What you had is kept first, in one slot that the next load overwrites, so it never piles up (the
-- user, 2026-11-16: "It should just save a backup of the settings youre on now"). It shows in the list on
-- Your presets like any other; loading it swaps: what you had then goes into the slot.
ns.BACKUP_NAME = "Backup (before the last load)"
local function Backup()
    ns.db.setups[ns.BACKUP_NAME] = Snapshot()
end

function ns.LoadSetup(name)
    local s = ns.db.setups[name]
    if not s then return false end
    Backup()
    Apply(s)
    ns.lastSetup = name
    ns.Log("Loaded \"" .. name .. "\". What you had is kept as \"" .. ns.BACKUP_NAME .. "\" on the Your presets page.")
    return true
end

function ns.DeleteSetup(name)
    ns.db.setups[name] = nil
end

-- the next one after the last loaded (for the key binding)
function ns.NextSetup()
    local names = ns.SetupNames()
    if #names == 0 then
        ns.Log("No saved presets yet. Save one on the Your presets page.")
        return
    end
    local i = 0
    for j, n in ipairs(names) do
        if n == ns.lastSetup then i = j end
    end
    ns.LoadSetup(names[i % #names + 1])
end

-- Presets ----------------------------------------------------------------------
-- Whole starting setups for the Start here page. Each sets every setting: the Simple is what the
-- release ships as its defaults, the others are the Simple with tools\presets.lua's changes
-- (Data\Preset*.lua); then the rows below. Where things sit stays yours (POS), and so does what the
-- addon keeps as you play (your notes, ink, folds: EXCLUDE, KEEP_IN).
ns.PRESETS = {
    { id = "simple", name = "Simple", icon = "Interface\\Icons\\INV_Misc_Book_09",
      who = "Waymark's basic default. The map and its essentials." },
    { id = "creator", name = "Creator's", icon = "Interface\\Icons\\INV_Shield_06",
      who = "My own setup. Waymark's quest tracker, quest log and clock on." },
    { id = "purist", name = "Purist", icon = "Interface\\Icons\\INV_Misc_Map_01",
      who = "Classic vanilla: the plain Battlefield Map with no quest help." },
    { id = "navigator", name = "Minimap Replacement", icon = "Interface\\Icons\\Spell_Nature_FarSight",
      who = "The whole map in your minimap's place, at the shape and size you give it." },
    { id = "minimalist", name = "Minimalist", icon = "Interface\\Icons\\Spell_Magic_LesserInvisibilty",
      who = "Clear view: just the map over the world, no frame." },
    { id = "words", name = "By the words", icon = "Interface\\Icons\\INV_Scroll_03",
      who = "As told and the lie of the land. No objective pins, no quest tracker." },
    { id = "questing", name = "Questing", icon = "Interface\\Icons\\INV_Misc_Spyglass_03",
      who = "All of it for questing: where your quest mobs are, Waymark's quest tracker and quest log." },
}

-- what a value reads as in the list of changes (booleans: on / off)
local ROLES = { window = "a window", clear = "clear view", dock = "over the minimap" }
local FOG = { fog = "fog", sepia = "sepia", ink = "dark ink", faded = "faded", full = "as explored" }
local BORDERS = { game = "the game's", dialog = "classic dialog", gold = "gold", tooltip = "tooltip", wood = "wood",
                  line = "thin line", none = "none" }
local COLOURS = { natural = "as drawn", gold = "gold", bronze = "bronze", silver = "silver", dark = "dark", class = "class colour" }
local PLATES = { plate = "classic plate", tan = "tan leather", stone = "stone", parchment = "parchment", tooltip = "dark",
                 text = "text only" }
local GROUND = { haze = "soft haze", ink = "ink", dots = "dots", pins = "objective pins" }
local GROUND_BY = { quest = "each quest its own", type = "by quest type" }
local LOG_KINDS = { new = "New", classic = "Classic" }

-- { label, setting ("group.key", or "role": the map as a window, in clear view or
-- docked), names, then the value for each preset in ns.PRESETS' order:
-- simple, creator, purist, navigator (Minimap Replacement: the id is its first name), minimalist,
-- words (By the words), questing }
-- (The Creator's column: Lunarbow Wanderer's own settings (live Forever, 2026-11-05),
-- but for arrows to lone spots, off.)
local T, F = true, false
local ROWS = {
    { "The map", "role", ROLES,                          "window", "window", "window", "dock", "clear", "window", "window" },
    { "Quest givers", "questie.shown", nil,                  T, T, F, T, T, T, T },
    { "Coloured by difficulty", "questie.color", nil,        T, T, F, T, T, T, T },
    { "Turn-ins", "turnins.shown", nil,                      T, T, F, T, T, T, T },
    { "Objective spots", "spots.shown", nil,                 F, F, F, F, F, F, F },
    { "A colour per quest", "spots.color", nil,              F, F, F, F, F, F, F },
    -- (the quest marks: on in every preset but Purist, as players set them (KEEP_QUEST); out of the Lab 2026-12-07)
    { "Quest marks", "ground.shown", nil,                    T, T, F, T, T, T, T },
    { "Drawn as", "ground.marks", { [true] = "ticks, dots and hatching", [false] = "dots only" }, T, T, T, T, T, T, T },
    { "Its look", "ground.look", GROUND,                 "dots", "dots", "dots", "dots", "dots", "dots", "dots" },
    { "Its colours", "ground.colorBy", GROUND_BY,        "quest", "quest", "quest", "quest", "quest", "quest", "quest" },
    { "Arrows to lone spots and turn-ins", "ground.arrows", nil, F, F, F, F, F, F, F },
    { "Objective markers (the game's)", "objectives.shown", nil, F, F, F, F, F, F, F },
    { "Quest areas (the game's)", "areas.shown", nil,        F, F, F, F, F, F, F },
    { "Learned quest givers", "learned.shown", nil,          T, T, F, T, T, T, T },
    -- (the tracker shown on its own, joined with the quest panel, in Simple, Creator's and Questing; Questing's As told
    -- on for it. One log leaves the Lab, the user 7 Dec: "I agree")
    { "As told", "told.on", nil,                             T, T, F, T, T, T, T },
    { "Quest tracker", "tracker.shown", nil,                 T, T, F, F, F, F, T },
    -- (its three states in words: "hidden: on to always" could not be read, the user 2026-11-15)
    { "The game's quest tracker", "tracker.hideGameTracker",
      { [true] = "hidden while Waymark's shows", [false] = "shown", always = "always hidden" }, T, T, T, T, T, "always", T },
    { "Quest log", "questlog.shown", nil,                    F, T, F, F, F, F, T },
    { "Opens with the quest log key", "questlog.keyL", nil,  F, F, F, F, F, F, F },
    -- (the world map and the new quest log: every preset but Purist, the user 2026-11-22. Purist: the big map, your
    -- map made bigger, and the classic log. Set through their own switches: Set below)
    { "Use the world map", "worldLog.on", nil,               T, T, F, T, T, T, T },
    { "Your quest log", "worldLog.logKind", LOG_KINDS,       "new", "new", "classic", "new", "new", "new", "new" },
    { "Quest givers on the continent", "browse.continentGivers", nil, T, T, F, T, T, T, T },
    { "Townsfolk", "townsfolk.shown", nil,                   F, F, F, F, F, F, F },
    { "Townsfolk in towns and cities", "townsfolkInTown", nil, T, T, F, T, T, T, T },
    { "Dungeon entrances", "dungeons.shown", nil,            T, T, F, T, T, T, T },
    { "Group dots in class colours", "party.classColors", nil, T, T, F, T, T, T, T },
    { "Group tooltips", "party.hover", nil,                  T, T, F, T, T, T, T },
    { "The lie of the land", "relief.on", nil,               T, T, F, T, T, T, T },
    { "Colours follow the time of day", "mapHour.on", nil,          T, T, F, T, T, T, T },
    { "Unexplored land", "explore.shown", nil,               F, F, F, F, F, F, F },
    { "Land you've seen, in pencil", "pencil.on", nil,         T, T, F, T, T, T, T },
    { "Their look", "explore.fogStyle", FOG,                 "full", "full", "fog", "full", "full", "full", "full" },
    { "Quest pins hidden there", "explore.hideQuests", nil,  F, F, F, F, F, F, F },
    { "Other pins hidden there", "explore.hideOthers", nil,  F, F, F, F, F, F, F },
    { "Area names under the cursor", "explore.hoverNames", nil, T, T, F, T, T, T, T },
    { "Unexplored names a secret", "explore.hideUnexplored", nil, F, F, T, F, F, F, F },
    { "Gold flash on discovery", "explore.flash", nil,       T, T, F, T, T, T, T },
    { "The zone in the header", "zoneName.showZone", nil,      T, T, F, T, T, T, T },
    { "Explored % in the header", "zoneName.progress", nil,        F, F, F, F, F, F, F },
    { "Level range in the header", "zoneName.levels", nil,         F, F, F, F, F, F, F },
    { "Close-up detail", "detail.shown", nil,                T, T, F, T, T, T, T },
    { "Coordinates", "coords.shown", nil,                    T, T, F, T, T, F, T },
    { "Clock", "clock.shown", nil,                           F, T, F, F, F, T, F },
    { "Follows you", "mapFrame.center", nil,                  T, T, F, T, T, T, T },
    { "Changes shape per zone", "mapFrame.autoWidth", nil,   T, T, F, T, T, T, T },
    { "Boats' ways on the continent", "transports.shown", nil, T, T, F, T, T, T, T },
    { "Town view", "townView.enabled", nil,                  T, T, F, T, T, T, T },
    { "Zooms in on towns", "townView.zoom", nil,             T, T, F, T, T, T, T },
    { "Whole city in capitals", "cityView.zoom", nil,        T, T, F, T, T, T, T },
    { "Border", "border.style", BORDERS,                 "dialog", "dialog", "game", "dialog", "tooltip", "dialog", "dialog" },
    { "Border colour", "border.color", COLOURS,          "bronze", "bronze", "natural", "bronze", "dark", "bronze", "bronze" },
    { "Header style", "zoneName.style", PLATES,          "parchment", "parchment", "plate", "text", "text", "parchment", "parchment" },
    { "Fade while moving", "fade.moving", nil,               F, F, F, F, F, F, F },
    { "Fade in combat", "fade.combat", nil,                  F, F, F, F, F, F, F },
    { "Map buttons fade", "toggles.fadeOut", nil,            T, T, T, T, T, T, T },
    { "Line to party member", "line.shown", nil,                   F, F, F, F, F, F, F },
}

local function PresetIndex(id)
    for i, p in ipairs(ns.PRESETS) do
        if p.id == id then return i, p end
    end
end

-- a row's value in your settings, or in a saved setup's (db)
local function Get(setting, db)
    db = db or ns.db
    local function G(g) return db[g] or ns.DEFAULTS[g] or {} end
    if setting == "role" then
        return G("dock").on and "dock" or G("clearView").on and "clear" or "window"
    end
    if setting == "townsfolkInTown" then  -- the "in town" context shows them
        local c = G("profiles").city
        return c and c.enabled and c.layers and c.layers.townsfolk == true or false
    end
    local g, k = setting:match("^(%w+)%.(%w+)$")
    local v = G(g)[k]
    -- (a frame set as the header writes its own name over the header's style, "labengraver", and keeps the
    -- style under it in frames.headerWas (Frames.lua): the style under it is the one a preset is read by.
    -- The Creator's read as altered the moment it was applied, and the row showed the inner name: the user,
    -- 2026-11-16, "What is labengraver")
    if setting == "zoneName.style" and type(v) == "string" and v:find("^lab") then
        v = G("frames").headerWas or v
    end
    if v == nil then v = ns.DEFAULTS[g] and ns.DEFAULTS[g][k] end
    return v
end

-- set a row in settings (db), noting { group, key } changed
local function Put(db, setting, v, changed)
    if setting == "role" then
        for _, gk in ipairs({ { "dock", v == "dock" }, { "clearView", v == "clear" } }) do
            db[gk[1]] = db[gk[1]] or {}
            if db[gk[1]].on ~= gk[2] then
                db[gk[1]].on = gk[2]
                changed[#changed + 1] = { gk[1], "on" }
            end
        end
        return
    end
    if setting == "townsfolkInTown" then  -- off: no override left (the context's own on/off kept)
        db.profiles = db.profiles or {}
        db.profiles.city = db.profiles.city or { enabled = false, hideMap = false, layers = {} }
        local c = db.profiles.city
        c.layers = c.layers or {}
        if v then c.enabled = true end
        c.layers.townsfolk = v or nil
        changed[#changed + 1] = { "profiles" }
        return
    end
    local g, k = setting:match("^(%w+)%.(%w+)$")
    db[g] = db[g] or {}
    db[g][k] = v
    changed[#changed + 1] = { g, k }
end

-- set it in your settings and let that part of the addon know
local function Set(setting, v, changed)
    -- (the map's kind and the quest log's: by their own switches, which put an open map or log away first and hand
    -- the keys over (MapControls.lua ns.SetMapKind, WorldAlone.lua ns.SetQuestLogKind); then written as any row)
    if setting == "worldLog.on" and ns.SetMapKind then pcall(ns.SetMapKind, v and "world" or "big") end
    if setting == "worldLog.logKind" and ns.SetQuestLogKind then
        -- (the new log is the world map's column: put back if it was off, as the Quest log page's pick does. Else
        -- Purist with the column off, then Simple, left the new log nowhere to be: the critic, 2026-11-22)
        if v == "new" and ns.db.worldLog and ns.db.worldLog.sidebar == false then
            ns.db.worldLog.sidebar = true
            if ns.WorldPanelResized then pcall(ns.WorldPanelResized) end
        end
        pcall(ns.SetQuestLogKind, v)
    end
    Put(ns.db, setting, v, changed)
    if setting == "townsfolkInTown" and ns.UpdateProfile then pcall(ns.UpdateProfile) end
end

-- Every other setting ------------------------------------------------------------

-- where things sit and how big: yours, whatever the preset (POS: these names at
-- any depth; MINE: these paths). Looks, fonts and text sizes follow the preset.
local POS = { pos = true, stockPos = true, lootPos = true, buttonPos = true, bigTR = true, bigCorner = true,
              zoneSizes = true, minimap = true, width = true, height = true, bigWidth = true, bigHeight = true,
              bigW = true, bigH = true, bigSize = true, freeHeight = true, maxHeight = true,
              -- (the world map's own place and size, and where the small map waits meanwhile: yours, 2026-11-22)
              worldPos = true, smallPos = true, worldW = true, worldH = true,
              -- (the docked square's dragged spot: the Creator's preset carried the user's own, and a load put
              -- the square in the screen's corner on most screens, 2026-11-24)
              spot = true }
local MINE = { scale = true, ["dock.size"] = true, ["questlog.scale"] = true,
               ["dock.mapOnly"] = true, ["dock.face"] = true,  -- (always the map, whatever an older preset says)
               -- (two switches no preset carries, What kills here and the glance: a preset dropped them, so
               -- either came back on, unlisted, after a player had switched it off. Second review, 2026-11-16)
               ["dungeon.dangers"] = true, ["collapse.glance"] = true }
-- Quest pins, objectives and quest ground are always yours (the user, 2026-11-06): no preset changes
-- which of them show or how they look. New players start from the shipped defaults. The one
-- exception is the Purist, whose point is no quest help: it switches them off (PURIST_OFF).
local KEEP_QUEST = { objectiveLook = true }
for _, p in ipairs({ "questie.shown", "questie.color", "questie.alpha", "questie.scale", "questie.iconSet",
                     "questie.tooltip", "turnins.shown", "turnins.alpha", "turnins.scale", "turnins.iconSet",
                     "learned.shown", "spots.shown", "spots.color", "spots.alpha", "spots.scale", "spots.spacing",
                     "spots.maxPer", "spots.questieIcons", "objectives.shown", "objectives.alpha", "objectives.scale",
                     "areas.shown", "areas.alpha", "ground.shown", "ground.alpha", "ground.look", "ground.color",
                     "ground.colorBy", "ground.all", "ground.drops", "ground.arrows", "ground.hush", "ground.quiet",
                     "ground.marks", "ground.ways" }) do
    KEEP_QUEST[p] = true
end
local PURIST_OFF = { ["questie.shown"] = true, ["turnins.shown"] = true, ["learned.shown"] = true, ["spots.shown"] = true,
                     ["ground.shown"] = true, ["objectives.shown"] = true, ["areas.shown"] = true }
-- By the words (2026-11-15) has no objectives on the map either: the giver's words are its quest help.
-- Its givers stay yours. (Questing switches objectives on, in the look you picked: SetRows.) The quest marks, As
-- told's on the map since 2026-12-07, are yours there too (ground.shown: on in every preset but Purist).
local QUEST_OFF = { purist = PURIST_OFF,
                    words = { ["spots.shown"] = true, ["objectives.shown"] = true,
                              ["areas.shown"] = true } }

local function KeptQuest(p, id) return KEEP_QUEST[p] and not (QUEST_OFF[id] and QUEST_OFF[id][p]) end
local function Yours(k, p) return POS[k] or MINE[p] or KeptQuest(p) end
-- the paths the rows set (counted as rows, not again as "every other setting")
local ROW_PATHS = { ["dock.on"] = true, ["clearView.on"] = true, ["profiles.city.enabled"] = true,
                    ["profiles.city.layers.townsfolk"] = true }
for _, row in ipairs(ROWS) do ROW_PATHS[row[2]] = true end
-- (after that, so these two still don't count as "every other setting")
for i = #ROWS, 1, -1 do
    if ns.NoGameLayer((ROWS[i][2]:match("^(%w+)%.shown$"))) then table.remove(ROWS, i) end
end

-- the preset's whole settings (nil: its rows only; the file missing)
local function Base(id)
    local all = ns.PRESET_SETTINGS
    return all and (all[id] or all.creator)
end

local function IsList(t)
    local n = #t
    if n == 0 then return false end
    for k in pairs(t) do
        if type(k) ~= "number" or k < 1 or k > n or k % 1 ~= 0 then return false end
    end
    return true
end

local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- a place the preset carries that you have none of: none, never the preset's (the Creator's carried the
-- user's own docked spot, big map's and window's, and a load put them on every screen, 2026-11-24)
local function DropPlaces(s)
    for k, v in pairs(s) do
        if POS[k] then
            s[k] = nil
        elseif type(v) == "table" then
            DropPlaces(v)
        end
    end
end

-- where things sit and how big in s: yours (db)
local function KeepMine(s, db, path)
    for k, v in pairs(db) do
        local p = path .. "." .. tostring(k)
        if Yours(k, p) then
            s[k] = v
        elseif type(v) == "table" and type(s[k]) == "table" then
            KeepMine(s[k], v, p)
        end
    end
    for k, v in pairs(s) do
        if db[k] == nil then
            if POS[k] then s[k] = nil
            elseif type(v) == "table" then DropPlaces(v) end
        end
    end
end

-- the preset's whole settings in: only what it carries is replaced (what the
-- addon keeps as you play, dev things, aren't in it and aren't touched)
local function ApplyWhole(base)
    -- (the world map up: closed its own way first, so the small map keeps its place: the switch's fix 2)
    if ns.CloseWorldMap then ns.Safe("Setup: world map", ns.CloseWorldMap) end
    local all = Copy(base)
    for k, v in pairs(all) do
        if EXCLUDE[k] then
            all[k] = nil
        elseif Yours(k, k) then
            all[k] = ns.db[k]
        elseif type(v) == "table" and type(ns.db[k]) == "table" then
            KeepMine(v, ns.db[k], k)
            for x in pairs(KEEP_IN[k] or {}) do v[x] = ns.db[k][x] end
        elseif type(v) == "table" then
            DropPlaces(v)
        end
    end
    for k, v in pairs(all) do ns.db[k] = v end
    if ns.QuestLogBorderOwn then ns.QuestLogBorderOwn(ns.db) end
    ns.CopyDefaults(ns.db, ns.DEFAULTS)
    ns.keepSizeOff = true  -- (its scale and its sizes as set: ns.SetScale)
    pcall(ns.ApplyAll)
    ns.keepSizeOff = nil
end

-- the preset's settings as they'd be, rows and defaults in (built once)
local targets = {}
local function Target(i, id)
    if not targets[id] then
        local t = Copy(Base(id))
        for k, v in pairs(ns.DEFAULTS) do  -- (settings newer than the locked file)
            if type(v) == "table" and type(t[k]) == "table" then ns.CopyDefaults(t[k], v) end
        end
        for _, row in ipairs(ROWS) do Put(t, row[2], row[3 + i], {}) end
        targets[id] = t
    end
    return targets[id]
end

-- A difference of our own making, not the player's: a header that sat "inside" is turned into "above the
-- map" with the nudge that keeps it on the same spot, the first time it is laid out (ZoneName.lua; it keeps
-- what it turned in zoneName.insideWas). The presets' files still say "inside". Restore left the Creator's
-- "(altered)" at once, by the header's nudge: the user, 2026-11-16.
local function Turned(p, want, now)
    local z = ns.db and ns.db.zoneName
    local t = z and z.insideWas
    if type(t) ~= "table" then return false end
    if p == "zoneName.mode" then return want == "inside" and now == "header" end
    if p == "zoneName.offsetY" then return want == t.was and now == t.now and z.mode == "header" end
    return false
end

-- how many settings outside the rows differ from the preset's (list: each one's
-- { path, preset's, yours } added to it)
local function Differs(t, db, path, n, list)
    for k, v in pairs(t) do
        local p = path and (path .. "." .. tostring(k)) or tostring(k)
        if not Yours(k, p) and not ROW_PATHS[p] and not (path == nil and EXCLUDE[k])
            and not (path and KEEP_IN[path] and KEEP_IN[path][k]) then
            local d
            if type(db) == "table" then d = db[k] end
            if type(v) == "table" and not IsList(v) then
                n = Differs(v, d, p, n, list)
            elseif not Same(v, d) and not Turned(p, v, d, db) then
                n = n + 1
                if list then list[#list + 1] = { p, v, d } end
            end
        end
    end
    return n
end

local function Reads(row, v)
    if row[3] and row[3][v] ~= nil then return row[3][v] end   -- (a row's own words, for true and false too)
    if type(v) == "boolean" then return v and "on" or "off" end
    return row[3] and row[3][v] or tostring(v)
end

-- The presets you make yourself: a changed preset saved under a name (a setup,
-- listed in My()[name] = the built-in preset it came from, for its icon).
-- ns.db.presetBase: the preset (or "my:<name>") last applied, nil while the
-- settings are your own; its card says "current", its name "(altered)" once a
-- row differs. Your own settings aren't saved for you: that's the Setups page.
local function My()
    ns.db.myPresets = ns.db.myPresets or {}
    return ns.db.myPresets
end

-- the setup behind one of your presets ("my:<name>"), if it's there. Every saved setup is one
local function SetupOf(id)
    local name = type(id) == "string" and id:match("^my:(.+)$")
    return name and ns.db.setups[name], name
end

-- your own presets: { { id = "my:<name>", name, base }, ... } by name
function ns.MyPresets()
    local out = {}
    for name in pairs(My()) do
        if not ns.db.setups[name] then My()[name] = nil end  -- (deleted on its page)
    end
    for name in pairs(ns.db.setups) do
        out[#out + 1] = { id = "my:" .. name, name = name, base = My()[name] }
    end
    table.sort(out, function(a, b) return a.name:lower() < b.name:lower() end)
    return out
end

-- what using the preset would change from your settings now:
-- { { label, now, then }, ... } (in words), empty when you have it already
function ns.PresetChanges(id)
    local i = PresetIndex(id)
    local s = SetupOf(id)
    local out = {}
    if not (i or s) then return out end
    for _, row in ipairs(ROWS) do
        local want, now = row[3 + (i or 0)], Get(row[2])
        if s then want = Get(row[2], s) end
        if not KeptQuest(row[2], id)
            and ((now and true or false) ~= (want and true or false) or (type(want) == "string" and now ~= want)) then
            out[#out + 1] = { row[1], Reads(row, now), Reads(row, want) }
        end
    end
    if id == "questing" and ns.ObjectivesOn and not ns.ObjectivesOn() then
        out[#out + 1] = { "Quest objectives", "off", "on" }
    end
    if i and Base(id) then
        local list = {}
        local n = Differs(Target(i, id), ns.db, nil, 0, list)
        if n > 0 then
            table.sort(list, function(a, b) return a[1] < b[1] end)
            out[#out + 1] = { "Minor setting differences", text = n .. " from " .. ns.PRESETS[i].name, list = list }
        end
    end
    return out
end

-- the preset set (a built-in one: every setting, then its rows), each part of
-- the addon told
local function SetRows(id)
    local i = PresetIndex(id)
    local s = SetupOf(id)
    local changed = {}
    -- Purist switches quest help off (By the words: the objectives); going to another built-in preset
    -- puts it back as it was
    if QUEST_OFF[id] and not ns.db.puristWas then
        local was = {}
        for p in pairs(PURIST_OFF) do
            local g = p:match("^%w+")
            was[g] = ns.db[g] and ns.db[g].shown and true or false
        end
        ns.db.puristWas = was
    end
    if i and Base(id) then
        ApplyWhole(Base(id))
    end
    for _, row in ipairs(ROWS) do
        local want = row[3 + (i or 0)]
        if s then want = Get(row[2], s) end
        if not KeptQuest(row[2], id) and Get(row[2]) ~= want then Set(row[2], want, changed) end
    end
    if i and ns.db.puristWas then
        local off = QUEST_OFF[id] or {}
        for g, on in pairs(ns.db.puristWas) do
            if on and not off[g .. ".shown"] and not ns.db[g].shown then
                ns.db[g].shown = true
                changed[#changed + 1] = { g, "shown" }
            end
        end
        if not QUEST_OFF[id] then ns.db.puristWas = nil end
    end
    -- Questing: objectives on, in the look you picked (yours otherwise: KEEP_QUEST)
    if id == "questing" and not ns.ObjectivesOn() then pcall(ns.SetObjectives, true) end
    for _, gk in ipairs(changed) do pcall(ns.OnSettingChanged, gk[1], gk[2]) end
    pcall(ns.RedrawAll)
end

local function NameOf(id)
    local _, p = PresetIndex(id)
    if p then return p.name end
    return type(id) == "string" and id:match("^my:(.+)$") or tostring(id)
end
ns.PresetName = NameOf

-- Use a preset: built in (every setting) or "my:<name>" (one of yours: the whole
-- setup, positions and sizes too). Nothing is saved first. True if applied.
function ns.ApplyPreset(id)
    local s, name = SetupOf(id)
    if not (s or PresetIndex(id)) or #ns.PresetChanges(id) == 0 then return false end
    if s then
        ns.LoadSetup(name)
        ns.db.puristWas = nil  -- (a setup brings its own)
    else
        SetRows(id)
        ns.lastSetup = nil
        -- (the header and border of the other two places the map can live in: PlaceLooks.lua)
        if ns.PlaceLooksPreset then pcall(ns.PlaceLooksPreset, id) end
    end
    ns.db.presetBase = id
    ns.Log("Applied " .. NameOf(id) .. ".")
    return true
end

-- The preset you're on, its rows put back (nothing saved, nothing else changed)
function ns.RestorePreset(id)
    if not (SetupOf(id) or PresetIndex(id)) then return false end
    SetRows(id)
    ns.db.presetBase = id
    ns.lastSetup = SetupOf(id) and id:sub(4) or nil
    ns.Log("Restored " .. NameOf(id) .. ".")
    return true
end

-- Your settings now, kept as a preset of your own under a name (a setup, and a
-- card on Start here); then the preset you were on put back (restore). Saving
-- under its own name again updates it.
function ns.SavePresetAs(name, restore)
    name = name and strtrim(name) or ""
    if name == "" then return false end
    local from = ns.db.presetBase
    local base = from and (from:match("^my:") and My()[from:sub(4)] or from) or "own"
    ns.db.presetBase = "my:" .. name
    My()[name] = base
    ns.SaveSetup(name)
    ns.Log("Saved your preset \"" .. name .. "\". It's now a card on Start here and on the Your presets page.")
    if restore and from and from ~= "my:" .. name then ns.RestorePreset(from) else ns.lastSetup = name end
    return true
end

-- Writing and reading the text -----------------------------------------------------

local function Escape(s)
    return (s:gsub("[%c\"\\]", function(c)
        if c == "\n" then return "\\n" end
        if c == "\"" or c == "\\" then return "\\" .. c end
        return string.format("\\%03d", c:byte())
    end))
end

local function Write(v, out)
    local t = type(v)
    if t == "table" then
        out[#out + 1] = "{"
        local keys = {}
        for k in pairs(v) do
            if type(k) == "string" or type(k) == "number" then keys[#keys + 1] = k end
        end
        table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
        for _, k in ipairs(keys) do
            local val = v[k]
            local tv = type(val)
            if tv == "table" or tv == "string" or tv == "number" or tv == "boolean" then
                if type(k) == "string" and k:match("^[%a_][%w_]*$") then
                    out[#out + 1] = k .. "="
                elseif type(k) == "string" then
                    out[#out + 1] = "[\"" .. Escape(k) .. "\"]="
                else
                    out[#out + 1] = "[" .. tostring(k) .. "]="
                end
                Write(val, out)
                out[#out + 1] = ","
            end
        end
        out[#out + 1] = "}"
    elseif t == "string" then
        out[#out + 1] = "\"" .. Escape(v) .. "\""
    elseif t == "number" then
        out[#out + 1] = (v == math.floor(v)) and string.format("%d", v) or string.format("%.4f", v):gsub("0+$", "")
    else
        out[#out + 1] = tostring(v)
    end
end

-- A reader for exactly what Write makes: tables, strings, numbers, true/false
local function Read(text)
    local pos, depth = 1, 0
    local function fail(msg) error({ bfi = msg .. " (at " .. pos .. ")" }) end
    local function skip() pos = text:find("[^%s]", pos) or (#text + 1) end
    local value
    local function str()
        pos = pos + 1
        local buf = {}
        while true do
            local c = text:sub(pos, pos)
            if c == "" then fail("unfinished text") end
            if c == "\"" then pos = pos + 1 break end
            if c == "\\" then
                local n = text:sub(pos + 1, pos + 1)
                if n == "n" then buf[#buf + 1] = "\n" pos = pos + 2
                elseif n == "\"" or n == "\\" then buf[#buf + 1] = n pos = pos + 2
                elseif n:match("%d") then
                    local d = text:match("^%d%d?%d?", pos + 1)
                    buf[#buf + 1] = string.char(tonumber(d) % 256)
                    pos = pos + 1 + #d
                else fail("bad escape") end
            else
                buf[#buf + 1] = c
                pos = pos + 1
            end
        end
        return table.concat(buf)
    end
    local function tbl()
        depth = depth + 1
        if depth > 20 then fail("too deep") end
        pos = pos + 1
        local t = {}
        while true do
            skip()
            local c = text:sub(pos, pos)
            if c == "}" then pos = pos + 1 break end
            local key
            if c == "[" then
                pos = pos + 1
                skip()
                key = value()
                skip()
                if text:sub(pos, pos) ~= "]" then fail("expected ]") end
                pos = pos + 1
            else
                key = text:match("^[%a_][%w_]*", pos)
                if not key then fail("expected a name") end
                pos = pos + #key
            end
            skip()
            if text:sub(pos, pos) ~= "=" then fail("expected =") end
            pos = pos + 1
            skip()
            t[key] = value()
            skip()
            if text:sub(pos, pos) == "," then pos = pos + 1 end
        end
        depth = depth - 1
        return t
    end
    value = function()
        skip()
        local c = text:sub(pos, pos)
        if c == "{" then return tbl() end
        if c == "\"" then return str() end
        if text:sub(pos, pos + 3) == "true" then pos = pos + 4 return true end
        if text:sub(pos, pos + 4) == "false" then pos = pos + 5 return false end
        local num = text:match("^%-?%d+%.?%d*", pos)
        if num then
            pos = pos + #num
            return tonumber(num)
        end
        fail("unexpected \"" .. c .. "\"")
    end
    local ok, result = pcall(value)
    if not ok then return nil, type(result) == "table" and result.bfi or tostring(result) end
    return result
end

-- what's in the string besides the settings: its name, and where it came from
local GetMeta = C_AddOns and C_AddOns.GetAddOnMetadata or GetAddOnMetadata

function ns.ExportString(name)
    local s = name and ns.db.setups[name] or Snapshot()
    local out = {}
    Write({
        name = name,
        version = GetMeta and GetMeta(addonName, "Version") or nil,
        edition = ns.EDITION,
        settings = s,
    }, out)
    local packed = LibDeflate:CompressDeflate(table.concat(out), { level = 9 })
    return PREFIX .. LibDeflate:EncodeForPrint(packed)
end

-- What's been learned as you play, as a string to share (Learn.lua's data)
function ns.LearnedExportString()
    local out = {}
    Write({ version = GetMeta and GetMeta(addonName, "Version") or nil,
            learned = ns.LearnedShareData and ns.LearnedShareData() or {} }, out)
    local packed = LibDeflate:CompressDeflate(table.concat(out), { level = 9 })
    return LEARNED_PREFIX .. LibDeflate:EncodeForPrint(packed)
end

-- The learned strings in a paste, any number of them one after another (as players
-- send them: a Discord thread copied whole): { data, ... } and what's in them, or nil
-- (no learned string at all) or nil and why (none of them could be read).
function ns.ParseLearned(text)
    text = text or ""
    if not text:find(LEARNED_PREFIX, 1, true) then return nil end
    local function Count(v)
        local n = 0
        for _ in pairs(type(v) == "table" and v or {}) do n = n + 1 end
        return n
    end
    local list, info, bad = {}, { givers = 0, quests = 0, mobs = 0, strings = 0, bad = 0 }, nil
    -- (each string is one unbroken run of letters, digits and brackets: words after it,
    -- "thanks!", aren't part of it)
    for body in text:gmatch(LEARNED_PREFIX:gsub("%p", "%%%0") .. "([%w%(%)]*)") do
        local packed = LibDeflate:DecodeForPrint(body)
        local plain = packed and LibDeflate:DecompressDeflate(packed)
        local t = plain and Read(plain)
        if type(t) == "table" and type(t.learned) == "table" then
            local d = t.learned
            list[#list + 1] = d
            info.strings = info.strings + 1
            info.givers = info.givers + Count(d.givers)
            info.quests = info.quests + Count(d.quests)
            info.mobs = info.mobs + Count(d.mobs)
        else
            info.bad = info.bad + 1
            bad = "The string is cut short or changed: copy all of it again."
        end
    end
    if #list == 0 then return nil, bad or "unreadable" end
    return list, info
end

-- other addons' strings, to say so instead of "unreadable"
local OTHERS = {
    { "!BBF", "BetterBlizzFrames" }, { "!BBP", "BetterBlizzPlates" }, { "!WA:", "WeakAuras" },
    { "!PLATER", "Plater" }, { "!E1!", "ElvUI" },
}

-- the settings in an export string and what it says about itself, or nil and why not
function ns.ParseExport(text)
    text = text and strtrim(text) or ""
    if text == "" then return nil, "" end
    local s, info
    if text:sub(1, #PREFIX) == PREFIX then
        -- (a .txt or a chat may have broken it into lines)
        local packed = LibDeflate:DecodeForPrint((text:sub(#PREFIX + 1):gsub("%s", "")))
        local plain = packed and LibDeflate:DecompressDeflate(packed)
        if not plain then return nil, "The string is cut short or changed: copy all of it again." end
        local t, err = Read(plain)
        if type(t) ~= "table" or type(t.settings) ~= "table" then return nil, err or "unreadable" end
        s = t.settings
        info = { name = type(t.name) == "string" and t.name or nil,
                 version = type(t.version) == "string" and t.version or nil,
                 edition = type(t.edition) == "string" and t.edition or nil }
    elseif text:sub(1, #OLD_PREFIX) == OLD_PREFIX then
        local err
        s, err = Read(text:sub(#OLD_PREFIX + 1))
        if type(s) ~= "table" then return nil, err or "unreadable" end
        info = {}
    else
        for _, o in ipairs(OTHERS) do
            if text:sub(1, #o[1]) == o[1] then
                return nil, "That's a " .. o[2] .. " string, not a Waymark setup."
            end
        end
        return nil, "Not a Waymark setup (those start with " .. PREFIX .. ")."
    end
    -- only the settings groups this version knows
    local groups = 0
    for k in pairs(s) do
        -- (what a setup holds, as Snapshot; not where the sharer moved their buttons, the preset they were on, or
        -- their Questie memory: those are about their own screen and addons)
        if not IsSetting(k) or k == "buttonPos" or k == "presetBase" or k == "questieLookWas" then s[k] = nil
        else groups = groups + 1 end
    end
    if groups == 0 then return nil, "There are no settings in it." end
    info.groups = groups
    return s, info
end

-- saveAs: keep it under that name (and load it if use); without: just use it
function ns.ImportString(text, saveAs, use)
    local s, err = ns.ParseExport(text)
    if not s then return false, err end
    pcall(ClearSizesIn, s)   -- (a string from 1.3.3 or before carries the shipped sizes)
    -- (where your buttons sit and your Questie memory stay yours: ParseExport left the sharer's out, so they come from
    -- you, or Apply would clear them. The docked set's buttons too. The code critic, 30 Nov)
    s.buttonPos, s.questieLookWas = Copy(ns.db.buttonPos), ns.db.questieLookWas
    if type(s.dock) == "table" then s.dock.buttonPos = type(ns.db.dock) == "table" and Copy(ns.db.dock.buttonPos) or nil end
    saveAs = saveAs and strtrim(saveAs) or ""
    if saveAs ~= "" then
        ns.db.setups[saveAs] = s
        if use then ns.LoadSetup(saveAs) end
    else
        Apply(s)
    end
    return true
end

-- Per character --------------------------------------------------------------------

-- ns.db.characters["Name - Realm"] = { settings, class, time }: written as the
-- character logs out (and on /reload), so another character can copy them exactly.
-- WaymarkCharDB.loaded: the setup this character loaded last (for "(loaded)").

-- The realm, as this character's settings and records are kept by it (Boats.lua, Lab\RoadRecord.lua ask it too).
-- Never empty: on Forever GetRealmName() has said "" since 21 Nov 2026, and each character's settings split in two,
-- the old entry never read again. In turn: the game's name; the one this character last had (WaymarkCharDB.realm, kept
-- per character, so it holds when the name goes missing again); the normalized name; the server number in the
-- player's GUID ("realm 6855"). Settled once a session, so login and logout use the same key.
local myRealm
function ns.MyRealm()
    if myRealm then return myRealm end
    local c = ns.CharSetup()
    local r = GetRealmName and GetRealmName() or ""
    if r == "" and type(c.realm) == "string" then r = c.realm end
    if r == "" and GetNormalizedRealmName then r = GetNormalizedRealmName() or "" end
    if r == "" and UnitGUID then
        local server = (UnitGUID("player") or ""):match("^Player%-(%d+)%-")
        if server then r = "realm " .. server end
    end
    if r == "" then return "?" end   -- (not kept: asked again later)
    ns.realmWas = c.realm   -- (FindMine: where this character's settings were kept until now)
    myRealm, c.realm = r, r
    return r
end

local function Me()
    return (UnitName("player") or "?") .. " - " .. ns.MyRealm()
end

function ns.CharSetup()
    WaymarkCharDB = WaymarkCharDB or {}
    return WaymarkCharDB
end

-- the other characters with settings kept, by name
function ns.CharacterNames()
    local me, names = Me(), {}
    for name in pairs(ns.db.characters) do
        if name ~= me then names[#names + 1] = name end
    end
    table.sort(names, function(a, b) return a:lower() < b:lower() end)
    return names
end

function ns.CharacterInfo(name)
    return ns.db.characters[name]
end

function ns.CopyCharacter(name)
    local ch = ns.db.characters[name]
    if not ch or type(ch.settings) ~= "table" then return false end
    Backup()
    Apply(ch.settings)
    ns.lastSetup = nil
    ns.Log("Copied the settings of " .. name .. ". What you had is kept as \"" .. ns.BACKUP_NAME .. "\" on the Your presets page.")
    return true
end

function ns.ForgetCharacter(name)
    ns.db.characters[name] = nil
end

-- Once: the records EXCLUDE took on 2026-11-25 (entrances, fishingLearned, campEdits, dangerEdits) were until then
-- swapped per character, so each character's saved settings and each named setup may hold a copy the account's
-- lacks, and a character's next logout writes its settings without them. Before that, everything any of them learned
-- comes into the account's one copy: what the account has wins, then the characters', then the setups'; a fishing
-- level is the highest seen. (The code critic, 2026-11-25)
local function MergeRecords()
    local db = ns.db
    if db.recordsMerged then return end
    local sources = {}
    for _, ch in pairs(db.characters or {}) do
        if type(ch) == "table" and type(ch.settings) == "table" then sources[#sources + 1] = ch.settings end
    end
    for _, s in pairs(db.setups or {}) do
        if type(s) == "table" then sources[#sources + 1] = s end
    end
    local function Fill(key, depth)
        for _, s in ipairs(sources) do
            local from = s[key]
            if type(from) == "table" then
                if type(db[key]) ~= "table" then db[key] = {} end
                local to = db[key]
                for k, v in pairs(from) do
                    if depth == 2 and type(v) == "table" and type(to[k]) == "table" then
                        for k2, v2 in pairs(v) do if to[k][k2] == nil then to[k][k2] = Copy(v2) end end
                    elseif to[k] == nil then
                        to[k] = Copy(v)
                    end
                end
            end
        end
    end
    Fill("entrances", 1)
    Fill("campEdits", 1)
    Fill("dangerEdits", 2)
    for _, s in ipairs(sources) do
        if type(s.fishingLearned) == "table" then
            db.fishingLearned = type(db.fishingLearned) == "table" and db.fishingLearned or {}
            for zone, skill in pairs(s.fishingLearned) do
                if type(skill) == "number" and skill > (db.fishingLearned[zone] or -1) then db.fishingLearned[zone] = skill end
            end
        end
    end
    db.recordsMerged = 1
end

-- Once, in a release: the remembered map sizes that earlier releases shipped as defaults (the author's own drags, in
-- Defaults.lua from 1.1.0 to 1.3.3). Filled in at every load, they made a map open at a size the player never chose,
-- and "back to automatic" on such a map lasted until the next reload. Taken out where they equal a shipped size
-- exactly; a size the player dragged themselves stays (so does a shipped one the interface scale has since moved).
-- Not in the dev copy: there these are the author's own drags. (tools\release_defaults.lua no longer ships any.)
local SHIPPED_SIZES = {
    -- 1.1.0
    { 947, 358.94952392578131, 246.8382873535156 }, { 1414, 176.6415710449219, 268.65725708007813 },
    { 1429, 352.64010620117188, 272.40335083007813 }, { 1430, 284.50497436523438, 336.33551025390631 },
    { 1431, 754.61260986328125, 523.27587890625 }, { 1433, 433.74075317382813, 295.4686279296875 },
    { 1436, 261.23068237304688, 361.76480102539063 }, { 1437, 471.55599975585938, 314.53463745117188 },
    { 1438, 630.5137939453125, 414.35125732421881 }, { 1439, 281.05307006835938, 398.6787109375 },
    -- 1.2.0, 1.2.1
    { 947, 448.06924438476563, 282.29629516601563 }, { 1413, 371.49468994140631, 403.89202880859381 },
    { 1414, 533.56378173828125, 238.12901306152341 }, { 1421, 360, 395.32940673828131 }, { 1424, 360, 270 },
    { 1426, 444.41500854492188, 350.45941162109381 }, { 1430, 360, 336.33551025390631 },
    { 1431, 401.54885864257813, 296.13348388671881 }, { 1436, 289.8238525390625, 379.4627685546875 },
    { 1439, 360, 398.67871093749989 }, { 1450, 360, 270 }, { 1453, 365.8594970703125, 270 },
    -- 1.2.2 to 1.3.3
    { 1414, 811.07830810546875, 598.92401123046875 }, { 1415, 828.411376953125, 615.5906982421875 },
    { 2521, 509.16049194335938, 287.31820678710938 },
    -- Era 1.0.0's own (its others are 1.1.0's)
    { 1429, 308.14364624023438, 202.09852600097659 },
}
-- (also for an imported string, ImportString: one exported from 1.3.3 carries them)
ClearSizesIn = function(s)
    if ns.LabCfg then return end
    local sizes = type(s) == "table" and type(s.mapFrame) == "table" and s.mapFrame.zoneSizes
    if type(sizes) ~= "table" then return end
    for _, z in ipairs(SHIPPED_SIZES) do
        local t = sizes[z[1]]
        -- (within a thousandth: the game writes its numbers back a digit shorter than the shipped file)
        if type(t) == "table" and type(t[1]) == "number" and type(t[2]) == "number"
            and math.abs(t[1] - z[2]) < 0.001 and math.abs(t[2] - z[3]) < 0.001 then
            sizes[z[1]] = nil
        end
    end
end
local function ClearShippedSizes()
    local db = ns.db
    if db.shippedSizesCleared or ns.LabCfg then return end
    local Clear = ClearSizesIn
    Clear(db)
    for _, ch in pairs(db.characters or {}) do
        if type(ch) == "table" then Clear(ch.settings) end
    end
    for _, s in pairs(db.setups or {}) do Clear(s) end
    db.shippedSizesCleared = 1
end

-- Once: the records in the kept characters' settings and setups (everything Snapshot took before 2026-11-30 that is
-- not a setting) taken out; Apply no longer reads them, and the account's own copy is the live one. In the dev copy
-- what is taken out is kept aside in db.snapshotLeftovers, never read, until the author says it can go.
local function TrimSnapshots()
    local db = ns.db
    if db.snapshotsTrimmed then return end
    local aside = ns.LabCfg and {}
    local function Trim(s, where)
        if type(s) ~= "table" then return end
        for k, v in pairs(s) do
            if not IsSetting(k) then
                if aside then
                    aside[where] = aside[where] or {}
                    aside[where][k] = v
                end
                s[k] = nil
            end
        end
    end
    for name, ch in pairs(db.characters or {}) do
        if type(ch) == "table" then Trim(ch.settings, "character " .. tostring(name)) end
    end
    for name, s in pairs(db.setups or {}) do Trim(s, "setup " .. tostring(name)) end
    if aside and next(aside) then db.snapshotLeftovers = aside end
    db.snapshotsTrimmed = 1
end

-- This character's settings kept under another key come to its key now: an entry saved with its GUID (since
-- 30 Nov 2026, exact); else under the realm it had before or the empty realm of 21 to 30 Nov ("Name - "); else, on a
-- realm the game gives no name and with nothing found, the newest "Name - <any realm>" of its class (an alt not
-- played since 21 Nov: its old realm's name cannot be built). Where both hold settings, the newer is used and the
-- older goes to the other key: nothing is dropped. An entry of another class, or with another GUID, is somebody
-- else's. Two characters of one name and class on two realms with no names: the first to log in takes the
-- "Name - " entry (until 30 Nov there was nothing to tell them apart; the GUID does from now on).
local function FindMine()
    local chars, me = ns.db.characters, Me()
    local name = UnitName("player") or "?"
    local class = select(2, UnitClass("player"))
    local guid = UnitGUID and UnitGUID("player")
    local function Mine(e)
        if type(e) ~= "table" or type(e.settings) ~= "table" then return false end
        if e.guid ~= nil and guid ~= nil and e.guid ~= guid then return false end
        return e.class == nil or class == nil or e.class == class
    end
    local function Take(old)
        local e, mine = chars[old], chars[me]
        if old ~= me and Mine(e) and (type(mine) ~= "table" or (tonumber(e.time) or 0) > (tonumber(mine.time) or 0)) then
            chars[me], chars[old] = e, mine
        end
    end
    local olds = {}
    if guid then
        for key, e in pairs(chars) do
            if type(e) == "table" and e.guid == guid then olds[#olds + 1] = key end
        end
    end
    olds[#olds + 1] = name .. " - "
    olds[#olds + 1] = name .. " - ?"
    if type(ns.realmWas) == "string" and ns.realmWas ~= "" then olds[#olds + 1] = name .. " - " .. ns.realmWas end
    for _, old in ipairs(olds) do Take(old) end
    -- (only with the class known, and only when exactly one entry fits: with two, two alts of one name and class
    -- would each take the other's for good, the critic's dry run of 30 Nov. Then none is taken: the character starts
    -- as new and both stay in the list to copy from)
    if chars[me] == nil and class ~= nil and (GetRealmName and GetRealmName() or "") == "" then
        local found, count = nil, 0
        local prefix = name .. " - "
        for key, e in pairs(chars) do
            if key:sub(1, #prefix) == prefix and Mine(e) and e.class == class and e.guid == nil then
                found, count = key, count + 1
            end
        end
        if count == 1 then Take(found) end
    end
end

-- the name a player reads for a kept character: the realm only where the game gave it a name, or where two kept
-- characters would read the same
local function ShortName(key)
    return key:match("^(.-) %- realm %d+$") or key:match("^(.-) %- %??$") or key
end
function ns.CharacterLabel(key)
    if type(key) ~= "string" then return "?" end
    local short, me = ShortName(key), Me()
    for other in pairs(ns.db.characters or {}) do
        if other ~= key and other ~= me and type(other) == "string" and ShortName(other) == short then return key end
    end
    return short
end

function ns.SetupSetups()
    pcall(MergeRecords)
    ns.db.beasts, ns.db.keepQuestPins = nil, nil   -- (read by nothing: the review of 30 Nov)
    local ok, err = pcall(ClearShippedSizes)
    if not ok and ns.Log then ns.Log("Setups: shipped sizes:", tostring(err)) end
    ok, err = pcall(TrimSnapshots)
    if not ok and ns.Log then ns.Log("Setups: trim:", tostring(err)) end
    -- (dev copy: what the game answered this early, read from the character's own file: whether the GUID and the class
    -- are there at load on a first login, and what the realm's names say. Not known on 30 Nov 2026)
    -- (in its own pcall: a nil answer here is the very thing it looks for, and must never stop the load. The code
    -- critic, 30 Nov: tostring() of select()'s nothing threw)
    if ns.LabCfg then
        pcall(function()
            local guid = UnitGUID and UnitGUID("player")
            ns.CharSetup().loadSeen = { realm = tostring((GetRealmName and GetRealmName())),
                norm = tostring((GetNormalizedRealmName and GetNormalizedRealmName())),
                guid = type(guid) == "string" and guid:match("^%a+%-%d+") or "none",
                class = tostring((select(2, UnitClass("player")))), when = time() }
        end)
    end
    ok, err = pcall(FindMine)
    if not ok and ns.Log then ns.Log("Setups: this character's settings:", tostring(err)) end
    -- the presets' first "Before <preset>" setups (2026-10-31) held the preset used
    -- before, not your own settings: cleared once (the user asked)
    if not ns.db.beforeCleared then
        for name in pairs(ns.db.setups) do
            if name:match("^Before The .+") then ns.db.setups[name] = nil end
        end
        ns.db.beforeCleared = true
    end
    local c = ns.CharSetup()
    local mine = ns.db.characters[Me()]
    if mine and type(mine.settings) == "table" then
        -- this character's own settings, as it left them
        Apply(mine.settings)
    elseif c.setup and ns.db.setups[c.setup] then
        -- (before characters kept their own: the setup it was linked to)
        Apply(ns.db.setups[c.setup])
    end
    -- (else, a character's first time: it starts from the settings last in use)
    -- a preset since removed (the Explorer, the Tactician, 2026-11-03): no preset applied then
    local base = ns.db.presetBase
    if type(base) == "string" and not base:match("^my:") and not PresetIndex(base) then ns.db.presetBase = nil end
    c.setup, c.autoSave = nil, nil
    ns.lastSetup = c.loaded
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGOUT")
    f:SetScript("OnEvent", function()
        c.loaded = ns.lastSetup
        ns.db.characters[Me()] = { settings = Snapshot(), class = select(2, UnitClass("player")), time = time(),
                                   guid = UnitGUID and UnitGUID("player") or nil }
    end)
end

-- Export and import windows ----------------------------------------------------------------
-- As other addons share profiles: Export shows the string selected, ready for Ctrl+C;
-- Import is an empty box to paste into, which says what it found before you import.

local function SizeText(n)
    return n < 1024 and (n .. " characters") or string.format("%.1f KB", n / 1024)
end

local function Window(name, title, height)
    local w = CreateFrame("Frame", name, UIParent, "BasicFrameTemplateWithInset")
    ns.AddonWindow(w)
    w:SetSize(480, height)
    w:SetPoint("CENTER")
    w:SetFrameStrata("FULLSCREEN_DIALOG")
    w:SetToplevel(true)
    w:SetMovable(true)
    w:SetClampedToScreen(true)
    w:EnableMouse(true)
    w:RegisterForDrag("LeftButton")
    w:SetScript("OnDragStart", w.StartMoving)
    w:SetScript("OnDragStop", w.StopMovingOrSizing)
    tinsert(UISpecialFrames, name)
    if w.TitleText then w.TitleText:SetText(title) end

    w.what = w:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    w.what:SetPoint("TOPLEFT", 16, -32)
    w.what:SetPoint("TOPRIGHT", -16, -32)
    w.what:SetJustifyH("LEFT")

    -- the text box, on a dark field like the game's own edit boxes
    local field = CreateFrame("Frame", nil, w, "BackdropTemplate")
    field:SetPoint("TOPLEFT", 12, -52)
    field:SetPoint("BOTTOMRIGHT", -12, 96)
    if field.SetBackdrop then
        field:SetBackdrop({ bgFile = "Interface\\ChatFrame\\ChatFrameBackground",
                            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
                            edgeSize = 14, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        field:SetBackdropColor(0, 0, 0, 0.6)
        field:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
    local scroll = CreateFrame("ScrollFrame", nil, field, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 8, -8)
    scroll:SetPoint("BOTTOMRIGHT", -28, 8)
    local box = CreateFrame("EditBox", nil, scroll)
    box:SetMultiLine(true)
    box:SetMaxLetters(0)
    box:SetAutoFocus(false)
    box:SetFontObject(ChatFontSmall or GameFontHighlightSmall)
    box:SetWidth(410)
    box:SetScript("OnEscapePressed", function() w:Hide() end)
    box:SetScript("OnCursorChanged", function(_, _, y, _, h)
        -- (keep the cursor in view)
        local top, view = scroll:GetVerticalScroll(), scroll:GetHeight()
        y = -y
        if y < top then scroll:SetVerticalScroll(y)
        elseif y + h > top + view then scroll:SetVerticalScroll(y + h - view) end
    end)
    scroll:SetScrollChild(box)
    -- a click anywhere in the field goes to the text
    field:EnableMouse(true)
    field:SetScript("OnMouseDown", function() box:SetFocus() end)
    w.box = box

    w.status = w:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    w.status:SetPoint("TOPLEFT", field, "BOTTOMLEFT", 4, -6)
    w.status:SetPoint("TOPRIGHT", field, "BOTTOMRIGHT", -4, -6)
    w.status:SetJustifyH("LEFT")
    w.status:SetJustifyV("TOP")
    w.status:SetHeight(28)

    local close = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
    close:SetSize(90, 22)
    close:SetPoint("BOTTOMRIGHT", -14, 14)
    close:SetText(CLOSE or "Close")
    close:SetScript("OnClick", function() w:Hide() end)
    w:Hide()
    return w
end

local exportWin, importWin

local function BuildExport()
    local w = Window("WaymarkExport", "Export setup", 320)
    -- read only: whatever is typed, the string comes back (and stays selected)
    w.box:SetScript("OnTextChanged", function(self, user)
        if user and w.text then
            self:SetText(w.text)
            self:HighlightText()
        end
    end)
    w.box:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
    w.box:SetScript("OnMouseUp", function(self) self:HighlightText() end)
    local all = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
    all:SetSize(110, 22)
    all:SetPoint("BOTTOMLEFT", 14, 14)
    all:SetText("Select all")
    all:SetScript("OnClick", function() w.box:SetFocus() w.box:HighlightText() end)
    local hint = w:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("BOTTOMLEFT", 16, 46)
    hint:SetPoint("BOTTOMRIGHT", -16, 46)
    hint:SetJustifyH("LEFT")
    hint:SetText("Paste it anywhere. Discord sends a long one as a .txt file, and that imports the same way.")
    exportWin = w
end

local function BuildImport()
    local w = Window("WaymarkImport", "Import setup", 340)
    w.what:SetText("Paste a setup string, or learned quests and mobs, below (Ctrl+V)")

    local label = w:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("BOTTOMLEFT", 18, 54)
    label:SetText("Save as")
    local name = CreateFrame("EditBox", nil, w, "InputBoxTemplate")
    name:SetSize(170, 20)
    name:SetPoint("LEFT", label, "RIGHT", 10, 0)
    name:SetAutoFocus(false)
    name:SetMaxLetters(40)
    w.name = name
    local use = CreateFrame("CheckButton", nil, w, "UICheckButtonTemplate")
    use:SetSize(24, 24)
    use:SetPoint("LEFT", name, "RIGHT", 10, 0)
    use:SetChecked(true)
    local useText = use:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    useText:SetPoint("LEFT", use, "RIGHT", 2, 1)
    useText:SetText("Use it now")

    local import = CreateFrame("Button", nil, w, "UIPanelButtonTemplate")
    import:SetSize(110, 22)
    import:SetPoint("BOTTOMLEFT", 14, 14)
    import:SetText("Import")
    w.import = import

    -- what the pasted text is, as soon as it's there
    local function Check()
        local learned, linfo = ns.ParseLearned(w.box:GetText())
        w.learned = learned
        if learned or linfo then
            import:SetEnabled(learned ~= nil)
            local from = learned and (linfo.strings > 1 and (linfo.strings .. " learned strings") or "Learned quests and mobs")
            w.status:SetText(learned and ("|cff33ff33" .. from .. "|r: " .. linfo.givers .. " quest givers, "
                .. linfo.quests .. " quests, " .. linfo.mobs .. " mobs. Importing adds them to yours."
                .. (linfo.bad > 0 and ("\n|cffffd200" .. linfo.bad .. " more couldn't be read (cut short?).|r") or ""))
                or ("|cffff5555" .. linfo .. "|r"))
            return
        end
        local s, info = ns.ParseExport(w.box:GetText())
        import:SetEnabled(s ~= nil)
        if not s then
            w.status:SetText(info ~= "" and ("|cffff5555" .. info .. "|r")
                or "A .txt from Discord: open it, select all, copy, and paste here.")
            return
        end
        local from = info.version and ("Waymark " .. info.version) or "Waymark"
        if info.edition and info.edition ~= "?" then from = from .. " (" .. info.edition .. ")" end
        if info.name and not w.named then name:SetText(info.name) end
        local line = "|cff33ff33" .. (info.name and ("\"" .. info.name .. "\"") or "A setup")
                     .. "|r from " .. from .. ", " .. info.groups .. " groups of settings."
        local n = strtrim(name:GetText() or "")
        if n ~= "" and ns.db.setups[n] then
            line = line .. "\n|cffffd200Importing replaces your setup \"" .. n .. "\".|r"
        end
        w.status:SetText(line)
    end
    w.box:SetScript("OnTextChanged", function(_, user) if user then Check() end end)
    name:SetScript("OnTextChanged", function(_, user)
        if user then
            w.named = true
            Check()
        end
    end)
    name:SetScript("OnEnterPressed", function() import:Click() end)
    name:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)

    import:SetScript("OnClick", function()
        if w.learned then
            local g, q, m = 0, 0, 0
            for _, d in ipairs(w.learned) do
                if ns.MergeLearned then
                    local a, b, c = ns.MergeLearned(d)
                    g, q, m = g + a, q + b, m + c
                end
            end
            ns.Log("Imported " .. g .. " new quest givers, " .. q .. " quests, " .. m .. " mobs.")
            pcall(ns.RefreshControls)
            w:Hide()
            return
        end
        local n = strtrim(name:GetText() or "")
        if n == "" then
            w.status:SetText("|cffff5555Type a name for it first.|r")
            name:SetFocus()
            return
        end
        local ok, err = ns.ImportString(w.box:GetText(), n, use:GetChecked())
        if not ok then
            w.status:SetText("|cffff5555" .. err .. "|r")
            return
        end
        ns.Log("Imported setup \"" .. n .. "\"" .. (use:GetChecked() and ", now in use." or "."))
        pcall(ns.RefreshControls)
        w:Hide()
    end)
    w.Check = Check
    importWin = w
end

-- name: export that saved setup (nil: what's in use now)
function ns.ShowExport(name)
    if not exportWin then BuildExport() end
    if importWin then importWin:Hide() end
    local w = exportWin
    w.text = ns.ExportString(name)
    w.what:SetText(name and ("Setup \"" .. name .. "\"") or "Your settings as they are now")
    w.box:SetText(w.text)
    w.status:SetText("Press |cffffffffCtrl+C|r to copy it (" .. SizeText(#w.text) .. ").")
    w:Show()
    w.box:SetFocus()
    w.box:HighlightText()
end

-- what's been learned as you play, to share (the Setups page's button)
function ns.ShowLearnedExport()
    if not exportWin then BuildExport() end
    if importWin then importWin:Hide() end
    local w = exportWin
    w.text = ns.LearnedExportString()
    w.what:SetText("Learned quests and mobs (quest givers, their quests, mob spots)")
    w.box:SetText(w.text)
    w.status:SetText("Press |cffffffffCtrl+C|r to copy it (" .. SizeText(#w.text) .. "). Whoever imports it adds it to theirs.")
    w:Show()
    w.box:SetFocus()
    w.box:HighlightText()
end

function ns.ShowImport()
    if not importWin then BuildImport() end
    if exportWin then exportWin:Hide() end
    local w = importWin
    w.box:SetText("")
    w.name:SetText("")
    w.named = nil
    w.import:SetEnabled(false)
    w.Check()
    w:Show()
    w.box:SetFocus()
end

local addonName, ns = ...

-- One settings group per map element; each has its own toggle and opacity
local DEFAULTS = {
    scale = 1,
    -- all of Waymark at once, the game's own UI left as it is (ns.AddonScale). Forever's
    -- automatic UI scale is 0.64 at 1440p; Waymark was drawn at 0.8, so 1.25 there
    addonScale = ns.FOREVER and 1.25 or 1,
    quickButton = true,
    searchButton = true,  -- the magnifier on the map (Search.lua): the closest trainer, service or vendor for an item
    townButton = true,    -- town view on/off, beside the quick-options gear (Options.lua)
    cityButton = true,    -- city view's zoom on/off, beside the town view button
    dockButton = true,    -- minimap replacement on/off, beside the city view button
    quickToggles = true,  -- the small feature toggle buttons on the map
    mapButtons = true,    -- all of the map's buttons at once (toggles, gear, town view, dock)
    minimap    = { hide = false, angle = 225 },
    -- the font of Waymark's right-click menus and its ask box (Notebook.lua, Ask.lua); Friz
    -- Quadrata, the game's own, reads best; Felipa was the first look (the user, 2026-11-10)
    menus      = { font = "friz" },
    -- quest givers, turn-ins and objective spots come from QuestieDB (QuestData.lua)
    -- iconSet: "questie" (Questie's icons, where Questie is installed) or
    -- "modern" (the map atlases)
    -- trivial: grey quest givers too (nil: Questie's own setting, the first time);
    -- hidden[questID]: quests hidden with Shift-click
    -- source: where quests come from, "own" (our data, WorldQuests.lua), "both" (ours, filled from
    -- QuestieDB where it's installed: Forever's default) or "questiedb" (a /reload follows)
    -- tooltip: Questie's tooltips on our quest pins, where Questie is loaded (Pin.lua, the
    -- Quests page). Off: ours
    -- unitTips: a quest's objective count on monster, item and object tooltips (QuestData.lua)
    questie    = { shown = true, alpha = 1, scale = 1, color = false, iconSet = "questie", hidden = {}, source = ns.FOREVER and "both" or "own", tooltip = false, unitTips = true },
    -- new quest layers start hidden so existing setups look unchanged
    turnins    = { shown = false, alpha = 1, scale = 1, iconSet = "questie" },
    -- color: each quest's spots in a colour of its own
    -- spacing: no two spots of one objective closer than this, yards (0 = off);
    -- maxPer: at most this many per objective on a map (0 = no limit)
    -- questieIcons: Questie's icons on them, where it's loaded
    spots      = { shown = false, alpha = 0.9, scale = 0.8, color = false, spacing = 40, maxPer = 12, questieIcons = false },
    objectives = { shown = true, alpha = 1, scale = 1 },
    areas      = { shown = true, alpha = 1 },
    -- quest ground (QuestGround.lua): where your quests' monsters and things are,
    -- drawn on the map; all: also quests you could take here; look "haze" / "ink" /
    -- "dots"; color: a colour per quest; drops: the tooltip names the dropped item.
    -- The quest marks (QuestMarks.lua, 2026-12-07; Settings > Quests > Quest marks): shown is their eye; marks: drawn
    -- as ticks, dots and hatching (false: dots only, the objective dots as before); ways: the directions on land you
    -- have not seen. A save from before: ns.QuestMarksFromBefore
    ground     = { shown = true, alpha = 0.7, all = false, look = "dots", color = true, colorBy = "quest", drops = true, hush = true, arrows = true, quiet = true,
                   marks = true, ways = true },
    -- rares and treasure chests from our own data (Wilds.lua): rares, elites (rare
    -- elites), treasure (chest spots); paths: a rare's patrol path while hovered;
    -- size in px; bossLoot: "what they carry" in boss menus (BossLoot.lua; lootWear, lootPos)
    -- (look: a rare's mark, "coin" or "dragon"; unset: the coin on Forever, the dragons on Era: Wilds.lua)
    wilds      = { shown = true, rares = true, elites = true, treasure = false, paths = true, size = 14, bossLoot = true },
    -- classColors: group dots in class colour; hover: name, health, distance tooltip
    party      = { shown = true, alpha = 1, classColors = false, hover = false },
    -- the whole map fades while you move / in combat, to these opacities (%);
    -- hover: full again under the mouse
    fade       = { moving = false, movingAlpha = 40, combat = false, combatAlpha = 40, hover = true },
    -- the map folded up to its header in combat, or while a window you opened
    -- lies on it (Collapse.lua; also a key)
    -- ribbon: folded leaves a band of the ground round you, ribbonHeight of the
    -- map's height, drawn ribbonZoom times closer than the zone fully out
    -- (windows: off since 2026-11-14 at the user's word, "some cases we havent considered yet")
    collapse   = { combat = false, windows = false, ribbon = false, ribbonHeight = 0.25, ribbonZoom = 2.5 },
    -- just the map over the world (ClearView.lua; also a key): noFrame hides the
    -- border; header / buttons "shown", "hover" (header also "hidden"); opacity:
    -- the map picture's, in place of mapFrame.opacity; zoneOnly: the neighbours cut away
    -- the map docked over the minimap, which turns square and north up
    -- (Dock.lua): size its side in UI units; wheel: the wheel zooms the
    -- minimap and goes between the two, friction: extra clicks past the end;
    -- face: "minimap" or "map", the one showing; corner: pushed into the
    -- screen's top-right corner; big / bigSize: the map face grown (UI units)
    -- splitQuests: objective spots on the minimap face, quest ground on the map's (ns.SplitHides)
    dock       = { on = false, size = 160, wheel = true, friction = 2, face = "map", ourGround = true, splitQuests = false,
                   corner = true, big = false, bigSize = 360, mapOnly = true, hideSun = false, hideTitle = true,
                   shape = "square" },  -- (shape: "square", "54", "43", "1610": Dock.lua SHAPES)
    -- the map lets clicks through unless this modifier (ALT, CTRL, SHIFT) is held (ClickThrough.lua)
    clickThrough = { on = false, modifier = "ALT", combat = false },
    clearView  = { on = false, noFrame = true, header = "hover", buttons = "hover", opacity = 0.7, zoneOnly = true,
                   cities = true, dungeons = true, bigUncut = false },
    -- the settings window's text (Options.lua): font sizes of the section
    -- headings and of everything else (an earlier version kept small offsets)
    optionsText = { heading = 15, text = 12 },
    -- the settings window's own state: advanced = show the fine-tuning
    -- settings; page = the page last open; collapsed[group] = its pages folded
    -- away in the list; folded["page/heading"] = a section folded away on its page
    optionsWindow = { advanced = false, page = nil, collapsed = { Development = true, Extras = true, ["The window"] = true, ["Getting around"] = true, ["What's shown"] = true, ["Your setup"] = true }, folded = {} },
    -- clock (Clock.lua) and soft edges (SoftEdges.lua): their files say what each setting does
    clock      = { shown = false, look = "plain", where = "BOTTOMRIGHT", source = "realm", h24 = true, show = "always",
                   size = 100, alpha = 100, hideGame = false,
                   font = "morpheus", tint = "parchment", backing = 50, frame = "none", frameColor = "natural", frameSize = 0.75, frameGap = 0, plate = true,
                   hideDigits = false, digitsX = 0, digitsY = 0,
                   digitSize = 100, digitBack = 0, digitBold = false },
    softEdges  = { on = false, shape = "square", reach = 2, pins = true },
    mapHour    = { on = true },   -- (MapHour.lua; on for a new player since 2026-11-24, the user: "the hour should be on by default")
    -- The map's night (Night.lua, NightLamp.lua; out of the Lab 2026-12-07, Forever): after dusk the world's own lights
    -- on the zone map, and your lamp. Draws nothing without the hour. Players set on, lamp, seen and strength (The
    -- map's look); the rest are its own (the test bench). points: "none", "road", "fires", "group" (one a group), "every"
    night      = { on = true, points = "group", strength = 100, size = 100, lava = true, glows = true, city = true,
                   windows = true, onebyone = true, sky = false, lamp = true, death = true, ground = true, houses = true,
                   painted = true, sense = 100, gather = 45, seen = true, seenDim = 40 },
    -- coordinates (Coords.lua): size = font size; where = a spot on the map's top
    -- or bottom edge (TOPLEFT, TOP, TOPRIGHT, BOTTOMLEFT, BOTTOM, BOTTOMRIGHT);
    -- side: inside / outside the map; backing: the dark box behind, opacity %;
    -- shadow: the text's drop shadow; outline: a dark outline round the letters;
    -- offsetX / offsetY: a nudge right / up from that spot, in map pixels;
    -- color: the text's { r, g, b }
    -- (offsetX / offsetY: the player's; the cursor's own: cursorWhere ("beside": next to the
    -- player's, else a spot as where), cursorSide ("same": as the player's), cursorX / cursorY)
    coords     = { shown = false, size = 10, where = "BOTTOMLEFT", side = "inside", backing = 50,
                   shadow = true, outline = false, offsetX = 0, offsetY = 0,
                   cursorWhere = "beside", cursorSide = "same", cursorX = 0, cursorY = 0,
                   color = { 1, 1, 1 } },
    waypoints  = { shown = false, alpha = 1, scale = 1, clickToAdd = true },  -- TomTom
    transports = { shown = true, alpha = 1, scale = 1, boats = true, zeppelins = true, trams = true, continent = true, routes = true, marks = false,
                   live = true, wake = true, shipScale = 1 },  -- shipScale: the moving ships' size (Boats.lua), scale: the pier and tram marks'. Transports.lua (ink on the map, not pins); live, wake: Boats.lua (a ship where its boat is, once ridden; its dotted wake)
    rares      = { shown = false, alpha = 1, scale = 1, rsIcons = false },  -- RareScanner
    fishing    = { shown = false, alpha = 0.55 },  -- Fisherman's mode (FishingMap.lua)
    -- quest givers learned as you play (Learn.lua): mode "gaps" = only quests
    -- QuestieDB doesn't know (all of them without QuestieDB), "all" = every one;
    -- record = keep learning; turnins = "?" where a finished quest is handed in
    learned    = { shown = true, alpha = 1, scale = 0.8, mode = "gaps", record = true, turnins = true,
                   trivial = false, repeatable = true },
    -- the quest tracker (Tracker.lua): this zone's quests, nearest first;
    -- attach: below / above / left / right of the map; detached: on its own (pos)
    -- (onlyTracked: the quests you track; folded[questID]: its objectives hidden;
    -- groupByArea: under sub-zone headings; maxHeight: taller than this scrolls)
    -- hideGameTracker: the game's own quest tracker hidden while ours shows
    -- (true) or "always" (even with the map closed);
    -- autoTrack: quests you accept are tracked at once
    -- (showUntracked: the "Not tracked" quests unfolded at the list's end)
    tracker    = { shown = true, finishedLast = true, itemButtons = true, textShade = 0, hideGameTracker = false, autoTrack = true, showUntracked = false, attach = "below", detached = false, width = 220, pos = nil, sort = "distance",
                   finished = "show", hideGrey = false, hideElite = false, hideDungeon = false,
                   hideGroup = false, onlyTracked = true, objectives = true, hideDoneObjectives = false,
                   collapsed = false, hideEmpty = false, folded = {}, groupByArea = true, maxHeight = 260,
                   -- look: as the game's own tracker by default (no background, no border)
                   -- textAsLog: its text as the quest log's text parts; else its own:
                   -- sizes headerSize the zone name, fontSize quest names, objSize
                   -- objectives. Sub-zone headings: textSubFont / Size / Outline.
                   textAsLog = true, textSubFont = "morpheus", textSubSize = 11, textSubOutline = false,
                   titleFont = "morpheus", textFont = "morpheus", headerSize = 13,
                   fontSize = 12, objSize = 11, outline = "none",
                   shadow = true, icons = true, headerArt = true, levelColors = true,
                   lineGap = 1, questGap = 6, bgAlpha = 0, fadeOut = false, fadeAlpha = 30,
                   -- otherZones: tracked quests from other zones too, "always" /
                   -- "continent" (while the map shows a continent) / "off".
                   -- turninName (turninStyle "place" / "prefix" / "where": the place alone), countColumn
                   -- (doneCount "count" / "tick"), levelColumn (goldTitles),
                   -- quietHeadings, flashProgress
                   otherZones = "always", turninName = true, turninStyle = "place",
                   countColumn = true, doneCount = "count", levelColumn = true, goldTitles = false,
                   quietHeadings = true, flashProgress = true,
                   -- borderStyle "map": the map border's own settings, lined up with it;
                   -- joinBorders: attached, no border on the side facing the map
                   -- freeHeight: on its own, the height from its corner grip
                   borderStyle = "map", borderSize = 1, borderGap = 0, borderColor = "natural",
                   joinBorders = true, freeHeight = 260 },
    -- the quest log window (Tracker.lua): a quest's page beside the map.
    -- Opening: right-click in the tracker; fromPins also a quest's objective
    -- spot or turn-in; keyL the quest log key while the map shows; escape
    -- closes it. list: the whole log at the top of the window (listShare of
    -- it), the selected quest's page below; listHereFirst your zone first,
    -- listFoldOthers the others folded until opened (zoneOpen[zone] = true /
    -- false once clicked), listLevelColors, logStyle (its look: "parchment" /
    -- "classic" / "leather"), listGoldTitles (parchment on the dark page:
    -- gold titles). chain: the quest's chain on the page (QuestieDB).
    -- Text parts (Quest log text): text<Part>Font (Fonts.lua key), Size,
    -- Outline for Head, Zone, Quest (names in the log), Title, Sect (section
    -- headings), Detail, Small (small print), Chain. (The list parts' outline
    -- never on plain parchment with the parchment page.)
    -- Attached: side "auto" / "right" / "left", matchHeight (the map's, and
    -- pastTracker the tracker's below it; else height), seam, gap. detached:
    -- pos (top-left, UIParent units), height; onlyWithMap, locked. scale both.
    -- Page: objectives, description, rewards, levelTag, people (giver and
    -- turn-in, QuestieDB), questID; buttons abandon / share / track / focus;
    -- glow (its spots and areas lit while open). Look: paper "parchment" /
    -- "dark", alpha, fadeOut to fadeAlpha %. Frame: borderStyle "own" (its own
    -- art) / "map" (the map border's) / a map border style, with borderSize,
    -- borderGap, borderColor.
    -- replaceGame: the quest log key opens it map or not, the game's closes as it opens
    questlog   = { shown = true, fromPins = false, keyL = false, replaceGame = false, withBig = false,
                   chainWords = true,  -- (QuestWords.lua: a chain step you do not hold shows the giver's words)
                   listHereFirst = true, listFoldOthers = true, listLevelColors = true, listShare = 0.27, logStyle = "leather",
                   listGoldTitles = false,
                   textHeadFont = "morpheus", textHeadSize = 14, textHeadOutline = true,
                   textZoneFont = "morpheus", textZoneSize = 12, textZoneOutline = true,
                   textQuestFont = "friz", textQuestSize = 11, textQuestOutline = true,
                   textTitleFont = "morpheus", textTitleSize = 18, textTitleOutline = false,
                   textSectFont = "morpheus", textSectSize = 18, textSectOutline = false,
                   textDetailFont = "friz", textDetailSize = 13, textDetailOutline = false,
                   textSmallFont = "friz", textSmallSize = 11, textSmallOutline = false,
                   textChainFont = "friz", textChainSize = 12, textChainOutline = false,
                   chain = true,
                   zoneOpen = {},
                   detached = false, side = "auto", matchHeight = true, pastTracker = true, seam = true, gap = 0,
                   height = 570, pos = nil, onlyWithMap = true, locked = false, scale = 1,
                   objectives = true, description = true, rewards = true, levelTag = true, people = true,
                   questID = false, abandon = true, share = true, track = true, focus = true, glow = true,
                   paper = "parchment", alpha = 1,
                   fadeOut = false, fadeAlpha = 30,
                   borderStyle = "own", borderSize = 1, borderGap = 0, borderColor = "natural" },
    -- types[key] = true per townsfolk/vendor key (Townsfolk.lua), plus "professions"
    -- mergeYards: same-type townsfolk this close share one pin (0 = off);
    -- mergeKinds: different types too
    -- record: learn townsfolk as you play (Townsfolk.lua); useLearned: show
    -- them too, alongside QuestieDB's (off until the database has grown)
    townsfolk  = { shown = false, alpha = 1, scale = 1, graveMark = "stone", myProfessionsOnly = true, types = {},
                   mergeYards = 40, mergeKinds = true, record = true, useLearned = false },
    -- size 0 = leave the game's (or another addon's) size alone
    -- hideTab: hide Blizzard's "Zone Map" tab (it blocks the top of the screen);
    -- opacity: the map's own opacity (normally set from that tab's menu)
    -- (opacity isn't defaulted: it starts from Blizzard's own value, MapControls)
    -- frameAlpha: the border, header and buttons (ns.FrameAlpha)
    mapFrame   = { unlocked = false, locked = false, center = false, arrowSize = 0, groupSize = 0, pos = nil,
                   hideTab = false, frameAlpha = 1, gripCorner = "BR", gripAlpha = 1,
                   -- width/height: your size from the corner grip (nil = the game's);
                   -- autoWidth: auto shape, part of the zone's shape at about your
                   -- size (shapeFollow 0..1 of the way; shapeGrow: up to that much
                   -- more area for a very different shape); zoneSizes[mapID] =
                   -- { w, h } dragged on that map (MapControls' Shape)
                   autoWidth = false, width = nil, height = nil,
                   -- rememberShapes: use (and keep) zoneSizes; off leaves them stored
                   shapeFollow = 0.8, shapeGrow = 0.15, zoneSizes = {}, rememberShapes = true,
                   -- big: the big map key's mode; bigWidth/bigHeight its size (nil =
                   -- 1.8x yours); bigCorner { right, bottom }: the edges kept still
                   big = false },
    -- Zoom is measured as the map art's size on screen, screen pixels per art
    -- pixel (MapControls' ArtX: "2x"), the same at any map size or scale.
    -- closestX: the closest zoom; smoothness: each 1.5x step split into this
    -- many. (autoZoom, nearSpots, nearNodes, clusterX: auto-zoom near objectives, gone since
    -- 2026-11-06, no longer read; kept so older presets still match.)
    -- townX: town view's zoom (0 = fully out); animTime: seconds an auto-zoom
    -- in/out takes; fitZone: fully zoomed out shows the zone itself, not the
    -- whole map art
    zoom       = { closestX = 8, smoothness = 2, fitZone = true, autoZoom = false, inTowns = true, nearSpots = true,
                   nearNodes = true, townX = 2.5, clusterX = 2, animTime = 1.2 },
    -- the game's minimap tiles over the map when zoomed in (from OpenMap's data)
    -- strength: opacity at full detail; fromX / fullX: it fades in from that
    -- art size on screen to full at this one (MapControls' ns.DetailFade);
    -- blend: tint toward the parchment
    -- always: at full strength at every zoom, not only up close
    -- sharpArt: the sharp (2x upscaled) map art, where the Waymark_MapArt addon is installed
    -- fromZoom / fullZoom: times closer than fully zoomed out (fromX / fullX:
    -- an earlier version's, art on screen, no longer read)
    detail     = { shown = false, strength = 1, fromZoom = 3.5, fullZoom = 5.5, blend = false, always = false, sharpArt = true, bigMap = true },
    -- Performance mode (ns.Perf), for handhelds and older PCs: on, and items[k] false for the
    -- things the player wants kept as they are. Not part of a setup or preset (Setups.lua EXCLUDE)
    perf       = { on = false, items = {} },
    -- The lie of the land (Relief.lua): the map shaded from the game's real heights. Players set on, hour, cast
    -- and shadeAlpha (The map's look); the rest are its own switches (/relief, the test bench)
    relief     = { on = true, shade = true, shadeAlpha = 100, hour = true, cast = true, continent = true, rim = false, rimAlpha = 100,
                   ink = false, inkAlpha = 85, edition = 5,
                   -- (WorldRelief.lua: the same depth on the game's own world map, and the unexplored land there)
                   world = false, worldUnseen = true },
    -- Our own world map with its quest log (WorldLog.lua, WorldPanel.lua, WorldAlone.lua: out of the Lab for 1.3.2).
    -- Players set on ("Use the world map"), logKind ("new" or "classic"), sidebar (the log beside it), aloneL (L opens
    -- the log alone), aimsOpen, loose; the rest are its own (the window, the page it shows). before: Lab/BeforeYouGo.lua's
    -- switch, back in the Lab since 2026-12-07 with no settings row (the test bench's); kept here, as that file reads it
    worldLog   = { on = true, logKind = "new", sidebar = true, aloneL = false, aloneLMap = false, aimsOpen = false, loose = true, before = true,
                   frame = "engraver", top = "glass", title = "morpheus", mode = "held", fold = false, width = 300, scale = 100,
                   sort = "ground", list = "places", zones = "painted", chainNames = false },
    -- One log (OneLog.lua, out of the Lab 2026-12-07; Forever only): the tracker, the As told panel and the quest log as
    -- one. numbers: counts as a number, no strokes. Its own, kept as you play (Setups.lua KEEP_IN): dock, dockLeft,
    -- show (the joined pair's place and height). on: the bench's switch alone, never set here.
    -- remarks: the finished quest's line and your own remarks (DoneLine.lua, Remarks.lua; false: silent). dock nil:
    -- joined as it comes (OneLog.lua). leadShape, searchLook: the bench's alone, never set here (nil: the star; One
    -- log's search look)
    onelog     = { numbers = false, remarks = true },
    -- The dungeon panel (DungeonPanel.lua, out of the Lab 2026-12-07; Forever only): on wherever One log is. Its own,
    -- kept as you play (Setups.lua KEEP_IN): at, join, sized, openMax, behind, further, last (where it stands alone,
    -- joined to the tracker or not, its size picked by hand, the open road's most, the quiet lines opened, the dungeon
    -- last shown). on: the bench's switch alone, never set here
    dungeonPanel = {},
    -- Waymark's painted continents on the game's own world map (WorldArt.lua; The map's look, off as it comes).
    -- night: the hour's colours there too, where the map follows the hour (/worldart night, the test bench)
    worldArt   = { on = false, night = true },
    -- Frames and themes (Frames.lua, FrameSets.lua): a look for the map's border and header, the tracker, tooltips,
    -- the quest log and the settings window. "keep" leaves a part as Waymark has it: nothing changes until chosen
    frames     = { theme = "none", border = "keep", fold = false, header = "keep", tracker = "keep", tip = "keep", log = "keep",
                   panel = "keep", watch = false },
    -- As told (AsTold.lua, AsToldPanel.lua): the giver's words in a small panel, their places pencilled on the map.
    -- Players set on, panel and map (Quests); the rest are its own (/told, the panel's menu)
    told       = { on = true, map = true, alpha = 90, size = 12, panel = true, backdrop = true, scale = 100 },
    -- The pencilled map (Pencil.lua): players set on; the rest is the form the user cleared for 1.3
    pencil     = { on = true, whole = false, walk = true, outline = true, sight = true },
    -- line from you to: a pin you Alt-click, your target if in your group, or the
    -- nearest objective spot
    line       = { shown = false, alpha = 0.9, thickness = 3, groupTarget = true, nearestSpot = false },
    -- gathering nodes (Gather.lua): types[type] = true; off[node name] = true: that one hidden
    gather     = { shown = false, alpha = 1, scale = 1, source = "gathermate", follow = true, look = "ink", canGather = true, tint = false, ringYards = 125,
                   fadeUnseen = true, minimap = true, off = {},
                   types = { ["Herb Gathering"] = true, ["Mining"] = true, ["Fishing"] = true,
                             ["Treasure"] = true } },
    -- caves and dungeons: follow you onto cave/dungeon maps; fallback = draw the
    -- dungeon's map ourselves when the game has none to switch to
    -- (fallback on by default: inside instances this client gives addons no map,
    -- position or facing, so our drawn dungeon map is all there is)
    -- view: "art" (the dungeon's map, boss markers) or "minimap" (the borrowed
    -- minimap: the game's own arrow and detail); bosses: boss markers;
    -- bossList: the list of its bosses on it, ticked as they die (folded: just its title)
    dungeon    = { followMaps = false, fallback = true, showInside = true, view = "art", bosses = true,
                   bossList = true, bossListFolded = false, objects = "icons", objectScale = 1,
                   allChests = false, allQuests = false, switches = false, fightDoors = false, patrols = true, devMobs = false, where = true },
    -- this dungeon run's boss kills (Dungeon.lua): id = instance, leftAt = time you left
    dungeonRun = { id = nil, kills = {}, leftAt = 0 },
    -- the found notes (Notebook.lua): the spread the ribbon marks, where the book was dragged
    notebook   = { spread = 0, kind = "story" },
    -- boss spots you placed on Blizzard's dungeon maps (/bfi bosses place):
    -- [instance] = { [boss] = { floor, x, y } }; tools/boss_spots.lua bakes them into Data\DungeonBosses.lua
    bossSpots  = {},
    objectSpots = {},  -- dungeon pins you moved (DungeonObjects.lua): ["inst:floor"]["name@x,y"] = { x, y }
    objectHidden = {}, -- dungeon pins you hid: ["inst:floor"]["name@x,y"] = true
    -- your own notes on the bosses (shift-click one, Dungeon.lua): [instance] = { [boss] = text }
    bossNotes  = {},
    -- map ink (Ink.lua): your markings, their opacity, the hand for new notes
    -- (a key of ns.INK_HANDS) and the notes' size; inkMarks[map key] = { mark, ... }
    ink        = { shown = true, dungeons = false, alpha = 1, hand = "morpheus", textSize = 1 },
    inkMarks   = {},
    -- dungeon and raid entrances on zone maps (click one: its map)
    dungeons   = { shown = true, continent = false, alpha = 1, scale = 1 },
    -- open-world caves (Cave.lua): blizzardMaps = use Blizzard's cave map where
    -- there is one; zoom = pixels per yard in the view; still = whole cave fitted,
    -- only the arrow moves; arrowSize = pixels; minimapStyleEverywhere = in caves
    -- with a Blizzard map too, the cave's minimap pictures (Data\CaveMinimapExtra.lua)
    -- styleButton: in a cave with both kinds of art, a button on the map to switch
    -- classicArrow: the classic world map's player arrow, in caves and on the zone map (MapControls)
    cave       = { enabled = true, blizzardMaps = true, zoom = 3, still = false, arrowSize = 18, minimapStyleEverywhere = true,
                   styleButton = true, classicArrow = false },
    -- the header, where you are by name (ZoneName.lua): mode "header" (above the
    -- map), "inside" or "below"; style: plate, stone, parchment, tooltip, text
    zoneName   = { shown = true, mode = "header", style = "plate", font = "morpheus", fontSize = 13,
                   align = "CENTER", fullWidth = false, showZone = false, levels = false,
                   progress = false, pvpColors = false, offsetX = 0, offsetY = 0,
                   -- its edge: "auto" (the style's own) or one of the map border's
                   -- styles, with that one's thickness, distance and colour
                   border = "auto", borderSize = 1, borderGap = 0, borderColor = "natural" },
    -- browsing other maps (Browse.lua): right-click goes a map up, left-click a
    -- zone on a continent opens it. wheel: the mouse wheel climbs too, after
    -- friction notches out past fully zoomed out; idle: back to your map after
    -- the mouse is off the map this many seconds (0 = never); onReopen: back
    -- when the map closes; onZone: back when you walk into another zone; taxi: the map
    -- stays put on a flight path, your zone on landing;
    -- silver: the header in silver on a map you're not in; continentGivers: on a continent,
    -- every zone's quest givers; zoneArt: on a continent, each zone's own map
    -- over it as you zoom in (ZoneArt.lua): fading in from where the zones are
    -- drawn fadeFrom of their own fully-out size to fadeFull; their area pieces
    -- then fill in from nothing, full by detailFull; zoneWash: each zone's
    -- colour flat under its map, in place of the continent's blocky art
    -- (artFrom / artFull, haze / hazeClear, detailStart: earlier versions', no longer read)
    -- overviewNames: zone names under the cursor on a continent or the world
    browse     = { enabled = true, wheel = true, friction = 3, idle = 10, onReopen = true, onZone = false, taxi = true,
                   overviewNames = true,
                   silver = true, continentGivers = true,
                   zoneArt = true, fadeFrom = 0.05, fadeFull = 0.1, detailFull = 0.15, zoneWash = true },
    -- exploration (Explore.lua): shown = draw the areas you haven't found, in
    -- fogStyle (faded, fog, sepia, ink, full) at fogAlpha; flash = a gold flash
    -- where you discover one; hoverNames: the area under the cursor, at the map's
    -- "top" or at the "cursor"; hideUnexplored: no name at all for those
    -- hideQuests / hideOthers: no quest pins / no other pins (townsfolk, rares,
    -- nodes, dungeon entrances) in areas you haven't explored
    explore    = { shown = false, fogStyle = "fog", fogAlpha = 0.7, flash = false,
                   hideQuests = false, hideOthers = false,
                   hoverNames = false, hoverWhere = "top", hoverSize = 15, hideUnexplored = true },
    -- hideQuests: no quest pins (ours or the game's) in the neighbouring
    -- zones the zone map's art shows round its edges
    -- trackedOnly: objective pins (Questie's spots, the game's markers) of the
    -- quests you track only
    outside    = { hideQuests = false, trackedOnly = false },
    -- every pin: on a map scaled down below minMapScale they keep the size they'd
    -- have at that scale (0 = off; ns.PinSize); alpha: every pin's opacity, on
    -- top of its layer's own (ns.PinAlpha); tipScale: tooltips of anything
    -- on the map, this much of their size (Pin.lua)
    pins       = { minMapScale = 1.1, alpha = 1, tipScale = 0.85 },
    -- town view (Town.lua, MapControls): in a town the map zooms in (zoom, how
    -- close: zoom.townX); each pin layer has its town size, sizes[group],
    -- or its own times pinScale where unset (ns.PinScale); ownTypes: townsfolk
    -- from types / myProfessionsOnly here instead of the map's (a copy of the
    -- map's at first: typesCopied). (zoom was auto-zoom's "in towns" before:
    -- migrated is set once it's taken over.)
    -- enabled: town view at all (its zoom, pin sizes, townsfolk list, and the
    -- Towns & cities profile in towns): one switch, also on the map's toggles
    townView   = { enabled = true, zoom = false, pinScale = 1.3, sizes = {}, ownTypes = false, types = {},
                   myProfessionsOnly = false },
    -- city view (Town.lua's capitals): town view's settings for capital cities;
    -- zoomX here is its own how close (art on screen; 0: fully out, the whole city)
    cityView   = { zoom = true, zoomX = 0, pinScale = 1, sizes = {}, ownTypes = false, types = {},
                   myProfessionsOnly = false },
    -- the map's border (Style.lua): style "game" (the game's own), dialog, gold,
    -- tooltip, wood, line, none; size: thickness; gap: pixels further out (or, below
    -- 0, in); shown: off is no border at all, the style kept (ns.MapBorderStyle)
    border     = { shown = true, style = "game", size = 1, gap = 0, color = "natural" },
    -- the toggle buttons on the map (Options.lua): list[id] = shown; style
    -- square/plain; edge: top, bottom (a row), left, right (a column);
    -- from: "start" (left / top end) or "last"; side: inside, outside the map.
    -- (edge and from have no default: until set, the older `where` (topright,
    -- topleft, bottomleft, bottomright, left, right) decides; Options.lua)
    -- fadeOut: fade to fadeAlpha (%) while the mouse isn't on the map
    -- order: the buttons' ids from the starting end (empty: as TOGGLES has them)
    toggles    = { style = "square", size = 18, where = "topright", side = "inside", fadeOut = false, fadeAlpha = 0,
                   fadeClose = false, hideRed = false, redScale = 1, saveToProfile = true, order = {},
                   list = { questie = true, townsfolk = true, rares = true, gather = true,
                            zoom = true, detail = true, tracker = true, ink = true, quill = true, book = true } },
    -- saved setups by name (Setups.lua)
    setups     = {},
    -- each character's own settings as it logged out, to copy to another (Setups.lua):
    -- ["Name - Realm"] = { settings = {...}, class = "MAGE", time = seconds }
    characters = {},
    -- town detection (Town.lua): marked[subzone] = true/false set by you,
    -- learned[subzone] = true from resting or a flight point there
    towns      = { marked = {}, learned = {} },
    -- context profiles: layers[group] = true/false overrides that layer's Show
    -- while the context is on (nil = leave as is); hideMap hides the whole map
    profiles   = {
        combat       = { enabled = false, hideMap = false, layers = {} },
        battleground = { enabled = false, hideMap = false, layers = {} },
        dungeon      = { enabled = false, hideMap = false, layers = {} },
        city         = { enabled = false, hideMap = false, layers = {} },
    },
}

-- Settings groups drawn by our quest provider (data: QuestData.lua)
local QUESTIE_GROUPS = { questie = true, turnins = true, spots = true }
ns.MIN_MAP_SCALE, ns.MAX_MAP_SCALE = 0.3, 3

BFI_DEBUG_SQUARES = false  -- true = solid yellow squares instead of icons

local function Log(...) print("|cff33ff99Waymark:|r", ...) end
ns.Log = Log
-- (the parts in MapPins.lua, MapSize.lua, QuestieOnMap.lua and Commands.lua share their helpers here)
local B = { Log = Log }
ns.CoreParts = B

-- our own frames by name, for /bfi check (each module adds its own)
ns.debugFrames = {}

-- The clock's first time: on with the Creator's preset, off with the others (the shipped defaults: Simple).
-- Settings from before the clock that chose another preset start with it off, and the game's
-- clock kept (the user, 2026-11-04). Call before the defaults go in.
-- The map's hour, for settings from before it: on with the Creator's or none chosen, else off.
-- A new player has no settings yet (no pins): the defaults decide.
function ns.ClockFirstTime(db)
    if db.mapHour == nil and db.pins then db.mapHour = { on = not db.presetBase or db.presetBase == "creator" } end
    if db.clock == nil and db.presetBase and db.presetBase ~= "creator" then
        db.clock = { shown = false, hideGame = false }
    elseif db.clock == nil and db.pins then
        -- (settings from before the clock: an update never takes the game's own clock away)
        db.clock = { hideGame = false }
    end
    ns.NoWood(db)
    ns.QuestLogBorderOwn(db)
    -- (docked, our map under the minimap's dots: its settings row is gone, so a tick left off has no way
    -- back on. On for everyone, but for a player who typed /waymark blips to switch it off. The user was
    -- left at off themself, 2026-11-16.)
    if type(db.dock) == "table" and db.dock.ourGround == false and not db.dock.blipsOff then db.dock.ourGround = true end
end

-- The Wood border is gone (the user, 2026-11-15: "its not working right and its ugly"): settings, setups and
-- characters that had it on the map, the header, the tracker, the quest log or the clock get Classic dialog.
-- Called with ClockFirstTime, so wherever saved settings come in.
function ns.NoWood(db)
    for _, gk in ipairs({ { "border", "style" }, { "zoneName", "border" }, { "tracker", "borderStyle" },
                          { "questlog", "borderStyle" }, { "clock", "frame" } }) do
        local g = db[gk[1]]
        if type(g) == "table" and g[gk[2]] == "wood" then g[gk[2]] = "dialog" end
    end
end

-- The quest log's border no longer has "Same as the map's" (the user, 2026-11-16: "Not all of them
-- translate": the map's frame sets and the game's own border have no like on the quest log). A saved one
-- becomes what it showed: the map border's style, thickness, distance and colour where the style is one the
-- quest log has, else the quest log's own frame. The presets and the defaults carry "map" in their files:
-- they are settled the same way, once, each by its own map border, so a preset still reads as unaltered.
local LOG_STYLES = { dialog = true, tooltip = true, line = true, gold = true }
local function LogBorderOwn(db)
    local q = type(db) == "table" and db.questlog
    if type(q) ~= "table" or q.borderStyle ~= "map" then return end
    local b = db.border
    if type(b) == "table" and b.shown ~= false and LOG_STYLES[b.style] then
        q.borderStyle, q.borderSize, q.borderGap, q.borderColor = b.style, b.size or q.borderSize, b.gap or q.borderGap, b.color or q.borderColor
    else
        q.borderStyle = "own"
    end
end
local presetsSettled
function ns.QuestLogBorderOwn(db)
    if not presetsSettled then
        presetsSettled = true
        for _, t in pairs(ns.PRESET_SETTINGS or {}) do LogBorderOwn(t) end
        LogBorderOwn(ns.DEFAULTS)
    end
    LogBorderOwn(db)
end

local function CopyDefaults(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            CopyDefaults(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- The rename to Waymark (2026-11; mockups\waymark-rename-audit.md). 1.x kept its data in
-- BattlefieldInfoDB / QuestDB / CharDB, saved in BattlefieldInfo.lua (the file is named after
-- the folder). The release ships a BattlefieldInfo\ helper folder that only declares those
-- (X-Waymark-Stub) and loads before us, so its tables are there now: copy each one into
-- ours once, if ours is still empty. The old table only gets a movedToWaymark stamp, so
-- it's never copied twice and never lost. The character pair runs per character (its
-- own file), on that character's first login.
local OLD_SV = {
    { "WaymarkDB", "BattlefieldInfoDB" }, { "WaymarkQuestDB", "BattlefieldInfoQuestDB" },
    { "WaymarkCharDB", "BattlefieldInfoCharDB" },
}
local function DeepCopy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = type(v) == "table" and DeepCopy(v) or v end
    return c
end
local function Migrate()
    -- the dev copy still in the old folder (until the switch): its TOC declares the old
    -- names, so ours are the same tables, put back at logout (a reset may replace ours)
    if addonName == "BattlefieldInfo" then
        for _, p in ipairs(OLD_SV) do
            _G[p[2]] = _G[p[2]] or {}
            _G[p[1]] = _G[p[2]]
        end
        local back = CreateFrame("Frame")
        back:RegisterEvent("PLAYER_LOGOUT")
        back:SetScript("OnEvent", function()
            for _, p in ipairs(OLD_SV) do _G[p[2]] = _G[p[1]] end
        end)
        return
    end
    local moved
    for _, p in ipairs(OLD_SV) do
        local new, old = _G[p[1]], _G[p[2]]
        if type(old) == "table" and next(old) ~= nil and not old.movedToWaymark
            and (new == nil or (type(new) == "table" and next(new) == nil)) then
            _G[p[1]] = DeepCopy(old)
            old.movedToWaymark = time()
            moved = true
        end
    end
    if moved then
        C_Timer.After(4, function()
            print("|cff33ff99Waymark:|r your Battlefield Info settings, ink and notes came along. "
                .. "The BattlefieldInfo helper folder can go once each of your characters has logged in.")
        end)
    end
end

-- A full 1.x BattlefieldInfo running too (an old copy kept beside Waymark, not the helper
-- folder): both on one Battlefield Map won't do. Its data still comes over (Migrate);
-- then we stay out of the map this session, turn it off for this character (per
-- character: an alt's own data comes over on its first login) and ask for a /reload.
local function OldCopyRunning()
    if addonName == "BattlefieldInfo" then return false end
    local A = C_AddOns or {}
    local IsLoaded = A.IsAddOnLoaded or IsAddOnLoaded
    local GetMeta = A.GetAddOnMetadata or GetAddOnMetadata
    return IsLoaded and IsLoaded("BattlefieldInfo") and GetMeta
        and GetMeta("BattlefieldInfo", "X-Waymark-Stub") == nil or false
end
local function StandBy()
    ns.standBy = true
    local A = C_AddOns or {}
    local Disable = A.DisableAddOn or DisableAddOn
    if Disable then pcall(Disable, "BattlefieldInfo", UnitName("player")) end
    local msg = "|cff33ff99Waymark:|r the old Battlefield Info is installed too. It's been turned off "
        .. "for this character: type /reload to use Waymark. (Or delete Interface\\AddOns\\BattlefieldInfo "
        .. "and use the BattlefieldInfo helper folder from Waymark's download.)"
    ns.standByMsg = msg
    C_Timer.After(4, function() print(msg) end)
end

-- Saved variables only exist once our own ADDON_LOADED fires
-- A save from before 1.3.2, with no world map settings yet (InitDB, and Setups.lua Apply for a character's or a
-- setup's own settings, which are applied over the account's at every load). Purist keeps the big map and the classic
-- log, as Purist sets them. A player whose L opened Waymark's classic quest window ("Open it with the quest log key"
-- or "Replace the game's quest log") gets the new log on L, and a note the first time it shows (WorldPanel.lua
-- W.NewLogNote, with the way back). The user, 2026-11-22: "New log if they had the old. Are we able to make a note
-- appear on the first open, if they were using the old one?" Anyone else: the defaults (the new log, L untouched).
function ns.WorldLogFromBefore(db)
    local w = db.worldLog or {}
    local q = db.questlog
    if db.presetBase == "purist" then
        w.on, w.logKind = false, "classic"
    elseif type(q) == "table" and q.shown and (q.keyL or q.replaceGame) then
        w.logKind, w.aloneL, w.newNote = "new", true, true
    end
    if next(w) ~= nil then db.worldLog = w end
end

-- The quest marks out of the Lab (2026-12-07): As told's map marks and the objective dots became one block, "Quest
-- marks" (Settings > Quests): ground.shown its eye, ground.marks "Drawn as" (ticks, dots and hatching; false: dots
-- only), ground.ways the directions on land not seen. A save from before has no ground.marks: what it showed is kept,
--   As told's marks on the map (told.on and told.map)   the marks on, ticks, dots and hatching
--   only the objective dots (ground.shown)               the marks on, dots only
--   neither                                              the marks off
-- Once: ground.marks set ends it. Here at InitDB, and in Setups.lua for a character's or a setup's own settings, applied
-- over the account's at every load (as ns.WorldLogFromBefore). The dev copy's Lab switch (lab.toldmap.on: the marks
-- were the Lab's) counts as As told's marks, once (lab.toldmap.moved). The old told.map stays saved, unread.
-- A player who picked another's objectives (the quick panel's Objectives: Questie's icons, or the game's own objectives
-- and areas) with the dots off keeps that pick: shown stays off, and "Waymark's" gives them the marks when they pick it
-- (the coordinator's ruling, 7 Dec; read from the saved layers as MapPins.lua's ns.ObjectiveLook reads them).
-- Forever only: Era is frozen and has no quest marks (the code critic, 7 Dec).
function ns.QuestMarksFromBefore(db)
    if not ns.FOREVER then return end
    local g = db.ground
    if type(g) ~= "table" or g.marks ~= nil then return end
    local function Shown(k)
        local t = db[k]
        local v = type(t) == "table" and t.shown
        if v == nil then
            local d = ns.DEFAULTS and ns.DEFAULTS[k]
            v = type(d) == "table" and d.shown
        end
        return v and true or false
    end
    local spotsQuestie = Shown("spots") and type(db.spots) == "table" and db.spots.questieIcons and true or false
    local anothers = spotsQuestie or Shown("objectives") or Shown("areas")
    local told = type(db.told) == "table" and db.told or {}
    local toldMarks = told.on ~= false and told.map ~= false
    local lab = type(db.lab) == "table" and type(db.lab.toldmap) == "table" and db.lab.toldmap or nil
    if lab and not lab.moved then
        if lab.on then toldMarks = true end
        lab.moved = true
    end
    if g.shown == false and anothers then
        g.marks = true
    elseif toldMarks then
        g.shown, g.marks = true, true
    elseif g.shown ~= false then
        g.shown, g.marks = true, false
    else
        g.shown, g.marks = false, true
    end
end

local function InitDB()
    Migrate()
    WaymarkDB = WaymarkDB or {}
    local db = WaymarkDB
    -- the welcome (Welcome.lua): for new players only, so settings from before it count as seen
    if db.zoom then db.zoom.autoZoom = false end  -- (gone: DEFAULTS' zoom)
    if db.dock then db.dock.mapOnly, db.dock.face = true, "map" end  -- (docked is the map: Dock.lua)
    if db.welcome == nil then db.welcome = { noted = db.pins ~= nil, done = db.pins ~= nil } end
    -- (spots took Questie's icons before they had a say: settings from then keep them)
    if db.pins and db.spots and db.spots.questieIcons == nil then db.spots.questieIcons = true end
    -- (the docked split of pins and dots is gone, the user, 2026-11-07)
    if db.dock and db.dock.splitQuests then db.dock.splitQuests, db.dock.splitGround = false, nil end
    -- (Waymark's dots and pins became one look, 2026-11-07: which of the two you had is kept)
    if db.objectivePins == nil and db.objectiveLook then
        db.objectivePins = db.objectiveLook == "waymark"
        if db.objectiveLook == "dots" then db.objectiveLook = "waymark" end
    end
    -- (quest ground's Pins look is gone: it was objective spots by another name)
    if db.ground and db.ground.look == "pins" then
        db.ground.look = "dots"
        if db.ground.shown and db.spots then db.spots.shown, db.ground.shown = true, false end
    end
    -- carry over settings from the earlier flat layout
    if db.questieAlpha ~= nil or db.objectivesAlpha ~= nil then
        db.questie = db.questie or {}
        db.questie.alpha = db.questieAlpha
        db.questie.scale = db.iconScale
        db.questie.plain = db.plainIcons
        db.objectives = db.objectives or {}
        db.objectives.alpha = db.objectivesAlpha
        db.questieAlpha, db.iconScale, db.plainIcons, db.objectivesAlpha = nil, nil, nil, nil
    end
    -- the parchment mat behind the map is gone
    if db.border then db.border.mat, db.border.matPad = nil, nil end
    -- (the settings window in the game's Options look: headings a size above
    -- the labels, 15, where the old default 12 was kept; once)
    if db.optionsText and not db.optionsText.look then
        if db.optionsText.heading == 12 then db.optionsText.heading = 15 end
        db.optionsText.look = "forever"
    end
    -- the detail layer's first default (0.6) was too faint: move it to the new one
    if db.detail and db.detail.strength == 0.6 and db.detail.blend == nil then db.detail.strength = 1 end
    -- "plain icons" became the classic icon set; the header's "off" its own switch
    if db.questie and db.questie.plain ~= nil then
        if db.questie.plain then db.questie.iconSet = "classic" end
        db.questie.plain = nil
    end
    if db.townsfolk then db.townsfolk.framed = nil end  -- (round frames: removed, looked bad)
    -- the toggle buttons' "Classic round" look: removed
    if db.toggles and db.toggles.style == "framed" then db.toggles.style = "square" end
    db.daynight = nil  -- (the day & night tint: removed)
    if db.detail then  -- (smoothing removed; sharp art: on or off, 2x only)
        if db.detail.hdArt ~= nil then db.detail.sharpArt = db.detail.hdArt ~= "off" end
        db.detail.hdArt, db.detail.smooth = nil, nil
    end
    if db.toggles and db.toggles.list then db.toggles.list.daynight = nil end
    -- (Forever's default became ours filled from QuestieDB: once, then it's the player's choice)
    if ns.FOREVER and not db.questieBoth then
        if db.questie and db.questie.source == "own" then db.questie.source = "both" end
        db.questieBoth = true
    end
    -- (the classic "!" "?" icon set: removed, back to Questie's)
    for _, g in ipairs({ "questie", "turnins" }) do
        if db[g] and db[g].iconSet == "classic" then db[g].iconSet = "questie" end
    end
    for _, p in pairs(db.profiles or {}) do
        if type(p) == "table" and p.layers then p.layers.daynight = nil end
    end
    -- (town view's switch moved from the toggle strip to its own button)
    if db.toggles and db.toggles.list then db.toggles.list.townView = nil end
    -- (vendor types: drink folded into food, bags into general goods, pet food
    -- gone; in the map's list and town / city view's own)
    for _, g in ipairs({ "townsfolk", "townView", "cityView" }) do
        local t = db[g] and db[g].types
        if t then
            if t.Drink then t.Food = true end
            if t.Bags then t.General = true end
            t.Drink, t.Bags, t["Pet Food"] = nil, nil, nil
        end
    end
    -- (the toggle strip trimmed: two pairs became one button each, and the
    -- set-once layers lost theirs; a pair's button shows if either half did. The
    -- unexplored areas' pins have none now: a setting on the Exploration page)
    if db.toggles and db.toggles.list then
        local l = db.toggles.list
        if l.objectives or l.areas then l.questMarkers = true end
        for _, id in ipairs({ "fogQuests", "fogOthers", "fogPins", "objectives", "areas", "learned", "party",
                              "explore", "zoneName", "coords" }) do
            l[id] = nil
        end
    end
    if db.tracker then
        local t = db.tracker
        t.showDistance = nil  -- (how far: in the tooltip only now)
        -- the tracker shows only tracked quests (no "*" marking them), scrolls
        -- instead of "+ N more", and is in Morpheus: once, over what was saved
        if (t.version or 1) < 2 then
            t.onlyTracked, t.titleFont, t.textFont = true, "morpheus", "morpheus"
            t.markTracked, t.maxQuests = nil, nil
            t.version = 2
        end
        -- its border became "same as the map's" (lined up with it): once
        if t.version < 3 then
            t.borderStyle = "map"
            t.version = 3
        end
        -- the zone name and sub-zone headings got their own sizes: as they
        -- were (a step either side of the quest names), once
        if t.version < 4 then
            local s = t.fontSize or 12
            t.headerSize, t.areaSize = t.headerSize or s + 1, t.areaSize or s - 1
            t.version = 4
        end
    end
    if db.zoneName and db.zoneName.mode == "off" then
        db.zoneName.shown, db.zoneName.mode = false, "header"
    end
    -- zoom counted in the game's steps became art size on screen (MapControls'
    -- ArtX): the old step counts mean nothing now, the new ones start at defaults
    if db.zoom then db.zoom.extraZoom, db.zoom.zoomLevel, db.zoom.clusterLevel = nil, nil, nil end
    if db.detail then db.detail.fullAt, db.detail.fadeLength = nil, nil end
    if db.cityView then db.cityView.zoomLevel = nil end
    -- art size on screen was first measured in UI units, not screen pixels (the
    -- screen's height was lost): values set then are scaled once, so the map
    -- zooms just as it did; only the numbers shown change
    if db.zoom and db.zoom.closestX ~= nil and (db.zoom.artVersion or 1) < 2 and ns.PhysicalPerUI then
        local k = ns.PhysicalPerUI()
        local function Scale(t, key, max)
            if t and t[key] then t[key] = math.min(max, t[key] * k) end
        end
        Scale(db.zoom, "closestX", 24)
        Scale(db.zoom, "townX", 16)
        Scale(db.zoom, "clusterX", 16)
        Scale(db.cityView, "zoomX", 16)
        Scale(db.detail, "fromX", 16)
        Scale(db.detail, "fullX", 16)
    end
    if db.zoom then db.zoom.artVersion = 2 end
    -- the quest window's size moved from the tracker to its own Quest log page
    if db.tracker and db.tracker.pageScale then
        db.questlog = db.questlog or {}
        if db.questlog.scale == nil then db.questlog.scale = db.tracker.pageScale end
        db.tracker.pageScale = nil
    end
    -- (your whole log in the quest window: always now, its switch gone)
    if db.questlog then db.questlog.list, db.questlog.escape = nil, nil end  -- (and Escape always closes it)
    ns.ClockFirstTime(db)
    -- a first install with Questie: what its player expects, Questie's icons and objective
    -- spots on, before anyone picks anything (no pins table: no settings yet; updates never get
    -- here). Questie loads first: OptionalDeps.
    if db.pins == nil and ns.QuestieArt() then
        db.questie = db.questie or {}
        db.turnins = db.turnins or {}
        db.spots = db.spots or {}
        db.questie.iconSet, db.turnins.iconSet, db.spots.shown = "questie", "questie", true
        -- (one objective look at a time: the quest marks ride ground.shown, on in the defaults since they left the
        -- Lab, and with the pins on as well the map had both. Off here, as the updater's rule keeps them off for a
        -- player on another's look; marks true, so picking "Waymark's" gives the marks. Set here, not left to the
        -- defaults: ground.marks set is what ends ns.QuestMarksFromBefore below, which would turn shown on again
        -- (it reads Questie's pins only with spots.questieIcons). The release review, 8 Dec)
        db.ground = db.ground or {}
        db.ground.shown, db.ground.marks = false, true
    end
    -- (the world map, 1.3.2: every preset but Purist has it, with the new quest log. A save from before: ns.WorldLogFromBefore)
    if db.worldLog == nil then ns.WorldLogFromBefore(db) end
    ns.QuestMarksFromBefore(db)   -- (the quest marks out of the Lab, 2026-12-07: once)
    CopyDefaults(db, DEFAULTS)
    ns.db = db
    ns.ShareQuestLook()  -- (turn-ins: the givers' opacity, size, icons)
end
ns.DEFAULTS, ns.CopyDefaults = DEFAULTS, CopyDefaults

-- Settings --------------------------------------------------------------

-- Called by every options control after it writes its value
-- turn-ins share the quest givers' look (one set of controls on the Quests
-- page); only their Show stays their own
local SHARED_WITH_TURNINS = { alpha = true, scale = true, iconSet = true }
function ns.ShareQuestLook()
    local q, t = ns.db.questie, ns.db.turnins
    if not (q and t) then return end
    for k in pairs(SHARED_WITH_TURNINS) do t[k] = q[k] end
end

function ns.OnSettingChanged(group, key)
    -- the toggle strip on the map follows changes made in the options window
    if ns.RefreshToggles then ns.RefreshToggles() end
    if group == "perf" then  -- (performance mode: everything it touches, again)
        ns.OnSettingChanged("detail", "shown")
        ns.OnSettingChanged("ground", "shown")
        ns.OnSettingChanged("clearView", "on")
        ns.OnSettingChanged("browse", "zoneArt")
        if ns.UpdateMapHour then ns.UpdateMapHour() end
        if ns.ZoneArtUnwarm then ns.ZoneArtUnwarm() end
        if not (ns.Perf("art") or ns.Perf("warm")) and ns.ZoneArtWarm then ns.ZoneArtWarm() end
        return
    end
    if group == "notebook" and ns.NotebookRefresh then ns.NotebookRefresh() end
    -- (the quest marks' own three: drawn again at once; an opacity drag is QuestGround's alone)
    if (group == "told" or (group == "ground" and (key == "shown" or key == "marks" or key == "ways")))
        and ns.ToldSettingChanged then ns.ToldSettingChanged() end
    if group == "frames" and ns.FramesRefresh then ns.FramesRefresh() end
    if group == nil and key == "searchButton" and ns.SearchSettingChanged then ns.SearchSettingChanged() end
    if group == "coords" and ns.PlaceSearch then ns.PlaceSearch() end  -- (the magnifier sits over them)
    if group == "questie" and SHARED_WITH_TURNINS[key] then
        ns.ShareQuestLook()
        if key == "scale" then ns.ApplyScales("turnins") end
    end
    if group == nil and key == "scale" then
        ns.SetScale(ns.db.scale)
    elseif group == nil and key == "addonScale" then
        ns.ApplyAddonScale()
    elseif (QUESTIE_GROUPS[group] and (key == "shown" or key == "color" or key == "plain"
                                      or key == "spacing" or key == "maxPer"))
        or (group == "ground" and (key == "shown" or key == "look" or key == "marks")) then  -- ("pins": the spot pins)

        if ns.RedrawQuestie then ns.RedrawQuestie() end
    elseif group == "waypoints" and key == "shown" then
        if ns.RedrawWaypoints then ns.RedrawWaypoints() end
    elseif group == "fishing" then
        if ns.RedrawFishing then ns.RedrawFishing() end
    elseif group == "rares" and (key == "shown" or key == "rsIcons") then
        if ns.RedrawRares then ns.RedrawRares() end
    elseif group == "townsfolk" and key ~= "alpha" and key ~= "scale" then
        if ns.RedrawTownsfolk then ns.RedrawTownsfolk() end
    elseif group == "optionsText" then
        if ns.RebuildOptionsPages then ns.RebuildOptionsPages() end
    elseif group == "pins" or ((group == "townView" or group == "cityView") and (key == "pinScale" or key == "sizes")) then
        ns.ApplyScales("objectives")  -- (every pin's size: ns.PinScale)
    elseif group == "tracker" then
        if ns.UpdateTracker then ns.UpdateTracker(true) end
    elseif group == "questlog" then
        if ns.ApplyQuestWindow then ns.ApplyQuestWindow(key) end
        -- (the tracker can follow the log's text parts: tracker.textAsLog)
        if key and key:sub(1, 4) == "text" and ns.UpdateTracker then ns.UpdateTracker(true) end
    elseif group == "townView" and key == "enabled" then
        -- all of town view at once: decide "in town" afresh, then its zoom,
        -- pin sizes, townsfolk list and profile follow
        if ns.UpdateTown then ns.UpdateTown(true) end
        if ns.ApplyMapControls then ns.ApplyMapControls("zoom") end  -- (auto-zoom decides afresh)
    elseif (group == "townView" or group == "cityView")
       and (key == "ownTypes" or key == "types" or key == "myProfessionsOnly") then
        if ns.RedrawTownsfolk then ns.RedrawTownsfolk() end
    elseif group == "mapFrame" or group == "zoom" then
        if ns.ApplyMapControls then ns.ApplyMapControls(group) end
        if (key == "gripCorner" or key == "gripAlpha") and ns.PlaceMapGrip then ns.PlaceMapGrip() end
    elseif group == "detail" then
        if ns.UpdateDetail then ns.UpdateDetail(true) end
        if key == "sharpArt" then
            if ns.SharpenMapArt then ns.SharpenMapArt() end
            if ns.UpdateExplore then ns.UpdateExplore(true) end  -- (its pieces too)
        end
    elseif group == "line" then
        if ns.UpdateLine then ns.UpdateLine() end
    elseif group == "ink" then
        if ns.UpdateInk then ns.UpdateInk() end
    elseif group == "gather" and key ~= "alpha" and key ~= "scale" then
        if ns.RedrawGather then ns.RedrawGather() end
    elseif group == "dungeon" then
        if ns.UpdateDungeon then ns.UpdateDungeon() end
    elseif group == "collapse" then
        if ns.ApplyCollapse then ns.ApplyCollapse() end
    elseif group == "clickThrough" then
        if ns.ApplyClickThrough then ns.ApplyClickThrough() end
    elseif group == "clearView" then
        if ns.ApplyClearView then ns.ApplyClearView() end
        if ns.RedrawFishing then ns.RedrawFishing() end  -- (no wash on a zone's map in clear view)
    elseif group == "dock" then
        -- (the corner ticked again: your own spot from a Ctrl-drag goes, or it would still win)
        if key == "corner" and ns.db.dock.corner and ns.DockSpotReset then ns.DockSpotReset() end
        if ns.ApplyDock then ns.ApplyDock() end
    elseif group == "zoneName" then
        if ns.UpdateZoneName then ns.UpdateZoneName() end
    elseif group == "browse" then
        if ns.UpdateZoneName then ns.UpdateZoneName() end  -- (silver)
        if key == "continentGivers" and ns.RedrawQuestie then ns.RedrawQuestie() end
        -- (the fade's stops only change opacities: no rebuild while one is dragged)
        -- (zoneWash too: only the wash's opacity changes; a rebuild relaid every zone map)
        local fade = key == "fadeFrom" or key == "fadeFull" or key == "detailFull" or key == "zoneWash"
        if fade and ns.UpdateZoneArt then ns.UpdateZoneArt()
        elseif ns.RebuildZoneArt then ns.RebuildZoneArt() end
    elseif group == "cave" then
        if ns.UpdateCave then ns.UpdateCave() end
        -- cave.classicArrow also sets the zone map's arrow (MapControls)
        if ns.ApplyMapControls then ns.ApplyMapControls(group) end
    elseif group == "profiles" then
        if ns.UpdateProfile then ns.UpdateProfile() end
    elseif group == "party" and key == "classColors" then
        if ns.ApplyMapControls then ns.ApplyMapControls(group) end
    elseif group == "dungeons" and (key == "shown" or key == "continent") then
        if ns.RedrawDungeonEntrances then ns.RedrawDungeonEntrances() end
    elseif group == "learned" and key ~= "alpha" and key ~= "scale" then
        if ns.RedrawLearned then ns.RedrawLearned() end
    elseif group == "explore" then
        if ns.UpdateExplore then ns.UpdateExplore(true) end
        if ns.UpdateZoneArt then ns.UpdateZoneArt() end  -- (the fog's look there too)
    elseif group == "border" then
        if ns.UpdateStyle then ns.UpdateStyle() end
    elseif group == "toggles" then
        if key == "hideRed" and ns.ApplyRedButtons then ns.ApplyRedButtons() end
        if key == "redScale" and ns.ApplyChromeScale then ns.ApplyChromeScale() end
        if ns.LayoutToggles then ns.LayoutToggles() end
    elseif group == "questie" and key == "iconSet" then
        if ns.RedrawQuestie then ns.RedrawQuestie() end
    elseif key == "scale" then
        ns.ApplyScales(group)
    end
    pcall(ns.ApplyGroups)
    if ns.UpdateMinimapButton then ns.UpdateMinimapButton() end
    if ns.UpdateQuickButton then ns.UpdateQuickButton() end
    if ns.UpdateCoords then ns.UpdateCoords() end
    if group == "clock" and ns.UpdateClock then ns.UpdateClock() end
    if group == "softEdges" and ns.UpdateSoftEdges then ns.UpdateSoftEdges() end
    if group == "mapHour" and ns.UpdateMapHour then ns.UpdateMapHour() end
    if group == "night" and ns.NightSettingChanged then pcall(ns.NightSettingChanged, key) end
    if ns.RefreshControls then ns.RefreshControls() end
end

-- Frame levels ----------------------------------------------------------

-- The Battlefield Map only registers frame levels for its own pins. Pins whose
-- level type isn't registered fall to the bottom, underneath the map tiles.
local function SetupFrameLevels(map)
    local mgr = map.GetPinFrameLevelsManager and map:GetPinFrameLevelsManager()
    if not mgr then
        Log("no pin frame levels manager, skipping")
        return
    end
    local maxQuests = C_QuestLog and C_QuestLog.GetMaxNumQuests and C_QuestLog.GetMaxNumQuests() or 25
    -- all under the player and party arrows: each one lands just below that level,
    -- so they stack in the order written here
    local under = "PIN_FRAME_LEVEL_VEHICLE_BELOW_GROUP_MEMBER"
    local function Add(level, range)
        if not (mgr.InsertFrameLevelBelow and mgr:InsertFrameLevelBelow(level, under, range)) then
            mgr:AddFrameLevel(level, range)
        end
    end
    local ok, err = pcall(function()
        Add("PIN_FRAME_LEVEL_QUEST_BLOB")
        Add("PIN_FRAME_LEVEL_ACTIVE_QUEST", maxQuests)
        Add("PIN_FRAME_LEVEL_SUPER_TRACKED_QUEST")
        Add("PIN_FRAME_LEVEL_BFI_GATHER")    -- gathering nodes, lowest of ours
        Add("PIN_FRAME_LEVEL_BFI_TOWNSFOLK") -- townsfolk
        Add("PIN_FRAME_LEVEL_BFI_SPOTS")    -- objective spots, under givers/turn-ins
        Add("PIN_FRAME_LEVEL_BFI_RARES")    -- RareScanner, above spots
        Add("PIN_FRAME_LEVEL_BFI_DUNGEONS") -- dungeon entrances
        Add("PIN_FRAME_LEVEL_BFI_LEARNED")  -- quest givers we learned, with QuestieDB's
        -- (the givers' "!" one level under the turn-ins' "?": at one spot the hand-in lies on top. They shared a
        -- level, so which pin lay over the other was chance. The user, 8 Dec: "\"?\" completed quests are being put
        -- behind \"!\" available ones")
        Add("PIN_FRAME_LEVEL_BFI_GIVERS")
        Add("PIN_FRAME_LEVEL_BFI_QUESTIE")  -- turn-ins, search finds, your waypoint
        -- (pins made before this keep their old level until told)
        if map.ReapplyPinFrameLevels then
            for _, level in ipairs({ under, "PIN_FRAME_LEVEL_BATTLEFIELD_FLAG", "PIN_FRAME_LEVEL_GROUP_MEMBER",
                                     "PIN_FRAME_LEVEL_VEHICLE_ABOVE_GROUP_MEMBER", "PIN_FRAME_LEVEL_CORPSE" }) do
                map:ReapplyPinFrameLevels(level)
            end
        end
    end)
    if not ok then Log("frame levels failed:", err) end
end

-- Debug -----------------------------------------------------------------

local function TexInfo(t)
    if not t then return "no texture" end
    -- textures have no GetEffectiveAlpha in this client
    return string.format("atlas=%s tex=%s blend=%s alpha=%.2f layer=%s",
        tostring(t:GetAtlas()), tostring(t:GetTexture()), tostring(t:GetBlendMode()),
        t:GetAlpha(), tostring((t:GetDrawLayer())))
end

local function Debug()
    local map = BattlefieldMapFrame
    if not map or not map:IsShown() then
        Log("open the Battlefield Map first")
        return
    end
    local canvas = map:GetCanvas()
    Log("map", map:GetMapID(), "canvas level", canvas:GetFrameLevel(),
        "pin scale", tostring(map.globalPinScale))
    if ns.DetailInfo then Log(ns.DetailInfo()) end

    local groups = {}
    B.EachPin(map, function(pin, key)
        local g = groups[key]
        if not g then
            g = { n = 0, min = math.huge, max = 0, alpha = pin:GetEffectiveAlpha() }
            groups[key] = g
        end
        local lvl = pin:GetFrameLevel()
        g.n, g.min, g.max = g.n + 1, math.min(g.min, lvl), math.max(g.max, lvl)
    end)
    for key, g in pairs(groups) do
        Log(string.format("%s: %d pins, levels %d-%d, alpha %.2f", key, g.n, g.min, g.max, g.alpha))
    end

    for _, child in ipairs({ canvas:GetChildren() }) do
        if not child.pinTemplate then
            Log(string.format("layer %s: level %d, alpha %.2f",
                tostring(child:GetDebugName()), child:GetFrameLevel(), child:GetEffectiveAlpha()))
        end
    end

    for pin in map:EnumeratePinsByTemplate("BFIQuestiePinTemplate") do
        Log("mine:", pin.questName, TexInfo(pin.Icon))
        break
    end
end

-- Setup -----------------------------------------------------------------

B.Debug = Debug  -- (Commands.lua)

local function Setup()
    local map = BattlefieldMapFrame
    if not map or map.WaymarkDone then return end
    map.WaymarkDone = true

    ns.basePinScale = map.GetGlobalPinScale and map:GetGlobalPinScale() or map.globalPinScale or 1

    SetupFrameLevels(map)
    if ns.GuardMapWheel then ns.GuardMapWheel(map) end  -- (first: before the wheel hooks)
    B.SetupResize(map)
    -- (Forever only: the game's other providers wait out fights, and quest objectives and areas
    -- are drawn; on Era the game's quest providers failed half set up, chat spam every login)
    if ns.FOREVER then
        B.GamePinsWait(map)
        -- (the game's quest objectives and areas, drawn by Waymark: QuestPOI.lua says why)
        if ns.SetupQuestPOI then ns.SetupQuestPOI(map, B.AddProvider) end
    end
    B.CorpseFollows(map)
    B.SetupQuestie(map)
    if ns.SetupQuestGround then ns.SetupQuestGround(map) end
    if ns.SetupWilds then ns.SetupWilds(map) end
    if ns.SetupWaypoints then ns.SetupWaypoints(map) end
    if ns.SetupRares then ns.SetupRares(map) end
    if ns.SetupTownsfolk then ns.SetupTownsfolk(map) end
    if ns.SetupGather then ns.SetupGather(map) end
    if ns.SetupLearned then ns.SetupLearned(map) end
    if ns.SetupTracker then ns.SetupTracker(map) end
    if ns.SetupMapControls then ns.SetupMapControls(map) end
    if ns.SetupDetail then ns.SetupDetail(map) end
    if ns.SetupLine then ns.SetupLine(map) end
    if ns.SetupDungeon then ns.SetupDungeon(map) end
    if ns.SetupCave then ns.SetupCave(map) end
    if ns.SetupExplore then ns.SetupExplore(map) end
    if ns.SetupInk then ns.SetupInk(map) end
    if ns.SetupCamps then ns.SetupCamps(map) end  -- (the book's camps on the zone maps: Camps.lua, in the build from 1.3, Forever)
    if ns.SetupDangers then ns.SetupDangers(map) end  -- (what kills here, on and beside the dungeon map: Dangers.lua, in the build from 1.3, Forever)
    if ns.SetupZoneArt then ns.SetupZoneArt(map) end
    if ns.SetupStyle then ns.SetupStyle(map) end
    if ns.SetupZoneName then ns.SetupZoneName(map) end
    if ns.SetupBrowse then ns.SetupBrowse(map) end
    if ns.SetupTown then ns.SetupTown() end
    if ns.SetupProfiles then ns.SetupProfiles(map) end
    ns.ApplyScales("objectives")
    if ns.SetupQuickButton then ns.SetupQuickButton(map) end
    if ns.SetupCoords then ns.SetupCoords(map) end
    if ns.SetupClock then ns.SetupClock(map) end
    -- The game's own bug, gamepad mode: the map canvas checks edge panning every frame with
    -- ScrollContainer.edgePanDistance, which only SetGamepadFocus sets, and only the world map gets
    -- that. The Battlefield Map's stayed nil: an error a frame (live Forever, the user 2026-11-07, 1007
    -- of them). Given the game's own value; a plain number, read nowhere protected.
    local sc = map.ScrollContainer
    if sc and sc.CheckForEdgePan and sc.edgePanDistance == nil then
        sc.edgePanDistance = (GetCVarNumberOrDefault and GetCVarNumberOrDefault("GamepadMapEdgePanDistance")) or 0
    end
    -- Gamepad UI: A stopped jumping and SetPreferredGamepadInteractTarget was blocked (Caetras and
    -- another CurseForge player, the user 2026-11-08). The map canvas's gamepad code runs on our
    -- map too: UnregisterPin calls every released pin's OnMouseLeave, hovered or not, and
    -- UpdateGamepadCursor enters and leaves pins under the world map's soft cursor. A game quest
    -- pin's leave/enter fires MapCanvas.QuestPin.OnLeave/OnEnter, and the world map's quest list
    -- answers with QuestLogQuests_Update: run from our refreshes, it wrote QuestMapFrame.layoutIndex
    -- under our taint, and the gamepad focus of the quest panel read it and ran tainted from then on.
    -- Our map never has gamepad focus (only the world map is a panel), so: no soft-cursor hover here,
    -- and a released pin is only "left" if it was entered.
    if map.UpdateGamepadCursor and map.UnregisterPin and map.currentPoIPins then
        map.UpdateGamepadCursor = function() end
        map.UnregisterPin = function(self, pin)
            if pin:IsPinSuppressor() then
                tDeleteItem(self.pinSuppressors, pin)
                self:SetPinSuppressionDirty()
            end
            if tContains(self.currentPoIPins, pin) then
                tDeleteItem(self.currentPoIPins, pin)
                if pin.OnExit then pin:OnExit() end
                pin:SetHighlightLocked(false)
                pin:OnMouseLeave()
            end
        end
    end
    -- Forever, the gamepad block again (a player's 1.2.8 report, 2026-11-11: the world map's zoom
    -- levels, scales, view rect and scroll extents written as ours, the very fields its
    -- ScrollContainer:SetMapID writes). The game's EventRegistry counts an event while it fires
    -- (executingEvents) and clears the count after, and reads it unguarded at the next firing. Fired
    -- from our map, count and clearing are written as ours (a cleared slot keeps its mark for a
    -- while), so the game's own next firing of that event runs as ours from there on. The map canvas
    -- fires "MapCanvas.MapSet" at every map change: ours, then the world map's. So our map changes
    -- map without that event (the client's SetMapID less that line), and the game's pins on it don't
    -- fire the world map's legend events when hovered or released.
    if ns.FOREVER and sc and sc.SetMapID and sc.OnCanvasSizeChanged and sc.Child and map.AddMaskableTexture then
        sc.SetMapID = function(self, mapID)
            self.mapID = mapID
            self:OnCanvasSizeChanged()
            if self.Child.TiledBackground then self:GetMap():AddMaskableTexture(self.Child.TiledBackground) end
        end
        local function Nothing() end
        local function QuietPin(pin)
            if pin.bfiQuiet then return end
            pin.bfiQuiet = true
            if pin.OnLegendPinMouseEnter then
                pin.OnLegendPinMouseEnter, pin.OnLegendPinMouseLeave = Nothing, Nothing
            end
        end
        local queued
        local function QuietPins()
            queued = nil
            pcall(B.EachPin, map, QuietPin)
        end
        hooksecurefunc(map, "AcquirePin", function()
            if not queued then
                queued = true
                C_Timer.After(0, QuietPins)
            end
        end)
        QuietPins()
    end
    if ns.SetupTransports then ns.SetupTransports(map) end
    if ns.SetupFishing then ns.SetupFishing(map) end
    if ns.SetupMapHour then ns.SetupMapHour(map) end
    if ns.SetupMapLife then ns.SetupMapLife(map) end  -- (dev only)
    if ns.SetupCollapse then ns.SetupCollapse(map) end
    if ns.SetupClearView then ns.SetupClearView(map) end
    if ns.SetupSoftEdges then ns.SetupSoftEdges(map) end
    if ns.SetupCutEdit then ns.SetupCutEdit(map) end
    if ns.SetupDock then ns.SetupDock(map) end
    if ns.SetupClickThrough then ns.SetupClickThrough(map) end
    if ns.SetupWelcome then ns.SetupWelcome(map) end
    if ns.SetupReport then ns.SetupReport(map) end
end

-- Blocked actions: the game says which function it blocked in these events (the
-- popup doesn't). Shown in chat and kept, so one during a /reload is shown again
-- after it (the chat from before a reload is gone).
local told   -- (blocked functions already said in chat this session: ReportBlocked)
local function ReportBlocked(event, addon, func)
    -- (every addon's, kept across reloads, the last 20: the game's chat line "Interface action
    -- failed because of an AddOn" doesn't say whose; /waymark check and Claude read it)
    WaymarkDB = WaymarkDB or {}
    local all = WaymarkDB.blockedHistory or {}
    all[#all + 1] = { addon = tostring(addon), func = tostring(func), event = event, when = date("%m-%d %H:%M:%S"),
                      where = InCombatLockdown() and "in combat" or "out of combat",
                      map = BattlefieldMapFrame and BattlefieldMapFrame:IsShown() and "map open" or "map closed" }
    while #all > 20 do table.remove(all, 1) end
    WaymarkDB.blockedHistory = all
    if addon ~= addonName then return end
    local when = date("%H:%M:%S")
    local where = InCombatLockdown() and "in combat" or "out of combat"
    -- (Report.lua: a report players can copy into a CurseForge comment, and its link)
    if ns.NoteBlock then pcall(ns.NoteBlock, event, func) end
    -- (one red line a blocked function a session: a controller block that comes back at every loot window filled a
    -- player's chat, 1.3.2's CurseForge reports. The user, 2026-11-26: "Yeah probably should". The report keeps
    -- every block, and /waymark check the list below)
    told = told or {}
    if not told[tostring(func)] then
        told[tostring(func)] = true
        Log("|cffff6060blocked:|r", tostring(func), "(" .. event .. ", " .. where .. ", " .. when .. ")",
            ns.ReportLink and ns.ReportLink() or "")
    end
    WaymarkDB = WaymarkDB or {}
    local list = WaymarkDB.blockedLog or {}
    list[#list + 1] = { func = tostring(func), event = event, where = where, when = when }
    while #list > 10 do table.remove(list, 1) end
    WaymarkDB.blockedLog = list
    -- (dev: DevGamepad.lua saves what Waymark tainted; not in releases, so nil there)
    if ns.GamepadTaintProbe and tostring(func):find("Gamepad", 1, true) then pcall(ns.GamepadTaintProbe) end
end

local blockWatch = CreateFrame("Frame")
blockWatch:RegisterEvent("ADDON_ACTION_BLOCKED")
blockWatch:RegisterEvent("ADDON_ACTION_FORBIDDEN")
-- (the game's chat line "Interface action failed because of an AddOn" also comes for these two,
-- which name no addon: a block with only that line and nothing in the history, the clean client
-- 2026-11-14. Kept in the history like the rest; never ours to report.)
blockWatch:RegisterEvent("MACRO_ACTION_BLOCKED")
blockWatch:RegisterEvent("MACRO_ACTION_FORBIDDEN")
blockWatch:SetScript("OnEvent", function(_, event, addon, func)
    if event:find("^MACRO") then
        ReportBlocked(event, "(no addon named)", addon)
    else
        ReportBlocked(event, addon, func)
    end
end)

-- after a reload: repeat what was blocked last time (once), then forget it
local function ShowBlockedFromLastTime()
    local list = WaymarkDB and WaymarkDB.blockedLog
    if not (list and #list > 0) then return end
    C_Timer.After(3, function()
        -- (one line, each function once with its count: ten lines of the same block filled the chat, 2026-11-26)
        local count, order = {}, {}
        for _, b in ipairs(list) do
            local f = tostring(b.func)
            if not count[f] then order[#order + 1] = f end
            count[f] = (count[f] or 0) + 1
        end
        for i, f in ipairs(order) do order[i] = count[f] > 1 and (f .. " x" .. count[f]) or f end
        Log("|cffff6060blocked|r before the last reload: " .. table.concat(order, ", ") .. ".",
            ns.ReportLink and ns.ReportLink() or "")
        WaymarkDB.blockedLog = nil
    end)
end

-- Open at logout or reload (Dungeon.lua saves showBattlefieldMinimap "1" then): open again after
-- it, wherever you are. The game only does that itself in the open world and battlegrounds, and
-- loads its map too late for our dungeon hooks to catch a reload inside an instance (the user,
-- 2026-11-02: still closed after /reload). A profile that hides the map hides it again after.
local reopenAfterFight
local function ReopenMap()
    if ns.standBy or GetCVar("showBattlefieldMinimap") ~= "1" then return end
    if not BattlefieldMapFrame then
        -- (loaded by our code in a fight, the game's own map pins are blocked as they're made:
        -- SetPassThroughButtons. A guess at a player's 1.2.7 report "in combat", not proved. After the fight.)
        if InCombatLockdown() then
            if not reopenAfterFight then
                reopenAfterFight = CreateFrame("Frame")
                reopenAfterFight:SetScript("OnEvent", function(self)
                    self:UnregisterAllEvents()
                    ReopenMap()
                end)
            end
            reopenAfterFight:RegisterEvent("PLAYER_REGEN_ENABLED")
            return
        end
        local load = (C_AddOns and C_AddOns.LoadAddOn) or LoadAddOn
        if load then pcall(load, "Blizzard_BattlefieldMap") end
    end
    local map = BattlefieldMapFrame
    if map and not map:IsShown() then map:Show() end
end

local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(_, event, name, isReload)
    if event == "PLAYER_ENTERING_WORLD" then
        -- (name is isInitialLogin here; after the game's own handling of the map)
        if (name or isReload) and ns.db then C_Timer.After(0.5, ReopenMap) end
        return
    end
    if name == addonName then
        InitDB()
        if OldCopyRunning() then StandBy() return end
        -- this character's saved setup, if it has one (Setups.lua)
        if ns.SetupSetups then pcall(ns.SetupSetups) end
        ShowBlockedFromLastTime()
        if ns.CreateMinimapButton then ns.CreateMinimapButton() end
        if BattlefieldMapFrame then Setup() end
    elseif name == "Blizzard_BattlefieldMap" and ns.db and not ns.standBy then
        Setup()
    end
end)

local _, ns = ...

-- Settings pages: What's shown, Extras, Zoom, other zones & continent, The map's look, Towns & cities, Header & border, Tooltips & menus, Buttons, Clock & coordinates, Key bindings.
-- Moved here from Options.lua as they were (Housekeeping, 2026-12-02), so a session reads only the pages it
-- works on. The settings window, its widgets and the quick options stay in Options.lua, which hands its
-- helpers over in ns.OptionsParts. The pages' order in the list is the load order in Waymark.toc.
local P = ns.OptionsParts
local BORDER_STYLES = P.BORDER_STYLES
local CONTENT_W = P.CONTENT_W
local Column = P.Column
local FONT_TIP = P.FONT_TIP
local HALF = P.HALF
local HEADER_STYLES = P.HEADER_STYLES
local Ink = P.Ink
local LayerSetting = P.LayerSetting
local MapKinds = P.MapKinds
local MapRole = P.MapRole
local PAGES = P.PAGES
local Percent = P.Percent
local SetMapRole = P.SetMapRole
local Setting = P.Setting
local StyleChoice = P.StyleChoice
local Trimmed = P.Trimmed
local controls = P.controls

-- zoom as art on screen (MapControls' ArtX): screen pixels per pixel of the map art
local function ArtSize(v) return string.format("art at %.1fx", v) end
local function Closer(v) return string.format("%.1fx closer", v) end
local function HowClose(v)
    if v < 0.05 then return "fully out" end
    return ArtSize(v)
end
local HOW_CLOSE_TIP = "How far the map zooms in. 0 is fully zoomed out. It never goes past your closest zoom."

-- The What's shown group's own page: every layer, and what filters them all
local SHOWN_SWITCHES = {
    { "Quest givers", "Where you pick quests up and turn them in.", "built in, or QuestieDB", "questie", "shown", "quests", nil,
      get = function() return ns.QuestGiversOn() end, set = function(v) ns.SetQuestGivers(v) ns.RefreshControls() end },
    { "Quest objectives", "Where your quest mobs and items are.", "", "spots", "shown", "quests", nil,
      get = function() return ns.ObjectivesOn() end, set = function(v) ns.SetObjectives(v) ns.RefreshControls() end },
    -- (the user's walk, 2026-11-15: learned quest givers "never touched", its switch is on Quest pins; the line
    -- to a party member "soo niche, only under group is fine". Both off this list.)
    { "Townsfolk", "Trainers, vendors, innkeepers...", "built in, or QuestieDB; learned", "townsfolk", "shown", "people" },
    { "Player & group", "Your arrow and your group.", "the game", "party", "shown", "group",
      icon = "Interface\\Minimap\\MinimapArrow", iconSize = 19 },   -- (the game's own player arrow: it has no map button)
    { "Rares & treasures", "Rare mobs, treasures and events.", "RareScanner", "rares", "shown", "rares", "RareScanner" },
    { "Rares & chests", "Rares, rare elites and treasure chests.", "built in", "wilds", "shown", "rares" },
    { "Gathering nodes", "Herbs, ore, fish and more.", "", "gather", "shown", "rares" },
    { "Unexplored land", "Shows what you haven't found yet.", "", "explore", "shown", "explore" },
    { "Area names", "Names the area under the cursor.", "", "explore", "hoverNames", "explore" },
    -- (the boats' and zeppelins' routes: on Start here and on their own tab, but not on this list of every
    -- layer, where the user looked for their switch, 2026-11-16)
    { "Boats & zeppelins", "Their dotted routes across the sea, and the tram.", "", "transports", "shown", "traversal" },
}

-- The Extras group's own page: what's beside the map, each off until wanted
local EXTRAS_SWITCHES = {
    { "Quest tracker", "This zone's quests, nearest first, in place of the game's.", "", "tracker", "shown", "tracker" },
    { "Quest log", "A quest's page in a window of its own.", "", "questlog", "shown", "questlog" },
    { "Clock", "A clock on the map.", "", "clock", "shown", "clock" },
    { "Your ink on the map", "Routes, marks and notes you drew.", "", "ink", "shown", "ink" },
}

PAGES[#PAGES + 1] = { key = "shownhome", label = "What's shown", summary = true, build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Layers")
    -- (another addon's layer only with that addon there: greyed "Rares & treasures, needs RareScanner" above
    -- our own "Rares & chests" read as rares twice, the user 2026-11-15. Its page still says what it needs.)
    for _, f in ipairs(ns.DropNoGameLayers(SHOWN_SWITCHES, 4)) do
        -- (the boats only where the build has them: not on Era)
        if (not f[7] or ns.AddonPresent(f[7])) and (f[4] ~= "transports" or ns.SetupTransports) then a:Feature(f) end
    end

    local b = Column(p, HALF, 0, HALF)
    -- (the map's own scale: pins, text, the border, and how large the art is at each zoom step. It was "Pin &
    -- text size": "It sizes border to??", the user 2026-11-15. Its floor for pins sits right under it, out of
    -- advanced: below the floor the slider stops moving pins, and the row that holds them was hidden.)
    -- (the map's scale and its floor for pins are on Size & shape: it sizes the border and an attached
    -- tracker too, "It still doesnt belong", the user 2026-11-15)
    b:Header("All pins")
    b:Slider("Pin opacity", 0, 1, 0.05, "pins", "alpha", Percent)
    b:Tip("Fades every pin on the map together. Each kind of pin also has its own opacity on its page.")
    -- (pins.minMapScale, once "Pins no smaller than": with the map's scale out of the settings it is the size
    -- of every pin. Shown as it stands now; once moved it is that size outright: ns.PinScale, pins.sizeAll)
    b:SliderWith("Size of all pins", 0.5, 3, 0.05,
        function()
            local floor, scale = ns.db.pins.minMapScale or 0, ns.db.scale or 1
            if ns.db.pins.sizeAll then return floor end
            return math.max(floor, scale)
        end,
        function(v)
            ns.db.pins.minMapScale = v
            ns.db.pins.sizeAll = true
            ns.OnSettingChanged("pins", "minMapScale")
        end, "%.2fx")
    b:Tip("Every pin on the map at once, bigger or smaller. One kind of pin alone: the Size slider on its own tab.")
    b:Slider("Tooltip size", 0.6, 1.2, 0.05, "pins", "tipScale", Percent)
    b:Tip("The size of tooltips on the map's pins and buttons. Other tooltips aren't changed.")
    b:Header("Fewer pins")
    b:Check("Hide quest pins outside the zone", "outside", "hideQuests")
    b:Tip("Hides quest pins that fall in the neighbouring zones at the map's edges.")
    b:Button("Go to: Hide pins in unexplored land", function() ns.ShowOption("explore", "hideQuests") end)
    b:Button("Go to: Colour by quest difficulty", function() ns.ShowOption("questie", "color") end)
end }

PAGES[#PAGES + 1] = { key = "extrashome", label = "Extras", summary = true, build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Beside the map")
    for _, f in ipairs(EXTRAS_SWITCHES) do
        if not (f[4] == "questlog" and MapKinds.NewLog()) then a:Feature(f) end   -- (the classic log's: as on Start here)
    end
    a:Button("Open the book", function() if ns.ToggleNotebook then ns.ToggleNotebook() end end)
end }

PAGES[#PAGES + 1] = { key = "browse", label = "Zoom, other zones & continent", build = function(p)
    local a = Column(p, 0, 0, HALF)
    -- (the zoom page's rows: it had two showing, and Keep centred is on What the map does by itself now)
    a:Header("Zoom")
    a:Slider("Closest zoom", 2, 24, 0.5, "zoom", "closestX", ArtSize)
    a:Tip("How far in you can zoom with the mouse wheel.")
    a:Advanced(true)
    a:Slider("Smoother zoom", 1, 5, 1, "zoom", "smoothness", "%dx steps", "1.5x a click")
    a:Tip("Splits each wheel click into this many smaller steps.")
    a:Check("Zoomed out shows just the zone", "zoom", "fitZone")
    a:Tip("Fully zoomed out shows your zone edge to edge, without the neighbouring zones around it.")
    a:Slider("Zoom speed", 0.3, 3, 0.1, "zoom", "animTime", "%.1f s")
    a:Tip("How long an automatic zoom in or out takes, here and in towns and cities.")
    a:Button("Reset zoom & detail to defaults", function() ns.ConfirmResetGroup("zoom") end)
    a:Tip("Resets the zoom and close-up detail sliders. Your on and off switches stay.")
    a:Advanced()
    a:Header("Getting there")
    a:Check("Look at other zones and the continent", "browse", "enabled")
    a:Tip("Lets you look at other zones and the continent on this map. It stops following you until you come back.", "Right-click: one map up. Left-click a zone or a capital: that map. Middle-click: back to yours.")
    a:Requires("browse", "enabled")
    a:Check("The mouse wheel climbs maps", "browse", "wheel")
    a:Tip("Wheel out past fully zoomed out for the continent; wheel in over a zone, or a capital, to open it.")
    a:Requires("browse", "wheel")
    a:Slider("Wheel clicks past fully out", 1, 6, 1, "browse", "friction", "%d")
    a:Tip("How many extra wheel clicks it takes to zoom out of the zone. The map's edge glows on each one, so you don't leave by accident.")
    a:Requires("browse", "enabled")
    a:Header("While you look")
    a:Advanced(true)
    a:Check("Silver header on a map you're not in", "browse", "silver")
    a:Advanced()
    a:Check("Zone names on hover", "browse", "overviewNames")
    a:Tip("The zone's name and levels as you move the mouse over the continent or the world.")
    a:Check("Quest givers on the continent", "browse", "continentGivers")
    a:Tip("Shows quest givers on the continent map too. Grey quests show on zone maps only.")
    a:Button("Go to: Painted continents", function() ns.OpenOptionsPage("look") end)
    a:Requires()

    local b = Column(p, HALF, 0, HALF)
    b:Header("Back to your map")
    b:Note("Middle-click the map to go back.")
    b:Requires("browse", "enabled")
    b:Check("When you close and open the map", "browse", "onReopen")
    b:Check("When you walk into a new zone", "browse", "onZone")
    b:Slider("After the mouse has been away", 0, 60, 1, "browse", "idle", "%d s", "never")
    b:Tip("Back to your own map once the mouse has been off the map this long.")
    b:Requires()
    b:Check("Keep what you're looking at on a flight path", "browse", "taxi")
    b:Tip("If you're looking at another zone or the continent when you take a flight, the map stays there until you land.")
    b:Note("Key binding: Continent map (Key bindings page). Again: back to your map.")
end }

-- The map's look: how the map itself is drawn, in one place (the user, 2026-11-14: "Its all part of the same
-- deal, so it should feel that way"; mockups/map-look-settings.html). A look on top sets the four switches
-- that carry it, each look one step richer than the last; every switch is underneath, in three groups. The
-- rows came from Size, shape & fade (the hour), Zoom, centring & detail (close-up detail) and Other zones &
-- continent (painted continents). Soft edges went back to the window's page: a frame setting, as clear view. The thresholds the user tuned to find the sweet spot stay
-- behind Show advanced settings.
local LOOKS = {
    { "game",    "The game's map",      relief = false, painted = false, detail = false, hour = false },
    { "painted", "Painted",             relief = false, painted = true,  detail = true,  hour = false },
    { "land",    "The lie of the land", relief = true,  painted = true,  detail = true,  hour = false },
    { "hour",    "The lie of the land, by the hour", relief = true,  painted = true,  detail = true,  hour = true },
}
-- (a build without the relief: three looks, and the relief's part is not asked)
local function LookFits(l)
    local has = ns.ReliefSetting ~= nil
    if not has and l[1] == "land" then return false end
    return (not has or l.relief == (ns.db.relief.on and true or false))
        and l.painted == (ns.db.browse.zoneArt and true or false)
        and l.detail == (ns.IsShown("detail") and true or false)
        and l.hour == (ns.db.mapHour.on and true or false)
end
local function LookNow()
    for _, l in ipairs(LOOKS) do
        if LookFits(l) then return l[1] end
    end
    return "own"
end
local function LookSet(key)
    for _, l in ipairs(LOOKS) do
        if l[1] == key then
            if ns.ReliefSetting then select(2, Setting("relief", "on"))(l.relief) end
            select(2, Setting("browse", "zoneArt"))(l.painted)
            select(2, LayerSetting("detail", "shown"))(l.detail)
            select(2, Setting("mapHour", "on"))(l.hour)
        end
    end
    ns.RefreshControls()
end
ns.MapLook = { now = LookNow, set = LookSet }      -- (tools/options_pages_smoke.lua)

-- The pencilled map's one switch for players (Pencil.lua, cleared for 1.3 on 2026-11-14), on The map's
-- look (it was on Exploration too until the settings pass took the doubles out): a plain setting (pencil.on), and the row is made only while ns.PencilSetting is there
-- (Pencil.lua defines it on Forever), so a build without the pencil (Classic Era) has no dead row. Greyed while
-- unexplored land is drawn "As explored": every area shows whole then, and there is nothing left to sketch.
-- Land you have not found: one choice of three, and for the middle one how much of it shows. (It was a
-- list of six looks, Left blank / Fog / Sepia / Dark ink / Faded / As explored, and a tick for the pencil
-- beside it: "We need to rework this whole thing. Dark ink looks bad, sepia is unneeded. It doeesnt explain
-- penciling sighted. The important switches are, show as explored, as unexplored with a gradient choice, and
-- paint in sighted (with rest unexplored)", the user 2026-11-15.) The settings underneath are the same:
-- explore.shown, explore.fogStyle, explore.fogAlpha, pencil.on. Sepia and Dark ink are no longer offered; a
-- map that has one keeps it until this choice is touched.
local function UnfoundRows(col)
    local shown, setShown = LayerSetting("explore", "shown")
    local function Pencil() return ns.PencilSetting and ns.db.pencil and ns.db.pencil.on end
    local function SetPencil(on)
        if not ns.PencilSetting then return end
        ns.db.pencil.on = on and true or false
        ns.OnSettingChanged("pencil", "on")
    end
    local function Now()
        if shown() and ns.db.explore.fogStyle == "full" then return "full" end
        if Pencil() and not shown() then return "pencil" end
        return "dim"
    end
    local function Dim()   -- (a look that dims: the one it has, else Faded)
        local st = ns.db.explore.fogStyle
        if st == "full" or st == nil then
            ns.db.explore.fogStyle = "faded"
            ns.OnSettingChanged("explore", "fogStyle")
        end
    end
    local choices = { { "full", "Shown, as if explored" }, { "dim", "Dimmed until you find it" } }
    if ns.PencilSetting then choices[#choices + 1] = { "pencil", "Blank, pencilled in as you see it" } end
    -- ("Unexplored land": "the word unexplored is fammiliar", the user 2026-11-15)
    col:Choice("Unexplored land", nil, nil, choices, Now, function(v)
        if v == "full" then
            ns.db.explore.fogStyle = "full"
            ns.OnSettingChanged("explore", "fogStyle")
            setShown(true)
        elseif v == "pencil" then
            setShown(false)
            SetPencil(true)
        else
            SetPencil(false)
            Dim()
            setShown(true)
        end
        ns.RefreshControls()
    end)
    col:Tip("Shown: the whole zone from the start. Dimmed: unexplored land is faint until you find it. Pencilled: unexplored land is blank. What you've seen is sketched in pencil, and it gets colour where you walk.")
    col:Requires(function() return Now() == "dim" end)
    col:SliderWith("How much of it shows", 0, 1, 0.05,
        function() return shown() and (ns.db.explore.fogAlpha or 0.7) or 0 end,
        function(v)
            if v < 0.03 then
                setShown(false)
            else
                ns.db.explore.fogAlpha = v
                ns.OnSettingChanged("explore", "fogAlpha")
                Dim()
                if not shown() then setShown(true) end
            end
        end, function(v) return v < 0.03 and "nothing" or string.format("%d%%", v * 100 + 0.5) end)
    col:Tip("From blank to nearly as clear as explored land.")
    col:Requires()
end

PAGES[#PAGES + 1] = { key = "look", label = "The map's look", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("The map's look")
    a:Note("How the map itself is drawn. Pick a look, or set each part yourself below.")
    a:Choice("Look", nil, nil, function()
        local out = {}
        for _, l in ipairs(LOOKS) do
            if ns.ReliefSetting or l[1] ~= "land" then out[#out + 1] = { l[1], l[2] } end
        end
        if LookNow() == "own" then out[#out + 1] = { "own", "Your own mix" } end
        return out
    end, LookNow, LookSet)
    a:Tip("The game's map: as the game draws it. Painted: sharper continents, with trees and buildings up close. The lie of the land: adds hills and shadows. By the hour: adds colours that change with the time of day.")
    -- (the look named on top follows a switch changed by hand at once: "Your own mix", or the look it now fits)
    do
        local box, shown = a.last, LookNow()
        local watch = CreateFrame("Frame", nil, p)
        watch:SetScript("OnUpdate", function()
            local now = LookNow()
            if now ~= shown then
                shown = now
                if box and box.Refresh then box.Refresh() end
            end
        end)
    end

    a:Header("The land")
    if ns.ReliefSetting then
        a:Check("The lie of the land", "relief", "on")
        a:Tip("Hills, valleys and shadows from the game's real terrain. Off in performance mode unless you keep it on there.")
        a:Requires("relief", "on")
        a:Slider("Strength", 30, 160, 5, "relief", "shadeAlpha", "%d%%")
        a:Check("Shadows thrown by ridges", "relief", "cast")
        a:Tip("Mountains and ridges cast shadows over the land behind them.")
        a:Requires()
        if ns.WorldReliefSet then
            a:Check("Shaded land on the game's world map", "relief", "world")
            a:Tip("The same hills and shadows on the game's world map. Zone maps only.")
            a:Requires("relief", "world")
            a:Check("Show unexplored land there too", "relief", "worldUnseen")
            a:Tip("The game's map leaves land you haven't found bare. This shows it.")
            a:Requires()
        end
    end
    a:Check("Painted continents", "browse", "zoneArt")
    a:Tip("Zoomed in on a continent, each zone's own sharper map replaces the game's blocky one. The lie of the land needs this on to show on continents.")
    if ns.WorldArtSet then
        -- (WorldArt.lua: only the art. Out of the Lab for 1.3.2, the user 2026-11-19; off as it comes)
        a:Check("Painted continents on the game's world map", "worldArt", "on")
        a:Tip("On a continent, the game's world map shows Waymark's painted continent: each zone's own map, our sea and coasts. The hills show there with Shaded land on the game's world map.")
    end
    a:Advanced(true)
    a:Requires("browse", "zoneArt")
    a:Stops("How they come in", "browse",
        { { "fadeFrom", "map from" }, { "fadeFull", "in" }, { "detailFull", "areas full" } },
        0.05, 1.2, 0.05,
        { { 0.23, 0.18, 0.13 }, { 0.85, 0.77, 0.61 }, { 0.50, 0.69, 0.41 }, { 1, 0.82, 0 } },
        { { 0.25, "25%" }, { 0.5, "50%" }, { 0.75, "75%" }, { 1, "opens" } },
        function(v) return string.format("%d%%", v * 100 + 0.5) end)
    a:Tip("How far you zoom in before each zone's own map starts to show, is fully shown, and has its colours.", "Press the track to bring the nearest stop there, and drag.")
    a:Requires()
    a:Advanced()
    a:Check("Close-up detail", "detail", "shown", nil, ns.ToggleIcon("detail"))
    a:Tip("Trees, rocks and buildings fade in as you zoom in. Eastern Kingdoms and Kalimdor only. Tile data from OpenMap (MIT).")
    a:Requires("detail", "shown")
    a:Slider("Opacity when zoomed in", 0.1, 1, 0.05, "detail", "strength")
    a:Advanced(true)
    a:Check(MapKinds.World() and "On the world map too" or "On the big map too", "detail", "bigMap")
    a:Tip(MapKinds.World() and "Off: the detail shows on the small map only, the world map keeps to the map art."
        or "Off: the detail shows on the small map only, the big map keeps to the map art.")
    a:Slider("Starts to show at", 1, 16, 0.1, "detail", "fromZoom", Closer)
    a:Tip("How far you zoom in before the detail starts to show.")
    a:Slider("Full detail at", 1, 16, 0.1, "detail", "fullZoom", Closer)
    a:Tip("How far you zoom in before the detail is fully shown.")
    a:Check("Full detail at every zoom", "detail", "always", nil, ns.ToggleIcon("detailAll"))
    a:Tip("Shows the detail at any zoom, on continent maps too.")
    a:Check("Blend with the map's colours", "detail", "blend")
    a:Advanced()
    a:Requires()

    local b = Column(p, HALF, 0, HALF)
    b:Header("The light")
    if ns.ReliefSetting then
        b:Check("The land's light follows the time of day", "relief", "hour")
        b:Tip("The light on the hills comes from the east in the morning, the south at noon and the west at dusk, weaker at night. Off: one steady light from the north-west.")
        b.last.bfiDep = function() return ns.db.relief.on and true or false end
    end
    b:Check("The colours follow the time of day too", "mapHour", "on")
    b:Tip("Zone maps turn warm at dawn and dusk and blue at night, with a lamp around you in the dark. Goes by the clock's time (Time from, on the Clock settings).")
    if ns.NightSettingChanged then
        -- (the map's night, Night.lua: out of the Lab 2026-12-07. Nothing without the colours by the hour: greyed then)
        b:Requires("mapHour", "on")
        b:Check("The map's night", "night", "on")
        b:Tip("After dusk, zone maps light up where the world has lamps, fires, windows and lava.")
        b:Requires(function() return (ns.db.mapHour.on and ns.db.night.on) and true or false end, true)
        b:Check("Your lamp lights the land", "night", "lamp")
        b:Tip("At night, the slopes near you catch your light and the sides facing away go dark.")
        b:Check("Lights only on land you have seen", "night", "seen")
        b:Tip("Whole on land you have walked, fainter on land you have only seen from afar, none on land you have not seen. Off: the lights show everywhere.")
        b:Slider("Strength", 0, 100, 5, "night", "strength", "%d%%")
        b:Tip("How bright the lights on the land are.")
        b:Requires()
    end

    b:Header("Unexplored land")
    UnfoundRows(b)
    p.bfiKeys = p.bfiKeys or {}
    table.insert(p.bfiKeys, { "explore", "fogStyle" })     -- (Reset this page)
    -- (from Size & shape, a leftover of when that tab was "Size, shape & fade": how see-through the map is
    -- belongs with how it is drawn. "these are found under size and shape. why", the user 2026-11-15)
    b:Header("See-through")
    -- (clear view has an opacity of its own, in place of this one while it is on: the slider read 0% beside
    -- a map in clear view at full strength, and moving it did nothing. The user's two screenshots,
    -- 2026-11-15. It now shows and moves the opacity the map has as it is, and its number says which.)
    local function Clear() return ns.db.clearView and ns.db.clearView.on end
    b:SliderWith("Map opacity", 0, 1, 0.05,
        function()
            if Clear() then return ns.db.clearView.opacity or 1 end
            return ns.db.mapFrame.opacity or 1
        end,
        function(v)
            if Clear() then
                ns.db.clearView.opacity = math.max(0.1, v)
                ns.OnSettingChanged("clearView", "opacity")
            else
                ns.db.mapFrame.opacity = v
                ns.OnSettingChanged("mapFrame", "opacity")
            end
        end,
        function(v) return string.format("%d%%", v * 100 + 0.5) .. (Clear() and "  in clear view" or "") end)
    b:Tip("How see-through the map picture is. At 0% only pins, border, header and buttons are left. Clear view has its own opacity.")
    p.bfiKeys = p.bfiKeys or {}
    table.insert(p.bfiKeys, { "mapFrame", "opacity" })     -- (Reset this page, and "its settings" from elsewhere)
    b:Button("Go to: Border and header opacity", function() ns.ShowOption("mapFrame", "frameAlpha") end)
    b:Button("Go to: Pin opacity", function() ns.ShowOption("pins", "alpha") end)
    b:Button("Go to: Fades while you move", function() ns.ShowOption("fade", "moving") end)
    b:Note("Performance mode switches off the lie of the land" .. (ns.PencilSetting and ", the time-of-day colours and the pencil" or " and the time-of-day colours") .. " while it is on.")
end }

-- Town view and City view (view: "townView" / "cityView") -----------------

-- One slider a place: every pin there, bigger or smaller (view.pinScale, on top of each pin's own size:
-- ns.TownPinSize). The seven sliders a place for single layers are gone (2026-11-15): a layer has one Size
-- slider, on its own tab, and it moves the pin you are looking at.
local function ViewPinSizes(a, view, where)
    a:Header("Pin size " .. where)
    a:Slider("All pins " .. where, 0.5, 3, 0.05, view, "pinScale", "%.2fx")
    a:Tip("Every pin on the map while you are there, bigger or smaller. One kind of pin alone: the Size slider on its own tab.")
    -- ("Same sizes as in the open world", a button under the fine-tuning, is gone: the user, 2026-11-15, "no
    -- need".)
end

-- Towns and cities on one page (they were two with the same layout, the settings pass, 2026-11-14): what the
-- map does in a town, then in a capital, each with its pin sizes; the tools for a place the town finding got
-- wrong; and, as fine-tuning, a townsfolk list of their own for each.
PAGES[#PAGES + 1] = { key = "town", label = "Towns & cities", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("In a town", ns.ToggleIcon("town"))
    a:Check("Town view", "townView", "enabled")
    a:Tip("Turns all of town view on or off: the zoom, bigger pins and the townsfolk list. Capital cities have their own switch below.")
    a:Check("Zooms in on towns", "townView", "zoom")
    a:Tip("A close-up of the town when you arrive, following you; back to your own zoom when you leave. Paused while you've panned or zoomed the map yourself.")
    a:Requires("townView", "zoom")
    a:Slider("How close", 0.5, 16, 0.1, "zoom", "townX", HowClose)
    a:Tip("", HOW_CLOSE_TIP)
    a:Requires(nil, "mapButtons")
    a:Check("Town view button on the map", nil, "townButton")
    a:Tip("Beside the gear: switches all of town view on or off with one click.")
    a:Requires()
    a:CheckWith("Show townsfolk in towns", function()
        local c = ns.db.profiles.city
        return c and c.enabled and c.layers.townsfolk == true or false
    end, function(v)
        local c = ns.db.profiles.city
        if v then c.enabled = true end
        c.layers.townsfolk = v or nil
        ns.OnSettingChanged("profiles", "layers")
        if ns.UpdateProfile then ns.UpdateProfile() end
        ns.RefreshControls()
    end)
    a:Tip("Shows trainers, vendors and the rest in towns and cities, even if Townsfolk is off elsewhere.")

    ViewPinSizes(a, "townView", "in town")

    a:Header("In a capital city", ns.ToggleIcon("city"))
    a:Check("Zoom when you enter a capital", "cityView", "zoom")
    a:Tip("In a capital city the map shows the whole city, and goes back to your zoom when you leave.")
    a:Requires("cityView", "zoom")
    a:Slider("How close", 0, 16, 0.1, "cityView", "zoomX", function(v)
        if v < 0.05 then return "the whole city" end
        return ArtSize(v)
    end)
    a:Tip("0 shows the whole city.", HOW_CLOSE_TIP)
    a:Requires(nil, "mapButtons")
    a:Check("City view button on the map", nil, "cityButton")
    a:Tip("The button with your faction's crest. Turns the whole-city zoom on or off.")
    a:Requires()
    a:Note("Off: in a capital city the map keeps your own zoom.")

    ViewPinSizes(a, "cityView", "in a city")

    -- (the tools for when the town finding gets a place wrong, and where it thinks you are now)
    local b = Column(p, HALF, 0, HALF)
    b:Header("Is this a town?")
    local status = p:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    Ink(p, status)
    status:SetPoint("TOPLEFT", b:Left() + 4, b.y - 2)
    status:SetWidth(HALF - 30)
    status:SetJustifyH("LEFT")
    b.y = b.y - 40
    local ticker = CreateFrame("Frame", nil, p)
    ticker:SetScript("OnUpdate", function()
        local sub = ns.CurrentSubZone and ns.CurrentSubZone() or ""
        local inTown, why = false, "-"
        if ns.TownStatus then inTown, why = ns.TownStatus() end
        local here = inTown and "|cff4ddf4dIn town|r" or "|cffff6a4dNot a town|r"
        if ns.InCityView and ns.InCityView() then here = "|cff4ddf4dIn a capital city|r" end
        status:SetText((sub ~= "" and sub or "(no sub-zone)") .. "\n" .. here .. "  |cff9d9d9d(" .. why .. ")|r")
    end)
    b:Button("This place is a town", function() ns.MarkTown(true) end)
    b:Button("This place is not a town", function() ns.MarkTown(false) end)
    b:Button("Back to automatic", function() ns.MarkTown(nil) end)
    b:Note("Waymark counts a place as a town when it has two services close together, like an inn and a flight master. A place you mark with the buttons above wins.")
    b:Button("Forget remembered towns", function() ns.ForgetLearnedTowns() end)

    -- (which townsfolk show in a town or a capital: the Townsfolk tab's list, with its place switch)
    b:Button("Go to: Which townsfolk show here", function() ns.OpenOptionsPage("people") end)
end }

-- the header on the left; the map's border and the header's side by side on the right
-- Header & border (the settings pass, 2026-11-15; mockups\header-borders.html). It was two columns of some
-- thirty controls: the header, the map's border, the header's own border, the tooltip's and the tracker's
-- frames, one look for wherever the map was. Now: each place the map lives keeps its own look (PlaceLooks.lua),
-- picked here by the place's tab, which also puts the map there so the change is seen; a ready-made look
-- first; the few choices a player makes; the rest with the fine-tuning.
PAGES[#PAGES + 1] = { key = "header", label = "Header & border", build = function(p)
    local a = Column(p, 0, 0, CONTENT_W)
    a:Header("The look, for each place the map lives")
    a:Note("The map can look different as a window, in clear view and as your minimap. Pick one to switch the map to it and change its look.")
    if MapKinds.World() then a:Note("The world map has a frame of its own, on the World map page.") end
    do
        local tabs = {}
        local function TabLook()
            local now = MapRole()
            for _, b in ipairs(tabs) do
                local on = b.place == now
                if on then b.text:SetTextColor(1, 1, 1) else b.text:SetTextColor(1, 0.82, 0) end
                b.under:SetShown(on)
            end
        end
        local tx = a:Left() + 4
        for _, t in ipairs({ { "window", "A window" }, { "clear", "Clear view" }, { "dock", "The minimap's place" } }) do
            local b = CreateFrame("Button", nil, p)
            b.place = t[1]
            b.text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            b.text:SetText(t[2])
            b.text:SetPoint("CENTER", 0, 1)
            b:SetSize(b.text:GetStringWidth() + 24, 24)
            b:SetPoint("TOPLEFT", p, "TOPLEFT", tx, a.y)
            b.under = b:CreateTexture(nil, "ARTWORK")
            b.under:SetColorTexture(1, 0.82, 0, 0.9)
            b.under:SetPoint("BOTTOMLEFT", 6, 0)
            b.under:SetPoint("BOTTOMRIGHT", -6, 0)
            b.under:SetHeight(2)
            b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            b:SetScript("OnClick", function()
                SetMapRole(t[1])
                ns.RefreshControls()
            end)
            tabs[#tabs + 1] = b
            tx = tx + b:GetWidth() + 6
        end
        -- (the tab of the place the map is in, whoever moved it there)
        local look = CreateFrame("Frame", nil, p)
        look.Refresh = TabLook
        controls[#controls + 1] = look
        TabLook()
        a.y = a.y - 32
    end
    if ns.PlaceLookChoices then
        a:Choice("Ready-made look", nil, nil, ns.PlaceLookChoices, ns.PlaceLookNow, function(v)
            if v ~= "own" then ns.PlaceLookSet(v) end
            ns.RefreshControls()
        end)
        a:Tip("A matching header and border. It says Your own once you've changed a part yourself.")
    end

    a:Header("Header")
    -- (clear view has switches of its own over these two: its zone name shown, on mouse-over or hidden, and
    -- its border hidden, Clear view tab. There the ticks here answer for both, or a tick that is on showed
    -- nothing: the user, 2026-11-15, "feels broken".)
    local function InClear() return MapRole() == "clear" end
    local function HeaderOn()
        return ns.db.zoneName.shown and not (InClear() and ns.db.clearView.header == "hidden") and true or false
    end
    a:CheckWith("Show the header", HeaderOn, function(v)
        ns.db.zoneName.shown = v and true or false
        ns.OnSettingChanged("zoneName", "shown")
        if v and InClear() and ns.db.clearView.header == "hidden" then
            ns.db.clearView.header = "shown"
            ns.OnSettingChanged("clearView", "header")
        end
        ns.RefreshControls()
    end)
    a:Requires(HeaderOn, true)
    -- each spot keeps its own nudge (zoneName.nudges[mode] = { x, y }): the one nudge counted for all three,
    -- so a nudge made above the map threw the header off inside or below it (the user, 2026-11-15: "nudge
    -- sliders count for all dropdowns, which doesnt make sense"). The drawing code reads offsetX / offsetY
    -- as ever; a change of spot puts the old spot's away and brings out the new one's (a spot never nudged: 0).
    a:Choice("Where it sits", "zoneName", "mode", {
        { "header", "Above the map" },
        { "below", "Below the map" },
    }, function() return ns.db.zoneName.mode end, function(v)
        local z = ns.db.zoneName
        local old = z.mode == "below" and "below" or "header"
        if v == old then return end
        z.nudges = type(z.nudges) == "table" and z.nudges or {}
        z.nudges[old] = { z.offsetX or 0, z.offsetY or 0 }
        local n = z.nudges[v]
        z.mode = v
        z.offsetX, z.offsetY = n and n[1] or 0, n and n[2] or 0
        ns.OnSettingChanged("zoneName", "mode")
        ns.RefreshControls()
    end)
    a:Slider("Text size", 9, 24, 1, "zoneName", "fontSize", "%d")
    a:Check("The zone too (Sentinel Hill, Westfall)", "zoneName", "showZone")
    a:Check("The zone's level range", "zoneName", "levels")
    a:Tip("Coloured like quests: green is easy for you, red is dangerous.")
    a:Check("How much of the zone you've explored", "zoneName", "progress")
    a:Check("Coloured like the zone text", "zoneName", "pvpColors")
    a:Tip("Red, green or gold for hostile, friendly or contested land, as the game's zone text.")
    a:Advanced(true)
    -- (the fine-tuning in three small groups, for reading: the user, 2026-11-15)
    a:SubHeader("Style and border")
    StyleChoice(a, "Header style", "header", "zoneName", "style", HEADER_STYLES)
    -- (the header's own border sits with the header, not in a section of its own: the user, 2026-11-15,
    -- "Header border belongs together with header". A ready-made look sets these: by hand only with the
    -- fine-tuning.)
    a:Choice("Header border", "zoneName", "border", Trimmed({
        { "auto", "The style's own" }, { "dialog", "Classic dialog" }, { "gold", "Gold" },
        { "tooltip", "Tooltip" }, { "wood", "Wood" }, { "line", "Thin line" }, { "none", "None" },
    }, ns.db.zoneName.border))
    a:Choice("Header border colour", "zoneName", "borderColor", {
        { "natural", "As drawn" }, { "gold", "Gold" }, { "bronze", "Bronze" },
        { "silver", "Silver" }, { "dark", "Dark" }, { "class", "My class colour" },
    })
    a:Slider("Header border thickness", 0.5, 2, 0.05, "zoneName", "borderSize", "%.2fx")
    a:Slider("Header border distance", -12, 20, 1, "zoneName", "borderGap", "%d px")
    a:SubHeader("Font and width")
    a:Choice("Font", "zoneName", "font", ns.FontChoices)
    a:Tip("Morpheus is the font of the game's own zone text.", FONT_TIP)
    a:Check("As wide as the map", "zoneName", "fullWidth")
    a:Choice("Text alignment (wide)", "zoneName", "align", {
        { "CENTER", "Centre" }, { "LEFT", "Left" }, { "RIGHT", "Right" },
    })
    a:SubHeader("Nudge")
    a:Slider("Nudge left / right", -150, 150, 1, "zoneName", "offsetX", "%d px")
    -- (down far enough to sit inside the map: "Inside, at the top" is the nudge now)
    a:Slider("Nudge down / up", -150, 60, 1, "zoneName", "offsetY", "%d px")
    a:Tip("Each spot in Where it sits keeps a nudge of its own.")
    a:Advanced()
    a:Requires()

    a:Header("Border")
    local function BorderOn()
        return ns.db.border.shown and not (InClear() and ns.db.clearView.noFrame) and true or false
    end
    a:CheckWith("Show the border", BorderOn, function(v)
        ns.db.border.shown = v and true or false
        ns.OnSettingChanged("border", "shown")
        if v and InClear() and ns.db.clearView.noFrame then
            ns.db.clearView.noFrame = false
            ns.OnSettingChanged("clearView", "noFrame")
        end
        ns.RefreshControls()
    end)
    a:Tip("Off: no frame round the map at all, the game's own included. Your style is kept for when you switch it back on.")
    a:Requires(BorderOn, true)
    a:Choice("Colour", "border", "color", {
        { "natural", "As drawn" }, { "gold", "Gold" }, { "bronze", "Bronze" },
        { "silver", "Silver" }, { "dark", "Dark" }, { "class", "My class colour" },
    })
    a:Advanced(true)
    StyleChoice(a, "Border style", "border", "border", "style", Trimmed(BORDER_STYLES, ns.db.border.style))
    a:Slider("Thickness", 0.5, 2, 0.05, "border", "size", "%.2fx")
    a:Slider("Distance from the map", -12, 20, 1, "border", "gap", "%d px")
    a:Advanced()
    a:Requires()

    a:Advanced(true)
    a:Header("See-through")
    a:Slider("Border and header opacity", 0, 1, 0.05, "mapFrame", "frameAlpha", Percent)
    a:Tip("How see-through the border and header are. The map's buttons fade separately, on the Buttons tab.")
    a:Advanced()

end }

-- Tooltips & menus (2026-11-16): what is styled and is not the map's own frame. It stood at the foot of
-- Header & border, under the nudge sliders. The tracker's frame went to the Tracker tab's Border section.
PAGES[#PAGES + 1] = { key = "tipsmenus", label = "Tooltips & menus", build = function(p)
    local a = Column(p, 0, 0, CONTENT_W)
    if ns.FramesRows then ns.FramesRows(a, "tips") end
    a:Header("Menus & questions")
    a:Choice("Font", "menus", "font", ns.FontChoices)
    a:Tip("Waymark's right-click menus and the box where it asks you something. Friz Quadrata, the game's own, reads best.", FONT_TIP)
end }

PAGES[#PAGES + 1] = { key = "controls", label = "Buttons", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Map buttons")
    a:Check("Show the map's buttons", nil, "mapButtons")
    a:Tip("All of them at once: the toggle buttons, the gear, the magnifier, and the town and city view buttons. Each also has its own switch below.")
    a:Requires(nil, "mapButtons")
    a:Check("Toggle buttons", nil, "quickToggles")
    a:Tip("Small buttons on the map that switch layers on and off. Right-click one for its settings.")
    a:Check("Quick-options button (the gear)", nil, "quickButton")
    a:Tip("The most-used switches in a small panel. Right-click it for these settings.")
    -- (Search.lua, out of the Lab for 1.3: only in a build that carries it)
    if ns.RedrawSearch then
        a:Check("Search the map (the magnifier)", nil, "searchButton")
        a:Tip("Type a trainer, a service or an item a vendor sells: the map rings the closest one. Not shown while the map is docked.")
    end
    -- (the same two switches as on How it acts, In a town and In a capital city: here too, with the map's other
    -- buttons, where the user looked for them, 2026-11-15)
    a:Check("Town view button", nil, "townButton", nil, ns.ToggleIcon("town"))
    a:Tip("Beside the gear: switches all of town view on or off with one click.")
    a:Check("City view button", nil, "cityButton", nil, ns.ToggleIcon("city"))
    a:Tip("The button with your faction's crest. Turns the whole-city zoom on or off.")
    a:Requires()
    -- (asked on CurseForge, 2026-11-17: a player had patched them out of his own copy. Not under "Show the
    -- map's buttons": that switch is for ours, and these two are how a new player shuts the map)
    if MapKinds.World() then
        a:Check("Close button (the red X)", "toggles", "hideRed", true)
        a:Tip("Untick to take the red X off the map for good. The map's key still shuts it, and the header's right-click menu still opens the world map.")
    else
        a:Check("Close and grow buttons (the two red ones)", "toggles", "hideRed", true)
        a:Tip("Untick to take the two red buttons off the map for good. The map's key still shuts it, and the header's right-click menu still makes it big.")
    end
    a:Requires(function() return not ns.db.toggles.hideRed end)
    a:Slider("Their size", 0.5, 2, 0.05, "toggles", "redScale", "%.2fx")
    a:Requires()
    a:Button("Put the map's buttons back", function() ns.ResetButtonPositions() end)
    a:Tip("Press and hold any button on the map to move it; right-click while holding puts that one back.")
    if not AddonCompartmentFrame then
        a:Check("Minimap button", "minimap", "hide", true)
        a:Tip("On the game's own minimap, not on this map.", "Click: the Battlefield Map. Right-click: these settings.")
    end
    a:Header("Toggle buttons")
    a:Requires(nil, "quickToggles")
    a:Advanced(true)
    a:Choice("Look", "toggles", "style", {
        { "square", "Square" }, { "plain", "Icons only" },
    })
    a:Slider("Size", 10, 32, 1, "toggles", "size", "%d px")
    local getEdge, setEdge = ns.TogglePlaceSetting("edge")
    a:Choice("Edge", "toggles", "edge", {
        { "top", "Top (a row)" }, { "bottom", "Bottom (a row)" },
        { "left", "Left (a column)" }, { "right", "Right (a column)" },
    }, getEdge, setEdge)
    local getFrom, setFrom = ns.TogglePlaceSetting("from")
    a:Advanced(true)
    a:Choice("Starting from", "toggles", "from", ns.ToggleFromChoices, getFrom, setFrom)
    a:Choice("Side", "toggles", "side", {
        { "inside", "Inside the map" }, { "outside", "Outside the map" },
    })
    a:Advanced()
    a:Check("Fade when the mouse isn't on the map", "toggles", "fadeOut")
    a:Tip("The gear fades with them.")
    a:Advanced(true)
    a:Slider("Faded to", 0, 100, 5, "toggles", "fadeAlpha", "%d%%")
    a:Check("The close button too", "toggles", "fadeClose")
    a:Check("Remember clicks per context profile", "toggles", "saveToProfile")
    a:Tip("On: a layer you switch with a button while in a town stays that way every time you're in a town. Off: it only lasts until you leave. The same goes for combat, dungeons and battlegrounds.")
    a:Advanced()
    a:Requires()

    -- Which buttons beside Button order (two columns, level), Coordinates under both
    local l = Column(p, 0, nil, HALF, true)
    local r = Column(p, HALF, nil, HALF, true)
    -- which buttons, under where each layer comes from (t[6]; ours when none)
    local ORDER = ns.FOREVER and { "QuestieDB", "The game's own", "Other addons", "Waymark" }
        or { "QuestieDB", "Other addons", "Waymark" }
    l:Header("Which buttons")
    l:Requires(nil, "quickToggles")
    for _, source in ipairs(ORDER) do
        l:SubHeader(source == "Waymark" and "Waymark's own" or source)
        for _, t in ipairs(ns.TOGGLES) do  -- (defined further down, read when the page opens)
            if (t[6] or "Waymark") == source then
                l:CheckWith(t[4],
                    function() return ns.db.toggles.list[t[1]] end,
                    function(v)
                        ns.db.toggles.list[t[1]] = v and true or false
                        ns.OnSettingChanged("toggles", "list")
                        ns.RefreshControls()  -- (greys it in Button order)
                    end, true, t[3])
            end
        end
    end
    l:Requires()
    l:EndCard()
    r:Header("Button order")
    r:Requires(nil, "quickToggles")
    local items = {}
    for _, t in ipairs(ns.TOGGLES) do items[t[1]] = { t[4], t[3] } end
    r:OrderList("Button order", items, ns.ToggleOrder,
        function(order)
            ns.db.toggles.order = order
            ns.OnSettingChanged("toggles", "order")
        end,
        function(id) return ns.db.toggles.list[id] end, "toggles", "order")
    r:Note("Drag a row to change the order. The top row is the first button.")
    r:Button("Default order", function()
        ns.db.toggles.order = {}
        ns.OnSettingChanged("toggles", "order")
        ns.RefreshControls()
    end)
    r:Requires()
    r:EndCard()

end }

PAGES[#PAGES + 1] = { key = "clock", label = "Clock & coordinates", build = function(p)
    local c = Column(p, 0, 0, HALF)
    c:Header("Clock")
    c:Check("Show a clock on the map", "clock", "shown")
    c:Requires("clock", "shown")
    c:Choice("Look", "clock", "look", {
        { "plain", "Plain digits" }, { "head", "In the header" }, { "sun", "Moon dial" }, { "arc", "The day's arc" },
        { "stamp", "Stamp" }, { "ink", "In ink" },
    })
    c:Tip("In the header: next to the zone name. In ink: the time written out in words, to the nearest 5 minutes.", "Drag the clock to move it. Right-click it to detach it from the map, or anchor it again.")
    c:Check("24-hour time", "clock", "h24")
    c:Advanced(true)
    c:Choice("Time from", "clock", "source", { { "realm", "The realm" }, { "computer", "My computer" } })
    c:Choice("Show", "clock", "show", { { "always", "Always" }, { "hover", "With the mouse on the map" } })
    c:Slider("Size", 70, 150, 5, "clock", "size", "%d%%")
    c:Slider("Opacity", 20, 100, 5, "clock", "alpha", "%d%%")
    c:Requires(function() return ns.IsShown("clock") and (ns.db.clock.look == "sun" or ns.db.clock.look == "arc") end)
    c:Check("Hide the digits", "clock", "hideDigits")
    c:Tip("The time still shows when you hover the clock. With the digits on, drag them to move them around the clock.")
    c:Requires(function() return ns.IsShown("clock") and ns.db.clock.look == "plain" end)
    c:Choice("Font", "clock", "font", ns.FontChoices)
    c:Choice("Digit colour", "clock", "tint", { { "parchment", "Parchment" }, { "gold", "Gold" }, { "white", "White" } })
    c:Slider("Background", 0, 100, 5, "clock", "backing", "%d%%", "none")
    c:Choice("Frame", "clock", "frame", {
        { "none", "None" }, { "dialog", "Classic dialog" }, { "gold", "Gold" },
        { "tooltip", "Tooltip" }, { "line", "Thin line" },
    })
    c:Requires("clock", "shown")
    c:Button("Reset clock position", function() ns.ResetClock() end)
    c:Tip("Puts it under the minimap, detached from the map, with the digits back under the art.")
    c:Advanced()
    c:Requires()
    -- (from the Buttons tab: coordinates are something shown on the map, as the clock is. "Coordiantes belong
    -- on the map dont they?", the user 2026-11-15)
    local d = Column(p, HALF, 0, HALF)
    d:Header("Coordinates")
    d:Check("Show", "coords", "shown")
    d:Requires("coords", "shown")
    d:Advanced(true)
    d:Slider("Text size", 4, 20, 1, "coords", "size", "%d")
    local SPOTS = {
        { "TOPLEFT", "Top left" }, { "TOP", "Top middle" }, { "TOPRIGHT", "Top right" },
        { "BOTTOMLEFT", "Bottom left" }, { "BOTTOM", "Bottom middle" }, { "BOTTOMRIGHT", "Bottom right" },
    }
    d:Choice("Player: where", "coords", "where", SPOTS)
    local cursorSpots = { { "beside", "Beside the player's" } }
    for _, s in ipairs(SPOTS) do cursorSpots[#cursorSpots + 1] = s end
    d:Choice("Cursor: where", "coords", "cursorWhere", cursorSpots)
    d:Tip("Beside the player's: they move together. A spot of its own: placed and nudged apart from the player's.")
    d:Advanced(true)
    d:Color("Text colour", "coords", "color")
    d:Choice("Player: side", "coords", "side", {
        { "inside", "Inside the map" }, { "outside", "Outside the map" },
    })
    d:Choice("Cursor: side", "coords", "cursorSide", {
        { "same", "As the player's" }, { "inside", "Inside the map" }, { "outside", "Outside the map" },
    })
    d:Tip("Only for a spot of its own; beside the player's it sits on the same line.")
    d:Slider("Player: nudge left / right", -100, 100, 1, "coords", "offsetX", "%d px", "none")
    d:Slider("Player: nudge down / up", -100, 100, 1, "coords", "offsetY", "%d px", "none")
    d:Slider("Cursor: nudge left / right", -200, 200, 1, "coords", "cursorX", "%d px", "none")
    d:Tip("From its own spot, or from beside the player's.")
    d:Slider("Cursor: nudge down / up", -100, 100, 1, "coords", "cursorY", "%d px", "none")
    d:Slider("Dark backing", 0, 100, 5, "coords", "backing", "%d%%", "none")
    d:Check("Text shadow", "coords", "shadow")
    d:Check("Text outline", "coords", "outline")
    d:Tip("A dark outline round the letters: easier to read without the backing.")
    d:Advanced()
    d:Requires()
end }

-- The keys, in four groups (Keys.lua's ns.KeyGroups, as in the game's own Keybindings list): the few worth
-- having, each with a line saying what it gives; what a controller needs; the rest; and a key a layer, folded.
-- The first row is the game's own Toggle Battlefield Map: shown and set here, not ours (the settings pass,
-- 2026-11-14: the key that matters most was not on the page).
PAGES[#PAGES + 1] = { key = "keys", label = "Key bindings", build = function(p)
    local w = Column(p, 0, 0, CONTENT_W)
    w:Note("Click a button, then press the key you want. Shift, Ctrl and Alt work too. Escape cancels, right-click clears. A key that was used for something else moves here.")
    w:Note("These are the game's own key bindings, so they're also in Esc > Options > Keybindings, under Waymark.")
    for _, g in ipairs(ns.KeyGroups and ns.KeyGroups() or {}) do
        w:Header(g.title)
        if g.note then w:Note(g.note) end
        for _, k in ipairs(g) do
            w:KeyBind(k[2], k[1])
            if k[3] then w:Note(k[3], nil, nil, nil, 16) end
        end
        -- (Waymark's quest log has no key of its own: it opens on the game's quest log key, by two ticks
        -- on its own tab. Nothing on this page said so, and the user looked for it here, 2026-11-16.)
        -- (the new quest log, 2026-11-22: L opens it when its own key row is on; else the classic window's line)
        if g.title == "The keys worth having" and MapKinds.NewLog() then
            w:Note(MapKinds.TakesL()
                and ("The new quest log opens on your quest log key (L); in it, " .. MapKinds.MapKeyWords() .. " opens the world map.")
                or "The new quest log can open on your quest log key (L): a tick on the Quest log page.")
            w:Button("Go to: Quest log", function() if ns.OpenOptionsPage then ns.OpenOptionsPage("questlog") end end)
        elseif g.title == "The keys worth having" and ns.db.questlog then
            w:Note("The classic quest log needs no key of its own: it opens on your quest log key (L).")
            w:Button("Go to: Open it with the quest log key", function() ns.ShowOption("questlog", "keyL") end)
        end
    end
end }

P.UnfoundRows = UnfoundRows  -- (used by a later page file)

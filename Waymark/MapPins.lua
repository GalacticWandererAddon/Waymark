local _, ns = ...

-- Which pins show on the map: the layers, their groups, the game's own pins kept out of fights, and their
-- sizes (moved out of BattlefieldInfo.lua as it was, 2026-12-02; it loads right after that file).
local B = ns.CoreParts
local Log = B.Log

-- Whether a layer shows right now: its own setting, unless the active context
-- profile (Profiles.lua) says otherwise. Use this instead of reading .shown.
-- A layer you switch on the map (toggle button, key binding) while a profile
-- overrides it: your switch wins, until the active profile changes.
local manual, manualFor = {}, nil

local function ActiveKey()
    return ns.ActiveProfileKey and ns.ActiveProfileKey() or nil
end

function ns.IsShown(group)
    local cfg = ns.db and ns.db[group]
    if not cfg then return false end
    local profile = ns.ActiveProfile and ns.ActiveProfile()
    if profile and profile.layers and profile.layers[group] ~= nil then
        local key = ActiveKey()
        if manualFor ~= key then wipe(manual) manualFor = key end
        if manual[group] ~= nil then return manual[group] end
        return profile.layers[group]
    end
    return cfg.shown and true or false
end

-- Performance mode (Options' Performance mode page): for handhelds and older PCs. While it's on,
-- each item the player left ticked runs lighter; their own settings stay as they are, so turning
-- it off brings everything back. Items: art (painted continents), warm (map art loaded ahead),
-- detail (close-up tiles), ground (quest areas: objective spots instead), effects (time of day,
-- soft edges, clear view), ticks (the map's checks 4 a second, not 10), relief (the lie of the land:
-- off) and reliefHour (kept, its light stands still). ns.IsShown stays the
-- player's choice (the settings and toggle buttons show and switch that): it's applied where drawn
ns.PERF_ITEMS = { "art", "warm", "detail", "ground", "effects", "ticks", "relief", "reliefHour" }
function ns.Perf(item)
    local p = ns.db and ns.db.perf
    return p and p.on and p.items[item] ~= false or false
end
-- a ticker's seconds between looks, slower in performance mode
function ns.Tick(s) return ns.Perf("ticks") and math.max(s, 0.25) or s end

-- whether the active profile decides this layer right now (its label, or nil)
function ns.ProfileOverrides(group)
    local profile = ns.ActiveProfile and ns.ActiveProfile()
    if profile and profile.layers and profile.layers[group] ~= nil then
        local key = ActiveKey()
        return key and ns.PROFILE_LABELS and ns.PROFILE_LABELS[key] or "a profile"
    end
end

-- Switch a layer from the map: what you see flips, whether your own setting or
-- the active profile decides it. key: the setting ("shown" for layers).
function ns.ToggleLayer(group, key)
    local cfg = ns.db[group]
    if not cfg then return end
    local profile = ns.ActiveProfile and ns.ActiveProfile()
    -- a fight is too short a context to remember clicks in: switching a layer off mid-fight and
    -- having it back after confuses people. So there a click is plain: it's your own setting, and
    -- a rule the combat profile had for the layer goes, or the click wouldn't hold
    if key == "shown" and ActiveKey() == "combat" then
        cfg.shown = not ns.IsShown(group)
        if profile and profile.layers and profile.layers[group] ~= nil then
            profile.layers[group] = nil
            if ns.RefreshControls then ns.RefreshControls() end  -- (the profiles page)
        end
        ns.OnSettingChanged(group, key)
        return
    end
    -- toggles.saveToProfile: where the active context profile decides the layer, the click is
    -- kept in it, so the layer is that way every time you're in that context again. A layer it
    -- leaves alone is a plain click: your own setting, not one undone as you leave town
    if key == "shown" and ns.ProfileOverrides(group) and ns.db.toggles.saveToProfile then
        profile.layers[group] = not ns.IsShown(group)
        manual[group] = nil
        ns.OnSettingChanged(group, key)
        if ns.RefreshControls then ns.RefreshControls() end  -- (the profiles page)
        return
    end
    if key == "shown" and ns.ProfileOverrides(group) then
        local now = ns.IsShown(group)  -- (also starts the override list for this profile)
        manual[group] = not now
    else
        cfg[key] = not cfg[key]
    end
    ns.OnSettingChanged(group, key)
end

-- Quest givers: one switch for pick-ups and turn-ins, learned givers too. Each has its own with
-- advanced settings; read from the layers, as objectives are.
local GIVERS = { "questie", "turnins", "learned" }
function ns.QuestGiversOn()
    for _, g in ipairs(GIVERS) do
        if ns.IsShown(g) then return true end
    end
    return false
end
function ns.SetQuestGivers(on)
    for _, g in ipairs(GIVERS) do
        if ns.IsShown(g) ~= (on and true or false) then ns.ToggleLayer(g, "shown") end
    end
end

-- Objectives: one switch and a look. "questie": our objective spots in Questie's icons, where it's
-- loaded, and then the first choice. "waymark": in our own. "yours": we leave them alone, the game's
-- own markers and quest areas. db.objectiveLook: the look last picked. Worked out from the layers themselves (each still has its
-- own switch with advanced settings), so a preset or a profile can't leave it out of step.
-- Since 2026-11-07 (the user): three looks. Waymark's: our dots (quest ground), or with db.objectivePins
-- our pins (the spots); docked with dock.splitQuests both, pins on the minimap and dots on the map.
-- Questie's: the pins in Questie's icons, as set in Questie. Blizzard's ("yours"): the game's own.
-- (A "dots" look was briefly its own: it reads as Waymark's.)
local function LookLayers(look)
    if look == "questie" then return { spots = true } end
    if look == "yours" then return { objectives = true, areas = true } end
    return ns.db.objectivePins and { spots = true } or { ground = true }
end
local function Objectives() return ns.FOREVER and { "spots", "ground", "objectives", "areas" } or { "spots", "ground" } end
function ns.ObjectivesOn()
    for _, g in ipairs(Objectives()) do
        if ns.IsShown(g) then return true end
    end
    return false
end
-- (the look you picked wins where the layers agree with it: read from the spots' icons alone, a
-- switch off and on came back as Waymark's though Questie's was picked, the user)
function ns.ObjectiveLook()
    local look, questie = ns.db.objectiveLook, ns.QuestieArt()
    if look == "dots" then look = "waymark" end
    if (look == "questie" and not questie) or (look == "yours" and not ns.FOREVER) then look = nil end
    if ns.IsShown("spots") then
        if look == "questie" or look == "waymark" then return look end
        return ns.SpotsQuestieArt() and "questie" or "waymark"
    end
    if ns.IsShown("ground") then return "waymark" end
    if ns.FOREVER and (ns.IsShown("objectives") or ns.IsShown("areas")) then return "yours" end
    return look or (questie and "questie" or "waymark")
end
function ns.SetObjectives(on, look)
    look = look or ns.ObjectiveLook()
    if look == "dots" then look = "waymark" end
    ns.db.objectiveLook = look
    if (look == "questie" or look == "waymark") and (ns.db.spots.questieIcons and true or false) ~= (look == "questie") then
        ns.db.spots.questieIcons = look == "questie"
        ns.SpotIconsChanged()
        if ns.RedrawQuestie then ns.RedrawQuestie() end
    end
    for _, g in ipairs(Objectives()) do
        local want = on and LookLayers(look)[g] or false
        if ns.IsShown(g) ~= want then ns.ToggleLayer(g, "shown") end
    end
end

-- Questie's look without Questie. A player who had Questie when the objectives were switched on has the
-- pins in Questie's icons; with Questie switched off after, the pins stayed, in our own icons, the Look row
-- read "Waymark's" with its dots off and Objective icons unticked, and nothing said how to get the dots (the
-- user on a clean install, 2026-11-16: "no obvious way to turn the dots on"). So at login: Questie's look
-- with no Questie becomes Waymark's own (its dots, or its icons where those were chosen), and is remembered,
-- so the day Questie is back its look is too.
do
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function() C_Timer.After(2, function()   -- (once the layers are set up)
        local db = ns.db
        if not (db and db.spots and ns.QuestieArt) then return end
        local questie = ns.QuestieArt()
        local ok, err = pcall(function()
            if not questie and (db.objectiveLook == "questie" or (db.spots.questieIcons and ns.IsShown("spots") and not db.objectivePins)) then
                local on = ns.ObjectivesOn()
                db.spots.questieIcons = false
                ns.SetObjectives(on, "waymark")
                db.questieLookWas = true
            elseif questie and db.questieLookWas then
                db.questieLookWas = nil
                ns.SetObjectives(ns.ObjectivesOn(), "questie")
            end
        end)
        if not ok and ns.Log then ns.Log("Objectives look:", tostring(err)) end
    end) end)
end

-- Waymark's look as pins (true) or dots
function ns.SetObjectivePins(v)
    ns.db.objectivePins = v and true or false
    if ns.ObjectivesOn() and ns.ObjectiveLook() == "waymark" then ns.SetObjectives(true, "waymark") end
end

-- what a toggle shows: the layer as you see it now
function ns.LayerOn(group, key)
    if key == "shown" then return ns.IsShown(group) end
    return ns.db[group] and ns.db[group][key] and true or false
end

-- A map's size in yards (width east-west, height north-south), from the game's
-- world positions of its corners; cached per map
local mapYards = {}
function ns.MapYards(mapID)
    if mapYards[mapID] then return mapYards[mapID][1], mapYards[mapID][2] end
    if not (mapID and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok1, c1, a = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(0, 0))
    local ok2, c2, b = pcall(C_Map.GetWorldPosFromMapPos, mapID, CreateVector2D(1, 1))
    if not (ok1 and ok2 and a and b and c1 == c2) then return end
    local ax, ay = a:GetXY()
    local bx, by = b:GetXY()
    local w, h = math.abs(ay - by), math.abs(ax - bx)
    if w == 0 or h == 0 then return end
    mapYards[mapID] = { w, h }
    return w, h
end

-- Everything redraws: after a profile switch, or when unsure what changed
-- (also what a context profile can switch that isn't a pin layer: the tracker,
-- close-up detail, unexplored areas, the header; and learned givers and dungeon
-- entrances. A profile starting or ending, or a setup loaded, calls this.)
function ns.RedrawAll()
    for _, fn in ipairs({ "RedrawQuestie", "RedrawRares", "RedrawTownsfolk", "RedrawWaypoints",
                          "RedrawGather", "RedrawTransports", "RedrawFishing", "UpdateCoords", "UpdateClock", "UpdateMapHour", "UpdateLine", "RedrawLearned",
                          "RedrawDungeonEntrances", "UpdateDetail", "UpdateZoneName" }) do
        if ns[fn] then pcall(ns[fn]) end
    end
    if ns.UpdateTracker then pcall(ns.UpdateTracker, true) end
    if ns.UpdateExplore then pcall(ns.UpdateExplore, true) end
    if ns.UpdateZoneArt then pcall(ns.UpdateZoneArt) end  -- (the fog on the continent too)
    if ns.ApplyGroups then pcall(ns.ApplyGroups) end
end

-- This client's map canvas has no EnumerateAllPins, so walk the pools directly
local function EachPin(map, fn)
    for template, pool in pairs(map.pinPools or {}) do
        for pin in pool:EnumerateActive() do fn(pin, template) end
    end
end
ns.EachPin = EachPin

-- The level of the map's buttons (the X, the big map arrow, the gear, town / city /
-- dock, the toggles, coordinates, Map only): above everything laid over the map
-- area, the dungeon map and the cave view (area + 5000 and their layers, Dungeon.lua
-- / Cave.lua), the hover label (+5500, Explore) and an inside header (+5600, ZoneName)
function ns.ButtonLevel(map)
    local area = map.ScrollContainer or map
    return math.min(math.max((map.BorderFrame or map):GetFrameLevel() + 10, area:GetFrameLevel() + 5700), 9700)
end

-- Frame levels of the map's own layers, for things we draw on the canvas that
-- aren't pins (detail tiles, the line). The explored-area art is a pin around
-- level 2000, above the base map, so anything drawn under it is hidden where
-- the zone is explored. Returns the explored-art level and the highest pin level.
local levelCache = { t = 0 }
function ns.CanvasLevels(map)
    -- walking every pin is cheap once, not ten times a second: reuse for 1 s
    local now, mapID = GetTime(), map:GetMapID()
    if now - levelCache.t < 1 and levelCache.mapID == mapID then
        return levelCache.explore, levelCache.top, levelCache.bottom
    end
    local explore, top, bottom = nil, 0, nil
    local others = {}
    EachPin(map, function(pin, template)
        local lvl = pin:GetFrameLevel()
        if template == "MapExplorationPinTemplate" then
            explore = math.max(explore or 0, lvl)
        else
            others[#others + 1] = lvl
        end
        if lvl > top then top = lvl end
    end)
    -- bottom: the lowest pin above the explored art (the ones under it are hidden by it)
    for _, lvl in ipairs(others) do
        if lvl > (explore or 0) then bottom = math.min(bottom or lvl, lvl) end
    end
    -- (the lowest seen, not the lowest now: a layer switched off or redrawing left the art
    -- levels free to move, and a masked layer moved to a new level blinks)
    if bottom and (not levelCache.floor or bottom < levelCache.floor) then levelCache.floor = bottom end
    bottom = levelCache.floor
    levelCache.t, levelCache.mapID, levelCache.explore, levelCache.top, levelCache.bottom = now, mapID, explore, top, bottom
    return explore, top, bottom
end

-- A level for something we draw over the map art (unexplored areas, detail
-- tiles, the day tint): `above` levels over the explored-area art, but always
-- under every pin, whatever levels this client gives them
-- The map's art layers by name, lowest first: ns.ArtLevel(map, "ground"). All sit above the explored-area
-- art and under every pin. Same number: no order promised between them.
--   fog     the unexplored pieces (Explore.lua)
--   ground  what the land is: the close-up tiles, the steep-ground print, the map's wear
--   wash    a see-through sheet over the ground: the Fisherman's wash, the land's light
--   flash   the discovery flash, the hour's lamp
--   ink     the player's own ink
--   marks   places printed or pencilled on the map: landmark signs, told rings, stains (the Lab)
ns.ART_LEVELS = { fog = 0, ground = 1, wash = 2, flash = 3, ink = 4, marks = 5 }

function ns.ArtLevel(map, above)
    if type(above) == "string" then above = ns.ART_LEVELS[above] or 0 end
    local explore, _, bottom = ns.CanvasLevels(map)
    local want = (explore or (map:GetCanvas():GetFrameLevel() + 1997)) + (above or 0)
    if bottom and want > bottom - 1 then
        want = math.max(1, bottom - 4 + (above or 0))
    end
    return want
end

-- Pin groups ------------------------------------------------------------

local TEMPLATE_GROUPS = {
    BFIQuestiePinTemplate   = "questie",
    QuestPinTemplate        = "objectives",
    QuestBlobPinTemplate    = "areas",
    BFIQuestPOIPinTemplate  = "objectives",  -- (ours since 2026-11-10: QuestPOI.lua)
    BFIQuestBlobPinTemplate = "areas",
    GroupMembersPinTemplate = "party",
    BFIWaypointPinTemplate  = "waypoints",
    BFIRarePinTemplate      = "rares",
    BFITownsfolkPinTemplate = "townsfolk",
    BFIGatherPinTemplate    = "gather",
    BFILearnedPinTemplate   = "learned",
    BFIDungeonPinTemplate   = "dungeons",
}

local function GroupOf(pin, template)
    return pin.bfiGroup or TEMPLATE_GROUPS[template]
end
ns.PinGroupOf = GroupOf  -- (for /bfi check)

-- Blizzard pins can show themselves or reset their alpha, so this is reapplied
-- after provider refreshes and once a second while the map is open
-- Pins in areas you haven't explored can be hidden: quest pins and the rest
-- (townsfolk, rares, nodes...) each by their own setting (explore.hideQuests /
-- hideOthers; Explore.lua knows which areas you've found)
local QUEST_PIN_GROUPS = { questie = true, turnins = true, spots = true, objectives = true, learned = true }
local OTHER_PIN_GROUPS = { townsfolk = true, rares = true, gather = true, waypoints = true, dungeons = true }

local function HiddenUnexplored(pin, group, mapID)
    local e = ns.db.explore
    local quest = QUEST_PIN_GROUPS[group]
    if not ((quest and e.hideQuests) or (OTHER_PIN_GROUPS[group] and e.hideOthers)) then return false end
    local x, y = pin.normalizedX, pin.normalizedY
    return x and ns.IsUnexploredAt and ns.IsUnexploredAt(mapID, x, y) or false
end

-- quest pins (ours and the game's) sitting in a neighbouring zone's part
-- of the map art (outside.hideQuests; Explore.lua asks the continent map)
local function HiddenOutside(pin, group, mapID)
    if not (ns.db.outside.hideQuests and QUEST_PIN_GROUPS[group]) then return false end
    local x, y = pin.normalizedX, pin.normalizedY
    return x and ns.IsOutsideZone and ns.IsOutsideZone(mapID, x, y) or false
end

-- objective pins of quests you don't track (outside.trackedOnly; tracked: the
-- set from ns.TrackedQuests, made once per pass)
local function HiddenUntracked(pin, group, tracked)
    if not tracked then return false end
    local id
    if group == "spots" then id = pin.questId
    elseif group == "objectives" then id = pin.questID end
    return id ~= nil and not tracked[id]
end

-- A pin layer's opacity: its own, times every pin's (pins.alpha)
function ns.PinAlpha(group)
    local cfg = ns.db[group]
    return (cfg and cfg.alpha or 1) * (ns.db.pins.alpha or 1)
end

-- The border, header and buttons' opacity (mapFrame.frameAlpha)
function ns.FrameAlpha()
    return ns.db and ns.db.mapFrame.frameAlpha or 1
end

-- The map border's style as drawn: "none" while the border is switched off
-- (or clear view hides it)
-- own: the map border as set, clear view or not (the tracker and quest window
-- "same as the map's" take it so: clear view hides only the map's own)
function ns.MapBorderStyle(own)
    local b = ns.db.border
    if not own and ns.ClearViewHidesFrame and ns.ClearViewHidesFrame() then return "none" end
    if not own and ns.SoftEdgesOn and ns.SoftEdgesOn() then return "none" end
    return b.shown == false and "none" or b.style
end

-- quest ground's "pins" look: the objective spot pins stand in for the ground
function ns.SpotsAsGround()
    local g = ns.db and ns.db.ground
    return g and (g.look == "pins" or ns.Perf("ground")) and ns.IsShown("ground") or false
end
-- Docked with dock.splitQuests: one of the two faces each, spots on the minimap, ground on the
-- map (the big map counts as the map). Only with both to choose from; "pins" ground is the spots.
function ns.DockSplit()
    return ns.db.dock.splitQuests and ns.Docked and ns.Docked() and ns.IsShown("ground")
        and ns.db.ground.look ~= "pins" or false
end
function ns.SplitHides(layer)
    if not ns.DockSplit() then return false end
    local minimap = ns.DockMinimapFace() and not ns.DockBigMovable()
    if layer == "ground" then return minimap end
    return not minimap
end

-- (building: the pins made for this map, the face aside: ApplyGroups shows them per face.
-- Left out here, the map face's spots were never made and the minimap had none.)
local function PinsShown(group, building)
    -- (the Lab: the real minimap lies over the map and draws you and your group itself)
    if group == "party" and ns.MinimapDrawsYou and ns.MinimapDrawsYou() then return false end
    if group == "spots" and ns.SpotsAsGround() then return true end
    if group == "spots" and not building and ns.SplitHides("spots") then return false end
    -- (the game's blue quest areas: a mesh over a map this small. On the big map they stay)
    if group == "areas" and ns.Docked and ns.Docked() and not (ns.MapIsBig and ns.MapIsBig()) then return false end
    return ns.IsShown(group)
end

-- Quest ground draws on the zone's map, which a cave's view or map covers: in a cave its objective
-- spot pins stand in, whatever its look (the "pins" look already is them)
local function GroundInCave(group)
    return group == "spots" and ns.IsShown("ground")
end

-- One pin per quest: what our givers and turn-ins show on this map (ours), and the learned
-- turn-ins (handIn). The game's "?" for a finished quest stands where ours does, and
-- learned's "All I've learned" can repeat a giver. Nil with neither of those layers on.
local function ShownQuests(map, mapID)
    if not (ns.IsShown("objectives") or ns.IsShown("learned")) then return nil end
    local ours, handIn = {}, {}
    EachPin(map, function(pin, template)
        local group = GroupOf(pin, template)
        if (group == "questie" or group == "turnins") and PinsShown(group)
            and not HiddenUnexplored(pin, group, mapID) and not HiddenOutside(pin, group, mapID) then
            for _, id in ipairs(pin.icon and pin.icon.quests or { pin.questId }) do ours[id] = true end
        elseif group == "learned" and PinsShown(group) and pin.info then
            for _, id in ipairs(pin.info.turnins) do handIn[id] = true end
        end
    end)
    return ours, handIn
end

local function HiddenDouble(pin, group, ours, handIn)
    if not ours then return false end
    if group == "objectives" then
        return pin.questID ~= nil and (ours[pin.questID] or handIn[pin.questID]) or false
    elseif group == "learned" and pin.info then
        for _, list in ipairs({ pin.info.available, pin.info.turnins }) do
            for _, id in ipairs(list) do
                if not ours[id] then return false end
            end
        end
        return true
    end
    return false
end

function ns.ApplyGroups()
    local map = BattlefieldMapFrame
    if not map or not ns.db then return end
    if ns.DockQuestiePins then ns.DockQuestiePins() end
    if ns.QuestGroundFace then ns.QuestGroundFace() end
    -- (the game's objectives and quest areas both draw nothing with this off, whatever
    -- our toggles say, and a new character has it off. It's only ever turned on here.)
    if ns.FOREVER and (ns.IsShown("objectives") or ns.IsShown("areas")) and not GetCVarBool("questPOI")
        and not (ns.QuestieKeepsObjectivesOff and ns.QuestieKeepsObjectivesOff()) then
        SetCVar("questPOI", "1")
    end
    local mapID = map:GetMapID()
    local tracked = ns.db.outside.trackedOnly and ns.TrackedQuests and ns.TrackedQuests() or nil
    local ours, handIn = ShownQuests(map, mapID)
    EachPin(map, function(pin, template)
        local group = GroupOf(pin, template)
        local cfg = group and ns.db[group]
        if cfg then
            local cave = ns.MapCaves and ns.MapCaves[mapID] and GroundInCave(group)
            pin:SetShown((PinsShown(group) or cave) and not HiddenUnexplored(pin, group, mapID)
                and not HiddenOutside(pin, group, mapID) and not HiddenUntracked(pin, group, tracked)
                and not HiddenDouble(pin, group, ours, handIn)
                -- (the Lab's By sight: smoke, a figure and a letter stand in for the quest givers' pins)
                and not (ns.BySightHides and ns.BySightHides(group, pin)))
            -- our pins add their own dimming (party objectives) on top of the group alpha
            if template == "BFIQuestiePinTemplate" then
                pin:ApplyCurrentAlpha()
            else
                pin:SetAlpha(ns.PinAlpha(group))
            end
        end
    end)
end

-- A pin layer's size right now (group: its settings group; own: its size
-- setting). In town view it's the layer's town size (townView.sizes[group]),
-- or its own times townView.pinScale where that isn't set. On a map scaled
-- down below pins.minMapScale, pins keep the size they'd have at that scale,
-- so they stay readable.
-- (view: "townView" or "cityView", the same for a capital in city view)
-- The place's one slider (pinScale, "Pin size in towns") is on top of every pin there, always. It used to
-- skip a layer with a size of its own there (view.sizes), so "All pins" did not move all pins: "the sliders
-- for pinsize are confusing", the user 2026-11-15. The sizes of their own stay as data (the presets' look in
-- towns, and what a layer's own Size slider moves while you stand in one); their fourteen sliders are gone.
function ns.TownPinSize(group, view)
    local t = ns.db[view or "townView"]
    local all = t.pinScale or 1
    -- (in town and city view the turn-ins are the givers' size: one slider for both, the user 2026-11-08)
    if group == "turnins" then
        return (t.sizes.questie or (ns.db.turnins and ns.db.turnins.scale or 1)) * all
    end
    return (t.sizes[group] or (ns.db[group] and ns.db[group].scale or 1)) * all
end

-- (objective pins and dots: one size everywhere, the Quests page's; town view's own row for them didn't move
-- the dots and read as broken, the user 2026-11-08 by the Relay: decoupled)
local NOT_IN_TOWN = { spots = true, ground = true }
ns.PIN_NOT_IN_TOWN = NOT_IN_TOWN

function ns.PinScale(group, own)
    local s = own or 1
    if NOT_IN_TOWN[group] then
        -- (as on the map)
    elseif ns.InCityView and ns.InCityView() then
        s = ns.TownPinSize(group, "cityView")
    elseif ns.InTownView and ns.InTownView() then
        s = ns.TownPinSize(group)
    end
    local map = BattlefieldMapFrame
    local floor = ns.db.pins.minMapScale or 0
    if map and floor > 0 then
        -- (the slider's scale: Waymark's size isn't a shrunken map)
        local scale = map:GetEffectiveScale() / UIParent:GetEffectiveScale() / ns.AddonScale()
        -- (pins.sizeAll: the settings' "Size of all pins" has been moved, 2026-11-15. The number is then the
        -- size of every pin, below the map's scale too. Without it, the old floor: never smaller than the
        -- map's scale makes them, so nobody's pins change until they touch the slider.)
        if scale > 0 then s = s * (ns.db.pins.sizeAll and floor / scale or math.max(1, floor / scale)) end
    end
    return s
end

-- Objective size goes through the map's own pin scale (0.6 on this map), so
-- Blizzard keeps positions right. Pins without scaling limits, like the quest
-- area overlay, ignore it.
function ns.ApplyScales(group)
    local map = BattlefieldMapFrame
    if not map or not ns.db then return end
    if group == "objectives" and ns.basePinScale then
        local s = ns.basePinScale * ns.PinScale("objectives", ns.db.objectives.scale)
        -- SetGlobalPinScale may rely on EnumerateAllPins, which this client lacks;
        -- the field is what pins read, and we rescale them ourselves below
        if not (map.SetGlobalPinScale and pcall(map.SetGlobalPinScale, map, s)) then
            map.globalPinScale = s
        end
    end
    EachPin(map, function(pin)
        if pin.ApplyCurrentScale then pin:ApplyCurrentScale() end
    end)
end

-- Blizzard's quest pins set right-click pass-through when placed, which the game
-- blocks in combat once our code is on the path (see ns.SafePassthrough). So in
-- combat a refresh waits for combat to end; on a map change the old pins go now.
local deferred = {}
local regenFrame = CreateFrame("Frame")
regenFrame:RegisterEvent("PLAYER_REGEN_ENABLED")
regenFrame:SetScript("OnEvent", function()
    for provider in pairs(deferred) do
        deferred[provider] = nil
        pcall(provider.RefreshAllData, provider)
    end
end)

-- Tags every pin a provider creates so it can be handled as a group
local function TrackPins(map, provider, group)
    local orig = provider.RefreshAllData
    provider.RefreshAllData = function(self, ...)
        if InCombatLockdown() then
            if self.bfiDrawnMap ~= map:GetMapID() and self.RemoveAllData then
                pcall(self.RemoveAllData, self)
            end
            deferred[self] = true
            if ns.Trail then ns.Trail("in a fight, held: " .. tostring(group)) end
            return
        end
        self.bfiDrawnMap = map:GetMapID()
        local before = {}
        pcall(EachPin, map, function(pin) before[pin] = true end)
        orig(self, ...)
        pcall(EachPin, map, function(pin)
            if not before[pin] then pin.bfiGroup = group end
        end)
        pcall(ns.ApplyGroups)
    end
end

-- The game's other pins set themselves up the same way, each one blocked in a fight: rares and
-- points of interest appear mid-fight (a friend's 1.2.2: SetPropagateMouseClicks and
-- SetPassThroughButtons, from AcquirePin). Same wait for those that place pins as things change.
-- Not the flags, the corpse, or the group's and the art's own pins, wanted at once and made once.
local WAIT_IN_COMBAT = { "VignetteDataProviderMixin", "AreaPOIDataProviderMixin", "AreaPOIEventDataProviderMixin",
    "GossipDataProviderMixin", "FlightPointDataProviderMixin", "PetTamerDataProviderMixin", "DigSiteDataProviderMixin",
    "DungeonEntranceDataProviderMixin", "MapLinkDataProviderMixin", "SelectableGraveyardDataProviderMixin",
    "EncounterJournalDataProviderMixin", "QuestOfferDataProviderMixin" }
local function GamePinsWait(map)
    local base = MapCanvasDataProviderMixin and MapCanvasDataProviderMixin.RefreshAllData
    local wait = {}
    for _, name in ipairs(WAIT_IN_COMBAT) do
        local mixin = _G[name]
        if mixin and mixin.RefreshAllData and mixin.RefreshAllData ~= base then wait[mixin.RefreshAllData] = name end
    end
    for provider in pairs(map.dataProviders or {}) do
        local orig = provider.RefreshAllData
        local name = wait[orig]
        if name then
            provider.bfiDrawnMap = map:GetMapID()  -- (what's on the map now is this map's)
            provider.RefreshAllData = function(self, ...)
                if InCombatLockdown() then
                    if self.bfiDrawnMap ~= map:GetMapID() and self.RemoveAllData then
                        pcall(self.RemoveAllData, self)
                    end
                    deferred[self] = true
                    if ns.Trail then ns.Trail("in a fight, held: " .. name) end
                    return
                end
                self.bfiDrawnMap = map:GetMapID()
                -- (the place icons, laid again: under our painted continent they step aside, ZoneArt.lua)
                if name == "AreaPOIDataProviderMixin" or name == "AreaPOIEventDataProviderMixin" then
                    orig(self, ...)
                    if ns.ZoneArtPlaces then ns.Safe("ZoneArt places", ns.ZoneArtPlaces) end
                    return
                end
                return orig(self, ...)
            end
        end
    end
end

-- The corpse's tombstone is only looked for as the map opens or changes: fine for the world map,
-- but ours stays open, so dying and releasing drew nothing. So it's looked for at those moments too.
local function CorpseFollows(map)
    local mixin = DeathMapDataProviderMixin
    local provider
    for p in pairs(mixin and map.dataProviders or {}) do
        if p.RefreshAllData == mixin.RefreshAllData then provider = p end
    end
    if not provider then return end
    local function Look()
        if InCombatLockdown() then
            deferred[provider] = true
            return
        end
        pcall(provider.RefreshAllData, provider)
    end
    -- the game knows where the corpse lies on the map shown, and whether a tombstone is drawn
    local function State()
        local id = map:GetMapID()
        local pos = id and C_DeathInfo and C_DeathInfo.GetCorpseMapPosition and C_DeathInfo.GetCorpseMapPosition(id)
        local pins = 0
        if map.EnumeratePinsByTemplate then
            for _ in map:EnumeratePinsByTemplate("CorpsePinTemplate") do pins = pins + 1 end
        end
        return pos ~= nil, pins
    end
    local function Note(why)
        if not ns.PlayNote then return end
        local known, pins = State()
        ns.PlayNote("corpse", known and "place known" or "no place", pins .. " tombstone", why,
            tostring(map:GetMapID()) .. (map:IsShown() and "" or " map hidden"))
    end
    -- A ghost, 6 Dec: the tombstone was missing a while after a release and came by itself later, so the game
    -- learned the place after both looks above. While a ghost, every few seconds: a place known with no
    -- tombstone drawn looks again. One question to the game each time, only while a ghost with the map up.
    local ticker
    local function Watch()
        if not UnitIsGhost("player") then
            if ticker then ticker:Cancel() ticker = nil end
            return
        end
        if not map:IsShown() or InCombatLockdown() then return end
        local known, pins = State()
        if known and pins == 0 then
            Look()
            Note("late: looked again")
        end
    end
    local function StartWatch()
        if ticker or not UnitIsGhost("player") then return end
        ticker = C_Timer.NewTicker(3, function() pcall(Watch) end)
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("PLAYER_DEAD")
    f:RegisterEvent("PLAYER_ALIVE")   -- (released: a ghost, the corpse has a place)
    f:RegisterEvent("PLAYER_UNGHOST")
    f:SetScript("OnEvent", function(_, event)
        Look()
        Note(event)
        C_Timer.After(1, function()  -- (in case the game knows the place a moment later)
            Look()
            Note(event .. " +1 s")
            StartWatch()
        end)
    end)
    StartWatch()  -- (a /reload as a ghost)
end

local function AddProvider(map, mixin, label, group)
    if not mixin then
        Log(label, "provider not found, skipping")
        return
    end
    local provider = CreateFromMixins(mixin)
    if group then TrackPins(map, provider, group) end
    if group == "areas" then ns.questAreas = provider end  -- (QuestGround thins its border as you zoom)
    local ok, err = pcall(map.AddDataProvider, map, provider)
    if not ok then
        -- half set up (Classic Era's quest provider): it would error on every map change
        if not ns.FOREVER then pcall(map.RemoveDataProvider, map, provider) end
        Log(label, "failed:", err)
        return nil
    end
    return provider
end

-- (for BattlefieldInfo.lua's Setup and Debug, and the files after this one)
B.EachPin = EachPin
B.GroundInCave = GroundInCave
B.PinsShown = PinsShown
B.AddProvider = AddProvider
B.CorpseFollows = CorpseFollows
B.GamePinsWait = GamePinsWait

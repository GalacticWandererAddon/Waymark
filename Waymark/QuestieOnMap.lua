local _, ns = ...

-- Quest givers, turn-ins and spots drawn on the map from QuestieDB (moved out of BattlefieldInfo.lua as it
-- was, 2026-12-02; it loads after MapPins.lua).
local B = ns.CoreParts
local Log, GroundInCave, PinsShown = B.Log, B.GroundInCave, B.PinsShown

-- Quests ------------------------------------------------------------------

-- Quest givers, turn-ins and objective spots on this map, from QuestieDB
-- (QuestData.lua), only the layers that are switched on
-- the zones on a continent and where each sits on it: { mapID, left, right,
-- top, bottom } (0..1 of the continent), cached
local zoneRects = {}
local function ZonesOn(mapID)
    local list = zoneRects[mapID]
    if list then return list end
    list = {}
    local T = Enum and Enum.UIMapType
    if T and C_Map.GetMapChildrenInfo and C_Map.GetMapRectOnMap then
        local ok, children = pcall(C_Map.GetMapChildrenInfo, mapID, T.Zone)
        for _, info in ipairs(ok and children or {}) do
            local ok2, l, r, t, b = pcall(C_Map.GetMapRectOnMap, info.mapID, mapID)
            if ok2 and l and r > l and b > t then list[#list + 1] = { info.mapID, l, r, t, b } end
        end
    end
    zoneRects[mapID] = list
    return list
end

local function IsContinent(mapID)
    local info = C_Map.GetMapInfo(mapID)
    return info and Enum and Enum.UIMapType and info.mapType == Enum.UIMapType.Continent or false
end

-- On a continent you browse to (Browse.lua): every zone's quest givers, moved
-- to where the zone sits on it (browse.continentGivers). Turn-ins and spots
-- stay on the zone maps, and so do low-level (grey) givers: with them Kalimdor had 1156
-- pins and the game stopped our scripts. Zones not built yet are built for at most
-- GIVERS_BUDGET ms a frame (all at once was a 50 ms hitch on Kalimdor's first open): returns
-- out, or true as its second answer while some are still to come, and nothing is drawn yet.
local GIVERS_BUDGET = 5
local function ContinentGivers(mapID, out)
    if not (ns.db.browse.continentGivers and ns.IsShown("questie")) then return out end
    local t0 = debugprofilestop()
    for _, z in ipairs(ZonesOn(mapID)) do
        if ns.QuestIconsKept and not ns.QuestIconsKept(z[1]) then
            if debugprofilestop() - t0 > GIVERS_BUDGET then return out, true end
            ns.QuestIcons(z[1])
        end
    end
    for _, z in ipairs(ZonesOn(mapID)) do
        local id, l, r, t, b = z[1], z[2], z[3], z[4], z[5]
        for _, icon in ipairs(ns.QuestIcons(id)) do
            if icon.group == "questie" and not icon.trivial then
                local c = {}
                for k, v in pairs(icon) do c[k] = v end
                c.x = (l + icon.x / 100 * (r - l)) * 100
                c.y = (t + icon.y / 100 * (b - t)) * 100
                out[#out + 1] = c
            end
        end
    end
    return out
end

-- the quest pins shown on a zone (Cave.lua: the zone's pins in a minimap-style cave)
function ns.QuestIconsShown(mapID, inCave)
    local out = {}
    if not ns.QuestIcons then return out end
    for _, icon in ipairs(ns.QuestIcons(mapID)) do
        if (PinsShown(icon.group, true) or (inCave and GroundInCave(icon.group))) and not icon.thinned then
            out[#out + 1] = icon
        end
    end
    return out
end

-- A cave's own map (OpenMap's caves, ns.MapCaves: Jangolode Mine...): the quest data is the
-- zone's, so its pins inside the cave, moved to where the cave lies on the zone
local function CaveIcons(mapID, out)
    if not (ns.MapCaves and ns.MapCaves[mapID] and C_Map.GetMapRectOnMap and Enum and Enum.UIMapType) then return end
    local zone = MapUtil and MapUtil.GetMapParentInfo and MapUtil.GetMapParentInfo(mapID, Enum.UIMapType.Zone, true)
    if not zone then return end
    local ok, l, r, t, b = pcall(C_Map.GetMapRectOnMap, mapID, zone.mapID)
    if not (ok and l and r > l and b > t) then return end
    -- (objective spots only of the quests the log files under the cave's name, when it files
    -- any there: the ones above ground over the cave stay off it; the user, 2026-11-03)
    local only = ns.QuestsUnder and ns.QuestsUnder(ns.MapCaves[mapID][1])
    for _, icon in ipairs(ns.QuestIconsShown(zone.mapID, true)) do
        local x, y = (icon.x / 100 - l) / (r - l), (icon.y / 100 - t) / (b - t)
        if x >= 0 and x <= 1 and y >= 0 and y <= 1 and not (only and icon.group == "spots" and not only[icon.id]) then
            local c = {}
            for k, v in pairs(icon) do c[k] = v end
            c.x, c.y = x * 100, y * 100
            out[#out + 1] = c
        end
    end
    return out
end

local function GetQuestieIcons(mapID)
    local out = {}
    if not ns.QuestIcons then return out end
    if IsContinent(mapID) then return ContinentGivers(mapID, out) end
    if CaveIcons(mapID, out) then return out end
    return ns.QuestIconsShown(mapID)
end

BFIQuestieProviderMixin = CreateFromMixins(MapCanvasDataProviderMixin)

function BFIQuestieProviderMixin:RemoveAllData()
    local map = self:GetMap()
    pcall(map.RemoveAllPinsByTemplate, map, "BFIQuestiePinTemplate")
end

-- Blizzard-initiated refreshes only mark our pins as stale;
-- the ticker in SetupQuestie does the actual drawing.
function BFIQuestieProviderMixin:RefreshAllData()
    self:RemoveAllData()
    self.dirty = true
end

function BFIQuestieProviderMixin:OnMapChanged()
    self:RefreshAllData()
end

local function DrawPins(provider)
    local map = provider:GetMap()
    if not provider.ready or not map:IsShown() then
        provider.dirty = true
        return
    end
    local mapID = map:GetMapID()
    if not mapID then return end

    local t0 = debugprofilestop()  -- (the pieces timed for /bfi check's frame cost)
    local icons, more = GetQuestieIcons(mapID)
    provider.more = more   -- (the ticker comes back next frame)
    ns.CostAdd("Pins icons", t0)
    if more then return end   -- (one draw once all are built, not every pin again each frame)
    t0 = debugprofilestop()
    provider:RemoveAllData()
    ns.CostAdd("Pins remove", t0)
    t0 = debugprofilestop()

    -- hidden groups are already filtered out in GetQuestieIcons
    local okCount, failCount, firstErr, firstName = 0, 0, nil, nil
    for _, icon in ipairs(icons) do
        local ok, err = pcall(map.AcquirePin, map, "BFIQuestiePinTemplate", icon)
        if ok then
            okCount = okCount + 1
        else
            failCount = failCount + 1
            if not firstErr then
                firstErr = err
                firstName = tostring(icon.name) .. " (quest " .. tostring(icon.id) .. ")"
            end
        end
    end
    ns.CostAdd("Pins acquire " .. (okCount >= 100 and "100+" or okCount >= 30 and "30-99" or "<30"), t0)
    -- (a quest hovered in the tracker: its new spots glow too)
    if ns.TrackerRefreshGlow then ns.TrackerRefreshGlow() end

    if failCount > 0 then
        provider.dirty = true
        provider.failStreak = (provider.failStreak or 0) + 1
        -- a single early failure is retried automatically; only report repeated ones
        if provider.failStreak == 3 then
            Log(string.format("Pins keep failing: %d ok, %d failed (map %s). First: %s -> %s",
                okCount, failCount, tostring(mapID), firstName, tostring(firstErr)))
        end
    else
        provider.failStreak = 0
    end
end

local function SetupQuestie(map)
    local ticker, elapsed, lastSig = ns.TimedFrame("Pins tick"), 0, nil
    local lastLook
    local provider

    if not (ns.QuestSource and ns.QuestSource()) then
        Log("No quest data (Waymark's or QuestieDB): no quest givers, turn-ins or objective spots")
    else
        provider = CreateFromMixins(BFIQuestieProviderMixin)
        local ok, err = pcall(map.AddDataProvider, map, provider)
        if not ok then
            Log("Quest provider failed:", err)
            provider = nil
        else
            -- lets the options force a redraw on the next frame
            function ns.RedrawQuestie()
                if ns.BumpQuests then ns.BumpQuests() end
                provider.dirty = true
                elapsed = 1
            end
        end
    end

    -- also drives ApplyGroups, so it runs even without QuestieDB
    ticker:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < (provider and provider.more and 0 or 1) or not map:IsVisible() then return end
        elapsed = 0

        if provider then
            provider.ready = true
            local mapID = map:GetMapID()
            if mapID then
                -- (a Questie theme changed: the spots follow it, no reload)
                local look = ns.QuestieLookSig()
                if lastLook and look ~= lastLook then ns.RedrawQuestie() end
                lastLook = look
                -- QuestData's version changes with the quest log, level, skills...
                -- (player level too, so difficulty colors follow level-ups)
                local sig = table.concat({ mapID, UnitLevel("player"), ns.QuestVersion() }, ":")
                if provider.dirty or provider.more then
                    provider.dirty, provider.more = false, false
                    lastSig = nil
                end
                if sig ~= lastSig then
                    lastSig = sig
                    local t0 = debugprofilestop()
                    local ok2, err2 = pcall(DrawPins, provider)
                    ns.CostAdd("Pins draw", t0)
                    if not ok2 then Log("Quest pin draw error:", err2) end
                end
            end
        end

        local t0 = debugprofilestop()
        local ok3, err3 = pcall(ns.ApplyGroups)
        ns.CostAdd("Pins groups", t0)
        if not ok3 and not ns.groupErrorShown then
            ns.groupErrorShown = true
            Log("visibility error:", err3)
        end
    end)
end

-- (for BattlefieldInfo.lua's Setup and Debug, and the files after this one)
B.SetupQuestie = SetupQuestie

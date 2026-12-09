local _, ns = ...

-- The map's size and Waymark's own size (ns.AddonScale, ns.AddonWindow), and the map's resize grip
-- (moved out of BattlefieldInfo.lua as it was, 2026-12-02; it loads right after MapPins.lua).
local B = ns.CoreParts

-- Resize ----------------------------------------------------------------

-- Waymark's size: every frame of ours bigger or smaller together, without the
-- game's UI scale. The map's scale is ns.db.scale times this; our windows on
-- UIParent register with ns.AddonWindow; things kept "the same size on screen"
-- on the map use ns.AddonScale() / the map's scale. Pins stay in step with the map.
ns.MIN_ADDON_SCALE, ns.MAX_ADDON_SCALE = 0.7, 2
function ns.AddonScale() return ns.db and ns.db.addonScale or 1 end
function ns.MapScale() return ns.db.scale * ns.AddonScale() end

-- save: called after a size change, to keep the window's saved spot in step
local addonWindows = {}
function ns.AddonWindow(f, save)
    addonWindows[f] = save or true
    f:SetScale(ns.AddonScale())
    return f
end

-- each stays where it is on screen. Not while the slider is held: the settings
-- window is one of these, and would slide out from under the cursor.
local windowsWaiting
local function ScaleWindows()
    if IsMouseButtonDown("LeftButton") then
        C_Timer.After(0.1, ScaleWindows)
        return
    end
    windowsWaiting = nil
    local g = ns.AddonScale()
    for f, save in pairs(addonWindows) do
        local k = f:GetScale() / g
        if math.abs(k - 1) > 0.001 then
            local p, rel, rp, x, y = f:GetPoint(1)
            local one = p and f:GetNumPoints() == 1
            f:SetScale(g)
            if one then
                f:ClearAllPoints()
                f:SetPoint(p, rel, rp, x * k, y * k)
            end
            if save ~= true then save() end
        end
    end
end

function ns.ApplyAddonScale()
    local map = BattlefieldMapFrame
    if map then
        map:SetScale(ns.MapScale())
        if ns.RestoreMapPosition then ns.RestoreMapPosition() end
        if ns.ApplyChromeScale then ns.ApplyChromeScale() end
        if ns.RefreshZoomLevels then ns.RefreshZoomLevels() end
        pcall(ns.ApplyScales, "objectives")
    end
    if ns.Docked and ns.Docked() and ns.ApplyDock then ns.ApplyDock() end
    if ns.UpdateTracker then ns.UpdateTracker(true) end
    if ns.ApplyQuestWindow then ns.ApplyQuestWindow("scale") end
    if ns.UpdateClock then ns.UpdateClock() end
    if not windowsWaiting then
        windowsWaiting = true
        ScaleWindows()
    end
end

function ns.SetScale(s)
    s = math.max(ns.MIN_MAP_SCALE, math.min(ns.MAX_MAP_SCALE, s))
    -- (the scale the map has now: the slider has already written the new one)
    local old = BattlefieldMapFrame and BattlefieldMapFrame:GetScale() / ns.AddonScale() or s
    ns.db.scale = s
    if BattlefieldMapFrame then BattlefieldMapFrame:SetScale(ns.MapScale()) end
    -- the map keeps its size on screen: the scale is the size of what's on it
    -- (pins, text, border). Its size is the corner grip's. (Scale and size each
    -- changing the map on screen let them pile up: a tiny map at scale 3.)
    -- A loaded setup brings its own sizes (Setups.lua: keepSizeOff).
    if math.abs(old - s) > 0.001 and ns.KeepScreenSize and not ns.keepSizeOff then ns.KeepScreenSize(old / s) end
    -- a moved map keeps its top-left corner where it is (MapControls)
    if ns.RestoreMapPosition then ns.RestoreMapPosition() end
    -- the close X and our buttons keep their size on screen (Options)
    if ns.ApplyChromeScale then ns.ApplyChromeScale() end
    -- the zoom levels' art size on screen changes with the scale (MapControls'
    -- ArtX), and a scaled-down map's pins keep a readable size (ns.PinSize)
    if ns.RefreshZoomLevels then ns.RefreshZoomLevels() end
    pcall(ns.ApplyScales, "objectives")
end

local function SetupResize(map)
    map:SetScale(ns.MapScale())
    map:HookScript("OnShow", function() map:SetScale(ns.MapScale()) end)

    local grip = CreateFrame("Button", nil, map)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", map, "BOTTOMRIGHT", -2, 2)
    ns.debugFrames.grip = grip
    -- The grip's corner (mapFrame.gripCorner: "BR", "BL", "TR", "TL"; asked on CurseForge, 2026-11-17: a map
    -- locked in the screen's top right is pulled out by its bottom-left corner). Its art is turned to point
    -- out of its corner, the drag grows the map toward it, and the corner opposite stands still (MapControls'
    -- SetShape). Each place remembers its own corner: the window's is mapFrame.gripCorner, the minimap's
    -- place's is dock.gripCorner (bottom left until chosen: the square grew from its top right), so going
    -- from one to the other needs no visit to the settings (the user, 2026-11-19). Docked, Dock.lua turns
    -- the drag into the square's size and keeps the opposite corner still (DockResize, ResizeBig).
    -- mapFrame.gripAlpha: how strongly the grip is drawn, on its art so no fader undoes it.
    local CORNERS = { BR = { "BOTTOMRIGHT", -2, 2, 1, 1 }, BL = { "BOTTOMLEFT", 2, 2, -1, 1 },
                      TR = { "TOPRIGHT", -2, -2, 1, -1 }, TL = { "TOPLEFT", 2, -2, -1, -1 } }
    local function Corner()
        local k
        if ns.Docked and ns.Docked() then
            k = ns.db and ns.db.dock and ns.db.dock.gripCorner
            if not CORNERS[k] then k = "BL" end
        else
            k = ns.db and ns.db.mapFrame and ns.db.mapFrame.gripCorner
            if not CORNERS[k] then k = "BR" end
        end
        return CORNERS[k], k
    end
    -- the corner of the place the map is in now, and setting it ("Resize from", Options.lua)
    function ns.GripCorner() return select(2, Corner()) end
    function ns.SetGripCorner(k)
        if not (CORNERS[k] and ns.db) then return end
        if ns.Docked and ns.Docked() then ns.db.dock.gripCorner = k else ns.db.mapFrame.gripCorner = k end
        ns.PlaceMapGrip()
    end
    -- In the corner of the frame that is drawn, not of the map inside it: a frame set's border and our own
    -- border styles reach out past the map, and the grip sat short of their corner ("kinda missing the
    -- corners of the frame. Its too far in from it", the user 2026-11-21). The game's own border: as before.
    local function GripHome()
        local set, own = ns.debugFrames.labBorder, ns.debugFrames.border
        if set and set:IsShown() then return set, 0 end
        if own and own:IsShown() and ns.BorderOutset and ns.BorderOutset() then return own, 1 end
        return map, 2
    end
    function ns.PlaceMapGrip()
        local c = Corner()
        local alpha = ns.db and ns.db.mapFrame and tonumber(ns.db.mapFrame.gripAlpha) or 1
        local home, inset = GripHome()
        grip:ClearAllPoints()
        grip:SetPoint(c[1], home, c[1], c[2] / 2 * inset, c[3] / 2 * inset)
        local l, r = c[4] > 0 and 0 or 1, c[4] > 0 and 1 or 0
        local t, b = c[5] > 0 and 0 or 1, c[5] > 0 and 1 or 0
        for _, tex in ipairs({ grip:GetNormalTexture(), grip:GetPushedTexture(), grip:GetHighlightTexture() }) do
            if tex then
                tex:SetTexCoord(l, r, t, b)
                tex:SetAlpha(alpha)
            end
        end
    end
    -- The grip lies over all of the map: on the DIALOG layer while the map is on a lower one. A layer set on
    -- the map goes to its children too, the grip with them, and it then lay under the map's own picture at its
    -- low level: gone after the map had been raised and put back (our map in the game's map window, a Lab
    -- trial scrapped 2026-11-22), "almost not findable", the user 2026-11-19. So its layer is set again whenever the map's
    -- is; with the map on DIALOG or higher it shares the map's layer at a level over everything on it.
    local HIGH_STRATA = { DIALOG = true, FULLSCREEN = true, FULLSCREEN_DIALOG = true, TOOLTIP = true }
    local gripLevel
    local function Lift()
        local s = map:GetFrameStrata()
        local shared = HIGH_STRATA[s]
        local want = shared and s or "DIALOG"
        if grip:GetFrameStrata() ~= want then grip:SetFrameStrata(want) end
        gripLevel = gripLevel or grip:GetFrameLevel()
        local level = shared and 9000 or math.max(gripLevel, map:GetFrameLevel() + 1)
        if grip:GetFrameLevel() ~= level then grip:SetFrameLevel(level) end
    end
    Lift()
    hooksecurefunc(map, "SetFrameStrata", Lift)
    hooksecurefunc(map, "SetFrameLevel", Lift)
    map:HookScript("OnShow", Lift)
    -- A border changed or came back: the grip goes to its corner again. Not while something else holds the
    -- grip (the Lab's world window puts it in its own corner and gives it back through PlaceMapGrip).
    function ns.GripFollowBorder()
        local _, at = grip:GetPoint(1)
        if at and at ~= map and at ~= ns.debugFrames.labBorder and at ~= ns.debugFrames.border then return end
        if at ~= GripHome() then ns.PlaceMapGrip() end
    end
    map:HookScript("OnShow", function() C_Timer.After(0, ns.GripFollowBorder) end)
    grip:SetHitRectInsets(-7, -7, -7, -7)  -- (a miss lands on the map and pans it: an easier target)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    ns.PlaceMapGrip()

    -- drag: the map's width and height (MapControls, Shape), nothing else (the
    -- scale is Size & shape's "Map scale" slider). Right-click: the game's size.
    local startX, startY, startW, startH, sizing, signX, signY
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        sizing = ns.SetMapSize ~= nil
        if not sizing then return end
        local c, name = Corner()
        signX, signY = c[4], c[5]
        -- (docked: Dock.lua reads the cursor's way itself, from the size a bottom-right grip would give)
        if ns.Docked and ns.Docked() then
            signX, signY = 1, 1
        elseif name ~= "BR" and ns.EnsureMapPlaced then
            ns.EnsureMapPlaced()
        end
        startX, startY = GetCursorPosition()
        -- (from the size it is now, so the corner stays under the cursor)
        startW, startH = map:GetWidth(), map:GetHeight()
        grip:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local s = map:GetEffectiveScale()
            local w, h = startW + signX * (x - startX) / s, startH + signY * (startY - y) / s
            -- (Shift held: the shape it had, only bigger or smaller; the drag's two ways meet halfway. The user,
            -- 2026-11-22: "holding shift while dragging it, changes only the size in that aspect, not freesize")
            if IsShiftKeyDown() and startH > 0 then
                local k = (w / startW + h / startH) / 2
                w, h = startW * k, startH * k
            end
            ns.SetMapSize(w, h, true)
        end)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button == "RightButton" then
            if ns.SetMapSize then ns.SetMapSize(nil, nil) end
            return
        end
        grip:SetScript("OnUpdate", nil)
        -- let go: the size it was dragged to (with auto shape, this zone's)
        if sizing then ns.SetMapSize(map:GetWidth(), map:GetHeight()) end
        if ns.RefreshControls then ns.RefreshControls() end
    end)
    grip:SetScript("OnEnter", function()
        GameTooltip:SetOwner(grip, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("Resize")
        -- (the world map has no auto shape: one shape of its own, Shift keeps it, a right-click sets the zone maps'
        -- own 3:2 at the height it has. The user, 2026-11-22, of the old lines on it: "Do we need to update this")
        if ns.WorldMapUp and ns.WorldMapUp() then
            ns.Hints({ { "Drag", "size and shape" }, { "Shift-drag", "size, the same shape" }, { "Right-click", "the map's own shape" } })
            GameTooltip:Show()
            return
        end
        local auto = ns.db.mapFrame.autoWidth and ns.db.mapFrame.rememberShapes
        if auto then GameTooltip:AddLine("Auto shape: dragging saves the shape for this zone.", 1, 1, 1, true) end
        ns.Hints({ { "Drag", "size and shape" }, { "Right-click", auto and "this zone automatic again" or "default aspect" } })
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- (for BattlefieldInfo.lua's Setup and Debug, and the files after this one)
B.SetupResize = SetupResize

local ADDON, ns = ...

-- Minimap replacement (dock.on): the Battlefield Map takes the minimap's place.
-- One square, two faces: the game's own minimap (made square and north up, its
-- round border art hidden) and the map, laid over it at the same size. The
-- map frame (border, header, buttons) stays open on both faces; the minimap
-- face hides only its picture (ApplyFace). Closing the map (its key, its X)
-- switches faces instead; the BFI_DOCK key turns the whole mode off.
--   size      the square's side, UI units (the corner grip sets it too)
--   corner    the square pushed into the screen's top-right corner, our frame
--             and header flush with it (else where the minimap was)
--   wheel     the wheel zooms the minimap; out past its farthest zoom
--             (friction more clicks, the edge glowing on each but the last)
--             opens the map as close as the minimap was. Wheeling in on the
--             map at the minimap's scale or closer, with you in view (the
--             same friction), goes back to the minimap at the matching zoom.
--             A double-click on the map goes back too, at its farthest zoom;
--             a drag on the minimap opens the map there and pans it.
--   mapOnly   never the minimap face: always on now (ns.ApplyDock)
-- On the minimap face our pins lie over the minimap (the map's canvas kept on
-- you at the minimap's zoom, its picture see-through): the minimap's own
-- tracking blips can't be read by addons, so this is how both show at once.
--   big       the map face as a big map beside the square (the big-map key /
--             arrow), bigW x bigH, at bigTR once dragged; the square stays
--             the minimap meanwhile (DockPlace, SquareFrame)
--
-- The minimap is never put inside our frames: a frame holding it becomes
-- protected and couldn't show or hide in combat (see Dungeon.lua's minimap
-- view). It stays the game's; the map is anchored to the screen over the same
-- spot. Changing the minimap (mask, size, anchor, its art, its buttons) waits
-- for the end of combat; switching faces works in a fight.

local GLOW_FADE = 0.45     -- seconds a blink takes to fade
local PUSH_RESET = 1.0     -- seconds without a click: the friction starts again
local DOUBLE_CLICK = 0.35  -- seconds between the two clicks
local SIZE, BIG_SIZE = 160, 360  -- defaults, UI units
local MIN_SIZE, MAX_SIZE = 100, 400
local SQUARE_MASK = "Interface\\Buttons\\WHITE8X8"
-- (live Forever's own, as its minimap sets it; the old path masks the picture away)
local ROUND_MASK = ns.FOREVER and "ui-hud-minimap-frame-generic-mask" or "Textures\\MinimapMask"
-- across the minimap at each of its zooms (0: farthest), yards, outdoors / indoors
local YARDS_OUT = { 466 + 2 / 3, 400, 333 + 1 / 3, 266 + 2 / 3, 200, 133 + 1 / 3 }
local YARDS_IN = { 300, 240, 180, 120, 80, 50 }
local DRAG = 6  -- pixels the cursor moves before a press on the minimap is a drag
-- the round minimap's art, hidden while it's square, with the zone name bar
-- (the map's header has the zone) and its X; every texture on the minimap's
-- cluster and backdrop goes too (the title bar's art by any name); the zoom
-- buttons while the wheel zooms
local ART = { "MinimapBorder", "MinimapBorderTop", "MinimapNorthTag", "MinimapCompassTexture",
              "MinimapZoneTextButton", "MinimapToggleButton" }
local ZOOM_BUTTONS = { "MinimapZoomIn", "MinimapZoomOut" }
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }

local function Cfg() return ns.db.dock end
local function InCombat() return InCombatLockdown and InCombatLockdown() end
local function Clamp(v, lo, hi) return math.max(lo, math.min(hi, v)) end

local applied      -- the minimap as it was before we squared it (nil: it's the game's)
local dungeonMinimap = false  -- inside a dungeon, docked: the square's minimap face (below, CloseMap)
local pending      -- a change asked for in combat: done when it ends
local LiftButtons  -- (below, with the buttons)
local mapWas       -- the map's own anchors and strata before docking
local edge, glow, host
local push, pushAt = 0, 0
local lastZoom = 0 -- the minimap's zoom before this frame's wheel click
local atTop = false  -- the docked map at the minimap's scale or closer before this frame's input
local topS, topX, topY  -- where its view was heading then (the wheel's friction holds it there)
local insets       -- the map's border round its scroll area: { left, right, top, bottom }
local undocking
local canvasFixes = 0  -- times the canvas had lost its place on screen (SetupDock)

function ns.Docked() return applied ~= nil end

-- A dev copy's record of the docked map leaving (WaymarkDB.dockLog, newest first, 15 kept): undocked or hidden,
-- what called it and what was up then. The user, 2026-11-28: "Map closed on its own from docked. When i reloaded,
-- its back undocked ... It happend when i was picking up a quest, its window over the map". Nothing in the code
-- or the check showed what turned the dock off, so the next time is written down. Only with the dev bar
-- (ns.DevCommands): nothing saved for players.
local function DockLog(what)
    if not (ns.DevCommands and WaymarkDB) then return end
    if ns.Play then ns.Play("dock", what) end   -- (the Lab's play record: the same line, among everything else that happened)
    local log = WaymarkDB.dockLog or {}
    WaymarkDB.dockLog = log
    local c = ns.db and ns.db.mapFrame
    table.insert(log, 1, {
        at = date("%Y-%m-%d %H:%M:%S"), what = what, on = Cfg().on and true or false,
        lent = c and c.dockLent and true or false, world = ns.WorldMapUp and ns.WorldMapUp() or false,
        quest = QuestFrame and QuestFrame:IsShown() or false, gossip = GossipFrame and GossipFrame:IsShown() or false,
        fight = InCombatLockdown() and true or false,
        stack = debugstack and debugstack(3, 12, 0) or "",
    })
    while #log > 15 do table.remove(log) end
end
local logHooked
ns.DockLog = DockLog
-- The docked shape (dock.shape; a CurseForge player's ask, 2026-11-08, mockups\minimap-shapes.html):
-- the minimap stays square, a mask cuts its top and bottom, or its sides (it hides the minimap's blips
-- and edge arrows past the cut too, tried on Forever), and the square is the rectangle left
-- (shapeBox). Size is the minimap's side: the width of a wide shape, the height of a tall one.
-- Each: the part of the side kept across, and up and down (the mask's own pixels out of 128), its
-- mask. (The tall ones were the Lab's; all seven cleared for the next release, the user 2026-11-08.)
local SHAPES = {
    ["54"] = { 1, 102 / 128, "DockMask54" }, ["43"] = { 1, 0.75, "DockMask43" }, ["1610"] = { 1, 0.625, "DockMask1610" },
    ["45"] = { 102 / 128, 1, "DockMask45" }, ["34"] = { 0.75, 1, "DockMask34" }, ["1016"] = { 0.625, 1, "DockMask1016" },
}
local function Shape()
    return ns.db and ns.db.dock and SHAPES[ns.db.dock.shape or "square"]
end
-- the part of the minimap's side the shape keeps across, and up and down
local function Fracs()
    local s = Shape()
    if s then return s[1], s[2] end
    return 1, 1
end
ns.DockShapeFracs = Fracs
local function Mask()
    local s = Shape()
    return s and ns.MEDIA .. s[3] or SQUARE_MASK
end
local shapeBox
local function PlaceShapeBox()
    if not shapeBox then return end
    local fw, fh = Fracs()
    local bx, by = Minimap:GetWidth() * (1 - fw) / 2, Minimap:GetHeight() * (1 - fh) / 2
    shapeBox:SetFrameStrata(Minimap:GetFrameStrata())  -- (the map is raised one over it: RaiseMap)
    shapeBox:ClearAllPoints()
    shapeBox:SetPoint("TOPLEFT", Minimap, "TOPLEFT", bx, -by)
    shapeBox:SetPoint("BOTTOMRIGHT", Minimap, "BOTTOMRIGHT", -bx, by)
end
-- what the square is measured from: the minimap, unless the Lab's patch of blips has taken it away
-- and left this in its place (ns.DockHoldSquare), or the docked shape cuts it
local box
local function Box()
    if box then return box end
    if Shape() then
        if not shapeBox then
            shapeBox = CreateFrame("Frame", nil, UIParent)
            shapeBox:EnableMouse(false)
            Minimap:HookScript("OnSizeChanged", PlaceShapeBox)
            PlaceShapeBox()
        end
        return shapeBox
    end
    return Minimap
end
function ns.DockSquareBox() return Box() end
-- the bands the shape cuts off the minimap's right and top, minimap units, at its docked size
local function Bands(side)
    local fw, fh = Fracs()
    return side * (1 - fw) / 2, side * (1 - fh) / 2
end

local function StrataN(f)
    local s = f:GetFrameStrata()
    for n, name in ipairs(STRATA) do if name == s then return n end end
    return 1
end

-- Hiding the round art: into a hidden holder (the game shows some of it again
-- on its own, e.g. the north tag when rotation changes)
local holder = CreateFrame("Frame")
holder:Hide()

local function Stash(r, list)
    if type(r) == "string" then r = _G[r] end
    if not (r and r.SetParent and r.GetParent) or r:GetParent() == holder then return end
    list[#list + 1] = { r, r:GetParent() }
    r:SetParent(holder)
end

-- Glow and rim ----------------------------------------------------------------

local function GlowEdge(point, w, h, orient, fromEdge)
    local t = glow:CreateTexture(nil, "OVERLAY")
    t:SetTexture("Interface\\Buttons\\WHITE8X8")
    t:SetBlendMode("ADD")
    t:SetPoint(point)
    if w then t:SetWidth(w) end
    if h then t:SetHeight(h) end
    local on, off = { 1, 0.78, 0.25, 0.9 }, { 1, 0.78, 0.25, 0 }
    local a, b = fromEdge and on or off, fromEdge and off or on
    if CreateColor and pcall(t.SetGradient, t, orient, CreateColor(unpack(a)), CreateColor(unpack(b))) then
        -- (the current API)
    elseif t.SetGradientAlpha then
        t:SetGradientAlpha(orient, a[1], a[2], a[3], a[4], b[1], b[2], b[3], b[4])
    end
    return t
end

-- a ring of width w, `from` units outside the frame's edge
local function Ring(f, from, w, r, g, b)
    local function Strip(p1, x1, y1, p2, x2, y2)
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(r, g, b, 1)
        t:SetPoint(p1, f, p1, x1, y1)
        t:SetPoint(p2, f, p2, x2, y2)
    end
    local i = from - w
    Strip("TOPLEFT", -from, from, "TOPRIGHT", from, from - w)         -- top
    Strip("BOTTOMLEFT", -from, -from + w, "BOTTOMRIGHT", from, -from) -- bottom
    Strip("TOPLEFT", -from, i, "BOTTOMLEFT", -from + w, -i)           -- left
    Strip("TOPRIGHT", from - w, i, "BOTTOMRIGHT", from, -i)           -- right
end

-- our frames only follow the minimap (anchored to it, never holding it)
local function CreateFrames()
    if edge then return end
    -- a dark rim round the square: a ring, not a filled square behind it (that
    -- showed as a grey square whenever the minimap sank under it, until a
    -- click raised the minimap again)
    edge = CreateFrame("Frame", nil, UIParent)
    edge:SetAllPoints(Box())
    edge:EnableMouse(false)
    Ring(edge, 3, 2, 0, 0, 0)
    Ring(edge, 1, 1, 0.42, 0.40, 0.36)
    edge:Hide()
    -- (shown while squared) every frame: the minimap's zoom before the next wheel click
    edge:SetScript("OnUpdate", function() lastZoom = Minimap:GetZoom() end)

    -- the friction's glow, over both faces
    glow = CreateFrame("Frame", nil, UIParent)
    glow:SetAllPoints(Box())
    glow:SetFrameStrata("HIGH")
    glow:EnableMouse(false)
    local size = 16
    GlowEdge("TOPLEFT", size, nil, "HORIZONTAL", true):SetPoint("BOTTOMLEFT")
    GlowEdge("TOPRIGHT", size, nil, "HORIZONTAL", false):SetPoint("BOTTOMRIGHT")
    GlowEdge("TOPLEFT", nil, size, "VERTICAL", false):SetPoint("TOPRIGHT")
    GlowEdge("BOTTOMLEFT", nil, size, "VERTICAL", true):SetPoint("BOTTOMRIGHT")
    glow:Hide()
    glow:SetScript("OnUpdate", function(self)
        local a = self.peak * (1 - (GetTime() - self.at) / GLOW_FADE)
        if a <= 0 then self:Hide() else self:SetAlpha(a) end
    end)

    -- the minimap's buttons, moved onto this while docked (LiftButtons)
    host = CreateFrame("Frame", nil, UIParent)
    host:SetAllPoints(Box())
    host:EnableMouse(false)
    ns.debugFrames.dockEdge, ns.debugFrames.dockGlow, ns.debugFrames.dockButtons = edge, glow, host
end

local function Blink(n, need)
    glow.peak = 0.5 + 0.5 * n / math.max(1, need - 1)
    glow.at = GetTime()
    glow:SetAlpha(glow.peak)
    glow:Show()
end

-- a click past the end: true once the friction is used up (else a blink). keep: no starting
-- again after a pause (the map held at the minimap's scale: a wheel out resets that one)
local function Push(keep)
    local now = GetTime()
    if not keep and now - pushAt > PUSH_RESET then push = 0 end
    push, pushAt = push + 1, now
    local need = math.max(1, (Cfg().friction or 2) + 1)
    if push >= need then
        push = 0
        glow:Hide()
        return true
    end
    Blink(push, need)
    return false
end

-- The minimap ------------------------------------------------------------------

local function SideOnMinimap()
    return (Cfg().size or SIZE) * ns.AddonScale() * UIParent:GetEffectiveScale() / Minimap:GetEffectiveScale()
end

-- the game redraws the minimap at a new size on a zoom change; there and back
-- in one frame doesn't count, so back a frame later. One at a time: two in one frame (docking afresh
-- undoes and squares, each redrawing) left the minimap a zoom out, the second read the first's step
local Redraw
do
    local to
    Redraw = function()
        if to then return end
        to = Minimap:GetZoom()
        Minimap:SetZoom(to > 0 and to - 1 or to + 1)
        C_Timer.After(0, function()
            local z = to
            to = nil
            if z then Minimap:SetZoom(z) end
        end)
    end
end
ns.DockRedraw = Redraw  -- (DockPatch.lua, after giving the minimap its size back)

-- our frame round the square, UIParent units: its border on each side (left, right, top, bottom), the
-- header too where it stands above the frame
local function FrameMargins()
    local map = BattlefieldMapFrame
    if not (map and insets) then return 4, 4, 4, 4 end  -- (before the map is there to measure)
    local k = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local out = type(ns.BorderOutset and ns.BorderOutset()) == "number" and ns.BorderOutset() or 0
    local l, r, t, b = (insets[1] + out) * k, (insets[2] + out) * k, (insets[3] + out) * k, (insets[4] + out) * k
    local h = ns.ZoneHeader
    if h and h:IsShown() and h:GetTop() and map:GetTop() then
        local above = h:GetTop() * h:GetEffectiveScale() / UIParent:GetEffectiveScale() - map:GetTop() * k
        if above > 0 then t = t + above end
    end
    return l, r, t, b
end

-- where the square's top-right corner goes, in UIParent units from its
-- top-right (negative: in from the edge); corner: our frame's outer edge
-- (border, outside header) flush with the screen's corner
local function CornerOffsets()
    local _, right, top = FrameMargins()
    return -right, -top
end

-- Moved by the header, the square leaves the game's minimap cluster behind, and with it what hangs
-- on the cluster: its box and the widgets below the minimap, sitting in the world where the minimap
-- was. So it comes along, Edit Mode's box with it. Edit Mode gets the cluster back, where the layout
-- has it, when the square has no spot of its own; dragging the box drops the spot.
local clusterWas    -- the cluster's own anchors, while it's with the square
local clusterMoving -- (it's us calling SetPoint)
local editing       -- Edit Mode is open
local function ReleaseCluster()
    if not clusterWas then return end
    local c, was = MinimapCluster, clusterWas
    clusterWas = nil
    clusterMoving = true
    c:ClearAllPoints()
    for _, p in ipairs(was) do c:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    clusterMoving = nil
end
local function CarryCluster(spot)
    local c = MinimapCluster
    if not (ns.FOREVER and c) or editing then return end
    if not clusterWas then
        clusterWas = {}
        for i = 1, c:GetNumPoints() do clusterWas[i] = { c:GetPoint(i) } end
    end
    local k = UIParent:GetEffectiveScale() / c:GetEffectiveScale()
    clusterMoving = true
    c:ClearAllPoints()
    c:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", spot[1] * k, spot[2] * k)
    clusterMoving = nil
end

-- Addons' LibDBIcon buttons, Questie's for one, sit on the ring of the real minimap, which isn't
-- the square's size while the map lies over it: they ended up on the map. Docked, each goes on the
-- square's edge at its own angle; undocked, LibDBIcon places it again. Those you've held and moved
-- keep their spot. Twice: addons make theirs late. Also what else a change of shape leaves behind:
-- the header and the X under the map after undocking, the game's quest areas (ns.ApplyGroups).
local placedIcons = setmetatable({}, { __mode = "k" })   -- buttons put on the square
local function PlaceIcons()
    if ns.ApplyChromeScale then ns.ApplyChromeScale() end
    if ns.ApplyGroups then ns.ApplyGroups() end
    local lib = LibStub and LibStub("LibDBIcon-1.0", true)
    if not (lib and lib.GetButtonList and lib.Refresh and lib.GetMinimapButton) then return end
    local map = BattlefieldMapFrame
    local face = applied and map and (ns.MapFace and ns.MapFace(map) or map)
    local held = Cfg().buttonPos or {}
    for _, name in ipairs(lib:GetButtonList()) do
        local b = lib:GetMinimapButton(name)
        -- (only buttons on the minimap and showing, or ones we placed: a button another addon has
        -- hidden or gathered up, Leatrix Plus's say, stays its business. Refreshing them all showed
        -- them under the square after a reload, and stuck round the minimap after undocking, the user
        -- 2026-11-08)
        local ours = b and (placedIcons[b] or (b:GetParent() == Minimap and b:IsShown()))
        if ours and not held["minimap:" .. (b:GetName() or "")] then
            if not face then
                placedIcons[b] = nil
                pcall(lib.Refresh, lib, name)   -- (undocked: back on the ring, where LibDBIcon puts it)
            end
            if face and face:GetWidth() > 0 then
                placedIcons[b] = true
                local angle = math.rad(b.db and b.db.minimapPos or b.minimapPos or 225)
                local dx, dy = math.cos(angle), math.sin(angle)
                local k = face:GetEffectiveScale() / b:GetEffectiveScale()
                local out = 1 / math.max(math.abs(dx), math.abs(dy))  -- (the ring out to the square)
                b:ClearAllPoints()
                b:SetPoint("CENTER", face, "CENTER", dx * out * (face:GetWidth() * k / 2 + 6),
                    dy * out * (face:GetHeight() * k / 2 + 6))
            end
        end
    end
end
local function IconsToShape()
    C_Timer.After(0.1, PlaceIcons)
    C_Timer.After(2, PlaceIcons)
end

-- Who else moves the minimap (/waymark check). Another addon placing, sizing, scaling or taking the minimap
-- after the dock did left its blips and its arrow away from the square, and nothing said which addon
-- (EllesmereUI, Questie or another: a player, 19 Nov). A call by someone else is noted by the first addon in
-- its call stack, at most once a second; ours (ns.dockOwnMove, the patch's every frame) cost nothing.
-- (one table for it all, W: the file's main chunk is at Lua's 200 locals)
local W = { movers = {}, kept = { n = 0, times = {} } }   -- movers: [who .. " " .. what] = { n, at, who, what }
do
    local noteAt = 0
    local function Note(what)
        return function()
            if not applied or ns.dockOwnMove then return end
            local now = GetTime()
            if now - noteAt < 1 then return end
            -- (from this function's caller on: the game's hook, the method, the code that called it)
            local stack = debugstack and debugstack(2, 14, 0) or ""
            local who
            for name in stack:gmatch("AddOns[/\\]([^/\\]+)[/\\]") do
                -- (ours, or the game's code run for ours: not noted, and the second's one note left for others.
                -- Our own moves mostly say so first, ns.dockOwnMove, and cost no stack)
                if name == ADDON then return end
                if not name:find("^Blizzard_") then who = name break end
                who = who or "the game"
            end
            if not who and (stack:find("FrameXML") or stack:find("SharedXML")) then who = "the game" end
            who = who or "unknown"
            noteAt = now
            local key = who .. " " .. what
            local m = W.movers[key] or { n = 0, who = who, what = what }
            m.n, m.at = m.n + 1, now
            W.movers[key] = m
        end
    end
    for _, what in ipairs({ "SetPoint", "SetAllPoints", "SetSize", "SetWidth", "SetHeight", "SetScale", "SetParent",
                            "SetClampedToScreen" }) do
        if Minimap and Minimap[what] then hooksecurefunc(Minimap, what, Note(what)) end
    end
end
-- the addon that moved it last (not the game), since a time if given
function W.LastMover(since)
    local best
    for _, m in pairs(W.movers) do
        if m.who ~= "the game" and m.at >= (since or 0) and (not best or m.at > best.at) then best = m end
    end
    return best and best.who
end
ns.DockLastMover = W.LastMover   -- (DockPatch.lua: why the patch hid)

-- The minimap's rect on screen as the dock left it (pixels, W.placed), to see later whether someone else moved it
do
    local function Rect()
        local mm = Minimap
        local l, t = mm:GetLeft(), mm:GetTop()
        if not (l and t) then return nil end
        local e = mm:GetEffectiveScale()
        return l * e, t * e, mm:GetWidth() * e, mm:GetHeight() * e
    end
    function W.Remember()
        local l, t, w, h = Rect()
        W.placed = l and { l, t, w, h } or nil
    end
    function W.Moved()
        local p = W.placed
        if not p then return false end
        local l, t, w, h = Rect()
        if not l then return false end
        return math.abs(l - p[1]) > 1.5 or math.abs(t - p[2]) > 1.5 or math.abs(w - p[3]) > 1.5 or math.abs(h - p[4]) > 1.5
    end
end

local function PlaceMinimap()
    if not applied or InCombat() then return end
    if ns.DockPatchOff then ns.DockPatchOff() end
    local mm = Minimap
    -- (its size too, each time it differs: the minimap's scale can change after docking, Edit Mode's layout
    -- landing late or another addon's minimap scale, and the square changed with it, "after reload the docked
    -- map is 2X bigger", a player, 11 Nov)
    local side = SideOnMinimap()
    local resized = math.abs(mm:GetWidth() - side) > 0.5 or math.abs(mm:GetHeight() - side) > 0.5
    ns.dockOwnMove = true   -- (our own: not noted as another addon's)
    if resized then mm:SetSize(side, side) end
    -- (the docked shape: the visible rectangle's top goes there, the minimap's own top a band higher)
    local bx, b = Bands(side)
    local spot = Cfg().spot  -- (where you dragged it by the header: its top-right, UI units)
    if spot then
        -- (the square itself on the screen; its border and header may hang past the edge, where you put
        -- them. 1.3.3 held those on too, and a square tucked into the corner came out pulled down and left
        -- and couldn't be dragged back, a player on CurseForge, 2026-11-26)
        local e = Box():GetEffectiveScale() / UIParent:GetEffectiveScale()
        local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
        spot = { math.max(math.min(Box():GetWidth() * e, sw), math.min(spot[1], sw)),
                 math.min(sh, math.max(spot[2], math.min(Box():GetHeight() * e, sh))) }
        local k = UIParent:GetEffectiveScale() / mm:GetEffectiveScale()
        mm:ClearAllPoints()
        mm:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", spot[1] * k + bx, spot[2] * k + b)
        CarryCluster(spot)
        ns.dockOwnMove = nil
        W.Remember()
        if resized then Redraw() end
        return
    end
    ReleaseCluster()  -- (first: the Edit Mode branch below reads where the cluster is)
    -- (not on Forever: the setting isn't offered there since 8 Nov, and one saved by 1.2.0 to 1.2.2, which
    -- shipped it on, put early players' squares in the screen's corner with no row to undo it. ApplyDock
    -- clears it there too)
    if Cfg().corner and not ns.FOREVER then
        local x, y = CornerOffsets()
        local k = UIParent:GetEffectiveScale() / mm:GetEffectiveScale()
        mm:ClearAllPoints()
        mm:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT", x * k + bx, y * k + b)
    elseif ns.FOREVER and MinimapCluster and MinimapCluster:GetRight() then
        -- where the minimap sat in Edit Mode's box, so it keeps up with the box. Not flush with the
        -- box: that put the square against the screen's edge, and what stands round it (the calendar,
        -- the addon dropdown, addons' buttons) went off the screen
        local c, e = MinimapCluster, mm:GetEffectiveScale()
        local ce = c:GetEffectiveScale() / e
        mm:ClearAllPoints()
        mm:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", c:GetRight() * ce + (applied.offRight or 0) + bx,
            c:GetTop() * ce + (applied.offTop or 0) + b)
    else
        -- where it was: its top-right corner stays, so a bigger square grows down and left
        mm:ClearAllPoints()
        mm:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", applied.right + bx, applied.top + b)
    end
    ns.dockOwnMove = nil
    W.Remember()
    if resized then Redraw() end
end

local function Square()
    if applied or not Minimap then return end
    if ns.GiveBackMinimap then ns.GiveBackMinimap() end  -- (Dungeon.lua's minimap view)
    local mm = Minimap
    local a = { points = {}, w = mm:GetWidth(), h = mm:GetHeight(), stashed = {},
                shape = GetMinimapShape, rotate = GetCVar and GetCVar("rotateMinimap"),
                wheel = mm.IsMouseWheelEnabled and mm:IsMouseWheelEnabled(),
                right = mm:GetRight(), top = mm:GetTop() }
    for i = 1, mm:GetNumPoints() do a.points[i] = { mm:GetPoint(i) } end
    local c = MinimapCluster
    if a.right and c and c:GetRight() then
        local ce = c:GetEffectiveScale() / mm:GetEffectiveScale()
        a.offRight, a.offTop = a.right - c:GetRight() * ce, a.top - c:GetTop() * ce
    end
    applied = a
    if ns.Play then ns.Play("dock", "undocked", "docked") end   -- (the Lab's play record; no build has it)
    -- (a folded map opens as it docks: nothing folds it docked, Collapse.lua)
    if ns.UnfoldForWorld then ns.Safe("Dock unfold", ns.UnfoldForWorld) end
    -- (clear view stands aside while docked: no rim, the zone cut away and the picture faded made the
    -- minimap a bare dark square, the user 2026-11-08; ClearView.lua asks ns.Docked)
    if ns.ApplyClearView then C_Timer.After(0, ns.ApplyClearView) end
    if a.right then PlaceMinimap() end
    local s = SideOnMinimap()
    ns.dockOwnMove = true
    mm:SetSize(s, s)
    ns.dockOwnMove = nil
    mm:SetMaskTexture(Mask())
    GetMinimapShape = function() return "SQUARE" end  -- (LibDBIcon places buttons by it)
    IconsToShape()
    -- (with the zone bar gone the calendar and the addon dropdown hang past the screen's edge)
    for _, f in ipairs({ GameTimeFrame, AddonCompartmentFrame }) do
        if f and f.SetClampedToScreen then f:SetClampedToScreen(true) end
    end
    -- (north up while docked, the game's "Rotate minimap" back on undocking. Kept per character, out of the
    -- settings (a setup, a share string or a copied character would carry it to someone who never had it on):
    -- only remembered till logout before, so a logout while docked lost it for good)
    if a.rotate == "1" then
        WaymarkCharDB = WaymarkCharDB or {}
        WaymarkCharDB.dockRotate = true
        SetCVar("rotateMinimap", "0")
    end
    for _, name in ipairs(ART) do Stash(name, a.stashed) end
    -- the day / night sun and moon: we have our own. Forever's is its own frame, always hidden here
    -- (GameTimeFrame there is the calendar); on the old clients it's that button, as you set it
    if MinimapCluster and MinimapCluster.DielFrame then Stash(MinimapCluster.DielFrame, a.stashed)
    elseif Cfg().hideSun then Stash("GameTimeFrame", a.stashed) end
    -- (live Forever's title bar, over our header. The tracking button is anchored to it
    -- and stays where it is. The old global name in ART finds nothing there.)
    if Cfg().hideTitle ~= false and MinimapCluster and MinimapCluster.ZoneTextButton then
        Stash(MinimapCluster.ZoneTextButton, a.stashed)
    end
    for _, f in ipairs({ MinimapCluster, MinimapBackdrop }) do
        if f then for _, r in ipairs({ f:GetRegions() }) do Stash(r, a.stashed) end end
    end
    -- Forever's own coordinates (minimapShowPlayerCoords) hang 18 under the minimap, which now lies
    -- under our square: with our coordinates on, theirs go (one pair is enough); else they sit just
    -- under the square's edge. As they were when undocked.
    local pc = MinimapCluster and MinimapCluster.MinimapContainer and MinimapCluster.MinimapContainer.PlayerCoords
    if pc then
        if ns.IsShown("coords") then
            Stash(pc, a.stashed)
        else
            a.coordPoints = {}
            for i = 1, pc:GetNumPoints() do a.coordPoints[i] = { pc:GetPoint(i) } end
            pc:ClearAllPoints()
            pc:SetPoint("TOP", BattlefieldMapFrame or mm, "BOTTOM", 0, -3)
            a.coords = pc
        end
    end
    if Cfg().wheel then
        for _, name in ipairs(ZOOM_BUTTONS) do Stash(name, a.stashed) end
        -- (Forever's, on the minimap itself: the old global names find nothing there)
        Stash(mm.ZoomIn, a.stashed)
        Stash(mm.ZoomOut, a.stashed)
        mm:EnableMouseWheel(true)
    end
    CreateFrames()
    -- (on the square, or the docked shape: it may have changed since they were made)
    PlaceShapeBox()
    for _, f in ipairs({ edge, glow, host }) do
        f:ClearAllPoints()
        f:SetAllPoints(Box())
    end
    edge:SetFrameStrata(mm:GetFrameStrata())
    edge:Show()
    lastZoom = mm:GetZoom()
    Redraw()
end

local function Unsquare()
    if not applied then return end
    if ns.DockPatchOff then ns.DockPatchOff() end
    local mm, a = Minimap, applied
    applied = nil
    if not Cfg().on then DockLog("undocked") end
    if ns.ApplyClearView then C_Timer.After(0, ns.ApplyClearView) end   -- (clear view back, if on)
    -- (the dungeon's minimap face ends with the dock: docked again, the square was the minimap face
    -- with the dungeon map's floor name hidden, the user)
    if dungeonMinimap then
        dungeonMinimap = false
        C_Timer.After(0, function()
            if ns.DockRefreshFace then ns.DockRefreshFace() end  -- (the dungeon map seen again, its mouse back)
            if ns.UpdateDungeon then ns.UpdateDungeon() end
        end)
    end
    ReleaseCluster()
    mm:ClearAllPoints()
    for _, p in ipairs(a.points) do mm:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    mm:SetSize(a.w, a.h)
    mm:SetMaskTexture(ROUND_MASK)
    GetMinimapShape = a.shape
    IconsToShape()
    for _, f in ipairs({ GameTimeFrame, AddonCompartmentFrame }) do
        if f and f.SetClampedToScreen then f:SetClampedToScreen(false) end
    end
    if a.rotate == "1" or (WaymarkCharDB and WaymarkCharDB.dockRotate) then SetCVar("rotateMinimap", "1") end
    if WaymarkCharDB then WaymarkCharDB.dockRotate = nil end
    W.placed = nil
    for _, s in ipairs(a.stashed) do s[1]:SetParent(s[2]) end
    if a.coords and a.coordPoints then
        a.coords:ClearAllPoints()
        for _, p in ipairs(a.coordPoints) do a.coords:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    end
    mm:EnableMouseWheel(a.wheel and true or false)
    if edge then edge:Hide() end
    Redraw()
    if ns.UpdateClock then ns.UpdateClock() end  -- (placed on the square while docked: back on the map)
    if ns.DockQuestiePins then ns.DockQuestiePins() end  -- (Questie's pins back)
end

-- The map over it ----------------------------------------------------------------

-- the border round the scroll area, from the scroll area's own anchors (its
-- size lags a layout pass behind a resize; the anchors don't)
local function Insets(map)
    local sc = map.ScrollContainer
    local l, r, t, b
    for i = 1, sc:GetNumPoints() do
        local point, rel, _, x, y = sc:GetPoint(i)
        if rel == map then
            if point == "TOPLEFT" then l, t = x, -y
            elseif point == "BOTTOMRIGHT" then r, b = -x, y end
        end
    end
    if l and r then
        insets = { l, r, t, b }
    elseif not insets and sc:GetWidth() > 0 then
        local bx, by = map:GetWidth() - sc:GetWidth(), map:GetHeight() - sc:GetHeight()
        insets = { bx / 2, bx / 2, by / 2, by / 2 }
    end
    return insets or { 0, 0, 0, 0 }
end

local function IsBig() return applied and Cfg().big and Cfg().face == "map" end

-- MapControls: the map's size while docked: its scroll area the minimap's
-- square, or the big square
-- the big map's own width and height (UI units; its shape is free), from
-- the square bigSize it had before
local function BigWH()
    local c = Cfg()
    local s = c.bigSize or BIG_SIZE
    return c.bigW or s, c.bigH or s
end

function ns.DockedSize(map)
    if not (applied and map.ScrollContainer) then return end
    local i = Insets(map)
    if IsBig() then
        local u = UIParent:GetEffectiveScale() / map:GetEffectiveScale()
        local w, h = BigWH()
        return w * u + i[1] + i[2], h * u + i[3] + i[4]
    end
    local k = Box():GetEffectiveScale() / map:GetEffectiveScale()
    return Box():GetWidth() * k + i[1] + i[2], Box():GetHeight() * k + i[3] + i[4]
end

-- before the map first moves: its own anchors and strata, kept for undocking;
-- and every time one strata over the minimap's (it may change after we dock:
-- /bfi check saw it HIGH with the map still MEDIUM under it)
local mapUnder  -- the Lab's patch of blips: the map goes under the minimap instead
local function RaiseMap(map)
    if not mapWas then
        mapWas = { strata = map:GetFrameStrata(), points = {} }
        for i = 1, map:GetNumPoints() do mapWas.points[i] = { map:GetPoint(i) } end
    end
    local want = mapUnder and 1 or math.min(#STRATA, StrataN(Box()) + 1)
    if StrataN(map) ~= want then map:SetFrameStrata(STRATA[want]) end
end

-- The Lab's patch of blips: the map's picture and pins go under the minimap. Lowering the scroll area
-- alone doesn't do it (tested on live), so the whole map goes and the frame's other parts, its
-- header and buttons, are put back where they were, or whatever sits by the map covers them
local chrome
local function Keep(f, sc)
    for _, c in ipairs({ f:GetChildren() }) do
        if c ~= sc then
            chrome[#chrome + 1] = { c, c:GetFrameStrata(), c:GetFrameLevel() }
            Keep(c, sc)
        end
    end
end
-- (parents first: a frame's strata runs down to what's in it, so each is put back in turn, levels
-- too: the frame's parts lie in several stratas and the header sits over the border by its level)
local function PutBack()
    for _, k in ipairs(chrome) do
        k[1]:SetFrameStrata(k[2])
        k[1]:SetFrameLevel(k[3])
    end
end
function ns.DockMapUnder(on)
    local map = BattlefieldMapFrame
    if not (map and mapWas) then return end
    local sc = map.ScrollContainer
    if on and not chrome then
        chrome = {}
        Keep(map, sc)
    end
    mapUnder = on or nil
    -- (the square's dark rim lies in LOW, normally under the map: over a lowered map it's a line
    -- across the frame and header)
    if edge then edge:SetShown(not on) end
    RaiseMap(map)
    if not on and sc then sc:SetFrameStrata(map:GetFrameStrata()) end
    if chrome then PutBack() end
    if ns.HoldBorderLevels then ns.HoldBorderLevels() end   -- (our frame's corners over the art at once: Style.lua)
    if not on then
        chrome = nil
        if ns.ApplyChromeScale then C_Timer.After(0, ns.ApplyChromeScale) end  -- (the header and X over the map)
    end
end

-- MapControls: placed so its scroll area's top-right corner is the minimap's
-- (the same square, or the big map growing down and left from it); false
-- when not docked. (Anchored to the screen at that spot, not to the minimap:
-- a frame hanging off a protected one can't move in combat.)
-- The big map isn't over the square: the minimap stays there as it is (its
-- buttons, a border of our style, the zone name: SquareFrame), and the big map
-- opens left of it, tops level, or where you dragged it to (dock.bigTR, its
-- top-right corner in UI units, the corner a resize keeps; only the big map
-- moves while docked).
local BIG_GAP = 24  -- between the square's border and the big map's, map units

-- The square's rim takes a right-click for the map's menu: docked with no header there's nowhere
-- else to ask, and on the minimap side the map takes no mouse at all. Four strips on the frame's
-- edge, not over the picture, so a right-click on the map itself stays what it was. Ctrl-drag moves
-- the square, as the header does. (In the border's strata: /fstack had the mouse on BorderFrame, HIGH,
-- over the strips in MEDIUM, so with the header hidden there was no menu and no way to move it.)
local rim
local function PlaceRim(map)
    if not rim then
        rim = CreateFrame("Frame", nil, map)
        rim:SetAllPoints(map)
        rim:SetFrameLevel(5600)
        rim:EnableMouse(false)
        rim.sides = {}
        for i, side in ipairs({ "LEFT", "RIGHT", "TOP", "BOTTOM" }) do
            local f = CreateFrame("Frame", nil, rim)
            f:SetFrameStrata("HIGH")
            -- (level: just over the border, something took the left and top edges, the user. The top one
            -- stops short of the corner, for the buttons there)
            f:SetFrameLevel(1000)
            f:EnableMouse(true)
            -- (the border you see lies outside the map frame: the strip answers out over it too)
            f:SetHitRectInsets(side == "LEFT" and -12 or 0, side == "RIGHT" and -12 or 0,
                side == "TOP" and -12 or 0, side == "BOTTOM" and -12 or 0)
            f:SetPoint(side == "RIGHT" and "TOPRIGHT" or side == "BOTTOM" and "BOTTOMLEFT" or "TOPLEFT")
            if side == "TOP" then f:SetPoint("TOPRIGHT", -72, 0)
            else f:SetPoint(side == "LEFT" and "BOTTOMLEFT" or "BOTTOMRIGHT") end
            -- (undocked a plain drag moves the map, as the edge did before these strips lay over it, the user;
            -- docked Ctrl-drag moves the square)
            f:SetScript("OnMouseDown", function(_, button)
                if button ~= "LeftButton" then return end
                if applied then
                    -- (a plain drag moves the docked map too, as its header does and as the border of a
                    -- windowed map: Ctrl-drag was nowhere to be known with the header off, the user,
                    -- 2026-11-15. A few pixels first, so a click on the border stays a click; not while
                    -- the map is locked in place.)
                    if not ns.DockSquareDragStart or (ns.db.mapFrame and ns.db.mapFrame.locked) then return end
                    if IsControlKeyDown() then return ns.DockSquareDragStart() end
                    local x0, y0 = GetCursorPosition()
                    rim:SetScript("OnUpdate", function()
                        if not (applied and IsMouseButtonDown("LeftButton")) then return rim:SetScript("OnUpdate", nil) end
                        local x, y = GetCursorPosition()
                        if math.abs(x - x0) + math.abs(y - y0) < 8 then return end
                        rim:SetScript("OnUpdate", nil)
                        ns.DockSquareDragStart()
                    end)
                elseif ns.MapMoveStart then
                    ns.MapMoveStart()
                end
            end)
            f:SetScript("OnMouseUp", function(_, button)
                if button == "RightButton" and ns.MapFrameMenu then ns.MapFrameMenu() end
                if button == "LeftButton" and not applied and ns.MapMoveStop then ns.MapMoveStop() end
            end)
            f:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                -- (locked, a drag does nothing: say so and how to undo it, not "Drag". A player thought the
                -- update had broken the drag, 2026-11-26)
                local locked = ns.db.mapFrame and ns.db.mapFrame.locked
                if locked then GameTooltip:AddLine("Locked in place: right-click, then unlock the map", 1, 1, 1, true) end
                ns.Hints({ { "Right-click", "the map's menu" }, not locked and { "Drag", "move it" } or nil })
                GameTooltip:Show()
            end)
            f:SetScript("OnLeave", function() GameTooltip:Hide() end)
            rim.sides[i] = f
        end
    end
    local i = Insets(map)
    local s = rim.sides
    s[1]:SetWidth(math.max(7, i[1] + 2))
    s[2]:SetWidth(math.max(7, i[2] + 2))
    s[3]:SetHeight(math.max(7, i[3] + 2))
    s[4]:SetHeight(math.max(7, i[4] + 2))
    -- (undocked too, the user: there in the map's own strata, over its border, so other windows over
    -- the map aren't reached through; and not out over the top, where the header is dragged)
    local border = map.BorderFrame
    for k, f in ipairs(s) do
        if applied then
            f:SetFrameStrata("HIGH")
            f:SetFrameLevel(1000)
        else
            f:SetFrameStrata((border or map):GetFrameStrata())
            f:SetFrameLevel((border or map):GetFrameLevel() + 20)
        end
        -- (the top: docked out over the border; undocked a little out too, short of the header's middle,
        -- and deeper in, as the frame's top edge is thin: too small to hit, the user)
        -- (clearLeft: the dungeon map's view switch sits in the top-left corner. The strip took its
        -- clicks though fstack had the switch on top, the user 2026-11-07: so it starts past it)
        if k == 3 then f:SetHitRectInsets(rim.clearLeft or 0, 0, applied and -12 or -6, applied and 0 or -8) end
    end
    if ns.DungeonButtonsOverRim then ns.DungeonButtonsOverRim() end  -- (the floor arrows and the view switch stay on top)
    rim:Show()
end
-- (the top strip: the dungeon's floor arrows on the header go over it, Dungeon.lua)
function ns.MapRimTop() return rim and rim:IsShown() and rim.sides[3] end
-- the top strip's left end kept clear by px (0: the whole edge), Dungeon.lua's view switch
function ns.MapRimClearLeft(px)
    if not rim or (rim.clearLeft or 0) == px then return end
    rim.clearLeft = px
    local f = rim.sides[3]
    local _, r, t, b = f:GetHitRectInsets()
    f:SetHitRectInsets(px, r, t, b)
end

function ns.DockPlace(map)
    if not applied then
        PlaceRim(map)   -- (the frame's edge takes a right-click undocked too)
        return false
    end
    PlaceRim(map)
    if ns.UpdateClock then ns.UpdateClock() end  -- (it stays by the square when the big map opens)
    local l, r, t = Box():GetLeft(), Box():GetRight(), Box():GetTop()
    if not r then return false end
    RaiseMap(map)
    local k = Box():GetEffectiveScale() / map:GetEffectiveScale()
    local i = Insets(map)
    map:ClearAllPoints()
    if IsBig() then
        local pos = Cfg().bigTR
        -- (every release up to 1.3.1 shipped the creator's own dragged spot as a default, 940 units up:
        -- above the top of any screen 768 high, and it stuck. A player's report, 2026-11-18. The defaults
        -- carry no spot now, and whatever is saved is held on the screen below)
        local u = UIParent:GetEffectiveScale() / map:GetEffectiveScale()
        local x, y
        if pos then
            x, y = pos[1] * u, pos[2] * u
        else
            local out = type(ns.BorderOutset and ns.BorderOutset()) == "number" and ns.BorderOutset() or 0
            x, y = l * k - BIG_GAP - 2 * out, t * k + i[3]
        end
        -- all of it on the screen, as shown (the saved spot stays: the screen's size isn't final at a
        -- load). A map bigger than the screen keeps its top-left on.
        local w, h = map:GetWidth(), map:GetHeight()
        local sw, sh = UIParent:GetWidth() * u, UIParent:GetHeight() * u
        x = math.max(w, math.min(x, sw))
        y = math.min(sh, math.max(y, h))
        map:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", x, y)
        return true
    end
    map:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", r * k + i[2], t * k + i[3])
    return true
end

-- MapControls' edge mover: only the big map, and to its own spot
function ns.DockBigMovable() return IsBig() and true or false end
function ns.DockBigMoved(map)
    local k = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
    if map:GetRight() then
        Cfg().bigTR = { map:GetRight() * k, map:GetTop() * k }
        Cfg().bigPos = nil  -- (the top-left one an earlier version kept)
    end
end

-- The canvas scale at which the minimap's side shows as many yards as the
-- minimap at zoom z (default: its farthest, 0), on the big map too. capInfo:
-- the last working-out, for /bfi check.
local capInfo = "not worked out yet"
local function Yards() return IsIndoors and IsIndoors() and YARDS_IN or YARDS_OUT end

-- Yards across the minimap at zoom z: the game's own view where it tells it (C_Minimap.GetViewRadius,
-- Forever; Era has none), at the zoom it's at, and for the other zooms the table nearest to it, scaled
-- to it. A player's client saw 240 yd where the table said 400, and the blips drifted off our pins
-- (CurseForge, 24 Nov). Measured a frame after the zoom or indoors changes (the game catches up), kept
-- per indoors and outdoors, so the view only moves when the game's really does.
local cal = {}         -- [indoors] = { table, factor }
local calKey, calAt = nil, 0
local function Across(z)
    local list = Yards()
    local inside = list == YARDS_IN
    local c = cal[inside]
    if not c then
        c = { list, 1 }
        cal[inside] = c
    end
    if C_Minimap and C_Minimap.GetViewRadius then
        local zoom, now = Minimap:GetZoom(), GetTime()
        local key = zoom * 2 + (inside and 1 or 0)
        if key ~= calKey then
            calKey, calAt = key, now
        elseif now > calAt then
            calAt = now  -- (once a frame)
            local m = (C_Minimap.GetViewRadius() or 0) * 2
            local o, i = YARDS_OUT[zoom + 1], YARDS_IN[zoom + 1]
            if m > 0 and o and i then
                local b = math.abs(math.log(m / o)) <= math.abs(math.log(m / i)) and YARDS_OUT or YARDS_IN
                local f = m / b[zoom + 1]
                if math.abs(f - 1) < 0.005 then f = 1 end
                if f > 0.25 and f < 4 then c[1], c[2] = b, f end
            end
        end
    end
    return (c[1][(z or 0) + 1] or c[1][1]) * c[2]
end

local function MinimapScale(sc, z)
    local yards = sc.mapID and ns.MapYards and ns.MapYards(sc.mapID)
    local cw = sc.Child and sc.Child:GetWidth()
    -- (the minimap's whole side: a tall shape's box is narrower than what the minimap's yards span)
    local w = Box():GetWidth() / (Fracs()) * Box():GetEffectiveScale() / sc:GetEffectiveScale()
    local across = Across(z)
    local s = yards and cw and cw > 0 and w > 0 and w * yards / (cw * across) or nil
    if not z or z == 0 then
        capInfo = string.format("map %s, %s yd wide, canvas %s, square %s, minimap %d yd: scale %s",
            tostring(sc.mapID), tostring(yards and math.floor(yards)), tostring(cw and math.floor(cw)),
            tostring(math.floor(w)), across, s and string.format("%.2f", s) or "none")
    end
    return s
end

ns.DockMinimapScale = MinimapScale

-- The Lab's patch of blips moves and shrinks the minimap: first the square is held where it is
local boxFrame
function ns.DockHoldSquare(on)
    if on and not box then
        boxFrame = boxFrame or CreateFrame("Frame", nil, UIParent)
        local f = Box()  -- (the minimap, or the docked shape on it)
        local e = f:GetEffectiveScale() / UIParent:GetEffectiveScale()
        boxFrame:ClearAllPoints()
        boxFrame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", f:GetLeft() * e, f:GetBottom() * e)
        boxFrame:SetSize(f:GetWidth() * e, f:GetHeight() * e)
        boxFrame:SetFrameStrata(Minimap:GetFrameStrata())
        box = boxFrame
    elseif not on then
        box = nil
    end
    for _, f in ipairs({ edge, glow, host }) do
        if f then
            f:ClearAllPoints()
            f:SetAllPoints(Box())
        end
    end
    if ns.UpdateClock then ns.UpdateClock() end  -- (it hangs on the square too)
end

-- the minimap zoom nearest to a canvas scale
local function ZoomForScale(sc, s)
    local s0 = MinimapScale(sc)
    if not (s0 and s and s > 0) then return 0 end
    local want = Across(0) * s0 / s  -- yards across at that scale
    local best, z = math.huge, 0
    for i = 1, #YARDS_OUT do
        local y = Across(i - 1)
        if math.abs(y - want) < best then best, z = math.abs(y - want), i - 1 end
    end
    return math.min(z, Minimap:GetZoomLevels() - 1)
end


-- the view kept within the zoom steps after they change (the game's wheel
-- code errored every frame on the big map, a view past its steps likely)
local function KeepInRange()
    local map = BattlefieldMapFrame
    local sc = map and map.ScrollContainer
    if not (sc and ns.ZoomRange and ns.ApplyMapView) then return end
    local lo, hi = ns.ZoomRange(sc)
    local s = sc:GetCanvasScale()
    if not (lo and s) then return end
    if s < lo * 0.999 or s > hi * 1.001 then
        pcall(ns.ApplyMapView, sc, Clamp(s, lo, hi), sc.currentScrollX or 0.5, sc.currentScrollY or 0.5)
    end
end

local function LowerMap(map)
    if not mapWas then return end
    local was = mapWas
    mapWas = nil
    map:SetFrameStrata(was.strata)
    -- (a change of strata leaves the frames inside the map in a muddle: the frame set's corner art lay under
    -- the map's picture after window > docked > drag > window, and a click on the map, which raises it, put
    -- it right: the user, 2026-11-15. The border's levels are held again here (Style.lua ns.HoldBorderLevels,
    -- named ns.ResortBorders); the map itself is not raised: a raise was tried on 15 and 28 Nov and did not hold.
    -- THE CORNERS ARE NOT SOLVED (30 Nov): six tries, none proven. Before touching this, read the card "Map art
    -- over the border corners" (its Tried and Do not lists). Never move the map's or the border's strata or
    -- levels here: the docked minimap's blips hang on them.
    -- Overtaken 30 Nov: this note blamed the raise for the world map's bar showing only on hover (the user,
    -- 29 Nov). A guess: with the raise gone the bar still hid; its own level did it (09d1057a, mended c446bf62).)
    if ns.ResortBorders then ns.ResortBorders() end
    -- (and again once the rest of the undocking is done, and a moment later: the raise above comes before
    -- the buttons go back, the scroll area's strata is set and the rim is placed, and the corners still lay
    -- under the picture after it, the user that day. Not while it has been docked again meanwhile.)
    local function Again()
        if mapWas or not map:IsShown() then return end
        -- (the picture in the map's own strata again: left a strata up, it is over our border whatever
        -- the levels say)
        local sc = map.ScrollContainer
        if sc and sc:GetFrameStrata() ~= map:GetFrameStrata() then sc:SetFrameStrata(map:GetFrameStrata()) end
        if ns.ResortBorders then ns.ResortBorders() end
        if ns.MapViewRefresh then ns.MapViewRefresh() end   -- (the picture's view made again: MapControls.lua)
        if ns.UpdateStyle then pcall(ns.UpdateStyle) end
    end
    C_Timer.After(0, Again)
    C_Timer.After(0.3, Again)
    -- (the dev copy's record: a second after undocking, what draws over the frame's corners, if anything; the
    -- user, 29 Nov, the art over them "after an undocking" the sixth time: Check.lua ns.OverCorners)
    if ns.DevCommands then
        C_Timer.After(1, function()
            if mapWas or not ns.OverCorners then return end
            local ok, text = ns.OverCorners()
            if ok ~= nil then DockLog((ok and "corners clear" or "OVER THE CORNERS") .. ": " .. text) end
        end)
    end
    -- a map you'd never moved hangs off its tab again
    local pos = ns.db.mapFrame.pos
    if not (pos and pos.kind == "topleft") and was.points[1] then
        map:ClearAllPoints()
        for _, p in ipairs(was.points) do map:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    end
end

-- The corner grip while docked: in the corner chosen for this place (dock.gripCorner; bottom left until
-- chosen, since the square grew down and left from its top-right corner), its art turned to match
-- (ns.PlaceMapGrip, BattlefieldInfo.lua). The corner opposite the grip stands still: GripSigns below.
local gripWas
local function PlaceGrip(map)
    local grip = ns.debugFrames.grip
    if not grip then return end
    -- (its "Resize" tooltip off while docked: it came up over the minimap)
    if applied and not gripWas then
        gripWas = { enter = grip:GetScript("OnEnter") }
        grip:SetScript("OnEnter", nil)
        if ns.PlaceMapGrip then ns.PlaceMapGrip() end
    elseif not applied and gripWas then
        grip:SetScript("OnEnter", gripWas.enter)
        gripWas = nil
        if ns.PlaceMapGrip then ns.PlaceMapGrip() end  -- (the window's own corner again)
    end
end
-- which way the docked grip grows the map: +1 right / down, -1 left / up, and its corner's name
local function GripSigns()
    local g = Cfg().gripCorner
    if g ~= "BR" and g ~= "TR" and g ~= "TL" then g = "BL" end
    return (g == "BR" or g == "TR") and 1 or -1, (g == "BL" or g == "BR") and 1 or -1, g
end

-- While the map is big (beside the square), the square keeps a frame of its
-- own: a border of the map's style round the minimap (the game's own style
-- drawn as the dialog one; none: just the rim) and the zone name over it.
-- Our map frame, with its buttons, is the big map meanwhile.
local square
local function SquareFrame()
    if not (applied and IsBig()) then
        if square then square:Hide() end
        return
    end
    if not square then
        square = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
        square:EnableMouse(false)
        square.zone = square:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        for _, e in ipairs({ "ZONE_CHANGED", "ZONE_CHANGED_INDOORS", "ZONE_CHANGED_NEW_AREA" }) do
            square:RegisterEvent(e)
        end
        square:SetScript("OnEvent", function(self) self.zone:SetText(GetMinimapZoneText()) end)
        ns.debugFrames.dockSquare = square
    end
    local b = ns.db.border
    local style = ns.MapBorderStyle and ns.MapBorderStyle() or b.style
    if style == "game" then style = "dialog" end
    local out = ns.DressBorder and ns.DressBorder(square, Box(), style, b.size, b.gap, b.color)
    if not out then
        square:SetBackdrop(nil)
        square:ClearAllPoints()
        square:SetAllPoints(Box())
        out = 3
    end
    square:SetFrameStrata(Minimap:GetFrameStrata())
    square:SetFrameLevel(Minimap:GetFrameLevel() + 2)
    square.zone:ClearAllPoints()
    square.zone:SetPoint("BOTTOM", Box(), "TOP", 0, out + 2)
    square.zone:SetText(GetMinimapZoneText())
    square:Show()
end

-- the map's size, place, grip and zoom steps after a change; time: glide
local function UpdateMap(time)
    local map = BattlefieldMapFrame
    if not map then return end
    if not applied then LowerMap(map) end  -- (docking raises it: DockPlace)
    if ns.RefreshZoomLevels then ns.RefreshZoomLevels() end
    undocking = not applied
    if ns.UpdateMapShape then ns.Safe("Dock UpdateShape", ns.UpdateMapShape, not time, true, time) end
    undocking = nil
    if ns.RestoreMapPosition then ns.RestoreMapPosition() end
    PlaceGrip(map)
    -- the edge mover (MapControls): its hit box covers the square and 14 px
    -- round it, so it took the minimap's clicks (right-click, pings) and showed
    -- its "drag the edge" tooltip over it; the docked map isn't moved anyway
    -- (the big map moves by it, to its own spot: DockBigMoved)
    if ns.mapMover then ns.mapMover:EnableMouse(applied == nil or IsBig() and true or false) end
    if ns.RefreshBigButton then ns.RefreshBigButton() end
    -- (docked, the map's buttons have their own moved places: MapControls Positions)
    if ns.RelayoutMapButtons then ns.RelayoutMapButtons() end
    if host then host:SetShown(applied ~= nil) end
    SquareFrame()
    if ns.ApplyClickThrough then ns.ApplyClickThrough() end  -- (off while docked)
    if ns.UpdateZoneName then ns.UpdateZoneName() end  -- (big: the zone with the sub-zone; ZoneName Compose)
    KeepInRange()
end

-- MapControls SetShape, after a resize: true when it's ours to place. Docked:
-- on the minimap. Undocking: left to RestorePosition, on your saved spot as
-- it was (SetShape keeps a right-half map's right edge by moving that spot,
-- and from the square back to your size that moved it left every time)
function ns.DockShaping(map)
    if undocking then return true end
    return ns.DockPlace(map)
end

-- Faces ------------------------------------------------------------------------

-- The map frame stays open on both faces, so its border, header and buttons
-- frame the minimap too. On the minimap face the map's canvas stays, kept
-- every frame on you at the minimap's own zoom (MinimapFaceView), with its
-- picture see-through: the minimap shows beneath, its tracking blips and all,
-- and our pins lie on it in the same places. The mouse and wheel go through
-- to the minimap (the pins keep theirs, for tooltips). dock.face: "minimap"
-- or "map", kept over a reload; mapOnly: never the minimap face.
local mouseWas  -- the map's and the scroll area's own mouse settings, while it lets them through
local faded = {}  -- [frame] = its own alpha, see-through on the minimap face

-- Inside a dungeon or raid, docked, the X, the map's key and the dungeon map's switch turn to the
-- minimap face and back, Map only or not: the dungeon's art covered the minimap and nothing
-- brought it back (the user, 2026-11-07). Ends as you leave.
local function InDungeon()
    local inside, kind = IsInInstance()
    return inside and (kind == "party" or kind == "raid")
end
-- (and in a cave the cave view covers the square: the game's minimap there has your party on it, the cave
-- view's Minimap button, Cave.lua. "I cannot see my party members in the caves and dungeons", a player, 15 Nov)
local function Inside()
    if InDungeon() then return true end
    return (ns.InCave and ns.InCave()) and true or false
end
local function MinimapFace()
    return applied and ((Cfg().face ~= "map" and not Cfg().mapOnly) or (dungeonMinimap and Inside())) or false
end
ns.DockMinimapFace = MinimapFace  -- (MapControls: no centering of its own meanwhile)

-- On the minimap face the map's view must reach as close as the minimap's closest
-- zoom, or the pins stop lining up past the closest zoom setting (every minimap
-- level was past it: the pins stayed put as the minimap zoomed). MapControls'
-- zoom levels take this as their top meanwhile; nil off the minimap face.
function ns.DockMinimapReach(sc)
    if not (MinimapFace() and sc and Minimap.GetZoomLevels) then return nil end
    return MinimapScale(sc, Minimap:GetZoomLevels() - 1)
end

-- the map picture's frames (as ClearView.lua finds them: the game's art
-- layers, the explored-area pieces, ours), and the map's own arrow and group
-- dots (the minimap draws its own)
local function EachPicture(map, fn)
    for _, layer in ipairs({ map:GetCanvas():GetChildren() }) do
        if layer.layerIndex ~= nil or layer.bfiOwn or layer.pinTemplate == "MapExplorationPinTemplate"
           or layer.pinTemplate == "GroupMembersPinTemplate" then
            fn(layer)
        end
    end
end

-- The game sets its layers' alpha as it zooms and pans, in its own update:
-- set back once a frame, the art flashed through whenever the game ran last
-- (flicker). So each frame's SetAlpha is hooked: while see-through, the
-- alpha the game asks for is kept (for the map face) and 0 set in the same
-- call. New frames (pins made since) are picked up every frame.
local holding = false  -- the picture is held see-through
local hooked = {}
local zeroing = {}     -- [frame] = true: our own SetAlpha(0) on it (not a field on the game's frames)

local function Zero(f)
    zeroing[f] = true
    f:SetAlpha(0)
    zeroing[f] = nil
end

local function HoldAtZero(f, alpha)
    if not holding or zeroing[f] or faded[f] == nil then return end
    faded[f] = alpha
    Zero(f)
end

local function FadePicture(map, on)
    holding = on
    if on then
        EachPicture(map, function(f)
            if faded[f] == nil then faded[f] = f:GetAlpha() end
            if not hooked[f] then
                hooked[f] = true
                hooksecurefunc(f, "SetAlpha", HoldAtZero)
            end
            if f:GetAlpha() ~= 0 then Zero(f) end
        end)
    else
        for f, a in pairs(faded) do f:SetAlpha(a) end
        wipe(faded)
    end
end

-- the whole canvas, pins too: where the game gives no position on the map
-- (instances), nothing on it lines up with the minimap (the world map's city
-- POIs and its zone hover highlight showed through)
local function FadeCanvas(map, on)
    local c = map:GetCanvas()
    if on then
        if faded[c] == nil then faded[c] = c:GetAlpha() end
        if not hooked[c] then
            hooked[c] = true
            hooksecurefunc(c, "SetAlpha", HoldAtZero)
        end
        if c:GetAlpha() ~= 0 then Zero(c) end
    elseif faded[c] ~= nil then
        local a = faded[c]
        faded[c] = nil
        c:SetAlpha(a)
    end
end

-- The cave view (Cave.lua) and the dungeon view (Dungeon.lua) lie over the
-- map area with mouse of their own: on the minimap face see-through and the
-- mouse through, so the real minimap shows in caves and instances too.
local function Overlays() return { cave = ns.caveView, dungeon = ns.dungeonOverlay } end  -- (either may be missing)

local function OverlaysThrough(on)
    for _, f in pairs(Overlays()) do
        f:SetAlpha(on and 0 or 1)
        f:EnableMouse(not on)
        f:EnableMouseWheel(not on)
    end
end

-- Cave.lua: the cave view's zoom scaled to the square's width against your
-- map's (your normal size's scroll area), so it shows as much of the cave
function ns.DockViewFactor(vw)
    local map = BattlefieldMapFrame
    if not (applied and map and ns.MapManualSize and insets) then return 1 end
    local w = ns.MapManualSize()
    local nw = w and w - insets[1] - insets[2]
    if not (nw and nw > 0 and vw and vw > 0) then return 1 end
    return vw / nw
end

local ApplyFaceNow
local function ApplyFace()
    if MinimapFace() and ns.DockPatchOff then ns.DockPatchOff() end
    ApplyFaceNow()
    if ns.MinimapGroundSync then ns.MinimapGroundSync() end  -- (the Lab: our art under the blips)
    -- (the hour's tint looks once a second: art laid for the new side showed its plain colour till then)
    if ns.UpdateMapHour then
        ns.UpdateMapHour()
        C_Timer.After(0, function() ns.UpdateMapHour() end)   -- (a closure: see MapHour.lua's OnMapChanged)
    end
end
ns.DockRefreshFace = ApplyFace
ApplyFaceNow = function()
    local map = BattlefieldMapFrame
    local sc = map and map.ScrollContainer
    if not sc then return end
    if ns.ApplyGroups then ns.ApplyGroups() end  -- (ns.DockQuestiePins)
    if not (ns.MapCollapsed and ns.MapCollapsed()) then sc:Show() end
    OverlaysThrough(MinimapFace())
    if MinimapFace() then
        if not mouseWas then
            mouseWas = { map:IsMouseEnabled(), sc:IsMouseEnabled(), sc:IsMouseWheelEnabled() }
        end
        map:EnableMouse(false)
        sc:EnableMouse(false)
        sc:EnableMouseWheel(false)
        -- (wheeled in with the left button held: the map loses its mouse here and never hears the
        -- button come up, so it would go on panning after the cursor, pins and all)
        local held = sc.mouseButtonInfo and sc.mouseButtonInfo.LeftButton
        if held then held.down = false end
        FadePicture(map, not (ns.DockOurArt and ns.DockOurArt()))
    else
        if mouseWas then
            map:EnableMouse(mouseWas[1])
            sc:EnableMouse(mouseWas[2])
            sc:EnableMouseWheel(mouseWas[3])
            mouseWas = nil
        end
        FadePicture(map, false)
    end
end

-- on the minimap face: the canvas on you at the minimap's zoom (its pins
-- where the minimap's ground is; at a zone's edge the canvas can't go past
-- its art, so pins there sit a little off)
local function MinimapFaceView(map)
    local sc = map.ScrollContainer
    -- (first: in instances there's no position, and the art covered the minimap. The Lab's art under
    -- the blips keeps the picture, lying under the minimap)
    FadePicture(map, not (ns.DockOurArt and ns.DockOurArt()))
    local s = MinimapScale(sc, Minimap:GetZoom())
    -- (the zoom levels made before this face, or for another map: rebuilt to reach it)
    local _, hi = ns.ZoomRange and ns.ZoomRange(sc)
    if s and hi and s > hi * 1.001 and ns.RefreshZoomLevels then ns.RefreshZoomLevels() end
    local pos = C_Map.GetPlayerMapPosition(map:GetMapID(), "player")
    FadeCanvas(map, not (pos and pos.x))
    if not (s and pos and pos.x and ns.ApplyMapView) then return end
    if ns.StopZoomAnim then ns.StopZoomAnim() end  -- (town view's auto-zoom would pull the other way)
    if math.abs(sc:GetCanvasScale() - s) > s * 0.001 or math.abs((sc.currentScrollX or 0) - pos.x) > 1e-5
       or math.abs((sc.currentScrollY or 0) - pos.y) > 1e-5 then
        pcall(ns.ApplyMapView, sc, s, pos.x, pos.y)
    end
end

-- you (the arrow) inside the map's view
local function PlayerInView(map)
    local sc = map.ScrollContainer
    local pos = C_Map.GetPlayerMapPosition(map:GetMapID(), "player")
    local s, cw, ch = sc:GetCanvasScale(), sc.Child and sc.Child:GetWidth(), sc.Child and sc.Child:GetHeight()
    if not (pos and pos.x and s and cw and cw > 0 and ch > 0) then return false end
    local hw, hh = sc:GetWidth() / (cw * s) / 2, sc:GetHeight() / (ch * s) / 2
    return math.abs(pos.x - (sc.currentScrollX or 0.5)) <= hw and math.abs(pos.y - (sc.currentScrollY or 0.5)) <= hh
end

-- the map open (its addon loaded the first time; not in combat)
local function ShowMap()
    local map = BattlefieldMapFrame
    if map and map:IsShown() then return true end
    if not map and InCombat() then return false end
    if ToggleBattlefieldMap then pcall(ToggleBattlefieldMap) end
    return BattlefieldMapFrame and BattlefieldMapFrame:IsShown()
end

-- the map's view as close as the minimap was, on you
local function ViewAtMinimap()
    local map = BattlefieldMapFrame
    local sc = map and map:IsShown() and map.ScrollContainer
    if not (sc and ns.ZoomRange and ns.ApplyMapView) then return end
    if ns.RefreshZoomLevels then ns.RefreshZoomLevels() end
    -- (the closest zoom on the square; the big map zooms closer, so worked out)
    local _, top = ns.ZoomRange(sc)
    local s = MinimapScale(sc) or top
    local pos = C_Map.GetPlayerMapPosition(map:GetMapID(), "player")
    local x, y = 0.5, 0.5
    if pos and pos.x and (pos.x > 0 or pos.y > 0) then x, y = pos.x, pos.y end
    -- (on the zone's useful part with you in it, where following you would glide to anyway: not on the arrow dead
    -- centre and then a pan. The user, 2026-11-22, back from the world map: "We want it to start on the useful
    -- part, not on the player arrow in the middle")
    if s and top and ns.MapZoneClamp then x, y = ns.MapZoneClamp(sc, math.min(s, top), x, y) end
    if s and top then pcall(ns.ApplyMapView, sc, math.min(s, top), x, y) end
end

-- The game redraws the picture's layers only on a zoom: coming back from the
-- see-through minimap face (or the big map growing from it) it showed the
-- minimap until the first wheel click or pan. So a tiny zoom there and back.
local function RedrawPicture(map)
    local sc = map and map.ScrollContainer
    if not (sc and ns.ApplyMapView) then return end
    local s, x, y = sc:GetCanvasScale(), sc.currentScrollX or 0.5, sc.currentScrollY or 0.5
    pcall(ns.ApplyMapView, sc, s * 1.002, x, y)
    C_Timer.After(0, function() pcall(ns.ApplyMapView, sc, s, x, y) end)
end

local function SetFace(face)
    Cfg().face = face
    push = 0
    if glow then glow:Hide() end
    -- (the zoom levels: up to the minimap's closest on its face, your own on the map's)
    if ns.RefreshZoomLevels then ns.RefreshZoomLevels() end
    ApplyFace()
    LiftButtons()
    if face == "map" then RedrawPicture(BattlefieldMapFrame) end
end

-- the map face, as close as the minimap was, on you
local viewDue  -- that view is still to come (a wheel on the map calls it off: OnMapWheel)
local function OpenMap()
    if not ShowMap() then return end
    SetFace("map")
    -- (after the game's own reset and MapControls' recheck of the view)
    viewDue = true
    C_Timer.After(0.15, function()
        if viewDue then
            viewDue = false
            ViewAtMinimap()
        end
    end)
end

-- back to the minimap face, at zoom z (default its farthest, where the map took over)
local function CloseMap(z)
    if Cfg().mapOnly and Inside() and not IsBig() then
        dungeonMinimap = true
        ApplyFace()
        LiftButtons()
        if ns.UpdateDungeon then ns.UpdateDungeon() end  -- (its switch shows the way back)
        return
    end
    if Cfg().mapOnly then
        -- (Map only: never the minimap face; the big map still goes back to the square)
        if IsBig() then
            Cfg().big = false
            UpdateMap()
        end
        return
    end
    if ns.Browsing and ns.Browsing() and ns.BrowseHome then ns.BrowseHome() end
    local wasBig = IsBig()
    SetFace("minimap")
    if wasBig then
        Cfg().big = false
        UpdateMap()
    end
    z = z or 0
    if applied and Minimap:GetZoom() ~= z then Minimap:SetZoom(z) end
    -- (the pins on the new zoom now, not a frame behind the minimap)
    local map = BattlefieldMapFrame
    if applied and map and map.ScrollContainer:IsVisible() then MinimapFaceView(map) end
end
-- (Dungeon.lua: the dungeon map's Minimap button while docked)
function ns.DockShowMinimap(z) CloseMap(z) end

-- back from the minimap face inside a dungeon
local function DungeonMapFace()
    dungeonMinimap = false
    ApplyFace()
    LiftButtons()
    RedrawPicture(BattlefieldMapFrame)
    if ns.UpdateDungeon then ns.UpdateDungeon() end
end
function ns.DockDungeonMinimap() return dungeonMinimap and Inside() and applied and true or false end
function ns.DockToggleDungeonMinimap()
    if ns.DockDungeonMinimap() then DungeonMapFace() else CloseMap() end
end
local leaving = CreateFrame("Frame")
leaving:RegisterEvent("PLAYER_ENTERING_WORLD")
leaving:SetScript("OnEvent", function()
    if dungeonMinimap and not Inside() then DungeonMapFace() end
end)

-- MapControls ToggleBigMap while docked: the big map face, grown from the
-- square's corner, and back to the square (still the map face). At once, not
-- in a glide: each step of one rebuilt the zoom steps and the game faded its
-- picture out and in again, so the map went see-through while it grew. The
-- big map opens on your whole zone (fully zoomed out). Back on the square:
-- your own map again (out of the continent or any map browsed to on the big
-- one) and the view the square had (smallView, with its map: keeping the big
-- map's zoom relative to its size gave another one).
local smallView  -- { scale, scrollX, scrollY, mapID, held, minimapZoom = from the minimap face }

function ns.DockToggleBig()
    if not applied then return end
    -- (the big map from the dungeon's minimap face opened empty, the user: the map face first)
    if dungeonMinimap and DungeonMapFace then DungeonMapFace() end
    local map = BattlefieldMapFrame
    local sc = map and map.ScrollContainer
    if IsBig() then
        Cfg().big = false
        local away = ns.Browsing and ns.Browsing()
        if away and ns.BrowseHome then ns.BrowseHome() end
        UpdateMap()
        local v = smallView
        smallView = nil
        -- went big from the minimap face: back to it, at the zoom it had
        -- (the map at its scale came back as the whole zone)
        if v and v.minimapZoom and not Cfg().mapOnly then
            if ns.ReleaseMapView then ns.ReleaseMapView() end  -- (the big map's zoom-out held it)
            SetFace("minimap")
            if Minimap:GetZoom() ~= v.minimapZoom then Minimap:SetZoom(v.minimapZoom) end
            return
        end
        if v and sc and ns.ApplyMapView then
            -- (after the square's layout rebuilds the zoom steps, and after a
            -- map change settles: it resets the view; a change of zoom, so the
            -- picture is redrawn by it too)
            -- (held as it was: the big map's zoom-out held the view)
            if v[5] and ns.HoldMapView then ns.HoldMapView(map)
            elseif ns.ReleaseMapView then ns.ReleaseMapView() end
            local function Put()
                if map:GetMapID() == v[4] then pcall(ns.ApplyMapView, sc, v[1], v[2], v[3]) end
            end
            for _, t in ipairs(away and { 0.15, 0.35 } or { 0, 0.1 }) do C_Timer.After(t, Put) end
            return
        end
    else
        -- (the Lab's live blips lay the minimap over the square: it went off on its own next tick, so for a
        -- few frames the minimap and its frame showed inside the big map, the user 2026-11-08. Off first)
        if ns.DockPatchOff then ns.DockPatchOff() end
        local wasShown = map and map:IsShown()
        local wasMap = Cfg().face == "map"  -- (from the minimap face the view was following you)
        if Cfg().face ~= "map" then
            if not ShowMap() then return end
            SetFace("map")
        end
        if wasShown and sc then
            -- (on the minimap face the canvas was at the minimap's zoom already)
            smallView = { sc:GetCanvasScale(), sc.currentScrollX or 0.5, sc.currentScrollY or 0.5, map:GetMapID(),
                          wasMap and ns.MapViewHeld and ns.MapViewHeld(),
                          minimapZoom = not wasMap and Minimap:GetZoom() or nil }
        end
        Cfg().big = true
        UpdateMap()
        -- the whole zone, no glide: next frame, and again once the big size's zoom steps are in
        if ns.MapZoomOutFully then
            for _, t in ipairs({ 0, 0.1 }) do C_Timer.After(t, function() ns.MapZoomOutFully(true) end) end
        end
    end
    RedrawPicture(map)
end

-- Buttons ----------------------------------------------------------------------

-- The minimap's buttons (mail, tracking, clock, other addons'...) are its and
-- its cluster's children. Moved onto our host frame, one strata over the map,
-- so the map face doesn't cover them (they keep their anchors, so their
-- places); protected ones (the queue button) can't move, they're lifted to that
-- strata instead. Out of combat only; again after login (addons make theirs
-- late) and on every face switch.
local moved = {}   -- [frame] = its own parent
local lifted = {}  -- [frame] = its own strata
local points = {}  -- [frame] = its own anchors, put back on undocking
local movable = {} -- [frame] = true: holding it moves it (MapControls HoldToMove)
-- (addon buttons, LibDBIcon's: their own left-drag slides them round the minimap's
-- edge toward the cursor, and the two drags together left them well off the
-- pointer. Theirs is off while docked, back on undocking.)
local ownDrag = {} -- [button] = true: has a left-drag of its own
local dragOff = false  -- theirs switched off now
local function OwnDrags(off)
    if dragOff == off then return end
    dragOff = off
    for b in pairs(ownDrag) do
        if off then b:RegisterForDrag() else b:RegisterForDrag("LeftButton") end
    end
end

-- Hold any of them (and its buttons) to move it, as the map's own buttons;
-- saved with the docked set (dock.buttonPos, by its name), placed from the
-- docked frame's corners. Only while docked.
local function MakeMovable(child)
    -- (live Forever's tracking button and mail sit in frames with no name)
    local name = child:GetName() or (MinimapCluster and child == MinimapCluster.Tracking and "MinimapTracking")
        or (MinimapCluster and child == MinimapCluster.IndicatorFrame and "MinimapMail")
    if movable[child] or not name or not ns.HoldToMove then return end
    movable[child] = true
    local key = "minimap:" .. name
    local function Hold(b)
        b.bfiDockOnly, b.bfiMinimapButton = true, true
        ns.HoldToMove(b, key, child)
        if b.RegisterForDrag and b:GetScript("OnDragStart") and not ownDrag[b] then
            ownDrag[b] = true
            if dragOff then b:RegisterForDrag() end  -- (none: ours only)
        end
    end
    if child:IsMouseEnabled() then Hold(child) end
    for _, b in ipairs({ child:GetChildren() }) do
        -- (the mail icon is a plain frame)
        if b:IsObjectType("Button") or b:IsObjectType("DropdownButton") or b == child.MailFrame then Hold(b) end
    end
end

-- another addon's pin on the minimap, not a button: it belongs to the minimap, placed
-- by HereBeDragons. Lifted like a button it drew over the map face and our places fought
-- its own. (Questie's own pool frames count when not in use too: they come back as pins.)
local function IsMapPin(child)
    local name = child:GetName()
    if name and name:find("^QuestieFrame%d") then return true end
    -- (a frame as big as the minimap is a layer of it, not a button: lifted with the buttons,
    -- over the square, it took the clicks on the header's lower half)
    if not child:IsObjectType("Button") and child:GetWidth() >= Minimap:GetWidth() * 0.9
        and child:GetHeight() >= Minimap:GetHeight() * 0.9 then return true end
    if not LibStub then return false end
    for libName, lib in LibStub:IterateLibraries() do
        if libName:find("^HereBeDragons.*%-Pins") and lib.minimapPins and lib.minimapPins[child] then return true end
    end
    return false
end

-- Docked, one set of quest pins, ours on both faces: Questie's minimap icons lie on the real
-- minimap, so they doubled ours on its face, showed through a see-through map on the map's,
-- and a zoom between the faces would swap one set for the other. While docked they wait on a
-- hidden frame, Questie still placing them; undocked they're there.
local pinPark, parking
function ns.DockQuestiePins()
    local lib = LibStub and LibStub("HereBeDragonsQuestie-Pins-2.0", true)
    if not (lib and lib.minimapPins) then return end
    local want = applied ~= nil
    if want == (parking or false) then return end
    if not pinPark then
        pinPark = CreateFrame("Frame", nil, UIParent)
        pinPark:Hide()
        local function New(_, _, icon) if parking then icon:SetParent(pinPark) end end
        hooksecurefunc(lib, "AddMinimapIconWorld", New)  -- (the Map one calls it)
    end
    parking = want
    for icon in pairs(lib.minimapPins) do icon:SetParent(want and pinPark or Minimap) end
end

-- Other addons' buttons stay on the minimap for a while after login: Leatrix Plus's button bag looks
-- through the minimap's children for about 16 s and gathers theirs up (Hunter's Field Guide), and one
-- lifted onto the square before that wasn't found, so it stood on the minimap after undocking, the user
-- 2026-11-08. Lifted after (ADDON_WAIT, the login's last pass below)
local ADDON_WAIT, loginAt = 20, GetTime()
local function AddonsWait(child)
    if GetTime() - loginAt >= ADDON_WAIT or not child:IsObjectType("Button") then return false end
    local name = child:GetName()
    return name and not (issecurevariable and issecurevariable(name)) and true or false
end

function LiftButtons()
    if not (applied and host) or InCombat() then return end
    OwnDrags(true)  -- (docked: holding moves them, their own drag off)
    local map = BattlefieldMapFrame
    if map and mapWas then RaiseMap(map) end
    local over = math.max(map and mapWas and StrataN(map) or 1, StrataN(Box()) + 1)
    local wantN = math.min(#STRATA, over + 1)
    if StrataN(host) ~= wantN then host:SetFrameStrata(STRATA[wantN]) end
    -- never a frame the minimap itself sits in: its cluster keeps it in an
    -- unnamed container, and moving that took the minimap along, up over the
    -- map, the map over it, and so on to TOOLTIP (/bfi check)
    local holds = {}
    local p = Minimap
    while p do holds[p] = true p = p:GetParent() end
    for _, parent in ipairs({ Minimap, MinimapCluster, MinimapBackdrop }) do
        if parent then
            for _, child in ipairs({ parent:GetChildren() }) do
                if not holds[child] and child ~= MinimapBackdrop and child ~= host and not IsMapPin(child)
                   and not (parent == Minimap and AddonsWait(child)) then
                    if child:IsProtected() then
                        if not lifted[child] then lifted[child] = child:GetFrameStrata() end
                        if StrataN(child) ~= wantN then child:SetFrameStrata(STRATA[wantN]) end
                    else
                        moved[child] = parent
                        if not points[child] then
                            points[child] = {}
                            for i = 1, child:GetNumPoints() do points[child][i] = { child:GetPoint(i) } end
                        end
                        child:SetParent(host)
                        MakeMovable(child)
                    end
                end
            end
        end
    end
    ns.PlaceMinimapButtons()
end

-- each moved one at its saved place, else its own (MapControls RelayoutButtons
-- calls this too, after a move or a right-click back)
local function OwnPoints(child)
    local p = points[child]
    if not p then return end
    child:ClearAllPoints()
    for _, q in ipairs(p) do child:SetPoint(q[1], q[2], q[3], q[4], q[5]) end
end

-- Their saved places are from the docked map frame's corners; while the map
-- is big (away from the square) they're placed from a stand-in of the small
-- frame over the square instead, so they stay with the minimap. (Not moved
-- by hand meanwhile: ns.DockButtonMovable.)
local ghost
local function Ghost(map)
    if not ghost then
        ghost = CreateFrame("Frame", nil, UIParent)
        ghost:EnableMouse(false)
    end
    local i = Insets(map)
    local k = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
    ghost:ClearAllPoints()
    ghost:SetPoint("TOPLEFT", Box(), "TOPLEFT", -i[1] * k, i[3] * k)
    ghost:SetPoint("BOTTOMRIGHT", Box(), "BOTTOMRIGHT", i[2] * k, -i[4] * k)
    return ghost
end

-- The game's clock and calendar stand over the minimap's top right, which is over the map's X and
-- arrow once the map lies on it. Docked they go under the square, unless you've held and moved them.
local UNDER = { { "TimeManagerClockButton", -28 }, { "GameTimeFrame", 0 } }
local underHome = {}  -- [frame] = its own anchors
local function RestoreUnder()
    for f, home in pairs(underHome) do
        f:ClearAllPoints()
        for _, q in ipairs(home) do f:SetPoint(q[1], q[2], q[3], q[4], q[5]) end
    end
    wipe(underHome)
end
local function PlaceUnder(saved)
    local map = BattlefieldMapFrame
    local face = applied and map and not IsBig() and (ns.MapFace and ns.MapFace(map) or map)
    if not face then RestoreUnder() return end
    for _, u in ipairs(UNDER) do
        local f = _G[u[1]]
        if f and not (saved and f.bfiMoveKey and saved[f.bfiMoveKey]) then
            if not underHome[f] then
                underHome[f] = {}
                for i = 1, f:GetNumPoints() do underHome[f][i] = { f:GetPoint(i) } end
            end
            f:ClearAllPoints()
            f:SetPoint("TOPRIGHT", face, "BOTTOMRIGHT", u[2], -3)
        end
    end
end

function ns.PlaceMinimapButtons()
    if InCombat() then return end
    local map = BattlefieldMapFrame
    local saved = Cfg().buttonPos
    for child in pairs(moved) do
        local p = saved and child.bfiMoveKey and saved[child.bfiMoveKey]
        if applied and IsBig() and p and map then
            child:ClearAllPoints()
            child:SetPoint(p[1], p[5] and UIParent or Ghost(map), p[2], p[3], p[4])
        elseif not (applied and ns.PlaceMoved and ns.PlaceMoved(child)) then
            -- (the mail's own place is on the square: until you move it, beside it, over the tracking)
            if applied and map and MinimapCluster and child == MinimapCluster.IndicatorFrame then
                child:ClearAllPoints()
                child:SetPoint("CENTER", IsBig() and Ghost(map) or map, "BOTTOMLEFT", -14, 40)
            else
                OwnPoints(child)
            end
        end
    end
    PlaceUnder(saved)
end

-- MapControls HoldToMove: the docked buttons move only while docked; the
-- minimap's not on the big map (their places are from the small frame)
function ns.DockButtonMovable(b)
    return applied ~= nil and not (b.bfiMinimapButton and IsBig())
end

local function LowerButtons()
    if InCombat() then return end
    for child, parent in pairs(moved) do
        child:SetParent(parent)
        OwnPoints(child)
    end
    for child, strata in pairs(lifted) do child:SetFrameStrata(strata) end
    OwnDrags(false)  -- (their own drag back: undocked, it's theirs again)
    wipe(moved)
    wipe(lifted)
    wipe(points)
    RestoreUnder()
end

-- for /bfi check
-- the moved frames that take the mouse: which, where and in what strata (/bfi check: one of
-- them lies over the header's lower half)
function ns.DockMouseFrames()
    local out = {}
    for child, parent in pairs(moved) do
        if child:IsMouseEnabled() and child:IsVisible() and child:GetLeft() then
            local key = "?"
            for k, v in pairs(parent) do if v == child then key = tostring(k) end end
            local e = child:GetEffectiveScale()
            out[#out + 1] = string.format("%s (%s, key %s) %s/%d at %d,%d size %dx%d", child:GetName() or "unnamed",
                child:GetObjectType(), key, child:GetFrameStrata(), child:GetFrameLevel(),
                child:GetLeft() * e, child:GetBottom() * e, child:GetWidth() * e, child:GetHeight() * e)
        end
    end
    table.sort(out)
    return #out > 0 and table.concat(out, "; ") or "none"
end

-- where the minimap and the map's view really sit, in screen pixels, and what the game
-- says the minimap shows against our table (/bfi check: pins off the minimap's ground)
function ns.DockGeometry()
    local map = BattlefieldMapFrame
    local sc = map and map.ScrollContainer
    if not (sc and Minimap:GetLeft() and sc:GetLeft()) then return "no geometry yet" end
    local function Mid(f)
        local e = f:GetEffectiveScale()
        return (f:GetLeft() + f:GetWidth() / 2) * e, (f:GetBottom() + f:GetHeight() / 2) * e, f:GetWidth() * e, f:GetHeight() * e
    end
    local mx, my, mw, mh = Mid(Minimap)
    local sx, sy, sw, sh = Mid(sc)
    local z = Minimap:GetZoom()
    local radius = C_Minimap and C_Minimap.GetViewRadius and C_Minimap.GetViewRadius()
    local pos = C_Map.GetPlayerMapPosition(map:GetMapID(), "player")
    return string.format("zoom %d of %d, %s; minimap mid %.1f,%.1f size %.1fx%.1f; view mid %.1f,%.1f size %.1fx%.1f; "
        .. "game's view across %s yd, ours %.1f (table %.1f); canvas scale %.3f, wanted %s; scroll %.4f,%.4f, you %s",
        z, Minimap:GetZoomLevels() - 1, (IsIndoors and IsIndoors()) and "indoors" or "outdoors", mx, my, mw, mh, sx, sy, sw, sh,
        radius and string.format("%.1f", radius * 2) or "?", Across(z), Yards()[z + 1] or 0, sc:GetCanvasScale(),
        tostring(MinimapScale(sc, z)), sc.currentScrollX or 0, sc.currentScrollY or 0,
        pos and pos.x and string.format("%.4f,%.4f", pos.x, pos.y) or "?")
end

function ns.DockInfo()
    local map = BattlefieldMapFrame
    local names = {}
    for child in pairs(moved) do
        names[#names + 1] = (child:GetName() or "?") .. (child:IsVisible() and "" or " (hidden)")
    end
    for child, was in pairs(lifted) do
        names[#names + 1] = (child:GetName() or "?") .. " " .. was .. ">" .. child:GetFrameStrata()
            .. (child:IsVisible() and "" or " (hidden)")
    end
    table.sort(names)
    local parent = Minimap:GetParent()
    return string.format("%s, face %s%s, size %d, minimap %s/%d (in %s) %s zoom %d, rim %s/%d, buttons %s, map %s; "
        .. "canvas placed again %d times; %d parked; buttons: %s; %s",
        applied and "docked" or "not docked", tostring(Cfg().face),
        (IsBig() and " big" or "") .. (Cfg().mapOnly and " (map only)" or ""), Cfg().size or 0,
        Minimap:GetFrameStrata(), Minimap:GetFrameLevel(), parent and parent:GetName() or "?",
        Minimap:IsVisible() and "shown" or "hidden", Minimap:GetZoom(),
        edge and edge:GetFrameStrata() or "-", edge and edge:GetFrameLevel() or 0,
        host and host:GetFrameStrata() or "-",
        map and (map:GetFrameStrata() .. (map:IsShown() and " shown" or " closed")) or "not loaded",
        canvasFixes, applied and #applied.stashed or 0, #names > 0 and table.concat(names, ", ") or "none", capInfo)
end

-- MapControls SetMapSize, the corner grip while docked (bottom-left): the
-- square's size, or the big map's; a drag left or down grows it. Let go:
-- kept. nil (right-click): back to the default.
local dragBase  -- { w, h, side } at the drag's start
-- The big map: its width and height apart (a drag left: wider, down: taller;
-- its top-right corner stays). Not resized live: each step rebuilt the zoom
-- steps and the game faded its picture out and in (flicker, the map gone, a
-- game error); a gold outline shows the size meanwhile, the map takes it on
-- letting go.
local outline
local function Outline(map, w, h)
    if not outline then
        outline = CreateFrame("Frame", nil, UIParent)
        outline:SetFrameStrata("DIALOG")
        outline:EnableMouse(false)
        Ring(outline, 1, 2, 1, 0.82, 0)
    end
    if not w then outline:Hide() return end
    local k = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
    local i = Insets(map)
    outline:ClearAllPoints()
    -- (from the scroll area's corner that stands still, the one opposite the grip: the map's, in by its
    -- insets. The grip bottom left: the top right, as it always was)
    local sx, sy = GripSigns()
    local x = sx < 0 and (map:GetRight() - i[2]) or (map:GetLeft() + i[1])
    local y = sy > 0 and (map:GetTop() - i[3]) or (map:GetBottom() + i[4])
    outline:SetPoint((sy > 0 and "TOP" or "BOTTOM") .. (sx < 0 and "RIGHT" or "LEFT"), UIParent, "BOTTOMLEFT", x * k, y * k)
    outline:SetSize(w, h)
    outline:Show()
end

local function ResizeBig(map, w, h, dragging)
    local c = Cfg()
    if not w then
        c.bigW, c.bigH = nil, nil
        c.bigSize = BIG_SIZE
    elseif dragging then
        if not dragBase then
            local bw, bh = BigWH()
            dragBase = { w = w, h = h, bw = bw, bh = bh }
        end
        local k = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
        local most = UIParent:GetHeight() * 0.95
        local sx, sy = GripSigns()
        dragBase.nw = math.floor(Clamp(dragBase.bw + sx * (w - dragBase.w) * k, MIN_SIZE * 1.5, UIParent:GetWidth() * 0.95) + 0.5)
        dragBase.nh = math.floor(Clamp(dragBase.bh + sy * (h - dragBase.h) * k, MIN_SIZE * 1.5, most) + 0.5)
        Outline(map, dragBase.nw, dragBase.nh)
        return
    else
        if dragBase and dragBase.nw then
            -- (the big map hangs by its top-right corner, dock.bigTR: with the grip anywhere but bottom
            -- left that corner moves, so the one opposite the grip stands still)
            local sx, sy = GripSigns()
            if (sx > 0 or sy < 0) and map:GetRight() then
                local k = map:GetEffectiveScale() / UIParent:GetEffectiveScale()
                c.bigTR = { map:GetRight() * k + (sx > 0 and dragBase.nw - dragBase.bw or 0),
                            map:GetTop() * k + (sy < 0 and dragBase.nh - dragBase.bh or 0) }
                c.bigPos = nil
            end
            c.bigW, c.bigH = dragBase.nw, dragBase.nh
        end
        dragBase = nil
    end
    Outline(map, nil)
    if ns.UpdateMapShape then ns.Safe("Dock UpdateShape", ns.UpdateMapShape, true, true) end
    RedrawPicture(map)
end

-- Dragged by the header: the square goes where you put it, over Edit Mode's spot and the corner, till
-- the frame's menu sends it back. Not in a fight, so it can't be dragged by accident.
local squareDrag
local squareMover
function ns.DockSquareMoving() return squareDrag ~= nil end
function ns.DockHasSpot() return Cfg().spot ~= nil end
function ns.DockSquareDragStop()
    if not squareDrag then return false end
    squareDrag = nil
    squareMover:SetScript("OnUpdate", nil)
    -- (a spot of your own: "into the screen's top-right corner" no longer says where it is, the user
    -- 2026-11-08)
    if Cfg().spot and Cfg().corner then
        Cfg().corner = false
        if ns.RefreshControls then ns.RefreshControls() end
    end
    Redraw()
    if ns.DockMoveBuffs then ns.Safe("Dock buffs", ns.DockMoveBuffs) end
    return true
end
function ns.DockSquareDragStart()
    if not applied or InCombat() or squareDrag then return end
    if ns.DockPatchOff then ns.DockPatchOff() end
    local e = Box():GetEffectiveScale() / UIParent:GetEffectiveScale()
    local s = UIParent:GetEffectiveScale()
    local x, y = GetCursorPosition()
    squareDrag = { x / s, y / s, Box():GetRight() * e, Box():GetTop() * e }
    squareMover = squareMover or CreateFrame("Frame")
    squareMover:SetScript("OnUpdate", function()
        if not IsMouseButtonDown("LeftButton") then return ns.DockSquareDragStop() end
        local cx, cy = GetCursorPosition()
        local d = squareDrag
        Cfg().spot = { d[3] + cx / s - d[1], d[4] + cy / s - d[2] }
        PlaceMinimap()
        ns.DockPlace(BattlefieldMapFrame)
    end)
end
function ns.DockSpotReset()
    Cfg().spot = nil
    if ns.FOREVER then Cfg().corner = false end   -- (the setting isn't offered there: the minimap's spot means it)
    PlaceMinimap()
    -- (the map over it too, as the drag does: it blinked at the minimap's spot and stayed till a Ctrl-drag)
    if BattlefieldMapFrame then ns.DockPlace(BattlefieldMapFrame) end
    Redraw()
    if ns.DockMoveBuffs then ns.Safe("Dock buffs", ns.DockMoveBuffs) end
end

-- The minimap kept under the square (once a second, docked, out of a fight, not while the patch of blips
-- holds it). Another addon moving or sizing it after the dock did left the blips and the minimap's arrow
-- away from the square, or a second minimap beside it (two players, 11 and 19 Nov). Put back when it has
-- moved; an addon that keeps holding it (a third move within half a minute) has it, and the map follows it
-- there instead, so the two never fight every second (a flicker, and the map's work each time).
function W.KeepUnder()
    local kept = W.kept   -- n: put back; heldBy: who holds it; at: the last move seen
    if not applied or box or InCombat() or squareDrag or dragBase or editing then return end
    if not W.Moved() then return end
    local now = GetTime()
    kept.at = now
    if not kept.heldBy then
        local t = kept.times
        t[#t + 1] = now
        while #t > 3 do table.remove(t, 1) end
        -- (only another addon is given in to: the game moving it, its layout at login say, is put back always)
        local who = #t == 3 and now - t[1] < 30 and W.LastMover(now - 30)
        if not who then
            kept.n = kept.n + 1
            PlaceMinimap()
            UpdateMap()
            return
        end
        kept.heldBy = who
    end
    W.Remember()
    UpdateMap()   -- (the map over the minimap where the other addon holds it)
end

-- The UI scale comes in seconds after a load, and not always with a size change (the clock came back at
-- 0.64 of its spot, the user 2026-11-08; a player's docked map crept toward the middle after a reload):
-- docked, the square is placed again when UIParent's or the minimap's scale changes. Twice a second
do
    local scaleWatch, last, wait, ticks = CreateFrame("Frame"), nil, 0, 0
    scaleWatch:SetScript("OnUpdate", function(_, dt)
        wait = wait - dt
        if wait > 0 then return end
        wait = 0.5
        if not applied then last = nil return end
        local now = UIParent:GetEffectiveScale() .. ":" .. Minimap:GetEffectiveScale()
        if last == nil then last = now end
        if now ~= last then
            if InCombat() or squareDrag or dragBase then return end   -- (later: tried again)
            last = now
            ns.Safe("Dock scale", function()
                PlaceMinimap()   -- (its size too: the square stays the size you set)
                UpdateMap()      -- (and the map over it now, not at the next login pass)
                Redraw()
            end)
            return
        end
        ticks = ticks + 1
        if ticks % 2 == 0 then ns.Safe("Dock keep", W.KeepUnder) end
    end)
end

-- /waymark check: what a stranger's setup does to the docked minimap (the docked pass, 2026-11-24)
function ns.DockStrangerInfo()
    local c, mm = Cfg(), Minimap
    local out = {}
    local function Spot(p) return type(p) == "table" and p[1] and string.format("%.0f,%.0f", p[1], p[2] or 0) or "none" end
    out[#out + 1] = { "docked settings", string.format("on %s, shape %s, size %s, corner %s, spot %s, big map's spot %s, "
        .. "Waymark size %.2f, rotate kept %s", tostring(c.on), tostring(c.shape), tostring(c.size), tostring(c.corner),
        Spot(c.spot), Spot(c.bigTR), ns.AddonScale(), tostring(WaymarkCharDB and WaymarkCharDB.dockRotate or false)) }
    local cont = mm:GetParent()
    local clu = MinimapCluster
    local asked = SideOnMinimap() * mm:GetEffectiveScale()
    out[#out + 1] = { "minimap's scale and side", string.format("UI %.3f; minimap %.3f, in %s %.3f, cluster %.3f; effective %.3f; "
        .. "side asked %.1f px, on screen %.1f x %.1f px; square %s",
        UIParent:GetEffectiveScale(), mm:GetScale(), cont and (cont:GetName() or "unnamed") or "none",
        cont and cont.GetScale and cont:GetScale() or 0, clu and clu:GetScale() or 0, mm:GetEffectiveScale(),
        asked, mm:GetWidth() * mm:GetEffectiveScale(), mm:GetHeight() * mm:GetEffectiveScale(),
        Box():GetWidth() and string.format("%.1f x %.1f px", Box():GetWidth() * Box():GetEffectiveScale(),
            Box():GetHeight() * Box():GetEffectiveScale()) or "?") }
    local held = {}
    for _, f in ipairs({ mm, cont, clu }) do
        if f and f.IsClampedToScreen then
            held[#held + 1] = (f == mm and "minimap" or f == clu and "cluster" or "its parent") .. " "
                .. (f:IsClampedToScreen() and "yes" or "no")
        end
    end
    out[#out + 1] = { "minimap held on the screen", table.concat(held, ", ") }
    out[#out + 1] = { "minimap kept under the square", string.format("put back %d times; held by %s%s",
        W.kept.n, W.kept.heldBy or "nobody", W.kept.at and string.format("; last moved %.0f s ago", GetTime() - W.kept.at) or "") }
    local list = {}
    for _, m in pairs(W.movers) do list[#list + 1] = m end
    table.sort(list, function(a, b) return a.at > b.at end)
    local said = {}
    for i = 1, math.min(6, #list) do
        local m = list[i]
        said[i] = string.format("%s %s x%d (%.0f s ago)", m.who, m.what, m.n, GetTime() - m.at)
    end
    out[#out + 1] = { "who else moved the minimap", #said > 0 and table.concat(said, "; ") or "nobody" }
    return out
end

-- The shape changed (dock.shape): the mask, the minimap's place, and all that hangs on the square
-- measured again. Out of combat only; else when the fight ends.
function ns.DockApplyShape()
    if not applied then return end
    if InCombat() then pending = true return end
    ns.ApplyDock()   -- (squared afresh: the mask, its place, the map over it)
    if ns.UpdateClock then ns.UpdateClock() end
end

-- DockPatch.lua: the patch of blips is a plain square, never cut (full), and the shape's mask back after
function ns.DockPatchMask(full)
    if applied then Minimap:SetMaskTexture(full and SQUARE_MASK or Mask()) end
end

function ns.DockResize(map, w, h, dragging)
    if IsBig() then return ResizeBig(map, w, h, dragging) end
    local c = Cfg()
    local key, default = "size", SIZE
    local reSpot   -- the square's new top-right, when the grip's corner moves it (below)
    if not w then
        c[key] = default
    elseif dragging then
        if not dragBase then dragBase = { w = w, h = h, side = c[key] or default } end
        local sx, sy = GripSigns()
        local grow = math.max(sx * (w - dragBase.w), sy * (h - dragBase.h)) * map:GetEffectiveScale() / UIParent:GetEffectiveScale()
        -- (an outline while the corner's dragged, as the big map does: the square and all that hangs
        -- on it change once, on release. Live, the map flickered at every pixel)
        dragBase.side2 = math.floor(Clamp(dragBase.side + grow, MIN_SIZE, MAX_SIZE) + 0.5)
        local side = dragBase.side2 * ns.AddonScale()
        local fw, fh = Fracs()
        Outline(map, side * fw, side * fh)
        return
    else
        if dragBase and dragBase.side2 then
            -- (the square hangs by its top-right corner. With the grip anywhere but bottom left that
            -- corner moves, so the one opposite the grip stands still: the square gets a spot of its own,
            -- as when it is dragged by its header. Its sides grow with the size, whatever its shape)
            local sx, sy = GripSigns()
            local r = dragBase.side and dragBase.side > 0 and dragBase.side2 / dragBase.side or 1
            if (sx > 0 or sy < 0) and r ~= 1 and Box():GetRight() and not InCombat() then
                local e = Box():GetEffectiveScale() / UIParent:GetEffectiveScale()
                reSpot = { Box():GetRight() * e + (sx > 0 and Box():GetWidth() * e * (r - 1) or 0),
                           Box():GetTop() * e + (sy < 0 and Box():GetHeight() * e * (r - 1) or 0) }
            end
            c[key] = dragBase.side2
        end
        dragBase = nil
    end
    Outline(map, nil)
    if key == "size" then
        if InCombat() then pending = true return end
        if ns.DockPatchOff then ns.DockPatchOff() end
        local s = SideOnMinimap()
        ns.dockOwnMove = true
        Minimap:SetSize(s, s)
        ns.dockOwnMove = nil
        if reSpot then
            c.spot = reSpot
            if c.corner then c.corner = false end   -- (a spot of your own, as DockSquareDragStop)
            PlaceMinimap()
            ns.DockPlace(map)
        else
            -- (the docked shape: the band changed with the size. Placed every time: where it is now is what
            -- the dock keeps it at, KeepUnder)
            PlaceMinimap()
        end
    end
    if ns.UpdateMapShape then ns.Safe("Dock UpdateShape", ns.UpdateMapShape, true, true) end
    -- (the square's size sets the scale that matches the minimap: on you at it, step by step)
    if MinimapFace() then ns.Safe("Dock resize view", MinimapFaceView, map) end
    if not dragging then
        if key == "size" then Redraw() end
        if ns.DockMoveBuffs then ns.Safe("Dock buffs", ns.DockMoveBuffs) end
        if ns.RefreshControls then ns.RefreshControls() end  -- (the Size slider)
    end
end

-- The wheel and the double-click --------------------------------------------------

-- the wheel on the minimap: in / out a zoom; out past the farthest, the map
local function OnMinimapWheel(_, delta)
    if not (applied and Cfg().wheel) then return end
    -- (another addon zooming it on the wheel too: the zoom has moved already,
    -- so we don't zoom it again, and only count the clicks past the end)
    local before = lastZoom
    if delta > 0 then
        push = 0
        if Minimap:GetZoom() == before then
            Minimap:SetZoom(math.min(before + 1, Minimap:GetZoomLevels() - 1))
        end
    elseif before > 0 then
        push = 0
        if Minimap:GetZoom() == before then Minimap:SetZoom(before - 1) end
    elseif ns.HomeIsArt and ns.HomeIsArt() then
        push = 0  -- (in a dungeon or cave its map opens on its button, not the wheel)
    elseif not IsBig() and Push() then  -- (the big map is open beside it already)
        OpenMap()
    end
    lastZoom = Minimap:GetZoom()
end

-- the wheel on the docked map: in at the minimap's scale or closer, the
-- minimap at the zoom nearest the map's. A step in stops at that scale, and the
-- friction's clicks hold the view there (the game's wheel has moved it already, and
-- each click took you further from the minimap's farthest zoom). Only with you in view
-- (else it would jump to you from where you'd panned to); not on the big map (only
-- its key or arrow makes it small again), not with map only on.
local function OnMapWheel(_, delta)
    viewDue = false  -- (still wheeling out from the minimap: it would pull you back in)
    if not (applied and Cfg().wheel and delta > 0) or IsBig() or Cfg().mapOnly then
        if delta < 0 then push = 0 end
        return
    end
    if ns.Browsing and ns.Browsing() then return end  -- (another map: Browse.lua's)
    local map = BattlefieldMapFrame
    if not PlayerInView(map) then push = 0 return end
    local sc = map.ScrollContainer
    if not atTop then
        local s0 = MinimapScale(sc)
        if s0 and sc.targetScale and sc.targetScale > s0 then sc:SetZoomTarget(s0) end
        return
    end
    sc:SetZoomTarget(topS)
    sc:SetPanTarget(topX, topY)
    if Push(true) then CloseMap(ZoomForScale(sc, topS)) end
end

-- a double-click on the map face (two clicks, not drags): back to the minimap
local downX, downY, lastClick = 0, 0, 0
local function OnMapDown(_, button)
    if button == "LeftButton" then downX, downY = GetCursorPosition() end
end
-- (map only, or the big map, where it stays the map: back on you at the
-- minimap's farthest zoom, followed again, with a flash)
local function OnMapUp(_, button)
    if not applied or button ~= "LeftButton" or Cfg().face ~= "map" then return end
    local x, y = GetCursorPosition()
    if math.abs(x - downX) + math.abs(y - downY) > 6 then lastClick = 0 return end  -- (a drag)
    local now = GetTime()
    if now - lastClick > DOUBLE_CLICK then lastClick = now return end
    lastClick = 0
    if Cfg().mapOnly or IsBig() then
        if ns.Browsing and ns.Browsing() and ns.BrowseHome then ns.BrowseHome() end
        if ns.ReleaseMapView then ns.ReleaseMapView() end
        ViewAtMinimap()
        Blink(1, 2)
    else
        CloseMap()
    end
end

-- the cave and dungeon views take the map's double-click too (they cover it)
local overlaysHooked = {}
local function HookOverlays()
    for _, f in pairs(Overlays()) do
        if not overlaysHooked[f] then
            overlaysHooked[f] = true
            f:HookScript("OnMouseDown", OnMapDown)
            f:HookScript("OnMouseUp", function(self, button) ns.Safe("Dock double-click", OnMapUp, self, button) end)
        end
    end
end

-- A drag on the minimap face: once the cursor has moved, the map face takes
-- over at the zoom it's at (the canvas is there already) and the drag pans it
-- until the button is let go; the view then stays where you put it. Out of
-- combat (the minimap's own mouse-up, its ping, is set aside meanwhile).
local press   -- { x, y }: the left button went down on the minimap face there
local drag    -- { x, y, scrollX, scrollY, scale }: the pan under way
local upWas   -- the minimap's OnMouseUp, set aside during the drag

-- (No right-click to the map face: a right-click that just missed a pin dropped you
-- out of the minimap's zoom, the user. The wheel, a drag and its button do it.)
local function OnMinimapDown(_, button)
    if not MinimapFace() then return end
    -- (clicks here reach the minimap, not the map's Browse: an ink mark's or a quest
    -- ground's menu is asked for here. Not with a modifier, as on the map.)
    if button == "RightButton" and not IsModifierKeyDown() then
        -- (a frame later: the menu closes on any press, this one too)
        C_Timer.After(0, function()
            ns.Safe("Dock menus", function()
                if not (ns.InkMenuAt and ns.InkMenuAt()) and ns.QuestGroundMenuAt then ns.QuestGroundMenuAt() end
            end)
        end)
    elseif button == "LeftButton" and not InCombat() then
        press = { GetCursorPosition() }
    end
end

local function Drag(map)
    local sc = map.ScrollContainer
    if press then
        if not IsMouseButtonDown("LeftButton") then press = nil return end
        local x, y = GetCursorPosition()
        if math.abs(x - press[1]) + math.abs(y - press[2]) < DRAG then return end
        drag = { press[1], press[2], sc.currentScrollX or 0.5, sc.currentScrollY or 0.5, sc:GetCanvasScale() }
        press = nil
        upWas = Minimap:GetScript("OnMouseUp")
        Minimap:SetScript("OnMouseUp", nil)
        SetFace("map")
        -- (the press began on the minimap: the map gets no mouse-up without its mouse-down)
        sc:EnableMouse(false)
        if ns.HoldMapView then ns.HoldMapView(map) end
    end
    if not drag then return end
    if not IsMouseButtonDown("LeftButton") then
        drag = nil
        sc:EnableMouse(true)
        if ns.HoldMapView then ns.HoldMapView(map) end
        -- (a frame later: the mouse-up goes by first)
        C_Timer.After(0, function()
            if upWas and not InCombat() then Minimap:SetScript("OnMouseUp", upWas) end
            upWas = nil
        end)
        return
    end
    local child = sc.Child
    local px = child and child:GetWidth() * child:GetEffectiveScale()  -- (the canvas on screen, pixels)
    local py = child and child:GetHeight() * child:GetEffectiveScale()
    if not (px and px > 0 and py > 0 and ns.ApplyMapView) then return end
    local x, y = GetCursorPosition()
    -- (the canvas follows the cursor: the view's centre moves the other way; y runs down the map)
    pcall(ns.ApplyMapView, sc, drag[5], drag[3] - (x - drag[1]) / px, drag[4] + (y - drag[2]) / py)
end

-- The Battlefield Map's own key (Shift+M) does nothing while docked: its keys
-- are bound over to a button that does nothing (as Tracker.lua's quest log
-- key). Out of combat only (bindings can't change in a fight: after it then).
-- Set on docking and at login, not on every UPDATE_BINDINGS: the override
-- itself fires that.
local noKey = CreateFrame("Button", "WaymarkDockNoKey", UIParent)
local keyPending
local MAP_KEYS = { "TOGGLEBATTLEFIELDMINIMAP", "TOGGLEBATTLEFIELDMAP" }

local function BlockMapKey()
    if InCombat() then keyPending = true return end
    keyPending = nil
    ClearOverrideBindings(noKey)
    if not applied then return end
    for _, action in ipairs(MAP_KEYS) do
        for _, key in ipairs({ GetBindingKey(action) }) do
            SetOverrideBindingClick(noKey, false, key, "WaymarkDockNoKey")
        end
    end
end

-- Apply ------------------------------------------------------------------------

function ns.ApplyDock()
    if not (ns.db and Minimap) then return end
    -- (docked is the map, always: since 2026-11-06 the minimap side isn't a choice. Set here too, as
    -- a setup or a character's settings can bring old values)
    Cfg().mapOnly, Cfg().face = true, "map"
    -- (Forever offers no corner setting since 8 Nov; 1.2.0 to 1.2.2 shipped it on, and a saved one kept early
    -- players' squares in the screen's corner with no row to undo it: the minimap's spot there, 2026-11-24)
    if ns.FOREVER and Cfg().corner then Cfg().corner = false end
    if BattlefieldMapFrame and not logHooked then
        logHooked = true
        BattlefieldMapFrame:HookScript("OnHide", function() if applied then DockLog("hidden while docked") end end)
    end
    if InCombat() then pending = true return end
    pending = nil
    -- (docked afresh: the minimap is put back under the square again, whoever held it before)
    W.kept.heldBy = nil
    wipe(W.kept.times)
    if Cfg().on then
        if applied then
            IconsToShape()
            -- a new size, or the wheel switched: square it afresh
            LowerButtons()
            Unsquare()
        end
        Square()
        ShowMap()  -- (our frame stays round the minimap)
    else
        LowerButtons()
        Unsquare()
        Cfg().big = false
    end
    UpdateMap()
    PlaceMinimap()  -- (now the map's insets and header are known)
    if applied then UpdateMap() end
    LiftButtons()
    ApplyFace()
    if ns.LayoutToggles then ns.LayoutToggles() end  -- (docked, the strip's own edge: Options.lua)
    BlockMapKey()
    if ns.RefreshViewGlow then ns.RefreshViewGlow() end  -- (the dock button's, Options.lua)
    if ns.DockHookBuffs then ns.DockHookBuffs() end
    ns.Safe("Dock buffs", ns.DockMoveBuffs)
end

-- Buffs out of the way ----------------------------------------------------------
-- The game's buffs and weapon enchants sit in the screen's top-right corner, left of
-- where the minimap is. A square grown bigger (or the map open beside it) would lie
-- over them: while docked they move left, both by the same step so they keep their
-- order, to end 10 px left of the leftmost of the square and the map near the top.
-- Back where the game had them once undocked. Never in a fight (waits for its end).
local BUFF_FRAMES = { "BuffFrame", "TemporaryEnchantFrame" }
local buffHome = {}   -- [frame] = { points, right, top } as the game had it (UIParent units)
local buffBusy, buffWaiting

local function UIUnits(f)
    return f:GetEffectiveScale() / UIParent:GetEffectiveScale()
end

local function BuffRestore(f)
    local h = buffHome[f]
    if not h then return end
    buffBusy = true
    f:ClearAllPoints()
    for _, p in ipairs(h.points) do f:SetPoint(p[1], p[2], p[3], p[4], p[5]) end
    buffBusy = nil
    buffHome[f] = nil
end

function ns.DockMoveBuffs()
    if InCombat() then buffWaiting = true return end
    buffWaiting = nil
    -- the left edge of what's docked near the top of the screen (nil: nothing)
    local left
    if applied then
        local top = UIParent:GetTop()
        -- (the square alone: the big map opens over them for a moment, they don't jump aside for it)
        for _, f in ipairs({ Box(), not IsBig() and BattlefieldMapFrame or nil }) do
            if f and f:IsVisible() and f:GetLeft() and f:GetTop() then
                local k = UIUnits(f)
                if f:GetTop() * k > top - 160 then
                    local l = f:GetLeft() * k
                    left = left and math.min(left, l) or l
                end
            end
        end
    end
    -- how far the furthest right of them must move
    local frames, over = {}, 0
    for _, name in ipairs(BUFF_FRAMES) do
        local f = _G[name]
        if f and f.GetPoint and f:GetRight() then
            frames[#frames + 1] = f
            if left then
                if not buffHome[f] then
                    local h = { points = {}, right = f:GetRight() * UIUnits(f), top = f:GetTop() * UIUnits(f) }
                    for i = 1, f:GetNumPoints() do h.points[i] = { f:GetPoint(i) } end
                    buffHome[f] = h
                end
                over = math.max(over, buffHome[f].right - (left - 10))
            end
        end
    end
    for _, f in ipairs(frames) do
        local h = buffHome[f]
        if left and over > 0 and h then
            buffBusy = true
            f:ClearAllPoints()
            f:SetPoint("TOPRIGHT", UIParent, "TOPRIGHT",
                (h.right - over - UIParent:GetRight()) / f:GetScale(), (h.top - UIParent:GetTop()) / f:GetScale())
            buffBusy = nil
        else
            BuffRestore(f)
        end
    end
end

-- (the game puts them back now and then: after it, ours again)
-- (on ns: ApplyDock, above it in the file, calls it)
local buffHooked
function ns.DockHookBuffs()
    if buffHooked then return end
    buffHooked = true
    for _, name in ipairs(BUFF_FRAMES) do
        local f = _G[name]
        if f and f.SetPoint then
            hooksecurefunc(f, "SetPoint", function()
                if buffBusy or not applied then return end
                buffHome[f] = nil  -- (where the game wants it now: its new home)
                C_Timer.After(0, function() ns.Safe("Dock buffs", ns.DockMoveBuffs) end)
            end)
        end
    end
    -- the square or the map changing size, opening or closing
    for _, f in ipairs({ Minimap, BattlefieldMapFrame }) do
        if f then
            for _, s in ipairs({ "OnSizeChanged", "OnShow", "OnHide" }) do
                f:HookScript(s, function()
                    if applied or next(buffHome) then
                        C_Timer.After(0, function() ns.Safe("Dock buffs", ns.DockMoveBuffs) end)
                    end
                end)
            end
        end
    end
end

-- the BFI_DOCK key
function ns.ToggleDock()
    -- (the world map up: closed its own way first, so nothing is left big after docking; the switch's report)
    -- (lent to the world map: closing it docks again, and that is the key's whole answer. Read before the close,
    -- which clears it: the critic's find, 2026-11-22, the map docked and undocked in one press)
    local lent = ns.db.mapFrame.dockLent
    if ns.CloseWorldMap then ns.CloseWorldMap() end
    if lent then return end
    Cfg().on = not Cfg().on
    ns.ApplyDock()
    if ns.UpdateQuickButton then ns.UpdateQuickButton() end  -- (the dock button)
    if ns.RefreshControls then ns.RefreshControls() end
end

-- Setup ------------------------------------------------------------------------

-- The map face's view over a reload: the map opens afresh and the game shows
-- the whole zone, so the view (map, zoom, centre, held or following) is kept
-- on logout (dock.lastView) and put back once the world is in, on the same
-- map; elsewhere, the minimap's farthest zoom on you. (The minimap face sets
-- its own view anyway.)
local function SaveLastView()
    local map = BattlefieldMapFrame
    local sc = map and map.ScrollContainer
    if not (applied and sc and map:IsShown() and not MinimapFace()) then Cfg().lastView = nil return end
    Cfg().lastView = { map:GetMapID(), sc:GetCanvasScale(), sc.currentScrollX or 0.5, sc.currentScrollY or 0.5,
                       ns.MapViewHeld and ns.MapViewHeld() or false }
end

local function RestoreLastView()
    local map = BattlefieldMapFrame
    local sc = map and map:IsShown() and map.ScrollContainer
    if not (applied and sc and ns.ApplyMapView) or MinimapFace() then return end
    local v = Cfg().lastView
    if v and v[1] == map:GetMapID() then
        if v[5] and ns.HoldMapView then ns.HoldMapView(map) end
        pcall(ns.ApplyMapView, sc, v[2], v[3], v[4])
    elseif not IsBig() then
        ViewAtMinimap()
    end
end

-- the minimap side: at login, map or no map
local events = CreateFrame("Frame")
local restored  -- (the view is put back once per login)
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        Minimap:HookScript("OnMouseWheel", function(self, delta)
            ns.Safe("Dock minimap wheel", OnMinimapWheel, self, delta)
        end)
        Minimap:HookScript("OnMouseDown", OnMinimapDown)
        -- (a /reload with the dock lent to the world map, MapControls' WorldFromDock: docked again first)
        if ns.DockLentBack then ns.DockLentBack() end
        if Cfg().on and not ns.standBy then ns.ApplyDock() end
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- the minimap draws its new size once the world is in; buttons other
        -- addons made since; the header placed by now
        for _, t in ipairs({ 0.5, 3, ADDON_WAIT + 1 }) do
            C_Timer.After(t, function()
                if not applied or InCombat() then return end
                Redraw()
                PlaceMinimap()
                UpdateMap()
                LiftButtons()
            end)
        end
        -- (after the map has opened and settled; again in case the game reset it)
        if not restored then
            restored = true
            for _, t in ipairs({ 0.6, 1.5 }) do C_Timer.After(t, RestoreLastView) end
        end
    elseif event == "PLAYER_LOGOUT" then
        SaveLastView()
    elseif pending then
        ns.ApplyDock()
    else
        LiftButtons()  -- (asked for in combat)
        if keyPending then BlockMapKey() end
        if buffWaiting then ns.Safe("Dock buffs", ns.DockMoveBuffs) end
    end
end)

-- the canvas has a place on screen; docked, if it lost one, it's placed again first
function ns.DockCanvasPlaced(sc)
    if not sc.Child or sc.Child:GetLeft() then return true end
    if applied and ns.ApplyMapView then
        canvasFixes = canvasFixes + 1
        pcall(ns.ApplyMapView, sc, sc:GetCanvasScale(), sc.currentScrollX or 0.5, sc.currentScrollY or 0.5)
    end
    return sc.Child:GetLeft() ~= nil
end

-- The wheel can land between two of the ticker's checks, and the game's wheel code
-- measures the cursor from the canvas (MapCanvas_ScrollContainerMixin.lua:195).
-- Must run before anything hooks the wheel: SetScript drops hooks.
function ns.GuardMapWheel(map)
    local sc = map.ScrollContainer
    local gameWheel = sc and sc:GetScript("OnMouseWheel")
    if not gameWheel then return end
    sc:SetScript("OnMouseWheel", function(self, ...)
        if ns.DockCanvasPlaced(self) then return gameWheel(self, ...) end
    end)
end

-- the map side, once the Battlefield Map's addon has loaded
function ns.SetupDock(map)
    local sc = map.ScrollContainer
    if not sc then return end
    sc:HookScript("OnMouseWheel", function(self, delta)
        ns.Safe("Dock map wheel", OnMapWheel, self, delta)
    end)
    sc:HookScript("OnMouseDown", OnMapDown)
    sc:HookScript("OnMouseUp", function(self, button) ns.Safe("Dock double-click", OnMapUp, self, button) end)
    -- (its insets are only known after a layout pass)
    sc:HookScript("OnSizeChanged", function() if applied then ns.DockPlace(map) end end)
    -- Docked, the canvas can lose its place on screen (its GetLeft nil) while you
    -- pan, resize or move a minimap button; the game's own update measures the
    -- cursor from it and errored (MapCanvas_ScrollContainerMixin.lua:748). The
    -- ticker below places it again, but may run after the game's update: so the
    -- same check here, first.
    local gameUpdate = sc:GetScript("OnUpdate")
    if gameUpdate then
        sc:SetScript("OnUpdate", function(self, ...)
            if applied and not ns.DockCanvasPlaced(self) then return end  -- (still nowhere: skip the game's this frame)
            return gameUpdate(self, ...)
        end)
    end
    -- docked, the frame stays: closing the map (its key, its X) switches faces
    -- instead. (Not when its parent hid it, e.g. the whole UI hidden: then
    -- it's still "shown" itself.)
    map:HookScript("OnHide", function(self)
        push = 0
        if not applied or self:IsShown() then return end
        C_Timer.After(0, function()
            if not applied or self:IsShown() then return end
            self:Show()
            if ns.DockDungeonMinimap() then DungeonMapFace()
            elseif Cfg().face == "map" then CloseMap() else OpenMap() end
        end)
    end)
    map:HookScript("OnShow", function() ApplyFace() end)
    -- (Map only: no button any more, its setting on the Minimap replacement page)
    HookOverlays()  -- (Cave.lua and Dungeon.lua set theirs up just before)
    -- every frame: the wheel needs to know where the zoom stood before it
    local ticker = ns.TimedFrame("Dock tick", map)
    local since = 0
    ticker:SetScript("OnUpdate", function(_, dt)
        if not applied then atTop = false return end
        -- (out of the cave on the minimap face: no event says so, a dungeon's is PLAYER_ENTERING_WORLD above. A
        -- second out first: at a cave's mouth "indoors" can flicker)
        if dungeonMinimap and not Inside() then
            W.outAt = W.outAt or GetTime()
            if GetTime() - W.outAt > 1 then
                W.outAt = nil
                DungeonMapFace()
            end
        else
            W.outAt = nil
        end
        Drag(map)
        if MinimapFace() then
            atTop = false
            if sc:IsVisible() then MinimapFaceView(map) end
        else
            local s0 = MinimapScale(sc)
            topS = sc.targetScale or sc:GetCanvasScale()
            topX, topY = sc.targetScrollX or sc.currentScrollX or 0.5, sc.targetScrollY or sc.currentScrollY or 0.5
            atTop = s0 and topS >= s0 * 0.98 or false
        end
        -- Scrolling the big map, the canvas lost its place on screen (its
        -- GetLeft nil): the game's wheel and click code errored on it and
        -- the map froze until a pan placed the canvas again. Placed again
        -- here the same way (the view as it is); counted for /bfi check.
        if applied and sc:IsVisible() and sc.Child and not sc.Child:GetLeft() and ns.ApplyMapView then
            canvasFixes = canvasFixes + 1
            pcall(ns.ApplyMapView, sc, sc:GetCanvasScale(), sc.currentScrollX or 0.5, sc.currentScrollY or 0.5)
        end
        since = since + dt
        if applied and since > 0.25 then
            since = 0
            KeepInRange()
        end
    end)
    if applied then
        UpdateMap()
        PlaceMinimap()
        UpdateMap()
        LiftButtons()
        ApplyFace()
    end
end

-- Edit Mode: the game's minimap box is the cluster, which the docked square isn't in. While
-- Edit Mode is open the square keeps up with the box (PlaceMinimap), and the corner
-- setting goes off, you've picked a place. (Nothing to save: the layout keeps the box.)
if ns.FOREVER and EventRegistry and MinimapCluster then
    local watch = CreateFrame("Frame")
    watch:Hide()
    local x0, y0, enterAt
    local function Follow()
        if not applied or InCombat() then return end
        local c = MinimapCluster
        local l, t, s = c:GetLeft(), c:GetTop(), c:GetEffectiveScale()
        if not (l and t) then return end
        local x, y = l * s, t * s
        -- (Edit Mode puts the box at its layout as it opens: that's not you moving it)
        if not x0 or (editing and GetTime() - (enterAt or 0) < 0.5) then x0, y0 = x, y return end
        if math.abs(x - x0) < 0.5 and math.abs(y - y0) < 0.5 then return end
        x0, y0 = x, y
        -- (the box moved by hand: it's in charge now, not the spot from the header's drag)
        if Cfg().spot then Cfg().spot, clusterWas = nil, nil end
        if Cfg().corner then
            Cfg().corner = false
            if ns.RefreshControls then ns.RefreshControls() end
        end
        PlaceMinimap()
        UpdateMap()
    end
    watch:SetScript("OnUpdate", function() ns.Safe("Dock Edit Mode", Follow) end)
    EventRegistry:RegisterCallback("EditMode.Enter", function()
        editing = true  -- (a square moved by its header keeps the cluster: the box shows where it is)
        x0, y0, enterAt = nil, nil, GetTime()
        watch:Show()
    end, watch)
    EventRegistry:RegisterCallback("EditMode.Exit", function()
        watch:Hide()
        editing = nil
        -- (leaving without saving puts the box back: a frame later, it's there)
        -- Your own spot (the header's drag) stays unless you moved the box while in Edit Mode: the game
        -- putting the box back at its layout as Edit Mode closes isn't a move of yours (it dropped the
        -- spot and the square jumped down to the box, the user 2026-11-08)
        C_Timer.After(0, function()
            if not Cfg().spot then ns.Safe("Dock Edit Mode", Follow) end
            ns.Safe("Dock Edit Mode", PlaceMinimap)  -- (the cluster back with the square)
        end)
    end, watch)
    -- (the layout placing the cluster, as it does at login, takes it from the square: what it set
    -- is what we keep now, and the cluster goes back to the square a frame later)
    local again
    hooksecurefunc(MinimapCluster, "SetPoint", function()
        if clusterMoving or editing or not clusterWas or again then return end
        clusterWas = nil
        again = true
        C_Timer.After(0, function()
            again = nil
            ns.Safe("Dock Edit Mode", PlaceMinimap)
        end)
    end)
end

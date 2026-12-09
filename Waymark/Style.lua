local _, ns = ...

-- The map's look: its border (the game's own, or classic dialog, gold, tooltip,
-- wood, a thin line or none), and the frame opacity of the border and header.

-- A file the client has? (GetFileIDFromPath where it exists; else assume so)
local function HasFile(path)
    if not GetFileIDFromPath then return true end
    local ok, id = pcall(GetFileIDFromPath, path)
    return not ok or id ~= nil
end

-- Border ------------------------------------------------------------------

-- size: the edge's thickness at 100%; overlap: how much of it lies over the map
-- (these edge files leave the inner part of the edge see-through, so less
-- overlap leaves a gap between the map and the visible frame)
local BORDERS = {
    dialog  = { edge = "Interface\\DialogFrame\\UI-DialogBox-Border", size = 24, overlap = 0.6 },
    gold    = { edge = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border", size = 24, overlap = 0.6, fallback = "dialog" },
    tooltip = { edge = "Interface\\Tooltips\\UI-Tooltip-Border", size = 14, overlap = 0.5 },
    wood    = { edge = "Interface\\AchievementFrame\\UI-Achievement-WoodBorder", size = 36, overlap = 0.55, fallback = "dialog" },
    line    = { edge = "Interface\\Buttons\\WHITE8X8", size = 1, overlap = 0 },
}
ns.BORDER_STYLES = BORDERS

local COLORS = {
    natural = { 1, 1, 1 },
    gold    = { 1, 0.82, 0.35 },
    bronze  = { 0.80, 0.55, 0.30 },
    silver  = { 0.78, 0.80, 0.86 },
    dark    = { 0.28, 0.26, 0.24 },
}

local border
local hidden = {}  -- the game's border pieces we've hidden: [region] = true
local outset       -- how far our border reaches outside the map area (nil: the game's border)

-- for the header: how far outside the map area the frame reaches (nil when it's
-- the game's own border, which sits on the map frame's edge), and the frame
-- level to stay above
function ns.BorderOutset() return outset end
function ns.BorderLevel()
    local lvl = 0
    if border and border:IsShown() then lvl = border:GetFrameLevel() end
    return lvl
end

-- The level of a border of ours round the map: over the scroll area, which draws all the map's art and
-- pins at its own level, whatever levels they carry inside it. Our borders are the map's children, in
-- the map's strata; the game's BorderFrame is in HIGH, so its level alone says nothing about the art:
-- it stayed 2 while the scroll area's rose, and the art lay over our corners till a reload (the user,
-- 2026-11-14). And over the pictures laid on the map area, the dungeon map and the cave view (area + 5000,
-- their own layers up to + 60): the Stockade's parchment lay over the frame's corners, the user's shot
-- that day. Under those views' buttons (+ 5100), the hover label (+ 5500) and the search (+ 5700); the
-- map's own buttons and header are in HIGH.
function ns.MapBorderLevel(map)
    local level = (map.BorderFrame or map):GetFrameLevel() + 1
    local sc = map.ScrollContainer
    if sc then level = math.max(level, math.min(sc:GetFrameLevel() + 5090, 9090)) end
    return level
end

-- Borders kept at that level while the map is open (ours, the Lab's frame sets): the levels can move
-- with no word to us, so a look twice a second, and a level set only when it's wrong.
-- And never in a lower strata than the scroll area (the art): docked, the map goes under the minimap and its
-- frame's parts are put back to the strata they had when that began (Dock.lua DockMapUnder); after docking and
-- undocking our corners could be left a strata below the art, the level alone no help (the user, 2026-11-26:
-- "the frames cornerpieces are hidden under the mapart when docking/undocking"). Only our own frames are moved.
local STRATA_N = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6, FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
-- The frames inside a kept one too (the frame set's corners lie on a frame inside the border, FrameSets.lua
-- ns.LabFrame): a change of strata leaves them in a muddle (Dock.lua LowerMap), and only the border itself
-- was held, so the corners could stay under the art until something raised the map: a click on its header
-- put them back (the user, 2026-11-27: "undocking, or just clicking docked map STILL sometimes puts mapart
-- over my border corners. Leftclick on header brings header/border back on top").
local function HoldInside(f)
    local s, l = STRATA_N[f:GetFrameStrata()] or 0, f:GetFrameLevel()
    local changed = false
    for _, c in ipairs({ f:GetChildren() }) do
        if (STRATA_N[c:GetFrameStrata()] or 0) < s then c:SetFrameStrata(f:GetFrameStrata()) changed = true end
        if c:GetFrameLevel() <= l then c:SetFrameLevel(l + 1) changed = true end
        if HoldInside(c) then changed = true end
    end
    return changed
end
-- (28 and 29 Nov, taken out the same evening: the map raised, then our border frames moved out of their strata and back,
-- after a strata change or whenever the hold below put a level back, so the art's stale draw order would sort again.
-- The raise put the map over the world map's bar; the strata move ran on every drag by the header, which raises the
-- map, and with it the whole picture and its pins went missing till a /reload (the user, 29 Nov: "clicking header
-- hides the mapart now", "Why would this start happening now suddenly?"). The corners under the art are open again.)
local noPlace = false
local kept = {}
function ns.KeepBorderLevel(f) kept[f] = true end
local function HoldBorderLevels(map)
    local want = ns.MapBorderLevel(map)
    local sc = map.ScrollContainer
    local art = sc and sc:GetFrameStrata()
    local changed = false
    for f in pairs(kept) do
        if f:IsShown() then
            if art and (STRATA_N[f:GetFrameStrata()] or 0) < (STRATA_N[art] or 0) then f:SetFrameStrata(art) changed = true end
            if f:GetFrameLevel() ~= want then f:SetFrameLevel(want) changed = true end
            if HoldInside(f) then changed = true end
        end
    end
    -- (the dev copy's dock record: the map shown with no place on the screen, as the user's check of 28 Nov saw it
    -- when the docked map "closed on its own": Dock.lua ns.DockLog)
    local placed = map:GetLeft() ~= nil
    if not placed and map:IsShown() and not noPlace and ns.DockLog then ns.DockLog("shown with no place on the screen") end
    noPlace = not placed
end
ns.HoldBorderLevels = function() local map = BattlefieldMapFrame; if map then HoldBorderLevels(map) end end
ns.ResortBorders = ns.HoldBorderLevels   -- (Dock.lua's undocking: the hold, at once)

-- the game's own border art (not its close button)
local function ShowGameBorder(map, show)
    local bf = map.BorderFrame
    if not bf then return end
    for _, r in ipairs({ bf:GetRegions() }) do
        if show and hidden[r] then
            r:SetAlpha(1)
            hidden[r] = nil
        elseif not show and r:GetAlpha() > 0 then
            r:SetAlpha(0)
            hidden[r] = true
        end
    end
    for _, child in ipairs({ bf:GetChildren() }) do
        if child ~= bf.CloseButton then
            if show and hidden[child] then
                child:SetAlpha(1)
                hidden[child] = nil
            elseif not show and child:GetAlpha() > 0 then
                child:SetAlpha(0)
                hidden[child] = true
            end
        end
    end
end

-- c: { style, color } (the map's border settings, or the header's)
local function BorderColor(c)
    if c.color == "class" then
        local _, class = UnitClass("player")
        local cc = class and (C_ClassColor and C_ClassColor.GetClassColor(class) or RAID_CLASS_COLORS[class])
        if cc then return cc.r, cc.g, cc.b end
    end
    local col = COLORS[c.color] or COLORS.natural
    if c.style == "line" and c.color == "natural" then return 0, 0, 0 end
    return col[1], col[2], col[3]
end

-- A border of one of our styles round `frame` (any frame with BackdropTemplate):
-- style, size (thickness), gap (pixels further out), color. Returns how far it
-- reaches outside the frame, or nil if the style is none or unknown.
function ns.DressBorder(edgeFrame, frame, style, size, gap, color)
    local def = BORDERS[style]
    if def and def.fallback and not HasFile(def.edge) then def = BORDERS[def.fallback] end
    if not def then
        edgeFrame:Hide()
        return nil
    end
    local px = math.max(1, math.floor(def.size * (size or 1) + 0.5))
    local out = math.max(0, math.floor(px * (1 - def.overlap) + 0.5) + (gap or 0))
    edgeFrame:SetBackdrop({ edgeFile = def.edge, edgeSize = px })
    edgeFrame:SetBackdropBorderColor(BorderColor({ style = style, color = color }))
    edgeFrame:ClearAllPoints()
    edgeFrame:SetPoint("TOPLEFT", frame, "TOPLEFT", -out, out)
    edgeFrame:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", out, -out)
    edgeFrame:Show()
    return out
end

-- the border as the settings ask for it now: its style, size and gap in one word
function ns.StyleKey()
    local c = ns.db.border
    return tostring(ns.MapBorderStyle()) .. "|" .. tostring(c.size) .. "|" .. tostring(c.gap)
end

function ns.UpdateStyle()
    local map = BattlefieldMapFrame
    if not (border and map) then return end
    local c = ns.db.border
    local area = ns.MapFace(map)  -- (the map area, or what's left of it collapsed: Collapse.lua)

    local style = ns.MapBorderStyle()
    local def = BORDERS[style]
    if def and def.fallback and not HasFile(def.edge) then def = BORDERS[def.fallback] end
    ShowGameBorder(map, style == "game")
    outset = style ~= "game" and 0 or nil
    -- (ZoneName.lua: the border the header measures itself against is the real one from here. Which border
    -- it is goes with it: a premade look sets the header before the border, and a header turned in between
    -- measured itself against the border of the look before.)
    ns.styleApplied = ns.StyleKey()
    if def then
        local size = math.max(1, math.floor(def.size * (c.size or 1) + 0.5))
        -- gap: your own nudge, out from (or in over) the map
        local out = math.floor(size * (1 - def.overlap) + 0.5) + (c.gap or 0)
        outset = math.max(0, out)
        border:SetBackdrop({ edgeFile = def.edge, edgeSize = size })
        border:SetBackdropBorderColor(BorderColor({ style = style, color = c.color }))
        border:ClearAllPoints()
        border:SetPoint("TOPLEFT", area, "TOPLEFT", -out, out)
        border:SetPoint("BOTTOMRIGHT", area, "BOTTOMRIGHT", out, -out)
        border:SetFrameLevel(ns.MapBorderLevel(map))
        border:Show()
    else
        border:Hide()
    end
    if ns.UpdateZoneName then ns.UpdateZoneName() end  -- the header sits on the frame's edge
    if ns.ApplyQuestFrame then ns.ApplyQuestFrame() end  -- (it can take the map's border)
    ns.ApplyFrameAlpha()
    if ns.GripFollowBorder then ns.GripFollowBorder() end  -- (the corner grip sits in the frame's corner)
end

-- Frame opacity (ns.FrameAlpha): our border, the game's own border frame (it
-- holds the close X too) and the header. The buttons take it in their fader
-- (Options). The game sets its border frame's alpha with the map's own opacity
-- (RefreshAlpha), so this runs again after that.
function ns.ApplyFrameAlpha()
    local map = BattlefieldMapFrame
    if not (border and map) then return end
    local a = ns.FrameAlpha()
    -- (clear view's border fading in for town and city view)
    local e = ns.ClearViewBorderAlpha and ns.ClearViewBorderAlpha() or 1
    border:SetAlpha(a * e)
    -- (a frame set's border, Frames.lua: it is the map's border when one is picked, and the slider passed it
    -- by. "frame opacity slider doesnt actually reduce frame opacity", the user 2026-11-15)
    if ns.debugFrames.labBorder then ns.debugFrames.labBorder:SetAlpha(a * e) end
    -- (the game's border frame holds the close X: faded only when it's the border drawn)
    -- (any other style: it holds only the close X, a button, and buttons no longer follow this slider)
    if map.BorderFrame then map.BorderFrame:SetAlpha(ns.MapBorderStyle() == "game" and a * e or 1) end
    -- (clear view can show the header only under the mouse, or not at all)
    local h = ns.ClearViewHeaderAlpha and ns.ClearViewHeaderAlpha() or 1
    if ns.debugFrames.header then ns.debugFrames.header:SetAlpha(a * h) end
end

-- Setup -----------------------------------------------------------------------

function ns.SetupStyle(map)
    border = CreateFrame("Frame", nil, map, "BackdropTemplate")
    border:Hide()

    ns.debugFrames.border = border
    ns.KeepBorderLevel(border)
    local watch, since = CreateFrame("Frame", nil, map), 0   -- (the map's child: runs only while it's open)
    watch:SetScript("OnUpdate", function(_, dt)
        since = since + dt
        if since < 0.5 then return end
        since = 0
        HoldBorderLevels(map)
    end)

    map:HookScript("OnShow", ns.UpdateStyle)
    if map.RefreshAlpha then hooksecurefunc(map, "RefreshAlpha", ns.ApplyFrameAlpha) end
    ns.UpdateStyle()
end

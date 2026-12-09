local _, ns = ...
local GetCoinTextureString = GetCoinTextureString or ns.GetCoinTextureString
local GetItemInfo = GetItemInfo or ns.GetItemInfo
local GetItemQualityColor = GetItemQualityColor or ns.GetItemQualityColor

local PLAIN_ICON = "Interface\\GossipFrame\\AvailableQuestIcon"
local TURNIN_ICON = "Interface\\GossipFrame\\ActiveQuestIcon"

-- Questie's small corner badge on quests started by an item or an object
local STARTER_OVERLAYS = {
    itemFromMonster = "Interface/AddOns/Questie/Icons/loot_overlay.png",
    itemFromObject  = "Interface/AddOns/Questie/Icons/loot_overlay.png",
    Object          = "Interface/AddOns/Questie/Icons/object_overlay.png",
}

BFIQuestiePinMixin = CreateFromMixins(MapCanvasPinMixin)

function BFIQuestiePinMixin:OnLoad()
    if self.UseFrameLevelType then
        -- our own level, registered last in SetupFrameLevels so it sits above everything
        pcall(self.UseFrameLevelType, self, "PIN_FRAME_LEVEL_BFI_QUESTIE")
    end
end

-- settings for whichever Questie group this pin currently shows
local function Cfg(pin)
    return ns.db and ns.db[pin.bfiGroup or "questie"] or {}
end

-- Red/orange/yellow/green/gray, as the game colours quest levels
-- (not the game's on Forever: asked with a level it gave gold for every quest, Questie's green ones too)
local function DifficultyColor(level)
    if GetQuestDifficultyColor and not ns.FOREVER then
        local ok, c = pcall(GetQuestDifficultyColor, level)
        if ok and c and c.r then return c.r, c.g, c.b end
    end
    local diff = level - UnitLevel("player")
    if diff >= 5 then return 1, 0.1, 0.1 end
    if diff >= 3 then return 1, 0.5, 0.25 end
    if diff >= -2 then return 1, 0.82, 0 end
    local green = GetQuestGreenRange and GetQuestGreenRange() or 8
    if -diff <= green then return 0.25, 0.75, 0.25 end
    return 0.5, 0.5, 0.5
end
ns.QuestDifficultyColor = DifficultyColor

-- The game's cursor art as an icon: Media\CursorMask.tga hides the mouse
-- pointer's tip in its top-left corner (on: masked; cropR / cropB: how much of
-- the art's width / height is drawn, so the mask lines up with the whole art).
-- Off takes the mask away again (pins and tracker lines are reused).
local CURSOR_MASK = ns.MEDIA .. "CursorMask"
function ns.CursorMask(owner, tex, on, cropR, cropB)
    if not (owner.CreateMaskTexture and tex.AddMaskTexture) then return end
    local m = tex.bfiMask
    if on then
        if not m then
            m = owner:CreateMaskTexture()
            m:SetTexture(CURSOR_MASK, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
            tex.bfiMask = m
        end
        local w, h = tex:GetSize()
        m:ClearAllPoints()
        -- (the whole art drawn: tied to all four corners, nothing to work out;
        -- a size set on a scaled map pin's mask didn't line up)
        if (cropR or 1) >= 1 and (cropB or 1) >= 1 then
            m:SetAllPoints(tex)
        elseif w and w > 0 and h and h > 0 then
            m:SetPoint("TOPLEFT", tex, "TOPLEFT")
            m:SetSize(w / (cropR or 1), h / (cropB or 1))
        else
            m:SetAllPoints(tex)
        end
        if not tex.bfiMasked then
            tex:AddMaskTexture(m)
            tex.bfiMasked = true
        end
    elseif m and tex.bfiMasked then
        tex:RemoveMaskTexture(m)
        tex.bfiMasked = false
    end
end

-- Difficulty colours as they sit on the map's parchment: yellow is left to the
-- icon's own gold (nil), and the others are toned down: pure red and green
-- glare on the paper. Returns r, g, b, or nil for "as drawn".
function ns.SoftQuestColor(r, g, b)
    if r > 0.9 and g > 0.75 and b < 0.35 then return nil end   -- yellow: your level
    if g > r and g > b then return 0.45, 0.78, 0.32 end        -- green: easy
    if r > 0.9 and g < 0.3 then return 0.80, 0.34, 0.24 end    -- red: dangerous, muted brick
    if r > 0.9 and g < 0.75 then return 0.92, 0.58, 0.30 end   -- orange: hard, warm amber
    return r, g, b                                             -- grey (trivial) as it is
end

-- When the map places a pin it sets right-click pass-through (SetPassThroughButtons),
-- which the game blocks in combat for addon pins ("action only available to the
-- Blizzard UI"). The Battlefield Map is used a lot in combat, so skip it there; the
-- only cost is that right-clicking our pin in combat doesn't reach the map underneath.
-- (Same fix as Hunter's Field Guide.)
-- (our pins keep their right-click: it's the pin's menu, Controls.lua, not the map's zoom out)
function ns.SafePassthrough(self, ...)
    if InCombatLockdown and InCombatLockdown() then return end
    if not (MapCanvasPinMixin and MapCanvasPinMixin.CheckMouseButtonPassthrough) then return end
    local keep = {}
    for i = 1, select("#", ...) do
        local b = select(i, ...)
        if b ~= "RightButton" then keep[#keep + 1] = b end
    end
    MapCanvasPinMixin.CheckMouseButtonPassthrough(self, unpack(keep))
end
BFIQuestiePinMixin.CheckMouseButtonPassthrough = ns.SafePassthrough

-- A quest's link into chat, as shift-click does everywhere in the game: only with chat open.
-- true if it went in. title: when the game doesn't know the quest (not in your log)
function ns.LinkQuestInChat(id, title)
    local edit = ChatEdit_GetActiveWindow and ChatEdit_GetActiveWindow()
    if not (edit and id and ChatEdit_InsertLink) then return false end
    if C_QuestLog and C_QuestLog.GetTitleForQuestID then title = C_QuestLog.GetTitleForQuestID(id) or title end
    local level = ns.QuestLevelOf and ns.QuestLevelOf(id) or 0
    ChatEdit_InsertLink(string.format("|cffffff00|Hquest:%d:%d|h[%s]|h|r", id, level, title or ("Quest " .. id)))
    return true
end

-- A TomTom arrow to a pin (again on the same one: off). x, y: 0-1 on the pin's map
local tomtomUid, tomtomAt
function ns.PinArrow(pin, title, x, y)
    if not (TomTom and TomTom.AddWaypoint) then return end
    local map = pin.GetMap and pin:GetMap()
    local mapID = map and map:GetMapID()
    x, y = x or pin.normalizedX, y or pin.normalizedY
    if tomtomUid and TomTom.RemoveWaypoint then
        pcall(TomTom.RemoveWaypoint, TomTom, tomtomUid)
        tomtomUid = nil
        if tomtomAt == pin then tomtomAt = nil return end
    end
    if not (mapID and x and y) then return end
    local ok, uid = pcall(TomTom.AddWaypoint, TomTom, mapID, x, y, { title = title or "", from = "Waymark" })
    if ok then tomtomUid, tomtomAt = uid, pin end
end

-- A pin's menu (right-click on a thing, Controls.lua): its own rows, then a TomTom
-- arrow. title: the arrow's name
function ns.PinMenu(pin, items, title)
    items = items or {}
    if TomTom and TomTom.AddWaypoint and pin.normalizedX then
        items[#items + 1] = { "TomTom arrow here", function() ns.PinArrow(pin, title) end }
    end
    if #items > 0 and ns.QuillMenu then ns.QuillMenu(items) end
end

-- the hint lines every pin of ours ends with (before them: the pin's own)
function ns.PinHints(own)
    own = own or {}
    own[#own + 1] = { "Right-click", "its menu" }
    ns.Hints(own)
end

-- A faint golden glow behind a pin (the tracker's hovered quest, Tracker.lua);
-- made on first use, on our pins and the game's objective markers alike
local GLOW = "Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight"
function ns.PinGlow(pin, on)
    local g = pin.bfiGlow
    if not on then
        if g then g:Hide() end
        return
    end
    if not g then
        g = pin:CreateTexture(nil, "BACKGROUND", nil, -8)
        g:SetBlendMode("ADD")
        g:SetPoint("CENTER")
        pin.bfiGlow = g
    end
    -- (the Lab's quest marks on: the map's own warm light, soft and round, the painter's names' glow, not the minimap
    -- button's yellow disc. The user, 29 Nov: "A glow is fine. Can we improve the glow?")
    local w, h = pin:GetSize()
    if ns.ToldMapOn and ns.ToldMapOn("on") then
        g:SetTexture((ns.MARKS_MEDIA or ns.LAB_MEDIA or (ns.MEDIA .. "Lab\\")) .. "GroundGlow")
        g:SetVertexColor(1, 0.84, 0.5, 0.7)
        g:SetSize(w * 2.6, h * 2.6)
    else
        g:SetTexture(GLOW)
        g:SetVertexColor(1, 0.8, 0.3, 0.75)
        g:SetSize(w * 2.2, h * 2.2)
    end
    g:Show()
end

function BFIQuestiePinMixin:ApplyCurrentAlpha()
    self:SetAlpha(ns.PinAlpha(self.bfiGroup or "questie"))
end

-- A quest that starts from a dropped item has one "!" a map, at the busiest camp of its monsters
-- (QuestData.lua). While the pointer is on it, the other camps show faintly: the pin's own icon,
-- drawn on the map's sheet, gone when the pointer leaves (the user 2026-11-17: no setting for it).
local CAMP_ALPHA, CAMP_MAX = 0.4, 80
local campHolders = {}  -- [canvas] = { frame, textures }
local function ShowCamps(pin, on)
    local map = pin.GetMap and pin:GetMap()
    local canvas = map and map.GetCanvas and map:GetCanvas()
    if not canvas then return end
    local h = campHolders[canvas]
    local camps = on and pin.icon and pin.icon.camps
    if not camps then
        if h then h.frame:Hide() end
        return
    end
    if not h then
        h = { frame = CreateFrame("Frame", nil, canvas), tex = {} }
        h.frame:SetAllPoints(canvas)
        -- (pins are pooled and the map redraws under the pointer: the camps go by themselves when
        -- their mark is gone, is another quest's now, or the pointer has left it)
        h.frame:SetScript("OnUpdate", function(f)
            local o = h.owner
            if not (o and o:IsVisible() and o.icon == h.icon and o:IsMouseOver()) then f:Hide() end
        end)
        campHolders[canvas] = h
    end
    h.owner, h.icon = pin, pin.icon
    h.frame:SetFrameLevel(math.max(pin:GetFrameLevel() - 1, 1))
    local cw, ch = canvas:GetSize()
    local w, hgt = pin:GetSize()
    local s = pin:GetScale()
    local src = pin.Icon
    local atlas = src.GetAtlas and src:GetAtlas()
    local n = math.min(#camps, CAMP_MAX)
    for i = 1, n do
        local t = h.tex[i]
        if not t then
            t = h.frame:CreateTexture(nil, "ARTWORK")
            h.tex[i] = t
        end
        if atlas then
            t:SetAtlas(atlas)
        else
            t:SetTexture(src:GetTexture())
            t:SetTexCoord(src:GetTexCoord())
        end
        t:SetDesaturated(src:IsDesaturated())
        t:SetVertexColor(src:GetVertexColor())
        t:SetAlpha(CAMP_ALPHA)
        t:SetSize(w * s, hgt * s)
        t:ClearAllPoints()
        t:SetPoint("CENTER", canvas, "TOPLEFT", camps[i][1] * cw, -camps[i][2] * ch)
        t:Show()
    end
    for i = n + 1, #h.tex do h.tex[i]:Hide() end
    h.frame:SetAlpha(pin:GetAlpha())
    h.frame:Show()
end

-- After one of our pins is rescaled: pin offsets are in the pin's own scaled
-- units, so it's re-anchored. (Every pin type's ApplyCurrentScale ends with this.)
function ns.ReanchorPin(pin, map)
    -- (Classic Era: the game rescales pins not placed yet, and placing one without
    -- its map or a position errors in the game's own code)
    if not ns.FOREVER and not (map and pin.normalizedX) then return end
    if pin.ApplyCurrentPosition then
        pin:ApplyCurrentPosition()
    elseif pin.normalizedX then
        pin:SetPosition(pin.normalizedX, pin.normalizedY)
    end
end

-- The Battlefield Map shrinks pins (globalPinScale 0.6), leaving ~10px icons that
-- pixel snapping renders unevenly. Keep a fixed on-screen size of our own instead.
function BFIQuestiePinMixin:ApplyCurrentScale()
    local map = self:GetMap()
    local canvasScale = map and map.GetCanvasScale and map:GetCanvasScale() or 1
    if not canvasScale or canvasScale <= 0 then canvasScale = 1 end
    self:SetScale(ns.PinScale(self.bfiGroup or "questie", Cfg(self).scale) / canvasScale)  -- (PinScale: town view, small map)
    ns.ReanchorPin(self, map)
end

-- a quest icon's look (its icon set, the giver's level colour, a spot's quest colour), for our
-- pins and Cave.lua's minimap-style caves; true when it's drawn plain (no Questie badges)
function ns.DressQuestIcon(owner, tex, group, icon)
    local isGiver = group == "questie"
    local cfg = ns.db and ns.db[group] or {}
    -- icon sets for givers and turn-ins: Questie's or the modern map atlases
    -- (the gossip "!" and "?" stand in where neither is there)
    local isTurnin = group == "turnins"
    local set = (isGiver or isTurnin) and (cfg.iconSet or "questie") or "questie"
    -- (Questie's icons without Questie installed: the modern "!" for givers,
    -- the classic "?" for turn-ins; modern falls back to classic below where
    -- the client has no such atlas)
    if set == "questie" and (isGiver or isTurnin) and not icon.kind then set = isGiver and "modern" or "classic" end
    local modern = set == "modern" and (isGiver and "QuestNormal" or "QuestTurnin")
    if modern and not (C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(modern)) then
        set = "classic"
    end
    -- (Questie's set without Questie installed: the classic icons, no badges)
    local plain = set ~= "questie" or not (ns.QuestieArt and ns.QuestieArt())
    if set == "modern" then
        tex:SetAtlas(modern)
    elseif set == "classic" then
        tex:SetTexture(isTurnin and TURNIN_ICON or PLAIN_ICON)
        tex:SetTexCoord(0, 1, 0, 1)
    elseif icon.kind == "atlas" then
        tex:SetAtlas(icon.value)
    elseif icon.kind == "file" then
        tex:SetTexture(icon.value)
        tex:SetTexCoord(icon.l, icon.r, icon.t, icon.b)
    else
        tex:SetTexture(PLAIN_ICON)
        tex:SetTexCoord(0, 1, 0, 1)
    end

    -- desaturate first so the tint gives a clean color instead of tinting the yellow
    if isGiver and cfg.color and icon.level then
        -- (a grey icon tinted pure yellow comes out lemon-green: yellow stays the
        -- icon's own gold; the rest toned down for the parchment)
        local r, g, b = ns.SoftQuestColor(DifficultyColor(icon.level))
        if not r then
            tex:SetDesaturated(false)
            tex:SetVertexColor(1, 1, 1)
        else
            tex:SetDesaturated(true)
            tex:SetVertexColor(r, g, b)
        end
    elseif icon.iconColor then
        -- each quest's spots in a colour of its own (spots.color): on the art made grey first, or the
        -- colour only tinted the icon's own and hardly showed, the user
        tex:SetDesaturated(true)
        tex:SetVertexColor(icon.iconColor[1], icon.iconColor[2], icon.iconColor[3], 1)
    else
        tex:SetDesaturated(false)
        tex:SetVertexColor(1, 1, 1, 1)
    end
    -- the game's cursor art (spots without Questie): its pointer tip hidden
    ns.CursorMask(owner, tex, (icon.mask and icon.kind == "file" and set == "questie") and true or false, icon.r, icon.b)
    tex:SetAlpha(1)
    if tex.SetSnapToPixelGrid then
        tex:SetSnapToPixelGrid(false)
        tex:SetTexelSnappingBias(0)
    end
    return plain
end

function BFIQuestiePinMixin:OnAcquired(icon)
    self.questName = icon.name
    self.questId = icon.id
    self.icon = icon  -- (who, quests, objective: for the tooltip and clicks)
    self.bfiGroup = icon.group or "questie"

    -- pins are pooled across groups, so the drawing level is picked per use
    local isGiver = self.bfiGroup == "questie"
    if self.UseFrameLevelType then
        -- (a giver's "!" under a turn-in's "?": one spot with both shows the hand-in, as a learned giver's pin does
        -- ("a "?" wins", Learn.lua). The user, 8 Dec: "\"?\" completed quests are being put behind \"!\" available ones")
        local level = self.bfiGroup == "spots" and "PIN_FRAME_LEVEL_BFI_SPOTS"
            or isGiver and "PIN_FRAME_LEVEL_BFI_GIVERS" or "PIN_FRAME_LEVEL_BFI_QUESTIE"
        pcall(self.UseFrameLevelType, self, level)
        if self.ApplyFrameLevel then pcall(self.ApplyFrameLevel, self) end
    end

    local plain = ns.DressQuestIcon(self, self.Icon, self.bfiGroup, icon)

    ns.PinGlow(self, false)  -- (pooled: a glow from its last quest goes)
    -- (an objective spot: Questie's coloured glow, where its theme has one)
    local qg = self.bfiQuestieGlow
    if icon.questieGlow and Questie and Questie.icons then
        if not qg then
            qg = self:CreateTexture(nil, "BACKGROUND", nil, -7)
            qg:SetTexture(Questie.icons["glow"])
            qg:SetPoint("CENTER")
            self.bfiQuestieGlow = qg
        end
        local c, w, h = icon.questieGlow, self:GetSize()
        qg:SetVertexColor(c[1], c[2], c[3], 1)
        qg:SetSize(w * 1.13, h * 1.13)
        qg:Show()
    elseif qg then
        qg:Hide()
    end

    local overlay = self.Overlay
    local overlayPath = isGiver and not plain and STARTER_OVERLAYS[icon.starterType or ""]
    if overlay and overlayPath then
        overlay:SetTexture(overlayPath)
        overlay:Show()
    elseif overlay then
        overlay:Hide()
    end
    self:ApplyCurrentScale()
    self:ApplyCurrentAlpha()

    -- debug aid: tint solid yellow until we confirm pins render
    if BFI_DEBUG_SQUARES then tex:SetColorTexture(1, 0.8, 0, 1) end

    self:SetPosition(icon.x / 100, icon.y / 100)
end

-- "[12] Quest name", coloured by difficulty (title, level: where QuestieDB
-- doesn't know the quest, e.g. learned ones)
local function QuestLine(id, title, level)
    level = level or ns.QuestLevelOf and ns.QuestLevelOf(id) or 0
    local r, g, b = DifficultyColor(level)
    local known = ns.QDBKnowsQuest and ns.QDBKnowsQuest(id)
    title = known and ns.QuestNameOf(id) or title or ("Quest " .. id)
    return string.format("[%d] %s", level, title), r, g, b, title
end
ns.QuestLine = QuestLine   -- (QuestData.lua's tooltip lines)

-- Tooltips ---------------------------------------------------------------------
-- The quest pins under the cursor share one tooltip, as Questie's do: each NPC
-- (givers and turn-ins) with its quests, then each quest's objectives there.
-- Shift shows more: XP, the quest text, reputation, breadcrumbs, the chain.
-- Ours by default (OwnTip; objectives as quest ground's, ns.QuestSpotLines). With
-- questie.tooltip on, Questie's own for every quest tooltip (QuestieTip, so Questie's
-- tooltip settings apply). Either way the icons and clicks stay ours.

local MAX_QUESTS = 6      -- quests listed per NPC without Shift
local CLUSTER = 0.8       -- pins overlapping on screen share a tooltip: centres within this of a pin's size
                          -- (on screen, not map %: zoomed in, Questie's 1% took in a whole camp)
local GREY, SOFT = { 0.6, 0.6, 0.6 }, { 0.85, 0.85, 0.85 }
local REP = { 0.4, 0.7, 1 }

-- the quest pins near this one (itself first), shown ones only
local function Cluster(pin)
    local out, map = { pin }, pin:GetMap()
    local mx, my = pin:GetCenter()
    if not (map and map.EnumeratePinsByTemplate and mx) then return out end
    local s = pin:GetEffectiveScale()
    mx, my = mx * s, my * s
    local reach = pin:GetWidth() * s * CLUSTER
    for other in map:EnumeratePinsByTemplate("BFIQuestiePinTemplate") do
        if other ~= pin and other.icon and other:IsShown() and other:GetAlpha() > 0 then
            local ox, oy = other:GetCenter()
            if ox then
                local os = other:GetEffectiveScale()
                if math.abs(ox * os - mx) < reach and math.abs(oy * os - my) < reach then out[#out + 1] = other end
            end
        end
    end
    return out
end

-- npcs: { { name, sub, quests = { { id, turnin } } } }, turn-ins first;
-- spots: { { id, lines = { icon, ... } } }, one line per objective and who
local function Gather(pins)
    local npcs, spots, byName, byQuest = {}, {}, {}, {}
    for _, p in ipairs(pins) do
        local icon = p.icon or {}
        if p.bfiGroup == "spots" then
            local q = byQuest[p.questId]
            if not q then
                q = { id = p.questId, lines = {}, seen = {} }
                byQuest[p.questId], spots[#spots + 1] = q, q
            end
            local key = (icon.who or "") .. "|" .. (icon.objective or "")
            if not q.seen[key] then q.seen[key] = true q.lines[#q.lines + 1] = icon end
        else
            local name = icon.who or p.questName or "?"
            local n = byName[name]
            if not n then
                n = { name = name, sub = icon.sub, quests = {}, seen = {} }
                byName[name], npcs[#npcs + 1] = n, n
            end
            local turnin = p.bfiGroup == "turnins"
            for _, id in ipairs(icon.quests or { p.questId }) do
                if not n.seen[id] then
                    n.seen[id] = true
                    table.insert(n.quests, turnin and 1 or #n.quests + 1, { id = id, turnin = turnin })
                end
            end
        end
    end
    return npcs, spots
end

-- Questie's tooltip, fed our quests in the shape its map icons give it: it's
-- shown for a stand-in frame over our pin (no Questie icon matches it, so only
-- what we hand it is listed). False: Questie isn't there or something failed.
local proxy, tipFailed
local function QuestieTip(pin, npcs, spots)
    if not (ns.QuestieArt() and QuestieLoader and Questie and Questie.db and Questie.db.profile) then return false end
    local ok, err = pcall(function()
        local function Mod(name) return QuestieLoader:ImportModule(name) end
        local Tip, Lib, DB, l10n = Mod("MapIconTooltip"), Mod("QuestieLib"), Mod("QuestieDB"), Mod("l10n")
        assert(Tip.ShowOnTooltip and Lib.GetColoredQuestName and DB.GetQuest)
        local function Paren(s) return l10n("(") .. l10n(s) .. l10n(")") end
        local showLevel = Questie.db.profile.enableTooltipsQuestLevel
        local npcOrder, questOrder = {}, {}
        for _, n in ipairs(npcs) do
            local t = {}
            for _, q in ipairs(n.quests) do
                local quest = DB.GetQuest(q.id)
                local title = Lib:GetColoredQuestName(q.id, showLevel, false)
                t[title] = {
                    questId = q.id, title = title, subData = quest and quest.Description,
                    type = q.turnin and Paren("Complete")
                        or (DB.IsRepeatable and DB.IsRepeatable(q.id) and Paren("Repeatable")) or Paren("Available"),
                }
            end
            npcOrder[n.name] = t
        end
        for _, s in ipairs(spots) do
            -- (one line an objective, every source under it: a line a spot stacked one item many times, the user)
            local list, byText = {}, {}
            for _, icon in ipairs(s.lines) do
                local have, need = (icon.objective or ""):match("(%d+)%s*/%s*(%d+)")
                local color = Lib:GetRGBForObjective({ Collected = tonumber(have), Needed = tonumber(need) })
                local key = color .. (icon.objective or icon.who or "")
                local whos = byText[key]
                if not whos then
                    whos = {}
                    byText[key] = whos
                    list[#list + 1] = { [key] = whos }
                end
                local who = icon.source or icon.who
                if who then whos[who] = true end
            end
            questOrder[s.id] = list
        end
        if not proxy then
            proxy = CreateFrame("Frame")
            proxy.texture = { GetVertexColor = function() return 1, 1, 1, 1 end }
        end
        proxy:SetParent(pin)
        proxy:SetAllPoints(pin)
        proxy.bfiFor = pin  -- (Shift redraws the pin's tooltip, Controls.lua: the tooltip is the proxy's)
        proxy:Show()
        proxy.data, proxy.x, proxy.y, proxy.AreaID = { Id = -1, ObjectiveIndex = 0 }, -1000, -1000, -1
        GameTooltip:Hide()  -- (Questie skips a call 0.05 s after the last while shown)
        Tip.ShowOnTooltip(proxy, GameTooltip)
        GameTooltip.npcAndObjectOrder, GameTooltip.questOrder, GameTooltip.manualOrder = npcOrder, questOrder, {}
        GameTooltip:ClearLines()
        GameTooltip:SetOwner(proxy, "ANCHOR_CURSOR")
        GameTooltip:_Rebuild()
    end)
    if not ok and not tipFailed then
        tipFailed = true  -- (once a session: ours draws it instead)
        ns.Log("Questie's tooltip failed, using ours:", tostring(err))
    end
    return ok
end


-- a quest's kind as the pins' own icon, in place of the word (the user, 2026-11-07): the sword you hover
-- on the map is the sword in the tooltip. Escort: the signpost; Deliver and Speak: the speech bubble
local KIND_ICON = {
    Slay = "Interface\\Cursor\\Attack", Gather = "Interface\\Cursor\\Buy", Use = "Interface\\Cursor\\Interact",
    Explore = "Interface\\Cursor\\Inspect", Escort = "Interface\\Cursor\\Directions",
    Deliver = "Interface\\Cursor\\Speak", Speak = "Interface\\Cursor\\Speak",
}
local function KindIcon(word)
    local path = word and KIND_ICON[word]
    if path then return "|T" .. path .. ":14:14|t" end
    return word and "|cff999999" .. word .. "|r" or ""
end
ns.QuestKindIcon = KindIcon

-- "135 xp " in a calm faint blue, or ""
local function XPText(id)
    local xp = ns.QuestXP and ns.QuestXP(id) or 0
    if xp <= 0 then return "" end
    return "|cff8cb4d8" .. (FormatLargeNumber and FormatLargeNumber(xp) or xp) .. " xp|r "
end

-- a quest further along (chain, breadcrumb): one line, the first of them, and how many more
local function AddLinked(label, list)
    local line, r, g, b = QuestLine(list[1])
    GameTooltip:AddLine("      " .. label .. line .. (list[2] and "  +" .. (#list - 1) or ""), r, g, b)
end

-- a long text as indented lines, each its own: the tooltip's wrap starts its
-- second line at the left edge, out of the indent
local TEXT_WIDTH = 280   -- px, the text's lines at most
local measure
local function AddIndented(indent, text, r, g, b)
    if not measure then
        measure = UIParent:CreateFontString(nil, "OVERLAY")
        measure:Hide()
    end
    measure:SetFontObject(GameTooltipText)
    local line = ""
    for word in text:gmatch("%S+") do
        local try = line == "" and word or line .. " " .. word
        measure:SetText(indent .. try)
        if line ~= "" and measure:GetStringWidth() > TEXT_WIDTH then
            GameTooltip:AddLine(indent .. line, r, g, b)
            line = word
        else
            line = try
        end
    end
    if line ~= "" then GameTooltip:AddLine(indent .. line, r, g, b) end
end

-- Shift's extras for one quest: dungeon, text, reputation, breadcrumbs, chain
local function AddMore(id, withText)
    local more = ns.QuestMore and ns.QuestMore(id) or {}
    if more.dungeon then GameTooltip:AddLine("      Instance: " .. more.dungeon, 0.7, 0.7, 0.7) end
    local text = withText and (ns.QuestDetails(id) or {}).text
    if text and text ~= "" then AddIndented("      ", text, SOFT[1], SOFT[2], SOFT[3]) end
    -- (no rewards: any quest opens in the log for those, the user)
    -- (one line: the biggest, and how many more. Five factions' +25 took five lines)
    local rep = more.rep and more.rep[1] and more.rep
    -- (the same to every city of a side: one line for the side)
    local SIDES = { Alliance = { Darnassus = 1, Stormwind = 1, Ironforge = 1, ["Gnomeregan Exiles"] = 1, Alliance = 1, Exodar = 1 },
                    Horde = { Orgrimmar = 1, ["Thunder Bluff"] = 1, Undercity = 1, ["Darkspear Trolls"] = 1, Horde = 1, Silvermoon = 1 } }
    for side, names in pairs(rep and #rep > 2 and SIDES or {}) do
        local all = true
        for _, e in ipairs(rep) do
            if e[2] ~= rep[1][2] or not names[e[1]] then all = false end
        end
        if all then
            GameTooltip:AddLine(string.format("      %+d %s", rep[1][2], side), REP[1], REP[2], REP[3])
            rep = nil
        end
    end
    if rep then
        local top = rep[1]
        for _, e in ipairs(rep) do
            if e[2] > top[2] then top = e end
        end
        GameTooltip:AddLine(string.format("      %+d %s%s", top[2], top[1], rep[2] and "  and " .. (#rep - 1) .. " more" or ""),
            REP[1], REP[2], REP[3])
    end
    -- (no "From:" a breadcrumb: it is no step you need. The user, 6 Dec, of Farsen's Watch's "From: A Visitor to Dun
    -- Morogh": "\"pre-quest\" which is not actually a prequest, so why show it ... Need fix for all quests")
    if more.chain and more.chain[1] then AddLinked("Next: ", more.chain) end
end

-- What a quest asks for here, the same on objective pins and quest ground: each quest's name in gold,
-- [level] in its difficulty colour, on the right what it asks in its kind's colour (and "available" for
-- one not in your log); under it what's here for it, with the objective's count. An item more than 2
-- kinds of monster drop: one line, the monsters under it only while Shift is held. Shift also: XP and
-- the extras. rows: { { quest = { id, name, level, inLog }, part = { what, item, text } }, ... }, a
-- quest's rows together, the same quest table in each; drops: false leaves the items out.
-- One column, count first, as Questie's: an item you gather is its own line, what drops it only
-- with Shift held.
-- Returns true when something was folded away.
-- The tooltip's first line has the game's bigger font: a list of quests read uneven, the first
-- bigger than the rest. Evened out for this tooltip, the header's font back for the next.
local evened
local function FirstLineBack()
    if not evened then return end
    if ns.TipFontsBack then ns.TipFontsBack() end  -- (first: fonts it holds are from before)
    GameTooltipTextLeft1:SetFontObject(evened[1])
    GameTooltipTextRight1:SetFontObject(evened[2])
    evened = false
end
local function EvenFirstLine()
    if evened or not (GameTooltipText and GameTooltipTextLeft1 and GameTooltipTextRight1) then return end
    if evened == nil then
        GameTooltip:HookScript("OnHide", FirstLineBack)
        if GameTooltip:HasScript("OnTooltipCleared") then GameTooltip:HookScript("OnTooltipCleared", FirstLineBack) end
    end
    evened = { GameTooltipTextLeft1:GetFontObject(), GameTooltipTextRight1:GetFontObject() }
    GameTooltipTextLeft1:SetFontObject(GameTooltipText)
    GameTooltipTextRight1:SetFontObject(GameTooltipText)
    -- (the font brings its white: the line's own colours back)
    GameTooltipTextLeft1:SetTextColor(1, 0.82, 0)
    GameTooltipTextRight1:SetTextColor(GREY[1], GREY[2], GREY[3])
end

function ns.QuestSpotLines(rows, drops)
    local shift = IsShiftKeyDown()
    local folded = false
    local itemDone = {}
    local lastQuest
    -- (Shift's extras only for a quest alone: for several, each one's filled the screen)
    local quests, seenQuest = 0, {}
    for _, row in ipairs(rows) do
        if not seenQuest[row.quest] then
            seenQuest[row.quest] = true
            quests = quests + 1
        end
    end
    local function Close()
        if lastQuest and shift and quests == 1 then ns.Safe("tooltip extras", AddMore, lastQuest.id, false) end
    end
    for _, row in ipairs(rows) do
        local q, part = row.quest, row.part
        if q ~= lastQuest then
            Close()
            lastQuest = q   -- (no blank line between quests: the gold titles part them, as in Questie's)
            local dr, dg, db = DifficultyColor(q.level or 0)
            local ok, word = pcall(ns.QuestKind or function() end, q.id)
            word = ok and word or nil
            GameTooltip:AddDoubleLine(string.format("|cff%02x%02x%02x[%d]|r %s", dr * 255, dg * 255, db * 255, q.level or 0, q.name or "?"),
                -- (the kind, Gather or Slay, with Shift and in grey: it widened every tooltip, and in
                -- colour it read as a level)
                (shift and XPText(q.id) .. KindIcon(word) or "") .. (q.inLog and "" or (shift and word and " " or "") .. "available"),
                1, 0.82, 0, GREY[1], GREY[2], GREY[3])
            if GameTooltip:NumLines() == 1 then EvenFirstLine() end
        end
        local have, need = (part.text or ""):match("(%d+)%s*/%s*(%d+)")
        local count = have and (have .. "/" .. need .. " ") or ""
        -- (the data calls some objectives just "Credit": the quest's own words instead, each still to do)
        local generic = (part.what == nil or part.what == "Credit") and ns.QuestGameObjectives
        if generic then
            if not itemDone[q.id .. ":credit"] then
                itemDone[q.id .. ":credit"] = true
                local any = false
                for _, g in ipairs(ns.QuestGameObjectives(q.id) or {}) do
                    if g.text and g.text ~= "" and not g.finished then
                        GameTooltip:AddLine("  " .. g.text, 1, 1, 1)
                        any = true
                    end
                end
                if not any then GameTooltip:AddLine("  " .. (part.what or "?"), 1, 1, 1) end
            end
        else
        -- (always the item, what drops it with Shift; no drop chances: the user, 2026-11-07. The box
        -- that turned the item line off read backwards and is gone)
        local ch = ""
        if part.item and part.item ~= part.what then
            local k = q.id .. ":" .. part.item
            if not itemDone[k] then
                itemDone[k] = true
                GameTooltip:AddLine("  " .. count .. part.item, 1, 1, 1)
                if not shift then folded = true end
            end
            if shift then GameTooltip:AddLine("    " .. (part.what or "?") .. ch, 0.8, 0.8, 0.8) end
        else
            GameTooltip:AddLine("  " .. count .. (part.what or "?") .. ch, 1, 1, 1)
        end
        end
    end
    Close()
    return folded
end

-- Gather's spots as ns.QuestSpotLines' rows: the monster or thing stands here, an item drops from it
local function SpotRows(spots)
    local rows = {}
    for _, s in ipairs(spots) do
        local _, _, _, _, title = QuestLine(s.id)
        local q = { id = s.id, name = title, level = ns.QuestLevelOf and ns.QuestLevelOf(s.id) or 0,
                    inLog = C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(s.id) or false }
        for _, icon in ipairs(s.lines) do
            local dropped = icon.source and icon.source ~= icon.who
            rows[#rows + 1] = { quest = q, part = { what = dropped and icon.source or icon.who or icon.objective,
                                                    item = dropped and icon.who or nil, text = icon.objective,
                                                    chance = icon.chance } }
        end
    end
    return rows
end

-- ours (mock-up mockups\quest-tooltip.html, C): the giver's name in gold, then a
-- line a quest: its ! (or ?) and name in the quest's difficulty colour, on the
-- right its tag (Group, Dungeon...) and what it asks in a word. Shift: its XP, text
-- and the extras. Objective spots: ns.QuestSpotLines
local TAG, WORD = "|cffff9a40", "|cff999999"
local TAG_COLOR = { Raid = "|cff2e9a3c", PvP = "|cffb8352a" }   -- (a tag's own colour; the rest TAG's orange)
local function OwnTip(pin, npcs, spots, shift)
    if #npcs == 0 then
        GameTooltip:SetOwner(pin, "ANCHOR_CURSOR_RIGHT", 12, 12)   -- (as quest ground's)
    else
        GameTooltip:SetOwner(pin, "ANCHOR_CURSOR")
    end
    local first = true
    local quests = 0   -- (Shift's extras only for a quest alone: for several, each one's filled the screen)
    for _, n in ipairs(npcs) do quests = quests + #n.quests end
    for _, n in ipairs(npcs) do
        if not first then GameTooltip:AddLine(" ") end
        first = false
        GameTooltip:AddLine(n.name, 1, 0.82, 0)   -- (no <title> under it: quiet before Shift)
        for i, q in ipairs(n.quests) do
            if i > MAX_QUESTS and not shift then
                GameTooltip:AddLine(string.format("  ...and %d more", #n.quests - MAX_QUESTS), GREY[1], GREY[2], GREY[3])
                break
            end
            local d = ns.QuestDetails and ns.QuestDetails(q.id) or {}
            local line, r, g, b = QuestLine(q.id, q.title, q.level)
            local mr, mg, mb = r, g, b
            if q.turnin then mr, mg, mb = 1, 0.82, 0
            elseif d.repeatable or q.repeatable then mr, mg, mb = 0.3, 0.65, 1 end
            local word, tag
            if ns.QuestKind then word, tag = ns.QuestKind(q.id) end
            local right = tag and (TAG_COLOR[tag] or TAG) .. tag .. "|r" or ""
            local sep = right ~= "" and "  " or ""
            if q.turnin then   -- (with Shift its XP, what you get for handing it in, the user)
                -- (in the Complete green, so a turn-in's XP reads apart from one you'd take)
                local xp = shift and XPText(q.id) or ""
                right = right .. sep .. (xp ~= "" and xp:gsub("|cff8cb4d8", "|cff33ff33") or "|cff33ff33Complete|r")
            elseif shift then
                right = right .. sep .. XPText(q.id)
            elseif word then
                right = right .. (right ~= "" and " " or "") .. KindIcon(word)
            end
            GameTooltip:AddDoubleLine(string.format("|cff%02x%02x%02x%s|r  %s", mr * 255, mg * 255, mb * 255,
                q.turnin and "?" or "!", line), right, r, g, b, 1, 1, 1)
            if d.items and d.items[1] then
                GameTooltip:AddLine("      Starts from: " .. table.concat(d.items, ", "), GREY[1], GREY[2], GREY[3])
            end
            if shift and quests == 1 then ns.Safe("tooltip extras", AddMore, q.id, true) end
        end
    end
    if #npcs > 0 and not shift then ns.HoldShift() end  -- (what they ask, and the hints)
    if spots[1] then
        if not first then GameTooltip:AddLine(" ") end
        ns.QuestSpotLines(SpotRows(spots), ns.db.ground and ns.db.ground.drops)
    end
end

-- the pin under the cursor: Shift down or up redraws its tooltip (Controls.lua)
local hovered

-- Every tooltip over the map (any pin, ours or not, and the map's buttons):
-- pins.tipScale of its size, back to normal when it hides or moves elsewhere.
-- Hooked on Show and SetOwner, which run on every call (OnShow only fires
-- going from hidden to shown). The tooltip's scale is tried first. Frame
-- movers like MoveAny hold GameTooltip at their own scale (they hook
-- SetScale and put theirs back), so where it doesn't stick, the text is
-- made smaller instead and the tooltip re-fitted to it.
local baseScale, fitting
local shrunk = {}  -- [fontString] = { path, size, flags } as it was
local function OnTheMap(frame)
    local map = BattlefieldMapFrame
    while frame and map do
        if frame == map then return true end
        frame = frame.GetParent and frame:GetParent()
    end
    return false
end
local function RestoreFonts()
    for fs, f in pairs(shrunk) do fs:SetFont(f[1], f[2], f[3]) end
    wipe(shrunk)
end
ns.TipFontsBack = RestoreFonts
-- each line's text at s of its size (lines added since, or reset by the
-- game, are caught on the next Show); true if any changed
local function ShrinkFonts(tip, s)
    local name, changed = tip:GetName(), false
    for i = 1, tip:NumLines() do
        for _, side in ipairs({ "Left", "Right" }) do
            local fs = _G[name .. "Text" .. side .. i]
            local path, size, flags
            if fs then path, size, flags = fs:GetFont() end
            if path and size then
                local f = shrunk[fs]
                if not (f and math.abs(size - f[2] * s) < 0.05) then
                    shrunk[fs] = { path, size, flags }
                    fs:SetFont(path, size * s, flags)
                    changed = true
                end
            end
        end
    end
    return changed
end
local function Restore(tip)
    if baseScale then
        tip:SetScale(baseScale)
        baseScale = nil
    end
    if next(shrunk) then RestoreFonts() end
end
local function ApplyTipScale(tip)
    if fitting then return end
    local s = (ns.db and ns.db.pins and ns.db.pins.tipScale or 1) * ns.AddonScale()
    local owner = tip.GetOwner and tip:GetOwner()
    if not (s ~= 1 and OnTheMap(owner)) then
        Restore(tip)
        return
    end
    baseScale = baseScale or tip:GetScale()
    tip:SetScale(baseScale * s)
    local how = "scale"
    if math.abs(tip:GetScale() - baseScale * s) > 0.01 then
        -- (held at another scale: the text instead, then fit the tooltip to it)
        how = "text"
        if tip:IsShown() and ShrinkFonts(tip, s) then
            fitting = true
            tip:Show()
            fitting = false
        end
    end
    ns.lastMapTip = { owner = owner.GetName and owner:GetName() or tostring(owner), scale = tip:GetScale(), how = how }
end
hooksecurefunc(GameTooltip, "Show", ApplyTipScale)
hooksecurefunc(GameTooltip, "SetOwner", ApplyTipScale)
GameTooltip:HookScript("OnShow", ApplyTipScale)
GameTooltip:HookScript("OnHide", Restore)

-- The glass tip (One log on): the quest pins' and quest ground's tooltips in the log's look ------------------------------
-- OneLog.lua's ns.GlassTip draws them, the same glass and code as the place's tip there. The user picked "a slice of
-- the tracker" (mockups/tooltips/tooltips-2.jpg, its top row), 5 Dec, then: "Tooltip footprint is important and
-- precious, we want to keep them tight and trim. Some details can hide behind shift mod if needed. Esp control tips."
-- And of the plan: "More than 2 quest pins, ask goes behind shift. Rest i agree with." So:
--   a quest's row: its ! (or ?, or the tick of its ground's colour), the level in its colour, the name calm, the xp at
--   the right, faint; under it one faint line, what it asks ("Giver: ask" where several givers stand): your log's
--   words, else the things it names (our data), else its text; the giver not said twice
--   three quests or more: what they ask only with Shift
--   several givers at one spot: a head, the place's name in spaced capitals and how many quests
--   Shift: who gives it, its text, rep, the quests before and after, every click hint. SHIFT on the rule says so.
-- Off (One log off, no Lab, or Questie's own tooltip chosen): the game's tooltip above, as it was.
local GLASS_GOLD, GLASS_BLUE, GLASS_GREEN = { 1, 0.82, 0 }, { 0.3, 0.65, 1 }, "|cff5f9a5a"
-- (the xp: a faint blue on a quest to take or still to do, a faint deep green on a turn-in that is ready. The user,
-- 5 Dec: "faint blue exp coloring on the exp on available/uncomplete quests. faint deep green coloring for the exp
-- given on quest turnin tooltip stays green.")
local GLASS_XP = "|cff7e93b2"
local GLASS_FAINT = "|cff857f75"   -- (the glass's faint ink, OneLog.lua's FAINT, for words at a row's right)
local glassFailed
local function GlassOn() return ns.GlassTip and ns.OneLog and ns.OneLog() and true or false end
-- the glass's size: pins.tipScale over the small map, as the game's tooltip there (ApplyTipScale above)
local function GlassScale(host)
    if not OnTheMap(host) then return 1 end
    return (ns.db and ns.db.pins and ns.db.pins.tipScale or 1) * ns.AddonScale()
end
ns.GlassTipScale = GlassScale   -- (the other map tips in the glass: Townsfolk.lua, Wilds.lua, Gather.lua)
local function GlassLevel(id, level)
    level = tonumber(level) or (ns.QuestLevelOf and tonumber(ns.QuestLevelOf(id))) or 0
    local r, g, b = DifficultyColor(level)
    if ns.OneLogLevelColour then r, g, b = ns.OneLogLevelColour(r, g, b) end
    return level > 0 and level or nil, { r, g, b }
end
-- "550 xp", faint (a turn-in's in the calm green, or "Complete"), then the quest's tag and its kind's small icon
-- (xpOnly: quest ground's and a spot's row, the xp alone)
local function GlassRight(id, turnin, xpOnly)
    local xp = ns.QuestXP and ns.QuestXP(id) or 0
    local num = xp > 0 and ((FormatLargeNumber and FormatLargeNumber(xp) or xp) .. " xp") or nil
    local ready = turnin and not (ns.ToldComplete and not ns.ToldComplete(id) and ns.ToldCarried and not ns.ToldCarried(id))
    local out = ready and (GLASS_GREEN .. (num or "Complete") .. "|r") or (num and (GLASS_XP .. num .. "|r") or "")
    if xpOnly then return out end
    local word, tag
    if ns.QuestKind then word, tag = ns.QuestKind(id) end
    if tag then out = out .. (out ~= "" and "  " or "") .. (TAG_COLOR[tag] or TAG) .. tag .. "|r" end
    local path = not turnin and word and KIND_ICON[word]
    -- (14, was 12: at 12 they nearly pixelated. The user, 5 Dec: "Lets try a little nudge up in size?")
    if path then out = out .. (out ~= "" and " " or "") .. "|T" .. path .. ":14:14|t" end
    return out
end
-- what a quest asks, one line: in your log what is still to do (the log's words), else the data's objective text.
-- Second: true when it is the quest's own text (Shift says it whole, not again under it)
local function GlassAsk(id)
    local QL = ns.QuestLogPretend or C_QuestLog
    local onIt = QL and QL.IsOnQuest and select(2, pcall(QL.IsOnQuest, id))
    if onIt == true then
        local parts = {}
        local ok, list = pcall(ns.ToldObjectives or error, id, "pointer")
        if ok and type(list) == "table" then
            for _, o in ipairs(list) do
                if not o[2] then parts[#parts + 1] = o[1] end
            end
        else
            local ok2, asks = pcall(ns.QuestAsks or error, id)
            for _, o in ipairs(ok2 and type(asks) == "table" and asks or {}) do
                if type(o) == "table" and o.text and o.text ~= "" and not o.finished then parts[#parts + 1] = o.text end
            end
        end
        if #parts > 0 then return table.concat(parts, ", "), false end
    end
    -- (not in your log: the things it names, from our data; the text only where it names none. The user, 5 Dec, of
    -- "Gryan stoutmantle: Gryan stoutmantle wa....": "Quest objectives wording is bad, should maybe use the ask?")
    local names = ns.QuestAskNames and ns.QuestAskNames(id)
    if names then return table.concat(names, ", "), false end
    local d = ns.QuestDetails and ns.QuestDetails(id) or {}
    if type(d.text) == "string" and d.text ~= "" then return d.text, true end
    return nil
end
-- the place a point of a map is in, for a crowd's head: the area there, else the map's name; on a continent (or the
-- world), the zone the point is in. The user, 5 Dec: "it says 'eastern kingdom' when hovering multiple when in
-- continent view, not the zone they are in"
local function GlassPlace(mapID, x, y)
    local name = mapID and x and y and ns.AreaNameAt and ns.AreaNameAt(mapID, x, y)
    if name then return name end
    local info = mapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if info and x and y and (info.mapType or zoneType) < zoneType and C_Map.GetMapInfoAtPosition then
        local ok, z = pcall(C_Map.GetMapInfoAtPosition, mapID, x, y)
        if ok and z and z.mapID ~= mapID and z.name and z.name ~= "" then return z.name end
    end
    return info and info.name or (GetZoneText and GetZoneText()) or ""
end
-- Shift's extras for one quest, as the game's tooltip has them (AddMore): rows for the glass
local function GlassMore(id, withText, out)
    local more = ns.QuestMore and ns.QuestMore(id) or {}
    if more.dungeon then out[#out + 1] = { text = "Instance: " .. more.dungeon, c = "faint" } end
    local text = withText and (ns.QuestDetails(id) or {}).text
    if text and text ~= "" then out[#out + 1] = { text = text, c = "soft", wrap = true } end
    local rep = more.rep and more.rep[1] and more.rep
    local said
    if rep and #rep > 2 then
        local SIDES = { Alliance = { Darnassus = 1, Stormwind = 1, Ironforge = 1, ["Gnomeregan Exiles"] = 1, Alliance = 1, Exodar = 1 },
                        Horde = { Orgrimmar = 1, ["Thunder Bluff"] = 1, Undercity = 1, ["Darkspear Trolls"] = 1, Horde = 1, Silvermoon = 1 } }
        for side, names in pairs(SIDES) do
            local all = true
            for _, e in ipairs(rep) do
                if e[2] ~= rep[1][2] or not names[e[1]] then all = false end
            end
            if all and not said then said = string.format("%+d %s", rep[1][2], side) end
        end
    end
    if rep and not said then
        local top = rep[1]
        for _, e in ipairs(rep) do
            if e[2] > top[2] then top = e end
        end
        said = string.format("%+d %s%s", top[2], top[1], rep[2] and "  and " .. (#rep - 1) .. " more" or "")
    end
    if said then out[#out + 1] = { text = said, c = REP } end
    -- (no "From:" a breadcrumb, as in the game's tooltip above: the user, 6 Dec, "not actually a prequest, so why show it")
    for _, k in ipairs({ { "Next: ", more.chain } }) do
        local list = k[2]
        if list and list[1] then
            local _, _, _, _, title = QuestLine(list[1])
            local lvl, c = GlassLevel(list[1])
            local more2 = list[2] and "  +" .. (#list - 1) or ""
            if k[1] == "Next: " then
                -- ("Next:" faint, the level in its colour, the name golden. The user, 5 Dec: "Same with on 'next' when
                -- holding shift. Golden and level in the color added instead?")
                local hex = string.format("|cff%02x%02x%02x", c[1] * 255, c[2] * 255, c[3] * 255)
                out[#out + 1] = { text = GLASS_FAINT .. "Next:|r " .. (lvl and (hex .. lvl .. "|r ") or "") .. "|cffffd100" .. title .. "|r" .. more2, c = "faint" }
            else
                out[#out + 1] = { text = k[1] .. title .. more2, c = c }
            end
        end
    end
end
-- the giver's name as a row may say it: nil for one named as its quest (a poster, a thing: its name is the quest's)
local function GlassGiver(n)
    local name = n.name
    if not name or name == "?" or name == "" then return nil end
    for _, q in ipairs(n.quests) do
        local _, _, _, _, title = QuestLine(q.id, q.title, q.level)
        if name == title or name == q.title then return nil end
    end
    return name
end
-- ns.QuestSpotLines' rows (objective spots, quest ground) as the glass's: a quest's row with its ground's tick, then
-- each thing it asks here with its count; what drops an item only with Shift. many: what they ask only with Shift.
-- Returns true when Shift would add something.
local function GlassSpotRows(rows, cols, shift, many, out)
    local hidden = false
    local byQuest, order = {}, {}
    for _, row in ipairs(rows) do
        local q, part = row.quest, row.part
        local e = byQuest[q]
        if not e then
            e = { q = q, list = {}, items = {}, seen = {} }
            byQuest[q], order[#order + 1] = e, q
        end
        local have, need = (part.text or ""):match("(%d+)%s*/%s*(%d+)")
        have, need = tonumber(have), tonumber(need)
        local function Counted(name)
            if need and need >= 2 then
                -- ("pointer": the map's tooltip, so how many of how many, "8/15", as the quest's own rows above write it
                -- (GlassQuestRows' ns.ToldObjectives). Without it the "8" stood alone; the user, 7 Dec, of
                -- "15 Defias Trapper 8": "Readability check for the objective numbers")
                local strokes = have and have > 0 and ns.OneLogCounted and ns.OneLogCounted(have, need, have >= need, "pointer")
                return need .. " " .. name .. (strokes and ("  " .. strokes) or (have and have > 0 and ("  " .. have .. "/" .. need) or ""))
            end
            return name
        end
        if part.what == nil or part.what == "Credit" then
            -- (the data calls some objectives just "Credit": the quest's own words instead, each still to do)
            if not e.seen[":credit"] then
                e.seen[":credit"] = true
                local any = false
                for _, g in ipairs(ns.QuestGameObjectives and ns.QuestGameObjectives(q.id) or {}) do
                    if g.text and g.text ~= "" and not g.finished then
                        e.list[#e.list + 1] = { text = g.text }
                        any = true
                    end
                end
                if not any then e.list[#e.list + 1] = { text = part.what or "?" } end
            end
        elseif part.item and part.item ~= part.what then
            local it = e.items[part.item]
            if not it then
                it = { text = Counted(part.item), from = {}, fromSeen = {} }
                e.items[part.item] = it
                e.list[#e.list + 1] = it
            end
            if part.what and not it.fromSeen[part.what] then
                it.fromSeen[part.what] = true
                it.from[#it.from + 1] = part.what
            end
        elseif not e.seen[part.what] then
            e.seen[part.what] = true
            e.list[#e.list + 1] = { text = Counted(part.what) }
        end
    end
    for _, q in ipairs(order) do
        local e = byQuest[q]
        local lvl, lc = GlassLevel(q.id, q.level)
        local _, _, _, _, title = QuestLine(q.id, q.name, q.level)
        out[#out + 1] = { quest = true, text = q.name or title, lvl = lvl, lvlC = lc, tick = cols and cols[q.id], right = GlassRight(q.id, false, true) }
        if many and not shift then
            if #e.list > 0 then hidden = true end
        else
            for _, a in ipairs(e.list) do
                out[#out + 1] = { text = a.text, c = "soft" }
                if a.from and a.from[1] then
                    if shift then out[#out + 1] = { text = "from " .. table.concat(a.from, ", "), c = "faint" } else hidden = true end
                end
            end
        end
    end
    return hidden
end

-- a pin's glass (npcs, spots: as OwnTip has them). hints: Shift's grey lines; ctl: the pin's click hints (nil: none,
-- as before); more: Shift's own lines (a learned pin's "Learned by Waymark")
local function GlassOwnTip(pin, npcs, spots, shift, hints, ctl, more)
    local t0 = debugprofilestop and ns.CostAdd and debugprofilestop()
    local rows, hidden = {}, false
    local quests = 0
    for _, n in ipairs(npcs) do quests = quests + #n.quests end
    for _ in ipairs(spots) do quests = quests + 1 end
    local many = quests >= 3   -- (the user: "More than 2 quest pins, ask goes behind shift")
    local crowd = #npcs >= 2
    local map = pin.GetMap and pin:GetMap()
    local mapID = map and map.GetMapID and map:GetMapID()
    -- (a head only on a continent or the world, givers alone or several: the zone they stand in, a little smaller. None
    -- in a zone's view. The user, 5 Dec: "Header for givers in continent view, make fontsize abit smaller too", and
    -- "I dont want: Headers on questpins, ground, individual or grouped givers in zone view.")
    local head
    local info = mapID and C_Map and C_Map.GetMapInfo and C_Map.GetMapInfo(mapID)
    local zoneType = Enum and Enum.UIMapType and Enum.UIMapType.Zone or 3
    if npcs[1] and info and info.mapType and info.mapType < zoneType then
        head = { text = GlassPlace(mapID, pin.normalizedX, pin.normalizedY), spaced = true, size = 9,
                 count = quests >= 2 and (quests .. " quests") or nil }
    end
    for ni, n in ipairs(npcs) do
        local giver = GlassGiver(n)
        -- (who gives it: only with Shift, over their quests, several givers too. The user, 5 Dec, of "Darcy: Bring
        -- Parker's lunch to Guard Park...": "the givers name in the ask taking up space it doesnt have to tbh")
        if giver then
            if shift then
                rows[#rows + 1] = { text = giver .. (n.sub and n.sub ~= "" and ("  " .. GLASS_FAINT .. n.sub .. "|r") or ""), c = "head", at = "left",
                                    gap = (crowd and ni > 1) and 6 or nil }
            else
                hidden = true
            end
        end
        for i, q in ipairs(n.quests) do
            if i > MAX_QUESTS and not shift then
                rows[#rows + 1] = { text = string.format("...and %d more", #n.quests - MAX_QUESTS), c = "faint" }
                hidden = true
                break
            end
            local d = ns.QuestDetails and ns.QuestDetails(q.id) or {}
            local _, _, _, _, title = QuestLine(q.id, q.title, q.level)
            local lvl, lc = GlassLevel(q.id, q.level)
            local mc = q.turnin and GLASS_GOLD or (d.repeatable or q.repeatable) and GLASS_BLUE or lc
            local group = q.turnin and "turnins" or "questie"
            rows[#rows + 1] = { quest = true, mark = q.turnin and "?" or "!", markC = mc, text = title, lvl = lvl, lvlC = lc,
                                dress = ns.DressQuestIcon and function(t) ns.DressQuestIcon(t:GetParent(), t, group, { level = lvl, id = q.id }) end,
                                right = GlassRight(q.id, q.turnin), gap = (crowd and ni > 1 and i == 1 and not (shift and giver)) and 6 or nil }
            -- what it asks; on a turn-in only with Shift (the user, 5 Dec: "Remove the quest objective / turnin line
            -- under the questname on turnins, only shown when shift is held.")
            local ask, own, said = GlassAsk(q.id)
            -- (an ask that is the quest's own text, not the things it names, only with Shift too. The user, 5 Dec, of
            -- "Find Captain Sanders' footlocker and sear..." and "Starts from: ...": "all of that asktext could tbh be
            -- behind shift", and "We really really dont want our tooltips larger than they have to be")
            if ask then
                if (many or q.turnin or own) and not shift then
                    hidden = true
                else
                    said = (shift and quests == 1 and own) or nil   -- (a quest alone, Shift: its text whole, here, once)
                    rows[#rows + 1] = { text = ask, c = "faint", wrap = said }
                end
            end
            -- (on a turn-in only with Shift, as its ask: "The Unsent Letter" still said "Starts from: An Unsent Letter" under
            -- its name. The user, 5 Dec: "Remove the quest objective / turnin line under the questname on turnins, only
            -- shown when shift is held.")
            if d.items and d.items[1] then
                if not shift then
                    hidden = true
                else
                    rows[#rows + 1] = { text = "Starts from: " .. table.concat(d.items, ", "), c = "faint" }
                end
            end
            -- (Shift's extras only for a quest alone: for several, each one's filled the screen)
            if quests == 1 then
                local extra = {}
                ns.Safe("tooltip extras", GlassMore, q.id, not said, extra)
                if #extra > 0 then
                    if shift then
                        for _, x in ipairs(extra) do rows[#rows + 1] = x end
                    else
                        hidden = true
                    end
                end
            end
        end
    end
    if spots[1] then
        local cols = mapID and ns.QuestGroundColours and ns.QuestGroundColours(mapID) or nil
        local before = #rows
        if GlassSpotRows(SpotRows(spots), cols, shift, many, rows) then hidden = true end
        if npcs[1] and rows[before + 1] then rows[before + 1].gap = 6 end
        if quests == 1 then
            local extra = {}
            ns.Safe("tooltip extras", GlassMore, spots[1].id, false, extra)
            if #extra > 0 then
                if shift then for _, x in ipairs(extra) do rows[#rows + 1] = x end else hidden = true end
            end
        end
    end
    -- Shift's own lines, then the clicks: only with Shift held
    local tail = {}
    for _, h in ipairs(hints or {}) do tail[#tail + 1] = h end
    for _, h in ipairs(more or {}) do tail[#tail + 1] = h end
    if ctl then
        local own = {}
        for i = 1, table.maxn(ctl) do
            if ctl[i] then own[#own + 1] = ctl[i] end
        end
        own[#own + 1] = { "Right-click", "its menu" }   -- (as ns.PinHints)
        for _, h in ipairs(ns.HintLines and ns.HintLines(own) or {}) do tail[#tail + 1] = h end
    end
    if #tail > 0 then
        if shift then
            for i, h in ipairs(tail) do rows[#rows + 1] = { text = h, c = "faint", at = "left", gap = i == 1 and 4 or nil } end
        else
            hidden = true
        end
    end
    return ns.GlassTip(pin, { kind = "pin", head = head, rows = rows, shift = hidden and not shift, map = mapID,
                              scale = GlassScale(pin), cost = "Hover: pin tip", t0 = t0 })
end

-- Quest ground's tooltip in the glass (QuestGround.lua's Hover): rows as ns.QuestSpotLines', cols[id] its ground's
-- colour, ctl the click hints. False: the game's tooltip instead (One log off)
function ns.QuestSpotGlass(host, rows, cols, mapID, ctl)
    if not (GlassOn() and host and type(rows) == "table") then return false end
    local ok, done = pcall(function()
        local t0 = debugprofilestop and ns.CostAdd and debugprofilestop()
        local shift = IsShiftKeyDown()
        local quests, seen = 0, {}
        for _, row in ipairs(rows) do
            if not seen[row.quest] then seen[row.quest] = true quests = quests + 1 end
        end
        local out = {}
        local hidden = GlassSpotRows(rows, cols, shift, quests >= 3, out)
        if quests == 1 and rows[1] then
            local extra = {}
            ns.Safe("tooltip extras", GlassMore, rows[1].quest.id, false, extra)
            if #extra > 0 then
                if shift then for _, x in ipairs(extra) do out[#out + 1] = x end else hidden = true end
            end
        end
        local lines = ns.HintLines and ns.HintLines(ctl or {}) or {}
        if #lines > 0 then
            if shift then
                for i, h in ipairs(lines) do out[#out + 1] = { text = h, c = "faint", at = "left", gap = i == 1 and 4 or nil } end
            else
                hidden = true
            end
        end
        return ns.GlassTip(host, { kind = "ground", rows = out, shift = hidden and not shift, map = mapID,
                                   scale = GlassScale(host), cost = "Hover: ground tip", t0 = t0 })
    end)
    if not ok and not glassFailed then
        glassFailed = true
        ns.Log("The glass tooltip failed, using the game's:", tostring(done))
    end
    return ok and done or false
end

-- The other map tooltips in the glass (5 Dec): a dungeon's door (Dungeon.lua), a camp (Camps.lua), a boss's skull and
-- the book's ring on it (Dungeon.lua, Notebook.lua), a danger's mark (Dangers.lua), a dungeon's things (DungeonObjects.lua).
-- Their parts here, where the quest pins' are: whether the glass is to be had, its size, a quest's row.
function ns.GlassTipOn() return GlassOn() end
function ns.GlassTipScale(host) return GlassScale(host) end
local GLASS_DIM = { 0.52, 0.50, 0.46 }   -- (the glass's faint, for a level column, which takes { r, g, b })
local STATE_SAID = { have = { "in your log", "green" }, done = { "done", "faint" } }
-- a quest's row as the quest pins draw it: the map's own "!" (not taken) or "?" (in your log: grey until it is
-- complete, as the game's own), the level in its colour, the gold name. A quest done: no mark, the name and level
-- faint. state: "have", "done" or nil (not taken), as the book's ns.NotebookQuests; name: its name where the data has
-- none (a Forever page's quest without an id); said: its state in words at the right ("in your log", "done", "not
-- taken"), as the game's tooltip said them on a dungeon's door; a string: its words for one not taken ("found inside")
-- a quest's state for a row: "have" (in your log), "done", or nil (not taken)
function ns.GlassQuestState(id)
    if type(id) ~= "number" then return nil end
    local QL = ns.QuestLogPretend or C_QuestLog
    if QL and QL.IsOnQuest and select(2, pcall(QL.IsOnQuest, id)) == true then return "have" end
    if C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and select(2, pcall(C_QuestLog.IsQuestFlaggedCompleted, id)) == true then
        return "done"
    end
    return nil
end
function ns.GlassQuestRow(id, state, name, said)
    local title, lvl, lc = name, nil, nil
    if type(id) == "number" then
        local _, _, _, _, t = QuestLine(id, name)
        title = t
        lvl, lc = GlassLevel(id)
    end
    local row = { quest = true, text = title or "?", lvl = lvl, lvlC = lc }
    if state == "done" then
        -- (a quest's name stays in the quests' gold, done or not: the user, 6 Dec, of an heirloom's tooltip, "Gold for
        -- quest title. Check all." A quest done says so by its missing mark, its faint level and "done" where said)
        row.lvlC = GLASS_DIM
    elseif type(id) == "number" and ns.DressQuestIcon then
        if state == "have" then
            local ready = ns.ToldComplete and ns.ToldComplete(id) and true or false
            row.mark, row.markC = "?", ready and GLASS_GOLD or GLASS_DIM
            row.dress = function(t)
                ns.DressQuestIcon(t:GetParent(), t, "turnins", { id = id })
                if not ready then
                    t:SetDesaturated(true)
                    t:SetVertexColor(0.78, 0.78, 0.78, 1)
                end
            end
        else
            row.mark, row.markC = "!", lc
            row.dress = function(t) ns.DressQuestIcon(t:GetParent(), t, "questie", { level = lvl, id = id }) end
        end
    end
    if said then
        local s = STATE_SAID[state] or { type(said) == "string" and said or "not taken", "faint" }
        row.right, row.rightC = s[1], s[2]
    end
    return row
end
-- a quest's id by its name, for a thing's "For: Knowledge in the Deeps" (Data/DungeonObjects.lua names its quests by
-- name): the one in your log, else the one your race may take, else the lowest. Our own quest data, read once
local byName
function ns.QuestIdByName(name)
    if type(name) ~= "string" or name == "" then return nil end
    if not byName then
        byName = {}
        local Q = ns.WorldQuestData and ns.WorldQuestData.quests
        for id, r in pairs(Q or {}) do
            local n = type(r) == "table" and r[1]
            if type(n) == "string" then
                local list = byName[n] or {}
                list[#list + 1] = id
                byName[n] = list
            end
        end
        for _, list in pairs(byName) do table.sort(list) end
    end
    local list = byName[name]
    if not list then return nil end
    if #list == 1 then return list[1] end
    local QL = ns.QuestLogPretend or C_QuestLog
    for _, id in ipairs(list) do
        if QL and QL.IsOnQuest and select(2, pcall(QL.IsOnQuest, id)) == true then return id end
    end
    local race = UnitRace and select(3, UnitRace("player"))
    local bit = race and ((race == 95 and 2 ^ 32) or (race == 96 and 2 ^ 33) or (race <= 30 and 2 ^ (race - 1)))
    if bit then
        local Q = ns.WorldQuestData.quests
        for _, id in ipairs(list) do
            local races = tonumber(Q[id][4]) or 0
            if races == 0 or math.floor(races / bit) % 2 == 1 then return id end
        end
    end
    return list[1]
end

-- Any quest pin's tooltip (Learn.lua's too): npcs / spots as Gather makes
-- them (a quest may carry title, level, repeatable of its own); questie:
-- Questie's tooltip where it's loaded; hints: grey lines at the bottom.
-- One log on (and not Questie's tooltip): the glass instead, and true back: then ctl (the pin's click hints, as
-- ns.PinHints takes them) and more (Shift's own lines) are said in it, and the caller adds nothing to the game's
function ns.QuestTooltip(pin, npcs, spots, questie, hints, ctl, more)
    hovered = pin
    ns.ShiftRefresh(pin, function(p) p:OnEnter() end)
    if not (questie and ns.db.questie.tooltip and QuestieLoader) and GlassOn() then
        local ok, done = pcall(GlassOwnTip, pin, npcs or {}, spots or {}, IsShiftKeyDown(), hints, ctl, more)
        if ok and done then
            if GameTooltip:IsShown() and GameTooltip:GetOwner() == pin then GameTooltip:Hide() end
            return true
        end
        if not ok and not glassFailed then
            glassFailed = true
            ns.Log("The glass tooltip failed, using the game's:", tostring(done))
        end
    end
    -- (questie.tooltip on: Questie's for all of them, else ours for all of them)
    if not (questie and ns.db.questie.tooltip and QuestieTip(pin, npcs, spots)) then
        GameTooltip.ShownAsMapIcon, GameTooltip._Rebuild = nil, nil
        OwnTip(pin, npcs, spots or {}, IsShiftKeyDown())
    end
    -- (not with Shift held: you're reading, not looking for what to click)
    if not IsShiftKeyDown() then
        for _, h in ipairs(hints or {}) do GameTooltip:AddLine(h, 0.5, 0.5, 0.5) end
    end
    GameTooltip:Show()
end

-- quest ground's rows in Questie's tooltip, with questie.tooltip on (QuestGround.lua); false: use ours
function ns.GroundQuestieTip(host, rows)
    if not ns.db.questie.tooltip then return false end
    local spots, byQuest = {}, {}
    for _, row in ipairs(rows) do
        local s = byQuest[row.quest]
        if not s then
            s = { id = row.quest.id, lines = {} }
            byQuest[row.quest], spots[#spots + 1] = s, s
        end
        s.lines[#s.lines + 1] = { who = row.part.item or row.part.what, source = row.part.item and row.part.what, objective = row.part.text }
    end
    return QuestieTip(host, {}, spots)
end

-- (the stand-in that owns Questie's tooltip)
function ns.QuestTipProxy() return proxy end

function ns.QuestTooltipLeave()
    hovered = nil
    GameTooltip:Hide()
    if ns.GlassTipHide then ns.GlassTipHide() end
    -- (Questie's own icons do this on leave; its unit tooltips wait on it)
    GameTooltip.ShownAsMapIcon, GameTooltip._Rebuild = false, nil
    if proxy then proxy:Hide() end
end

-- (the Quest log page's "also from its pins": a click on a spot or turn-in of a quest in your
-- log opens its page, Tracker.lua; a spot's glow is then in its menu)
local function OpensQuestWindow(self)
    local q = ns.db and ns.db.questlog
    return q and q.shown and q.fromPins and (self.bfiGroup == "spots" or self.bfiGroup == "turnins") and self.questId
end

function BFIQuestiePinMixin:OnEnter()
    local npcs, spots = Gather(Cluster(self))
    local function Ctl()
        return { OpensQuestWindow(self) and { "Click", "open in quest log" } or self.bfiGroup == "spots" and { "Click", "keep its quest's spots lit" } or nil,
                 self.questId and { "Shift-click", "link it in chat" } or nil,
                 TomTom and TomTom.AddWaypoint and { "Ctrl-click", "a TomTom arrow" } or nil }
    end
    -- (the glass says the hints itself, with Shift: the game's tooltip gets them here)
    if not ns.QuestTooltip(self, npcs, spots, true, nil, Ctl()) then
        ns.PinHints(Ctl())
        GameTooltip:Show()
    end
    -- an objective spot: all of its quest's spots glow (Tracker.lua)
    if self.bfiGroup == "spots" and ns.HoverQuestGlow then ns.HoverQuestGlow(self.questId) end
    ShowCamps(self, true)
end

function BFIQuestiePinMixin:OnLeave()
    ns.QuestTooltipLeave()
    if ns.HoverQuestGlow then ns.HoverQuestGlow(nil) end
    ShowCamps(self, false)
end
-- one quest icon's tooltip, for Cave.lua's minimap-style caves (owner: a frame with an
-- OnEnter method, for Shift's refresh)
function ns.QuestIconTooltip(owner, icon)
    local npcs, spots = Gather({ { icon = icon, bfiGroup = icon.group, questId = icon.id, questName = icon.name } })
    ns.QuestTooltip(owner, npcs, spots, true)
end

-- the map wires a pin's mouse-over to these (see Pin.xml)
BFIQuestiePinMixin.OnMouseEnter = BFIQuestiePinMixin.OnEnter
BFIQuestiePinMixin.OnMouseLeave = BFIQuestiePinMixin.OnLeave

-- Click (an objective spot): its quest's spots lit; Ctrl-click: a TomTom arrow to the pin
-- (again: off); Shift-click with chat open: a link to the quest. Right-click: its menu (the
-- quest's page, the arrow, the glow, hiding a giver's quests: asks first, /bfi unhide brings
-- them back)

local function QuestArrow(self)
    local icon = self.icon or {}
    if not icon.x then return end
    ns.PinArrow(self, (icon.who and icon.who .. ": " or "") .. (self.questName or ""), icon.x / 100, icon.y / 100)
end

function BFIQuestiePinMixin:OnMouseUp(button)
    local icon = self.icon or {}
    if button == "RightButton" then
        local items = {}
        local quests = icon.quests or { self.questId }
        if #quests > 1 and ns.OpenQuest then
            -- a giver with several: a row for each quest's details, by name
            for _, id in ipairs(quests) do
                local _, _, _, _, title = QuestLine(id)
                items[#items + 1] = { "details: " .. title, function() ns.OpenQuest(id) end }
            end
        elseif self.questId and ns.OpenQuest then
            items[#items + 1] = { "quest details", function() ns.OpenQuest(self.questId) end }
        end
        if self.bfiGroup == "spots" and self.questId and ns.ToggleFocus then
            items[#items + 1] = { ns.IsFocused(self.questId) and "unfocus quest" or "focus quest", function() ns.ToggleFocus(self.questId) end }
        end
        if self.bfiGroup == "spots" and self.questId and ns.ToggleQuestGlow then
            items[#items + 1] = { "highlight its spots on/off", function() ns.ToggleQuestGlow(self.questId) end }
        end
        if self.bfiGroup == "questie" then
            local what = #quests == 1 and ("\"" .. (self.questName or "") .. "\"") or (#quests .. " quests")
            items[#items + 1] = { #quests == 1 and "hide this quest" or "hide these quests", function()
                ns.Ask({ text = "Hide " .. what .. " from the map?", sub = "Type /waymark unhide to show them again.",
                         ok = "Hide", cancel = "Keep them",
                         onAccept = function() if ns.HideQuests then ns.HideQuests(quests) end end })
            end }
        end
        if TomTom and TomTom.AddWaypoint and icon.x then
            items[#items + 1] = { "TomTom arrow here", function() QuestArrow(self) end }
        end
        -- (the Lab's route, while it's on: this first, the rest planned from here)
        if ns.RouteGoTo and ns.RouteIsOn and ns.RouteIsOn() and self.questId then
            local kind = self.bfiGroup == "questie" and "pickup" or self.bfiGroup == "turnins" and "turnin" or "work"
            items[#items + 1] = { "route: I'm going here", function()
                local map = self.GetMap and self:GetMap()
                ns.RouteGoTo(self.questId, kind, map and map:GetMapID(), icon.x and icon.x / 100, icon.y and icon.y / 100)
            end }
        end
        -- (dev only, DevBar.lua: a report for Claude when the pin is wrong, a click a choice, the user 2026-11-08)
        if ns.ReportMenu then
            items[#items + 1] = { "report...", function()
                local map = self.GetMap and self:GetMap()
                ns.ReportMenu({ questName = #quests == 1 and self.questName or nil, quests = quests, group = self.bfiGroup,
                    who = icon.who, map = map and map:GetMapID(),
                    x = icon.x and math.floor(icon.x * 10) / 10, y = icon.y and math.floor(icon.y * 10) / 10 })
            end }
        end
        if #items > 0 and ns.QuillMenu then ns.QuillMenu(items) end
        return
    end
    if button ~= "LeftButton" then return end
    if IsControlKeyDown() and TomTom and TomTom.AddWaypoint then
        QuestArrow(self)
    elseif IsShiftKeyDown() then
        if self.questId then ns.LinkQuestInChat(self.questId, self.questName) end
    elseif OpensQuestWindow(self) and ns.ShowQuestWindow then
        ns.ShowQuestWindow(self.questId)
    elseif self.bfiGroup == "spots" and self.questId and ns.ToggleQuestGlow then
        -- an objective spot: its quest's glow held on until clicked again (Tracker.lua)
        ns.ToggleQuestGlow(self.questId)
    end
end
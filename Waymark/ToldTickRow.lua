local _, ns = ...

-- THE TICK ROW (out of the Lab 7 Dec, with the quest marks): the zone's own quests' ticks, one row with a diamond in
-- front, on every map size.
-- The user, 7 Dec: "Temp solution for the ticks under title: Make them default top left corner of the small map. Make
-- them be attached to eachother in a row, but moveable (whole row) with a click and drag. Diamond in front of them
-- cycles all in layers. They catch up in the highest layer, and go to rest together. This row is moveable off the map
-- (needs a return button in settings). right clicking diamond gives a dropdown. Lock/unlock, and 3 sizes to choose."
-- It replaces the ticks under the world map's title (1 and 5 Dec): the same quests, the same signs (an upright tick
-- at rest, a dot for dots, three leaning strokes for hatching), the same muted colours, the same pointer and click
-- per tick. QuestMarkLayers.lua lays it (ns.ToldTickRowLay, from where its title's ticks were laid) and keeps the
-- shared state (its TITLE: ids, over, frame, n), which its place pointer reads (ns.ToldBlendPoint: over = a tick's
-- number, 0 the diamond, whose pointer is every quest of the row as a place's name is). Nothing here runs by itself:
-- until QuestMarkLayers.lua calls ns.ToldTickRowLay no frame is made.
--   Where: the top left corner of the map's picture, inside it; under the small map's header when the header lies
--   over that corner; on the big map under its lettered title, where the ticks stood. Dragged (a plain drag on the
--   row, the frame's own drag: a click without movement stays a click), it stays where it was put, kept per
--   character for the small and the big map apart (WaymarkCharDB.tickRow), and may leave the map; it is the map's
--   child, so it shows and hides with it. Settings > Quests > Quest marks: "Bring the tick row back", its size and
--   "Locked" (the same as the diamond's menu); /tickrow back or look (below).
--   Let go ON the map's picture (the row's middle inside it), it is kept from the picture's corner and follows the
--   map, each map its own place; let go OFF it, it is PARKED: one place on the screen (tickRow.park, UIParent's
--   units) for the small map, the big map and the world window alike, unmoved when a map is dragged, resized, scaled
--   or opened (the user, 7 Dec: "Moving them off map, then moving map moves them"; "it hides when i open worldmap").
--   Let go on either map's picture, it is parked no more. The test runs at each drop only, and once for a place saved
--   before (no kind). Parked = its day colours: the same one rule.
--   The diamond: left click, the place name's ladder for every quest of the row (ns.ToldBlendPlaceClick: each up one
--   layer to its own top, then all to rest together); right click, the menu: Lock or Unlock, Small, Medium, Large.
--   Art (8 Dec; the user, 7 Dec: "Needs big by default i think, but textures are kinda meh for that. Better look?
--   especially the dots"; of look A wired, 8 Dec: "Looks a litte flat and cartooney compared to the real dots and
--   hatching"): the dot sign is the map's own dot and the hatching sign a patch of the map's own hatching (below,
--   THE MAP'S OWN MARKS IN SMALL). Look A ("the pen", Media/Marks/TickRowPen.tga by tools/tick_row_look.py; its table
--   mockups/told-marks/work/tick-row-look/bake/cells.json, the recipe wiring.md beside it) is kept for the diamond's
--   facets and every sign's gold halo under the pointer; pointed = A's "Over" cells, no larger scale. The tick is the
--   map's own tick in small since 8 Dec (TICKPEN), the signs a step of 1.10 h apart. Medium is the default size (the
--   sizes moved up one on 8 Dec: Medium is the old Large). On the world map's title (its dark pool, WorldPanel.lua's
--   ns.WorldTitlePool) the row is drawn in pale ink (the user, 7 Dec: "hiding in the title i think. the dark backing").
-- Our own frames only: the map's and its border's levels are never touched; nothing protected; OnUpdate only while
-- the row is dragged.

local ART = ns.MARKS_MEDIA .. "TickRowPen"
local SHEET_W, SHEET_H = 512, 256
-- (h: a sign's height in UI units; W, H: a cell on the sheet, drawn at half that in UI units (times k); y: the size's
-- first row. Each glyph has six cells in a row, 12 to a sheet row, two rows a size: tools/tick_row_look.py, cells.json)
-- THE SIZES (the user, 8 Dec: "Drop small. Make medium the new small, large the new medium and a step over large?"):
-- Small is the sheet's medium cells (h 13), Medium its large (h 17, the default: "Needs big by default"), Large a step
-- over by the same 17/13 (h 22.23), from the large cells drawn 1.31 as large (1.55 sheet px a UI unit: at 1.18 screen px
-- a UI unit still 1.31 sheet px a screen px, shrunk, never stretched). The sheet's small cells (y 188) are no size now
local SIZES = {
    s = { h = 13, W = 33, H = 41, y = 106 },
    m = { h = 17, W = 42, H = 53, y = 0 },
    l = { h = 17 * 17 / 13, W = 42, H = 53, y = 0, k = 17 / 13 },
}
local B = 2                     -- (sheet px a UI unit)
local GLOW_SCALE = 0.6          -- (a glow cell holds its halo at 0.6: drawn 1/0.6 as large)
-- (a sign's step, of h. The user, 8 Dec, of the row at 0.85: "They sit very close tho": at 1.10 about a third of a
-- sign of clear ground lies between two dots' rims; the diamond's distance to the first sign grows by the same 1.10/0.85)
local GAP = 1.10
local GAP_WAS = 0.85
-- THE TICK (the user, 8 Dec, of look A's tick: "tick looks like a worm poking its head up"): the map's own tick in
-- small (QuestMarkLayers.lua's blend, TICK and the "flick" look): one stroke of the pen's sheet (WayPen, the Cs pen's
-- cells, the bucket whose ink is nearest the width wanted, as PenAt picks), laid on moved corners as the pen lays it
-- (QuestMarkPen.lua's Run: a round start, the line, a round end), drawn from its head down: set down full, thinning
-- by 0.75 to its foot (the hand's "flick", never under 0.3 of the pen), a little swell near 0.4 of the way. Its lean the
-- map's (1.4 art px over its 10), its top to the right; its weight the map's (the colour 1.3, the dark edge 2.0 art px
-- of its 10 long). Of h: len, the stroke's length; core and edge, the ink's width, of len. Straight: the map's 0.2 art
-- px of bend is no pixel here. No paper breath under it (the row's colour rules, as A's tick had)
local TICKPEN = { len = 1.0, lean = 0.14, core = 0.13, edge = 0.20, flick = 0.75, floor = 0.3, swell = 0.42, bump = 0.12,
                  tail = 0.92, ink = { 1.0, 0.6, 0.75 } }      -- (tail: the foot's round end's ink; ink: PEN_INK.Cs)
local KIND = { body = 0, bodyOver = 1, edge = 2, edgeOver = 3, glow = 4, glowOver = 5 }
local SIZE_NAMES = { { "s", "Small" }, { "m", "Medium" }, { "l", "Large" } }
local REST, DOT, HATCH, DIAMOND = 1, 2, 3, 4
local MAX = 12                  -- (as many ticks as hung under the title)
local MARGIN = 5                -- (from the picture's corner, in the row's units)
local BRASS = { 0.90, 0.72, 0.45 }      -- (the diamond's lighter brass: its facets are value, 1 to 0.56)
local INK = { 0.07, 0.05, 0.03 }
local PALE = { 0.925, 0.87, 0.745 }     -- (the thin pale pen edge on dark ground)
local GOLD = { 0.94, 0.76, 0.32 }       -- (QuestGround.lua's GOLD: the pointed sign's halo)
-- THE TITLE'S DARK POOL: pale ink while the row's centre lies in this middle part of the pool's box (of its width and
-- height, centred; the pool fades toward its rim). The user tunes by eye. And the gold halo's alpha there
local POOL_W, POOL_H = 0.70, 0.60
local PALE_GLOW = 0.55
-- THE MAP'S OWN MARKS IN SMALL (the user, 8 Dec, of look A beside the map: "Looks a litte flat and cartooney compared to
-- the real dots and hatching"): the dot sign is QuestGround.lua's dot (its core art tinted, on its pewter rim art 1.58
-- as large, the art's size picked by the pixels drawn as Tier there), the hatching sign three runs of the map's own
-- hatching: its single-dash segments (Media/Marks/HatchClumps, the kind "50s"), at its 50 degrees, alpha 1.
-- DOT: the core's side, of h: 0.75 h = 12.75 UI at Large, the map's 15 screen px (DOT_PX) at the user's 1.18 px a UI
-- unit. HATCHING (the coordinator, 8 Dec: the first patch was "a faint pink smudge between the dots, on grass it is
-- nearly gone, and at Small it touches the next dot"; the map's hatching "reads as three or four separate runs with
-- clear paper between them"): three runs `space` art px apart (between their middles, across the slant), each one
-- dash, the outer two slid back along the slant by `lean` of that (the three step down like a short ladder, so they
-- take less of the row's width); `art` UI units an art px per size, shrunk where the runs would leave the sign's own room (never touching the
-- neighbour's dot: the room is 0.38 h less `clear` either side of the middle); `weight` the stroke's weight against
-- the map's own at that size (the dash drawn twice, side by side); parked off the map a hair-thin under-stroke in the
-- dot rim's ink (`under` art px round each dash), as the dot's pewter rim holds it on grass; none on the map's paper
local DOT_ART = { core = { ns.MEDIA .. "GroundDot", ns.MEDIA .. "GroundDotBig", ns.MEDIA .. "GroundDotHuge" },
                  rim = { ns.MEDIA .. "GroundDotRim", ns.MEDIA .. "GroundDotRimBig", ns.MEDIA .. "GroundDotRimHuge" } }
local DOT_SIZE, DOT_RIM, DOT_PALE = 0.75, 1.58, 1.22     -- (the pale edge on the dark pool: the core's own disc, 1.22 as large)
local HATCHING = { slant = 50, cells = { 20, 22, 23 }, along = { 0.4, 0, -0.3 }, clear = 0.6, under = 0.45,
                   -- (the sizes moved up one, 8 Dec: Small has the old Medium's recipe, Medium the old Large's, Large
                   -- the old Large's at the new scale, 17/13 as large an art px)
                   space = { l = 5.2, m = 5.2, s = 4.2 }, lean = { l = 0.6, m = 0.6, s = 0.6 },
                   art = { l = 0.95 * 17 / 13, m = 0.95, s = 0.95 }, weight = { l = 1.3, m = 1.3, s = 1.4 }, alpha = 1,
                   lift = 0.35, pen = 1.72 }      -- (lift: toward pale on dark; pen: the map's stroke, art px)
local DIA_FRAME, RIM_INK = 1.155, { 0.125, 0.086, 0.059 }  -- (the diamond's fine frame: its own facets 1.155 as large, the rim's ink)

local ROW = { ticks = {} }
ns.toldTickRow = ROW            -- (for the checks)

-- (the drag's record and the mode record are the dev's alone: written only with ns.TickRowDev, which Lab/MarksDev.lua
-- sets; no build has it, and a record a dev copy left behind is cleared at the first look. The code critic, 7 Dec)
local function Saved()
    if not WaymarkCharDB then return {} end
    local t = WaymarkCharDB.tickRow
    if type(t) ~= "table" then
        t = {}
        WaymarkCharDB.tickRow = t
    end
    if not ns.TickRowDev and (t.lastDrag ~= nil or t.modeLog ~= nil) then t.lastDrag, t.modeLog = nil, nil end
    -- (the sizes moved up one, 8 Dec: a size picked before keeps its size on the screen, once: Large is Medium now,
    -- Medium and Small are Small)
    if t.sizeV == nil then
        if t.size == "l" then t.size = "m" elseif t.size == "m" then t.size = "s" end
        t.sizeV = 1
    end
    return t
end
ROW.Saved = Saved
local function SizeKey()
    local s = Saved().size
    return SIZES[s] and s or "m"        -- (today's Medium: the old Large, 8 Dec: "Needs big by default i think")
end
local function Locked() return Saved().lock and true or false end
-- (for the settings' rows: Settings > Quests > Quest marks, per character as the diamond's menu keeps them)
function ns.ToldTickRowSize(v)
    if v ~= nil and SIZES[v] then
        Saved().size = v
        if ns.ToldTickRowState then ns.ToldTickRowState() end
    end
    return SizeKey()
end
function ns.ToldTickRowLocked(v)
    if v ~= nil then Saved().lock = v and true or nil end
    return Locked()
end

-- (the map now shown: its own saved place)
local function MapKey() return (ns.MapIsBig and ns.MapIsBig()) and "big" or "small" end

local function Soon()
    if ns.ToldSoon then ns.ToldSoon() end
    if ns.QuestGroundSoon then ns.QuestGroundSoon() end
end

-- a sign's cell on the sheet (its kind: body, edge, glow, each with an Over for the pointed sign), cut and sized: body
-- and edge at the cell's half (B), a glow 1/0.6 of that
local function Cell(tex, glyph, kind, z)
    local S = SIZES[z]
    local i = (glyph - 1) * 6 + KIND[kind]
    local x, y = (i % 12) * S.W, S.y + math.floor(i / 12) * S.H
    tex:SetTexture(ART)
    tex:SetTexCoord(x / SHEET_W, (x + S.W) / SHEET_W, y / SHEET_H, (y + S.H) / SHEET_H)
    local k = (kind:find("^glow") and 1 / GLOW_SCALE or 1) * (S.k or 1)
    tex:SetSize(S.W / B * k, S.H / B * k)
end
ROW.SIZES, ROW.KIND, ROW.SHEET = SIZES, KIND, { SHEET_W, SHEET_H }      -- (for the checks)
-- a whole texture of the map's own art at a side (UI units)
local function Whole(tex, file, side)
    tex:SetTexture(file)
    tex:SetTexCoord(0, 1, 0, 1)
    tex:SetSize(side, side)
end
-- which of the dot's three arts for this side, as QuestGround.lua's Tier picks: by the pixels it covers
local function Tier(side, f)
    local h = 1080
    if GetPhysicalScreenSize then h = select(2, GetPhysicalScreenSize()) or 1080 end
    local px = side * (f and f:GetEffectiveScale() or 1) * h / 768
    return px <= 12 and 1 or px <= 26 and 2 or 3
end
ROW.Tier = Tier

-- THE HATCHING'S RUNS, art px from the sign's middle (y down): three single dashes of the map's own segments, side by
-- side across the slant, stepped back along it by the size's lean, a little staggered (a hand, not a ruler). Each: its
-- cell, the cell's middle, the dash's two ends. Worked out once a size
function ROW.Patch(z)
    z = SIZES[z] and z or "l"
    ROW.patch = ROW.patch or {}
    if ROW.patch[z] then return ROW.patch[z] end
    local C = ns.HatchClumps
    local k = C and C.kinds and C.kinds["50s"]
    if not k then return nil end
    local P = HATCHING
    local a = math.rad(P.slant)
    local ux, uy = math.cos(a), -math.sin(a)
    local nx, ny = -uy, ux
    local out = { ux = ux, uy = uy, nx = nx, ny = ny }
    for i = 1, 3 do
        local d = (i - 2) * P.space[z]
        local t = P.along[i] - P.lean[z] * d
        local mx, my = nx * d + ux * t, ny * d + uy * t              -- (the dash's middle)
        local sx, sy = mx - ux * k.len / 2, my - uy * k.len / 2     -- (its start: the kind's anchor in the cell)
        out[i] = { x = sx - k.ax + C.cell / 2, y = sy - k.ay + C.cell / 2, cell = P.cells[i],
                   ends = { sx, sy, mx + ux * k.len / 2, my + uy * k.len / 2 } }
    end
    ROW.patch[z] = out
    return out
end

-- THE TITLE'S DARK POOL (WorldPanel.lua's ns.WorldTitlePool: its box in the screen's own measure, or nil): the row's
-- centre in the box's middle part. Asked where the row is laid, placed or let go, and in the hour's once-a-second look
local function Pale()
    local f = ROW.frame
    if not (f and ns.WorldTitlePool) then return false end
    local l, b, w, h = ns.WorldTitlePool()
    if not (l and b and w and h) then return false end
    local fl, ft = f:GetLeft(), f:GetTop()
    if not (fl and ft) then return false end
    local s = f:GetEffectiveScale()
    local cx, cy = (fl + (f:GetWidth() or 0) / 2) * s, (ft - (f:GetHeight() or 0) / 2) * s
    local mx, my = l + w / 2, b + h / 2
    return math.abs(cx - mx) <= w * POOL_W / 2 and math.abs(cy - my) <= h * POOL_H / 2
end
ROW.Pale = Pale

-- the pointed sign's halo, under its edge (blended as the map's own gold); hidden till pointed
function ROW.Glow(f)
    local g = f:CreateTexture(nil, "ARTWORK", nil, 0)
    g:SetBlendMode("BLEND")
    g:Hide()
    return g
end

-- the row's frame, made once (a child of the map: shown and hidden with it)
local Place, Drag
-- a press on the row (counted: a press that became a drag is no click). A fresh press with no other button held ends
-- the eating of the presses that a right click in a drag began (ROW.eat, Drag.Update)
local function Pressed(_, button)
    ROW.press = (ROW.press or 0) + 1
    if ROW.eat and not ROW.drag and IsMouseButtonDown then
        if not IsMouseButtonDown(button == "RightButton" and "LeftButton" or "RightButton") then ROW.eat = nil end
    end
end
local function Hit(f, k)
    local hit = CreateFrame("Frame", nil, f)
    if hit.EnableMouse then hit:EnableMouse(true) end
    if hit.RegisterForDrag then hit:RegisterForDrag("LeftButton") end
    hit:SetScript("OnEnter", function()
        if ROW.T then ROW.T.over = k end
        if ns.ToldTickRowState then ns.ToldTickRowState() end
        Soon()
    end)
    hit:SetScript("OnLeave", function()
        if ROW.T and ROW.T.over == k then ROW.T.over = false end
        if ns.ToldTickRowState then ns.ToldTickRowState() end
        Soon()
    end)
    hit:SetScript("OnMouseDown", Pressed)
    hit:SetScript("OnMouseUp", function(_, button) ns.ToldTickRowClick(k, button) end)
    hit:SetScript("OnDragStart", function() Drag.Start() end)
    hit:SetScript("OnDragStop", function() Drag.Stop() end)
    return hit
end
local function Make(map)
    local f = CreateFrame("Frame", nil, map)
    f:Hide()
    if f.SetClampedToScreen then f:SetClampedToScreen(true) end      -- (off the map, never off the screen)
    if f.EnableMouse then f:EnableMouse(true) end
    if f.RegisterForDrag then f:RegisterForDrag("LeftButton") end
    f:SetScript("OnMouseDown", Pressed)
    f:SetScript("OnDragStart", function() Drag.Start() end)
    f:SetScript("OnDragStop", function() Drag.Stop() end)
    f:SetScript("OnShow", function() Place() end)
    f:SetScript("OnHide", function()
        if ROW.drag then ROW.drag.hidden = true Drag.Stop() end
        pcall(ROW.Note, "hidden")      -- (who hid it, for /tickrow look: its own Hide or its map's)
    end)
    map:HookScript("OnShow", function() pcall(ROW.Watch) end)
    ROW.frame = f
    ROW.dia = { glow = ROW.Glow(f), edge = f:CreateTexture(nil, "ARTWORK", nil, 1), tex = f:CreateTexture(nil, "ARTWORK", nil, 2), hit = Hit(f, 0) }
    -- (the picture's size or the header changed: placed again)
    local face = ns.MapFace and ns.MapFace(map) or map
    if face ~= map and face.HookScript then face:HookScript("OnSizeChanged", function() if f:IsShown() then Place() end end) end
    if hooksecurefunc and ns.UpdateZoneName then pcall(hooksecurefunc, ns, "UpdateZoneName", function() if f:IsShown() then Place() end end) end
    -- (the map's scale changed: the row's own scale set again at once, so its size on the screen and a screen place
    -- stay; before, it grew and shrank with the map until the next laying. A hook after the call, our frame only)
    if hooksecurefunc then pcall(hooksecurefunc, map, "SetScale", function() if f:IsShown() then Place() end end) end
    -- (the hour's look, once a second with the map open: after ToldStroke's Retint, which hooked it first; a recolour
    -- only when the tint moved)
    if hooksecurefunc and ns.UpdateMapHour then pcall(hooksecurefunc, ns, "UpdateMapHour", function() pcall(ROW.Rehour) pcall(ROW.Watch) end) end
    return f
end

-- WHERE: the saved place of the map now shown, from the picture's top left corner in the row's units; none saved,
-- the default: under the big map's lettered title where it stands, else the picture's corner (under the small map's
-- header where the header lies over the corner)
local function Face(map) return ns.MapFace and ns.MapFace(map) or map end
local function Level(f, map)
    -- (over the map's art and pins, in the strata of its border, as the map's header is; only our own frame is set)
    local bf = map.BorderFrame or map
    local strata = bf.GetFrameStrata and bf:GetFrameStrata() or "HIGH"
    local top = bf:GetFrameLevel() or 0
    if ns.MapBorderLevel then top = math.max(top, ns.MapBorderLevel(map) or 0) end
    if ns.BorderLevel then top = math.max(top, ns.BorderLevel() or 0) end
    local want = math.min(top + 12, 9800)
    if f.GetFrameStrata and f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
    if f:GetFrameLevel() ~= want then f:SetFrameLevel(want) end
end
function ROW.Default(map, f)
    local face = Face(map)
    if MapKey() == "big" then
        local btn = ns.WorldTitleButton and ns.WorldTitleButton() or nil
        if btn then
            local bs, rs = btn:GetEffectiveScale(), f:GetEffectiveScale()
            return btn, "BOTTOMLEFT", 3 * bs / rs, -1 * bs / rs
        end
        return face, "TOPLEFT", MARGIN, -MARGIN
    end
    -- (the small map's header, when it lies over the corner: the row under it)
    local y = -MARGIN
    local hd = ns.ZoneHeader
    if hd and hd.IsVisible and hd:IsVisible() then
        local hs, fs, rs = hd:GetEffectiveScale(), face:GetEffectiveScale(), f:GetEffectiveScale()
        local hb, hl, ft, fl = hd:GetBottom(), hd:GetLeft(), face:GetTop(), face:GetLeft()
        if hb and hl and ft and fl then
            local right = fl * fs + (MARGIN + (f:GetWidth() or 0)) * rs
            if hb * hs < ft * fs and hl * hs < right then
                y = math.min(y, -((ft * fs - hb * hs) / rs + 3))
            end
        end
    end
    return face, "TOPLEFT", MARGIN, y
end
function Place()
    local f, map = ROW.frame, BattlefieldMapFrame
    if not (f and map) then return end
    -- (the row's size on screen the addon's own, whatever the map's scale: as the map's header)
    local want = (UIParent and UIParent:GetEffectiveScale() or 1) * (ns.AddonScale and ns.AddonScale() or 1)
    local ms = map:GetEffectiveScale()
    if ms and ms > 0 then
        local s = want / ms
        if math.abs((f:GetScale() or 1) - s) > 0.001 then f:SetScale(s) end
    end
    Level(f, map)
    -- (laid in the middle of a drag: the marks' laying, the map's scale. It stays under the pointer: it was thrown back
    -- to its saved place until the drag's next frame)
    local d = ROW.drag
    if d then
        d.relaid = (d.relaid or 0) + 1
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", Face(map), "TOPLEFT", d.nx or d.x, d.ny or d.y)
        return
    end
    f:ClearAllPoints()
    local t = Saved()
    ROW.Migrate(t)
    local p, at = t.park, t[MapKey()]
    if type(p) == "table" and tonumber(p[1]) and tonumber(p[2]) then
        -- (PARKED: one place on the screen whichever map is up, small, big or the world window)
        ROW.ToScreen(f, p[1], p[2])
    elseif type(at) == "table" and tonumber(at[1]) and tonumber(at[2]) and at.kind ~= "screen" then
        f:SetPoint("TOPLEFT", Face(map), "TOPLEFT", at[1], at[2])
        ROW.where = "saved"
        -- (a place saved before 7 Dec's mend: on the picture or off it, decided once, from where it lies now)
        if at.kind == nil then ROW.Decide(f, at) end
    else
        -- (none saved for this map, or its old per-map screen place, which the park has taken over: the default)
        local to, point, x, y = ROW.Default(map, f)
        f:SetPoint("TOPLEFT", to, point, x, y)
        ROW.where = "default"
    end
    if ROW.Where then ROW.Where() end      -- (on the map or off it: its colours with the hour or the day's)
    if ROW.Watch and f:IsShown() then ROW.Watch() end      -- (shown: a laying records after its Show)
end
ROW.Place = Place

-- MOVING: the frame's own drag (it begins only once the pointer moves with the button down, so a click stays a click);
-- the row follows the pointer each frame while held, and only then
Drag = {}
local function Offsets(f, map)
    local face = Face(map)
    local fs, rs = face:GetEffectiveScale(), f:GetEffectiveScale()
    local l, t, fl, ft = f:GetLeft(), f:GetTop(), face:GetLeft(), face:GetTop()
    if not (l and t and fl and ft) then return nil end
    return (l * rs - fl * fs) / rs, (t * rs - ft * fs) / rs
end
function Drag.Start()
    local f, map = ROW.frame, BattlefieldMapFrame
    ROW.dragOf = ROW.press             -- (this press was a drag: its release is no click, locked or not)
    if not (f and map) or Locked() or ROW.drag then return end
    local x, y = Offsets(f, map)
    if not x then return end
    local cx, cy = GetCursorPosition()
    -- (rightWas: a right button already held when the drag began is no right click in it)
    ROW.drag = { x = x, y = y, cx = cx, cy = cy, frames = 0, unseen = 0,
                 rightWas = IsMouseButtonDown and IsMouseButtonDown("RightButton") or false }
    f:SetScript("OnUpdate", Drag.Update)
end
-- THE DRAG'S RECORD (the user, 7 Dec: "they also dissapeared when i was pulling them around"; cause not yet seen):
-- each drag's last record in WaymarkCharDB.tickRow.lastDrag, read by /tickrow look (Lab/MarksDev.lua). Counted per
-- frame of the drag only. The dev's alone (ns.TickRowDev)
local function Record(f, d, how)
    if not ns.TickRowDev then return end
    local map = BattlefieldMapFrame
    local ea = f.GetEffectiveAlpha and f:GetEffectiveAlpha() or nil
    Saved().lastDrag = {
        how = how, frames = d.frames or 0, unseen = d.unseen or 0, hidden = d.hidden or nil, relaid = d.relaid or 0,
        minAlpha = d.minA and math.floor(d.minA * 100 + 0.5) / 100 or nil, alpha = ea and math.floor(ea * 100 + 0.5) / 100 or nil,
        strata = f.GetFrameStrata and f:GetFrameStrata() or nil, level = f.GetFrameLevel and f:GetFrameLevel() or nil,
        mapStrata = map and map.GetFrameStrata and map:GetFrameStrata() or nil,
        mapAlpha = map and map.GetAlpha and math.floor((map:GetAlpha() or 1) * 100 + 0.5) / 100 or nil,
        parentIsMap = f.GetParent and f:GetParent() == map or false, map = MapKey(),
        world = ns.WorldMapUp and ns.WorldMapUp() and true or nil,
    }
end
function Drag.Update()
    local f, d, map = ROW.frame, ROW.drag, BattlefieldMapFrame
    if not (f and d and map) then return end
    if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then Drag.Stop() return end
    -- (the user, 7 Dec: "right click while dragging should put them back to default": a right press in the drag ends
    -- it, the row at its default place as "Bring the tick row back"; that press and the left's release are no clicks)
    local right = IsMouseButtonDown and IsMouseButtonDown("RightButton") or false
    if right and not d.rightWas then
        ROW.eat = true
        ns.ToldTickRowBack()
        return
    end
    d.rightWas = right
    local cx, cy = GetCursorPosition()
    local s = f:GetEffectiveScale()
    d.nx, d.ny = d.x + (cx - d.cx) / s, d.y + (cy - d.cy) / s
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", Face(map), "TOPLEFT", d.nx, d.ny)
    d.frames = d.frames + 1
    if f.IsVisible and not f:IsVisible() then d.unseen = d.unseen + 1 end
    local a = f.GetEffectiveAlpha and f:GetEffectiveAlpha()
    if type(a) == "number" and (not d.minA or a < d.minA) then d.minA = a end
end
function Drag.Stop()
    local f, d = ROW.frame, ROW.drag
    if not d then return end
    ROW.drag = nil
    if f then f:SetScript("OnUpdate", nil) Record(f, d, d.hidden and "hidden" or "let go") end
    if d.nx then
        -- let go on the map's picture: kept on this map from its corner, and parked no more (the other map back at its
        -- own map place); off it: parked on the screen for every map, this map's own place kept for later
        local at = { math.floor(d.nx * 10 + 0.5) / 10, math.floor(d.ny * 10 + 0.5) / 10 }
        local on = f and ROW.OnPicture(f)
        if on == false then
            ROW.Park(f)
        else
            at.kind = on and "map" or nil     -- (not laid out: decided at the next placing)
            local t = Saved()
            t[MapKey()], t.park = at, nil
            ROW.where = "saved"
        end
    end
    if ROW.Where then ROW.Where() end      -- (let go on the map or off it)
end
ROW.Drag = Drag

-- the row laid: the quests (the zone's own, in the order ToldStroke gives), from ToldStroke.lua's TitleTicks. T is its
-- shared state. Returns how many ticks. No quests: no row
function ns.ToldTickRowLay(T, ids, cols)
    ROW.T = T
    local map = BattlefieldMapFrame
    local f = ROW.frame
    if not (T and ids and #ids > 0 and map) then
        if T then T.ids, T.over, T.n = nil, false, 0 end
        if f then f:Hide() end
        if ROW.drag then Drag.Stop() end
        return 0
    end
    if not f then f = Make(map) end
    if f.GetParent and f:GetParent() ~= map then f:SetParent(map) end
    local n = math.min(MAX, #ids)
    for i = #ROW.ticks + 1, n do
        local t = { glow = ROW.Glow(f), edge = f:CreateTexture(nil, "ARTWORK", nil, 1), tick = f:CreateTexture(nil, "ARTWORK", nil, 2), hit = Hit(f, i) }
        ROW.ticks[i] = t
    end
    T.ids, T.n, T.cols, T.frame = ids, n, cols, f
    if type(T.over) == "number" and T.over > n then T.over = false end
    ns.ToldTickRowState()
    Place()
    f:Show()
    ROW.Watch()
    return n
end

-- THE HOUR (the coordinator, 7 Dec: at night the row was the brightest thing on the map; the user's test, "is any quest
-- mark the brightest thing on the night map? Then it is not done"). While the row sits on the map's picture it is ink
-- on the paper: a tick takes its quest's name-tick ink as the night comes (the ink a place's tick has, ToldStroke's
-- Mix(ink, colour, blendHue)), and the hour's tint on it as Col() lays it on every mark; the diamond dims with the map.
-- Dragged off the map it is a small tool on the screen: its day colours at every hour. Full day: as before, exactly.
-- Recoloured only when the hour's tint moves (MapHour.lua's look, the hook in Make) or a drag ends: never per frame
local function Light()
    if not ROW.onMap or not ns.ToldInkHour then return nil end
    local ok, H = pcall(ns.ToldInkHour)
    if not (ok and H and H.r) then return nil end
    if math.abs(H.r - 1) + math.abs(H.g - 1) + math.abs(H.b - 1) < 0.0005 and (H.w or 0) <= 0 then return nil end
    return H
end
ROW.Light = Light
-- a quest's name-tick ink (the place's tick, ToldStroke.lua's Lay: Mix(ink, its colour, ns.ToldBlendHue))
local function NameInk(id)
    local cols = ROW.T and ROW.T.cols
    local q = cols and cols[id]
    local map = BattlefieldMapFrame
    local mapID = map and map.GetMapID and map:GetMapID() or nil
    local ink = ns.ToldInk and ns.ToldInk(mapID) or { 0.25, 0.2, 0.15 }
    if not q then return ink end
    local k = math.max(0, math.min(1, (ns.ToldBlendHue and ns.ToldBlendHue() or 80) / 100))
    return { ink[1] + (q[1] - ink[1]) * k, ink[2] + (q[2] - ink[2]) * k, ink[3] + (q[3] - ink[3]) * k }
end
ROW.NameInk = NameInk
-- the hour moved (or the row went on or off the map): coloured again, only when the tint really changed
function ROW.Rehour()
    local f = ROW.frame
    if not (f and f:IsShown()) then return end
    local H = Light()
    local key = H and string.format("%.3f:%.3f:%.3f:%.3f", H.r, H.g, H.b, H.w or 0) or "day"
    -- (the same look, once a second: on the title's dark pool or off it, as the world window opens or the title moves)
    if key == ROW.hourKey and Pale() == ROW.pale then return end
    ns.ToldTickRowState()
end
-- on the map's picture: the row's middle inside it, where it lies now (nil: not laid out yet). Asked only when the
-- row is let go, and once for a place saved before the screen places
function ROW.OnPicture(f)
    local map = BattlefieldMapFrame
    if not (f and map) then return nil end
    local face = Face(map)
    local fs, rs = face:GetEffectiveScale(), f:GetEffectiveScale()
    local l, t, fl, ft = f:GetLeft(), f:GetTop(), face:GetLeft(), face:GetTop()
    local fw, fh = face:GetWidth(), face:GetHeight()
    if not (l and t and fl and ft and fw and fh) then return nil end
    local cx, cy = (l + (f:GetWidth() or 0) / 2) * rs, (t - (f:GetHeight() or 0) / 2) * rs
    return cx >= fl * fs and cx <= (fl + fw) * fs and cy <= ft * fs and cy >= (ft - fh) * fs
end
-- a place on the screen: the row's top left in UIParent's units from its bottom left, whatever the map does
function ROW.ToScreen(f, sx, sy)
    local us, rs = UIParent:GetEffectiveScale(), f:GetEffectiveScale()
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", sx * us / rs, sy * us / rs)
    ROW.where = "screen"
end
-- PARKED (the user, 7 Dec: "This row is moveable off the map"; a row parked off the map left its place when the world
-- map opened, the small and the big map's places being kept apart): one place on the screen, tickRow.park = { sx, sy }
-- in UIParent's units, for every map. Where it lies now
function ROW.Park(f)
    local l, top = f:GetLeft(), f:GetTop()
    if not (l and top) then return false end
    local rs, us = f:GetEffectiveScale(), UIParent:GetEffectiveScale()
    local p = { math.floor(l * rs / us * 10 + 0.5) / 10, math.floor(top * rs / us * 10 + 0.5) / 10 }
    Saved().park = p
    ROW.ToScreen(f, p[1], p[2])
    return true
end
-- A place saved before 7 Dec's mends (no kind), once, from where it lies now: on the picture, this map's (kind "map");
-- off it, the park when none is kept yet (kind "screen" marks it read), else this map is back at its default
function ROW.Decide(f, at)
    local on = ROW.OnPicture(f)
    if on == nil then return end
    if on then
        at.kind, at.sx, at.sy = "map", nil, nil
        return
    end
    at.kind = "screen"
    if Saved().park == nil and ROW.Park(f) then
        at.sx, at.sy = Saved().park[1], Saved().park[2]
    elseif Place then
        Place()
    end
end
-- Saves of 5d6e24da and 1cdb3b71 (a screen place per map: kind "screen", sx, sy), once (tickRow.parkV): the map shown
-- at that first placing gives the park; when it has none, the other map's. Those entries stay as they are and are
-- read as "no place on this map" from then on (the park holds it)
function ROW.Migrate(t)
    if t.parkV or not WaymarkCharDB then return end
    t.parkV = 1
    if t.park ~= nil then return end
    local cur = MapKey()
    for _, k in ipairs({ cur, cur == "big" and "small" or "big" }) do
        local a = t[k]
        if type(a) == "table" and a.kind == "screen" and tonumber(a.sx) and tonumber(a.sy) then
            t.park = { tonumber(a.sx), tonumber(a.sy) }
            return
        end
    end
end
-- on the map (ink with the hour) or a tool on the screen (its day colours): exactly where it is kept
function ROW.OnMap() return ROW.where ~= "screen" end
-- THE MODE RECORD (the user, 7 Dec: "it hides when i open worldmap"; the cause not found offline): at each change of
-- the map's mode (small, big, the world window), and half a second after it, the row as it stands, in
-- WaymarkCharDB.tickRow.modeLog (the last 10, newest first), read by /tickrow look (Lab/MarksDev.lua). A change is
-- looked for at each placing and laying, the map's OnShow and the hour's look (once a second with the map open): a
-- compare, no more. The dev's alone (ns.TickRowDev): no build writes it
function ROW.Mode() return (ns.WorldMapUp and ns.WorldMapUp()) and "world" or MapKey() end
local function R1(v) return v and math.floor(v * 10 + 0.5) / 10 or nil end
function ROW.Note(why)
    if not ns.TickRowDev then return nil end
    local f, map, t = ROW.frame, BattlefieldMapFrame, Saved()
    local log = type(t.modeLog) == "table" and t.modeLog or {}
    t.modeLog = log
    local e = { why = why, mode = ROW.Mode(), at = GetTime and R1(GetTime()) or nil, key = MapKey(), n = ROW.T and ROW.T.n or 0 }
    local at = t[e.key]
    e.kind = type(t.park) == "table" and "parked" or type(at) == "table" and (at.kind or "old") or "default"
    if f then
        e.shown, e.visible, e.where = f:IsShown() and true or false, f:IsVisible() and true or false, ROW.where
        e.alpha = f.GetEffectiveAlpha and R1(f:GetEffectiveAlpha()) or nil
        e.strata, e.level = f:GetFrameStrata(), f:GetFrameLevel()
        e.parentIsMap = f:GetParent() == map
        local s, l, top = f:GetEffectiveScale(), f:GetLeft(), f:GetTop()
        if l and top then
            e.x, e.y, e.w = R1(l * s), R1(top * s), R1((f:GetWidth() or 0) * s)
            local us = UIParent:GetEffectiveScale()
            local sw, sh = (UIParent:GetWidth() or 0) * us, (UIParent:GetHeight() or 0) * us
            e.onScreen = e.x >= 0 and e.x < sw and e.y > 0 and e.y <= sh
        end
    end
    if map then
        e.mapShown, e.mapStrata, e.mapLevel = map:IsShown() and true or false, map:GetFrameStrata(), map:GetFrameLevel()
        e.mapAlpha = R1(map:GetAlpha())
        e.mapID = map.GetMapID and map:GetMapID() or nil
        local face = Face(map)
        local fs, l, top = face:GetEffectiveScale(), face:GetLeft(), face:GetTop()
        if l and top then e.faceX, e.faceY, e.faceW, e.faceH = R1(l * fs), R1(top * fs), R1(face:GetWidth() * fs), R1(face:GetHeight() * fs) end
    end
    if why == "hidden" and debugstack then e.by = tostring(debugstack(3, 4, 0)):sub(1, 300) end
    table.insert(log, 1, e)
    while #log > 10 do table.remove(log) end
    return e
end
function ROW.Watch()
    if not ns.TickRowDev then return end
    local mode = ROW.Mode()
    if mode == ROW.lastMode then return end
    ROW.lastMode = mode
    ROW.Note("now " .. mode)
    if C_Timer and C_Timer.After then C_Timer.After(0.5, function() pcall(ROW.Note, "settled " .. mode) end) end
end
local function Where()
    local on = ROW.OnMap()
    if on ~= ROW.onMap or Pale() ~= ROW.pale then      -- (on the map or off it; on the title's dark pool or off it)
        ROW.onMap = on
        ns.ToldTickRowState()
    end
end
ROW.Where = Where

-- THE TICK'S PEN (TICKPEN above): the pen's bucket for an ink this many screen pixels wide, as PenAt picks it (the
-- Cs pen: its cells and T, E, and the stretch sb the rest of the way)
local function BakedInk(z) return math.max(TICKPEN.ink[3], TICKPEN.ink[1] * z ^ TICKPEN.ink[2]) end
function ROW.PenBucket(want)
    local QM = ns.QuestMarksParts
    local WP = QM and QM.WAY_PEN
    if not (WP and WP.zooms) then return nil end
    local best, bd
    for _, b in ipairs(WP.zooms) do
        local d = math.abs(math.log(BakedInk(b.z) / want))
        if b.Cs and (not bd or d < bd) then best, bd = b, d end
    end
    if not best then return nil end
    return WP.file, best.Cs, want / BakedInk(best.z), best.z
end
local UL, LL = UPPER_LEFT_VERTEX or 1, LOWER_LEFT_VERTEX or 2
local UR, LR = UPPER_RIGHT_VERTEX or 3, LOWER_RIGHT_VERTEX or 4
-- one piece of the pen: a cell laid on four corners (the row's units from its top left, y down): c = { ul x, y, ll x, y,
-- ur x, y, lr x, y }, the cell's left edge from ul to ll, its top from ul to ur (QuestMarkPen.lua's Quad)
local function PenPiece(f, list, n, file, cell, c, r, g, b, a, sub)
    local t = list[n]
    if not t then
        t = f:CreateTexture(nil, "ARTWORK", nil, sub)
        t:SetBlendMode("BLEND")
        if t.SetSnapToPixelGrid then t:SetSnapToPixelGrid(false) end
        if t.SetTexelSnappingBias then t:SetTexelSnappingBias(0) end
        list[n] = t
    end
    t:SetTexture(file)
    t:SetDrawLayer("ARTWORK", sub)
    t.sub = sub
    t:SetTexCoord(cell[1], cell[2], cell[3], cell[4])
    t:SetVertexColor(r, g, b, a)
    local x0, x1 = math.min(c[1], c[3], c[5], c[7]), math.max(c[1], c[3], c[5], c[7])
    local y0, y1 = math.min(c[2], c[4], c[6], c[8]), math.max(c[2], c[4], c[6], c[8])
    if x1 - x0 < 0.01 then x1 = x0 + 0.01 end
    if y1 - y0 < 0.01 then y1 = y0 + 0.01 end
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT", f, "TOPLEFT", x0, -y0)
    t:SetPoint("BOTTOMRIGHT", f, "TOPLEFT", x1, -y1)
    if t.SetVertexOffset then
        t:SetVertexOffset(UL, c[1] - x0, y0 - c[2])
        t:SetVertexOffset(LL, c[3] - x0, y1 - c[4])
        t:SetVertexOffset(UR, c[5] - x1, y0 - c[6])
        t:SetVertexOffset(LR, c[7] - x1, y1 - c[8])
    end
    t.corners = c       -- (for the checks and the picture)
    t:Show()
    return t
end
local function Sub(cell, a, b) return { cell[1] + (cell[2] - cell[1]) * a, cell[1] + (cell[2] - cell[1]) * b, cell[3], cell[4] } end
-- one stroke of the tick from its head (ax, ay) to its foot (bx, by), ink `width` UI units wide, into list from n on:
-- returns the next free n. Run's straight line with the flick's hand
function ROW.PenStroke(f, list, n, ax, ay, bx, by, width, col, a, sub)
    local pxu = 1 / math.max(0.01, f:GetEffectiveScale())
    local file, PB, sb = ROW.PenBucket(width / pxu)
    if not file then return n end
    local T, E = PB.T * sb * pxu, PB.E * sb * pxu
    local h = T / 2
    local Lend = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
    if Lend <= 0 then return n end
    local ux, uy = (bx - ax) / Lend, (by - ay) / Lend
    local nx, ny = -uy, ux
    local r, g, b = col[1], col[2], col[3]
    local cap = PB.cap[1]
    if Lend < 2 * E + 1e-6 then
        -- (shorter than its two round ends: the two meet in its middle, each cut back to where they meet)
        local mid = Lend / 2
        local mx, my = ax + ux * mid, ay + uy * mid
        local u0 = (E - mid) / (E + h)
        local L = mid + h
        local hx, hy = nx * h, ny * h
        PenPiece(f, list, n, file, Sub(cap, u0, 1), { mx + hx, my + hy, mx - hx, my - hy, mx + hx - ux * L, my + hy - uy * L, mx - hx - ux * L, my - hy - uy * L }, r, g, b, a, sub)
        PenPiece(f, list, n + 1, file, Sub(cap, u0, 1), { mx - hx, my - hy, mx + hx, my + hy, mx - hx + ux * L, my - hy + uy * L, mx + hx + ux * L, my + hy + uy * L }, r, g, b, a * TICKPEN.tail, sub)
        return n + 2
    end
    local P = TICKPEN
    local function W(s)
        local fr = s / Lend
        local press = (1 - P.flick * fr) * (1 + P.bump * math.exp(-((fr - P.swell) / 0.25) ^ 2))
        return math.max(h * math.max(P.floor, press), 0.6 * pxu)
    end
    local s0, s1 = E, Lend - E
    local sm = math.max(s0, math.min(s1, P.swell * Lend))
    local joints = { s0 }
    if sm > s0 + 1e-6 and sm < s1 - 1e-6 then joints[#joints + 1] = sm end
    joints[#joints + 1] = s1
    local up = {}
    for k, s in ipairs(joints) do
        local w = W(s)
        local px, py = ax + ux * s, ay + uy * s
        up[k] = { px + nx * w, py + ny * w, px - nx * w, py - ny * w, w }
    end
    local body = PB.body[#PB.body][1]
    for k = 1, #up - 1 do
        local p, q = up[k], up[k + 1]
        PenPiece(f, list, n, file, body, { p[1], p[2], p[3], p[4], q[1], q[2], q[3], q[4] }, r, g, b, a, sub)
        n = n + 1
    end
    -- the round start (back from the first joint to the head) and the round end (on past the last to the foot)
    local p, q = up[1], up[#up]
    local L1, L2 = (E + h) * p[5] / h, (E + h) * q[5] / h
    PenPiece(f, list, n, file, cap, { p[3], p[4], p[1], p[2], p[3] - ux * L1, p[4] - uy * L1, p[1] - ux * L1, p[2] - uy * L1 }, r, g, b, a, sub)
    PenPiece(f, list, n + 1, file, cap, { q[1], q[2], q[3], q[4], q[1] + ux * L2, q[2] + uy * L2, q[3] + ux * L2, q[4] + uy * L2 }, r, g, b, a * P.tail, sub)
    return n + 2
end

-- each tick in its quest's layer, at the row's size (laid again when the marks change: ToldStroke's TITLE.State)
function ns.ToldTickRowState()
    local T, f = ROW.T, ROW.frame
    if not (T and f and T.ids and T.n) then return end
    local z = SizeKey()
    local h = SIZES[z].h
    local gap = h * GAP                        -- (each sign the same clear room to its neighbour)
    local dw = h * 0.9                         -- (the diamond's own room)
    local x0 = 3
    -- (the first sign's middle from the diamond's: what it was at the 0.85 step, grown by the same 1.10/0.85)
    local first = (dw / 2 + 2 + h * GAP_WAS / 2) * GAP / GAP_WAS
    local cy = -2 - h / 2
    local L = Light()
    ROW.hourKey = L and string.format("%.3f:%.3f:%.3f:%.3f", L.r, L.g, L.b, L.w or 0) or "day"
    local lr, lg, lb, lw = 1, 1, 1, 0
    if L then lr, lg, lb, lw = L.r, L.g, L.b, math.max(0, math.min(1, L.w or 0)) end
    local pale = Pale()
    ROW.pale = pale
    local C = ns.HatchClumps
    -- (the hatching: UI units an art px at this size, shrunk where its runs would leave the sign's own room; hatchD, how
    -- far either way each dash is drawn twice for its weight, art px)
    local artU, hatchD = HATCHING.art[z], (HATCHING.weight[z] - 1) * HATCHING.pen / 2
    do
        local P = ROW.Patch(z)
        if P then
            local reach = hatchD + HATCHING.pen / 2 + HATCHING.under      -- (beyond a dash's middle line: its pen and all)
            local mx, my = 0, 0
            for _, r in ipairs(P) do
                for _, e in ipairs({ { r.ends[1], r.ends[2] }, { r.ends[3], r.ends[4] } }) do
                    mx, my = math.max(mx, math.abs(e[1]) + reach), math.max(my, math.abs(e[2]) + reach)
                end
            end
            local room = 0.38 * h - HATCHING.clear       -- (half the sign's width less its neighbour dot's reach)
            artU = math.min(artU, room / mx, (h / 2 + 1) / my)
            ROW.hatchReach = { mx * artU, my * artU, room }
        end
    end
    ROW.hatchArt, ROW.hatchD = artU, hatchD
    -- the pointed sign's gold halo (A's glow cell of its glyph, with the tint; lower on the dark pool)
    local function Glow(s, glyph, over, at)
        if over then
            Cell(s.glow, glyph, "glowOver", z)
            s.glow:SetVertexColor(GOLD[1] * lr, GOLD[2] * lg, GOLD[3] * lb, 0.9 * (pale and PALE_GLOW or 1))
            s.glow:ClearAllPoints()
            s.glow:SetPoint("CENTER", at, "CENTER", 0, 0)
            s.glow:Show()
        else
            s.glow:Hide()
        end
    end
    local function Under(tex, at)
        tex:ClearAllPoints()
        tex:SetPoint("CENTER", at, "CENTER", 0, 0)
        tex:Show()
    end
    local function NoPen(s, from) for n = from or 1, #(s.pen or {}) do s.pen[n]:Hide() end end
    local function NoHatch(s)
        for _, p in ipairs(s.hatch or {}) do p:Hide() end
        for _, p in ipairs(s.under or {}) do p:Hide() end
        NoPen(s)
    end
    -- the diamond: A's faceted brass, framed as fine as the dot's rim (its own facets a little larger, in the rim's
    -- ink; pale on the dark pool). It dims with the map, and as the night comes takes its row's ink, the mean of its
    -- quests' name-tick inks, so it is never brighter than the ticks after it
    local D = ROW.dia
    local dc = { BRASS[1], BRASS[2], BRASS[3] }
    if L then
        local ink, m = { 0, 0, 0 }, 0
        for i = 1, T.n do
            if T.ids[i] then
                local ni = NameInk(T.ids[i])
                ink[1], ink[2], ink[3], m = ink[1] + ni[1], ink[2] + ni[2], ink[3] + ni[3], m + 1
            end
        end
        if m > 0 then ink = { ink[1] / m, ink[2] / m, ink[3] / m } else ink = NameInk(nil) end
        for j = 1, 3 do dc[j] = dc[j] + (ink[j] - dc[j]) * lw end
    end
    do
        local o = T.over == 0 and "Over" or ""
        D.tex:ClearAllPoints()
        D.tex:SetPoint("CENTER", f, "TOPLEFT", x0 + dw / 2, cy)
        Cell(D.tex, DIAMOND, "body" .. o, z)
        D.tex:SetVertexColor(dc[1] * lr, dc[2] * lg, dc[3] * lb, 0.95)
        D.tex:Show()
        Cell(D.edge, DIAMOND, "body" .. o, z)
        D.edge:SetSize(D.tex:GetWidth() * DIA_FRAME, D.tex:GetHeight() * DIA_FRAME)
        if pale then
            D.edge:SetVertexColor(PALE[1] * lr, PALE[2] * lg, PALE[3] * lb, 0.8)
        else
            D.edge:SetVertexColor(RIM_INK[1] * lr, RIM_INK[2] * lg, RIM_INK[3] * lb, 0.93)
        end
        Under(D.edge, D.tex)
        Glow(D, DIAMOND, T.over == 0, D.tex)
    end
    -- (the first sign's room starts half a step before its middle; the diamond's reaches to it, less 2 as before)
    local start = x0 + dw / 2 + first - gap / 2
    D.hit:ClearAllPoints()
    D.hit:SetPoint("TOPLEFT", f, "TOPLEFT", x0 - 2, 0)
    D.hit:SetSize(start - x0, h + 4)
    D.hit:Show()
    -- (the tick: its colour times 1.1 by day, so it is not darker than before; it fades out as the night comes, so no
    -- sign is ever brighter than its name-tick ink at the hour)
    local kb = 1 + 0.1 * (1 - lw)
    for i = 1, math.max(T.n, #ROW.ticks) do
        local t = ROW.ticks[i]
        local id = T.ids[i]
        if i > T.n or not id then
            t.edge:Hide() t.tick:Hide() t.glow:Hide() t.hit:Hide() NoHatch(t)
        else
            local lv = ns.ToldBlendLevel and ns.ToldBlendLevel(id) or nil
            -- (the colour its dots have on the map: aged a little toward the paper, QuestGround.lua's Mark; the user,
            -- 5 Dec, "Colors are too bright on the ones under title")
            local q = T.cols and T.cols[id]
            local c = { 0.78, 0.72, 0.60 }
            if q then
                c = { q[1] + (0.72 - q[1]) * 0.2, q[2] + (0.62 - q[2]) * 0.2, q[3] + (0.45 - q[3]) * 0.2 }
            end
            local glyph = lv == 3 and HATCH or lv == 2 and DOT or REST
            if L then       -- (on the map, as the night comes: its name-tick ink; the hour's tint as Col() lays it)
                local ni = NameInk(id)
                for j = 1, 3 do c[j] = c[j] + (ni[j] - c[j]) * lw end
            end
            local over = T.over == i
            local x = start + (i - 1) * gap + gap / 2
            t.tick:ClearAllPoints()
            t.tick:SetPoint("CENTER", f, "TOPLEFT", x, cy)
            if glyph == DOT then
                -- the map's dot: its core art tinted, on its pewter rim (by day white, the hour's tint on it); on the
                -- dark pool a thin pale edge, the core's own disc a little larger
                local side = h * DOT_SIZE
                Whole(t.tick, DOT_ART.core[Tier(side, f)], side)
                t.tick:SetVertexColor(c[1] * lr, c[2] * lg, c[3] * lb, 1)
                if pale then
                    Whole(t.edge, DOT_ART.core[Tier(side * DOT_PALE, f)], side * DOT_PALE)
                    t.edge:SetVertexColor(PALE[1] * lr, PALE[2] * lg, PALE[3] * lb, 0.8)
                else
                    Whole(t.edge, DOT_ART.rim[Tier(side * DOT_RIM, f)], side * DOT_RIM)
                    t.edge:SetVertexColor(lr, lg, lb, 1)
                end
                Under(t.edge, t.tick)
                t.tick:Show()
                NoHatch(t)
            elseif glyph == HATCH and C and ROW.Patch(z) then
                -- three runs of the map's hatching: its own dashes, in the quest's own colour as the map's hatching
                -- takes it (not aged toward the paper as the dots are), the night's ink and tint as every sign; lifted
                -- toward the pale on the dark pool (as the map's ink is lighter than dark land). Each dash twice, side
                -- by side (its weight); parked off the map, a hair-thin under-stroke of the rim's ink round each
                local P = ROW.Patch(z)
                t.hatch, t.under = t.hatch or {}, t.under or {}
                local cw, ch = C.cell * C.px / C.w, C.cell * C.px / C.h
                local hc = q and { q[1], q[2], q[3] } or { c[1], c[2], c[3] }
                if L and q then
                    local ni = NameInk(id)
                    for j = 1, 3 do hc[j] = hc[j] + (ni[j] - hc[j]) * lw end
                end
                if pale then
                    local k = HATCHING.lift
                    hc = { hc[1] + (PALE[1] - hc[1]) * k, hc[2] + (PALE[2] - hc[2]) * k, hc[3] + (PALE[3] - hc[3]) * k }
                end
                local function Piece(list, n, sub)
                    local p = list[n]
                    if not p then
                        p = f:CreateTexture(nil, "ARTWORK", nil, sub)
                        if p.SetSnapToPixelGrid then p:SetSnapToPixelGrid(false) end
                        if p.SetTexelSnappingBias then p:SetTexelSnappingBias(0) end
                        p:SetBlendMode("BLEND")
                        p:SetTexture(ns.MARKS_MEDIA .. (C.file or "HatchClumps"), "CLAMP", "CLAMP", "TRILINEAR")
                        list[n] = p
                    end
                    return p
                end
                local under = ROW.onMap == false
                local nh, nu = 0, 0
                for _, s in ipairs(P) do
                    local col, row = s.cell % C.cols, math.floor(s.cell / C.cols)
                    local function Lay(p, ox, oy, r, g, b, a)
                        p:SetTexCoord(col * cw, (col + 1) * cw, row * ch, (row + 1) * ch)
                        p:SetSize(C.cell * artU, C.cell * artU)
                        p:SetVertexColor(r, g, b, a)
                        p:ClearAllPoints()
                        p:SetPoint("CENTER", f, "TOPLEFT", x + (s.x + ox) * artU, cy - (s.y + oy) * artU)
                        p:Show()
                    end
                    for _, sg in ipairs({ -1, 1 }) do
                        nh = nh + 1
                        Lay(Piece(t.hatch, nh, 2), P.nx * hatchD * sg, P.ny * hatchD * sg, hc[1] * lr, hc[2] * lg, hc[3] * lb, HATCHING.alpha)
                    end
                    if under then
                        local e = hatchD + HATCHING.under
                        for _, o in ipairs({ { P.nx, P.ny }, { -P.nx, -P.ny }, { P.ux, P.uy }, { -P.ux, -P.uy } }) do
                            nu = nu + 1
                            Lay(Piece(t.under, nu, 1), o[1] * e, o[2] * e, RIM_INK[1], RIM_INK[2], RIM_INK[3], 0.9)
                        end
                    end
                end
                for n = nh + 1, #t.hatch do t.hatch[n]:Hide() end
                for n = nu + 1, #t.under do t.under[n]:Hide() end
                t.tick:Hide()
                t.edge:Hide()
                NoPen(t)
            else
                -- THE MAP'S TICK in small (TICKPEN): its dark edge, from its own colour darkened toward the ink (pale on
                -- the dark pool), the colour over it. t.tick stays as the sign's middle, unseen, for the halo's anchor
                local L0 = h * TICKPEN.len
                local lean = L0 * TICKPEN.lean
                local yc = -cy
                local ax, ay, bx, by = x + lean / 2, yc - L0 / 2, x - lean / 2, yc + L0 / 2      -- (head, foot; y down)
                local ec, ea
                if pale then
                    ec, ea = { PALE[1] * lr, PALE[2] * lg, PALE[3] * lb }, 0.8
                else
                    local e1, e2 = 0.45 * 0.65, 0.35
                    ec, ea = { (c[1] * e1 + INK[1] * e2) * lr, (c[2] * e1 + INK[2] * e2) * lg, (c[3] * e1 + INK[3] * e2) * lb }, 0.9
                end
                local kc = { math.min(1, c[1] * lr * kb), math.min(1, c[2] * lg * kb), math.min(1, c[3] * lb * kb) }
                t.pen = t.pen or {}
                local n = ROW.PenStroke(f, t.pen, 1, ax, ay, bx, by, L0 * TICKPEN.edge, ec, ea, 1)
                t.penCore = n          -- (for the checks: the colour's pieces start here)
                n = ROW.PenStroke(f, t.pen, n, ax, ay, bx, by, L0 * TICKPEN.core, kc, 1, 2)
                NoPen(t, n)
                t.tick:SetSize(1, 1)
                t.tick:Hide()
                t.edge:Hide()
                for _, p in ipairs(t.hatch or {}) do p:Hide() end
                for _, p in ipairs(t.under or {}) do p:Hide() end
            end
            t.x = x         -- (for the checks: the sign's middle)
            Glow(t, glyph, over, t.tick)
            t.shown = { c[1] * lr, c[2] * lg, c[3] * lb }     -- (for the checks: the sign's colour, before A's 1.1)
            t.hit:ClearAllPoints()
            t.hit:SetPoint("TOPLEFT", f, "TOPLEFT", start + (i - 1) * gap, 0)
            t.hit:SetSize(gap, h + 4)
            t.hit:Show()
            t.glyph, t.id = glyph, id       -- (for the checks and the picture)
        end
    end
    D.glyph = DIAMOND
    f:SetSize(start + T.n * gap + 3, h + 4)
    ROW.size, ROW.h = z, h
end

-- a click on the row: a tick steps its own quest, the diamond every quest of the row (the place name's one ladder);
-- the diamond's right click, its menu. A press that became a drag is no click
function ns.ToldTickRowClick(k, button)
    -- (a right click in a drag put the row back: its release and the left's are no clicks, and open no menu)
    if ROW.eat then
        if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") and not IsMouseButtonDown("RightButton") then ROW.eat = nil end
        return false
    end
    if ROW.dragOf and ROW.dragOf == ROW.press then return false end
    local T = ROW.T
    if not T then return false end
    if button == "RightButton" then
        if k == 0 then ns.ToldTickRowMenu() return true end
        return false
    end
    if button ~= "LeftButton" then return false end
    T.over = k
    -- (the pointer read at once, so the click is on what is under it now, not the place the ticker saw last)
    if ns.ToldMapHover then pcall(ns.ToldMapHover) end
    if T.over == k and ns.ToldBlendPlaceClick then return ns.ToldBlendPlaceClick() end
    return false
end

-- the diamond's menu (the addon's own glass menu, Notebook.lua's): Lock or Unlock, and the three sizes
function ns.ToldTickRowMenuItems()
    local items = {
        { Locked() and "Unlock" or "Lock", function()
            Saved().lock = not Locked() or nil
        end },
    }
    local cur = SizeKey()
    for _, s in ipairs(SIZE_NAMES) do
        items[#items + 1] = { s[2], function()
            Saved().size = s[1]
            ns.ToldTickRowState()
            Place()
        end, on = cur == s[1] }
    end
    return items
end
function ns.ToldTickRowMenu()
    if ns.QuillMenu then ns.QuillMenu(ns.ToldTickRowMenuItems()) end
end

-- BACK: the row at its default place on the map now shown (the settings' "Bring the tick row back", /tickrow back)
function ns.ToldTickRowBack()
    local key = MapKey()
    local t = Saved()
    -- (parked no more, for either map; the map now shown at its default. parkV: no old per-map screen place comes back)
    t[key], t.park = nil, nil
    if WaymarkCharDB then t.parkV = 1 end
    local d = ROW.drag
    if d then
        ROW.drag = nil
        if ROW.frame then ROW.frame:SetScript("OnUpdate", nil) Record(ROW.frame, d, "back") end
    end
    Place()
    return "The tick row is back at its place on the " .. key .. " map."
end

-- /tickrow ships with the row: back, or the row's state. "look" (the drag's and the mode's records) is the dev's,
-- Lab/MarksDev.lua, which wraps this command (the code critic, 7 Dec)
SLASH_WAYMARKTICKROW1 = "/tickrow"
SlashCmdList.WAYMARKTICKROW = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "back" then
        print("|cff9fd4ffWaymark|r " .. ns.ToldTickRowBack())
        return
    end
    local t = Saved()
    print(("|cff9fd4ffWaymark|r The tick row: %s, %s; small map %s, big map %s. /tickrow back: to its place on the map now shown."):format(
        (SIZE_NAMES[({ s = 1, m = 2, l = 3 })[SizeKey()]])[2], Locked() and "locked" or "unlocked",
        type(t.small) == "table" and t.small.kind ~= "screen" and "moved" or "at its place",
        type(t.big) == "table" and t.big.kind ~= "screen" and "moved" or "at its place")
        .. (type(t.park) == "table" and " Parked off the map, for both." or ""))
end

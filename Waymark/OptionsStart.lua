local _, ns = ...

-- Settings pages: Start here, Performance mode, Size & shape, What the map does by itself, Clear view, World map, Minimap replacement.
-- Moved here from Options.lua as they were (Housekeeping, 2026-12-02), so a session reads only the pages it
-- works on. The settings window, its widgets and the quick options stay in Options.lua, which hands its
-- helpers over in ns.OptionsParts. The pages' order in the list is the load order in Waymark.toc.
local P = ns.OptionsParts
local BORDER_STYLES = P.BORDER_STYLES
local CONTENT_W = P.CONTENT_W
local Column = P.Column
local CreateCheck = P.CreateCheck
local HALF = P.HALF
local HEADER_STYLES = P.HEADER_STYLES
local INK_HEAD = P.INK_HEAD
local INK_SOFT = P.INK_SOFT
local Ink = P.Ink
local MapKinds = P.MapKinds
local MapRole = P.MapRole
local PAGES = P.PAGES
local PicturePick = P.PicturePick
local ROW_W = P.ROW_W
local RedButton = P.RedButton
local SetMapRole = P.SetMapRole
local StyleChoice = P.StyleChoice
local Trimmed = P.Trimmed
local controls = P.controls

-- the preset picked on Start here (its changes listed), and what the last use said
local presetPick, presetDone

-- (summary: a page of shortcuts to settings that live on other pages, so a
-- toggle button's right-click goes past it, to the setting's own page)
-- The first page: a whole setup to start from (Setups.lua's presets), then the
-- choices that matter most, a row each, > to its page; credits folded at the end.
PAGES[#PAGES + 1] = { key = "overview", label = "Start here", summary = true, build = function(p)
    local w = Column(p, 0, 0, CONTENT_W)
    w:Note("A preset sets up the whole map in one go. Anything can be changed afterwards, here or on the other pages.")
    -- (the map on M, as on the welcome page: the user, 2026-11-22, "prompt a bindingswitch to M ... on first
    -- install, and on start here page")
    if MapKinds.Here() then
        w:CheckWith(MapKinds.MLabel(), MapKinds.OnM, function(v)
            MapKinds.SetM(v)
            ns.RebuildOptionsPages()
        end)
        w:Tip(MapKinds.MTip())
    end
    if MapKinds.NewLog() then
        w:CheckWith(MapKinds.LLabel(true), MapKinds.TakesL, MapKinds.SetTakesL)
        w:Tip(MapKinds.L_TIP)
    end

    -- the presets as cards, two a row; the one picked lit gold
    w:Header("Presets")
    local left, avail = w:Left(), ROW_W - w:Left()
    local cw = (avail - 8) / 2
    -- the cards: your own presets, then the built-in ones (Setups.lua)
    local presets = {}
    local icons = {}
    for _, pr in ipairs(ns.PRESETS or {}) do icons[pr.id] = pr.icon end
    for _, my in ipairs(ns.MyPresets and ns.MyPresets() or {}) do
        presets[#presets + 1] = { id = my.id, name = my.name, mine = true,
            icon = icons[my.base] or "Interface\\Icons\\INV_Misc_Note_01",
            who = "Your own preset" .. (icons[my.base] and (", made from " .. ns.PresetName(my.base)) or "")
                .. ". Applying it brings back the whole setup. Delete it on the Your presets page." }
    end
    for _, pr in ipairs(ns.PRESETS or {}) do presets[#presets + 1] = pr end

    -- which card is current: the preset last applied (its name "(altered)" once
    -- a row differs), or, with none applied, one your settings match
    local base = ns.db.presetBase
    local function Current(id)
        if id == base then return "current" end
        if not base and #ns.PresetChanges(id) == 0 then return "current" end
    end
    local altered = base and #ns.PresetChanges(base) > 0
    if not presetPick then presetPick = base end
    local rowTop, rowH, lastCard = w.y, 0, nil
    for i, pr in ipairs(presets) do
        local col = (i - 1) % 2
        if col == 0 and i > 1 then
            rowTop = rowTop - rowH - 8
            rowH = 0
        end
        local card = CreateFrame("Button", nil, p, "BackdropTemplate")
        card:SetPoint("TOPLEFT", left + col * (cw + 8), rowTop)
        card:SetWidth(cw)
        card:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
                           edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                           insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        local picked = pr.id == presetPick
        card:SetBackdropColor(picked and 0.17 or 0.07, picked and 0.13 or 0.06, picked and 0.05 or 0.05, 0.9)
        if picked then card:SetBackdropBorderColor(1, 0.82, 0, 1) else card:SetBackdropBorderColor(0.4, 0.37, 0.33, 0.9) end
        card:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        local icon = card:CreateTexture(nil, "ARTWORK")
        icon:SetSize(36, 36)
        icon:SetPoint("TOPLEFT", 9, -9)
        icon:SetTexture(pr.icon)
        icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        -- (the name gets the card's width but for the "current" tag, and wraps
        -- rather than being cut off)
        local state, tagW = Current(pr.id), 0
        if state then
            local now = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            Ink(p, now, { 0.3, 0.87, 0.3 })
            now:SetPoint("TOPRIGHT", -9, -10)
            now:SetText(state)
            tagW = now:GetStringWidth() + 8
        end
        local name = card:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        Ink(p, name)
        name:SetPoint("TOPLEFT", icon, "TOPRIGHT", 9, 0)
        name:SetWidth(cw - 64 - tagW)
        name:SetJustifyH("LEFT")
        name:SetText(pr.name .. ((pr.id == base and altered) and " |cffff9933(altered)|r" or ""))
        local who = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(p, who, INK_SOFT)
        who:SetPoint("TOPLEFT", name, "BOTTOMLEFT", 0, -3)
        who:SetWidth(cw - 64)
        who:SetJustifyH("LEFT")
        who:SetText(pr.who)
        local h = math.max(54, 9 + name:GetStringHeight() + 3 + who:GetStringHeight() + 10)
        -- Apply on the picked card itself: with eight cards the box below, with what it would change and its
        -- own Apply, lies under the fold, and a click on a card seemed to do nothing. (First tried: scrolling
        -- the box into view. "Apply on the card", the user 2026-11-15.) Not on the card you are on: its
        -- Restore and save row are in the box.
        if picked and pr.id ~= base and #ns.PresetChanges(pr.id) > 0 then
            local go = RedButton(card)
            go:SetText("Apply")
            go:SetSize(90, 20)
            go:SetPoint("BOTTOMRIGHT", -8, 7)
            go:SetScript("OnClick", function()
                ns.ApplyPreset(pr.id)
                presetDone = "Applied."
                ns.RebuildOptionsPages()
            end)
            h = h + 24
        end
        card:SetHeight(h)
        rowH = math.max(rowH, h)
        card:SetScript("OnClick", function()
            presetPick, presetDone = pr.id, nil
            ns.RebuildOptionsPages()
        end)
        -- (cards of a row as tall as the tallest)
        if col == 1 then
            lastCard:SetHeight(rowH)
            card:SetHeight(rowH)
        end
        lastCard = card
    end
    w.y = rowTop - rowH - 10

    -- the picked card: what applying it would change, and the button; or, on the
    -- one you've altered, what you changed, Restore, and a name to keep it under
    local box = CreateFrame("Frame", nil, p, "BackdropTemplate")
    box:SetPoint("TOPLEFT", left, w.y)
    box:SetWidth(avail)
    box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
                      edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                      insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    box:SetBackdropColor(0, 0, 0, 0.35)
    box:SetBackdropBorderColor(0.45, 0.45, 0.45, 0.8)
    local title = box:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    Ink(p, title, INK_HEAD)
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetWidth(avail - 24)
    title:SetJustifyH("LEFT")
    local pick
    for _, pr in ipairs(presets) do
        if pr.id == presetPick then pick = pr end
    end
    local changes = pick and ns.PresetChanges(pick.id) or {}
    local onIt = pick and pick.id == base  -- (the one you're on, altered or not)
    local inner = 10
    if not pick then
        title:SetText("Click a preset to see what it would change.")
    elseif #changes == 0 then
        title:SetText("Your settings match " .. pick.name .. ".")
    elseif onIt then
        title:SetText("You've changed " .. #changes .. (#changes == 1 and " setting" or " settings")
            .. " from " .. pick.name .. ". Restore would put back:")
    else
        title:SetText(pick.name .. " would change:")
    end
    inner = inner + title:GetStringHeight() + 6
    local function Done(text)
        presetDone = text
        ns.RebuildOptionsPages()
    end
    if #changes > 0 then
        -- two columns of "Label: now to then"
        local half = math.ceil(#changes / 2)
        local cols = {}
        for c = 1, 2 do
            local lines = {}
            for j = (c - 1) * half + 1, math.min(#changes, c * half) do
                local ch = changes[j]
                lines[#lines + 1] = "|cffffffff" .. ch[1] .. ":|r " .. (ch.text or (ch[2] .. " to |cffffd100" .. ch[3] .. "|r"))
            end
            local fs = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            Ink(p, fs, INK_SOFT)
            fs:SetPoint("TOPLEFT", 12 + (c - 1) * (avail - 24) / 2, -inner)
            fs:SetWidth((avail - 24) / 2 - 8)
            fs:SetJustifyH("LEFT")
            fs:SetSpacing(2)
            fs:SetText(table.concat(lines, "\n"))
            cols[c] = fs
            -- (the minor differences, by name, in a tooltip over their column)
            for j = (c - 1) * half + 1, math.min(#changes, c * half) do
                local list = changes[j].list
                if list then
                    local hov = CreateFrame("Frame", nil, box)
                    hov:SetAllPoints(fs)
                    hov:EnableMouse(true)
                    hov:SetScript("OnEnter", function(self)
                        local function Say(v)
                            if v == nil then return "not set" end
                            if type(v) == "boolean" then return v and "on" or "off" end
                            if type(v) == "number" then return tostring(math.floor(v * 1000 + 0.5) / 1000) end
                            return type(v) == "table" and "(a list)" or tostring(v)
                        end
                        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                        GameTooltip:AddLine("Minor setting differences")
                        for _, d in ipairs(list) do
                            GameTooltip:AddDoubleLine(d[1], Say(d[3]) .. "  |cff999999(preset: " .. Say(d[2]) .. ")|r",
                                0.8, 0.8, 0.8, 1, 1, 1)
                        end
                        GameTooltip:AddLine("Restore puts back the preset's.", 0.5, 0.5, 0.5)
                        GameTooltip:Show()
                    end)
                    hov:SetScript("OnLeave", function() GameTooltip:Hide() end)
                end
            end
        end
        inner = inner + math.max(cols[1]:GetStringHeight(), cols[2]:GetStringHeight()) + 10
        local use = RedButton(box)
        use:SetText(onIt and "Restore" or "Apply")
        use:SetSize(onIt and 100 or 140, 22)
        use:SetPoint("TOPLEFT", 10, -inner)
        use:SetScript("OnClick", function()
            if onIt then
                ns.RestorePreset(pick.id)
                Done("Restored " .. pick.name .. ".")
                return
            end
            ns.ApplyPreset(pick.id)
            Done("Applied.")
        end)
        -- (on the altered card: a name, and save yours as a new preset, beside Restore)
        local right = use
        if onIt then
            local nameBox = CreateFrame("EditBox", nil, box, "InputBoxTemplate")
            nameBox:SetSize(190, 20)
            nameBox:SetPoint("LEFT", use, "RIGHT", 16, 0)
            nameBox:SetAutoFocus(false)
            nameBox:SetText(pick.mine and pick.name or (pick.name .. " (altered)"))
            nameBox:SetCursorPosition(0)
            local save = RedButton(box)
            -- (you stay on what you saved: it used to put the old preset's rows back over your settings. "should
            -- not change you to the restored preset, but instead keep your current", the user 2026-11-15. The
            -- old preset's card is itself again either way: you are on your own now.)
            save:SetText("Save as your own preset")
            save:SetSize((save:GetFontString():GetStringWidth() or 160) + 30, 22)
            save:SetPoint("LEFT", nameBox, "RIGHT", 8, 0)
            save:SetScript("OnClick", function()
                local n = strtrim(nameBox:GetText() or "")
                if ns.SavePresetAs(n) then
                    presetPick = "my:" .. n
                    Done("Saved \"" .. n .. "\" as a preset of your own, and you are on it. " .. pick.name .. " is as it was.")
                end
            end)
            save:SetScript("OnEnter", function()
                GameTooltip:SetOwner(save, "ANCHOR_RIGHT")
                GameTooltip:SetText("Save as your own preset", 1, 0.82, 0)
                GameTooltip:AddLine("Saves your current settings as a new preset under the name beside it. Nothing on your map changes. " .. pick.name .. " stays as it is.", 1, 1, 1, true)
                GameTooltip:Show()
            end)
            save:SetScript("OnLeave", function() GameTooltip:Hide() end)
            nameBox:SetScript("OnEnterPressed", function() save:Click() end)
            nameBox:SetScript("OnEscapePressed", function() nameBox:ClearFocus() end)
            inner = inner + 22 + 8
            right = nil
        end
        local after = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(p, after, INK_SOFT)
        if right then
            after:SetPoint("LEFT", use, "RIGHT", 10, 0)
            after:SetWidth(avail - 40 - use:GetWidth())
        else
            after:SetPoint("TOPLEFT", 12, -inner)
            after:SetWidth(avail - 24)
        end
        after:SetJustifyH("LEFT")
        local note = ""
        if onIt then
            note = "Only these rows go back."
        elseif pick.mine then
            note = "The whole setup comes back, positions and sizes too."
        elseif not base then
            note = "Your settings aren't saved: keep them on the Your presets page first if you want them back."
        end
        if altered and not onIt then
            note = note .. (note ~= "" and " " or "") .. "Your changes to " .. ns.PresetName(base) .. " aren't kept: save them on its card first."
        end
        if onIt then note = "Restore puts back only these rows. Save as your own preset keeps your changes as a new preset." end
        after:SetText(note)
        inner = inner + (right and math.max(22, after:GetStringHeight()) or after:GetStringHeight()) + 10
    end
    -- (one of your own: a way to take its card away here, where the cards pile up. Two clicks.)
    if pick and pick.mine then
        local del = RedButton(box)
        del:SetText("Delete this preset")
        del:SetSize((del:GetFontString():GetStringWidth() or 120) + 30, 22)
        del:SetPoint("TOPLEFT", 10, -inner)
        local sure
        del:SetScript("OnClick", function()
            if not sure then
                sure = true
                del:SetText("Click again to delete")
                del:SetWidth((del:GetFontString():GetStringWidth() or 140) + 30)
                return
            end
            ns.DeleteSetup(pick.name)
            if ns.db.presetBase == pick.id then ns.db.presetBase = nil end
            presetPick = nil
            Done("Deleted \"" .. pick.name .. "\". Your settings stay as they are.")
        end)
        inner = inner + 22 + 8
    end
    if presetDone then
        local done = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(p, done, { 0.3, 0.87, 0.3 })
        done:SetPoint("TOPLEFT", 12, -inner)
        done:SetWidth(avail - 24)
        done:SetJustifyH("LEFT")
        done:SetText(presetDone)
        inner = inner + done:GetStringHeight() + 8
    end
    box:SetHeight(inner + 4)
    -- (a change made below, or anywhere, can change the list or a card's state:
    -- built afresh then)
    local function State()
        local t = { tostring(ns.db.presetBase), pick and #ns.PresetChanges(pick.id) or 0 }
        for _, pr in ipairs(presets) do t[#t + 1] = Current(pr.id) or "-" end
        return table.concat(t, "|")
    end
    local built = State()
    box.Refresh = function()
        local now = State()
        if now ~= built then
            built = now
            presetDone = nil
            ns.RebuildOptionsPages()
        end
    end
    controls[#controls + 1] = box
    w.y = w.y - inner - 12
    w:Note("Presets leave your quest pins, objectives and quest ground as you have them.")

    -- then everything Waymark can do, a line each with its switch and > to its page: what is off shows too,
    -- so a feature nobody turned on still says it exists (the settings pass, 2026-11-14)
    w:Header("What Waymark can do")
    -- (page: a page's key, or a function giving one when asked)
    local function Go(top, page)
        local function Page() if type(page) == "function" then return page() end return page end
        local go = RedButton(p)
        go:SetSize(26, 20)
        go:SetPoint("RIGHT", p, "TOPLEFT", ROW_W - 2, (top + w.y) / 2)
        go:SetText(">")
        go:SetScript("OnClick", function() ns.OpenOptionsPage(Page()) end)
        go:SetScript("OnEnter", function()
            GameTooltip:SetOwner(go, "ANCHOR_RIGHT")
            GameTooltip:SetText("More settings")
            GameTooltip:Show()
            ns.GlowNavPage(Page(), true)
        end)
        go:SetScript("OnLeave", function()
            GameTooltip:Hide()
            ns.GlowNavPage(Page(), false)
        end)
    end

    -- the map's role, its three choices side by side (clear view always in reach)
    -- With pictures (Data\RoleShots.lua, made by tools\role_shots.py from /wmshots): one above each choice,
    -- a real corner of a screen with the map in that place. "three screenshots here? one for each mode, would
    -- show alot", the user 2026-11-15. Without them the row is the three buttons alone.
    local _, top = PicturePick(p, w, left, {
        label = "The map", pics = ns.ROLE_SHOTS, dir = "Roles\\", get = MapRole, set = SetMapRole,
        tip = "Window: a map you can move. Clear view: no frame, just the map over the world. Minimap: the map replaces your minimap.",
        choices = { { "window", "Window" }, { "clear", "Clear view" }, { "dock", "Minimap" } },
    })
    -- (the arrow: the settings of the place the map is in now. It was fixed when the page was built, and for
    -- a window it went to Clear view. "Arrow takes me to the one i selected. inteded?", the user 2026-11-15)
    Go(top, function()
        local now = MapRole()
        return now == "dock" and "minimap" or now == "clear" and "clearview" or "window"
    end)

    local function Feature(name, what, group, key, page, addon)
        w:Feature({ name, what, "", group, key, page, addon })
    end
    w:Header("On your map")
    if ns.ReliefSetting then Feature("The lie of the land", "Hills, valleys and shadows from the game's real terrain.", "relief", "on", "look") end
    if ns.ReliefSetting and ns.WorldReliefSet then Feature("Shaded land on the game's world map", "The same hills on the game's world map.", "relief", "world", "look") end
    if ns.WorldArtSet then Feature("Painted continents on the game's world map", "Waymark's continents on the game's world map.", "worldArt", "on", "look") end
    if ns.PencilSetting then Feature("Land you've seen, in pencil", "Land you've seen is sketched in pencil. It gets its colour once you walk there.", "pencil", "on", "look") end
    Feature("Townsfolk", "Trainers, vendors, innkeepers, flight masters.", "townsfolk", "shown", "people")
    Feature("Rares and chests", "Rares, rare elites and treasure chests.", "wilds", "shown", "rares")
    if not ns.GatherPulled() then Feature("Herbs, ore and fishing spots", "Small ink marks, on the map and the minimap.", "gather", "shown", "rares") end
    if ns.SetupTransports then Feature("Boats & zeppelins", "Their ways across the sea, drawn on the continent.", "transports", "shown", "traversal") end
    Feature("Dungeon entrances", "Click one for the dungeon's map.", "dungeons", "shown", "dungeon")
    -- (the clock is on the map: it sat under "Beside the map" with the book's button, "strange mix", the
    -- user 2026-11-15)
    Feature("Clock", "An engraved clock on the map.", "clock", "shown", "clock")

    -- (each way of questing a line of its own, not one choice of a few mixes: the giver's words and the
    -- objectives on the map do the same job two ways, and a player may want either, both or neither)
    w:Header("Quests")
    w:Feature({ "Quest givers", "Where you pick quests up and turn them in.", "", "questie", "shown", "quests",
        get = function() return ns.QuestGiversOn() end, set = function(v) ns.SetQuestGivers(v) ns.RefreshControls() end })
    if ns.ToldNow then Feature("As told", "A small panel with what the quest giver said.", "told", "on", "told") end
    w:Feature({ "Where your quest mobs are", "Objectives marked on the map.", "", "spots", "shown", "quests",
        get = function() return ns.ObjectivesOn() end, set = function(v) ns.SetObjectives(v) ns.RefreshControls() end })
    Feature("Quest tracker", "This zone's quests, nearest first, in place of the game's.", "tracker", "shown", "tracker")
    -- (the classic quest log's switch: with the new log it would switch a window the player never sees)
    if not MapKinds.NewLog() then Feature("Quest log", "A quest's page in a window of its own.", "questlog", "shown", "questlog") end
    if ns.ToldNow then w:Note("As told and quest objectives are two ways to find your quest. As told gives you the giver's words. Objectives mark where the mobs and items are. Use one, or both.") end
    -- (8 Dec, the release review: As told's own map marks are gone; the places are marked by the quest marks, which ride
    -- the objectives' switch. So As told no longer "marks only the places they named", and both are on as it comes)

    w:Header("The book", ns.ToggleIcon and ns.ToggleIcon("book"))
    -- (the welcome page's own line first, the same words in both places: the user, 2026-11-15)
    w:Note("A wanderer's dungeon notebook came with the map. It also opens from its button on the map, and from a dungeon's map.")
    w:Button("Open the book", function() if ns.ToggleNotebook then ns.ToggleNotebook() end end)

    w:Header("How it acts")
    Feature("Follows you", "The map keeps you in its middle as you move.", "mapFrame", "center", "acts")
    w:Button("Everything the map does by itself", function() ns.OpenOptionsPage("acts") end)
    w:Tip("Zooming in towns, changing shape per zone, folding, fading: one list, each with its switch.")
    w:Note("Hold the map key (Shift-M by default) to show the map only while you hold it. More keys are on the Keys page.")

    w:Header("Its frame")
    top = w.y
    StyleChoice(w, "Border", "border", "border", "style", Trimmed(BORDER_STYLES, ns.db.border.style))
    Go(top, "header")
    top = w.y
    StyleChoice(w, "Header", "header", "zoneName", "style", HEADER_STYLES)
    Go(top, "header")

    w:Button("Show the welcome page again", function()
        ns.ToggleOptions()
        if ns.ShowWelcome then ns.ShowWelcome() end
    end)

    -- folded the first time it's seen
    local ow = ns.db.optionsWindow
    if not ow.aboutFolded then
        ow.aboutFolded = true
        ow.folded["overview/About"] = true
    end
    w:Header("About")
    w:Note("Hover any setting to see what it does. Show advanced settings, at the bottom, adds the fine-tuning.")
    w:Note("Minimap and dungeon map data: OpenMap (MIT licence, see LICENSES). QuestieDB, RareScanner and GatherMate2 data are read from those addons while the game runs; nothing of theirs is copied into this addon. Where Questie is installed, its quest icons are used." .. (ns.FOREVER and "" or " Gathering spots: the Waymark Nodes addon beside this one (GPL v3, from the CMaNGOS database)."))
end }

local function Percent(v) return string.format("%d%%", v * 100 + 0.5) end

-- One row, two ticks (the lie of the land's line on Performance mode). first: the row's own box, just
-- made (col.last): it gets a caption after it, and a second box with its own caption follows on the same line.
-- dep: the second is greyed while this says no.
local function TwoTicks(p, first, caption, label, get, set, tip, dep)
    local cap = first:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    Ink(p, cap)
    cap:SetPoint("LEFT", first, "RIGHT", 2, 0)
    cap:SetText(caption)
    local c = CreateCheck(p, label, get, set)
    c:SetPoint("LEFT", cap, "RIGHT", 22, 0)
    c.bfiDep = dep
    c:HookScript("OnEnter", function()
        GameTooltip:SetOwner(c, "ANCHOR_RIGHT")
        GameTooltip:SetText(label, 1, 0.82, 0)
        GameTooltip:AddLine(tip, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    c:HookScript("OnLeave", function() GameTooltip:Hide() end)
    return c
end

-- Performance mode (ns.Perf, BattlefieldInfo.lua): one switch, then each thing it lightens, ticked
-- unless the player wants that one kept as it is. Their own settings elsewhere stay untouched
local PERF_ROWS = {
    { "art", "Continents: the game's own map",
      "Uses the game's own continent map, which is much lighter than Waymark's painted one." },
    { "warm", "Don't load map pictures ahead",
      "Stops Waymark loading map pictures in the background after you log in. The map may flicker the first time you open it." },
    { "detail", "No close-up detail",
      "The trees, rocks and buildings that fade in as you zoom in stay off." },
    { "ground", "Quest areas as spots",
      "Quest areas on the ground, if you have them on, show as objective spots instead." },
    { "effects", "No map effects",
      "The time of day tint, soft edges and clear view are switched off." },
    { "ticks", "Fewer map updates",
      "The map updates 4 times a second instead of 10. Pins can show up a moment late." },
}

PAGES[#PAGES + 1] = { key = "performance", label = "Performance mode", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Performance mode")
    a:Note("For handhelds and older PCs. The map runs lighter, so the game keeps its framerate. Turn it off and everything is as you had it.")
    a:CheckWith("On", function() return ns.db.perf.on end, function(v)
        ns.db.perf.on = v and true or false
        ns.OnSettingChanged("perf", "on")
    end)
    a:Note("What it makes lighter. Untick what you'd rather keep:")
    a:Requires(function() return ns.db.perf.on end)  -- (greyed while it's off)
    for _, row in ipairs(PERF_ROWS) do
        local item = row[1]
        a:CheckWith(row[2], function() return ns.db.perf.items[item] ~= false end, function(v)
            -- (false: kept as it is; nil: lightened. "(not v) and false or nil" was always nil)
            if v then ns.db.perf.items[item] = nil else ns.db.perf.items[item] = false end
            ns.OnSettingChanged("perf", item)
        end)
        a:Tip(row[3])
    end
    -- the lie of the land (while it is in the build): one line, two ticks. Off, as it comes; unticked it stays,
    -- and Steady light holds its light in one place (the user, 2026-11-14)
    if ns.ReliefSetting then
        local function Tick(item)
            return function() return ns.db.perf.items[item] ~= false end, function(v)
                if v then ns.db.perf.items[item] = nil else ns.db.perf.items[item] = false end
                ns.OnSettingChanged("perf", item)
                ns.RefreshControls()
            end
        end
        local get, set = Tick("relief")
        a:CheckWith("The lie of the land", get, set)
        a:Tip("Turns the shaded hills off. Untick Off to keep them. Steady light keeps them at a lower cost.")
        get, set = Tick("reliefHour")
        TwoTicks(p, a.last, "Off", "Steady light", get, set,
            "The light stays in the north-west instead of moving with the time of day. About half the cost.",
            function() return ns.db.perf.on and ns.db.perf.items.relief == false end)
    end
    a:Requires()
end }

PAGES[#PAGES + 1] = { key = "window", label = "Size & shape", build = function(p)
    local a = Column(p, 0, 0, HALF)
    a:Header("Size and shape")
    a:Slider("Waymark size", ns.MIN_ADDON_SCALE, ns.MAX_ADDON_SCALE, 0.05, nil, "addonScale", "%.2fx")
    a:Tip("All of Waymark bigger or smaller together: the map, tracker, quest log and book. This settings window and the game's own UI stay as they are.")
    -- (ns.db.scale, the map frame's own scale. It has been "Map scale", "Pin & text size" and "Everything on
    -- the map"; it is the map's scale, and it lives with the map's size.)
    -- Its slider is out of the settings (2026-11-15). The corner drag took over the map's size long ago, the
    -- buttons, area text and pins were each made to keep their size against it, and what was left (border,
    -- header, an attached tracker) has settings of its own: "it doesnt resize anything on or near the map",
    -- the user. The saved value stays and is still applied, so no map changes. Its floor for pins is the
    -- Layers tab's "Size of all pins".
    a:Note("Drag the map's corner grip to resize it. Right-click the grip to reset: first to this zone's own shape, then to the game's default size.")
    a:Choice("Resize from", "mapFrame", "gripCorner", {
        { "BR", "Bottom right" }, { "BL", "Bottom left" }, { "TR", "Top right" }, { "TL", "Top left" },
    }, function() return ns.GripCorner and ns.GripCorner() or "BR" end,
       function(v) if ns.SetGripCorner then ns.SetGripCorner(v) end end)
    a:Tip("The corner the resize grip sits in. The opposite corner stays where it is while you drag. The window and the minimap's place each remember their own corner: this sets the one the map is in now.")
    a:Slider("Resize grip: opacity", 0, 1, 0.05, "mapFrame", "gripAlpha", function(v)
        return string.format("%d%%", v * 100 + 0.5)
    end)
    a:Tip("How strongly the grip in the map's corner is drawn. At 0% it is invisible and still works.")
    -- ("Changes shape per zone" and its sliders are on How it acts, What the map does by itself, since
    -- 2026-11-19. The tick stood here and there, the sliders only here; a player sent to "the one with the
    -- sliders" did not find them, and the user: "Sliders under this one how it acts")
    a:Button("Go to: Changes shape per zone", function() ns.ShowOption("mapFrame", "autoWidth") end)
    a:Header("Soft edges")
    a:Check("Fade the map into the world at its edges", "softEdges", "on")
    a:Tip("Hides the border. Doesn't apply on continent maps or while docked. If clear view is cutting the zone out, only when zoomed in.")
    a:Requires("softEdges", "on")
    a:Choice("Shape", "softEdges", "shape", {
        { "square", "Soft square" }, { "round", "Round corners" }, { "oval", "Oval" }, { "worn", "Worn edge" },
    })
    a:Choice("Reach", "softEdges", "reach", { { 1, "Small" }, { 2, "Medium" }, { 3, "Large" } })
    a:Check("Pins fade at the edge too", "softEdges", "pins")
    a:Tip("Off: pins stay sharp right up to the edge.")
    a:Requires()
    a:Button("Go to: The colours follow the time of day", function() ns.ShowOption("mapHour", "on") end)

    local b = Column(p, HALF, 0, HALF)
    b:Header("Placement")
    b:Check("Lock the map", "mapFrame", "locked")
    b:Tip("The map stays where it is: dragging its header (or edge) doesn't move it. Also in the header's right-click menu.")
    b:Button("Reset the map's place", function() if ns.ResetMapPlace then ns.ResetMapPlace() end end)
    b:Tip(MapKinds.World() and "Puts the map in the middle of the screen. In the minimap's place: back on the minimap's spot."
        or "Puts the map in the middle of the screen. In the minimap's place: back on the minimap's spot, the big map beside it.")
    -- (fine-tuning since the settings pass, 2026-11-14: both are on in every preset and set once at most)
    b:Advanced(true)
    b:Requires(function() return not ns.db.mapFrame.locked end)
    b:Check("Move the map by its edge", "mapFrame", "unlocked")
    b:Tip("Drag any edge of the map to move it. Off: only its header moves it.")
    b:Requires()
    b:Check("Hide the Zone Map tab", "mapFrame", "hideTab")
    b:Tip("The game's own tab sits above the map and stops it from reaching the top of the screen.")
    b:Advanced()
    if ns.LeatrixBattleMapActive and ns.LeatrixBattleMapActive() then
        b:Note("Leatrix Maps' battlefield map options are on too. Use one or the other, or they'll fight over the map.", 1, 0.5, 0.3)
    end
end }

-- What the map does by itself, all of it on one page, each line a sentence about what you would see: so the
-- switch for "it just did that" is found by reading down one list, not by guessing a setting's name (the
-- settings pass, 2026-11-14; the user: "page A is great and I love it"). Folding, fading and click-through
-- live here; the rest are the same settings as on their own tabs, which hold their fine-tuning.
PAGES[#PAGES + 1] = { key = "acts", label = "What the map does by itself", build = function(p)
    local w = Column(p, 0, 0, CONTENT_W)
    w:Note("Everything the map does by itself. Untick what you don't want.")
    local function More(label, page)
        w:Button(label, function() ns.OpenOptionsPage(page) end)
    end

    w:Header("As you travel")
    w:Check("Follows you", "mapFrame", "center")
    w:Tip("Keeps you in the middle of the map. Dragging or zooming the map pauses this until you move again. While you look at another zone it waits until the map comes back to you: Looking at another zone, below.", "Hold Shift to pause it.")
    w:Check("Changes shape per zone", "mapFrame", "autoWidth")
    w:Tip("A tall zone like the Barrens gets a taller, narrower map, a wide one like Duskwood a wider, shorter one, at about your size. Off: the map keeps the shape you dragged it to.")
    w:Requires("mapFrame", "autoWidth")
    w:Advanced(true)
    w:Slider("How much of the zone's shape", 0, 1, 0.05, "mapFrame", "shapeFollow", function(v)
        return string.format("%d%%", v * 100 + 0.5)
    end)
    w:Tip("100%: exactly the zone's shape. Lower: closer to your own shape, so the map changes less from zone to zone.")
    w:Slider("Room to grow", 0, 0.5, 0.05, "mapFrame", "shapeGrow", function(v)
        return string.format("up to %d%%", v * 100 + 0.5)
    end, "none")
    w:Tip("Lets the map grow for zones that are much taller or wider than your shape, so you see more of them.")
    w:Choice("Shapes you drag", "mapFrame", "rememberShapes", {
        { true, "Remember it for that zone" }, { false, "Forget it when you leave" },
    })
    w:Tip("Remember: a zone keeps the shape you drag it to. Forget: it goes back to its own shape when you leave.")
    w:Button("Reset shape to defaults", function() ns.ConfirmResetGroup("shape") end)
    w:Advanced()
    w:Requires()
    w:Requires("townView", "enabled")
    w:Check("Zooms in on towns", "townView", "zoom")
    w:Tip("Zooms in when you enter a town and back out when you leave. Not while you've moved or zoomed the map yourself.")
    w:Requires()
    w:Check("Shows the whole city in a capital", "cityView", "zoom")
    w:Check("Shows a cave's map inside a cave", "cave", "enabled")
    if not ns.DungeonsOff then
        w:Check("Switches to the dungeon's map inside one", "dungeon", "fallback")
        w:Tip("Off: inside a dungeon the map shows the zone outside.")
    end
    More("More for towns and cities", "town")

    w:Header("Folding away")
    w:KeyBind("A glance: hold the map's own key", "TOGGLEBATTLEFIELDMINIMAP")
    w:CheckWith("A glance when you hold the map's key", function() return ns.db.collapse.glance ~= false end, function(v)
        ns.db.collapse.glance = v and true or false
        if ns.ApplyMapKey then ns.ApplyMapKey() end
    end)
    w:Tip("Off: the key only opens and closes the map. If you change this in combat, it applies when combat ends.")
    w:Note("Tap the map key (Shift-M by default) to open or close the map. Hold it to show the map only while you hold it, or to hide an open map while you hold it. Does nothing while docked.")
    w:Check("Folds in combat", "collapse", "combat")
    w:Tip("The map folds up under its header in combat and opens again after it. An attached quest tracker stays.")
    w:Check("Folds when you open a window over it", "collapse", "windows")
    w:Tip("The map folds when a window opens on top of it (loot, a quest, a vendor, your bags) and comes back when you close it.", "Not while docked over the minimap.")
    w:Check("Folded, it leaves a ribbon of the map visible", "collapse", "ribbon")
    w:Tip("When folded, a ribbon of the map stays, zoomed in on where you are.", "Not while docked over the minimap.")
    w:KeyBind("A key that folds the map", "BFI_COLLAPSE")
    w:Note("Folds the map but keeps the ribbon and an attached quest tracker. The map key closes everything.")

    w:Header("Fading and clicks")
    w:Check("Fades while you move", "fade", "moving")
    w:Tip("Flight paths don't count as moving.")
    w:Requires("fade", "moving")
    w:Slider("Opacity while moving", 0, 100, 5, "fade", "movingAlpha", "%d%%")
    w:Requires()
    w:Check("Fades in combat", "fade", "combat")
    w:Requires("fade", "combat")
    w:Slider("Opacity in combat", 0, 100, 5, "fade", "combatAlpha", "%d%%")
    w:Requires()
    w:Check("Full again on hover", "fade", "hover")
    w:Tip("Fading adds to the map's own opacity, so a see-through map gets fainter still. At 0% the map still takes clicks.")
    w:Check("Its buttons fade until you hover it", "toggles", "fadeOut")
    w:Tip("The small buttons on the map, the gear with them.")
    -- (behind the fine-tuning: the user, 2026-11-16, "Almost shouldnt be a setting at all". Ticked by
    -- accident, the map takes no clicks any more.)
    w:Advanced(true)
    w:Check("Lets your clicks through to the world", "clickThrough", "on")
    w:Tip("Clicks and the mouse wheel go through the map to the game. Not while docked.", "Hold the key below to use the map; pin tooltips still show.")
    w:Requires("clickThrough", "on")
    w:Choice("Hold to use the map", "clickThrough", "modifier", {
        { "ALT", "Alt" }, { "CTRL", "Ctrl" }, { "SHIFT", "Shift" },
    })
    w:Check("Only in combat", "clickThrough", "combat")
    w:Tip("Out of combat the map takes clicks as usual.")
    w:Requires()
    w:Advanced()

    w:Header("Looking at another zone")
    -- (said once, the rows short: "Comes back" on each row said back to what on none, and two of them
    -- wrapped. The user, 2026-11-16.)
    w:Note("The map returns to your own zone:")
    w:Requires("browse", "enabled")
    w:Check("When you close and open the map", "browse", "onReopen")
    w:Check("When you walk into a new zone", "browse", "onZone")
    w:Slider("After the mouse has been away", 0, 60, 1, "browse", "idle", "%d s", "never")
    w:Tip("Back to your own map once the mouse has been off the map this long.", "Middle-click the map: back at once.")
    w:Requires()

    w:Header("As you play")
    if ns.ReliefSetting then
        w:Check("The land's light follows the time of day", "relief", "hour")
        w:Tip("Shadows on the map follow the time of day. Off: the light stays still.")
    end
    w:Check("A gold flash where you discover an area", "explore", "flash")
    w:Check("Learns quest givers as you talk to them", "learned", "record")
    w:Tip("For quests the quest data lacks. Shared by all your characters.")
    w:Check("Learns vendors and trainers as you talk to them", "townsfolk", "record")
    w:Check("Quest progress on mob and item tooltips", "questie", "unitTips")
    w:Tip("Hover a mob or item out in the world to see your quest progress on its tooltip.")
end }

-- Clear view and the minimap replacement: modes of the window, each its own page
PAGES[#PAGES + 1] = { key = "clearview", label = "Clear view", build = function(p)
    local b = Column(p, 0, 0, HALF)
    b:Header("Clear view")
    b:Check("Clear view", "clearView", "on")
    b:Tip("Only the map over the world. No border, and the zone name and buttons show only when you hover.", "Key bindings page: Clear view.")
    b:Slider("Map opacity in clear view", 0.1, 1, 0.05, "clearView", "opacity", Percent)
    b:Tip("Used instead of the normal map opacity while clear view is on. Pins keep their own.")
    b:Advanced(true)
    -- (greyed with no border to hide: the border is switched off on Header & border; the user, 2026-11-15)
    b:Requires(function() return ns.db.border.shown and true or false end)
    b:Check("Hide the border", "clearView", "noFrame")
    b:Requires()
    b:Choice("Zone name", "clearView", "header", {
        { "hover", "On mouse-over" }, { "shown", "Shown" }, { "hidden", "Hidden" },
    })
    b:Choice("Buttons and coordinates", "clearView", "buttons", {
        { "hover", "On mouse-over" }, { "shown", "Shown" },
    })
    b:Check("Only the zone you're in", "clearView", "zoneOnly")
    b:Tip("Cuts away the neighbouring zones and the sea, so only your zone shows. Zone maps only.")
    b:Check("Cut city maps too", "clearView", "cities")
    b:Tip("A city's map cut to the city, where it has an outline.")
    b:Check("Cut dungeon maps too", "clearView", "dungeons")
    b:Tip("Cuts a dungeon map to its rooms, so you see the game around it instead of black.")
    -- ("Whole map when big": the big map's own, so only with the big map in use)
    if not MapKinds.World() then
        b:Check("Whole map when big", "clearView", "bigUncut")
        b:Tip("No cutting while the map is big (the big map button or key): the whole map shows.")
    end
    -- (the optional views made in the outline editor, CutEdit.lua: one box each)
    b:Advanced()
    -- (the optional outlines made in the outline editor, CutEdit.lua: one box each)
    local views = ns.CutViews and ns.CutViews() or {}
    if #views > 0 then
        b:Advanced(true)
        b:SubHeader("Other outlines")
        for _, v in ipairs(views) do
            b:Check(v.label, "clearView", "view_" .. v.name)
            local info = type(v.base) == "number" and C_Map.GetMapInfo(v.base)
            b:Tip("Another outline for " .. (info and info.name or "this map") .. ", shown in place of its usual one.")
        end
        b:Advanced()
    end
end }

-- World map (2026-11-22): the world map's settings, what you set once (what shows on it lives only in its cog's
-- legend, Lab\WorldPanel.lua FillOptions: one home each), in the cog's words; the cog's "All settings..." opens
-- this page. Only where the world map is in the build (Lab). It was "Big map or world map", with a pick of two
-- pictures at its top, until the user, 2026-11-22: "We have no need for "bigmap" without it being worldmap".
PAGES[#PAGES + 1] = { key = "bigworld", label = "World map", build = function(p)
    local a = Column(p, 0, 0, CONTENT_W)
    if not MapKinds.Here() then return end   -- (no world map in this build: the page is not listed either)
    a:Header("World map")
    -- (the way back to the big map, both ways: every preset but Purist has the world map. The user, 2026-11-22:
    -- "Every preset except purist defaults to worldmap and new log. Make it not too hard to switch back")
    a:CheckWith("Use the world map", MapKinds.World, MapKinds.SetWorld)
    a:Tip("Your map opens big in a window of its own, with the new quest log. Off: the big map and the classic quest log.")
    a:CheckWith(MapKinds.MLabel(), MapKinds.OnM, function(v)
        MapKinds.SetM(v)
        if ns.RebuildOptionsPages then ns.RebuildOptionsPages() end
    end)
    a:Tip(MapKinds.MTip())
    if not MapKinds.World() then return end   -- (the big map's rows are the map's own: the other pages)
    -- the world map's: ns.db.worldLog, through W.Cfg (WorldLog.lua), so rows with their own get and set (its
    -- switches tell the world map themselves)
    local function C() return ns.WorldLog.Cfg() end
    local function Changed(resized)
        if resized and ns.WorldPanelResized then ns.WorldPanelResized()
        elseif ns.WorldPanelChanged then ns.WorldPanelChanged() end
    end
    local function Pick(label, key, choices, resized, tip)
        local list = {}
        for i, ch in ipairs(choices) do list[i] = { ch[1], ch[2] } end
        a:Choice(label, nil, nil, list, function()
            local v = C()[key]
            for _, ch in ipairs(choices) do if ch[1] == v then return v end end
            return choices[1][1]
        end, function(v)
            C()[key] = v
            Changed(resized)
        end)
        if tip then a:Tip(tip) end
    end
    -- (what shows on the map and in its log, objectives and loose ends, lives in the cog on the map only: one home
    -- each, agreed with the world map session, 2026-11-22. The continent pick went: painted zones only)
    a:Header("The quest log")
    -- ("Quest log beside it", the column switch, went: Classic is the big map now, so the world map always has its
    -- log. The user, 2026-11-22: "With classic ticked, worldmap is off". Here the cog's rows and the keys' page)
    a:Note("Objectives always shown, and loose ends: the cog on the map.")
    a:Note("Which key opens the quest log: the Quest log page.")
    a:Button("Go to: Quest log", function() if ns.OpenOptionsPage then ns.OpenOptionsPage("questlog") end end)
    -- ("Before you go, at the flight master" went back into the Lab on 7 Dec with its slip, Lab/BeforeYouGo.lua, until
    -- the user calls it right: "Yes, same with "before you go" panel that pops up on hearthstone and FP." Its switch,
    -- worldLog.before, is the test bench's now)
    a:Header("Its frame")
    Pick("Frame", "frame", { { "glass", "Plain glass" }, { "engraver", "Engraver's" }, { "parchment", "Parchment and bronze" } }, true)
    Pick("Top", "top", { { "glass", "Land through glass" }, { "neat", "Neatline" }, { "cartouche", "Cartouche" } })
    Pick("Zone's name", "title", { { "morpheus", "Morpheus" }, { "caps", "Engraved capitals" }, { "felipa", "Cut in glass" }, { "plain", "Plain" } })
    -- ("World > zone line" went: the user, 2026-11-22, "Lettered only". The path is always lettered on the map)
    -- ("Folded margin" went with the folded rail's drawing, 2026-11-22: the drawing lies behind the log's glass
    -- now, no setting. The world map session, 27fbbafe)
end }
-- (the page's reset: the world map's rows above back to as they come; its other saved state stays)
if type(ns.PageResets) ~= "table" then ns.PageResets = {} end
-- the Quest log page's own rows besides its Check rows: L left to the game, and not opening the world map
ns.PageResets.questlog = function()
    if not (ns.WorldLog and ns.WorldLog.Cfg) then return end
    -- (the map's kind is not this page's alone: "Use the world map" on the World map page keeps it)
    if ns.WorldLog.SetAloneTakesL then ns.WorldLog.SetAloneTakesL(false) end
    if ns.WorldLog.SetLOpensMap then ns.WorldLog.SetLOpensMap(false) end
    if ns.ApplyQuestWindow then ns.ApplyQuestWindow("shown") end
    if ns.WorldPanelResized then ns.WorldPanelResized() end
end
ns.PageResets.bigworld = function()
    if not (ns.WorldLog and ns.WorldLog.Cfg) then return end
    local c, d = ns.WorldLog.Cfg(), ns.DEFAULTS.worldLog or {}
    -- (written back from the defaults: W.Cfg fills missing keys once a session only, so a nil frame read as the
    -- first pick, Plain glass, not Engraver's)
    -- (not "before" since 7 Dec: its row left this page for the Lab's bench)
    for _, k in ipairs({ "frame", "top", "title" }) do c[k] = d[k] end
    if ns.WorldPanelResized then ns.WorldPanelResized() end
    if ns.WorldPanelChanged then ns.WorldPanelChanged() end
end

PAGES[#PAGES + 1] = { key = "minimap", label = "Minimap replacement", build = function(p)
    local b = Column(p, 0, 0, HALF)
    b:Header("Minimap replacement")
    b:Check("Dock the map over the minimap", "dock", "on")
    -- (the minimap's dots only where the client can lay the minimap over the map, Forever: DockPatch.lua. On Era
    -- and Anniversary the tip promised them and none came, the docked pass 2026-11-24)
    b:Tip((C_Minimap and C_Minimap.SetDrawGroundTextures)
        and "The map replaces your minimap, square and north up, with your minimap dots on it. If you switch in combat, it changes when combat ends."
        or "The map replaces your minimap, square and north up. If you switch in combat, it changes when combat ends.")
    b:Requires("dock", "on")
    -- (no row for dock.ourGround, "Waymark's map under the minimap's blips": the user, 2026-11-16, "Should
    -- it even be an option at all?". Off was the old way, the game's minimap picture up close, and left a
    -- line of it outside the frame. The switch lives on as /waymark blips, for a bug reply.)
    b:Slider("Size", 100, 400, 10, "dock", "size", "%d")
    b:Tip(MapKinds.World() and "The square's size." or "The square's size; on the big map, the big map's.",
        "Or drag its corner grip (bottom left); right-click the grip for 160.")
    local shapes = { { "square", "Square" }, { "54", "5:4" }, { "43", "4:3" }, { "1610", "16:10" },
                     { "45", "4:5" }, { "34", "3:4" }, { "1016", "10:16" } }
    b:Choice("Shape", "dock", "shape", shapes)
    b:Tip("Wide: you see less north and south. Tall: you see less east and west. Size sets the longer side.")
    -- (how it is moved was nowhere on its own page)
    b:Note("Drag its border or its header to move it. Right-click either: its menu, with \"back to the minimap's spot\".")
    b:Advanced(true)
    -- (not on Forever: the minimap goes where you like with Edit Mode, the square by a Ctrl-drag, and the
    -- header's "back to the minimap's spot"; the corner was one more say in it, the user 2026-11-08)
    if not ns.FOREVER then
        b:Check("Into the screen's top-right corner", "dock", "corner")
        b:Tip("Off: where the minimap was.")
    end
    if ns.FOREVER then
        b:Check("Hide the game's title bar", "dock", "hideTitle")
        b:Tip("The minimap's zone name bar. Its tracking button stays. Takes effect the next time you dock.")
    end
    if not ns.FOREVER then b:Check("Hide the day / night indicator", "dock", "hideSun") end
    b:Tip((ns.FOREVER and "The minimap's buttons" or "The minimap's sun and moon. Its other buttons") .. " (clock, tracking, mail...): hold one to move it, right-click while holding to put it back.")
    b:Advanced()
    b:Requires()

    -- (its keys shown here, not only on the Key bindings page: docked, the map's own key rests, so these two
    -- are how it's worked; the tip sat behind advanced settings before)
    local n = Column(p, HALF, 0, HALF)
    n:Header("Its keys")
    n:KeyBind("Dock/undock the map", "BFI_DOCK")
    -- (the Big map key opens the world map when that is the one you use: its words follow, 2026-11-22)
    if MapKinds.World() then
        n:KeyBind("World map", "BFI_BIGMAP")
        n:Note(MapKinds.OnM() and "Shift M does nothing while docked." or "Tip: put World map on M. Shift M does nothing while docked.")
    else
        n:KeyBind("Big map", "BFI_BIGMAP")
        n:Note("Tip: put Big map on M. Shift M does nothing while docked.")
        n:Note("Big map key or arrow: the big map beside the square. Drag its edge to move it, its corner grip to size it.")
    end
    n:Advanced(true)
    n:Note("Hold any of the minimap's buttons to move it; right-click while holding puts it back.")
    n:Advanced()
end }

P.Percent = Percent  -- (used by a later page file)

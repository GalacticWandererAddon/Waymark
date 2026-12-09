local _, ns = ...

-- /waymark and /bfi: the slash commands (moved out of BattlefieldInfo.lua as it was, 2026-12-02). The
-- development commands are DevCommands.lua's.
local B = ns.CoreParts
local Log, Debug = B.Log, B.Debug

-- commands for development only: in a release (no DevBar.lua, so no ns.DevCommands) a player gets the
-- usage line, as for a word we don't know. debug and check stay: they help with bug reports.
local DEV_SLASH = {}
for _, c in ipairs({ "bar", "bosses list", "bosses place", "buttons", "cave", "controls", "cut", "devart", "forevermap",
    "layers", "notes me", "notes ship", "notes shots", "probe", "questart", "questprobe", "shapes", "tour", "town",
    "watch", "where rec", "fillwatch", "padcheck", "blocktest", "marktest", "under" }) do DEV_SLASH[c] = true end
local function DevOnly(msg)
    return not ns.DevCommands and (DEV_SLASH[msg] or msg:match("^tour ") or msg:match("^quest%s")) and true or false
end
SLASH_BFI1, SLASH_BFI2 = "/waymark", "/bfi"
SlashCmdList.BFI = function(msg)
    if ns.standBy then print(ns.standByMsg) return end
    msg = strtrim(msg or "")
    -- (Report.lua: with the controller UI on, the game clears the chat box's controller focus
    -- right after any addon's command, as that addon; the first word only, nothing a player wrote)
    if ns.Note then ns.Note("typed /waymark " .. (msg:match("^%a+") or "")) end
    if DevOnly(msg) then msg = "?" end
    if msg == "debug" then
        Debug()
        return
    end
    -- the last blocked action's report, to copy into a CurseForge comment (Report.lua)
    if msg == "report" then
        if ns.ShowReport then ns.ShowReport() end
        return
    end
    -- (dev commands: the map scale by number, turned words' size; DevCommands.lua, not shipped)
    if ns.DevSlash and ns.DevSlash(msg) then return end
    -- a trace of who gets each click (Controls.lua)
    if msg == "controls" then
        if ns.ToggleControlsTrace then ns.ToggleControlsTrace() end
        return
    end
    if msg == "where rec" then
        if ns.DungeonWhereRecord then ns.DungeonWhereRecord() end
        return
    end
    if msg == "probe" then
        if ns.Probe then ns.Probe() end
        return
    end
    -- every command as a button on a bar (DevBar.lua)
    if msg == "bar" then
        if ns.ToggleDevBar then ns.ToggleDevBar() end
        return
    end
    -- drawing on the map (Ink.lua)
    if msg == "ink" then
        if ns.ToggleInkBar then ns.ToggleInkBar() end
        return
    end
    -- the found notes, the wanderer's dungeon notebook (Notebook.lua)
    -- the generated "watch for" lines of a dungeon, to write from (DungeonWatch.lua)
    if msg == "fillwatch" then
        if ns.ZoneArtTrace then ns.ZoneArtTrace() end
        return
    end
    if msg == "watch" then
        if ns.ToggleDungeonWatchList then ns.ToggleDungeonWatchList() end
        return
    end
    if msg == "notes" then
        if ns.ToggleNotebook then ns.ToggleNotebook() end
        return
    end
    if msg == "notes shots" then  -- (dev: every page, a screenshot each)
        if ns.NotebookShots then ns.NotebookShots() end
        return
    end
    if msg == "notes ship" then  -- (dev: the book as the release has it, unfinished pages locked)
        if ns.NotebookShipView then ns.NotebookShipView() end
        return
    end
    if msg == "notes me" then  -- (dev: writing as a player would)
        if ns.BOOK_AUTHOR and ns.NotebookAsPlayer then ns.NotebookAsPlayer() end
        return
    end
    if msg == "notes write" then
        if ns.NotebookWrite then ns.NotebookWrite() end
        return
    end
    -- dev: hand-adjusting clear view's outlines (CutEdit.lua)
    if msg == "cut" then
        if ns.ToggleCutEdit then ns.ToggleCutEdit() end
        return
    end
    -- what's been learned as you play, in its window (LearnedWindow.lua)
    if msg == "learned" then
        if ns.ToggleLearnedWindow then ns.ToggleLearnedWindow() end
        return
    end
    -- placing boss spots on Blizzard's dungeon maps (Dungeon.lua)
    if msg == "bosses place" then
        if ns.ToggleBossPlacing then ns.ToggleBossPlacing() end
        return
    end
    if msg == "bosses list" then
        if ns.ToggleDevBossList then ns.ToggleDevBossList() end
        return
    end
    if msg == "questprobe" then
        if ns.QuestProbe then ns.QuestProbe() end
        return
    end
    if msg == "questart" then
        if ns.QuestArtProbe then ns.QuestArtProbe() end
        return
    end
    -- quests hidden with Shift-click back on the map
    if msg == "unhide" then
        local n = ns.HiddenQuestCount and ns.HiddenQuestCount() or 0
        if ns.UnhideQuests then ns.UnhideQuests() end
        Log(n .. " hidden quest(s) shown again")
        return
    end
    -- /bfi quest 123: whether that quest shows as available, and why not
    local questID = tonumber(msg:match("^quest%s+(%d+)$") or "")
    if questID then
        Log(ns.ExplainQuest and ns.ExplainQuest(questID) or "no quest data")
        return
    end
    if msg == "check" or msg == "check noreload" then
        if ns.RunCheck then ns.RunCheck(msg == "check noreload") end
        return
    end
    if msg == "tour" or msg:match("^tour ") then
        if ns.RunTour then ns.RunTour(msg:sub(6)) end
        return
    end
    if msg == "layers" then
        local map = BattlefieldMapFrame
        if not map then Log("the map isn't loaded yet") return end
        local explore, top, bottom = ns.CanvasLevels(map)
        Log(string.format("canvas %d; explored art %s; pins %s to %d; our art level %d",
            map:GetCanvas():GetFrameLevel(), tostring(explore), tostring(bottom), top, ns.ArtLevel(map, 0)))
        if ns.ExploreInfo then Log(ns.ExploreInfo()) end
        if ns.DetailInfo then Log(ns.DetailInfo()) end
        return
    end
    if msg == "buttons" then
        for line in (ns.ToggleInfo and ns.ToggleInfo() or "not set up"):gmatch("[^\n]+") do Log(line) end
        return
    end
    if msg == "town" then
        if ns.TownProbe then ns.TownProbe() end
        return
    end
    if msg == "cave" then
        if ns.CaveProbe then ns.CaveProbe() end
        return
    end
    -- testing: Forever's art from Waymark_DevArt, or the substitutes an
    -- Era-only player gets (Art.lua); the art is set as frames are made, so reload
    -- (docked: our map under the minimap's live dots, or the old way. No settings row since 2026-11-16; kept
    -- as a way out for a player whose minimap misbehaves after a game patch. Ships.)
    if msg == "blips" then
        local d = ns.db.dock
        d.ourGround = not d.ourGround
        d.blipsOff = not d.ourGround or nil   -- (off by this command stays off over a reload)
        ns.OnSettingChanged("dock", "ourGround")
        Log(d.ourGround and "docked: Waymark's map under the minimap's dots (as it ships)"
            or "docked: the game's own minimap picture up close; no dots on Waymark's map further out. /waymark blips again to go back")
        return
    end
    if msg == "devart" then
        if ns.FOREVER then Log("Forever has its own art: nothing to switch") return end
        WaymarkDB.devArtOff = not WaymarkDB.devArtOff or nil
        Log(WaymarkDB.devArtOff and "dev art off: substitutes, as an Era-only player sees it; reloading"
            or "dev art on (if Waymark_DevArt is installed); reloading")
        ReloadUI()
        return
    end
    -- testing: Forever's maps on Classic Era (Client.lua ns.MapEdition; tools\forever_map.py)
    if msg == "forevermap" then
        if ns.FOREVER then Log("Forever draws its own maps: nothing to switch") return end
        if type(WaymarkForeverMap) ~= "table" then
            Log("Waymark_ForeverMap isn't loaded: run tools\\forever_map.py, enable it, restart the game")
            return
        end
        WaymarkDB.foreverMap = not WaymarkDB.foreverMap or nil
        Log(WaymarkDB.foreverMap and "Forever's maps on: masks, outlines and continent work are Forever's; reloading"
            or "Forever's maps off: Classic Era's own; reloading")
        ReloadUI()
        return
    end
    -- the zones' outlines on each continent, for tools\zone_shapes.py (ZoneArt.lua)
    if msg == "shapes" then
        if ns.SampleZoneShapes then ns.SampleZoneShapes() end
        return
    end
    if msg == "" or msg == "options" then
        ns.ToggleOptions()
    else
        Log(ns.ToggleDevBar and "usage: /waymark (options), /waymark bar (all commands as buttons)" or "usage: /waymark (options)")
    end
end

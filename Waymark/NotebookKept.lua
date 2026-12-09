local _, ns = ...

-- The book's saved copy, kept through updates (moved out of Notebook.lua as it was, 2026-12-02): the wanderer's
-- pages a copy holds that Data\FoundNotes.lua now has go, a copy made from an older rev is merged, and the
-- Deadmines ink drawn by accident goes to the wanderer's copy once. Notebook.lua's Create runs both, once,
-- before the book is built. Players' own notes are BookOwn.lua's (luajit tools/book_own_test.lua).
local B = ns.BookParts
local Cfg, Data, Copy, AuthorCopy = B.Cfg, B.Data, B.Copy, B.AuthorCopy

-- the wanderer's copies that Data\FoundNotes.lua now has (written by tools\export_notes.py)
-- go, so later edits to the file aren't hidden by an old copy
local function Same(a, b)
    if type(a) ~= "table" or type(b) ~= "table" then return a == b end
    for k, v in pairs(a) do if not Same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

-- A copy made from an older rev of its page (the file changed since: a tool, or a session's
-- edit) is merged, not set aside (the user, 2026-11-02: their redrawn ink and notes kept coming
-- back as ours). Against the page the copy was made from: what you changed stays yours (each
-- part of the page; the map ink floor by floor), what you didn't takes the file's newer version.
-- Changed on both sides: yours wins. The copy as it was is still kept aside (notebook.stale; an
-- earlier one there under "<id>@<rev>", never overwritten). A copy with no page beside it
-- (made before this) can't be told apart from the file's changes: it stays as it is, the file's
-- newer page waiting under it, until tools\export_notes.py writes it in.
function B.DropShipped()
    local a = Cfg().author
    if not a then return end
    Cfg().authorBase = Cfg().authorBase or {}
    local bases = Cfg().authorBase
    local function SetAside(id, c)
        Cfg().stale = Cfg().stale or {}
        local st = Cfg().stale
        if st[id] and not Same(st[id], c) then st[id .. "@" .. tostring(st[id].rev)] = st[id] end
        st[id] = Copy(c)
    end
    -- base -> mine and base -> file, part by part: mine where I changed it, else the file's
    local function Merge(mine, base, file)
        local out = Copy(file)
        for k, v in pairs(mine) do
            if k ~= "rev" and k ~= "mapMarks" and not Same(v, base[k]) then out[k] = Copy(v) end
        end
        for k in pairs(base) do
            if k ~= "rev" and mine[k] == nil then out[k] = nil end  -- (you took it out)
        end
        local mm, bm = mine.mapMarks or {}, base.mapMarks or {}
        local floors = {}
        for f in pairs(mm) do floors[f] = true end
        for f in pairs(bm) do floors[f] = true end
        for f in pairs(floors) do
            if not Same(mm[f], bm[f]) then
                out.mapMarks = out.mapMarks or {}
                out.mapMarks[f] = Copy(mm[f])
            end
        end
        out.rev = file.rev
        return out
    end
    -- (the easy pulls' "!" under their pins, gone 2026-11-02: out of your copies too)
    -- (and the "?" under the quest pins, gone 2026-11-16. Only a tool writes gen: ink drawn by hand has
    -- none, so a "?" or "!" of your own is never touched.)
    -- ("Van Cleef" is VanCleef, 2026-11-16: the wanderer's Deadmines copy still wrote it as two words, and
    -- "yours where you changed it" put it back into the file at every export. The word is put right in the
    -- copy and its base; a copy that then matches the page is dropped below, as any other.)
    local function OneWord(t)
        for k, v in pairs(t) do
            if type(v) == "string" then
                if v:find("Van Cleef", 1, true) then t[k] = (v:gsub("Van Cleef", "VanCleef")) end
            elseif type(v) == "table" then
                OneWord(v)
            end
        end
    end
    for _, t in ipairs({ a, bases }) do
        if type(t.deadmines) == "table" then OneWord(t.deadmines) end
    end
    for _, t in ipairs({ a, bases }) do
        for id, c in pairs(t) do
            for _, list in pairs(id ~= "flyleafMarks" and type(c) == "table" and c.mapMarks or {}) do
                for i = #list, 1, -1 do
                    if list[i].gen == 2 and (list[i].t == "bang" or list[i].t == "q") then table.remove(list, i) end
                end
            end
        end
    end
    -- (the "before we go" scenes redrawn, 2026-11-14: a copy of yours still carrying the old drawing as ink
    -- (before.ink with no pen piece in it) would keep the old one over the page's new scene, since the ink is
    -- "yours where you changed it". The old drawing goes, set aside first (notebook.stale); the rest of your
    -- copy stays. A copy made of the new drawing has a pen piece in it and is left alone.)
    local pieces = ns.INK_SCENES or {}
    for id, c in pairs(a) do
        for _, dg in ipairs(Data()) do
            local fb = dg.id == id and dg.before
            local first = fb and fb.scene and fb.scene[1] and pieces[fb.scene[1][1]]
            if first and first.pen and type(c) == "table" and type(c.before) == "table" and c.before.ink then
                local new = false
                for _, m in ipairs(c.before.ink) do
                    if m.t == "sketch" and pieces[m.piece] and pieces[m.piece].pen then new = true end
                end
                if not new then
                    SetAside(id, c)
                    c.before.ink, c.before.scene = nil, Copy(fb.scene)
                    local base = bases[id]
                    if base and type(base.before) == "table" then base.before.ink, base.before.scene = nil, Copy(fb.scene) end
                end
            end
        end
    end
    for id, c in pairs(a) do
        if id == "flyleafMarks" or id == "waybackMarks" then
            if Same(c, Data()[id] or {}) then a[id] = nil end
        else
            for _, dg in ipairs(Data()) do
                if dg.id == id then
                    -- (the same page, whatever its rev or our status note says: the file has it)
                    local cr, cs, fr, fs = c.rev, c.status, dg.rev, dg.status
                    c.rev, c.status, dg.rev, dg.status = nil, nil, nil, nil
                    local same = Same(c, dg)
                    c.rev, c.status, dg.rev, dg.status = cr, cs, fr, fs
                    if same then
                        a[id], bases[id] = nil, nil  -- (the file has it: tools\export_notes.py wrote it in)
                    elseif dg.rev and c.rev ~= dg.rev and bases[id] then
                        SetAside(id, c)
                        local merged = Merge(c, bases[id], dg)
                        if Same(merged, dg) then
                            a[id], bases[id] = nil, nil
                        else
                            a[id], bases[id] = merged, Copy(dg)
                        end
                    end
                end
            end
        end
    end
    for id in pairs(bases) do if not a[id] then bases[id] = nil end end
end

-- (once, 2026-10-31: the user drew the Deadmines map ink as themselves by accident; it's the wanderer's,
-- so it moves into the book's copy, mapMarks[floor], and tools\export_notes.py takes it into the file)
function B.DeadminesInkToWanderer()
    if Cfg().dmInkMoved or not ns.BOOK_AUTHOR then return end  -- (a player's ink is theirs)
    Cfg().dmInkMoved = true
    local all = ns.db and ns.db.inkMarks
    if not all then return end
    for i, dg in ipairs(Data()) do
        if dg.id == "deadmines" then
            for key, list in pairs(all) do
                local floor = tonumber(key:match("^d" .. dg.instance .. ":(%d+)$") or "")
                if floor and #list > 0 then
                    local c = AuthorCopy(i)
                    c.mapMarks = c.mapMarks or {}
                    c.mapMarks[floor] = c.mapMarks[floor] or {}
                    for _, m in ipairs(list) do table.insert(c.mapMarks[floor], m) end
                    all[key] = nil
                end
            end
        end
    end
end

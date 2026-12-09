local _, ns = ...

-- The settings panel (categories on the left, a page each on the right), the
-- quick-options panel on the map, and a stub in the game's own AddOns settings.

-- Every control on every page and the quick panel, so a change made in one
-- shows up in the others
local controls = {}

-- the pages were built with the advanced (fine-tuning) settings: on with the
-- "Show advanced settings" switch, and while searching (DropPages rebuilds them)
local advancedShown = false

function ns.RefreshControls()
    for _, c in ipairs(controls) do
        if c:IsVisible() then
            c.Refresh()
            -- greyed while the switch it depends on is off (Column's Requires)
            if c.bfiDep then c:SetAlpha(c.bfiDep() and 1 or 0.4) end
        end
    end
end

-- group = settings group (nil for top-level settings)
local function Setting(group, key)
    local function tbl() return group and ns.db[group] or ns.db end
    return function() return tbl()[key] end,
           function(v)
               tbl()[key] = v
               ns.OnSettingChanged(group, key)
           end
end

-- the same for a checkbox; a layer's switch ("shown") as you see it, switched as
-- its toggle button does (a context profile can decide it: setting .shown alone
-- did nothing then)
local function LayerSetting(group, key)
    if not (group and key == "shown") then return Setting(group, key) end
    return function() return ns.IsShown(group) end,
           function(v)
               if ns.IsShown(group) ~= (v and true or false) then ns.ToggleLayer(group, "shown") end
           end
end

-- Widgets ---------------------------------------------------------------

-- The settings pages look like the game's own Options window (Forever's art):
-- labels in gold, section headings in white, notes in a soft grey, all with
-- the game's black shadow. The same helpers on the quick panel keep their own
-- colours. (A page frame has bfiSettingsPage set before its controls are built.)
local INK, INK_SOFT, INK_HEAD = { 1, 0.82, 0 }, { 0.80, 0.78, 0.72 }, { 1, 1, 1 }

-- Your text sizes for the settings pages (the "Settings window" page), real
-- font sizes: headings, and labels (the small notes and values a size less).
-- (Kept as offsets by an earlier version: small numbers are read as those.)
local NORMAL_SIZE = 12
local HEADING_SIZE = 15  -- (the game's Options headings are larger than its labels)
local function OptionSize(key)
    local normal = key == "heading" and HEADING_SIZE or NORMAL_SIZE
    local v = ns.db and ns.db.optionsText and ns.db.optionsText[key] or normal
    if v < 6 then v = NORMAL_SIZE + v end
    return v
end
local function HeadExtra() return OptionSize("heading") - NORMAL_SIZE end
local function TextExtra() return OptionSize("text") - NORMAL_SIZE end

-- heading: a section title (its own size setting)
local function Ink(parent, fs, color, heading)
    if parent and parent.bfiSettingsPage then
        local c = color or INK
        fs:SetTextColor(c[1], c[2], c[3])
        fs:SetShadowColor(0, 0, 0, 1)
        fs:SetShadowOffset(1, -1)
        local font, size, flags = fs:GetFont()
        if font and size then
            local want
            if heading then
                want = OptionSize("heading")
            else
                want = OptionSize("text") - (size < 12 and 1 or 0)
            end
            if math.abs(want - size) > 0.1 then fs:SetFont(font, want, flags or "") end
        end
    end
end

-- A button's look from Forever's art: state = "Normal", "Pushed", "Highlight",
-- "Disabled", "Checked" or "DisabledChecked"; the button's own texture for that
-- state, then the art on it
local function StateArt(b, state, name, fallback)
    b["Set" .. state .. "Texture"](b, fallback or "Interface\\Buttons\\WHITE8X8")
    local tex = b["Get" .. state .. "Texture"](b)
    if tex then ns.SetArt(tex, name, fallback) end
    return tex
end

-- The gold + / - that folds a group away and opens it again (the classic
-- quest log's, UI-PlusMinus-Buttons: + on the left of its top half, - on the
-- right). folded() says which to show; b.Look() redraws it.
local function FoldButton(parent, folded, onClick)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(18, 18)
    local glyph = b:CreateTexture(nil, "ARTWORK")
    glyph:SetSize(11, 11)
    glyph:SetPoint("CENTER")
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints(glyph)
    hl:SetBlendMode("ADD")
    b.Look = function()
        local l = folded() and 0 or 0.5
        for _, t in ipairs({ glyph, hl }) do
            ns.SetArtPart(t, "Interface\\Buttons\\UI-PlusMinus-Buttons", l, l + 0.5, 0, 0.5)
        end
    end
    b:SetScript("OnClick", onClick)
    b.Look()
    return b
end

-- The game's red button (128-redbutton): its ends keep their shape at any
-- width, the middle stretches. Text in gold, white under the mouse.
local RED_W, RED_H, RED_END = 470, 128, 118  -- (the art's size and its ends, in its pixels)
local function RedButton(parent, w, h)
    local b = CreateFrame("Button", nil, parent)
    b:SetNormalFontObject(GameFontNormal)
    b:SetHighlightFontObject(GameFontHighlight)
    b:SetDisabledFontObject(GameFontDisable)
    b:SetPushedTextOffset(1, -1)
    b.art = ns.SliceArt(b, "128-redbutton-up", 0.25, 0.25, 0, 0, 10, 10, 0, 0)
    local glow = b:CreateTexture(nil, "HIGHLIGHT")
    glow:SetAllPoints()
    ns.SetArt(glow, "128-redbutton-highlight")
    glow:SetBlendMode("ADD")
    glow:SetAlpha(0.6)
    -- the ends as wide as the button's height allows (half the button at most)
    local function Cut()
        local bw, bh = b:GetSize()
        if not bw or bw <= 0 or not bh or bh <= 0 then return end
        local scale = bh / RED_H
        local cap = math.min(RED_END * scale, bw / 2)
        local frac = cap / scale / RED_W
        b.art:Layout(frac, frac, 0, 0, cap, cap, 0, 0)
    end
    local function Look()
        b.art:Set(not b:IsEnabled() and "128-redbutton-disable"
            or b.down and "128-redbutton-pressed" or "128-redbutton-up")
    end
    b:SetScript("OnSizeChanged", Cut)
    b:HookScript("OnMouseDown", function() if b:IsEnabled() then b.down = true Look() end end)
    b:HookScript("OnMouseUp", function() b.down = nil Look() end)
    b:HookScript("OnDisable", Look)
    b:HookScript("OnEnable", Look)
    b:SetSize(w or 120, h or 22)
    Cut()
    return b
end

-- fmt is the value's display format; zeroText, if given, is shown for 0.
-- row: the settings pages' rows (the label column's width): the label sits
-- that far left of the slider, with the game's < > step arrows round the bar
-- and the value after it; otherwise "label: value" above the bar.
local function CreateSlider(parent, width, label, minV, maxV, step, get, set, fmt, zeroText, row)
    local s = CreateFrame("Slider", nil, parent)
    s:SetOrientation("HORIZONTAL")
    s:SetSize(width, 17)
    s:SetMinMaxValues(minV, maxV)
    s:SetValueStep(step)
    s:SetObeyStepOnDrag(true)
    s:EnableMouse(true)
    s:SetHitRectInsets(0, 0, -4, -4)

    -- the bar (minimal_sliderbar: rounded ends, a stretching middle) and its knob
    local left = s:CreateTexture(nil, "BACKGROUND")
    left:SetSize(11, 17)
    left:SetPoint("LEFT")
    ns.SetArt(left, "minimal_sliderbar_left")
    local right = s:CreateTexture(nil, "BACKGROUND")
    right:SetSize(11, 17)
    right:SetPoint("RIGHT")
    ns.SetArt(right, "minimal_sliderbar_right")
    local mid = s:CreateTexture(nil, "BACKGROUND")
    mid:SetPoint("TOPLEFT", left, "TOPRIGHT")
    mid:SetPoint("BOTTOMRIGHT", right, "BOTTOMLEFT")
    ns.SetArt(mid, "_minimal_sliderbar_middle")
    s:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    local thumb = s:GetThumbTexture()
    if ns.SetArt(thumb, "minimal_sliderbar_button") then thumb:SetSize(20, 19) end

    local text = s:CreateFontString(nil, "OVERLAY", row and "GameFontNormal" or "GameFontHighlightSmall")
    Ink(parent, text)
    text:SetJustifyH("LEFT")
    local value = text
    if row then
        -- (a step either way, as the game's sliders have)
        local function Arrow(name, w, h, d)
            local a = CreateFrame("Button", nil, s)
            a:SetSize(w, h)
            StateArt(a, "Normal", name)
            local hl = StateArt(a, "Highlight", name)
            if hl then hl:SetBlendMode("ADD") hl:SetAlpha(0.5) end
            a:SetScript("OnClick", function() s:SetValue(s:GetValue() + d * step) end)
            return a
        end
        local less = Arrow("minimal_sliderbar_button_left", 11, 19, -1)
        less:SetPoint("RIGHT", s, "LEFT", -2, 0)
        local more = Arrow("minimal_sliderbar_button_right", 9, 18, 1)
        more:SetPoint("LEFT", s, "RIGHT", 2, 0)
        text:SetPoint("LEFT", s, "LEFT", -row - 13, 0)
        text:SetWidth(row - 12)
        text:SetText(label)
        s.text = text
        value = s:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(parent, value, INK_HEAD)
        value:SetPoint("LEFT", more, "RIGHT", 6, 0)
        value:SetJustifyH("LEFT")
    else
        text:SetPoint("BOTTOMLEFT", s, "TOPLEFT", 0, 2)
    end
    local function SetLabel(v)
        -- (fmt: a format, or a function turning the value into text)
        local shown = (zeroText and v == 0) and zeroText
            or type(fmt) == "function" and fmt(v) or string.format(fmt or "%.2f", v)
        value:SetText(row and shown or (label .. ": " .. shown))
    end

    s:SetScript("OnValueChanged", function(_, v)
        SetLabel(v)
        if s.ready then set(v) end
    end)
    s.Refresh = function()
        s.ready = false
        s:SetValue(get() or minV)
        SetLabel(get() or minV)
        s.ready = true
    end
    controls[#controls + 1] = s
    return s
end

-- The game's minimal checkbox, its tick in gold
local function MinimalCheck(c)
    c:SetSize(24, 23)
    StateArt(c, "Normal", "checkbox-minimal", "Interface\\Buttons\\UI-CheckBox-Up")
    StateArt(c, "Pushed", "checkbox-minimal", "Interface\\Buttons\\UI-CheckBox-Down")
    local hl = StateArt(c, "Highlight", "checkbox-minimal", "Interface\\Buttons\\UI-CheckBox-Highlight")
    if hl then hl:SetBlendMode("ADD") hl:SetAlpha(0.35) end
    StateArt(c, "Checked", "checkmark-minimal", "Interface\\Buttons\\UI-CheckBox-Check")
    StateArt(c, "DisabledChecked", "checkmark-minimal-disabled", "Interface\\Buttons\\UI-CheckBox-Check-Disabled")
end

-- invert = the checkbox shows the opposite of the stored value (e.g. "hide");
-- width: the room for box and label (a longer label wraps instead of running
-- into the next column); icon: its toggle button's (ns.ToggleIcon), between
-- box and label. row: the settings pages' rows: the label sits that far left
-- of the box (the label column's width), as in the game's Options.
local function CreateCheck(parent, label, get, set, invert, width, icon, row)
    local c = CreateFrame("CheckButton", nil, parent)
    MinimalCheck(c)
    local text = c:CreateFontString(nil, "OVERLAY", row and "GameFontNormal" or "GameFontHighlight")
    Ink(parent, text)
    text:SetJustifyH("LEFT")
    text:SetText(label)
    c.text = text
    if row then
        local start = -row  -- (the label's left edge, from the box's)
        if icon then
            local tex = c:CreateTexture(nil, "OVERLAY")
            tex:SetSize(16, 16)
            tex:SetPoint("LEFT", c, "LEFT", start, 0)
            if not ns.SetIconArt(c, tex, icon) and icon:find("\\Icons\\", 1, true) then
                tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)
            end
            start = start + 20
        end
        text:SetPoint("LEFT", c, "LEFT", start, 0)
        text:SetWidth(-start - 12)
        text:SetWordWrap(true)
        -- (the whole row clickable, label too)
        c:SetHitRectInsets(-row, 0, -3, -3)
    else
        local room = 30  -- (box and gap, left of the label)
        if icon then
            local tex = c:CreateTexture(nil, "OVERLAY")
            tex:SetSize(16, 16)
            tex:SetPoint("LEFT", c, "RIGHT", 2, 0)
            if not ns.SetIconArt(c, tex, icon) and icon:find("\\Icons\\", 1, true) then
                tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)  -- (a spell or item icon: without its frame)
            end
            c.iconTex = tex
            text:SetPoint("LEFT", tex, "RIGHT", 4, 0)
            room = 50
        else
            text:SetPoint("LEFT", c, "RIGHT", 2, 0)
        end
        if width and text:GetStringWidth() > width - room then
            text:SetWidth(width - room)
            text:SetWordWrap(true)
        end
        -- (label clickable too)
        c:SetHitRectInsets(0, -(room - 30) - math.min(text:GetStringWidth(), width and width - room or 9999), 0, 0)
    end
    c:SetScript("OnClick", function()
        local v = c:GetChecked() and true or false
        if invert then v = not v end
        set(v)
    end)
    c.Refresh = function()
        local v = get() and true or false
        if invert then v = not v end
        c:SetChecked(v)
    end
    controls[#controls + 1] = c
    return c
end

-- three states for profiles: nil = leave as set, true = show, false = hide
local CYCLE = { [1] = { nil, "|cff888888-|r" }, [2] = { true, "|cff33ff33Show|r" }, [3] = { false, "|cffff5555Hide|r" } }
local function CreateCycle(parent, width, label, get, set)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(width, 22)
    local text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    Ink(parent, text)
    text:SetPoint("LEFT")
    text:SetWidth(width - 50)  -- narrow columns (5 profiles): don't run under the button
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    text:SetText(label)
    local b = RedButton(row, 46, 20)
    b:SetPoint("RIGHT")
    local function IndexOf(v)
        for i, s in ipairs(CYCLE) do if s[1] == v then return i end end
        return 1
    end
    b:SetScript("OnClick", function()
        set(CYCLE[IndexOf(get()) % 3 + 1][1])
        row.Refresh()
    end)
    row.Refresh = function() b:SetText(CYCLE[IndexOf(get())][2]) end
    controls[#controls + 1] = row
    return row
end

-- Dropdowns: a box showing the current choice; click it for the list. Our own,
-- not the game's dropdown menus (those are known to spread "blocked action"
-- taint). choices: { { value, label }, ... }, or a function returning that.
local list, listOwner  -- the open list, and the box it belongs to
local listRows = {}

local function CloseList()
    if list then list:Hide() end
    local owner = listOwner
    listOwner = nil
    if owner and owner.Look then owner.Look() end
end

local LIST_ROW, LIST_PAD = 20, 10  -- (a choice's height; the menu's inner margin)
local LIST_ROWS = 18  -- (longer lists, such as many SharedMedia fonts, go into columns)
-- a text part's sizes (Column's TextPart)
local TEXT_SIZES = {}
for v = 8, 28 do TEXT_SIZES[#TEXT_SIZES + 1] = { v, tostring(v) } end
-- the font dropdowns' tip (their list is ns.FontChoices, Fonts.lua)
local FONT_TIP = "The game's fonts, then any that other addons share through SharedMedia. One that can't be loaded shows in Morpheus."
local function OpenList(box, choices, current, pick)
    if not list then
        -- the game's dropdown menu: a dark rounded panel, a gold tick by the choice
        list = CreateFrame("Frame", nil, UIParent)
        list:SetFrameStrata("FULLSCREEN_DIALOG")
        local e = 20 / 68  -- (common-dropdown-bg's edge, of its 68 pixels)
        ns.SliceArt(list, "common-dropdown-bg", e, e, e, e, 14, 14, 14, 14)
        list:EnableMouse(true)
        -- a click anywhere else closes it
        list:SetScript("OnEvent", function()
            if not (list:IsMouseOver() or (listOwner and listOwner:IsMouseOver())) then CloseList() end
        end)
        list:SetScript("OnShow", function() pcall(list.RegisterEvent, list, "GLOBAL_MOUSE_DOWN") end)
        list:SetScript("OnHide", function() pcall(list.UnregisterEvent, list, "GLOBAL_MOUSE_DOWN") end)
    end
    local perCol = math.ceil(#choices / math.ceil(#choices / LIST_ROWS))
    -- (a font list a little wider: other addons' font names run long)
    local colW = math.max(box:GetWidth(), choices[1] and choices[1][3] and 170 or 120) - 2 * LIST_PAD
    for i, ch in ipairs(choices) do
        local r = listRows[i]
        if not r then
            r = CreateFrame("Button", nil, list)
            r:SetHeight(LIST_ROW)
            r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            r.text:SetPoint("LEFT", 22, 0)
            r.text:SetPoint("RIGHT", -6, 0)
            r.text:SetJustifyH("LEFT")
            -- (one line, cut short: "AR ZhongkaiGBK Medium" wrapped onto the row under it, the user 2026-11-08)
            r.text:SetWordWrap(false)
            r.text:SetMaxLines(1)
            r.font = { r.text:GetFont() }  -- (back to this after a font list)
            r.check = r:CreateTexture(nil, "OVERLAY")
            ns.SetArt(r.check, "common-dropdown-icon-checkmark-yellow", "Interface\\Buttons\\UI-CheckBox-Check")
            r.check:SetSize(15, 14)
            r.check:SetPoint("LEFT", 4, 0)
            r:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2", "ADD")
            r:GetHighlightTexture():SetVertexColor(1, 1, 1, 0.25)
            listRows[i] = r
        end
        local col, row = math.floor((i - 1) / perCol), (i - 1) % perCol
        r:ClearAllPoints()
        r:SetPoint("TOPLEFT", LIST_PAD + col * colW, -LIST_PAD - row * LIST_ROW)
        r:SetWidth(colW)
        -- (a font choice, ch[3] its file: its name shown in it; the rows are
        -- shared by every dropdown, so the others get their own font back)
        if ch[3] then ns.SetFontSafe(r.text, ch[1], 13)
        elseif r.font[1] then r.text:SetFont(r.font[1], r.font[2], r.font[3] or "") end
        r.text:SetText(ch[2])
        r.check:SetShown(ch[1] == current)
        r:SetScript("OnClick", function()
            CloseList()
            pick(ch[1])
        end)
        r:Show()
    end
    for i = #choices + 1, #listRows do listRows[i]:Hide() end
    -- the same size on screen as the box, under it
    list:SetScale(box:GetEffectiveScale() / UIParent:GetEffectiveScale())
    list:SetSize(math.ceil(#choices / perCol) * colW + 2 * LIST_PAD, perCol * LIST_ROW + 2 * LIST_PAD)
    list:ClearAllPoints()
    list:SetPoint("TOPLEFT", box, "BOTTOMLEFT", 0, -2)
    list:SetClampedToScreen(true)
    local prev = listOwner
    listOwner = box
    if prev and prev ~= box and prev.Look then prev.Look() end
    if box.Look then box.Look() end
    list:Show()
end

-- the game's dropdown box (common-dropdown-b-button: its arrow in the art),
-- lit under the mouse and while its list is open
local function CreateDropdown(parent, width, get, set, choices)
    local box = CreateFrame("Button", nil, parent)
    box:SetSize(width, 24)
    box.art = ns.SliceArt(box, "common-dropdown-b-button", 10 / 97, 26 / 97, 0, 0, 9, 24, 0, 0)
    box.Look = function()
        box.art:Set(listOwner == box and "common-dropdown-b-button-open"
            or box:IsMouseOver() and "common-dropdown-b-button-hover" or "common-dropdown-b-button")
    end
    box:SetScript("OnEnter", box.Look)
    box:SetScript("OnLeave", box.Look)
    local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    text:SetPoint("LEFT", 9, 0)
    text:SetPoint("RIGHT", -26, 0)
    text:SetJustifyH("LEFT")
    text:SetWordWrap(false)
    local function Choices() return type(choices) == "function" and choices() or choices end
    box.Refresh = function()
        local v, all = get(), Choices()
        for _, ch in ipairs(all) do
            if ch[1] == v then text:SetText(ch[2]) return end
        end
        text:SetText(all[1] and all[1][2] or "")
    end
    box:SetScript("OnClick", function()
        if listOwner == box then CloseList() return end
        OpenList(box, Choices(), get(), function(v)
            set(v)
            box.Refresh()
        end)
    end)
    box:SetScript("OnHide", function() if listOwner == box then CloseList() end end)
    controls[#controls + 1] = box
    return box
end

-- Key binding buttons: click one, then press a key (with Shift, Ctrl or Alt if
-- you like) to bind it, Escape to cancel; right-click clears it. They're the
-- game's own bindings (Bindings.xml), saved the game's way, so they also show
-- in Esc > Options > Keybindings. A key bound to something else moves here.
local MODIFIER_KEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true,
                        LALT = true, RALT = true, LMETA = true, RMETA = true }
local listening  -- the button waiting for a key
-- (a fight starting while a button waits: it stops waiting, before the fight's lockdown. Waiting, it takes every key
-- and passes none on, so the player's own keys did nothing in the fight; and a key pressed then set a binding in a
-- fight, which the game refuses. PLAYER_REGEN_DISABLED comes before the lockdown: the health check, 2026-11-25)
do
    local fight = CreateFrame("Frame")
    fight:RegisterEvent("PLAYER_REGEN_DISABLED")
    fight:SetScript("OnEvent", function() if listening then listening.Stop() end end)
end

local function CreateKeyButton(parent, command)
    local b = RedButton(parent)
    b:SetSize(130, 22)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.Refresh = function()
        if listening == b then b:SetText("Press a key...") return end
        local key = GetBindingKey(command)
        b:SetText(key and (GetBindingText and GetBindingText(key) or key) or "|cff888888Not bound|r")
    end
    b.Stop = function()
        if listening == b then listening = nil end
        b:EnableKeyboard(false)
        b.Refresh()
    end
    local function Save()
        SaveBindings(GetCurrentBindingSet())
        ns.RefreshControls()  -- (another action may have lost the key)
    end
    b:SetScript("OnKeyDown", function(_, key)
        if MODIFIER_KEYS[key] then return end
        if key == "ESCAPE" then b.Stop() return end
        if InCombatLockdown() then b.Stop() return end   -- (no bindings in a fight: see the fight frame above)
        local combo = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
            .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
        for _, old in ipairs({ GetBindingKey(command) }) do SetBinding(old) end
        SetBinding(combo, command)
        b.Stop()
        Save()
    end)
    b:SetScript("OnClick", function(_, button)
        if InCombatLockdown() then ns.Log("Key bindings can't be changed in combat.") return end
        if button == "RightButton" then
            b.Stop()
            for _, old in ipairs({ GetBindingKey(command) }) do SetBinding(old) end
            Save()
            return
        end
        if listening == b then b.Stop() return end
        if listening then listening.Stop() end
        listening = b
        b:EnableKeyboard(true)
        b:SetPropagateKeyboardInput(false)
        b.Refresh()
    end)
    b:SetScript("OnHide", b.Stop)
    b:EnableKeyboard(false)
    controls[#controls + 1] = b
    return b
end

-- The game's colour picker. onChange(r, g, b) as you pick; Cancel puts the
-- colour you started with back. (Newer clients set it up with one call; older
-- ones through fields on the frame.)
local function OpenColorPicker(r, g, b, onChange)
    local function Picked() onChange(ColorPickerFrame:GetColorRGB()) end
    local function Cancel() onChange(r, g, b) end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({
            r = r, g = g, b = b, hasOpacity = false, swatchFunc = Picked, cancelFunc = Cancel,
        })
    else
        ColorPickerFrame:Hide()
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame.func, ColorPickerFrame.cancelFunc = Picked, Cancel
        ColorPickerFrame:SetColorRGB(r, g, b)
        ColorPickerFrame:Show()
    end
    ColorPickerFrame:Raise()  -- (above our settings window)
end

-- Where each setting's control sits on its page, so a toggle button's
-- right-click can open the page and mark it: page.bfiMarks["group/key"]
-- (sec: the section it's in, page.bfiSection, so ShowOption can open it)
local function Mark(page, group, key, x, y, width, height)
    if not (group and key) then return end
    page.bfiMarks = page.bfiMarks or {}
    page.bfiMarks[group .. "/" .. key] = { x = x, y = y, w = width, h = height, sec = page.bfiSection }
end

-- The settings pages' rows: how wide a row is, and where its control starts;
-- a section's contents sit SEC_IN in from its heading's +/-
local ROW_W, ROW_LABEL, SEC_IN = 620, 290, 20

-- A section you haven't touched starts folded, on every page but Start here (the user, 2026-11-06)
local function SectionFolded(key)
    local v = ns.db.optionsWindow.folded[key]
    -- (nor on the two pages made to be read down in one go: what the map does by itself, and the keys'
    -- first two groups)
    if v == nil then
        return not (key:sub(1, 9) == "overview/" or key:sub(1, 5) == "acts/"
            or key == "keys/The keys worth having" or key == "keys/With a controller")
    end
    return v
end

-- Sections fold (their heading's +/-, ns.db.optionsWindow.folded) except
-- while searching: then every one is open, so all matches are found
local foldsOpen = false

-- Stacks controls top to bottom from (x, y), `width` wide.
-- side (settings pages): a column beside another, x and width as given, not
-- stacked into rows; y nil = under everything on the page so far. Make both
-- of a pair before filling either, so they start level.
local function Column(parent, x, y, width, side)
    width = width or 300
    -- (a new column ends the sections still open in the page's others, so a
    -- folded one hides only what was made in it)
    for _, c in ipairs(parent.bfiColumns or {}) do c:EndCard() end
    if y == nil then y = (parent.bfiLowest or 0) < 0 and parent.bfiLowest - 8 or 0 end
    -- col.y: where the next row goes. Setting it also keeps the page's lowest
    -- row (parent.bfiLowest), which sizes the page for scrolling.
    local yv = y
    local col = setmetatable({}, {
        __index = function(_, k) if k == "y" then return yv end end,
        __newindex = function(t, k, v)
            if k == "y" then
                yv = v
                if v < (parent.bfiLowest or 0) then parent.bfiLowest = v end
            else
                rawset(t, k, v)
            end
        end,
    })
    -- bigger text (the settings pages' own sizes) gets taller rows
    local he = parent.bfiSettingsPage and math.max(0, HeadExtra()) or 0
    local te = parent.bfiSettingsPage and math.max(0, TextExtra()) or 0

    -- Rows (settings pages), as in the game's Options: one column as wide as
    -- the page, each setting's label on the left and its control on the right,
    -- every control starting at the same place (ctrlX). A page's columns stack,
    -- each below the last; a page with bfiKeepColumns keeps them side by side.
    local rows = parent.bfiSettingsPage and not parent.bfiKeepColumns and not side
    if rows then
        x, width = 0, ROW_W
        if (parent.bfiLowest or 0) < 0 then yv = parent.bfiLowest - 8 end
    end
    local ctrlX = x + ROW_LABEL
    -- (a section's contents a step in from its heading)
    local secIn = parent.bfiSettingsPage and not parent.bfiKeepColumns and SEC_IN or 0
    x, width = x + secIn, width - secIn
    local baseX, baseW = x, width
    if parent.bfiSettingsPage then
        parent.bfiColumns = parent.bfiColumns or {}
        table.insert(parent.bfiColumns, col)
    end

    -- Settings that hang off the switch right above them (Requires) are
    -- indented, with a thin guide line down their left
    local runTop
    local function StartIndent()
        if runTop then return end
        runTop = col.y
        x, width = baseX + 16, baseW - 16
    end
    local function EndIndent(y)
        if not runTop then return end
        if runTop - y > 4 then
            local guide = parent:CreateTexture(nil, "ARTWORK")
            guide:SetColorTexture(1, 0.82, 0, 0.18)
            guide:SetPoint("TOPLEFT", baseX + 7, runTop - 3)
            guide:SetSize(1, runTop - y - 6)
        end
        x, width = baseX, baseW
        runTop = nil
    end
    -- where this column's controls start now (for pages placing their own widgets)
    function col:Left() return x end
    -- one step further in for what follows (Indent(true) ... Indent()), for a
    -- choice that belongs to the one above it; nests inside a Requires indent
    function col:Indent(on)
        local d = on and 16 or -16
        x, width = x + d, width - d
    end
    -- A section (settings pages) runs from its Header to the next one or the
    -- page's end. Folded, everything made in it is hidden once it ends, and
    -- the column goes on right under its heading. (Made, then hidden: pages
    -- that place widgets of their own need nothing special.)
    local section
    local function Kids() return select("#", parent:GetChildren()) end
    local function CloseSection()
        local s = section
        section = nil
        if not (s and s.folded) then return end
        local kids = { parent:GetChildren() }
        for i = s.kids + 1, #kids do kids[i]:Hide() end
        local regions = { parent:GetRegions() }
        for i = s.regions + 1, #regions do regions[i]:Hide() end
        yv = s.y
        parent.bfiLowest = math.min(s.lowest, s.y)
    end
    -- the end of a section (the next Header, or the page's end: BuildPage)
    function col:EndCard()
        EndIndent(self.y)
        CloseSection()
    end
    -- In rows, the label of a control that isn't a checkbox or slider: at the
    -- row's left, as wide as the label column, on the control (so it greys out
    -- with it), in the middle of a row h high. Returns it and the row's height,
    -- and a frame over it so hovering the label shows the control's Tip too.
    local function RowLabel(owner, label)
        local fs = owner:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        Ink(parent, fs)
        fs:SetWidth(ctrlX - x - 12)
        fs:SetJustifyH("LEFT")
        fs:SetText(label)
        local h = math.max(28, fs:GetStringHeight() + 12 + te)
        -- (lined up with the checkbox and slider labels: at x itself)
        fs:SetPoint("LEFT", parent, "TOPLEFT", x, col.y - h / 2)
        local hover = CreateFrame("Frame", nil, parent)
        hover:SetAllPoints(fs)
        hover:EnableMouse(true)
        return fs, h, hover
    end
    -- what the options search finds (see Search), and where it sits on the page
    local function Index(text, top, height)
        if not text or text == "" then return end
        parent.bfiSearch = parent.bfiSearch or {}
        local plain = (text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
        local e = { text = plain:lower(), x = x, y = top, w = width, h = height }
        table.insert(parent.bfiSearch, e)
        return e
    end
    local dep  -- (Requires) the switch the next controls depend on
    local adv  -- (Advanced) the next controls are fine-tuning
    -- the next controls are fine-tuning, left out unless advanced settings are
    -- shown; Advanced() with nothing ends it. (Settings pages only.)
    function col:Advanced(on) adv = on and parent.bfiSettingsPage and true or nil end
    -- leave this one out? It's counted (the page says so) and its setting still
    -- reset with the page; the next Tip has nothing to go on
    local function Skipped(group, key)
        if not adv or advancedShown then return false end
        parent.bfiSkipped = (parent.bfiSkipped or 0) + 1
        if key then
            parent.bfiKeys = parent.bfiKeys or {}
            table.insert(parent.bfiKeys, { group, key })
        end
        col.last, col.lastLabel, col.lastEntry, col.lastKey, col.lastHover = nil, nil, nil, nil, nil
        return true
    end
    -- A control just made: what the next Tip goes on, greyed while `dep` is off,
    -- and its setting kept for the page's reset button. hover: a frame over its
    -- label in a row (RowLabel), which shows the Tip too.
    local function Made(frame, label, entry, group, key, hover)
        col.last, col.lastLabel, col.lastEntry, col.lastHover = frame, label, entry, hover
        col.lastKey = key and ((group or "") .. "/" .. key) or nil  -- (Requires: the switch right above)
        if dep and frame then frame.bfiDep = dep end
        -- (what the settings walk reads off a row: its words and its setting. Lab/SettingsWalk.lua)
        if frame then
            frame.bfiWalk = frame.bfiWalk or {}
            frame.bfiWalk.label = frame.bfiWalk.label or label
            if key then frame.bfiWalk.key = (group and (group .. ".") or "") .. key end
        end
        if key and parent.bfiSettingsPage then
            parent.bfiKeys = parent.bfiKeys or {}
            table.insert(parent.bfiKeys, { group, key })
        end
    end
    -- the controls after this are greyed out while that setting is off;
    -- Requires() with nothing ends it
    -- (group may be a function instead: on while it returns true, no indent)
    function col:Requires(group, key)
        EndIndent(self.y)
        if type(group) == "function" then
            dep = group
            if key == true then StartIndent() end  -- (a switch of its own making right above)
        elseif key then
            local get = LayerSetting(group, key)
            dep = function() return get() and true or false end
            -- the switch is the control right above: what follows hangs under it
            if self.lastKey == (group or "") .. "/" .. key then StartIndent() end
        else
            dep = nil
        end
    end
    -- what the control just above does, on hover (why you'd want it, a
    -- sentence or two); how: the mouse and keys for it, a grey line under, as
    -- the game's own hints. The search finds both.
    function col:Tip(text, how)
        local f, label = self.last, self.lastLabel
        if not f then return end
        for _, on in ipairs({ f, self.lastHover }) do
            on:HookScript("OnEnter", function()
                GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
                GameTooltip:SetText(label or "", 1, 0.82, 0)
                if text ~= "" then GameTooltip:AddLine(text, 1, 1, 1, true) end
                if how then GameTooltip:AddLine(how, 0.6, 0.6, 0.6, true) end
                GameTooltip:Show()
            end)
            on:HookScript("OnLeave", function() GameTooltip:Hide() end)
        end
        if self.lastEntry then
            self.lastEntry.text = self.lastEntry.text .. "  " .. text:lower() .. (how and "  " .. how:lower() or "")
        end
    end
    -- a section title (icon: its toggle button's, ns.ToggleIcon, in front of
    -- it). On the settings pages: the gold +/- that folds the section away,
    -- the title in white (gold under the mouse; click it to fold too), and a
    -- faint line under it. Elsewhere: a gold rule under the title.
    function col:Header(text, icon)
        if adv and not advancedShown then return end  -- (a whole fine-tuning section)
        self:EndCard()
        if parent.bfiSettingsPage then
            self.y = self.y - (self.y < -1 and 12 or 2)
            local hx = baseX - secIn  -- (the heading starts where the column does)
            local key = (parent.bfiKey or "") .. "/" .. text
            local folded = not foldsOpen and SectionFolded(key)
            local function Toggle() if ns.ToggleOptionSection then ns.ToggleOptionSection(key) end end
            local h = 22 + he
            local b = CreateFrame("Button", nil, parent)
            b:SetPoint("TOPLEFT", hx, self.y + 2)
            b:SetSize(baseW + secIn, h)
            local fold = FoldButton(b, function() return folded end, Toggle)
            fold:SetPoint("LEFT", -3, 0)
            local fs = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            fs:SetPoint("LEFT", icon and 38 or 18, 0)
            fs:SetText(text)
            Ink(parent, fs, INK_HEAD, true)
            if icon then
                local tex = b:CreateTexture(nil, "OVERLAY")
                tex:SetSize(16, 16)
                tex:SetPoint("LEFT", 18, 0)
                if not ns.SetIconArt(b, tex, icon) and icon:find("\\Icons\\", 1, true) then
                    tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)  -- (a spell or item icon: without its frame)
                end
            end
            b:SetScript("OnClick", Toggle)
            b.bfiWalk = { kind = "fold", label = text, fold = key }   -- (the settings walk)
            b:SetScript("OnEnter", function() fs:SetTextColor(1, 0.82, 0) end)
            b:SetScript("OnLeave", function() fs:SetTextColor(INK_HEAD[1], INK_HEAD[2], INK_HEAD[3]) end)
            Index(text, self.y, h)
            parent.bfiHeads = parent.bfiHeads or {}   -- (the scroll bar's marks: BuildPage)
            table.insert(parent.bfiHeads, { key = key, text = text, y = self.y })
            local line = parent:CreateTexture(nil, "ARTWORK")
            line:SetPoint("TOPLEFT", hx + 18, self.y - h + 1)
            line:SetSize(baseW + secIn - 18, 1)
            line:SetColorTexture(1, 1, 1, 1)
            if not pcall(line.SetGradient, line, "HORIZONTAL",
                         CreateColor(1, 1, 1, 0.22), CreateColor(1, 1, 1, 0)) then
                line:SetColorTexture(1, 1, 1, 0.12)  -- (older SetGradient signature)
            end
            self.y = self.y - h - 4
            parent.bfiSection = key
            parent.bfiSections = parent.bfiSections or {}  -- (the page title's +/-)
            table.insert(parent.bfiSections, key)
            section = { folded = folded, kids = Kids(), regions = parent:GetNumRegions(),
                        lowest = math.min(parent.bfiLowest or 0, self.y), y = self.y }
            return
        end
        self.y = self.y - 6
        Index(text, self.y, 18)
        local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("TOPLEFT", x + (icon and 20 or 0), self.y)
        fs:SetText(text)
        if icon then
            local tex = parent:CreateTexture(nil, "OVERLAY")
            tex:SetSize(16, 16)
            tex:SetPoint("RIGHT", fs, "LEFT", -4, 0)
            if not ns.SetIconArt(parent, tex, icon) and icon:find("\\Icons\\", 1, true) then
                tex:SetTexCoord(0.08, 0.92, 0.08, 0.92)  -- (a spell or item icon: without its frame)
            end
        end
        local rule = parent:CreateTexture(nil, "ARTWORK")
        rule:SetColorTexture(1, 0.82, 0, 0.25)
        rule:SetPoint("TOPLEFT", x, self.y - 16 - he)
        rule:SetSize(width - 10, 1)
        self.y = self.y - 22 - he
    end
    -- A checklist in columns (settings pages): Grid(n) ... Grid(). Each
    -- SubHeader inside starts the next of n columns, level with the first
    -- (a further n: a new band under them); the checkboxes in it go box first,
    -- label after, not in rows. Grid() goes on under the longest column.
    local grid
    function col:Grid(n)
        if n then
            grid = { n = n, top = self.y, low = self.y, i = 0, x = x, w = width, rows = rows }
            rows = false
            return
        end
        if not grid then return end
        grid.low = math.min(grid.low, self.y)
        x, width, rows = grid.x, grid.w, grid.rows
        self.y = grid.low - 4
        grid = nil
    end
    -- a small heading inside a section, for a list in parts (no rule)
    function col:SubHeader(text)
        if adv and not advancedShown then return end
        if grid then
            grid.low = math.min(grid.low, self.y)
            grid.i = grid.i + 1
            local at = (grid.i - 1) % grid.n
            if at == 0 and grid.i > 1 then grid.top = grid.low - 6 end
            local cw = grid.w / grid.n
            x, width = grid.x + at * cw, cw - 8
            self.y = grid.top
        end
        self.y = self.y - 4
        Index(text, self.y, 16)
        local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        fs:SetPoint("TOPLEFT", x + 2, self.y)
        fs:SetText(text:upper())
        Ink(parent, fs, INK_SOFT)
        self.y = self.y - 16 - te
    end
    -- (a wrapped label takes the rows it needs)
    local function Step(c, base)
        local h = c.text and c.text:GetStringHeight() or 0
        return math.max(base, h + 10)
    end
    -- A row's height for a label (rows: 28 at least, more for a wrapped one)
    local function RowHeight(fs, base)
        return math.max(base or 28, (fs and fs:GetStringHeight() or 0) + 12 + te)
    end
    -- a slider in a row: its label on the left, < bar > value from ctrlX
    local function RowSlider(s)
        local h = RowHeight(s.text)
        s:SetPoint("LEFT", parent, "TOPLEFT", ctrlX + 13, col.y - h / 2)
        local hover = CreateFrame("Frame", nil, parent)
        hover:SetAllPoints(s.text)
        hover:EnableMouse(true)
        return h, hover
    end
    function col:Slider(label, minV, maxV, step, group, key, fmt, zeroText)
        if Skipped(group, key) then return end
        -- every opacity (0 to 1) reads as a percentage
        if not fmt and maxV == 1 and label:lower():find("opacity", 1, true) then
            fmt = function(v) return string.format("%d%%", v * 100 + 0.5) end
        end
        -- and every size (a layer's scale) as times its usual, as the others show it
        if not fmt and (key == "scale" or key == "objectScale") then fmt = "%.2fx" end
        local get, set = Setting(group, key)
        -- (a layer's size: in town or city view with a size of its own there, it's that one the slider
        -- shows and moves. A slider that did nothing in Darnassus read as broken, the user)
        if key == "scale" and ns.TownPinSize and not (ns.PIN_NOT_IN_TOWN and ns.PIN_NOT_IN_TOWN[group]) then
            local get0, set0 = get, set
            local function View()
                local v = (ns.InCityView and ns.InCityView() and "cityView") or (ns.InTownView and ns.InTownView() and "townView")
                return v and ns.db[v].sizes and ns.db[v].sizes[group] and v or nil
            end
            get = function()
                local v = View()
                if v then return ns.db[v].sizes[group] end   -- (the place's own slider comes on top: ns.TownPinSize)
                return get0()
            end
            set = function(value)
                local v = View()
                if v then
                    ns.db[v].sizes[group] = value
                    ns.OnSettingChanged(v, "sizes")
                else
                    set0(value)
                end
            end
        end
        if rows then
            local s = CreateSlider(parent, 170, label, minV, maxV, step, get, set, fmt, zeroText, ctrlX - x)
            local h, hover = RowSlider(s)
            Mark(parent, group, key, x, self.y, width, h)
            Made(s, label, Index(label, self.y, h), group, key, hover)
            self.y = self.y - h
            return
        end
        local s = CreateSlider(parent, width - 30, label, minV, maxV, step, get, set, fmt, zeroText)
        s:SetPoint("TOPLEFT", x + 4, self.y - 16 - te)
        Mark(parent, group, key, x, self.y, width, 40 + te)
        Made(s, label, Index(label, self.y, 40 + te), group, key)
        self.y = self.y - 42 - te
    end
    -- a slider with its own get/set, for values that aren't a plain setting
    function col:SliderWith(label, minV, maxV, step, get, set, fmt, zeroText)
        if Skipped() then return end
        if rows then
            local s = CreateSlider(parent, 170, label, minV, maxV, step, get, set, fmt, zeroText, ctrlX - x)
            local h, hover = RowSlider(s)
            Made(s, label, Index(label, self.y, h), nil, nil, hover)
            self.y = self.y - h
            return
        end
        local s = CreateSlider(parent, width - 30, label, minV, maxV, step, get, set, fmt, zeroText)
        s:SetPoint("TOPLEFT", x + 4, self.y - 16 - te)
        Made(s, label, Index(label, self.y, 40 + te))
        self.y = self.y - 42 - te
    end
    -- Stops along one track: stops = { { key, name }, ... }, each a setting in
    -- `group`, in order and at least a step apart. The bar between them is
    -- coloured by what happens there: colours has one more than the stops
    -- (before the first, between each two, after the last). ticks = { { value,
    -- text }, ... } under it. Pressing the track brings the nearest stop there,
    -- and it follows the mouse while the button is held.
    function col:Stops(label, group, stops, minV, maxV, step, colours, ticks, fmt)
        if Skipped(group, stops[1][1]) then
            -- (the others reset with the page too)
            for i = 2, #stops do table.insert(parent.bfiKeys, { group, stops[i][1] }) end
            return
        end
        local tw = rows and 290 or width - 20
        local top = rows and 0 or 16 + te  -- (not rows: the label above)
        local h = top + 52 + te
        local PAD = 6
        local barY = -(top + 26)  -- (the bar's middle; the stops' names above it)
        local f = CreateFrame("Frame", nil, parent)
        f:SetSize(tw, h)
        f:SetPoint("TOPLEFT", parent, "TOPLEFT", rows and ctrlX or x + 4, self.y)
        f:EnableMouse(true)
        f.bfiWalk = { kind = "slider" }   -- (the settings walk: stops along a track read as a slider)
        local hover
        if rows then
            local fs, _, hv = RowLabel(f, label)
            fs:ClearAllPoints()
            fs:SetPoint("LEFT", parent, "TOPLEFT", x, self.y + barY)
            hover = hv
        else
            local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            Ink(parent, fs)
            fs:SetPoint("TOPLEFT", 0, 0)
            fs:SetText(label)
        end
        local function X(v) return PAD + (v - minV) / (maxV - minV) * (tw - 2 * PAD) end

        local edge = f:CreateTexture(nil, "BACKGROUND")
        edge:SetColorTexture(0, 0, 0, 0.8)
        edge:SetPoint("LEFT", f, "TOPLEFT", PAD - 1, barY)
        edge:SetSize(tw - 2 * PAD + 2, 10)
        local segs = {}
        for i, c in ipairs(colours) do
            local t = f:CreateTexture(nil, "BORDER")
            t:SetColorTexture(c[1], c[2], c[3], 1)
            t:SetHeight(8)
            segs[i] = t
        end
        for _, tk in ipairs(ticks or {}) do
            local line = f:CreateTexture(nil, "ARTWORK")
            line:SetColorTexture(1, 1, 1, 0.35)
            line:SetSize(1, 16)
            line:SetPoint("CENTER", f, "TOPLEFT", X(tk[1]), barY)
            local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            Ink(parent, fs, INK_SOFT)
            fs:SetPoint("TOP", f, "TOPLEFT", X(tk[1]), barY - 11)
            fs:SetText(tk[2])
        end
        local gets, sets, knobs, names = {}, {}, {}, {}
        for i, s in ipairs(stops) do
            gets[i], sets[i] = Setting(group, s[1])
            local k = f:CreateTexture(nil, "OVERLAY")
            k:SetColorTexture(0.1, 0.07, 0.03, 1)
            k:SetSize(12, 20)
            local fill = f:CreateTexture(nil, "OVERLAY", nil, 1)
            fill:SetColorTexture(1, 0.82, 0, 1)
            fill:SetPoint("TOPLEFT", k, 2, -2)
            fill:SetPoint("BOTTOMRIGHT", k, -2, 2)
            knobs[i] = k
            names[i] = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            Ink(parent, names[i], INK_HEAD)
        end

        local n = #stops
        local function Value(i) return gets[i]() or minV end
        local function Layout()
            for i = 1, n + 1 do
                local left = i == 1 and PAD or X(Value(i - 1))
                local right = i <= n and X(Value(i)) or tw - PAD
                local t = segs[i]
                t:ClearAllPoints()
                t:SetPoint("LEFT", f, "TOPLEFT", left, barY)
                t:SetWidth(math.max(1, right - left))
                t:SetShown(right - left >= 0.5)
            end
            for i = 1, n do
                knobs[i]:ClearAllPoints()
                knobs[i]:SetPoint("CENTER", f, "TOPLEFT", X(Value(i)), barY)
                names[i]:SetText(stops[i][2] .. " " .. fmt(Value(i)))
            end
            -- each name over its stop, pushed apart where stops sit close, and
            -- kept over the track
            local at, w = {}, {}
            for i = 1, n do w[i] = names[i]:GetStringWidth() end
            for i = 1, n do
                local lo = i == 1 and w[i] / 2 or at[i - 1] + (w[i - 1] + w[i]) / 2 + 6
                at[i] = math.max(X(Value(i)), lo)
            end
            for i = n, 1, -1 do
                local hi = i == n and tw - w[i] / 2 or at[i + 1] - (w[i + 1] + w[i]) / 2 - 6
                at[i] = math.min(at[i], hi)
            end
            for i = 1, n do
                names[i]:ClearAllPoints()
                names[i]:SetPoint("BOTTOM", f, "TOPLEFT", at[i], barY + 12)
            end
        end

        local function CursorValue()
            local cx = GetCursorPosition() / f:GetEffectiveScale()
            return minV + (cx - f:GetLeft() - PAD) / (tw - 2 * PAD) * (maxV - minV)
        end
        local function Move(i, v)
            local lo = i > 1 and Value(i - 1) + step or minV
            local hi = i < n and Value(i + 1) - step or maxV
            v = math.floor(math.max(lo, math.min(hi, v)) / step + 0.5) * step
            if math.abs(v - Value(i)) > step / 4 then
                sets[i](v)
                Layout()
            end
        end
        local function Stop() f:SetScript("OnUpdate", nil) end
        f:SetScript("OnMouseDown", function(_, button)
            if button ~= "LeftButton" then return end
            local v, best, bd = CursorValue()
            for i = 1, n do
                -- (the nearest; of two as near, the one the mouse is past)
                local d = math.abs(Value(i) - v)
                if not best or d < bd or (d == bd and v > Value(i)) then best, bd = i, d end
            end
            Move(best, v)
            f:SetScript("OnUpdate", function()
                if not IsMouseButtonDown("LeftButton") then Stop() return end
                Move(best, CursorValue())
            end)
        end)
        f:SetScript("OnMouseUp", Stop)
        f:HookScript("OnHide", Stop)
        f.Refresh = Layout
        controls[#controls + 1] = f

        local text = label
        for _, s in ipairs(stops) do
            Mark(parent, group, s[1], x, self.y, width, h)
            text = text .. "  " .. s[2]
        end
        Made(f, label, Index(text, self.y, h), group, stops[1][1], hover)
        if parent.bfiSettingsPage then
            for i = 2, n do table.insert(parent.bfiKeys, { group, stops[i][1] }) end
        end
        self.y = self.y - h
        Layout()
    end
    -- a checkbox in a row: label on the left, the box at ctrlX, both in the
    -- row's middle; or (not rows) the box at the left, its label after it
    local function PlaceCheck(c, compact)
        if rows then
            local h = RowHeight(c.text, compact and 22 or 28)
            c:SetPoint("LEFT", parent, "TOPLEFT", ctrlX, col.y - h / 2)
            return h
        end
        c:SetPoint("TOPLEFT", x, col.y)
        return Step(c, compact and 20 or 25)
    end
    function col:Check(label, group, key, invert, icon)
        if Skipped(group, key) then return end
        local get, set = LayerSetting(group, key)
        local c = CreateCheck(parent, label, get, set, invert, width, icon, rows and ctrlX - x)
        if grid then c:SetSize(20, 20) end  -- (in a checklist: as small as its neighbours)
        local h = PlaceCheck(c, grid ~= nil)
        Mark(parent, group, key, x, self.y, width, h)
        Made(c, label, Index(label, self.y, h), group, key)
        self.y = self.y - h
    end
    -- a checkbox with its own get/set, for values that aren't a plain setting
    -- compact: a smaller box and tighter rows (long lists); icon: see CreateCheck
    -- marks: { { group, key }, ... }: the settings this row stands for, so "its settings" from a map button
    -- (ns.ShowOption) lands on it
    function col:CheckWith(label, get, set, compact, icon, marks)
        if Skipped() then return end
        local c = CreateCheck(parent, label, get, set, nil, width, icon, rows and ctrlX - x)
        if compact then c:SetSize(20, 20) end
        local h = PlaceCheck(c, compact)
        for _, m in ipairs(marks or {}) do Mark(parent, m[1], m[2], x, self.y, width, h) end
        Made(c, label, Index(label, self.y, h))
        self.y = self.y - h
    end
    -- a feature on the Overview page: { name, what it does, where it comes from,
    -- group, key, its page, the addon it needs }. Its switch, the line saying
    -- what it does, its source, and > to its page.
    function col:Feature(f)
        local present = not f[7] or ns.AddonPresent(f[7])
        local get, set = LayerSetting(f[4], f[5])
        if f.get then get, set = f.get, f.set end
        -- (its map button's icon, where it has one: "We should use icons where we have and it fits, it reads
        -- easier", the user 2026-11-15)
        local c = CreateCheck(parent, f[1], get, set, nil, width - 120, f.icon or (ns.LayerIcon and ns.LayerIcon(f[4], f[5])))
        if f.iconSize and c.iconTex then c.iconTex:SetSize(f.iconSize, f.iconSize) end
        c:SetPoint("TOPLEFT", x, self.y)
        local desc = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(parent, desc, INK_SOFT)
        desc:SetPoint("TOPLEFT", c.text, "BOTTOMLEFT", 0, -2)
        desc:SetWidth(width - 120)
        desc:SetJustifyH("LEFT")
        desc:SetText(f[2])
        local tag = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(parent, tag, INK_SOFT)
        tag:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width - 42, self.y - 6)
        -- (only where it comes from elsewhere: "built in" on most rows was noise)
        local source = f[3] ~= "built in" and f[3] or ""
        tag:SetText(present and source or ("|cffff6a4dneeds " .. f[7] .. "|r"))
        local go = RedButton(parent)
        go:SetSize(26, 20)
        go:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width - 12, self.y - 2)
        go:SetText(">")
        go:SetScript("OnClick", function() ns.OpenOptionAt(f[6], f[4], f[5]) end)
        go.bfiWalk = { kind = "nav", label = "> " .. f[1], jump = { f[6], f[4], f[5] } }   -- (the settings walk)
        -- hovering it: a tooltip, and the page it opens lights up in the list
        go:SetScript("OnEnter", function()
            GameTooltip:SetOwner(go, "ANCHOR_RIGHT")
            GameTooltip:SetText("More settings")
            GameTooltip:Show()
            ns.GlowNavPage(f[6], true)
        end)
        go:SetScript("OnLeave", function()
            GameTooltip:Hide()
            ns.GlowNavPage(f[6], false)
        end)
        if not present then c.bfiDep = function() return false end end  -- (greyed: see RefreshControls)
        local h = math.max(32, 20 + desc:GetStringHeight() + 8)
        Made(c, f[1], Index(f[1] .. "  " .. f[2], self.y, h), f[4], f[5])
        self.y = self.y - h
    end
    -- one of several values, as checkboxes that behave like radio buttons:
    -- choices = { { value, label }, ... }
    function col:Radio(group, key, choices)
        if Skipped(group, key) then return end
        for _, ch in ipairs(choices) do
            local value = ch[1]
            local c
            c = CreateCheck(parent, ch[2],
                function() return ns.db[group][key] == value end,
                function(v)
                    if v then
                        ns.db[group][key] = value
                        ns.OnSettingChanged(group, key)
                    end
                    ns.RefreshControls()  -- unticks the others; re-ticks this one if clicked off
                end, nil, width, nil, rows and ctrlX - x)
            c.bfiWalk = { key = group .. "." .. key }   -- (the settings walk: which setting this choice sets)
            local h = PlaceCheck(c)
            Made(c, ch[2], Index(ch[2], self.y, h))
            self.y = self.y - h
            if ch[3] then self:Note(ch[3], nil, nil, nil, 24) end  -- (what the option means)
        end
        Made(self.last, self.lastLabel, self.lastEntry, group, key)  -- (kept once for the reset)
    end
    function col:Cycle(label, get, set)
        local r = CreateCycle(parent, width - 10, label, get, set)
        r:SetPoint("TOPLEFT", x + 4, self.y)
        Index(label, self.y, 24 + te)
        self.y = self.y - 24 - te
    end
    -- one of several values, from a dropdown. choices = { { value, label }, ... }
    -- (or a function returning that); get/set: optional, else the setting
    function col:Choice(label, group, key, choices, get, set)
        if Skipped(group, key) then return end
        if not get then get, set = Setting(group, key) end
        if rows then
            local box = CreateDropdown(parent, 220, get, set, choices)
            local _, h, hover = RowLabel(box, label)
            box:SetPoint("LEFT", parent, "TOPLEFT", ctrlX, self.y - h / 2)
            if group and key then Mark(parent, group, key, x, self.y, width, h) end
            Made(box, label, Index(label, self.y, h), group, key, hover)
            self.y = self.y - h
            return
        end
        if group and key then Mark(parent, group, key, x, self.y, width, 26) end
        local box = CreateDropdown(parent, 160, get, set, choices)
        box:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width - 12, self.y)
        -- (the label belongs to the box, so it greys out with it)
        local text = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(parent, text)
        text:SetPoint("TOPLEFT", parent, "TOPLEFT", x + 4, self.y - 5)
        text:SetText(label)
        Made(box, label, Index(label, self.y, 26 + te), group, key)  -- (a reset skips what has no default)
        self.y = self.y - 28 - te
    end
    -- A text part (Quest log text) in one row: its font, its size and an
    -- outline box. Settings <group>.<prefix>Font / Size / Outline; the outline
    -- box also greys out while outlineOk() is false.
    function col:TextPart(label, group, prefix, outlineOk)
        local fk, sk, ok = prefix .. "Font", prefix .. "Size", prefix .. "Outline"
        if Skipped(group, fk) then
            table.insert(parent.bfiKeys, { group, sk })
            table.insert(parent.bfiKeys, { group, ok })
            return
        end
        local fget, fset = Setting(group, fk)
        local font = CreateDropdown(parent, 150, fget, fset, ns.FontChoices)
        local _, h, hover = RowLabel(font, label)
        font:SetPoint("LEFT", parent, "TOPLEFT", ctrlX, self.y - h / 2)
        local sget, sset = Setting(group, sk)
        local size = CreateDropdown(parent, 56, sget, sset, TEXT_SIZES)
        size:SetPoint("LEFT", font, "RIGHT", 6, 0)
        local oget, oset = Setting(group, ok)
        local out = CreateCheck(parent, "Outline", oget, oset)
        out:SetPoint("LEFT", size, "RIGHT", 8, 0)
        Mark(parent, group, fk, x, self.y, width, h)
        Made(font, label, Index(label, self.y, h), group, fk, hover)
        table.insert(parent.bfiKeys, { group, sk })
        table.insert(parent.bfiKeys, { group, ok })
        local d = dep
        size.bfiDep = d
        out.bfiDep = (d or outlineOk) and function()
            return (not d or d()) and (not outlineOk or outlineOk())
        end or nil
        self.y = self.y - h
    end
    -- a line of text that keeps itself up to date: fn() returns it
    function col:Live(fn)
        local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", x + 4, self.y - 2)
        fs:SetWidth(width - 14)
        fs:SetJustifyH("LEFT")
        Ink(parent, fs, INK_HEAD)
        local holder = CreateFrame("Frame", nil, parent)
        local t = 0
        holder:SetScript("OnUpdate", function(_, dt)
            t = t + dt
            if t < 0.5 then return end
            t = 0
            fs:SetText(fn() or "")
        end)
        fs:SetText(fn() or "")
        self.y = self.y - 20 - te
    end
    -- A box of what's true right now: rows of { label, value }, each text or a function, the
    -- values in gold, kept up to date as Live's. title, note: soft text above and below them.
    function col:StatusBox(title, rows, note)
        local LABEL_W = 150
        local inner = width - 14
        local box = CreateFrame("Frame", nil, parent)
        box:SetPoint("TOPLEFT", x + 4, self.y - 2)
        box:SetWidth(inner)
        local bg = box:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0, 0, 0, 0.35)
        for i, side in ipairs({ { "TOPLEFT", "TOPRIGHT" }, { "BOTTOMLEFT", "BOTTOMRIGHT" },
                                { "TOPLEFT", "BOTTOMLEFT" }, { "TOPRIGHT", "BOTTOMRIGHT" } }) do
            local edge = box:CreateTexture(nil, "BORDER")
            edge:SetColorTexture(0.36, 0.29, 0.18, 0.8)
            edge:SetPoint(side[1])
            edge:SetPoint(side[2])
            if i <= 2 then edge:SetHeight(1) else edge:SetWidth(1) end
        end
        local y = -6
        local function Text(of) return type(of) == "function" and of() or of or "" end
        local function Line(text, colour, left, w)
            local fs = box:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            fs:SetPoint("TOPLEFT", left, y)
            fs:SetWidth(w)
            fs:SetJustifyH("LEFT")
            Ink(parent, fs, colour)
            fs:SetText(text)
            return fs
        end
        if title then
            Line(title, INK_SOFT, 8, inner - 16)
            y = y - 20
        end
        local live = {}
        for _, row in ipairs(rows) do
            live[#live + 1] = { Line(Text(row[1]), INK_SOFT, 8, LABEL_W), row[1] }
            live[#live + 1] = { Line(Text(row[2]), INK, 8 + LABEL_W, inner - LABEL_W - 16), row[2] }
            y = y - 20
        end
        if note then
            local fs = Line(note, INK_SOFT, 8, inner - 16)
            y = y - fs:GetStringHeight() - 4
        end
        box:SetHeight(4 - y)
        local t = 0
        box:SetScript("OnUpdate", function(_, dt)
            t = t + dt
            if t < 0.5 then return end
            t = 0
            for _, l in ipairs(live) do l[1]:SetText(Text(l[2])) end
        end)
        Index(title or "Showing now", self.y, 8 - y)
        self.y = self.y + y - 14
    end
    -- a colour, stored as { r, g, b }: a swatch to click, then the game's picker
    function col:Color(label, group, key)
        if Skipped(group, key) then return end
        local get, set = Setting(group, key)
        local sw = CreateFrame("Button", nil, parent, "BackdropTemplate")
        sw:SetSize(rows and 26 or 22, rows and 20 or 18)
        sw:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 8 })
        sw:SetBackdropBorderColor(0.6, 0.6, 0.6)
        local fill = sw:CreateTexture(nil, "ARTWORK")
        fill:SetPoint("TOPLEFT", 3, -3)
        fill:SetPoint("BOTTOMRIGHT", -3, 3)
        sw:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
        local h, hover = 24 + te, nil
        if rows then
            local _, rh, rhover = RowLabel(sw, label)
            h, hover = rh, rhover
            sw:SetPoint("LEFT", parent, "TOPLEFT", ctrlX, self.y - h / 2)
        else
            sw:SetPoint("TOPLEFT", x + 4, self.y - 3)
            local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
            Ink(parent, text)
            text:SetPoint("LEFT", sw, "RIGHT", 6, 0)
            text:SetText(label)
        end
        sw.Refresh = function()
            local c = get() or { 1, 1, 1 }
            fill:SetColorTexture(c[1], c[2], c[3])
        end
        sw:SetScript("OnClick", function()
            local c = get() or { 1, 1, 1 }
            OpenColorPicker(c[1], c[2], c[3], function(r, g, b)
                set({ r, g, b })
                sw.Refresh()
            end)
        end)
        controls[#controls + 1] = sw
        Mark(parent, group, key, x, self.y, width, h)
        Made(sw, label, Index(label, self.y, h), group, key, hover)
        self.y = self.y - (rows and h or 26 + te)
    end
    -- a key binding row: what it does, and the key (see CreateKeyButton)
    function col:KeyBind(label, command)
        local b = CreateKeyButton(parent, command)
        b.bfiWalk = { kind = "other", label = label, keybind = true }   -- (the settings walk never clicks these)
        if rows then
            local _, h = RowLabel(b, label)
            b:SetPoint("LEFT", parent, "TOPLEFT", ctrlX, self.y - h / 2)
            Index(label, self.y, h)
            self.y = self.y - h
            return
        end
        local text = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(parent, text)
        text:SetPoint("TOPLEFT", x + 4, self.y - 5)
        text:SetWidth(width - 150)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
        text:SetText(label)
        b:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width - 12, self.y)
        Index(label, self.y, 24 + te)
        self.y = self.y - 26 - te
    end
    function col:Button(label, onClick)
        if Skipped() then return end
        local b = RedButton(parent)
        b:SetPoint("TOPLEFT", x + 4, self.y - 2)
        b:SetText(label)
        -- as wide as its words (with room for the button's ends), within the column
        local fs = b:GetFontString()
        local w = fs and (fs:GetStringWidth() + 28) or 180
        b:SetSize(math.max(120, math.min(w, width - 20)), 22)
        b:SetScript("OnClick", onClick)
        Made(b, label, Index(label, self.y, 28))  -- (a Tip after it goes on it)
        self.y = self.y - 30
    end
    -- A list to put in order, in a sunk frame: drag a row to move it, or click
    -- the arrows that show on it while the mouse is there. items[id] =
    -- { label, icon }; get() the ids in order, set(ids) a new order; on(id)
    -- false greys a row (it keeps its place). group/key: for the page's reset.
    function col:OrderList(label, items, get, set, on, group, key)
        if Skipped(group, key) then return end
        local ROW = 20 + te
        local count = #get()
        local box = CreateFrame("Frame", nil, parent, "BackdropTemplate")
        box:SetPoint("TOPLEFT", x + 2, self.y - 2)
        box:SetSize(width - 14, count * ROW + 8)
        box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
                          edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                          insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        box:SetBackdropColor(0, 0, 0, 0.35)
        box:SetBackdropBorderColor(0.45, 0.45, 0.45, 0.8)
        local rows, dragId = {}, nil
        local function Move(id, to)
            local order = get()
            for i, v in ipairs(order) do
                if v == id then table.remove(order, i) break end
            end
            table.insert(order, math.max(1, math.min(to, #order + 1)), id)
            set(order)
            box.Refresh()
        end
        box.Refresh = function()
            local order = get()
            for i, row in ipairs(rows) do
                local id = order[i]
                local it = id and items[id]
                row.id = id
                row:SetShown(it ~= nil)
                if it then
                    row.text:SetText(it[1])
                    if row.iconPath ~= it[2] then
                        row.iconPath = it[2]
                        if not ns.SetIconArt(row, row.icon, it[2]) and it[2]:find("\\Icons\\", 1, true) then
                            row.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
                        end
                    end
                    local lit = not on or on(id)
                    row.icon:SetDesaturated(not lit)
                    row.icon:SetAlpha(lit and 1 or 0.5)
                    row.text:SetAlpha(lit and 1 or 0.5)
                    row.lit:SetShown(id == dragId)
                    row.up:SetEnabled(i > 1)
                    row.down:SetEnabled(i < #order)
                end
            end
        end
        -- while dragging: the row under the cursor takes the dragged one's place
        local function Follow()
            local _, cy = GetCursorPosition()
            cy = cy / box:GetEffectiveScale()
            for i, row in ipairs(rows) do
                if row:IsShown() and cy <= row:GetTop() and cy > row:GetBottom() then
                    if row.id ~= dragId then Move(dragId, i) end
                    return
                end
            end
        end
        local function Arrows(row)
            local show = row:IsMouseOver() and not dragId
            row.up:SetShown(show)
            row.down:SetShown(show)
        end
        for i = 1, count do
            local row = CreateFrame("Button", nil, box)
            row:SetPoint("TOPLEFT", 4, -4 - (i - 1) * ROW)
            row:SetPoint("RIGHT", box, "RIGHT", -4, 0)
            row:SetHeight(ROW)
            row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            row.lit = row:CreateTexture(nil, "BACKGROUND")
            row.lit:SetAllPoints()
            row.lit:SetColorTexture(1, 0.82, 0, 0.3)
            row.lit:Hide()
            row.icon = row:CreateTexture(nil, "ARTWORK")
            row.icon:SetSize(ROW - 4, ROW - 4)
            row.icon:SetPoint("LEFT", 4, 0)
            row.text = row:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            Ink(parent, row.text)
            row.text:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
            row.text:SetPoint("RIGHT", row, "RIGHT", -40, 0)
            row.text:SetJustifyH("LEFT")
            row.text:SetWordWrap(false)
            for _, dir in ipairs({ "up", "down" }) do
                local a = CreateFrame("Button", nil, row)
                a:SetSize(16, 16)
                local art = dir == "up" and "Interface\\ChatFrame\\UI-ChatIcon-ScrollUp-" or "Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-"
                a:SetNormalTexture(art .. "Up")
                a:SetPushedTexture(art .. "Down")
                a:SetDisabledTexture(art .. "Disabled")
                a:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
                a:SetPoint("RIGHT", row, "RIGHT", dir == "up" and -18 or -2, 0)
                a:SetScript("OnClick", function()
                    local id = row.id
                    Move(id, i + (dir == "up" and -1 or 1))
                    -- (the arrows stay under the mouse: on the row it moved to)
                    for _, r in ipairs(rows) do Arrows(r) end
                end)
                a:SetScript("OnLeave", function() Arrows(row) end)
                a:Hide()
                row[dir] = a
            end
            row:RegisterForDrag("LeftButton")
            row:SetScript("OnDragStart", function()
                dragId = row.id
                Arrows(row)
                box:SetScript("OnUpdate", Follow)
                box.Refresh()
            end)
            row:SetScript("OnDragStop", function()
                dragId = nil
                box:SetScript("OnUpdate", nil)
                box.Refresh()
                for _, r in ipairs(rows) do Arrows(r) end
            end)
            row:SetScript("OnEnter", function() Arrows(row) end)
            row:SetScript("OnLeave", function() Arrows(row) end)
            rows[i] = row
        end
        controls[#controls + 1] = box
        box.Refresh()
        local h = count * ROW + 12
        Mark(parent, group, key, x, self.y, width, h)
        Made(box, label, Index(label, self.y, h), group, key)
        self.y = self.y - h
    end
    -- a wrapped line of small text (warnings, hints)
    function col:Note(text, r, g, b, indent)
        if adv and not advancedShown then return end  -- (not counted: not a setting)
        local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("TOPLEFT", x + 4 + (indent or 0), self.y - 2)
        fs:SetWidth(width - 14 - (indent or 0))
        fs:SetJustifyH("LEFT")
        fs:SetTextColor(r or 0.75, g or 0.75, b or 0.75)
        if not r then Ink(parent, fs, INK_SOFT) end  -- (warnings keep their colour)
        fs:SetText(text)
        Index(text, self.y, fs:GetStringHeight() + 6)
        self.y = self.y - fs:GetStringHeight() - 8
    end
    -- a note that stands out: gold and a size up from the small grey notes
    function col:Strong(text)
        local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        fs:SetPoint("TOPLEFT", x + 4, self.y - 2)
        fs:SetWidth(width - 14)
        fs:SetJustifyH("LEFT")
        Ink(parent, fs)
        fs:SetText(text)
        Index(text, self.y, fs:GetStringHeight() + 6)
        self.y = self.y - fs:GetStringHeight() - 8
    end
    return col
end

-- Which addon a feature reads from, and whether it's here
local ADDON_PRESENT = {
    QuestieDB = function() return ns.QDB and ns.QDB() ~= nil end,
    RareScanner = function() return RareScannerDataProviderMixin ~= nil end,
    GatherMate2 = function() return _G.GatherMate2 ~= nil end,
    TomTom = function() return TomTom ~= nil end,
    Questie = function() return ns.QuestieArt and ns.QuestieArt() end,
}
function ns.AddonPresent(name)
    local f = ADDON_PRESENT[name]
    return not f or f()
end

-- A section heading for something another addon provides: "Name (QuestieDB)",
-- plus a warning when that addon isn't installed
local function Needs(title, addon)
    if not title:find(addon, 1, true) then title = title .. " (" .. addon .. ")" end
    if ns.AddonPresent(addon) then return title end
    return title .. "  |cffff6a4dneeds " .. addon .. "|r"
end

-- The map border's and the header's looks, for Start here and Header & borders
local BORDER_STYLES = {
    { "game", "The game's own" }, { "dialog", "Classic dialog" }, { "gold", "Gold" },
    { "tooltip", "Tooltip" }, { "wood", "Wood" }, { "line", "Thin line" }, { "none", "None" },
}
-- Wood and Gold are trimmed from every border list (the user, 2026-11-15: "Gold is just classic dialog with
-- a tint"). Gold is still drawn for a player who has it saved, and listed for that player alone, so their
-- box is not blank. Wood is gone for everyone: saved ones become Classic dialog (ns.NoWood).
local function Trimmed(list, saved)
    local out = {}
    for _, row in ipairs(list) do
        if row[1] ~= "wood" and (row[1] ~= "gold" or saved == "gold") then out[#out + 1] = row end
    end
    return out
end
local HEADER_STYLES = {
    { "plate", "Classic plate" }, { "tan", "Tan leather" }, { "stone", "Stone" },
    { "parchment", "Parchment" }, { "tooltip", "Dark" }, { "text", "Text only" },
}

-- The Style row of the map's border or of the header: where Frames.lua is in the build, its frame sets are more
-- styles in the same list (ns.FrameStyle: the engraver's corners, the silver, the gold).
local function StyleChoice(col, label, part, group, key, list)
    if not ns.FrameStyle then return col:Choice(label, group, key, list) end
    local rows, get, set = ns.FrameStyle(part, list, Setting(group, key))
    col:Choice(label, group, key, rows, get, set)
end

-- the map's role: a window, clear view, or over the minimap
local function MapRole()
    return ns.db.dock.on and "dock" or ns.db.clearView.on and "clear" or "window"
end
local function SetMapRole(v)
    for _, gk in ipairs({ { "dock", v == "dock" }, { "clearView", v == "clear" } }) do
        if ns.db[gk[1]].on ~= gk[2] then
            ns.db[gk[1]].on = gk[2]
            ns.OnSettingChanged(gk[1], "on")
        end
    end
end

ns.MapRole, ns.SetMapRole = MapRole, SetMapRole  -- (the welcome page: Welcome.lua)

-- The big map is Waymark's world map (Lab\WorldLog.lua, Lab\WorldPanel.lua; Lab only for now). There was a pick,
-- "Which big map do you like?"; the user, 2026-11-22: "We have no need for "bigmap" without it being worldmap.
-- Because its basically the same thing just better". So no pick: where the world map is built in, it is the big
-- map (MapControls.lua ns.MapKind). Then, 2026-11-22: "Every preset except purist defaults to worldmap and new log.
-- Make it not too hard to switch back": "Use the world map" at the World map page's top (ns.db.worldLog.on, out
-- of the Lab for 1.3.2). A build without the world map keeps the big map. Each side's rows are made by a plain if when a page is built.
local MapKinds = {}
function MapKinds.Here() return ns.WorldLog and true or false end   -- (the world map is in this build)
function MapKinds.Get()
    if ns.MapKind then return ns.MapKind() end
    return ns.WorldLog and ns.WorldLog.Cfg().on and "world" or "big"
end
function MapKinds.World() return MapKinds.Here() and MapKinds.Get() == "world" end
-- the new quest log is yours: the world map's log, alone on L (Lab\WorldAlone.lua ns.QuestLogKind; the user,
-- 2026-11-22: "New stardard is worldmap with the new questlog ... Option for old questlog remains available").
-- Classic: Tracker.lua's quest window, and its rows on the Quest log page. Never two L rows: each kind has one.
function MapKinds.NewLog() return MapKinds.World() end
-- One choice, two places (the World map page's "Use the world map", the Quest log page's "Your quest log"): the
-- world map with the new log, or the big map with the classic log. The user, 2026-11-22: "With classic ticked,
-- worldmap is off. if classic log on, old bigmap rules apply." Both set together, through their own switches
-- (MapControls.lua ns.SetMapKind, WorldAlone.lua ns.SetQuestLogKind); the new log is the world map's column, so
-- picking it puts the column back on.
function MapKinds.SetWorld(v)
    local c = ns.WorldLog and ns.WorldLog.Cfg and ns.WorldLog.Cfg()
    if v and c and c.sidebar == false then c.sidebar = true end
    if ns.SetMapKind then ns.SetMapKind(v and "world" or "big") end
    if ns.SetQuestLogKind then ns.SetQuestLogKind(v and "new" or "classic") end
    -- (Classic is our old quest log, the user 2026-11-22: "Old log is our old log": picked here, it is switched on.
    -- A preset sets its own, Purist the game's)
    if not v and ns.db and ns.db.questlog and not ns.db.questlog.shown then
        ns.db.questlog.shown = true
        pcall(ns.OnSettingChanged, "questlog", "shown")
    end
    if ns.WorldPanelResized then ns.WorldPanelResized() end
    if ns.RebuildOptionsPages then ns.RebuildOptionsPages() end
end
-- M on the Big map key, beside any key it has (the game takes M off its own world map; the key opens whichever
-- kind is yours, MapControls.lua). As the Key bindings page does it: saved in the character's or account's set;
-- never in a fight, so then once the fight is over. The one place M is bound (agreed with the world map session).
function MapKinds.PutOnM()
    if not (SetBinding and SaveBindings) then return end
    if InCombatLockdown and InCombatLockdown() then
        local wait = CreateFrame("Frame")
        wait:RegisterEvent("PLAYER_REGEN_ENABLED")
        wait:SetScript("OnEvent", function(self)
            self:UnregisterAllEvents()
            MapKinds.PutOnM()
        end)
        ns.Log("M opens the world map once this fight is over.")
        return
    end
    if SetBinding("M", "BFI_BIGMAP") then SaveBindings(GetCurrentBindingSet()) end
    ns.RefreshControls()
end
-- M back on the game's world map (the tickbox "Open it with M" taken off); never in a fight
function MapKinds.TakeOffM()
    if not (SetBinding and SaveBindings) or (InCombatLockdown and InCombatLockdown()) then return end
    if MapKinds.OnM() and SetBinding("M", "TOGGLEWORLDMAP") then SaveBindings(GetCurrentBindingSet()) end
    ns.RefreshControls()
end
-- the tickbox, on the World map page and the welcome page: M opens the world map, or the game's
function MapKinds.SetM(v)
    if v then MapKinds.PutOnM() else MapKinds.TakeOffM() end
end
-- (its words follow the map you use: the world map, or the big map, Purist's, 2026-11-22)
function MapKinds.MLabel() return MapKinds.World() and "Open the world map with M" or "Open the big map with M" end
function MapKinds.MTip()
    if MapKinds.World() then
        return "M opens Waymark's world map. Off: M opens the game's, and Waymark's has its own key (Key bindings)."
    end
    return "M opens your map made big. Off: M opens the game's world map, and the big map has its own key (Key bindings)."
end
-- The new log on the quest log key (L): only when ticked (the user, 2026-11-22: "we dont hijack bindings, but we
-- make them VERY easy to find"). One setting behind every tick: Lab/WorldAlone.lua W.AloneTakesL / SetAloneTakesL,
-- also in the log's cog. The words are the cog's, "L opens this log"; on the welcome page and Start here, where no
-- log is in sight, "L opens the new quest log" (the user's name for it; "Waymark's quest log" is the classic
-- window's on the Quest log page, the critic 2026-11-22). The key's own name, or the quest log key while none is bound.
function MapKinds.TakesL() local W = ns.WorldLog return W and W.AloneTakesL and W.AloneTakesL() or false end
function MapKinds.SetTakesL(v)
    local W = ns.WorldLog
    if W and W.SetAloneTakesL then W.SetAloneTakesL(v) end
    if ns.ApplyQuestWindow then ns.ApplyQuestWindow("keyL") end
end
function MapKinds.LLabel(away)
    local W = ns.WorldLog
    local key = W and W.QuestKeyName and W.QuestKeyName() or "The quest log key"
    return key .. (away and " opens the new quest log" or " opens this log")
end
MapKinds.L_TIP = "Off: your quest log key stays the game's, its world map with the quest log."
-- the key that opens the world map, in words: M only while it is ours (the M tick), else its own key (the player
-- critic after 1.3.2: M was promised where it was still the game's)
function MapKinds.MapKeyWords() return MapKinds.OnM() and "M" or "the World map key" end
-- M opens it already: M is one of the Big map key's keys
function MapKinds.OnM()
    if not GetBindingKey then return false end
    for _, k in ipairs({ GetBindingKey("BFI_BIGMAP") }) do
        if k == "M" then return true end
    end
    return false
end
ns.MapKinds = MapKinds   -- (Welcome.lua, Keys.lua, ZoneName.lua)

-- One choice as pictures side by side, a red button under each: Start here's "The map". spec = { label, tip, choices = { { value, text, picture } }, get, set, pics = { [picture] = { file,
-- l, r, t, b } } from Media\<dir>, w, h, holders = true: a dark box saying what goes there where a picture is
-- missing }. No pictures and no holders: the buttons alone, at the rows' control column. Placed at col.y from
-- x = left; col.y moves under it. Returns the row (in controls: Refresh) and its top.
local function PicturePick(p, col, left, spec)
    local top = col.y
    local PIC_W, PIC_H = spec.w or 176, spec.h or 132
    local pics = spec.pics
    local withPics = pics ~= nil or spec.holders
    local picOff = withPics and (PIC_H + 10 + 20) or 0   -- (and a line for the label, above them)
    local label = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    Ink(p, label)
    if withPics then label:SetPoint("LEFT", p, "TOPLEFT", left, top - 10) else label:SetPoint("LEFT", p, "TOPLEFT", left, top - 15) end
    label:SetText(spec.label)
    local hover = CreateFrame("Frame", nil, p)
    hover:SetAllPoints(label)
    hover:EnableMouse(true)
    local buttons, prev = {}, nil
    for _, ch in ipairs(spec.choices) do
        local b = RedButton(p)
        b:SetText(ch[2])
        b:SetSize(withPics and PIC_W or ((b:GetFontString():GetStringWidth() or 60) + 30), 22)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", withPics and 6 or 4, 0) else
            -- (with pictures: from the page's left edge, the label on a line above, not at the rows' control
            -- column, where the third picture ran off the page's right edge. The user's screenshot, 2026-11-15)
            b:SetPoint("LEFT", p, "TOPLEFT", withPics and (left + 2) or ROW_LABEL, top - picOff - 15)
        end
        b:SetScript("OnClick", function()
            spec.set(ch[1])
            ns.RefreshControls()
        end)
        b.value = ch[1]
        local cut = pics and pics[ch[3] or ch[1]]
        if cut or spec.holders then
            local pic = CreateFrame("Button", nil, p)
            pic:SetSize(PIC_W, PIC_H)
            pic:SetPoint("BOTTOM", b, "TOP", 0, 6)
            local tex = pic:CreateTexture(nil, "ARTWORK")
            tex:SetPoint("TOPLEFT", 2, -2)
            tex:SetPoint("BOTTOMRIGHT", -2, 2)
            if cut then
                tex:SetTexture(ns.MEDIA .. (spec.dir or "Roles\\") .. cut.file)
                tex:SetTexCoord(cut[1], cut[2], cut[3], cut[4])
            else
                -- (no picture yet: a plain box that says so, never art made up for it)
                tex:SetColorTexture(0.06, 0.06, 0.07, 0.9)
                local fs = pic:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
                fs:SetPoint("CENTER")
                fs:SetWidth(PIC_W - 20)
                fs:SetText("A picture of the " .. ch[2]:lower() .. " goes here")
            end
            b.edge = pic:CreateTexture(nil, "BACKGROUND")
            b.edge:SetAllPoints()
            pic:SetHighlightTexture("Interface\\Buttons\\WHITE8X8", "ADD")
            pic:GetHighlightTexture():SetVertexColor(1, 0.82, 0, 0.12)
            pic:SetScript("OnClick", function() b:Click() end)
        end
        buttons[#buttons + 1] = b
        prev = b
    end
    for _, on in ipairs({ hover, unpack(buttons) }) do
        on:HookScript("OnEnter", function()
            GameTooltip:SetOwner(on, "ANCHOR_RIGHT")
            GameTooltip:SetText(spec.label, 1, 0.82, 0)
            GameTooltip:AddLine(spec.tip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        on:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end
    local row = CreateFrame("Frame", nil, p)
    row.Refresh = function()
        local now = spec.get()
        for _, b in ipairs(buttons) do
            if b.value == now then b:LockHighlight() else b:UnlockHighlight() end
            -- (the picture of the one in use: a gold edge; the others a dim one)
            if b.edge then
                if b.value == now then b.edge:SetColorTexture(1, 0.82, 0, 1) else b.edge:SetColorTexture(0.4, 0.37, 0.33, 0.9) end
            end
        end
    end
    controls[#controls + 1] = row
    row.Refresh()
    col.y = top - (30 + picOff)
    return row, top
end
ns.PicturePick = PicturePick   -- (the welcome page: Welcome.lua)

-- Pages -----------------------------------------------------------------

local CONTENT_W = 640
local HALF = CONTENT_W / 2

ns.PanelColumn, ns.RedButton = Column, RedButton  -- (the welcome page: Welcome.lua)

local PAGES = {}


-- The settings pages live in OptionsStart.lua, OptionsLook.lua, OptionsQuests.lua and OptionsMore.lua (moved
-- out as they were, Housekeeping 2026-12-02): they take these helpers by name. Load order: Waymark.toc.
ns.OptionsParts = {
    controls = controls,
    Setting = Setting,
    LayerSetting = LayerSetting,
    INK_HEAD = INK_HEAD,
    INK_SOFT = INK_SOFT,
    Ink = Ink,
    RedButton = RedButton,
    CreateCheck = CreateCheck,
    CYCLE = CYCLE,
    FONT_TIP = FONT_TIP,
    ROW_W = ROW_W,
    Column = Column,
    Needs = Needs,
    BORDER_STYLES = BORDER_STYLES,
    Trimmed = Trimmed,
    HEADER_STYLES = HEADER_STYLES,
    StyleChoice = StyleChoice,
    MapRole = MapRole,
    SetMapRole = SetMapRole,
    MapKinds = MapKinds,
    PicturePick = PicturePick,
    CONTENT_W = CONTENT_W,
    HALF = HALF,
    PAGES = PAGES,
}

-- the settings pages' text sizes, as real sizes
local function SizeChoices(lo, hi, default)
    local out = {}
    for s = lo, hi do out[#out + 1] = { s, s == default and (s .. "  (normal)") or tostring(s) } end
    return out
end


-- Panel -------------------------------------------------------------------

local panel, content
local pageFrames, navButtons = {}, {}
local currentPage
-- the title bar over the page (it doesn't scroll): the name of the list entry the page is under, the
-- page's own name after it in grey, and under them the entry's pages as tabs (navItems.Tabs)
local pageTitle, pageCrumb
local pageFold  -- (before the title: folds every section on the page, or opens them)
-- The list on the left: a few entries, each a name and a line saying what's in it (the user, 2026-11-14, of
-- five folded group names: "If I didn't know the addon, this wouldn't tell me anything"). An entry's pages
-- are tabs over the page. An entry: { title, line, pages = { def, ... }, button, head, shows = { [page key]
-- = in the tabs now }, found = { [page key] = search matches }, first = its first page showing, last = the
-- tab last open }. navItems.of[page key] = its entry.
local navItems = { of = {} }

local query = ""  -- the search box's text, lower case ("" = not searching)

-- Pages are built the first time they're shown (or searched). Each sits in a
-- scroll frame: f is the page itself (its controls' parent), f.bfiScroll what
-- gets shown and hidden. The scroll bar only shows when the page is too long.
local function ShowPage(f, on)
    f.bfiScroll:SetShown(on)
end

-- The game's minimal scroll bar on a UIPanelScrollFrame's bar: a thin track,
-- a rounded thumb, small arrows at its ends (minimal-scrollbar-*)
local function MinimalScrollBar(bar)
    local thumb = bar:GetThumbTexture()
    for _, r in ipairs({ bar:GetRegions() }) do
        if r ~= thumb then r:Hide() end
    end
    local function Piece(name, layer, w, h)
        local t = bar:CreateTexture(nil, layer, nil, 7)
        ns.SetArt(t, name)
        t:SetSize(w, h)
        return t
    end
    local top = Piece("minimal-scrollbar-track-top", "BACKGROUND", 8, 8)
    top:SetPoint("TOP")
    local bottom = Piece("minimal-scrollbar-track-bottom", "BACKGROUND", 8, 8)
    bottom:SetPoint("BOTTOM")
    local mid = bar:CreateTexture(nil, "BACKGROUND", nil, 7)
    ns.SetArt(mid, "!minimal-scrollbar-track-middle")
    mid:SetPoint("TOPLEFT", top, "BOTTOMLEFT")
    mid:SetPoint("BOTTOMRIGHT", bottom, "TOPRIGHT")
    if thumb then
        -- (the art is a long strip, 715 high: just the top of it, unsquashed)
        ns.SetArtPart(thumb, "minimal-scrollbar-thumb-middle", 0, 1, 0, 40 / 715)
        thumb:SetSize(8, 40)
        local cap = Piece("minimal-scrollbar-thumb-top", "OVERLAY", 8, 8)
        cap:SetPoint("TOP", thumb, "TOP")
        local foot = bar:CreateTexture(nil, "OVERLAY", nil, 7)
        ns.SetArtPart(foot, "minimal-scrollbar-thumb-bottom", 0, 1, 28 / 36, 1)
        foot:SetSize(8, 8)
        foot:SetPoint("BOTTOM", thumb, "BOTTOM")
        bar.bfiThumbEnds = { cap, foot }   -- (hidden where a page draws its own thumb: BuildPage)
    end
    -- No arrows (2026-11-15): the 17 x 11 arrow art came out big and soft on the old scroll buttons whatever
    -- was tried ("Scrollbar still looks bad", the user). A track and a thumb: the wheel, the drag and a
    -- page's section marks do the rest. The buttons stay, unseen and unclickable (the template wants them).
    local function Arrow(b)
        if not b then return end
        b:SetAlpha(0)
        b:EnableMouse(false)
    end
    Arrow(bar.ScrollUpButton, "top")
    Arrow(bar.ScrollDownButton, "bottom")
end
ns.MinimalScrollBar = MinimalScrollBar  -- (the test bench's pages scroll the same way: Lab/TestBench.lua)

local function BuildPage(def)
    local f = pageFrames[def.key]
    if f then return f end
    local scroll = CreateFrame("ScrollFrame", nil, content, "UIPanelScrollFrameTemplate")
    scroll:SetAllPoints(content)
    f = CreateFrame("Frame", nil, scroll)
    f:SetSize(CONTENT_W + 10, 10)  -- (the content frame may not be laid out yet)
    scroll:SetScrollChild(f)
    f.bfiScroll = scroll
    f.bfiSettingsPage = true  -- (dark ink: see Ink)
    f.bfiKey = def.key         -- (its sections' fold keys: "page/heading")
    f.bfiLowest = 0        -- (Column keeps it: the page's lowest row)
    scroll:Hide()
    def.build(f)
    for _, c in ipairs(f.bfiColumns or {}) do c:EndCard() end  -- (each column's last section)
    -- fine-tuning left out (Column's Advanced): say so at the bottom
    local n = f.bfiSkipped or 0
    if n > 0 then
        local hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        Ink(f, hint, INK_SOFT)
        hint:SetPoint("TOPLEFT", 4, f.bfiLowest - 14)
        hint:SetWidth(CONTENT_W - 10)
        hint:SetJustifyH("LEFT")
        hint:SetText(string.format("%d fine-tuning setting%s hidden on this page: tick Show advanced settings, below.",
            n, n == 1 and " is" or "s are"))
        f.bfiLowest = f.bfiLowest - 14 - hint:GetStringHeight()
    end
    f:SetHeight(math.max(10, -f.bfiLowest + 12))
    local bar = scroll.ScrollBar
    if bar then
        MinimalScrollBar(bar)
        -- (the track takes the room the arrows had)
        bar:ClearAllPoints()
        bar:SetPoint("TOPLEFT", scroll, "TOPRIGHT", 6, -3)
        bar:SetPoint("BOTTOMLEFT", scroll, "BOTTOMRIGHT", 6, 3)
    end
    scroll:HookScript("OnScrollRangeChanged", function(self, _, yRange)
        if bar then bar:SetShown((yRange or self:GetVerticalScrollRange()) > 1) end
        if (yRange or 0) < 1 then self:SetVerticalScroll(0) end
    end)
    if bar then bar:SetShown(f:GetHeight() > content:GetHeight() + 1) end
    -- The sections of a page that scrolls, as gold marks along its scroll bar: each where its heading is.
    -- Point at one: its name. Click: there, unfolded. (The user's sketch, 2026-11-15: the names written by
    -- the bar; marks with the name on hover, since two-column pages run right up to the bar.)
    if bar and f.bfiHeads and #f.bfiHeads > 1 then
        local heads = {}
        for _, h in ipairs(f.bfiHeads) do heads[#heads + 1] = h end
        table.sort(heads, function(x, y) return x.y > y.y end)
        -- (headings level with each other, one in each column: one mark, both names)
        local groups = {}
        for _, h in ipairs(heads) do
            local g = groups[#groups]
            if g and g.y - h.y < 24 then g.text = g.text .. "\n" .. h.text else groups[#groups + 1] = { y = h.y, text = h.text, key = h.key } end
        end
        local marks = {}
        for _, g in ipairs(groups) do
            local m = CreateFrame("Button", nil, bar)
            m:SetSize(14, 9)
            m:SetFrameLevel((tonumber(bar:GetFrameLevel()) or 1) + 5)
            local t = m:CreateTexture(nil, "OVERLAY")
            t:SetColorTexture(1, 0.82, 0, 0.85)
            t:SetSize(9, 2)
            t:SetPoint("RIGHT", -1, 0)
            m:SetScript("OnEnter", function(self)
                t:SetColorTexture(1, 1, 1, 1)
                GameTooltip:SetOwner(self, "ANCHOR_LEFT")
                GameTooltip:SetText(g.text, 1, 0.82, 0)
                GameTooltip:Show()
            end)
            m:SetScript("OnLeave", function()
                t:SetColorTexture(1, 0.82, 0, 0.85)
                GameTooltip:Hide()
            end)
            m:SetScript("OnClick", function()
                local function Go(page)
                    local sc = page and page.bfiScroll
                    if not sc then return end
                    local y = g.y
                    for _, h in ipairs(page.bfiHeads or {}) do
                        if h.key == g.key then y = h.y end
                    end
                    sc:SetVerticalScroll(math.max(0, math.min(-y - 6, sc:GetVerticalScrollRange())))
                end
                if SectionFolded(g.key) and ns.ToggleOptionSection then
                    ns.ToggleOptionSection(g.key)   -- (the pages are laid out again: the new one, a moment on)
                    C_Timer.After(0, function() Go(pageFrames[def.key]) end)
                else
                    Go(f)
                end
            end)
            m.g = g
            m.bfiWalk = { kind = "other", label = "Section mark: " .. (g.text:gsub("\n", " / ")), mark = g.key, y = g.y }   -- (the settings walk)
            marks[#marks + 1] = m
        end
        local function Place()
            local H = tonumber(bar:GetHeight()) or 0
            local range = (tonumber(f:GetHeight()) or 0) - (tonumber(scroll:GetHeight()) or 0)
            if H < 60 or range < 1 then
                for _, m in ipairs(marks) do m:Hide() end
                return
            end
            -- The thumb as long as the share of the page in view, so it is a window that slides over the
            -- marks: a mark inside it is a section on screen. (It was 40 px whatever the page: "Tiny scroller
            -- for a scrollbar with 3 steps", the user 2026-11-15.)
            local page = tonumber(f:GetHeight()) or 1
            local th = math.max(30, math.min(H, H * (page - range) / page))
            -- (drawn here, not the slider's own: a slider keeps its thumb's middle on the bar, so a long one
            -- stuck out past both ends, over the arrows. The slider's own stays, unseen, for the drag.)
            local thumb = bar:GetThumbTexture()
            if thumb then
                thumb:SetSize(8, th)
                thumb:SetAlpha(0)
            end
            for _, e in ipairs(bar.bfiThumbEnds or {}) do e:Hide() end
            if not bar.bfiOwn then
                local o = {}
                o.top = bar:CreateTexture(nil, "OVERLAY", nil, 7)
                ns.SetArt(o.top, "minimal-scrollbar-thumb-top")
                o.top:SetSize(8, 8)
                o.bot = bar:CreateTexture(nil, "OVERLAY", nil, 7)
                ns.SetArtPart(o.bot, "minimal-scrollbar-thumb-bottom", 0, 1, 28 / 36, 1)
                o.bot:SetSize(8, 8)
                o.mid = bar:CreateTexture(nil, "OVERLAY", nil, 6)
                o.mid:SetPoint("TOPLEFT", o.top, "BOTTOMLEFT")
                o.mid:SetPoint("BOTTOMRIGHT", o.bot, "TOPRIGHT")
                bar.bfiOwn = o
                scroll:HookScript("OnVerticalScroll", function() if bar.bfiDraw then bar.bfiDraw() end end)
            end
            bar.bfiDraw = function()
                local o = bar.bfiOwn
                local r = tonumber(scroll:GetVerticalScrollRange()) or 0
                local at = r > 0 and math.max(0, math.min(1, (tonumber(scroll:GetVerticalScroll()) or 0) / r)) or 0
                local y = at * (H - th)
                ns.SetArtPart(o.mid, "minimal-scrollbar-thumb-middle", 0, 1, 0, math.min(1, math.max(1, th - 16) / 715))
                o.top:ClearAllPoints()
                o.top:SetPoint("TOP", bar, "TOP", 0, -y)
                o.bot:ClearAllPoints()
                o.bot:SetPoint("TOP", bar, "TOP", 0, -(y + th - 8))
            end
            bar.bfiDraw()
            for _, m in ipairs(marks) do
                -- (the heading's place down the page, on the bar; at the top of the view the thumb's top is on it)
                local frac = math.max(0, math.min(1, -m.g.y / range))
                m:ClearAllPoints()
                m:SetPoint("RIGHT", bar, "TOPLEFT", 1, -(frac * (H - th) + 5))
                m:Show()
            end
        end
        bar:HookScript("OnShow", Place)
        bar:HookScript("OnSizeChanged", Place)
        scroll:HookScript("OnScrollRangeChanged", Place)
        Place()
    end
    pageFrames[def.key] = f
    return f
end

-- scroll a page so the spot y (page units, from its top: <= 0) is in view
local function ScrollTo(f, y)
    local scroll = f.bfiScroll
    local view = scroll:GetHeight()
    local top = scroll:GetVerticalScroll()
    if -y < top or -y > top + view - 40 then
        scroll:SetVerticalScroll(math.max(0, math.min(-y - 30, scroll:GetVerticalScrollRange())))
    end
end

-- every setting on a page (Column's Track) back to its default
local function CopyValue(v)
    if type(v) ~= "table" then return v end
    local t = {}
    for k, x in pairs(v) do t[k] = CopyValue(x) end
    return t
end
-- keys: { { group, key }, ... } (nil group = top level)
local function ResetKeys(keys)
    for _, gk in ipairs(keys) do
        local group, k = gk[1], gk[2]
        local defaults = group and ns.DEFAULTS[group] or ns.DEFAULTS
        local tbl = group and ns.db[group] or ns.db
        if defaults and tbl and defaults[k] ~= nil then
            tbl[k] = CopyValue(defaults[k])
            ns.OnSettingChanged(group, k)
        end
    end
    ns.RefreshControls()
end

-- ns.PageResets[page key]: what a file of the addon puts back besides the page's own settings when its page is
-- reset (Pencil.lua: the form its one switch stands for). The Lab's pages have their own (ns.LabReset).
ns.PageResets = ns.PageResets or {}
local function ResetPage(key)
    local f = pageFrames[key]
    if f and f.bfiKeys then ResetKeys(f.bfiKeys) end
    if ns.PageResets[key] then ns.PageResets[key]() end
    if ns.LabReset then ns.LabReset(key) end
end

-- the thresholds that are hard to get back by hand, for their own reset buttons
local RESET_GROUPS = {
    zoom = { label = "every zoom and close-up detail threshold",
             { "zoom", "closestX" }, { "zoom", "smoothness" }, { "zoom", "townX" },
             { "zoom", "animTime" }, { "cityView", "zoomX" },
             { "detail", "strength" }, { "detail", "fromZoom" }, { "detail", "fullZoom" } },
    shape = { label = "the shape settings (how much of the zone's shape, room to grow)",
              { "mapFrame", "shapeFollow" }, { "mapFrame", "shapeGrow" } },
}

-- Are you sure? Our own small dialog (not the game's popups, which can spread
-- "blocked action" taint like its dropdowns): text, then Reset / Cancel.
local confirm
local function Confirm(text, onYes)
    if not confirm then
        confirm = CreateFrame("Frame", "WaymarkConfirm", UIParent)
        ns.AddonWindow(confirm)
        confirm:SetFrameStrata("FULLSCREEN_DIALOG")
        -- (the dark rounded panel of the game's dropdown menus)
        local e = 20 / 68
        ns.SliceArt(confirm, "common-dropdown-bg", e, e, e, e, 16, 16, 16, 16)
        confirm:EnableMouse(true)
        confirm:SetWidth(340)
        confirm.text = confirm:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        confirm.text:SetPoint("TOP", 0, -22)
        confirm.text:SetWidth(290)
        local yes = RedButton(confirm)
        yes:SetSize(110, 22)
        yes:SetPoint("BOTTOMRIGHT", confirm, "BOTTOM", -6, 18)
        yes:SetText("Reset")
        yes:SetScript("OnClick", function()
            confirm:Hide()
            if confirm.onYes then confirm.onYes() end
        end)
        local no = RedButton(confirm)
        no:SetSize(110, 22)
        no:SetPoint("BOTTOMLEFT", confirm, "BOTTOM", 6, 18)
        no:SetText("Cancel")
        no:SetScript("OnClick", function() confirm:Hide() end)
        tinsert(UISpecialFrames, "WaymarkConfirm")  -- (Escape cancels)
    end
    confirm.text:SetText(text)
    confirm.onYes = onYes
    confirm:SetHeight(confirm.text:GetStringHeight() + 76)
    confirm:ClearAllPoints()
    confirm:SetPoint("CENTER", panel or UIParent)
    confirm:Show()
    confirm:Raise()
end

function ns.ConfirmResetGroup(name)
    local g = RESET_GROUPS[name]
    Confirm("Put " .. g.label .. " back to how the addon comes?", function() ResetKeys(g) end)
end

-- Search ------------------------------------------------------------------

-- the entries on a page (Column's Index) that match the search
local function Matches(def)
    local out = {}
    if query == "" then return out end
    for _, e in ipairs(BuildPage(def).bfiSearch or {}) do
        if e.text:find(query, 1, true) then out[#out + 1] = e end
    end
    return out
end

-- a soft gold wash behind each match on the shown page
local function MarkMatches(def)
    local f = pageFrames[def.key]
    if not f then return end
    f.bfiFound = f.bfiFound or {}
    local found = Matches(def)
    for i, e in ipairs(found) do
        local t = f.bfiFound[i]
        if not t then
            t = f:CreateTexture(nil, "BACKGROUND")
            t:SetColorTexture(1, 0.82, 0, 0.14)
            f.bfiFound[i] = t
        end
        t:ClearAllPoints()
        t:SetPoint("TOPLEFT", f, "TOPLEFT", e.x - 4, e.y + 2)
        t:SetSize(e.w - 6, e.h + 2)
        t:Show()
    end
    for i = #found + 1, #f.bfiFound do f.bfiFound[i]:Hide() end
end

local function SelectPage(key)
    for _, def in ipairs(PAGES) do
        local f = def.key == key and BuildPage(def) or pageFrames[def.key]
        if f then ShowPage(f, def.key == key) end
        local nb = navButtons[def.key]
        if nb then
            nb.selected:SetShown(def.key == key)
            if nb.Color then nb.Color() end
        end
        if def.key == key then
            MarkMatches(def)
            local first = Matches(def)[1]  -- (searching: the first match in view)
            if first then ScrollTo(f, first.y) end
            if pageTitle then
                local it = navItems.of[key]
                pageTitle:SetText(it and it.title or def.label)
                pageCrumb:SetText(it and #it.pages > 1 and def.label ~= it.title and def.label or "")
                -- (not while searching: every section is open then)
                pageFold:SetShown(f.bfiSections ~= nil and not foldsOpen)
                pageFold.Look()
            end
        end
    end
    -- (the way back: the pages you came through, newest last; the arrow left of the search box. "Go to:"
    -- buttons jump between pages, so there has to be a way back. The user, 2026-11-15. Kept on navItems:
    -- this file is near its limit of names.)
    navItems.trail = navItems.trail or {}
    if currentPage and currentPage ~= key and not navItems.goingBack then
        local t = navItems.trail
        t[#t + 1] = currentPage
        if #t > 30 then table.remove(t, 1) end
    end
    if navItems.backButton then navItems.backButton:SetEnabled(#navItems.trail > 0) end
    currentPage = key
    local entry = navItems.of[key]
    if entry then entry.last = key end
    for _, it in ipairs(navItems) do
        it.button.selected:SetShown(it == entry)
        it.Color()
    end
    if navItems.Tabs then navItems.Tabs() end
    ns.db.optionsWindow.page = key  -- (opens there again next time, after a reload too)
    if ns.HideOptionShadow then ns.HideOptionShadow() end  -- (a mark belongs to its page)
    ns.RefreshControls()
end

-- the list: every entry; or, while searching, only the entries with a page that matches (a page's name
-- counts too), each with how many. Returns the first page showing.
local noMatches
local nav, navScroll  -- (the list, and the scroll frame it sits in)
local NAV_TOP = -2
local NAV_W = 186  -- (options_list_active's width, near enough: the column's)
local NAV_BAR = 14  -- (narrower by this while the list's scroll bar shows)
local PANEL_W, PANEL_H = 900, 700  -- (the window, BuildPanel)

local function LayoutNav()
    local y, first = NAV_TOP, nil
    for _, it in ipairs(navItems) do
        local n, firstPage = 0, nil
        for _, def in ipairs(it.pages) do
            local m = query ~= "" and #Matches(def) or 0
            local show
            if query == "" then
                show = not (def.advancedOnly and not advancedShown)
            else
                show = m > 0 or def.label:lower():find(query, 1, true) ~= nil
            end
            it.found[def.key], it.shows[def.key] = m, show
            if show then firstPage = firstPage or def.key end
            n = n + m
        end
        it.first = firstPage
        it.button:SetShown(firstPage ~= nil)
        if firstPage then
            it.button:SetPoint("TOPLEFT", 0, y)
            it.head:SetText(it.title .. (n > 0 and ("  |cff999999(" .. n .. ")|r") or ""))
            y = y - it.button:GetHeight() - 2
            first = first or firstPage
        end
    end
    noMatches:SetShown(query ~= "" and not first)
    noMatches:SetPoint("TOPLEFT", 10, NAV_TOP - 6)
    -- longer than the column: it scrolls, its rows narrowed for the bar
    local view = navScroll:GetHeight()
    if view < 1 then view = PANEL_H - 64 - 46 - 16 end  -- (not laid out yet)
    local over = -y > view + 1
    local w = over and NAV_W - NAV_BAR or NAV_W
    for _, it in ipairs(navItems) do it.button:SetWidth(w) end
    nav:SetHeight(math.max(1, -y))
    if navScroll.ScrollBar then navScroll.ScrollBar:SetShown(over) end
    if not over then navScroll:SetVerticalScroll(0) end
    if navItems.Tabs then navItems.Tabs() end
    return first
end
-- throw every built page away; each is built again the next time it's needed
local function DropPages()
    CloseList()
    if listening then listening.Stop() end
    for _, f in pairs(pageFrames) do
        ShowPage(f, false)
        f.bfiDead = true
    end
    wipe(pageFrames)
    -- forget the old pages' controls
    for i = #controls, 1, -1 do
        local p = controls[i]:GetParent()
        if p and p.bfiDead then table.remove(controls, i) end
    end
    if ns.HideOptionShadow then ns.HideOptionShadow() end
end

-- New text sizes: the pages are thrown away and built again (rows are laid out
-- for their text's size). Waits until you let go of the mouse, so a slider
-- you're dragging isn't swapped out under the cursor.
local rebuildWaiting = false
-- A page built again, back where it was scrolled to, with no look at its top on the way: the scroll range is
-- asked for at once (UpdateScrollChildRect), and where the client still has none the page is unseen for the
-- one frame until it has. (Opening a section far down showed the top of the page for a blink, the user
-- 2026-11-15.)
-- Before a page is thrown away: the heading its view hangs on (the last one above the view's middle) and how
-- far the view's top is from it. Built again, the view is set from that heading, so what you were looking at
-- stays under your eyes when something higher up grew or shrank. (A tick on Start here changed the presets'
-- box at the page's top and everything below slid 90 px: the user's two screenshots, 2026-11-15.)
function navItems.Anchor(f, at)
    if not (f and f.bfiHeads) then return end
    local mid = at + (f.bfiScroll:GetHeight() or 0) / 2
    local best
    for _, h in ipairs(f.bfiHeads) do
        if -h.y <= mid and (not best or h.y < best.y) then best = h end
    end
    return best and { key = best.key, off = at + best.y }
end

function navItems.KeepScroll(f, at, anchor)
    if not (f and at) then return end
    for _, h in ipairs(anchor and f.bfiHeads or {}) do
        if h.key == anchor.key then at = math.max(0, -h.y + anchor.off) end
    end
    if at <= 0 then return end
    local sc = f.bfiScroll
    -- (how far it can scroll, from the page's own height: the frame's answer comes a frame late. A page made
    -- shorter, a section closed, ends at its new foot.)
    local want = math.min(at, math.max(0, (f:GetHeight() or 0) - (sc:GetHeight() or 0)))
    if sc.UpdateScrollChildRect then sc:UpdateScrollChildRect() end
    sc:SetVerticalScroll(want)
    local there = math.abs((sc:GetVerticalScroll() or 0) - want) < 1
    if not there then sc:SetAlpha(0) end   -- (only where the client would not take it yet)
    C_Timer.After(0, function()
        if math.abs((sc:GetVerticalScroll() or 0) - want) >= 1 then sc:SetVerticalScroll(want) end
        sc:SetAlpha(1)
    end)
end
local function RebuildPages()
    if IsMouseButtonDown("LeftButton") then
        C_Timer.After(0.2, RebuildPages)
        return
    end
    rebuildWaiting = false
    if not panel then return end
    -- (the page stays where it was scrolled to: built again it sprang to its top, on a tick on Start here
    -- and on a resize, the user 2026-11-15)
    local old = currentPage and pageFrames[currentPage]
    local at = old and old.bfiScroll:GetVerticalScroll() or 0
    local anchor = old and at > 0 and navItems.Anchor(old, at)
    DropPages()
    if currentPage then SelectPage(currentPage) end
    if query ~= "" then LayoutNav() end
    local f = currentPage and pageFrames[currentPage]
    navItems.KeepScroll(f, at, anchor)
end

function ns.RebuildOptionsPages()
    if rebuildWaiting then return end
    rebuildWaiting = true
    C_Timer.After(0.2, RebuildPages)
end

-- the pages built with or without the fine-tuning settings, as the switch and
-- the search want them (searching finds the hidden ones too); true if rebuilt
-- (and with every section open while searching, folded ones too)
local function MatchAdvanced()
    local want = (ns.db.optionsWindow.advanced or query ~= "") and true or false
    local open = query ~= ""
    if want == advancedShown and open == foldsOpen then return false end
    advancedShown, foldsOpen = want, open
    DropPages()
    return true
end

-- A section's +/- (Column's Header): fold it away or open it, and lay the
-- page out again, scrolled where it was
local function RelayoutPage()
    if not currentPage then return end
    local old = pageFrames[currentPage]
    local at = old and old.bfiScroll:GetVerticalScroll() or 0
    local anchor = old and at > 0 and navItems.Anchor(old, at)
    DropPages()
    SelectPage(currentPage)
    navItems.KeepScroll(pageFrames[currentPage], at, anchor)
end

function ns.ToggleOptionSection(key)
    ns.db.optionsWindow.folded[key] = not SectionFolded(key)
    RelayoutPage()
end

-- The page's sections all folded (the title's +/- then shows +)
local function PageFolded()
    local f = currentPage and pageFrames[currentPage]
    if not (f and f.bfiSections) then return false end
    for _, key in ipairs(f.bfiSections) do
        if not SectionFolded(key) then return false end
    end
    return true
end

-- The page title's +/-: any section open folds them all, else opens them all
local function FoldPage()
    local f = currentPage and pageFrames[currentPage]
    if not (f and f.bfiSections) then return end
    local fold = not PageFolded()
    for _, key in ipairs(f.bfiSections) do ns.db.optionsWindow.folded[key] = fold end
    RelayoutPage()
end

local function Search(text)
    query = (text or ""):lower():gsub("^%s+", ""):gsub("%s+$", "")
    if MatchAdvanced() and currentPage then SelectPage(currentPage) end
    local first = LayoutNav()
    -- stay on the page you're on if it still matches, else the first that does
    local entry = currentPage and navItems.of[currentPage]
    local stay = entry and entry.shows[currentPage]
    if stay or not first then
        for _, def in ipairs(PAGES) do
            if def.key == currentPage then MarkMatches(def) end
        end
    else
        SelectPage(first)
    end
end

-- The window: the game's own Options look, from Forever's art. A metal frame
-- with its title bar and red close button, the search box under the title, a
-- dark inner panel (options_innerframe) with the category list in its left
-- column and the page on the right, and a footer under it.
local function MetalFrame(f)
    -- (the 2x art drawn at half size; its top 18 px are clear, above the title
    -- bar. It isn't symmetrical: the left pieces' edge line is 12.5 px in, the
    -- right and bottom pieces' 4 px, so they're moved out by that, as the game
    -- does, to put every line on the window's edge.)
    local L, R, B = -12, 4, -3
    local function Piece(name, w, h)
        local t = f:CreateTexture(nil, "BORDER", nil, 1)
        ns.SetArt(t, name)
        if w then t:SetSize(w, h) end
        return t
    end
    -- Without Forever's art (an Era-only player) it's Era's own classic window
    -- frame instead (Art.lua ART_SUBSTITUTE), at that art's sizes, its 28 px
    -- title bar along the top round the title
    if ns.UsingSubstitutes() then
        local tl = Piece("ui-frame-metal-cornertopleft-2x", 34, 33)
        tl:SetPoint("TOPLEFT", 0, 4)
        local tr = Piece("ui-frame-metal-cornertopright-2x", 33, 33)
        tr:SetPoint("TOPRIGHT", 0, 4)
        local bl = Piece("ui-frame-metal-cornerbottomleft-2x", 14, 14)
        bl:SetPoint("BOTTOMLEFT")
        local br = Piece("ui-frame-metal-cornerbottomright-2x", 11, 11)
        br:SetPoint("BOTTOMRIGHT")
        local top = Piece("_ui-frame-metal-edgetop-2x")
        top:SetPoint("TOPLEFT", tl, "TOPRIGHT")
        top:SetPoint("TOPRIGHT", tr, "TOPLEFT")
        top:SetHeight(28)
        local bottom = Piece("_ui-frame-metal-edgebottom-2x")
        bottom:SetPoint("BOTTOMLEFT", bl, "BOTTOMRIGHT")
        bottom:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
        bottom:SetHeight(9)
        local left = Piece("!ui-frame-metal-edgeleft-2x")
        left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
        left:SetPoint("BOTTOMLEFT", bl, "TOPLEFT")
        left:SetWidth(16)
        local right = Piece("!ui-frame-metal-edgeright-2x")
        right:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT")
        right:SetPoint("BOTTOMRIGHT", br, "TOPRIGHT")
        right:SetWidth(10)
    else
        local tl = Piece("ui-frame-metal-cornertopleft-2x", 75, 75)
        tl:SetPoint("TOPLEFT", L, 18)
        local tr = Piece("ui-frame-metal-cornertopright-2x", 75, 75)
        tr:SetPoint("TOPRIGHT", R, 18)
        local bl = Piece("ui-frame-metal-cornerbottomleft-2x", ns.MetalCornerSize("ui-frame-metal-cornerbottomleft-2x"))
        bl:SetPoint("BOTTOMLEFT", L, B)
        local br = Piece("ui-frame-metal-cornerbottomright-2x", ns.MetalCornerSize("ui-frame-metal-cornerbottomright-2x"))
        br:SetPoint("BOTTOMRIGHT", R, B)
        local top = Piece("_ui-frame-metal-edgetop-2x")
        top:SetPoint("TOPLEFT", tl, "TOPRIGHT")
        top:SetPoint("BOTTOMRIGHT", tr, "BOTTOMLEFT")
        local bottom = Piece("_ui-frame-metal-edgebottom-2x")
        bottom:SetPoint("TOPLEFT", bl, "TOPRIGHT")
        bottom:SetPoint("BOTTOMRIGHT", br, "BOTTOMLEFT")
        -- (the edges at the art's own 75 px width, so their line sits where the
        -- corners' does; squeezed, it was pulled out past the window)
        local left = Piece("!ui-frame-metal-edgeleft-2x")
        left:SetPoint("TOPLEFT", tl, "BOTTOMLEFT")
        left:SetPoint("BOTTOMRIGHT", bl, "TOPLEFT", 75, 0)
        local right = Piece("!ui-frame-metal-edgeright-2x")
        right:SetPoint("TOPRIGHT", tr, "BOTTOMRIGHT")
        right:SetPoint("BOTTOMLEFT", br, "TOPRIGHT", -75, 0)
    end
    -- the window's ground, under the frame
    local bg = f:CreateTexture(nil, "BACKGROUND")
    -- (the classic frame's title bar is see-through, so the ground goes up under it)
    bg:SetPoint("TOPLEFT", 2, ns.UsingSubstitutes() and 2 or -12)
    bg:SetPoint("BOTTOMRIGHT", -2, 2)
    bg:SetColorTexture(1, 1, 1, 1)
    if not pcall(bg.SetGradient, bg, "VERTICAL", CreateColor(0.05, 0.05, 0.05, 1), CreateColor(0.11, 0.11, 0.11, 1)) then
        bg:SetColorTexture(0.08, 0.08, 0.08, 1)  -- (older SetGradient signature)
    end
end

-- the game's search box look (common-search-border) on SearchBoxTemplate's box
local function SearchLook(box)
    for _, k in ipairs({ "Left", "Middle", "Right", "Mid" }) do
        if box[k] and box[k].Hide then box[k]:Hide() end
    end
    local function Piece(name)
        local t = box:CreateTexture(nil, "BACKGROUND")
        ns.SetArt(t, name)
        return t
    end
    local l = Piece("common-search-border-left")
    l:SetSize(10, 26)
    l:SetPoint("LEFT", -6, 0)
    local r = Piece("common-search-border-right")
    r:SetSize(10, 26)
    r:SetPoint("RIGHT", 2, 0)
    local m = Piece("common-search-border-middle")
    m:SetPoint("TOPLEFT", l, "TOPRIGHT")
    m:SetPoint("BOTTOMRIGHT", r, "BOTTOMLEFT")
end

-- A small window of ours in the settings window's dress: its metal frame and ground, a title in the bar,
-- the red X in the corner, and the settings' backdrop tint (Frames.lua). The gear's quick panel builds the
-- same by hand; the welcome page takes it from here (the user, 2026-11-16: "Give same as quickpanel").
function ns.MetalWindow(f, titleText)
    MetalFrame(f)
    f:SetHitRectInsets(-4, -4, -8, -4)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, ns.FOREVER and 1 or -4)
    title:SetText(titleText or "Waymark")
    local x = CreateFrame("Button", nil, f)
    x:SetSize(24, 24)
    x:SetPoint("TOPRIGHT", ns.FOREVER and -2 or -5, ns.FOREVER and 4 or 1)
    if ns.UsingSubstitutes() then
        x:SetSize(21, 21)
        x:SetPoint("TOPRIGHT", -2, 3)
    end
    x:SetFrameLevel(f:GetFrameLevel() + 5)
    StateArt(x, "Normal", "redbutton-exit-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    StateArt(x, "Pushed", "redbutton-exit-pressed-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    local glow = StateArt(x, "Highlight", "redbutton-highlight-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    if glow then glow:SetBlendMode("ADD") end
    x:SetScript("OnClick", function() f:Hide() end)
    ns.tintWindows = ns.tintWindows or {}
    ns.tintWindows[#ns.tintWindows + 1] = f
    if ns.FramesRefresh then pcall(ns.FramesRefresh) end
    return f
end

local function BuildPanel()
    advancedShown = ns.db.optionsWindow.advanced and true or false
    panel = CreateFrame("Frame", "WaymarkOptions", UIParent)
    -- (not an ns.AddonWindow: the settings keep their size whatever "Waymark size" says, the user 2026-11-15.
    -- Their own text size is the box at the foot of the window.)
    panel:SetSize(PANEL_W, ns.db.optionsWindow.height or PANEL_H)
    panel:SetScale(ns.db.optionsWindow.scale or 1)
    -- (the metal frame is drawn a little past the window: clicks there went into the world)
    panel:SetHitRectInsets(-4, -4, -8, -4)
    panel:SetPoint("CENTER")
    -- (a layer above DIALOG: the quill bar and other bars there stay under it; its
    -- dropdowns, pop-ups and the import / export windows are in FULLSCREEN_DIALOG)
    panel:SetFrameStrata("FULLSCREEN")
    panel:SetToplevel(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetClampedToScreen(true)
    panel:SetClampRectInsets(0, 0, 18, 0)
    tinsert(UISpecialFrames, "WaymarkOptions")  -- closes on Escape
    MetalFrame(panel)

    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOP", 0, ns.FOREVER and 1 or -4)  -- (Forever: in the middle of the title bar)
    title:SetText("Waymark")
    -- the close button: Forever's own red X, in its bronze rim (redbutton-*-c60)
    local close = CreateFrame("Button", nil, panel)
    close:SetSize(24, 24)
    close:SetPoint("TOPRIGHT", ns.FOREVER and -2 or -5, ns.FOREVER and 4 or 1)
    if ns.UsingSubstitutes() then
        -- (our own X, Art.lua: no margin round it, so a smaller button, in the
        -- socket of the classic frame's top-right corner: UI-Frame-TopCornerRight,
        -- 33 px at TOPRIGHT 0, 4 (MetalFrame), has a 16 px hole centred at 20.5,
        -- 11.5 of it, so -12.5, -7.5 from the window's corner)
        close:SetSize(21, 21)
        close:SetPoint("TOPRIGHT", -2, 3)
    end
    close:SetFrameLevel(panel:GetFrameLevel() + 5)
    StateArt(close, "Normal", "redbutton-exit-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    StateArt(close, "Pushed", "redbutton-exit-pressed-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    local glow = StateArt(close, "Highlight", "redbutton-highlight-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    if glow then glow:SetBlendMode("ADD") end
    close:SetScript("OnClick", function() panel:Hide() end)
    -- (the settings walk reads each clickable's bfiWalk: its kind and words. Lab/SettingsWalk.lua)
    close.bfiWalk = { kind = "close", label = "Close" }

    -- its bottom-right corner follows the mouse, as the quest window's: sideways scales it
    -- (pages are built CONTENT_W across, so it can't widen), the rest goes to its height
    local grip = CreateFrame("Button", nil, panel)
    grip:SetSize(16, 16)
    grip:SetPoint("BOTTOMRIGHT", 3, 2)   -- (5 px further right: it sat short of the frame's corner, the user 2026-11-15)
    grip:SetFrameLevel(panel:GetFrameLevel() + 30)
    grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    grip:RegisterForClicks("RightButtonUp")
    grip.bfiWalk = { kind = "other", label = "Size grip" }
    grip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" then return end
        local ow = ns.db.optionsWindow
        local ui = UIParent:GetEffectiveScale()
        local k0 = panel:GetScale()
        local left, top = panel:GetLeft() * k0, panel:GetTop() * k0  -- (UIParent units; the top-left stays put)
        local w0, h0 = PANEL_W * k0, panel:GetHeight() * k0
        local x0, y0 = GetCursorPosition()
        grip:SetScript("OnUpdate", function()
            local x, y = GetCursorPosition()
            local k = math.max(0.7, math.min(1.4, k0 * (w0 + (x - x0) / ui) / w0))
            local h = math.max(520, math.min(1100, (h0 + (y0 - y) / ui) / k))
            panel:SetScale(k)
            panel:SetHeight(h)
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left / k, top / k)
            ow.scale, ow.height = k, h
        end)
    end)
    grip:SetScript("OnMouseUp", function(_, button)
        if button ~= "LeftButton" or not grip:GetScript("OnUpdate") then return end
        grip:SetScript("OnUpdate", nil)
        local ow = ns.db.optionsWindow
        if ow.height then ow.height = math.floor(ow.height + 0.5) end
        ns.RebuildOptionsPages()  -- (the lists' scrolling, for the new height)
    end)
    grip:SetScript("OnClick", function()   -- (right-click: as it comes)
        local ow = ns.db.optionsWindow
        ow.scale, ow.height = nil, nil
        panel:SetScale(1)
        panel:SetHeight(PANEL_H)
        panel:ClearAllPoints()
        panel:SetPoint("CENTER")
        ns.RebuildOptionsPages()
    end)
    grip:SetScript("OnEnter", function()
        GameTooltip:SetOwner(grip, "ANCHOR_TOPLEFT")
        GameTooltip:AddLine("Size")
        ns.Hints({ { "Drag", "sideways its scale, up and down its height" }, { "Right-click", "back to its own size" } })
        GameTooltip:Show()
    end)
    grip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- the inner panel: options_innerframe, its line at about 198 px is the
    -- category column's right edge
    local inner = CreateFrame("Frame", nil, panel)
    inner:SetPoint("TOPLEFT", 12, -64)
    inner:SetPoint("BOTTOMRIGHT", -12, 46)
    local innerArt = inner:CreateTexture(nil, "BACKGROUND")
    innerArt:SetAllPoints()
    ns.SetArt(innerArt, "options_innerframe")

    -- category list, in the inner panel's left column; it scrolls when it's
    -- longer than the column (LayoutNav), the page's thin bar at its right
    navScroll = CreateFrame("ScrollFrame", nil, inner, "UIPanelScrollFrameTemplate")
    navScroll:SetPoint("TOPLEFT", 6, -8)
    navScroll:SetPoint("BOTTOMLEFT", 6, 8)
    navScroll:SetWidth(NAV_W)
    nav = CreateFrame("Frame", nil, navScroll)
    nav:SetSize(NAV_W, 10)
    navScroll:SetScrollChild(nav)
    local navBar = navScroll.ScrollBar
    if navBar then
        MinimalScrollBar(navBar)
        navBar:ClearAllPoints()
        navBar:SetPoint("TOPRIGHT", navScroll, "TOPRIGHT", 2, -2)
        navBar:SetPoint("BOTTOMRIGHT", navScroll, "BOTTOMRIGHT", 2, 2)
        navBar:SetWidth(10)
        navBar:Hide()
        navScroll:HookScript("OnScrollRangeChanged", function(self, _, yRange)
            navBar:SetShown((yRange or self:GetVerticalScrollRange()) > 1)
        end)
    end

    -- (Combat's page only with its addon switched on, the Lab's only where Lab\ is, Dev only where
    -- DevBar.lua is: releases leave it out)
    for i = #PAGES, 1, -1 do
        local key = PAGES[i].key
        if (key == "combat" and not WaymarkCombat) or (key == "dev" and not ns.DevCommands) or (key == "traversal" and not ns.SetupTransports) or (key == "told" and not ns.ToldNow) or (key:find("^lab") and not ns.LabPage) or (key == "bigworld" and not MapKinds.Here()) then table.remove(PAGES, i) end
    end
    -- ("What the map does by itself" last: a map button's right-click goes to the first page with its
    -- setting (ns.ShowOption), and that should be the setting's own page where it has one)
    for i, def in ipairs(PAGES) do
        if def.key == "acts" then
            table.insert(PAGES, table.remove(PAGES, i))
            break
        end
    end
    local byKey = {}
    for _, def in ipairs(PAGES) do byKey[def.key] = def end

    -- A page in the list: gold, white under the mouse and while it's open
    -- (options_list_hover / options_list_active behind it)
    local function NavButton(parent, w, h)
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(w, h)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        ns.SetArt(hl, "options_list_hover")
        b.selected = b:CreateTexture(nil, "BACKGROUND", nil, 2)
        b.selected:SetAllPoints()
        ns.SetArt(b.selected, "options_list_active")
        b.selected:Hide()
        return b
    end

    -- The entries: { name, the line under it, its pages in tab order }. A page that isn't in this build
    -- (Traversal, Frames, the Lab's, Dev, Combat's) is left out; an entry with none left is too.
    local ENTRIES = {
        { "Start here", "Presets, and all Waymark can do", "overview" },
        { "How it looks", "Shaded land, frame, clear view, buttons", "look", "header", "clearview", "bigworld", "window", "controls", "tipsmenus" },
        { "How it acts", "Follows you, zooms in towns, folds", "acts", "town", "browse" },
        { "On the map", "Townsfolk, rares, herbs and ore, boats", "shownhome", "people", "group", "rares", "explore", "traversal", "clock" },
        { "Quests", ns.ToldNow and "Givers, their words, tracker, quest log" or "Givers, tracker, quest log", "quests", "told", "tracker", "questlog" },
        { "Dungeons & the book", "Dungeon maps, the found notes, your ink", "dungeon", "ink" },
        { "As your minimap", "The map in the minimap's place", "minimap" },
        { "Keys", "Three worth having", "keys" },
        { "Your setups", "Save, share, weaker PCs", "setups", "performance", "profiles" },
        { "Development", "Dev commands and the Lab", "dev", "lab", "labminimap", "labhorizon", "labframes" },
        { "Combat bars", "Waymark: Combat", "combat" },
    }
    -- (a tab's name where the page's own is too long for a row of tabs, or says the entry's name again;
    -- the page's own name stays beside the title)
    local TAB = { look = "The map", labframes = "Themes", controls = "Buttons",
                  acts = "All of it", browse = "Zoom & other zones", shownhome = "Layers",
                  group = "Group", rares = "Rares & nodes", quests = "Quest pins", tracker = "Tracker",
                  setups = "Your presets", clock = "Clock & coords", bigworld = "World map" }
    local TAB_ICON = { dungeon = "dungeons", ink = "book" }
    -- the tabs' row, between the title and the divider; an entry of one page has its line there instead
    local strip = CreateFrame("Frame", nil, inner)
    strip:SetPoint("TOPLEFT", inner, "TOPLEFT", 212, -40)
    strip:SetPoint("RIGHT", inner, "RIGHT", -12, 0)
    strip:SetHeight(24)
    local stripLine = strip:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    stripLine:SetPoint("LEFT", 20, 0)
    stripLine:SetTextColor(0.6, 0.6, 0.6)

    for _, e in ipairs(ENTRIES) do
        local it = { title = e[1], line = e[2], pages = {}, shows = {}, found = {} }
        for i = 3, #e do
            local def = byKey[e[i]]
            if def then
                it.pages[#it.pages + 1] = def
                navItems.of[def.key] = it
                local b = NavButton(strip, 60, 22)
                local text = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
                text:SetPoint("CENTER")
                b.text, b.label = text, TAB[def.key] or def.label
                -- (the icon the thing has on the map, before its tab's name: the user, 2026-11-15)
                local icon = TAB_ICON[def.key] and ns.ToggleIcon and ns.ToggleIcon(TAB_ICON[def.key])
                if icon then
                    local tex = b:CreateTexture(nil, "OVERLAY")
                    tex:SetSize(16, 16)
                    tex:SetPoint("RIGHT", text, "LEFT", -4, 0)
                    ns.SetIconArt(b, tex, icon)
                    text:SetPoint("CENTER", 10, 0)
                    b.iconW = 20
                end
                -- (greyed: the addon it needs isn't installed)
                local missing = def.needs and not ns.AddonPresent(def.needs)
                -- (underlines, as the tabs on the pages themselves (Townsfolk, Header & border): a thin dim
                -- line under a tab not picked, white words and a bright line under the picked one, and no
                -- glow behind it. As plain gold words the row read as a caption; with a backing each, as
                -- grey slabs. The user, 2026-11-15: "People will find these tabs, right?", "This looks bad".)
                b.selected:SetAlpha(0)   -- (still what says which is picked)
                local under = b:CreateTexture(nil, "ARTWORK")
                under:SetPoint("BOTTOMLEFT", 4, 0)
                under:SetPoint("BOTTOMRIGHT", -4, 0)
                b.Color = function()
                    local picked, over = b.selected:IsShown(), b:IsMouseOver()
                    if missing then text:SetTextColor(0.55, 0.5, 0.45)
                    elseif picked or over then text:SetTextColor(1, 1, 1)
                    else text:SetTextColor(1, 0.82, 0) end
                    under:SetHeight(picked and 2 or 1)
                    under:SetColorTexture(1, 0.82, 0, picked and 0.9 or missing and 0.12 or over and 0.6 or 0.28)
                end
                b:SetScript("OnEnter", function()
                    b.Color()
                    if missing then
                        GameTooltip:SetOwner(b, "ANCHOR_BOTTOM")
                        GameTooltip:SetText("Needs " .. def.needs, 1, 0.5, 0.3)
                        GameTooltip:Show()
                    end
                end)
                b:SetScript("OnLeave", function()
                    b.Color()
                    GameTooltip:Hide()
                end)
                b.Color()
                b:SetScript("OnClick", function() SelectPage(def.key) end)
                b.bfiWalk = { kind = "tab", label = b.label, page = def.key }
                b:Hide()
                navButtons[def.key] = b
            end
        end
        if #it.pages > 0 then
            local b = NavButton(nav, NAV_W, 40)
            b:SetFrameLevel(nav:GetFrameLevel() + 4)
            local head = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            head:SetPoint("TOPLEFT", 10, -6)
            head:SetWidth(NAV_W - 16)
            head:SetJustifyH("LEFT")
            head:SetWordWrap(false)
            head:SetText(it.title)
            local sub = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
            sub:SetPoint("TOPLEFT", head, "BOTTOMLEFT", 0, -2)
            sub:SetWidth(NAV_W - 30)  -- (room for the list's scroll bar, when it shows)
            sub:SetJustifyH("LEFT")
            sub:SetTextColor(0.62, 0.6, 0.56)
            sub:SetText(it.line)
            b:SetHeight(math.max(38, 6 + head:GetStringHeight() + 2 + sub:GetStringHeight() + 7))
            it.Color = function()
                if b.selected:IsShown() or b:IsMouseOver() then head:SetTextColor(1, 1, 1)
                else head:SetTextColor(1, 0.82, 0) end
            end
            b:SetScript("OnEnter", it.Color)
            b:SetScript("OnLeave", it.Color)
            -- (back to the tab you had open in it; searching: its first page with a match)
            b:SetScript("OnClick", function()
                SelectPage((it.last and it.shows[it.last] and it.last) or it.first or it.pages[1].key)
            end)
            it.Color()
            it.button, it.head = b, head
            b.bfiWalk = { kind = "nav", label = it.title, entry = it }
            navItems[#navItems + 1] = it
        end
    end

    -- the open page's entry: its pages as tabs, left to right (searching: those with a match, each with
    -- how many, and the open one); pressed together when they'd run past the row
    navItems.Tabs = function()
        for _, b in pairs(navButtons) do b:Hide() end
        local it = currentPage and navItems.of[currentPage]
        local tabs = {}
        for _, def in ipairs(it and it.pages or {}) do
            if it.shows[def.key] ~= false or def.key == currentPage then tabs[#tabs + 1] = def end
        end
        stripLine:SetShown(#tabs < 2)
        stripLine:SetText(it and it.line or "")
        if #tabs < 2 then return end
        local total = 0
        for _, def in ipairs(tabs) do
            local b = navButtons[def.key]
            local n = query ~= "" and it.found[def.key] or 0
            b.text:SetText(b.label .. (n > 0 and ("  |cff999999(" .. n .. ")|r") or ""))
            total = total + b.text:GetStringWidth() + (b.iconW or 0)
        end
        local room = strip:GetWidth()
        if room < 1 then room = PANEL_W - 24 - 212 - 12 end  -- (not laid out yet)
        local pad = math.max(8, math.min(24, (room - 20 - total) / #tabs - 2))
        local x = 16
        for _, def in ipairs(tabs) do
            local b = navButtons[def.key]
            b:SetWidth(b.text:GetStringWidth() + (b.iconW or 0) + pad)
            b:ClearAllPoints()
            b:SetPoint("LEFT", strip, "LEFT", x, 0)
            b:Show()
            b.Color()
            x = x + b:GetWidth() + 2
        end
    end

    -- the search box, under the title (the game's search box look)
    local ok, box = pcall(CreateFrame, "EditBox", nil, panel, "SearchBoxTemplate")
    if not ok then box = CreateFrame("EditBox", nil, panel, "InputBoxTemplate") end
    box:SetSize(154, 22)
    box:SetPoint("TOPLEFT", 50, -32)
    -- back to the page you were on (the game's own page arrow)
    local back = CreateFrame("Button", nil, panel)
    back:SetSize(24, 24)
    back:SetPoint("RIGHT", box, "LEFT", -8, 0)
    back:SetNormalTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Up")
    back:SetPushedTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Down")
    back:SetDisabledTexture("Interface\\Buttons\\UI-SpellbookIcon-PrevPage-Disabled")
    back:SetHighlightTexture("Interface\\Buttons\\UI-Common-MouseHilight", "ADD")
    back:SetScript("OnClick", function()
        local t = navItems.trail or {}
        local key = table.remove(t)
        -- (a page that has gone since: the one before it)
        while key and not navItems.of[key] do key = table.remove(t) end
        if not key then back:SetEnabled(false) return end
        navItems.goingBack = true
        local ok, err = pcall(ns.OpenOptionsPage, key)
        navItems.goingBack = nil
        if not ok and ns.Log then ns.Log("Back:", tostring(err)) end
        back:SetEnabled(#t > 0)
    end)
    back:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText("Back to the page you were on")
        GameTooltip:Show()
    end)
    back:SetScript("OnLeave", function() GameTooltip:Hide() end)
    back:SetEnabled(#(navItems.trail or {}) > 0)
    navItems.backButton = back
    back.bfiWalk = { kind = "button", label = "Back to the page you were on" }
    box.bfiWalk = { kind = "search", label = "Search" }
    SearchLook(box)
    box:SetAutoFocus(false)
    box:HookScript("OnTextChanged", function(self) Search(self:GetText()) end)
    box:SetScript("OnEscapePressed", function(self)
        if self:GetText() ~= "" then self:SetText("") else self:ClearFocus() end
    end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    noMatches = nav:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    noMatches:SetText("No settings match.")
    noMatches:Hide()
    LayoutNav()

    -- over the page: its name, large and white, the group it's in after it in
    -- grey, and the game's divider under them; the page scrolls beneath
    -- (the +/- in line with the sections' own, the title with their headings)
    pageFold = FoldButton(inner, PageFolded, FoldPage)
    pageFold:SetPoint("TOPLEFT", inner, "TOPLEFT", 211, -15)
    pageFold.bfiWalk = { kind = "fold", label = "Fold or open every section", pagefold = true }
    pageFold:SetScript("OnEnter", function()
        GameTooltip:SetOwner(pageFold, "ANCHOR_RIGHT")
        GameTooltip:SetText(PageFolded() and "Open every section" or "Fold every section away")
        GameTooltip:Show()
    end)
    pageFold:SetScript("OnLeave", function() GameTooltip:Hide() end)
    pageTitle = inner:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    pageTitle:SetPoint("TOPLEFT", inner, "TOPLEFT", 232, -14)
    local font, _, flags = pageTitle:GetFont()
    if font then pageTitle:SetFont(font, 20, flags or "") end
    pageTitle:SetShadowColor(0, 0, 0, 1)
    pageTitle:SetShadowOffset(1, -1)
    pageCrumb = inner:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    pageCrumb:SetPoint("BOTTOMLEFT", pageTitle, "BOTTOMRIGHT", 10, 1)
    pageCrumb:SetTextColor(0.6, 0.6, 0.6)
    local divider = inner:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("TOPLEFT", inner, "TOPLEFT", 212, -68)
    divider:SetPoint("RIGHT", inner, "RIGHT", -12, 0)
    divider:SetHeight(1)
    ns.SetArt(divider, "options_horizontaldivider")

    -- the page, right of the list (room for the scroll bar on its right)
    content = CreateFrame("Frame", nil, inner)
    content:SetPoint("TOPLEFT", inner, "TOPLEFT", 214, -76)
    content:SetPoint("BOTTOMRIGHT", inner, "BOTTOMRIGHT", -26, 6)

    -- footer, right: put this page's settings back to how the addon comes
    -- (once you've said yes)
    local reset = RedButton(panel, 160, 24)
    reset:SetPoint("BOTTOMRIGHT", -22, 14)
    reset:SetText("Reset this page")
    reset.bfiWalk = { kind = "button", label = "Reset this page" }
    reset:SetScript("OnClick", function()
        local key = currentPage
        local def = key and byKey[key]
        if not def then return end
        Confirm("Put every setting on " .. def.label .. " back to how the addon comes?",
            function() ResetPage(key) end)
    end)
    reset:SetScript("OnEnter", function()
        GameTooltip:SetOwner(reset, "ANCHOR_TOP")
        GameTooltip:SetText("Reset this page")
        GameTooltip:AddLine("Every setting on this page back to how the addon comes. Other pages stay as they are.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    reset:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- footer, left: the fine-tuning settings on every page, or not
    local adv = CreateCheck(panel, "Show advanced settings",
        function() return ns.db.optionsWindow.advanced end,
        function(v)
            ns.db.optionsWindow.advanced = v
            if MatchAdvanced() and currentPage then SelectPage(currentPage) end
            LayoutNav()
        end)
    adv.text:SetFontObject(GameFontNormal)
    adv.text:SetTextColor(1, 0.82, 0)
    adv:SetHitRectInsets(0, -adv.text:GetStringWidth() - 4, 0, 0)
    adv:SetPoint("BOTTOMLEFT", 22, 14)
    adv.bfiWalk = { kind = "advanced", label = "Show advanced settings" }
    adv:HookScript("OnEnter", function()
        GameTooltip:SetOwner(adv, "ANCHOR_TOP")
        GameTooltip:SetText("Show advanced settings")
        GameTooltip:AddLine("Adds the fine-tuning to every page: nudges, thicknesses, fonts, spacing. Search finds these settings even when this is off.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    adv:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- footer, beside it: the settings pages' text size (headings kept 3 above it,
    -- as the game's Options have them); the pages are laid out again for it
    local sizeLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    sizeLabel:SetPoint("LEFT", adv.text, "RIGHT", 28, 0)
    sizeLabel:SetText("Text size")
    local size = CreateDropdown(panel, 64, function() return OptionSize("text") end, function(v)
        ns.db.optionsText.text = v
        ns.db.optionsText.heading = v + (HEADING_SIZE - NORMAL_SIZE)
        ns.OnSettingChanged("optionsText", "text")
    end, SizeChoices(9, 18, NORMAL_SIZE))
    size:SetPoint("LEFT", sizeLabel, "RIGHT", 8, 0)
    size.bfiWalk = { kind = "choice", label = "Text size", key = "optionsText.text" }
    size:HookScript("OnEnter", function()
        GameTooltip:SetOwner(size, "ANCHOR_TOP")
        GameTooltip:SetText("Text size")
        GameTooltip:AddLine("Of these settings pages: labels, values and notes, the headings a little larger.", 1, 1, 1, true)
        GameTooltip:Show()
    end)
    size:HookScript("OnLeave", function() GameTooltip:Hide() end)
    size.Refresh()

    panel:SetScript("OnShow", ns.RefreshControls)
    panel:SetScript("OnHide", function() ns.HideOptionShadow() end)
end

-- page: optional page key to open on
function ns.ToggleOptions(page)
    if not ns.db then return end
    -- (the quick panel shares the screen's top layer: never left over the window)
    if ns.HideQuickPanel then ns.HideQuickPanel() end
    if not panel then
        BuildPanel()
        panel:Hide()
    end
    if page then
        SelectPage(page)
        panel:Show()
        return
    end
    if not currentPage then
        -- the page you had open last, even before a reload
        local last = ns.db.optionsWindow.page
        local known = false
        -- (a page the list no longer holds, the old Extras summary: Start here)
        for _, def in ipairs(PAGES) do if def.key == last and navItems.of[last] then known = true end end
        SelectPage(known and last or PAGES[1].key)
    end
    panel:SetShown(not panel:IsShown())
end

function ns.ToggleTownsfolkOptions() ns.ToggleOptions("people") end

-- The settings walk (Lab/SettingsWalk.lua, dev only): the window's insides it reads, and the steps it drives the
-- window by. Nothing here changes a setting.
function ns.OptionsWalkView()
    if not panel then return nil end
    return {
        panel = panel, page = currentPage, frame = currentPage and pageFrames[currentPage],
        entries = navItems, pages = PAGES, query = query, advanced = advancedShown,
        title = pageTitle and pageTitle:GetText() or "", crumb = pageCrumb and pageCrumb:GetText() or "",
        Select = SelectPage, Relayout = RelayoutPage, Folded = SectionFolded, Drop = DropPages,
    }
end

-- for the Overview page's > buttons
function ns.OpenOptionsPage(key)
    -- (from outside the window, Waymark: Combat's settings say: the window built and opened first.
    -- Before it was ever opened its page frame didn't exist yet, an error, the user 2026-11-09)
    if not (panel and panel:IsShown()) then return ns.ToggleOptions(key) end
    ns.GlowNavPage(key, false)  -- (the mouse is still on the button as the page changes)
    SelectPage(key)
end

-- a page's name in the list, lit as if hovered (on) or back to normal
function ns.GlowNavPage(key, on)
    local it = navItems.of[key]
    local tab, entry = navButtons[key], it and it.button
    if tab then if on then tab:LockHighlight() else tab:UnlockHighlight() end end
    if entry then if on then entry:LockHighlight() else entry:UnlockHighlight() end end
end

-- Open the page a setting lives on and put a soft shadow behind it (until you
-- go to another page or close the window). From a toggle button's right-click.
-- The page is the one with that setting's control on it (its Mark).
local shaded  -- the page with a shade on it

function ns.ShowOption(group, key)
    if not ns.db then return end
    if not panel then
        BuildPanel()
        panel:Hide()
    end
    local page, m
    for _, def in ipairs(PAGES) do
        local marks = not def.summary and BuildPage(def).bfiMarks
        if marks and marks[group .. "/" .. key] then
            page, m = def.key, marks[group .. "/" .. key]
            break
        end
    end
    if not page then
        for _, def in ipairs(PAGES) do
            for _, k in ipairs(not def.summary and BuildPage(def).bfiKeys or {}) do
                if k[1] == group and k[2] == key then
                    ns.ToggleOptions(def.key)
                    return
                end
            end
        end
        return
    end
    -- its section folded away: open it, and find it on the page laid out again
    if m.sec and SectionFolded(m.sec) then
        ns.db.optionsWindow.folded[m.sec] = false
        DropPages()
        for _, def in ipairs(PAGES) do
            if def.key == page then m = BuildPage(def).bfiMarks[group .. "/" .. key] or m end
        end
    end
    ns.ToggleOptions(page)
    local f = pageFrames[page]
    ScrollTo(f, m.y)
    -- textures on the page itself, in its lowest layer: under the labels
    if not f.bfiShade then
        f.bfiShade = f:CreateTexture(nil, "BACKGROUND")
        f.bfiShade:SetColorTexture(1, 0.82, 0, 0.10)  -- a faint gold wash
        f.bfiShadeEdge = f:CreateTexture(nil, "BACKGROUND", nil, 1)
        f.bfiShadeEdge:SetColorTexture(1, 0.82, 0, 0.8)
        f.bfiShadeEdge:SetWidth(2)
    end
    f.bfiShade:ClearAllPoints()
    f.bfiShade:SetPoint("TOPLEFT", f, "TOPLEFT", m.x - 4, m.y + 2)
    f.bfiShade:SetSize(m.w - 6, m.h + 2)
    f.bfiShadeEdge:ClearAllPoints()
    f.bfiShadeEdge:SetPoint("TOPLEFT", f.bfiShade, "TOPLEFT")
    f.bfiShadeEdge:SetPoint("BOTTOMLEFT", f.bfiShade, "BOTTOMLEFT")
    f.bfiShade:Show()
    f.bfiShadeEdge:Show()
    shaded = f
end

-- A page opened for one setting (the ">" on a layer's row): that setting's section unfolded and in view. The
-- page alone when the setting has no row of its own there. (Unexplored land and Area names opened their tab
-- with every section shut, the user 2026-11-15.)
function ns.OpenOptionAt(page, group, key)
    local def
    for _, d in ipairs(PAGES) do
        if d.key == page then def = d end
    end
    local id = tostring(group) .. "/" .. tostring(key)
    local m = def and not def.summary and (BuildPage(def).bfiMarks or {})[id]
    if m and m.sec and SectionFolded(m.sec) then
        ns.db.optionsWindow.folded[m.sec] = false
        DropPages()
        m = (BuildPage(def).bfiMarks or {})[id] or m
    end
    ns.OpenOptionsPage(page)
    if m and pageFrames[page] then ScrollTo(pageFrames[page], m.y) end
end

function ns.HideOptionShadow()
    if shaded then
        shaded.bfiShade:Hide()
        shaded.bfiShadeEdge:Hide()
        shaded = nil
    end
end

-- In the game's own Settings > AddOns: a short page that opens ours
local function RegisterGameSettings()
    if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) then return end
    local stub = CreateFrame("Frame")
    local t = stub:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    t:SetPoint("TOPLEFT", 16, -16)
    t:SetText("Waymark")
    local b = RedButton(stub)
    b:SetSize(200, 26)
    b:SetPoint("TOPLEFT", 16, -50)
    b:SetText("Open settings")
    b:SetScript("OnClick", function()
        -- (with the controller UI on, the game's panel is left open: a panel hidden from our code is heard by the
        -- controller's focus manager, which changes its bindings there and then as ours, the blocked
        -- SetPreferredGamepadInteractTarget the gamepad hunt proved for a menu closed the same way (23 Nov). Ours
        -- opens over it (FULLSCREEN), and B or Escape closes the game's. The health check, 2026-11-25; the user:
        -- "The controller one")
        local pad = InputUtil and InputUtil.IsGamepadUIEnabled and InputUtil.IsGamepadUIEnabled()
        if not pad and SettingsPanel and SettingsPanel:IsShown() then HideUIPanel(SettingsPanel) end
        ns.ToggleOptions(currentPage or PAGES[1].key)
    end)
    pcall(function()
        local cat = Settings.RegisterCanvasLayoutCategory(stub, "Waymark")
        Settings.RegisterAddOnCategory(cat)
    end)
end
RegisterGameSettings()

-- Quick options on the Battlefield Map ------------------------------------

local quickButton, quickPanel
local townButton, cityButton  -- town / city view on/off, left of the gear (BuildViewButton)
local dockButton              -- minimap replacement on/off, left of those

local function BuildQuickPanel(map)
    -- parented to UIParent, not the map, so it keeps a normal size on a scaled-up
    -- map; anchors work across scales, so it still hangs off the gear button
    quickPanel = CreateFrame("Frame", nil, UIParent)
    ns.AddonWindow(quickPanel)
    -- (the settings window's own frame and ground, its title in the bar: it had a tooltip's border, and
    -- "doesnt match our settings frame", the user 2026-11-16)
    MetalFrame(quickPanel)
    quickPanel:SetHitRectInsets(-4, -4, -8, -4)
    ns.quickPanelFrame = quickPanel   -- (Frames.lua: the settings window's backdrop choice tints it too)
    if ns.FramesRefresh then pcall(ns.FramesRefresh) end
    do
        local title = quickPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        title:SetPoint("TOP", 0, ns.FOREVER and 1 or -4)
        title:SetText("Waymark")
    end
    quickPanel:SetFrameStrata("DIALOG")
    quickPanel:EnableMouse(true)
    -- beside the map, not over it: to its left, or to its right when the left
    -- side of the screen hasn't room (decided each time it opens)
    -- Then it is pinned to the screen at that spot. It hung on the map (docked: on the minimap), so it
    -- jumped about while the docked map was dragged, and landed oddly when the map was docked from the
    -- panel's own buttons: the user, 2026-11-15. Now it stays where it opened, whatever the map does, and
    -- a drag moves it for as long as it is open.
    local function Place(self)
        self:ClearAllPoints()
        self:SetClampedToScreen(true)
        -- (docked: beside the square, which sits where the minimap is. To its left, or to its right when
        -- the square has been moved to the left of the screen: it opened over the map there, the user,
        -- 2026-11-16)
        -- (always by the map itself, clear of the metal frame, which reaches past the panel. Docked it hung
        -- on the minimap, but the live dots shrink the real minimap and lay it on your arrow, so the panel
        -- opened from the middle of the map: the user's shot, 2026-11-16)
        local by, pad = map, 18
        local left = by:GetLeft() and by:GetLeft() * by:GetEffectiveScale() / self:GetEffectiveScale()
        if left and left < self:GetWidth() + pad then
            self:SetPoint("TOPLEFT", by, "TOPRIGHT", pad, 0)
        else
            self:SetPoint("TOPRIGHT", by, "TOPLEFT", -pad, 0)
        end
        local l, t = self:GetLeft(), self:GetTop()
        if l and t then
            -- (kept on the screen: a pinned spot past the edge would be pushed back by the clamp each frame)
            local sw = UIParent:GetWidth() * UIParent:GetEffectiveScale() / self:GetEffectiveScale()
            local sh = UIParent:GetHeight() * UIParent:GetEffectiveScale() / self:GetEffectiveScale()
            l = math.max(0, math.min(l, sw - self:GetWidth()))
            t = math.max(self:GetHeight(), math.min(t, sh))
            self:ClearAllPoints()
            self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", l, t)
        end
    end
    quickPanel:SetMovable(true)
    quickPanel:RegisterForDrag("LeftButton")
    quickPanel:SetScript("OnDragStart", quickPanel.StartMoving)
    quickPanel:SetScript("OnDragStop", quickPanel.StopMovingOrSizing)

    -- (mockups\quick-options.html, round 2: only what you switch as you play;
    -- set-once switches stay in the settings window)
    local W = 200
    local FULL = 2 * W + 6
    local function Tip(owner, title, text)
        owner:HookScript("OnEnter", function()
            GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
            GameTooltip:SetText(title, 1, 0.82, 0)
            if text then GameTooltip:AddLine(text, 1, 1, 1, true) end
            GameTooltip:Show()
        end)
        owner:HookScript("OnLeave", function() GameTooltip:Hide() end)
    end

    -- while a context profile overrides a row's layer: where, after its label
    -- ("(in town)"), green when it shows the layer there, red when it hides it
    local WHERE = { combat = "in combat", battleground = "in a battleground", dungeon = "in a dungeon",
                    city = "in town" }
    local ctx = {}
    local function Context(label, groups)
        local fs = quickPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        fs:SetPoint("LEFT", label, "RIGHT", 5, 0)
        ctx[#ctx + 1] = { fs = fs, groups = groups }
    end
    -- (with no context on, a row some context does change says "(open world)",
    -- in grey: your own setting is what you see now)
    local function RefreshContext()
        local k = ns.ActiveProfileKey and ns.ActiveProfileKey()
        local p = k and ns.db.profiles[k]
        for _, c in ipairs(ctx) do
            local v, somewhere
            for _, g in ipairs(c.groups) do
                if p and p.layers[g] ~= nil then v = p.layers[g] end
                for _, key in ipairs(ns.PROFILE_ORDER or {}) do
                    local q = ns.db.profiles[key]
                    if q and q.enabled and q.layers[g] ~= nil then somewhere = true end
                end
            end
            if v ~= nil then
                c.fs:SetText((v and "|cff4ddf4d(" or "|cffff6a4d(") .. (WHERE[k] or k) .. ")|r")
            elseif not k and somewhere then
                c.fs:SetText("|cff9d9d9d(open world)|r")
            else
                c.fs:SetText("")
            end
        end
    end

    -- right-click a row: a menu with "settings", which opens the settings window
    -- at that setting, marked (ns.ShowOption), as the map's toggle buttons do
    local function SettingsMenu(f, group, key)
        f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        local orig = f:GetScript("OnClick")
        f:SetScript("OnClick", function(self, button, ...)
            if button == "RightButton" then
                if self.Refresh then self.Refresh() end  -- (a box ticks itself on any click: put it back)
                GameTooltip:Hide()
                if ns.QuillMenu then
                    ns.QuillMenu({ { "settings", function()
                        quickPanel:Hide()
                        ns.ShowOption(group, key)
                    end } })
                end
                return
            end
            if orig then orig(self, button, ...) end
        end)
    end

    -- the map: a window, clear view, or over the minimap (as on Start here)
    local top = Column(quickPanel, 10, -22, FULL)   -- (under the frame's title bar)
    top:Header("The map")
    local roles, prev = {}, nil
    for _, r in ipairs({ { "window", "Window" }, { "clear", "Clear view" }, { "dock", "Minimap" } }) do
        local b = RedButton(quickPanel)
        b:SetSize((FULL - 8) / 3, 22)
        if prev then b:SetPoint("LEFT", prev, "RIGHT", 4, 0) else b:SetPoint("TOPLEFT", 12, top.y - 2) end
        b:SetText(r[2])
        b:SetScript("OnClick", function()
            -- (the panel stays where it is on the screen: these buttons are under the pointer)
            SetMapRole(r[1])
            ns.RefreshControls()
        end)
        b.role = r[1]
        roles[#roles + 1] = b
        prev = b
    end
    Tip(roles[1], "The map", "Window: a map you can move. Clear view: no frame, just the map over the world. Minimap: the map replaces your minimap.")
    for i = 2, 3 do Tip(roles[i], "The map", "Window: a map you can move. Clear view: no frame, just the map over the world. Minimap: the map replaces your minimap.") end
    top.y = top.y - 30

    -- the preset you're on, and a way to the presets (Start here)
    local presetText = quickPanel:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    presetText:SetPoint("LEFT", quickPanel, "TOPLEFT", 14, top.y - 11)
    presetText:SetWidth(FULL - 110)
    presetText:SetJustifyH("LEFT")
    presetText:SetWordWrap(false)
    local presets = RedButton(quickPanel)
    presets:SetSize(96, 22)
    presets:SetPoint("RIGHT", quickPanel, "TOPLEFT", 10 + FULL, top.y - 11)
    presets:SetText("Presets")
    presets:SetScript("OnClick", function()
        quickPanel:Hide()
        ns.ToggleOptions("overview")
    end)
    top.y = top.y - 26
    local head = CreateFrame("Frame", nil, quickPanel)
    head.Refresh = function()
        local now = MapRole()
        for _, b in ipairs(roles) do
            if b.role == now then b:LockHighlight() else b:UnlockHighlight() end
        end
        local base = ns.db.presetBase
        if base and ns.PresetName then
            local altered = ns.PresetChanges and #ns.PresetChanges(base) > 0
            presetText:SetText("Preset: |cffffffff" .. ns.PresetName(base) .. "|r" .. (altered and " |cffff9933(altered)|r" or ""))
        elseif ns.PresetChanges and #ns.PresetChanges("simple") == 0 then
            presetText:SetText("Preset: |cffffffffSimple|r")  -- (as it ships: none picked yet)
        else
            presetText:SetText("Preset: |cffffffffnone|r (your own settings)")
        end
        RefreshContext()
    end
    local tick = 0
    head:SetScript("OnUpdate", function(_, dt)
        tick = tick + dt
        if tick < 0.5 then return end
        tick = 0
        RefreshContext()
    end)
    controls[#controls + 1] = head

    -- a row with its label at the left and a button going round its values
    -- (values = { { label, matches(), set() }, ... }; none matching: "Your mix")
    local function CycleRow(col, label, values, tip, groups, where)
        local f = CreateFrame("Frame", nil, quickPanel)
        f:SetSize(W, 24)
        f:SetPoint("TOPLEFT", quickPanel, "TOPLEFT", col:Left(), col.y)
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("LEFT", 2, 0)
        fs:SetText(label)
        if groups then Context(fs, groups) end
        local b = RedButton(f)
        b:SetSize(112, 20)
        b:SetPoint("RIGHT", -6, 0)
        local function Now()
            for i, v in ipairs(values) do if v[2]() then return i end end
        end
        f.Refresh = function()
            local i = Now()
            b:SetText(i and values[i][1] or "Your mix")
        end
        b:SetScript("OnClick", function()
            local i = Now() or 0
            -- (the next one that can be had: e.g. RareScanner only where it's installed)
            for step = 1, #values do
                local v = values[(i + step - 1) % #values + 1]
                if not v[4] or v[4]() then v[3]() break end
            end
            ns.RefreshControls()
        end)
        Tip(b, label, tip)
        if where then SettingsMenu(b, where[1], where[2]) end
        controls[#controls + 1] = f
        col.y = col.y - 26
    end
    -- a layer as you see it now, and a click as the map's toggle buttons take it
    -- (BattlefieldInfo.lua ns.IsShown / ns.ToggleLayer): in a context, its profile's
    -- say, so this panel and the buttons always agree
    local function Shown(g) return ns.IsShown(g) end
    local function SetShown(list)
        for g, v in pairs(list) do
            if Shown(g) ~= v then ns.ToggleLayer(g, "shown") end
        end
    end
    local function Layer(col, label, g)
        col:CheckWith(label, function() return ns.IsShown(g) end, function()
            ns.ToggleLayer(g, "shown")
            ns.RefreshControls()
        end)
        SettingsMenu(col.last, g, "shown")
    end
    -- objectives: off, or on in either look (ns.SetObjectives)
    local OBJECTIVES = {
        { "Off", function() return not ns.ObjectivesOn() end, function() ns.SetObjectives(false) end },
        { "Questie's", function() return ns.ObjectivesOn() and ns.ObjectiveLook() == "questie" end,
          function() ns.SetObjectives(true, "questie") end, function() return ns.QuestieArt() end },
        -- (Waymark's own: the quest marks where their code is in, Forever; 2026-12-07)
        { ns.FOREVER and "Quest marks" or "Waymark's", function() return ns.ObjectivesOn() and ns.ObjectiveLook() == "waymark" end,
          function() ns.SetObjectives(true, "waymark") end },
        { "Blizzard's", function() return ns.ObjectivesOn() and ns.ObjectiveLook() == "yours" end,
          function() ns.SetObjectives(true, "yours") end, function() return ns.FOREVER end },
    }
    -- rares: the addon's own (Rares & chests), RareScanner's, or none
    local function Rares(wilds, rs)
        return function() return Shown("wilds") == wilds and Shown("rares") == rs end,
               function() SetShown({ wilds = wilds, rares = rs }) end
    end
    local RARES = {}
    for _, r in ipairs({ { "Built in", true, false }, { "RareScanner", false, true, function() return ns.AddonPresent("RareScanner") end },
                         { "Off", false, false } }) do
        local is, set = Rares(r[2], r[3])
        RARES[#RARES + 1] = { r[1], is, set, r[4] }
    end

    local a = Column(quickPanel, 10, top.y, W)
    a:Header("Quests")
    a:CheckWith("Quest givers", ns.QuestGiversOn, function(v)
        ns.SetQuestGivers(v)
        ns.RefreshControls()
    end)
    a:Tip("Where you pick quests up and turn them in.")
    SettingsMenu(a.last, "questie", "shown")
    Context(a.last.text, { "questie", "turnins" })
    CycleRow(a, "Objectives", OBJECTIVES, "Where your quest mobs and items are. Questie's: Questie's icons. "
        .. (ns.FOREVER and "Quest marks: Waymark's ticks, dots and hatching." or "Waymark's: Waymark's own.")
        .. " Blizzard's: Waymark shows none, and the game's own show.",
        { "spots" }, { "spots", "shown" })
    a:CheckWith("Low-level (grey) quests", ns.GetTrivialQuests, ns.SetTrivialQuests)
    a:Tip("Quest givers far below your level.")
    SettingsMenu(a.last, "questie", "color")
    if ns.ToldNow then
        a:Check("As told", "told", "on")
        a:Tip("A small panel with what the quest giver said.")
        SettingsMenu(a.last, "told", "on")
    end
    Layer(a, "Quest tracker", "tracker")
    Context(a.last.text, { "tracker" })
    a:Header("Places")
    Layer(a, "Townsfolk", "townsfolk")
    Context(a.last.text, { "townsfolk" })
    CycleRow(a, "Rares", RARES, "Built in: rares and chests the addon knows. RareScanner: its pins instead, where it's installed. Off: none.",
        nil, { "wilds", "shown" })  -- (no context marker here)
    if not ns.GatherPulled() then
        Layer(a, "Gathering nodes", "gather")
        Context(a.last.text, { "gather" })
        a:Tip("Herbs, ore, treasure and fishing spots.")
    end
    -- (the way to the buttons' own settings from the buttons: their tab is the fifth under How it looks,
    -- and a player who wants one off the map starts here, not there. The user, 2026-11-15: "a bit hidden?")
    -- (the button itself: the panel's foot, where Close was. Here, what nothing said: every row's
    -- right-click opens its own settings)
    a.y = a.y - 6
    a:Note("Right-click a row: its settings.")
    -- The right column (the settings pass, 2026-11-14): how the map is drawn, then what it does by itself,
    -- in the words of the settings' own page for that ("What the map does by itself"), so the player who
    -- just saw the map do something finds its switch one click from the gear. It had three ticks before.
    local b = Column(quickPanel, 10 + W + 6, top.y, W)
    b:Header("On the map")
    if ns.ReliefSetting then
        b:Check("The lie of the land", "relief", "on")
        b:Tip("Hills, valleys and shadows from the game's real terrain.")
        SettingsMenu(b.last, "relief", "on")
    end
    Layer(b, "Unexplored land", "explore")
    Context(b.last.text, { "explore" })
    Layer(b, "Close-up detail", "detail")
    if ns.SetupFishing then
        Layer(b, "Fisherman's mode", "fishing")
        b:Tip("The water washed by your fishing there: sage, every fish stays on; ochre, some get away; red, most do.")
    end

    -- what moves, switches or hides the map on its own: quick to turn off when
    -- it acts up or doesn't suit the moment
    b:Header("By itself")
    b:Check("Follows you", "mapFrame", "center")
    SettingsMenu(b.last, "mapFrame", "center")
    b:Check("Changes shape per zone", "mapFrame", "autoWidth")
    b:Tip("A tall zone gets a taller map, a wide one a wider map, at about your size.")
    SettingsMenu(b.last, "mapFrame", "autoWidth")
    b:Check("Zooms in on towns", "townView", "zoom")
    SettingsMenu(b.last, "townView", "zoom")
    b:Check("Fades while you move", "fade", "moving")
    SettingsMenu(b.last, "fade", "moving")
    b:Check("Fades in combat", "fade", "combat")
    SettingsMenu(b.last, "fade", "combat")
    b:Check("Folds in combat", "collapse", "combat")
    SettingsMenu(b.last, "collapse", "combat")
    b:Button("All it does by itself", function()
        quickPanel:Hide()
        ns.ToggleOptions("acts")
    end)

    local bottom = math.min(a.y, b.y)
    -- (the red X in the frame's corner closes it, as on the settings window; Close's place at the foot
    -- goes to something of use. The user, 2026-11-16: "we can replace close with something useful")
    local x = CreateFrame("Button", nil, quickPanel)
    x:SetSize(24, 24)
    x:SetPoint("TOPRIGHT", ns.FOREVER and -2 or -5, ns.FOREVER and 4 or 1)
    if ns.UsingSubstitutes() then
        x:SetSize(21, 21)
        x:SetPoint("TOPRIGHT", -2, 3)
    end
    x:SetFrameLevel(quickPanel:GetFrameLevel() + 5)
    StateArt(x, "Normal", "redbutton-exit-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Up")
    StateArt(x, "Pushed", "redbutton-exit-pressed-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Down")
    local xGlow = StateArt(x, "Highlight", "redbutton-highlight-c60-2x", "Interface\\Buttons\\UI-Panel-MinimizeButton-Highlight")
    if xGlow then xGlow:SetBlendMode("ADD") end
    x:SetScript("OnClick", function() quickPanel:Hide() end)
    local close = RedButton(quickPanel)
    close:SetSize(160, 22)
    close:SetPoint("TOPLEFT", 12, bottom - 6)
    close:SetText("Which buttons show")
    close:SetScript("OnClick", function()
        quickPanel:Hide()
        ns.ToggleOptions("controls")
    end)
    local more = RedButton(quickPanel)
    more:SetSize(120, 22)
    more:SetPoint("TOPRIGHT", quickPanel, "TOPLEFT", 10 + FULL, bottom - 6)
    more:SetText("Settings")
    more:SetScript("OnClick", function()
        quickPanel:Hide()
        ns.ToggleOptions()
    end)

    quickPanel:SetSize(FULL + 20, -bottom + 40)
    quickPanel:SetScript("OnShow", function(self)
        if ns.HideWelcome then ns.HideWelcome() end  -- (they'd sit on one another; it's back with the map)
        Place(self)
        ns.RefreshControls()
    end)
    quickPanel:Hide()
    map:HookScript("OnHide", function() quickPanel:Hide() end)
end

-- Toggle strip: small buttons on the map for the features you pick, greyed out
-- when off. Which ones, their look, size, corner and fading are settings
-- (ns.db.toggles). { id (also the settings group), key, icon, label }
-- (t[6]: where the layer comes from, for the Toggle buttons page's headings)
local TOGGLES = {
    { "questie",   "shown",    "cursor_quest_128",                               "Quest givers", nil, nil,
      { { "questie", "shown" }, { "turnins", "shown" }, { "learned", "shown" } } },
    { "turnins",   "shown",    "cursor_questturnin_128",                         "Turn-ins" },
    { "objview",   "shown",    "cursor_questinteract_128",                       "Quest objectives", "spots" },  -- (one button, either look: ns.SetObjectives)
    { "spots",     "shown",    "cursor_attack_128",                              "Objective spots" },
    -- (the quest marks, Forever's: Settings > Quests > Quest marks, 2026-12-07)
    { "ground",    "shown",    ns.MEDIA .. "InkDot",                             ns.FOREVER and "Quest marks" or "Objective dots" },

    { "wilds",     "shown",    "vignettekill",                                   "Rares & chests" },
    { "townsfolk", "shown",    "Interface\\Minimap\\Tracking\\Innkeeper",         "Townsfolk" },
    { "tracker",   "shown",    "poi-workorders",                                 "Quest tracker" },
    { "questMarkers", "shown", "bonus-objective-star",                           "Objective markers (the game's)", "objectives", "The game's own" },
    -- (not "areas": that old id is cleared from toggles.list at login, BattlefieldInfo.lua)
    { "questAreas", "shown",   ns.MEDIA .. "QuestArea",                          "Quest areas (blue zones)", "areas", "The game's own" },
    { "rares",     "shown",    "vignettekillelite",                              "Rares & treasures (RareScanner)", nil, "Other addons" },
    { "gather",    "shown",    "cursor_gatherherbs_128",                         "Gathering nodes", nil, "Other addons" },
    { "line",      "shown",    "minimap-questarrow",                             "Line to party member" },
    { "dungeons",  "shown",    "dungeon",                                        "Dungeon entrances" },
    -- (asked for on CurseForge 2026-11-17: the mode had a switch in settings but no button; FishingMap.lua; the header's fish)
    { "fishing",   "shown",    ns.MEDIA .. "Marks\\FishOutlined",                "Fisherman's mode" },
    { "detail",    "shown",    "cursor_inspect_128",                             "Close-up detail" },
    { "detailAll", "always",   "Interface\\WorldMap\\UI-World-Icon",             "Full detail at every zoom", "detail" },
    { "zoom",      "center",   "Interface\\Minimap\\UI-Minimap-ZoomInButton-Up",  "Follows you", "mapFrame" },  -- (id "zoom" kept for your saved order; Shift-click: auto-zoom)
    { "ink",       "shown",    "cursor_palette_128",                             "Your ink on the map" },
    -- (not a layer: the quill taken up or put down, lit while it's in hand; Notebook.lua)
    { "quill",     "shown",    ns.MEDIA .. "Quill",                              "The quill (write and draw)", "ink" },
    -- (not a layer either: the book, opened; its right-click is its own menu, Notebook.lua)
    { "book",      "shown",    ns.MEDIA .. "BookIcon",                           "The book", "ink" },
}
ns.DropNoGameLayers(TOGGLES, 5)
ns.DropNoGameLayers(TOGGLES, 1)
ns.TOGGLES = TOGGLES

-- the buttons' ids in your order (toggles.order, from the Buttons & coordinates
-- page); one it doesn't have (none saved yet, or a new button) goes where
-- TOGGLES has it
function ns.ToggleOrder()
    local out, seen, known = {}, {}, {}
    for _, t in ipairs(TOGGLES) do known[t[1]] = true end
    for _, id in ipairs(ns.db.toggles.order or {}) do
        if known[id] and not seen[id] then
            out[#out + 1] = id
            seen[id] = true
        end
    end
    for i, t in ipairs(TOGGLES) do
        if not seen[t[1]] then table.insert(out, math.min(i, #out + 1), t[1]) end
    end
    return out
end

-- A toggle's icon (t[3]): an atlas name or a file path, through ns.SetArt. The
-- game's cursors (cursor_*) get Media\CursorMask over their pointer tip. Also
-- for the settings window's headings (col:Header's icon), with "town" and
-- "city" for the town view button and City view (the player's faction's crest).
local VIEW_ICONS = { town = "poi-town", dock = "Interface\\Icons\\INV_Misc_Map_01" }
-- the icon of the map button that switches a setting (nil: it has none)
function ns.LayerIcon(group, key)
    for _, t in ipairs(TOGGLES) do
        if (t[5] or t[1]) == group and t[2] == key then return t[3] end
    end
end

function ns.ToggleIcon(id)
    if id == "city" then return UnitFactionGroup("player") == "Horde" and "poi-horde" or "poi-alliance" end
    if VIEW_ICONS[id] then return VIEW_ICONS[id] end
    for _, t in ipairs(TOGGLES) do
        if t[1] == id then return t[3] end
    end
end

-- puts icon name on tex (owner: the frame the cursor mask is made on); returns
-- the cut of it (left, right, top, bottom) for an atlas, nil for a whole file
function ns.SetIconArt(owner, tex, name)
    -- (a cursor swapped for our own file, the palette on Era: it's that file from here
    -- on, with no pointer tip to mask)
    local own = ns.UsingSubstitutes() and ns.ART_SUBSTITUTE[name]
    if type(own) == "string" and own:find("\\AddOns\\", 1, true) then name = own end
    ns.SetArt(tex, name, "Interface\\Icons\\INV_Misc_QuestionMark")
    ns.CursorMask(owner, tex, name:find("^cursor_") ~= nil)
    if name:find("\\", 1, true) then
        -- (Era: a file's first SetTexture sometimes leaves it empty, set again a
        -- moment later it shows: the quill's and the quest areas' icons. Tried
        -- again a few times; the cut set on it meanwhile is kept)
        local tries = 0
        local function Retry()
            if tex:GetTexture() then return end
            tries = tries + 1
            local l, t, _, b, r = tex:GetTexCoord()
            tex:SetTexture(name)
            tex:SetTexCoord(l, r, t, b)
            if not tex:GetTexture() and tries < 5 then C_Timer.After(0.5, Retry) end
        end
        if not tex:GetTexture() then C_Timer.After(0, Retry) end
        return nil
    end
    local l, top, _, _, _, _, r, bottom = tex:GetTexCoord()
    return { l, r, top, bottom }
end

-- (t[7]: a button that switches several settings together, { { group, key }, ... }:
-- on while any of them is, and a click sets them all the same way)
local function ToggleOn(b)
    if b.def and b.def.lit then return b.def.lit() end  -- (a button another file added: its own state)
    if b.id == "book" then return true end
    if b.id == "quill" then return ns.QuillOut() end
    if b.id == "objview" then return ns.ObjectivesOn() end
    if not b.pairs then return ns.LayerOn(b.group, b.key) end
    for _, gk in ipairs(b.pairs) do
        if ns.LayerOn(gk[1], gk[2]) then return true end
    end
    return false
end

local function ToggleClick(b)
    if b.def and b.def.click then
        b.def.click()
        return
    end
    if b.id == "book" then
        if ns.ToggleNotebook then ns.ToggleNotebook() end
        return
    end
    if b.id == "quill" then
        if ns.QuillToggle then ns.QuillToggle() end
        return
    end
    if b.id == "objview" then
        ns.SetObjectives(not ns.ObjectivesOn())
        return
    end
    if not b.pairs then
        ns.ToggleLayer(b.group, b.key)
        return
    end
    local want = not ToggleOn(b)
    for _, gk in ipairs(b.pairs) do
        if ns.LayerOn(gk[1], gk[2]) ~= want then ns.ToggleLayer(gk[1], gk[2]) end
    end
end

local SPACING = 2

local toggleStrip, toggleButtons = nil, {}

-- in the row by the X: shown and not moved away (hold to move, MapControls)
local function InRow(b)
    return b and b:IsShown() and not ns.ButtonMoved(b) or false
end

local function RefreshToggles()
    for _, b in ipairs(toggleButtons) do
        local on = ToggleOn(b)  -- (as you see it: a profile may decide it)
        -- (a file's icon can come out empty when the strip is built, set again it
        -- shows: ns.SetIconArt tries again; here too, whenever it's empty. Its cut
        -- is StyleButton's, kept)
        if b.iconPath:find("\\", 1, true) and not b.icon:GetTexture() then
            local l, t, _, bt, r = b.icon:GetTexCoord()
            b.icon:SetTexture(b.iconPath)
            b.icon:SetTexCoord(l, r, t, bt)
        end
        b.icon:SetDesaturated(not on)
        if ns.db.toggles.style == "plain" then
            b.icon:SetVertexColor(1, 1, 1)
            b.icon:SetAlpha(on and 1 or 0.45)
        else
            local v = on and 1 or 0.55
            b.icon:SetVertexColor(v, v, v)
            b.icon:SetAlpha(1)
        end
        -- (Fisherman's mode, on: its fish in the header's colour for the map on view, the wash's for
        -- your skill there; soft ink brown where the header has no fish. "Maybe make it the same
        -- color", the user 2026-11-17)
        if on and b.id == "fishing" then
            local map = BattlefieldMapFrame
            local c = ns.FishingTint and map and ns.FishingTint(map:GetMapID()) or { 0.6, 0.56, 0.48 }
            b.icon:SetVertexColor(c[1], c[2], c[3])
        end
    end
end
ns.RefreshToggles = RefreshToggles

-- the look of one button: "square" (a thin dark-gold edge) or "plain" (the
-- icon alone). (Anything else, such as the removed "framed" from an old
-- setup, is drawn square.)
local function StyleButton(b, style, size)
    b:SetSize(size, size)
    b.icon:ClearAllPoints()
    b:SetBackdrop(nil)
    local isIcon = b.iconPath:find("\\Icons\\") ~= nil
    -- (b.iconCoords: one icon cut from a sheet, the town view button's)
    local c = b.iconCoords or (isIcon and { 0.08, 0.92, 0.08, 0.92 }) or { 0, 1, 0, 1 }
    if style == "plain" then
        b.icon:SetAllPoints()
        b.icon:SetTexCoord(unpack(c))
    else
        b.icon:SetPoint("TOPLEFT", 2, -2)
        b.icon:SetPoint("BOTTOMRIGHT", -2, 2)
        b.icon:SetTexCoord(unpack(c))
        b:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 8,
                        bgFile = "Interface\\Buttons\\WHITE8X8", insets = { left = 2, right = 2, top = 2, bottom = 2 } })
        b:SetBackdropColor(0, 0, 0, 0.7)
        b:SetBackdropBorderColor(0.75, 0.6, 0.3)
    end
end

-- Where the strip goes: along an edge (top, bottom: a row; left, right: a
-- column), from one end of it ("start" = left / top, "last" = right / bottom),
-- inside the map or just outside it. Settings toggles.edge/from/side; the
-- older single toggles.where is read when those aren't set yet.
local OLD_WHERE = {
    topright = { "top", "last" }, topleft = { "top", "start" },
    bottomleft = { "bottom", "start" }, bottomright = { "bottom", "last" },
    left = { "left", "start" }, right = { "right", "start" },
}

local function TogglePlace(c)
    local old = OLD_WHERE[c.where] or OLD_WHERE.topright
    local edge, from = c.edge or old[1], c.from or old[2]
    local side = c.side or "inside"
    local row = edge == "top" or edge == "bottom"
    -- the strip's corner the buttons start from, and which way they grow
    local point, dx, dy
    if row then
        point = edge:upper() .. (from == "start" and "LEFT" or "RIGHT")
        dx, dy = from == "start" and 1 or -1, 0
    else
        point = (from == "start" and "TOP" or "BOTTOM") .. edge:upper()
        dx, dy = 0, from == "start" and -1 or 1
    end
    return edge, from, side, point, dx, dy
end

-- Docked, the map sits in the screen's corner: a strip outside its top or right has no room
-- there, so it goes outside the left. Only for now: the setting stays, and undocked it's back.
-- (A strip or button held and moved stays where it was put.)
local function TogglePlaceNow(c)
    local edge, from, side = TogglePlace(c)
    if side == "outside" and (edge == "top" or edge == "right") and ns.Docked and ns.Docked() then
        return TogglePlace({ edge = "left", from = edge == "right" and from or "start", side = side })
    end
    return TogglePlace(c)
end

-- for the options: the ends of the chosen edge, by name
function ns.ToggleFromChoices()
    local edge = TogglePlace(ns.db.toggles)
    if edge == "top" or edge == "bottom" then
        return { { "start", "The left end" }, { "last", "The right end" } }
    end
    return { { "start", "The top end" }, { "last", "The bottom end" } }
end
function ns.TogglePlaceSetting(key)
    return function() return (select(key == "edge" and 1 or 2, TogglePlace(ns.db.toggles))) end,
           function(v)
               ns.db.toggles[key] = v
               ns.OnSettingChanged("toggles", key)
           end
end

local LayoutTogglesNow
-- (an error here would silently leave no buttons at all: say it in chat, once)
local layoutError
local function LayoutToggles()
    local ok, err = ns.Safe("Options LayoutToggles", LayoutTogglesNow)
    if not ok and err ~= layoutError then
        layoutError = err
        ns.Log("toggle buttons: " .. tostring(err))
    end
end

-- for /bfi buttons
function ns.ToggleInfo()
    local function Describe(f, name)
        if not f then return name .. ": not made" end
        local p, rel, rp, x, y = f:GetPoint(1)
        return string.format("%s: shown %s, visible %s, alpha %.2f, size %dx%d, scale %.2f, level %d, at %s of %s %s (%d, %d)",
            name, tostring(f:IsShown()), tostring(f:IsVisible()), f.GetEffectiveAlpha and f:GetEffectiveAlpha() or f:GetAlpha(),
            f:GetWidth(), f:GetHeight(), f:GetEffectiveScale(), f:GetFrameLevel(),
            tostring(p), rel and (rel.GetName and rel:GetName() or "a frame") or "nothing", tostring(rp), x or 0, y or 0)
    end
    local n = 0
    for _, b in ipairs(toggleButtons) do if b:IsShown() then n = n + 1 end end
    return Describe(quickButton, "gear") .. "\n" .. Describe(toggleStrip, "strip") ..
        string.format("\n%d of %d buttons on; style %s, size %s, where %s, fade %s (%s%%); last error: %s",
            n, #toggleButtons, tostring(ns.db.toggles.style), tostring(ns.db.toggles.size),
            table.concat({ select(1, TogglePlace(ns.db.toggles)) }, " ", 1, 4),
            tostring(ns.db.toggles.fadeOut), tostring(ns.db.toggles.fadeAlpha), tostring(layoutError))
end

LayoutTogglesNow = function()
    if not toggleStrip then return end
    local map = BattlefieldMapFrame
    local c = ns.db.toggles
    local size = c.size or 16
    local edge, from, side, point, dx, dy = TogglePlaceNow(c)
    local n = 0
    local byId = {}
    for _, b in ipairs(toggleButtons) do byId[b.id] = b end
    for _, id in ipairs(ns.ToggleOrder()) do
        local b = byId[id]
        local on = c.list[id] and true or false
        b:SetShown(on)
        if on then
            StyleButton(b, c.style, size)
            if not ns.PlaceMoved(b) then  -- (taken out of the row: where it was put)
                b:ClearAllPoints()
                b:SetPoint(point, toggleStrip, point, n * (size + SPACING) * dx, n * (size + SPACING) * dy)
                n = n + 1
            end
        end
    end
    -- the + in the next place along, its cross about half the button's size
    local add = toggleStrip.add
    if add then
        add:SetSize(size, size)
        add:ClearAllPoints()
        add:SetPoint(point, toggleStrip, point, n * (size + SPACING) * dx, n * (size + SPACING) * dy)
        local s = math.max(8, math.floor(size * 0.6 + 0.5))
        add.plus:SetSize(s, s)
        n = n + 1
    end
    local long = math.max(1, n * (size + SPACING))
    toggleStrip:SetSize(dx ~= 0 and long or size, dy ~= 0 and long or size)
    -- the gear: the same size and look as the toggle buttons
    if quickButton and quickButton.icon then StyleButton(quickButton, c.style, size) end
    if townButton and townButton.icon then StyleButton(townButton, c.style, size) end
    if cityButton and cityButton.icon then StyleButton(cityButton, c.style, size) end
    if dockButton and dockButton.icon then StyleButton(dockButton, c.style, size) end
    if ns.RefreshViewGlow then ns.RefreshViewGlow() end  -- (sized to the buttons)

    toggleStrip:ClearAllPoints()
    local area = map and (map.ScrollContainer or map)
    local gear = InRow(quickButton)
    -- the leftmost of the gear and the town / city view and dock buttons beside it
    local leftmost = InRow(dockButton) and dockButton
        or InRow(cityButton) and cityButton
        or InRow(townButton) and townButton or (gear and quickButton)
    -- (offsets in the strip's own units; it's counter-scaled like the gear)
    if ns.PlaceMoved(toggleStrip) then
        -- (held and moved: where it was put)
    elseif side == "inside" and edge == "top" and from == "last" and leftmost then
        -- left of the gear (and the town view button), as before
        toggleStrip:SetPoint("RIGHT", leftmost, "LEFT", -4, 0)
    elseif side == "outside" and map then
        -- just beyond the map's edge: the strip's opposite side against it,
        -- e.g. along the top, its bottom corner on the map's top corner
        local OPP = { TOP = "BOTTOM", BOTTOM = "TOP", LEFT = "RIGHT", RIGHT = "LEFT" }
        local mine = point:gsub(edge:upper(), OPP[edge:upper()])
        local ox = edge == "left" and -4 or edge == "right" and 4 or 0
        local oy = edge == "top" and 4 or edge == "bottom" and -4 or 0
        toggleStrip:SetPoint(mine, map, point, ox, oy)
    elseif area then
        local inX = (point:find("LEFT") and 6 or -6)
        local inY = (point:find("TOP") and -6 or 6)
        -- (clear of a soft edge's fade)
        if ns.SoftEdgeInset then
            local ix, iy = ns.SoftEdgeInset()
            inX = inX + (point:find("LEFT") and ix or -ix)
            inY = inY + (point:find("TOP") and -iy or iy)
        end
        if point == "TOPRIGHT" then
            -- clear of the close X and the gear: a row starts left of them, a
            -- column below them
            if edge == "top" then inX = -28 else inY = gear and -28 - 6 or -28 end
            -- (and of the big map's shrink button beside the X)
            local big = ns.bigMapButton
            if edge == "top" and InRow(big) then inX = inX - big:GetWidth() end
        end
        toggleStrip:SetPoint(point, area, point, inX, inY)
    end
    RefreshToggles()
end
ns.LayoutToggles = LayoutToggles

-- the mouse is on the map or on its toggle buttons (which can sit outside it):
-- what the fades go by
function ns.MouseOnMap(map)
    -- (collapsed, Collapse.lua: only the strip that's left)
    local inset = ns.CollapsedInset and ns.CollapsedInset() or 0
    return map:IsMouseOver(0, inset, 0, 0) or (toggleStrip and toggleStrip:IsVisible() and toggleStrip:IsMouseOver()) or false
end

-- Townsfolk menu (shift-click the townsfolk toggle button) ---------------------

-- Which kinds of townsfolk show, from the map: a small menu of the groups
-- (trainers, services, vendors), each opening a list to tick, with icons.
-- It changes the list in use right now: town view's or city view's own in a
-- town or capital that has one (ns.TownsfolkSettings), else the map's.
local tfMenu, tfSub
local TF_TRAINERS = { ["Class Trainer"] = true, ["Weapon Master"] = true, ["Portal Trainer"] = true }
local PROFESSION_ICON = "Interface\\Icons\\Trade_BlackSmithing"

-- the list in use, the settings group it's saved in, and where that is
local function ActiveTownsfolk()
    local t = ns.TownsfolkSettings and ns.TownsfolkSettings() or ns.db.townsfolk
    if t == ns.db.cityView then return t, "cityView", "in a city" end
    if t == ns.db.townView then return t, "townView", "in town" end
    return t, "townsfolk", "on the map"
end

local function MenuFrame(width)
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    ns.AddonWindow(f)
    f:SetFrameStrata("FULLSCREEN_DIALOG")
    f:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8",
                    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
                    insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    f:SetBackdropColor(0.07, 0.05, 0.03, 0.96)
    f:SetBackdropBorderColor(0.75, 0.6, 0.35)
    f:SetWidth(width)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f.rows = {}
    f:Hide()
    return f
end

-- row i of a menu: a tick, its words, an icon or an arrow at its end
local function MenuRow(f, i, top)
    local r = f.rows[i]
    if not r then
        r = CreateFrame("Button", nil, f)
        r:SetHeight(20)
        r.check = r:CreateTexture(nil, "OVERLAY")
        r.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
        r.check:SetSize(16, 16)
        r.check:SetPoint("LEFT", 2, 0)
        r.text = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        r.text:SetPoint("LEFT", 20, 0)
        r.text:SetJustifyH("LEFT")
        r.icon = r:CreateTexture(nil, "OVERLAY")
        r.icon:SetSize(16, 16)
        r.icon:SetPoint("RIGHT", -4, 0)
        r.arrow = r:CreateTexture(nil, "OVERLAY")
        r.arrow:SetTexture("Interface\\ChatFrame\\ChatFrameExpandArrow")
        r.arrow:SetSize(11, 11)
        r.arrow:SetPoint("RIGHT", -4, 0)
        r:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        f.rows[i] = r
    end
    r:ClearAllPoints()
    r:SetPoint("TOPLEFT", 4, top - (i - 1) * 20)
    r:SetPoint("TOPRIGHT", -4, top - (i - 1) * 20)
    r:SetScript("OnClick", nil)
    r:SetScript("OnEnter", nil)
    r.check:Hide()
    r.icon:Hide()
    r.arrow:Hide()
    r:Show()
    return r
end

-- the ticks of one group: { label, icon, key }, or a "myProfessionsOnly" row
local function GroupItems(name)
    local types = ns.TOWNSFOLK_TYPES or { services = {}, vendors = {} }
    local items = {}
    if name == "Trainers" then
        items[#items + 1] = { "Profession trainers", PROFESSION_ICON, "professions" }
        items[#items + 1] = { "   only your professions", nil, nil, "myProfessionsOnly" }
        for _, t in ipairs(types.services) do
            if TF_TRAINERS[t.key] then items[#items + 1] = { t.label, t.icon, t.key } end
        end
    elseif name == "Services" then
        for _, t in ipairs(types.services) do
            if not TF_TRAINERS[t.key] then items[#items + 1] = { t.label, t.icon, t.key } end
        end
    else
        for _, t in ipairs(types.vendors) do items[#items + 1] = { t.label, t.icon, t.key } end
    end
    return items
end

local function FillSub(name, row)
    local list, group = ActiveTownsfolk()
    local items = GroupItems(name)
    for i, it in ipairs(items) do
        local r = MenuRow(tfSub, i, -4)
        r.text:SetText(it[1])
        local function On()
            if it[4] then return list[it[4]] end
            return list.types[it[3]]
        end
        r.check:SetShown(On() and true or false)
        if it[2] then
            r.icon:SetTexture(it[2])
            r.icon:Show()
        end
        r:SetScript("OnClick", function()
            if it[4] then
                list[it[4]] = not list[it[4]]
                ns.OnSettingChanged(group, it[4])
            else
                list.types[it[3]] = (not list.types[it[3]]) or nil
                ns.OnSettingChanged(group, "types")
            end
            FillSub(name, row)  -- (the ticks again)
        end)
    end
    for i = #items + 1, #tfSub.rows do tfSub.rows[i]:Hide() end
    tfSub:SetHeight(#items * 20 + 8)
    tfSub:ClearAllPoints()
    tfSub:SetPoint("TOPLEFT", row, "TOPRIGHT", 6, 4)
    tfSub.group = name
    tfSub:Show()
end

local function CloseTownsfolkMenu()
    if tfMenu then tfMenu:Hide() end
    if tfSub then tfSub:Hide() end
end

function ns.ShowTownsfolkMenu(anchor)
    if not tfMenu then
        tfMenu, tfSub = MenuFrame(170), MenuFrame(190)
        tfMenu.title = tfMenu:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        tfMenu.title:SetPoint("TOPLEFT", 10, -8)
        -- a click anywhere else closes it
        tfMenu:SetScript("OnEvent", function()
            if not (tfMenu:IsMouseOver() or tfSub:IsMouseOver()) then CloseTownsfolkMenu() end
        end)
        tfMenu:SetScript("OnShow", function() pcall(tfMenu.RegisterEvent, tfMenu, "GLOBAL_MOUSE_DOWN") end)
        tfMenu:SetScript("OnHide", function()
            pcall(tfMenu.UnregisterEvent, tfMenu, "GLOBAL_MOUSE_DOWN")
            tfSub:Hide()
        end)
        if BattlefieldMapFrame then BattlefieldMapFrame:HookScript("OnHide", CloseTownsfolkMenu) end
    end
    if tfMenu:IsShown() then CloseTownsfolkMenu() return end
    local _, _, where = ActiveTownsfolk()
    tfMenu.title:SetText("Townsfolk " .. where)
    for i, name in ipairs({ "Trainers", "Services", "Vendors" }) do
        local r = MenuRow(tfMenu, i, -24)
        r.text:SetText(name)
        r.arrow:Show()
        r:SetScript("OnEnter", function() FillSub(name, r) end)
        r:SetScript("OnClick", function() FillSub(name, r) end)
    end
    tfMenu:SetHeight(3 * 20 + 30)
    tfMenu:ClearAllPoints()
    tfMenu:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -4)
    tfSub:Hide()
    tfMenu:Show()
end

-- what holding a toggle button does, for its tooltip
function ns.ToggleMoveHints(b)
    if ns.ButtonMoved(b) then return { { "Hold", "move it" }, { "Hold, right-click", "back in the row" } } end
    return { { "Hold", "move the row" }, { "Shift + hold", "take it out of the row" } }
end

local function BuildToggleStrip(map)
    toggleStrip = CreateFrame("Frame", nil, map)
    toggleStrip:SetFrameLevel(quickButton:GetFrameLevel())
    for _, t in ipairs(TOGGLES) do
        local b = CreateFrame("Button", nil, toggleStrip, "BackdropTemplate")
        -- (t[5]: the settings group, when it isn't the id)
        b.id, b.group, b.key, b.iconPath = t[1], t[5] or t[1], t[2], t[3]
        b.pairs = t[7]
        -- (t.click / t.right / t.lit / t.tip: a button another file adds to ns.TOGGLES, such as the Lab's
        -- waybook, Lab\Road.lua; it says itself what a click does and what the tooltip shows)
        b.def = t
        b.icon = b:CreateTexture(nil, "ARTWORK")
        -- (an atlas: keep its cut, StyleButton sets the coords again)
        b.iconCoords = ns.SetIconArt(b, b.icon, t[3])
        b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
        b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        b:SetScript("OnClick", function(_, button)
            if button == "RightButton" then
                -- its settings: the page it lives on, the option marked
                GameTooltip:Hide()
                if t.right then
                    t.right(b)
                    return
                end
                if b.id == "book" then
                    ns.BookMenu()
                    return
                end
                if b.id == "objview" then
                    ns.ToggleOptions("quests")
                    return
                end
                ns.ShowOption(b.group, b.key)
                return
            end
            -- shift-click townsfolk: which kinds, in a menu
            -- shift-click ink: the drawing bar (Ink.lua)
            if b.id == "ink" and IsShiftKeyDown() then
                if ns.ToggleInkBar then ns.ToggleInkBar() end
                return
            end
            if b.id == "townsfolk" and IsShiftKeyDown() then
                GameTooltip:Hide()
                ns.ShowTownsfolkMenu(b)
                return
            end
            ToggleClick(b)
            RefreshToggles()
            if GameTooltip:IsOwned(b) then b:GetScript("OnEnter")(b) end
        end)
        b:SetScript("OnEnter", function()
            GameTooltip:SetOwner(b, "ANCHOR_TOP")
            GameTooltip:AddLine(t[4])
            if t.tip then
                t.tip(b)
                ns.Hints({ { "Click", "open it" }, unpack(ns.ToggleMoveHints(b)) })
                GameTooltip:Show()
                return
            end
            local key = ns.ActiveProfileKey and ns.ActiveProfileKey()
            local label = key and ns.PROFILE_LABELS and ns.PROFILE_LABELS[key]
            if b.id == "book" then
                GameTooltip:AddLine(ns.BookKindName(ns.db.notebook.kind), 1, 1, 1)
                GameTooltip:AddLine("Keep it your way: story, notes or blank.", 0.7, 0.7, 0.7, true)
                ns.Hints({ { "Click", "open it" }, { "Right-click", "more" }, unpack(ns.ToggleMoveHints(b)) })
                GameTooltip:Show()
                return
            elseif b.id == "quill" then
                -- (not a layer: no profile)
            elseif b.key == "shown" and key == "combat" then
                -- (a click in a fight is a plain one: nothing to say)
            elseif b.key == "shown" and label and ns.db.toggles.saveToProfile and ns.ProfileOverrides(b.group) then
                GameTooltip:AddLine("Your click is saved in the " .. label .. " profile.", 0.7, 0.7, 0.7, true)
            elseif b.key == "shown" and ns.ProfileOverrides(b.group) then
                GameTooltip:AddLine("The " .. ns.ProfileOverrides(b.group) .. " profile decides this here; your click wins until you leave it.", 0.7, 0.7, 0.7, true)
            end
            ns.Hints({ { "Click", b.id == "quill" and (ns.QuillOut() and "put it down" or "take it up") or "on or off" },
                       b.id == "townsfolk" and { "Shift-click", "filter townsfolk" } or nil,
                       b.id == "ink" and { "Shift-click", "the quill" } or nil,
                       { "Right-click", "its settings" }, unpack(ns.ToggleMoveHints(b)) })
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        toggleButtons[#toggleButtons + 1] = b
    end

    -- a faint gold + after the last button: to the page where you pick and
    -- order them (LayoutTogglesNow places it)
    local add = CreateFrame("Button", nil, toggleStrip)
    add.plus = add:CreateTexture(nil, "ARTWORK")
    add.plus:SetTexture(ns.MEDIA .. "AddButton")
    add.plus:SetPoint("CENTER")
    add:SetAlpha(0.45)
    add:SetScript("OnEnter", function()
        add:SetAlpha(1)
        GameTooltip:SetOwner(add, "ANCHOR_TOP")
        GameTooltip:AddLine("Add or manage buttons")
        GameTooltip:Show()
    end)
    add:SetScript("OnLeave", function()
        add:SetAlpha(0.45)
        GameTooltip:Hide()
    end)
    add:SetScript("OnClick", function()
        GameTooltip:Hide()
        ns.ShowOption("toggles", "order")
    end)
    toggleStrip.add = add

    -- fade the gear, the strip (and the close X, if you like) while the mouse
    -- isn't over the map; the frame opacity (ns.FrameAlpha) comes on top
    local alpha, shown = 1, nil
    local sinceRefresh = 0
    local fader = CreateFrame("Frame")
    fader:SetScript("OnUpdate", function(_, dt)
        if not map:IsShown() then return end
        -- a profile coming or going changes what's on: keep the buttons honest
        sinceRefresh = sinceRefresh + dt
        if sinceRefresh >= 1 then
            sinceRefresh = 0
            RefreshToggles()
        end
        local c = ns.db.toggles
        local want = 1
        if c.fadeOut and not (ns.MouseOnMap(map) or (quickPanel and quickPanel:IsShown())) then
            want = (c.fadeAlpha or 0) / 100
        end
        if alpha ~= want then
            local step = dt * 4
            alpha = math.abs(want - alpha) <= step and want or alpha + (want > alpha and step or -step)
        end
        -- (clear view: only with the mouse on the map, ClearView.lua)
        local cv = ns.ClearViewButtonAlpha and ns.db.clearView.on and ns.db.clearView.buttons == "hover"
                   and ns.ClearViewButtonAlpha() or 1
        -- (not the border's and header's opacity any more: the buttons have a fading of their own, "Fade when
        -- the mouse isn't on the map", and two dimmers on one button was a setting twice. 2026-11-15)
        local a = alpha * cv
        if a ~= shown then
            shown = a
            toggleStrip:SetAlpha(a)
            if quickButton then quickButton:SetAlpha(a) end
            if townButton then townButton:SetAlpha(a) end
            if cityButton then cityButton:SetAlpha(a) end
            if dockButton then dockButton:SetAlpha(a) end
        end
        local close = map.BorderFrame and map.BorderFrame.CloseButton
        if close then close:SetAlpha((c.fadeClose and alpha or 1) * cv) end
        if ns.bigMapButton then ns.bigMapButton:SetAlpha((c.fadeClose and alpha or 1) * cv) end
    end)
    LayoutToggles()
end

-- The map's close X and our buttons keep their size on screen whatever the map's
-- scale: each is scaled by 1 / the map's scale (their parent is the map).
function ns.ApplyChromeScale()
    local map = BattlefieldMapFrame
    if not map then return end
    local inv = ns.AddonScale() / math.max(0.1, map:GetScale())
    local close = map.BorderFrame and map.BorderFrame.CloseButton
    -- (the two red ones have a size of their own, toggles.redScale: the user, 2026-11-19)
    local red = inv * math.max(0.3, math.min(3, tonumber(ns.db.toggles.redScale) or 1))
    if close then close:SetScale(red) end
    if ns.closeHome then ns.closeHome:SetScale(red) end
    if ns.bigMapButton then ns.bigMapButton:SetScale(red) end
    if quickButton then quickButton:SetScale(inv) end
    if townButton then townButton:SetScale(inv) end
    if cityButton then cityButton:SetScale(inv) end
    if dockButton then dockButton:SetScale(inv) end
    if toggleStrip then toggleStrip:SetScale(inv) end
    ns.ApplyButtonLevels()
    if ns.ScaleHeader then ns.ScaleHeader() end  -- (ZoneName; after the X's level)
end

-- and they stay above whatever covers the map (the dungeon map, the cave view):
-- ns.ButtonLevel, set again each time the map shows
function ns.ApplyButtonLevels()
    local map = BattlefieldMapFrame
    if not map then return end
    local level = ns.ButtonLevel(map)
    -- (the border's strata, not the map's: the border is the higher one, and the X under it went.
    -- Docked too, the higher of the two: the map is raised over the minimap there, and the border
    -- (HIGH, takes the mouse) lay over a strip moved out past the map's left edge, the user 2026-11-14)
    local ORDER = { BACKGROUND = 1, LOW = 2, MEDIUM = 3, HIGH = 4, DIALOG = 5, FULLSCREEN = 6,
                    FULLSCREEN_DIALOG = 7, TOOLTIP = 8 }
    local strata = (map.BorderFrame or map):GetFrameStrata()
    if (ORDER[map:GetFrameStrata()] or 0) > (ORDER[strata] or 0) then strata = map:GetFrameStrata() end
    local d = ns.debugFrames
    local close = map.BorderFrame and map.BorderFrame.CloseButton
    for _, f in ipairs({ close, ns.bigMapButton, quickButton, townButton, cityButton, dockButton,
                         d.coords, d.coordsCursor, d.clock, d.dockMapOnly }) do
        -- (a clock off the map isn't one of its buttons: Clock.lua keeps it in the map's layer, under the game's
        -- windows. Lifted here to the border's HIGH, it lay over the quest window after the world map, the user
        -- 2026-11-22)
        if f == d.clock and ns.ClockFree and ns.ClockFree() then f = nil end
        -- (undocked, their strata too: docking lays the map's parts in other stratas, and one
        -- left under the map after undocking wasn't helped by its level)
        if f and strata and f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
        if f and f:GetFrameLevel() ~= level then f:SetFrameLevel(level) end
    end
    if toggleStrip then
        if strata and toggleStrip:GetFrameStrata() ~= strata then toggleStrip:SetFrameStrata(strata) end
        toggleStrip:SetFrameLevel(level)
        for _, b in ipairs({ toggleStrip:GetChildren() }) do b:SetFrameLevel(level + 1) end
    end
end

-- Town view and city view on/off in one click, beside the gear rather than
-- among the toggles: town view all of it (townView.enabled: its zoom, pin
-- sizes, townsfolk list and profile), city view its zoom to the whole capital
-- (cityView.zoom). Icons: the map's town icon, the player's faction crest.
-- A golden glow while it's at work (active); the tooltip says where you are.
local function PlaceName()
    local sub = ns.CurrentSubZone and ns.CurrentSubZone() or ""
    return sub ~= "" and sub or GetRealZoneText() or ""
end
local VIEW_BUTTONS = {
    town = { group = "townView", key = "enabled",
             active = function() return ns.InTownView and ns.InTownView() end,
             status = function()
                 if ns.IsInTown and ns.IsInTown() and not (ns.InCityView and ns.InCityView()) then
                     return "In town: " .. PlaceName()
                 end
                 return "Not in town"
             end },
    city = { group = "cityView", key = "zoom",
             active = function() return ns.db.cityView.zoom and ns.InCityView and ns.InCityView() end,
             status = function()
                 return (ns.InCityView and ns.InCityView()) and "In city: " .. (GetRealZoneText() or "") or "Not in a city"
             end },
    -- (minimap replacement, Dock.lua: the same kind of button, though not a view)
    dock = { group = "dock", key = "on",
             active = function() return ns.Docked and ns.Docked() end,
             status = function()
                 if ns.db.dock.on then
                     return (ns.Docked and ns.Docked()) and "Docked over the minimap" or "Docks when combat ends"
                 end
                 return (ns.Docked and ns.Docked()) and "Undocks when combat ends" or "Not docked"
             end },
}
local function BuildViewButton(map, id)
    local v = VIEW_BUTTONS[id]
    local b = CreateFrame("Button", nil, map, "BackdropTemplate")
    b:SetSize(13, 13)
    b:SetFrameLevel(quickButton:GetFrameLevel())
    b.view = v
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.iconPath = ns.ToggleIcon(id)
    b.iconCoords = ns.SetIconArt(b, b.icon, b.iconPath)
    b.glow = b:CreateTexture(nil, "BACKGROUND", nil, -8)
    b.glow:SetTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    b.glow:SetBlendMode("ADD")
    b.glow:SetVertexColor(1, 0.8, 0.3, 0.9)
    b.glow:SetPoint("CENTER", b.icon, "CENTER")
    b.glow:Hide()
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            GameTooltip:Hide()
            ns.ShowOption(v.group, v.key)
            return
        end
        ns.db[v.group][v.key] = not ns.db[v.group][v.key]
        ns.OnSettingChanged(v.group, v.key)
        if GameTooltip:IsOwned(b) then b:GetScript("OnEnter")(b) end
    end)
    b:SetScript("OnEnter", function()
        GameTooltip:SetOwner(b, "ANCHOR_LEFT")
        GameTooltip:AddLine(v.status(), 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    return b
end

function ns.SetupQuickButton(map)
    -- built like the toggle buttons, so it takes their size and look (LayoutToggles)
    quickButton = CreateFrame("Button", nil, map, "BackdropTemplate")
    quickButton:SetSize(13, 13)
    local border = map.BorderFrame
    local close = border and border.CloseButton
    if close then
        quickButton:SetPoint("RIGHT", close, "LEFT", -2, 0)
    else
        quickButton:SetPoint("TOPRIGHT", map, "TOPRIGHT", -26, -4)
    end
    -- above the border art, but not parented to it: the border fades with the map's opacity;
    -- and above the dungeon map and cave view, which cover the map's pins
    -- (ns.ButtonLevel). The town / city / dock buttons and the toggle strip take
    -- this level too.
    quickButton:SetFrameLevel(ns.ButtonLevel(map))

    local b = quickButton
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    -- the world map's slim gear where the client has it, else the gear icon
    b.iconPath = "Interface\\WorldMap\\Gear_64Grey"
    if b.icon:SetTexture(b.iconPath) == false then
        b.iconPath = "Interface\\Icons\\INV_Misc_Gear_01"
        b.icon:SetTexture(b.iconPath)
    end
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    quickButton:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    quickButton:SetScript("OnClick", function(_, button)
        if button == "RightButton" then
            -- the settings window
            GameTooltip:Hide()
            quickPanel:Hide()
            ns.ToggleOptions()
            return
        end
        quickPanel:SetShown(not quickPanel:IsShown())
    end)
    quickButton:SetScript("OnEnter", function()
        GameTooltip:SetOwner(quickButton, "ANCHOR_LEFT")
        GameTooltip:AddLine("Waymark")
        GameTooltip:AddLine("Quick options", 1, 1, 1)
        ns.Hints({ { "Click", "quick options" }, { "Right-click", "settings" }, { "Hold", "move it (any map button)" } })
        GameTooltip:Show()
    end)
    quickButton:SetScript("OnLeave", function() GameTooltip:Hide() end)

    BuildQuickPanel(map)
    townButton = BuildViewButton(map, "town")
    cityButton = BuildViewButton(map, "city")
    dockButton = BuildViewButton(map, "dock")
    BuildToggleStrip(map)
    -- press and hold to move (MapControls); a toggle button takes its strip along,
    -- placed by the corner it grows from
    ns.HoldToMove(quickButton, "gear")
    ns.HoldToMove(townButton, "town")
    ns.HoldToMove(cityButton, "city")
    ns.HoldToMove(dockButton, "dock")
    local stripPoint = function() return (select(4, TogglePlace(ns.db.toggles))) end
    for _, b in ipairs(toggleButtons) do
        ns.HoldToMove(b, "toggles", toggleStrip, stripPoint)
        b.bfiMoveKey = "toggle:" .. b.id  -- (its own place, once Shift + hold takes it out of the row)
    end
    ns.HoldToMove(toggleStrip.add, "toggles", toggleStrip, stripPoint)
    ns.debugFrames.gear, ns.debugFrames.toggleStrip = quickButton, toggleStrip
    ns.debugFrames.townButton, ns.debugFrames.cityButton = townButton, cityButton
    ns.debugFrames.dockButton = dockButton
    map:HookScript("OnShow", ns.ApplyChromeScale)
    ns.UpdateQuickButton()
    ns.ApplyChromeScale()
end

-- the town and city view buttons' glow: on while that view is at work (Town.lua
-- calls this when you walk into or out of a town); the dock button's while docked
function ns.RefreshViewGlow()
    for _, b in ipairs({ townButton, cityButton, dockButton }) do
        if b then
            local w = b:GetWidth()
            b.glow:SetSize(w * 1.9, w * 1.9)
            b.glow:SetShown(b.view.active() and true or false)
        end
    end
end

-- what our buttons line up left of: the map's shrink / grow arrow (MapControls),
-- else the close X, else (both moved away) where the X would be
local function RightOfButtons()
    local big = ns.bigMapButton
    if InRow(big) then return big end
    -- (the two red buttons hidden, toggles.hideRed: up against where the X's right edge was)
    if ns.db.toggles.hideRed and ns.closeHome and ns.closeHome.edge then return ns.closeHome.edge end
    local close = BattlefieldMapFrame.BorderFrame and BattlefieldMapFrame.BorderFrame.CloseButton
    if close and not ns.ButtonMoved(close) then return close end
    return ns.closeHome
end

-- the town and city view buttons (and the dock button): on in colour, off greyed
-- out; in a row left of the gear (town view nearest it), or where the gear would be
local function RefreshViewButtons()
    local close = RightOfButtons()
    local right = InRow(quickButton) and quickButton
    for _, b in ipairs({ townButton, cityButton, dockButton }) do
        local on = ns.db[b.view.group][b.view.key]
        b.icon:SetDesaturated(not on)
        b.icon:SetVertexColor(on and 1 or 0.6, on and 1 or 0.6, on and 1 or 0.6)
        b:ClearAllPoints()
        if ns.PlaceMoved(b) then
            -- (held and moved: out of the row)
        elseif right then
            b:SetPoint("RIGHT", right, "LEFT", -3, 0)
        elseif close then
            b:SetPoint("RIGHT", close, "LEFT", -2, 0)
        else
            b:SetPoint("TOPRIGHT", BattlefieldMapFrame, "TOPRIGHT", -26, -4)
        end
        if InRow(b) then right = b end
    end
    ns.RefreshViewGlow()
end

function ns.HideQuickPanel()
    if quickPanel then quickPanel:Hide() end
end
-- (the world map's cog, Shift-click: the quick options, as the map's gear opens them. The user, 2026-11-27: "Add
-- shift-click to worldmap cog for quick-settings panel.")
function ns.ToggleQuickPanel()
    if quickPanel then quickPanel:SetShown(not quickPanel:IsShown()) end
end

function ns.UpdateQuickButton()
    if not quickButton then return end
    -- (mapButtons: all of them at once, over each one's own switch)
    local all = ns.db.mapButtons ~= false
    quickButton:SetShown(all and ns.db.quickButton and true or false)
    local right = RightOfButtons()
    if not ns.PlaceMoved(quickButton) and right then
        quickButton:ClearAllPoints()
        quickButton:SetPoint("RIGHT", right, "LEFT", -2, 0)
    end
    if townButton then
        townButton:SetShown(all and ns.db.townButton and true or false)
        cityButton:SetShown(all and ns.db.cityButton and true or false)
        -- (the dock button is gone from the map: the header's right-click menu docks)
        dockButton:SetShown(false)
        RefreshViewButtons()
    end
    if not quickButton:IsShown() then quickPanel:Hide() end
    if toggleStrip then
        toggleStrip:SetShown(all and ns.db.quickToggles ~= false)
        LayoutToggles()
    end
end

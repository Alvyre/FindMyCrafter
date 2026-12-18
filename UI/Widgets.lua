-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Widgets: small UI building blocks and formatters shared by every view (one place for
-- the look of a button, a check box, a crafter row, a class-colored name...).

local ADDON, NS = ...
local L = NS.L

local Widgets = {}
NS.Widgets = Widgets

-- Formatters --------------------------------------------------------------------------

function Widgets.ClassColoredName(name, classFile)
    local color
    if classFile and C_ClassColor and C_ClassColor.GetClassColor then
        color = C_ClassColor.GetClassColor(classFile)
    elseif classFile and RAID_CLASS_COLORS then
        color = RAID_CLASS_COLORS[classFile]
    end
    if color and color.WrapTextInColorCode then return color:WrapTextInColorCode(name or "?") end
    return name or "?"
end

-- "now", "5 min", "3 h", "2 d".
function Widgets.Ago(timestamp)
    if not timestamp then return "" end
    local secs = math.max(0, time() - timestamp)
    if secs < 120 then return L.AGO_NOW end
    if secs < 3600 then return string.format(L.AGO_MINUTES, math.floor(secs / 60)) end
    if secs < 86400 then return string.format(L.AGO_HOURS, math.floor(secs / 3600)) end
    return string.format(L.AGO_DAYS, math.floor(secs / 86400))
end

-- { "frFR", "enUS" } -> "FR EN"
function Widgets.Languages(list)
    local out = {}
    for _, code in ipairs(list or {}) do out[#out + 1] = code:sub(1, 2):upper() end
    return table.concat(out, " ")
end

local SOURCE_COLORS = { addon = "ff40c040", usedIn = "ff40c040", artisanNet = "ff40c040", tradeLink = "ff4da6ff", guild = "ff4da6ff", chat = "ffb0b0b0" }

function Widgets.SourceBadge(source)
    local label = L[string.format("SOURCE_%s", source or "")] or source or ""
    return string.format("|c%s%s|r", SOURCE_COLORS[source] or "ffffffff", label)
end

-- "Alchemy 245" or "Alchemy" when the level is unknown (0).
function Widgets.Profession(catalog, skillLineID, level)
    if not skillLineID then return "" end
    local name = catalog:Name(skillLineID)
    if level and level > 0 then return string.format("%s %d", name, level) end
    return name
end

local function ActiveEditBox()
    if ChatEdit_GetActiveWindow then return ChatEdit_GetActiveWindow() end
    if ChatFrameUtil and ChatFrameUtil.GetActiveWindow then return ChatFrameUtil.GetActiveWindow() end
    return nil
end

-- Opens a whisper to target, with `text` already typed when given. Nothing is sent: the
-- player reads, edits and presses Enter.
function Widgets.Whisper(target, text)
    if not target then return end
    if ChatFrame_SendTell then
        ChatFrame_SendTell(target)
    elseif ChatFrameUtil and ChatFrameUtil.SendTell then
        ChatFrameUtil.SendTell(target)
    elseif ChatFrame_OpenChat then
        ChatFrame_OpenChat(string.format("/w %s %s", target, text or ""))
        return
    end
    local box = text and ActiveEditBox()
    if box and box.Insert then box:Insert(text) end
end

local PROFESSION_FRAMES = { "ProfessionsFrame", "TradeSkillFrame" }

local function ProfessionWindowShown()
    for _, name in ipairs(PROFESSION_FRAMES) do
        local f = _G[name]
        if f and f.IsShown and f:IsShown() then return true end
    end
    return false
end

-- Opens a profession link the way a click in the chat does (its recipe list). The game
-- opens it only when the crafter is online and on our layer. When no window shows, we
-- say so and try again every RETRY_EVERY seconds (layers change), up to RETRY_MAX times,
-- unless the player opens a profession window or clicks another link meanwhile.
local CHECK_DELAY, RETRY_EVERY, RETRY_MAX = 1.5, 20, 15
local attempt = 0  -- id of the current link: a new click cancels the retries of the old one

local function TryOpen(data, link)
    return pcall(SetItemRef, data, link, "LeftButton", DEFAULT_CHAT_FRAME)
end

local function Retry(id, data, link, left)
    if id ~= attempt then return end
    if left <= 0 then
        NS.Print(L.PROFESSION_LINK_GAVE_UP)
        return
    end
    if ProfessionWindowShown() then return end  -- the player opened one: leave it alone
    TryOpen(data, link)
    C_Timer.After(CHECK_DELAY, function()
        if id ~= attempt then return end
        if ProfessionWindowShown() then
            NS.Print(L.PROFESSION_LINK_OPENED)
        else
            C_Timer.After(RETRY_EVERY - CHECK_DELAY, function() Retry(id, data, link, left - 1) end)
        end
    end)
end

function Widgets.OpenTradeLink(link)
    local data = NS.LinkParser.LinkData(link)
    if not data or not SetItemRef then return false end
    attempt = attempt + 1
    local id = attempt
    local ok = TryOpen(data, link)
    if ok and C_Timer then
        C_Timer.After(CHECK_DELAY, function()
            if id ~= attempt or ProfessionWindowShown() then return end
            NS.Print(L.PROFESSION_LINK_OFFLINE, math.floor(RETRY_EVERY * RETRY_MAX / 60))
            C_Timer.After(RETRY_EVERY - CHECK_DELAY, function() Retry(id, data, link, RETRY_MAX) end)
        end)
    end
    return ok
end

-- Stops the retries of the last link (window closed, demo...).
function Widgets.CancelTradeLinkRetries()
    attempt = attempt + 1
end

-- Context menu: one shared frame with a button per entry, closed by a click elsewhere.
-- items: list of { label, fn, disabled, checked, keepOpen }. width: at least 212.
-- keepOpen: the menu stays open after the click (multiple choice lists).
local MENU_ROW = 18
local menu

local function CreateMenu()
    menu = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    menu:SetFrameStrata("TOOLTIP")
    if menu.SetBackdrop then
        menu:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        menu:SetBackdropColor(0, 0, 0, 0.95)
    end
    menu.buttons = {}
    menu:EnableMouse(true)
    tinsert(UISpecialFrames, "FindMyCrafterMenu")
    _G.FindMyCrafterMenu = menu
    pcall(menu.RegisterEvent, menu, "GLOBAL_MOUSE_DOWN")
    menu:SetScript("OnEvent", function(self)
        if not self:IsShown() or not MouseIsOver then return end
        if MouseIsOver(self) or (self.owner and MouseIsOver(self.owner)) then return end
        self:Hide()
    end)
    -- Click catcher: a transparent frame over the whole screen, just under the menu. A
    -- click anywhere outside the menu lands on it and closes the menu. GLOBAL_MOUSE_DOWN
    -- alone is not enough: some clients never send it.
    local catcher = CreateFrame("Button", nil, UIParent)
    catcher:SetAllPoints(UIParent)
    catcher:SetFrameStrata("FULLSCREEN_DIALOG")
    catcher:RegisterForClicks("AnyUp")
    catcher:SetScript("OnClick", function() menu:Hide() end)
    catcher:Hide()
    menu.catcher = catcher
    menu:SetScript("OnShow", function(self) self.catcher:Show() end)
    menu:SetScript("OnHide", function(self)
        self.owner = nil
        self.catcher:Hide()
    end)
end

local function MenuButton(i)
    local b = menu.buttons[i]
    if b then return b end
    b = CreateFrame("Button", nil, menu)
    b:SetHeight(MENU_ROW)
    b:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * MENU_ROW)
    b:SetPoint("RIGHT", menu, "RIGHT", -6, 0)
    b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    b.check = b:CreateTexture(nil, "ARTWORK")
    b.check:SetTexture("Interface\\Buttons\\UI-CheckBox-Check")
    b.check:SetSize(14, 14)
    b.check:SetPoint("LEFT", b, "LEFT", 2, 0)
    b.label = Widgets.Label(b, "")
    b.label:SetPoint("LEFT", b, "LEFT", 18, 0)
    menu.buttons[i] = b
    return b
end

function Widgets.ShowMenu(owner, items, width)
    if not menu then CreateMenu() end
    for _, b in ipairs(menu.buttons) do b:Hide() end
    for i, item in ipairs(items) do
        local b = MenuButton(i)
        b.label:SetText(item.disabled and string.format("|cff808080%s|r", item.label) or item.label)
        b.check:SetShown(item.checked == true)
        b:SetScript("OnClick", function()
            if item.keepOpen then
                if not item.disabled then item.fn() end
                return
            end
            menu:Hide()
            if not item.disabled then item.fn() end
        end)
        b:Show()
    end
    menu:SetSize(math.max(212, width or 0), #items * MENU_ROW + 12)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, 0)
    menu.owner = owner
    menu:Show()
    return menu
end

function Widgets.MenuOwner()
    return menu and menu:IsShown() and menu.owner or nil
end

function Widgets.HideMenu()
    if menu then menu:Hide() end
end

-- Hover help: title in white, text in yellow, wrapped.
function Widgets.Tooltip(frame, title, text)
    if not title and not text then return end
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if title then GameTooltip:AddLine(title, 1, 1, 1) end
        if text then GameTooltip:AddLine(text, 1, 0.82, 0, true) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Building blocks ---------------------------------------------------------------------

function Widgets.Button(parent, text, width)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width or 100, 22)
    b:SetText(text)
    return b
end

function Widgets.Label(parent, text, font)
    local fs = parent:CreateFontString(nil, "OVERLAY", font or "GameFontHighlightSmall")
    fs:SetJustifyH("LEFT")
    fs:SetText(text or "")
    return fs
end

function Widgets.CheckBox(parent, text, onClick)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    local label = cb.Text or cb.text
    if label then
        label:SetText(text)
        label:SetFontObject("GameFontHighlightSmall")
        label:SetJustifyH("LEFT")
    end
    cb:SetScript("OnClick", function(self) onClick(self:GetChecked() == true) end)
    return cb
end

-- Drop-down list: a button showing the chosen option; a click opens the list.
-- options: list of { value, label }; onChange(value) runs after the player picks one.
function Widgets.Dropdown(parent, width, options, onChange)
    local b = Widgets.Button(parent, "", width)
    local arrow = b:CreateTexture(nil, "OVERLAY")
    arrow:SetTexture("Interface\\ChatFrame\\UI-ChatIcon-ScrollDown-Up")
    arrow:SetSize(16, 16)
    arrow:SetPoint("RIGHT", b, "RIGHT", -4, 0)
    local text = b:GetFontString()
    if text then
        text:ClearAllPoints()
        text:SetPoint("LEFT", b, "LEFT", 8, 0)
        text:SetPoint("RIGHT", arrow, "LEFT", -2, 0)
        text:SetJustifyH("LEFT")
        text:SetWordWrap(false)
    end

    function b:Label(value)
        for _, o in ipairs(self.options) do
            if o.value == value then return o.label end
        end
        return nil
    end
    function b:SetValue(value)
        if self:Label(value) == nil then value = self.options[1].value end
        self.value = value
        self:SetText(self:Label(value))
    end
    function b:Value()
        return self.value
    end
    function b:SetOptions(list)
        self.options = list
        self:SetValue(self.value)
    end
    function b:Pick(value)
        self:SetValue(value)
        onChange(self.value)
    end
    b:SetScript("OnClick", function(self)
        if Widgets.MenuOwner() == self then
            Widgets.HideMenu()
            return
        end
        local items = {}
        for _, o in ipairs(self.options) do
            items[#items + 1] = { label = o.label, checked = o.value == self.value, fn = function() self:Pick(o.value) end }
        end
        Widgets.ShowMenu(self, items, width)
    end)
    b.options = options
    b:SetValue(options[1].value)
    return b
end

-- Multiple choice drop-down list: the list stays open while the player ticks options.
-- options: list of { value, label }, or a function returning one (read at each opening);
-- texts: { all = "All ...", many = "%d ..." }.
-- onChange(selected) gets a set { [value] = true }, or nil when nothing is ticked (= all).
function Widgets.MultiDropdown(parent, width, options, texts, onChange)
    local b = Widgets.Dropdown(parent, width, { { value = false, label = texts.all } }, function() end)
    b.selected = {}
    function b:Choices()
        return type(options) == "function" and options() or options
    end

    function b:Count()
        local n = 0
        for _ in pairs(self.selected) do n = n + 1 end
        return n
    end
    function b:Selected()
        return self:Count() > 0 and self.selected or nil
    end
    function b:Refresh()
        local n = self:Count()
        if n == 0 then
            self:SetText(texts.all)
        elseif n == 1 then
            for _, o in ipairs(self:Choices()) do
                if self.selected[o.value] then self:SetText(o.label) end
            end
        else
            self:SetText(string.format(texts.many, n))
        end
    end
    function b:SetSelected(set)
        self.selected = {}
        for value in pairs(set or {}) do self.selected[value] = true end
        self:Refresh()
    end
    function b:Toggle(value)
        self.selected[value] = not self.selected[value] or nil
        self:Refresh()
        onChange(self:Selected())
    end
    function b:Clear()
        self.selected = {}
        self:Refresh()
        onChange(nil)
    end
    function b:OpenMenu()
        local items = { { label = texts.all, checked = self:Count() == 0, fn = function() self:Clear(); self:OpenMenu() end, keepOpen = true } }
        for _, o in ipairs(self:Choices()) do
            items[#items + 1] = { label = o.label, checked = self.selected[o.value] == true, keepOpen = true,
                fn = function() self:Toggle(o.value); self:OpenMenu() end }
        end
        Widgets.ShowMenu(self, items, width)
    end
    b:SetScript("OnClick", function(self)
        if Widgets.MenuOwner() == self then
            Widgets.HideMenu()
            return
        end
        self:OpenMenu()
    end)
    b:Refresh()
    return b
end

-- "[-] 10 min [+]": a number between min and max. format turns it into text.
function Widgets.Stepper(parent, min, max, step, format, onChange)
    local f = CreateFrame("Frame", nil, parent)
    f:SetSize(120, 22)
    local minus = Widgets.Button(f, "-", 24)
    minus:SetPoint("LEFT", f, "LEFT", 0, 0)
    local plus = Widgets.Button(f, "+", 24)
    plus:SetPoint("RIGHT", f, "RIGHT", 0, 0)
    local text = Widgets.Label(f, "", "GameFontHighlight")
    text:SetPoint("CENTER", f, "CENTER", 0, 0)
    function f:SetValue(value)
        self.value = math.max(min, math.min(max, value or min))
        text:SetText(string.format(format, self.value))
        minus:SetEnabled(self.value > min)
        plus:SetEnabled(self.value < max)
    end
    function f:Value()
        return self.value
    end
    function f:Step(direction)
        local fast = IsShiftKeyDown and IsShiftKeyDown() and 5 or 1
        self:SetValue(self.value + direction * step * fast)
        onChange(self.value)
    end
    minus:SetScript("OnClick", function() f:Step(-1) end)
    plus:SetScript("OnClick", function() f:Step(1) end)
    f.minus, f.plus = minus, plus
    f:SetValue(min)
    return f
end

function Widgets.EditBox(parent, width)
    local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    e:SetSize(width, 22)
    e:SetAutoFocus(false)
    e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    return e
end

-- Crafter row, shared by the search results and the directory:
-- name | languages | profession | source | seen | [Whisper]
local PROFESSION_WIDTH = 150
local COLUMNS = { { "name", 150 }, { "languages", 60 }, { "profession", PROFESSION_WIDTH }, { "source", 80 }, { "seen", 60 } }
Widgets.ROW_HEIGHT = 22

function Widgets.CrafterRow(parent, width)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(width, Widgets.ROW_HEIGHT)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
    row:RegisterForClicks("RightButtonUp")
    row:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" and self.menu then Widgets.ShowMenu(self, self.menu()) end
    end)
    local x = 4
    for _, col in ipairs(COLUMNS) do
        local fs = Widgets.Label(row)
        fs:SetPoint("LEFT", row, "LEFT", x, 0)
        fs:SetWidth(col[2] - 6)
        fs:SetWordWrap(false)
        row[col[1]] = fs
        if col[1] == "profession" then row.professionX = x end
        x = x + col[2]
    end

    -- Over the profession cell when the crafter pasted a profession link: a left click
    -- opens their recipes (one link) or a list of their links (several).
    local link = CreateFrame("Button", nil, row)
    link:SetSize(PROFESSION_WIDTH - 6, Widgets.ROW_HEIGHT)
    link:SetPoint("LEFT", row, "LEFT", row.professionX, 0)
    link:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    link:SetScript("OnClick", function(self, mouse)
        if mouse == "RightButton" then
            if row.menu then Widgets.ShowMenu(row, row.menu()) end
        elseif #row.links == 1 then
            Widgets.OpenTradeLink(row.links[1].link)
        else
            local items = {}
            for _, l in ipairs(row.links) do
                items[#items + 1] = { label = l.label, fn = function() Widgets.OpenTradeLink(l.link) end }
            end
            Widgets.ShowMenu(self, items)
        end
    end)
    link:SetScript("OnEnter", function()
        if not row.tooltip then return end
        GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
        row.tooltip(GameTooltip)
        GameTooltip:AddLine(L.PROFESSION_LINK_HINT, 0.4, 0.8, 1)
        GameTooltip:Show()
    end)
    link:SetScript("OnLeave", function() GameTooltip:Hide() end)
    link:Hide()
    row.professionLink = link
    row.links = {}
    row.whisper = Widgets.Button(row, L.WHISPER, 80)
    row.whisper:SetPoint("RIGHT", row, "RIGHT", -2, 0)
    row.whisper:SetScript("OnClick", function() Widgets.Whisper(row.target, row.whisperText) end)
    row:SetScript("OnEnter", function(self)
        if not self.tooltip then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        self.tooltip(GameTooltip)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- vm: { name, languages, profession, source, seen, target, whisperText,
    --       links = { { label, link } }, tooltip = function(tooltip), menu = function() return items end }
    function row:Render(vm)
        for _, col in ipairs(COLUMNS) do self[col[1]]:SetText(vm[col[1]] or "") end
        self.target = vm.target
        self.whisperText = vm.whisperText
        self.tooltip = vm.tooltip
        self.menu = vm.menu
        self.links = vm.links or {}
        self.professionLink:SetShown(#self.links > 0)
        self.whisper:SetShown(vm.target ~= nil)
        self:Show()
    end
    return row
end

function Widgets.Header(parent)
    local row = Widgets.CrafterRow(parent, parent:GetWidth())
    row:EnableMouse(false)
    row.whisper:Hide()
    for _, col in ipairs(COLUMNS) do
        row[col[1]]:SetFontObject("GameFontNormalSmall")
        row[col[1]]:SetText(L[string.format("COL_%s", col[1]:upper())])
    end
    return row
end

-- A fixed number of rows over a longer list, scrolled with the mouse wheel.
function Widgets.RowList(parent, width, rowCount)
    local list = CreateFrame("Frame", nil, parent)
    list:SetSize(width, rowCount * Widgets.ROW_HEIGHT)
    list.rows, list.data, list.offset = {}, {}, 0
    for i = 1, rowCount do
        local row = Widgets.CrafterRow(list, width)
        row:SetPoint("TOPLEFT", list, "TOPLEFT", 0, -(i - 1) * Widgets.ROW_HEIGHT)
        list.rows[i] = row
    end
    list.empty = Widgets.Label(list, "", "GameFontDisableSmall")
    list.empty:SetPoint("TOP", list, "TOP", 0, -8)
    list.page = Widgets.Label(list, "", "GameFontDisableSmall")
    list.page:SetPoint("TOPRIGHT", list, "BOTTOMRIGHT", -4, -2)

    function list:Refresh()
        local maxOffset = math.max(0, #self.data - #self.rows)
        self.offset = math.max(0, math.min(self.offset, maxOffset))
        for i, row in ipairs(self.rows) do
            local vm = self.data[self.offset + i]
            if vm then row:Render(vm) else row:Hide() end
        end
        self.empty:SetShown(#self.data == 0)
        if #self.data > #self.rows then
            self.page:SetText(string.format("%d-%d / %d", self.offset + 1, math.min(#self.data, self.offset + #self.rows), #self.data))
        else
            self.page:SetText("")
        end
    end

    function list:SetData(data, emptyText)
        self.data = data
        self.empty:SetText(emptyText or "")
        self:Refresh()
    end

    list:EnableMouseWheel(true)
    list:SetScript("OnMouseWheel", function(self, delta)
        self.offset = self.offset - delta * 3
        self:Refresh()
    end)
    return list
end

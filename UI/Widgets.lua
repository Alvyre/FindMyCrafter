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

-- Context menu: one shared frame with a button per entry.
-- items: list of { label, fn, disabled }.
local menu
function Widgets.ShowMenu(owner, items)
    if not menu then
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
    end
    for _, b in ipairs(menu.buttons) do b:Hide() end
    for i, item in ipairs(items) do
        local b = menu.buttons[i]
        if not b then
            b = CreateFrame("Button", nil, menu)
            b:SetSize(200, 18)
            b:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 18)
            b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
            b.label = Widgets.Label(b, "")
            b.label:SetPoint("LEFT", b, "LEFT", 4, 0)
            menu.buttons[i] = b
        end
        b.label:SetText(item.disabled and string.format("|cff808080%s|r", item.label) or item.label)
        b:SetScript("OnClick", function()
            menu:Hide()
            if not item.disabled then item.fn() end
        end)
        b:Show()
    end
    menu:SetSize(212, #items * 18 + 12)
    menu:ClearAllPoints()
    menu:SetPoint("TOPLEFT", owner, "BOTTOMLEFT", 0, 0)
    menu:Show()
    return menu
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
    end
    cb:SetScript("OnClick", function(self) onClick(self:GetChecked() == true) end)
    return cb
end

-- A button that cycles through options ({ value, label }) on click; right click goes back.
function Widgets.Cycler(parent, width, options, onChange)
    local b = Widgets.Button(parent, "", width)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b.options = options
    b.index = 1
    function b:SetOptions(list)
        self.options = list
        self.index = math.min(self.index, #list)
        self:SetText(list[self.index].label)
    end
    function b:Value()
        return self.options[self.index].value
    end
    b:SetScript("OnClick", function(self, mouse)
        local step = mouse == "RightButton" and -1 or 1
        self.index = (self.index - 1 + step) % #self.options + 1
        self:SetText(self.options[self.index].label)
        onChange(self:Value())
    end)
    b:SetOptions(options)
    return b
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
local COLUMNS = { { "name", 150 }, { "languages", 60 }, { "profession", 150 }, { "source", 80 }, { "seen", 60 } }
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
        x = x + col[2]
    end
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
    --       tooltip = function(tooltip), menu = function() return items end }
    function row:Render(vm)
        for _, col in ipairs(COLUMNS) do self[col[1]]:SetText(vm[col[1]] or "") end
        self.target = vm.target
        self.whisperText = vm.whisperText
        self.tooltip = vm.tooltip
        self.menu = vm.menu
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

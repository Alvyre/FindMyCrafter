-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- SettingsPanel: builds the settings pages out of framed boxes, one per category.
--   - the addon's page in the game options (a canvas page of the Settings API):
--     sources, directory, alerts, display, reports;
--   - the "Crafter" tab of the main window: a big "available" switch with a summary,
--     crafter settings, shared professions and spoken languages. Without that API the same page opens as a window of its own.
-- Every control reads and writes through Settings, so validation and the
-- SETTINGS_CHANGED event stay in one place.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local WIDTH = 640           -- the game's options canvas
local SCROLLBAR = 28
local GAP = 10
local ROW = 26

-- Column: lays controls out top to bottom inside a parent frame (Builder pattern). Each
-- control adds a refresh function, run when the page shows or a setting changes.
local Column = NS.Class()

function Column:Init(parent, x, y, width, refreshers)
    self.parent = parent
    self.x = x
    self.y = y
    self.width = width
    self.refreshers = refreshers
end

function Column:Title(title)
    local label = Widgets.Label(self.parent, title, "GameFontNormal")
    label:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x, self.y)
    self.y = self.y - 16
    local line = self.parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 1, 1, 0.15)
    line:SetSize(self.width, 1)
    line:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x, self.y)
    self.y = self.y - 5
end

-- One check box. option: { label, tooltip, get, set, icon }. width: room for the label.
function Column:CheckBox(option, width, dx)
    local cb = Widgets.CheckBox(self.parent, option.label, option.set)
    cb:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + (dx or 0), self.y)
    local label = cb.Text or cb.text
    local room = width - 28
    if option.icon then
        local icon = cb:CreateTexture(nil, "ARTWORK")
        icon:SetTexture(option.icon)
        icon:SetSize(16, 16)
        icon:SetPoint("LEFT", cb, "RIGHT", 2, 0)
        if label then
            label:ClearAllPoints()
            label:SetPoint("LEFT", icon, "RIGHT", 4, 0)
        end
        room = room - 20
    end
    if label then
        label:SetWidth(room)
        label:SetWordWrap(false)
    end
    Widgets.Tooltip(cb, option.label, option.tooltip)
    table.insert(self.refreshers, function() cb:SetChecked(option.get()) end)
    return cb
end

function Column:Check(option)
    self:CheckBox(option, self.width)
    self.y = self.y - ROW
end

-- Check boxes in a grid of `columns` columns (professions, languages, sources).
function Column:Grid(options, columns)
    local cell = self.width / columns
    for i, option in ipairs(options) do
        local col = (i - 1) % columns
        self:CheckBox(option, cell, col * cell)
        if col == columns - 1 or i == #options then self.y = self.y - ROW end
    end
end

-- Like Grid, but only the options whose shown() is true take a place, laid out again at
-- each refresh; the box grows or shrinks to fit (emptyText when none is shown).
function Column:DynamicGrid(options, columns, emptyText)
    local cell = self.width / columns
    local top = self.y
    local boxes = {}
    for i, option in ipairs(options) do boxes[i] = self:CheckBox(option, cell) end
    local empty = Widgets.Label(self.parent, emptyText, "GameFontDisableSmall")
    empty:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + 4, top - 6)
    empty:SetWidth(self.width - 8)
    local column = self
    table.insert(self.refreshers, function()
        local n = 0
        for i, option in ipairs(options) do
            local cb = boxes[i]
            if option.shown() then
                local col, row = n % columns, math.floor(n / columns)
                cb:ClearAllPoints()
                cb:SetPoint("TOPLEFT", column.parent, "TOPLEFT", column.x + col * cell, top - row * ROW)
                cb:Show()
                n = n + 1
            else
                cb:Hide()
            end
        end
        empty:SetShown(n == 0)
        local rows = math.max(1, math.ceil(n / columns))
        column.parent:SetHeight(-top + rows * ROW + 8)
    end)
    self.y = top - ROW
end

-- Two columns side by side; the taller one sets where the next control goes.
function Column:Split(buildLeft, buildRight)
    local half = (self.width - 24) / 2
    local left = Column.New(self.parent, self.x, self.y, half, self.refreshers)
    local right = Column.New(self.parent, self.x + half + 24, self.y, half, self.refreshers)
    if buildLeft then buildLeft(left) end
    if buildRight then buildRight(right) end
    self.y = math.min(left.y, right.y)
end

-- Label on the left, control on the right of the column.
function Column:Labeled(text, tooltip, control, width)
    local label = Widgets.Label(self.parent, text, "GameFontHighlightSmall")
    label:SetWidth(self.width - width - 8)
    label:SetWordWrap(false)
    label:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + 4, self.y - 6)
    control:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + self.width - width, self.y)
    Widgets.Tooltip(control, text, tooltip)
    self.y = self.y - ROW
end

-- choices: list of { value, label }.
function Column:Dropdown(text, tooltip, choices, get, set)
    local dropdown = Widgets.Dropdown(self.parent, 140, choices, set)
    self:Labeled(text, tooltip, dropdown, 140)
    table.insert(self.refreshers, function() dropdown:SetValue(get()) end)
end

function Column:Stepper(text, tooltip, min, max, step, format, get, set)
    local stepper = Widgets.Stepper(self.parent, min, max, step, format, set)
    tooltip = tooltip and string.format("%s %s", tooltip, L.OPT_STEP_HINT) or L.OPT_STEP_HINT
    self:Labeled(text, tooltip, stepper, 120)
    Widgets.Tooltip(stepper.minus, text, tooltip)
    Widgets.Tooltip(stepper.plus, text, tooltip)
    table.insert(self.refreshers, function() stepper:SetValue(get()) end)
end

function Column:Text(text, tooltip, maxLetters, get, set)
    local box = Widgets.EditBox(self.parent, 140)
    box:SetMaxLetters(maxLetters)
    box:SetScript("OnEnterPressed", function(self)
        set(self:GetText())
        self:SetText(get())
        self:ClearFocus()
    end)
    box:SetScript("OnEditFocusLost", function(self) self:SetText(get()) end)
    self:Labeled(text, tooltip, box, 140)
    table.insert(self.refreshers, function() box:SetText(get()) end)
end

-- A framed category ("box"): a title and a column inside a bordered frame.
-- The caller anchors the box; boxes follow each other, so one that grows pushes the rest.
local function Box(parent, width, title, build, refreshers)
    local frame = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    frame:SetWidth(width)
    if frame.SetBackdrop then
        frame:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        frame:SetBackdropColor(0.04, 0.05, 0.08, 0.9)
        frame:SetBackdropBorderColor(0.45, 0.45, 0.45, 1)
    end
    local column = Column.New(frame, 12, -8, width - 24, refreshers)
    column:Title(title)
    build(column)
    local height = -column.y + 8
    frame:SetHeight(height)
    return frame, height
end

-- The page ----------------------------------------------------------------------------

local SettingsPanel = NS.Class()
NS.SettingsPanel = SettingsPanel

-- characters: CharacterRepository, for the professions this character has learned.
function SettingsPanel:Init(settings, catalog, capabilities, registry, characters)
    self.settings = settings
    self.characters = characters
    self.catalog = catalog
    self.capabilities = capabilities
    self.registry = registry
    self.refreshers = {}
end

function SettingsPanel:IsSupported()
    return CreateFrame ~= nil
end

function SettingsPanel:Refresh()
    for _, refresh in ipairs(self.refreshers) do refresh() end
end

-- Boolean setting stored under `key`.
function SettingsPanel:Flag(key, label, tooltip)
    local s = self.settings
    return { label = label, tooltip = tooltip, get = function() return s:Get(key) == true end,
        set = function(v) s:Set(key, v) end }
end

-- "You are visible: Enchanting, Tailoring, 2 languages, everyone", or why nobody sees
-- you. Only the professions this character has learned and shares are named.
function SettingsPanel:Summary()
    local s = self.settings
    if s:Get("isAvailable") ~= true or s:Get("shareWith") == "nobody" then
        return string.format("|cffff6060%s|r", L.OPT_HERO_OFF)
    end
    local known = self.characters and self.characters:Professions() or {}
    local names = {}
    for _, id in ipairs(self.catalog:Ids()) do
        if known[id] and not s:IsProfessionHidden(id) then names[#names + 1] = self.catalog:Name(id) end
    end
    local professions = #names > 0 and table.concat(names, ", ") or L.OPT_HERO_NO_PROFESSION
    local share = (L[string.format("SHARE_%s", s:Get("shareWith"))] or ""):lower()
    local color = #names > 0 and "ff9ad09a" or "ffffd100"
    return string.format("|c%s%s|r", color, string.format(L.OPT_HERO_ON, professions, #s:Get("languages"), share))
end

-- Big "Available as a crafter" switch at the top, with the summary line.
function SettingsPanel:BuildHero(parent, width)
    local s = self.settings
    local hero = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    hero:SetSize(width, 48)
    if hero.SetBackdrop then
        hero:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
    end
    local switch = CreateFrame("CheckButton", nil, hero, "UICheckButtonTemplate")
    switch:SetSize(32, 32)
    switch:SetPoint("LEFT", hero, "LEFT", 10, 0)
    switch:SetScript("OnClick", function(b) s:Set("isAvailable", b:GetChecked() == true) end)
    Widgets.Tooltip(switch, L.OPT_AVAILABLE, L.OPT_AVAILABLE_DESC)
    local title = Widgets.Label(hero, L.OPT_AVAILABLE, "GameFontHighlightLarge")
    title:SetPoint("TOPLEFT", hero, "TOPLEFT", 50, -8)
    local summary = Widgets.Label(hero, "", "GameFontHighlightSmall")
    summary:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -3)
    table.insert(self.refreshers, function()
        local on = s:Get("isAvailable") == true
        switch:SetChecked(on)
        summary:SetText(self:Summary())
        if hero.SetBackdropColor then
            if on then hero:SetBackdropColor(0.07, 0.19, 0.1, 0.95) else hero:SetBackdropColor(0.19, 0.07, 0.07, 0.95) end
            if on then hero:SetBackdropBorderColor(0.25, 0.48, 0.25, 1) else hero:SetBackdropBorderColor(0.5, 0.2, 0.2, 1) end
        end
    end)
    return hero
end

function SettingsPanel:BuildCrafter(column)
    local s = self.settings
    column:Split(function(left)
        left:Check(self:Flag("autoBusy", L.OPT_AUTO_BUSY, L.OPT_AUTO_BUSY_DESC))
        left:Check(self:Flag("answerForAlts", L.OPT_ALTS, L.OPT_ALTS_DESC))
        left:Check(self:Flag("shareZone", L.OPT_SHARE_ZONE, L.OPT_SHARE_ZONE_DESC))
    end, function(right)
        right:Dropdown(L.OPT_SHARE_WITH, L.OPT_SHARE_WITH_DESC, {
            { value = "everyone", label = L.SHARE_everyone },
            { value = "guild", label = L.SHARE_guild },
            { value = "nobody", label = L.SHARE_nobody },
        }, function() return s:Get("shareWith") end, function(v) s:Set("shareWith", v) end)
        right:Text(L.OPT_NOTE, L.OPT_NOTE_DESC, 40,
            function() return s:Get("crafterNote") or "" end,
            function(v) s:Set("crafterNote", v) end)
    end)
end

-- Professions we share: only the ones this character has learned.
function SettingsPanel:BuildProfessions(column)
    local s, catalog, characters = self.settings, self.catalog, self.characters
    local options = {}
    for _, id in ipairs(catalog:Ids()) do
        options[#options + 1] = { label = catalog:Name(id), tooltip = L.OPT_PROFESSION_DESC, icon = catalog:Icon(id),
            shown = function() return characters ~= nil and characters:Professions()[id] ~= nil end,
            get = function() return not s:IsProfessionHidden(id) end,
            set = function(v) s:SetProfessionHidden(id, not v) end }
    end
    column:DynamicGrid(options, 3, L.OPT_NO_PROFESSION)
end

-- Professions the directory window lists (whatever we know ourselves).
function SettingsPanel:BuildDirectory(column)
    local s, catalog = self.settings, self.catalog
    local options = {}
    for _, id in ipairs(catalog:Ids()) do
        options[#options + 1] = { label = catalog:Name(id), tooltip = L.OPT_DIRECTORY_DESC, icon = catalog:Icon(id),
            get = function() return s:IsListedInDirectory(id) end,
            set = function(v) s:SetListedInDirectory(id, v) end }
    end
    column:Grid(options, 3)
end

function SettingsPanel:BuildLanguages(column)
    local s = self.settings
    local options = {}
    for _, code in ipairs(NS.LANGUAGES) do
        options[#options + 1] = { label = L[string.format("LANG_%s", code)] or code, tooltip = L.OPT_LANGUAGE_DESC,
            get = function() return s:SpeaksLanguage(code) end,
            set = function(v)
                if not s:SetLanguage(code, v) then self:Refresh() end
            end }
    end
    column:Grid(options, 3)
end

function SettingsPanel:BuildSources(column)
    local s = self.settings
    local options = {}
    for _, c in ipairs(self.registry:All()) do
        local desc = L[string.format("OPT_SOURCE_%s_DESC", c.key)]
        if not c:IsAvailable() then desc = string.format("%s %s", desc, L.OPT_SOURCE_UNAVAILABLE) end
        options[#options + 1] = self:Flag(c.settingKey, L[string.format("OPT_SOURCE_%s", c.key)], desc)
    end
    options[#options + 1] = self:Flag("tradeRelay", L.OPT_TRADE_RELAY, L.OPT_TRADE_RELAY_DESC)
    column:Grid(options, 2)
    column:Split(nil, function(right)
        right:Stepper(L.OPT_RETENTION, L.OPT_RETENTION_DESC, 1, 60, 1, L.OPT_STEP_DAYS,
            function() return s:Get("cacheRetentionDays") end,
            function(v) s:Set("cacheRetentionDays", v) end)
    end)
end

function SettingsPanel:BuildAlerts(column)
    column:Check(self:Flag("tradeAlert", L.OPT_TRADE_ALERT, L.OPT_TRADE_ALERT_DESC))
    column:Check(self:Flag("watchAlert", L.OPT_WATCH_ALERT, L.OPT_WATCH_ALERT_DESC))
end

function SettingsPanel:BuildDisplay(column)
    local s = self.settings
    column:Check(self:Flag("showTooltip", L.OPT_TOOLTIP, L.OPT_TOOLTIP_DESC))
    column:Check(self:Flag("professionTab", L.OPT_PROFESSION_TAB, L.OPT_PROFESSION_TAB_DESC))
    column:Check({ label = L.OPT_MINIMAP,
        get = function() return not s:Get("minimap").hide end,
        set = function(v)
            s:Get("minimap").hide = not v
            s:Set("minimap", s:Get("minimap"))
        end })
end

function SettingsPanel:BuildReports(column)
    local s = self.settings
    column:Split(function(left)
        left:Check(self:Flag("reportsEnabled", L.OPT_REPORTS, L.OPT_REPORTS_DESC))
    end, function(right)
        right:Stepper(L.OPT_REPORT_THRESHOLD_SHORT, L.OPT_REPORT_THRESHOLD_DESC, 1, 10, 1, L.OPT_STEP_COUNT,
            function() return s:Get("reportThreshold") end,
            function(v) s:Set("reportThreshold", v) end)
    end)
end

-- Pages, as lists of sections: "hero" (the big switch), { title, build, dim } for a full
-- width box (dim: greyed out while unavailable), { pair = { section, section } } for two
-- half-width boxes on one row.
SettingsPanel.CRAFTER_PAGE = {
    "hero",
    { "OPT_SECTION_CRAFTER", "BuildCrafter", dim = true },
    { "OPT_SECTION_PROFESSIONS", "BuildProfessions", dim = true },
    { "OPT_SECTION_LANGUAGES", "BuildLanguages", dim = true },
}
SettingsPanel.OPTIONS_PAGE = {
    { "OPT_SECTION_SOURCES", "BuildSources" },
    { "OPT_SECTION_DIRECTORY", "BuildDirectory" },
    { pair = { { "OPT_SECTION_ALERTS", "BuildAlerts" }, { "OPT_SECTION_DISPLAY", "BuildDisplay" } } },
    { "OPT_SECTION_REPORTS", "BuildReports" },
}

-- Builds a page of framed boxes in `frame` (width: the frame's width).
function SettingsPanel:CreatePage(frame, sections, width)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -4)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -SCROLLBAR, 4)
    local content = CreateFrame("Frame", nil, scroll)
    local boxWidth = width - SCROLLBAR - 2 * GAP
    content:SetSize(width - SCROLLBAR, 100)
    scroll:SetScrollChild(content)

    local refreshers = self.refreshers
    local rows, dimmed, last = {}, {}, nil
    local function place(frame)
        if last then
            frame:SetPoint("TOPLEFT", last, "BOTTOMLEFT", 0, -GAP)
        else
            frame:SetPoint("TOPLEFT", content, "TOPLEFT", GAP, -4)
        end
        last = frame
    end
    local function box(section, boxWidth)
        local title, method = L[section[1]], self[section[2]]
        return Box(content, boxWidth, title, function(c) method(self, c) end, refreshers)
    end
    for _, section in ipairs(sections) do
        if section == "hero" then
            local hero = self:BuildHero(content, boxWidth)
            place(hero)
            rows[#rows + 1] = { hero }
        elseif section.pair then
            local half = (boxWidth - GAP) / 2
            local left, right = box(section.pair[1], half), box(section.pair[2], half)
            place(left)
            right:SetPoint("TOPLEFT", left, "TOPRIGHT", GAP, 0)
            rows[#rows + 1] = { left, right }
        else
            local frame = box(section, boxWidth)
            place(frame)
            rows[#rows + 1] = { frame }
            if section.dim then dimmed[#dimmed + 1] = frame end
        end
    end

    -- The scroll height follows the boxes (the shared professions box changes size).
    table.insert(refreshers, function()
        local height = 12
        for _, row in ipairs(rows) do
            local tallest = 0
            for _, f in ipairs(row) do tallest = math.max(tallest, f:GetHeight() or 0) end
            height = height + tallest + GAP
        end
        content:SetHeight(height)
    end)

    -- Crafter settings are greyed out while the switch is off (kept, not lost).
    if #dimmed > 0 then
        table.insert(refreshers, function()
            local alpha = self.settings:Get("isAvailable") == true and 1 or 0.4
            for _, f in ipairs(dimmed) do f:SetAlpha(alpha) end
        end)
    end
    frame:SetScript("OnShow", function() self:Refresh() end)
    if self.settings.bus then
        self.settings.bus:Subscribe(NS.Events.SETTINGS_CHANGED, function()
            if frame:IsVisible() then self:Refresh() end
        end)
    end
    return frame
end

-- The "Crafter" tab of the main window: the switch, crafter settings, shared
-- professions and spoken languages. Returns a view for MainWindow.
function SettingsPanel:CreateCrafterTab(parent)
    self:CreatePage(parent, SettingsPanel.CRAFTER_PAGE, parent:GetWidth())
    local panel = self
    return { OnShown = function() panel:Refresh() end }
end

-- A window of its own, for clients without the Settings API.
function SettingsPanel:CreateWindow()
    local frame = CreateFrame("Frame", "FindMyCrafterOptions", UIParent, "BasicFrameTemplateWithInset")
    frame:SetSize(WIDTH + 40, 560)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:EnableMouse(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", frame.StartMoving)
    frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
    frame:SetFrameStrata("DIALOG")
    if frame.TitleText then frame.TitleText:SetText("FindMyCrafter") end
    tinsert(UISpecialFrames, "FindMyCrafterOptions")
    frame:Hide()
    local body = CreateFrame("Frame", nil, frame)
    body:SetPoint("TOPLEFT", frame, "TOPLEFT", 8, -24)
    body:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -8, 8)
    return frame, body
end

function SettingsPanel:Build()
    if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local frame = CreateFrame("Frame")
        frame.OnCommit = function() end
        frame.OnDefault = function() end
        frame.OnRefresh = function() self:Refresh() end
        self:CreatePage(frame, SettingsPanel.OPTIONS_PAGE, WIDTH)
        self.category = Settings.RegisterCanvasLayoutCategory(frame, "FindMyCrafter")
        Settings.RegisterAddOnCategory(self.category)
    else
        local body
        self.window, body = self:CreateWindow()
        self:CreatePage(body, SettingsPanel.OPTIONS_PAGE, WIDTH)
        body:SetScript("OnShow", nil)
        self.window:SetScript("OnShow", function() self:Refresh() end)
    end
end

function SettingsPanel:Open()
    if self.window then
        self.window:Show()
    elseif self.category and Settings.OpenToCategory then
        Settings.OpenToCategory(self.category:GetID())
    else
        NS.Print(L.OPTIONS_UNAVAILABLE)
    end
end

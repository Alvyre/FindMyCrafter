-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- SettingsPanel: the addon's page in the game options, on two columns (a canvas page of
-- the Settings API). Without that API the same page opens as a window of its own.
-- Every control reads and writes through Settings, so validation and the
-- SETTINGS_CHANGED event stay in one place.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local WIDTH = 640
local COLUMN_WIDTH = 295
local ROW = 26

-- Column: lays controls out top to bottom (Builder pattern). Each control adds a refresh
-- function, run when the page shows, so the page always shows the stored values.
local Column = NS.Class()

function Column:Init(parent, x, refreshers)
    self.parent = parent
    self.x = x
    self.y = -8
    self.refreshers = refreshers
end

function Column:Place(region, height, dx)
    region:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + (dx or 0), self.y)
    self.y = self.y - height
end

function Column:Section(title)
    self.y = self.y - 8
    self:Place(Widgets.Label(self.parent, title, "GameFontNormal"), 16)
    local line = self.parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(1, 1, 1, 0.15)
    line:SetSize(COLUMN_WIDTH, 1)
    self:Place(line, 6)
end

-- One check box. option: { label, tooltip, get, set }. width: room for the label.
function Column:CheckBox(option, width)
    local cb = Widgets.CheckBox(self.parent, option.label, option.set)
    local label = cb.Text or cb.text
    if label then
        label:SetWidth(width - 28)
        label:SetWordWrap(false)
    end
    Widgets.Tooltip(cb, option.label, option.tooltip)
    table.insert(self.refreshers, function() cb:SetChecked(option.get()) end)
    return cb
end

function Column:Check(option)
    self:Place(self:CheckBox(option, COLUMN_WIDTH), ROW)
end

-- Short check boxes two per row (professions, languages).
function Column:CheckPairs(options)
    local half = COLUMN_WIDTH / 2
    for i, option in ipairs(options) do
        local cb = self:CheckBox(option, half)
        if i % 2 == 1 then
            cb:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x, self.y)
        else
            cb:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + half, self.y)
        end
        if i % 2 == 0 or i == #options then self.y = self.y - ROW end
    end
end

-- Label on the left, control on the right of the column.
function Column:Labeled(text, tooltip, control, width)
    local label = Widgets.Label(self.parent, text, "GameFontHighlightSmall")
    label:SetWidth(COLUMN_WIDTH - width - 12)
    label:SetWordWrap(false)
    label:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + 4, self.y - 6)
    control:SetPoint("TOPLEFT", self.parent, "TOPLEFT", self.x + COLUMN_WIDTH - width, self.y)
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
    local function save(self)
        set(self:GetText())
        self:SetText(get())
        self:ClearFocus()
    end
    box:SetScript("OnEnterPressed", save)
    box:SetScript("OnEditFocusLost", function(self) self:SetText(get()) end)
    self:Labeled(text, tooltip, box, 140)
    table.insert(self.refreshers, function() box:SetText(get()) end)
end

-- The page ----------------------------------------------------------------------------

local SettingsPanel = NS.Class()
NS.SettingsPanel = SettingsPanel

function SettingsPanel:Init(settings, catalog, capabilities, registry)
    self.settings = settings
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

function SettingsPanel:BuildLeft(column)
    local s = self.settings
    column:Section(L.OPT_SECTION_CRAFTER)
    column:Check(self:Flag("isAvailable", L.OPT_AVAILABLE, L.OPT_AVAILABLE_DESC))
    column:Dropdown(L.OPT_SHARE_WITH, L.OPT_SHARE_WITH_DESC, {
        { value = "everyone", label = L.SHARE_everyone },
        { value = "guild", label = L.SHARE_guild },
        { value = "nobody", label = L.SHARE_nobody },
    }, function() return s:Get("shareWith") end, function(v) s:Set("shareWith", v) end)
    column:Check(self:Flag("autoBusy", L.OPT_AUTO_BUSY, L.OPT_AUTO_BUSY_DESC))
    column:Check(self:Flag("answerForAlts", L.OPT_ALTS, L.OPT_ALTS_DESC))
    column:Check(self:Flag("shareZone", L.OPT_SHARE_ZONE, L.OPT_SHARE_ZONE_DESC))
    column:Stepper(L.OPT_ANNOUNCE, L.OPT_ANNOUNCE_DESC, 5, 30, 1, L.OPT_STEP_MINUTES,
        function() return math.floor(s:Get("announceIntervalSec") / 60) end,
        function(v) s:Set("announceIntervalSec", v * 60) end)
    column:Text(L.OPT_NOTE, L.OPT_NOTE_DESC, 40,
        function() return s:Get("crafterNote") or "" end,
        function(v) s:Set("crafterNote", v) end)

    column:Section(L.OPT_SECTION_PROFESSIONS)
    local professions = {}
    for _, id in ipairs(self.catalog:Ids()) do
        professions[#professions + 1] = { label = self.catalog:Name(id), tooltip = L.OPT_PROFESSION_DESC,
            get = function() return not s:IsProfessionHidden(id) end,
            set = function(v) s:SetProfessionHidden(id, not v) end }
    end
    column:CheckPairs(professions)

    column:Section(L.OPT_SECTION_LANGUAGES)
    local languages = {}
    for _, code in ipairs(NS.LANGUAGES) do
        languages[#languages + 1] = { label = L[string.format("LANG_%s", code)] or code, tooltip = L.OPT_LANGUAGE_DESC,
            get = function() return s:SpeaksLanguage(code) end,
            set = function(v)
                if not s:SetLanguage(code, v) then self:Refresh() end
            end }
    end
    column:CheckPairs(languages)
end

function SettingsPanel:BuildRight(column)
    local s = self.settings
    column:Section(L.OPT_SECTION_SOURCES)
    for _, c in ipairs(self.registry:All()) do
        local desc = L[string.format("OPT_SOURCE_%s_DESC", c.key)]
        if not c:IsAvailable() then desc = string.format("%s %s", desc, L.OPT_SOURCE_UNAVAILABLE) end
        column:Check(self:Flag(c.settingKey, L[string.format("OPT_SOURCE_%s", c.key)], desc))
    end
    column:Check(self:Flag("tradeRelay", L.OPT_TRADE_RELAY, L.OPT_TRADE_RELAY_DESC))
    column:Stepper(L.OPT_RETENTION, L.OPT_RETENTION_DESC, 1, 60, 1, L.OPT_STEP_DAYS,
        function() return s:Get("cacheRetentionDays") end,
        function(v) s:Set("cacheRetentionDays", v) end)

    column:Section(L.OPT_SECTION_ALERTS)
    column:Check(self:Flag("tradeAlert", L.OPT_TRADE_ALERT, L.OPT_TRADE_ALERT_DESC))
    column:Check(self:Flag("watchAlert", L.OPT_WATCH_ALERT, L.OPT_WATCH_ALERT_DESC))

    column:Section(L.OPT_SECTION_REPORTS)
    column:Check(self:Flag("reportsEnabled", L.OPT_REPORTS, L.OPT_REPORTS_DESC))
    column:Stepper(L.OPT_REPORT_THRESHOLD, L.OPT_REPORT_THRESHOLD_DESC, 1, 10, 1, L.OPT_STEP_COUNT,
        function() return s:Get("reportThreshold") end,
        function(v) s:Set("reportThreshold", v) end)

    column:Section(L.OPT_SECTION_DISPLAY)
    column:Check(self:Flag("showTooltip", L.OPT_TOOLTIP, L.OPT_TOOLTIP_DESC))
    column:Check({ label = L.OPT_MINIMAP,
        get = function() return not s:Get("minimap").hide end,
        set = function(v)
            s:Get("minimap").hide = not v
            s:Set("minimap", s:Get("minimap"))
        end })
end

-- The page itself: a scroll frame holding both columns.
function SettingsPanel:CreatePage(frame)
    local scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", frame, "TOPLEFT", 4, -8)
    scroll:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -28, 8)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(WIDTH, 100)
    scroll:SetScrollChild(content)

    local left = Column.New(content, 8, self.refreshers)
    local right = Column.New(content, 8 + COLUMN_WIDTH + 30, self.refreshers)
    self:BuildLeft(left)
    self:BuildRight(right)
    content:SetHeight(math.max(-left.y, -right.y) + 16)
    frame:SetScript("OnShow", function() self:Refresh() end)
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
        self:CreatePage(frame)
        self.category = Settings.RegisterCanvasLayoutCategory(frame, "FindMyCrafter")
        Settings.RegisterAddOnCategory(self.category)
    else
        local body
        self.window, body = self:CreateWindow()
        self:CreatePage(body)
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

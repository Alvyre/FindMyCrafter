-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- DirectoryView: "Directory" tab. Filters (professions, languages, minimum level, my zone,
-- verified only, seen recently) and the list of known crafters. No logic: the
-- DirectoryPresenter decides everything.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local DirectoryView = NS.Class()
NS.DirectoryView = DirectoryView

local ROWS = 12

function DirectoryView:Init(parent, presenter)
    self.presenter = presenter
    self.parent = parent
    local width = parent:GetWidth()

    local profession = Widgets.MultiDropdown(parent, 170, function() return presenter:ProfessionOptions() end,
        { all = L.FILTER_ALL_PROFESSIONS, many = L.FILTER_N_PROFESSIONS },
        function(set) presenter:SetFilter("skillLineIDs", set) end)
    profession:SetPoint("TOPLEFT", parent, "TOPLEFT", 4, 0)

    local language = Widgets.MultiDropdown(parent, 150, presenter:LanguageOptions(),
        { all = L.FILTER_ALL_LANGUAGES, many = L.FILTER_N_LANGUAGES },
        function(set) presenter:SetFilter("languages", set) end)
    language:SetPoint("LEFT", profession, "RIGHT", 6, 0)

    local levelLabel = Widgets.Label(parent, L.FILTER_MIN_LEVEL)
    levelLabel:SetPoint("LEFT", language, "RIGHT", 10, 0)
    local level = Widgets.EditBox(parent, 40)
    level:SetNumeric(true)
    level:SetMaxLetters(3)
    level:SetPoint("LEFT", levelLabel, "RIGHT", 8, 0)
    level:SetScript("OnTextChanged", function(box) presenter:SetFilter("minLevel", tonumber(box:GetText())) end)

    local checks = {
        { "zoneOnly", L.FILTER_MY_ZONE },
        { "verifiedOnly", L.FILTER_VERIFIED },
        { "recentOnly", L.FILTER_RECENT },
        { "favoritesOnly", L.FILTER_FAVORITES },
    }
    local anchor
    for i, check in ipairs(checks) do
        local cb = Widgets.CheckBox(parent, check[2], function(on) presenter:SetFilter(check[1], on) end)
        if i == 1 then
            cb:SetPoint("TOPLEFT", profession, "BOTTOMLEFT", -2, -4)
        else
            cb:SetPoint("LEFT", anchor, "RIGHT", 112, 0)
        end
        anchor = cb
    end

    local header = Widgets.Header(parent)
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -56)
    self.list = Widgets.RowList(parent, width, ROWS)
    self.list:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)

    presenter:Attach(self)
end

function DirectoryView:IsVisible()
    return self.parent:IsVisible()
end

function DirectoryView:ShowRows(rows, emptyText)
    self.list:SetData(rows, emptyText)
end

function DirectoryView:OnShown()
    self.presenter:Refresh()
end

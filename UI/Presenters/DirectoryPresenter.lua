-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- DirectoryPresenter: logic of the "Directory" tab (MVP): holds the filters, queries the
-- directory and hands rows to the view. Refreshes when the directory changes.

local ADDON, NS = ...
local L = NS.L

local DirectoryPresenter = NS.Class()
NS.DirectoryPresenter = DirectoryPresenter

local RECENT_SECONDS = 15 * 60

function DirectoryPresenter:Init(bus, directory, catalog, identity, formatter)
    self.directory = directory
    self.catalog = catalog
    self.identity = identity
    self.formatter = formatter
    self.filters = {}
    self.refresh = NS.Debounce(0.5, function() self:Refresh() end)
    bus:Subscribe(NS.Events.DIRECTORY_UPDATED, function() self.refresh() end)
end

function DirectoryPresenter:Attach(view)
    self.view = view
end

-- Options for the profession filter: "All" then every profession.
function DirectoryPresenter:ProfessionOptions()
    local options = { { value = false, label = L.FILTER_ALL_PROFESSIONS } }
    for _, id in ipairs(self.catalog:Ids()) do options[#options + 1] = { value = id, label = self.catalog:Name(id) } end
    return options
end

function DirectoryPresenter:LanguageOptions()
    local options = { { value = false, label = L.FILTER_ALL_LANGUAGES } }
    for _, code in ipairs(NS.LANGUAGES) do
        options[#options + 1] = { value = code, label = L[string.format("LANG_%s", code)] or code }
    end
    return options
end

-- key: skillLineID | language | minLevel | zoneOnly | verifiedOnly | recentOnly
function DirectoryPresenter:SetFilter(key, value)
    self.filters[key] = value or nil
    self:Refresh()
end

function DirectoryPresenter:BuildFilter()
    local f = self.filters
    return {
        skillLineID = f.skillLineID, language = f.language, minLevel = tonumber(f.minLevel),
        zone = f.zoneOnly and self.identity:CurrentZone() or nil,
        verifiedOnly = f.verifiedOnly, recentSeconds = f.recentOnly and RECENT_SECONDS or nil,
    }
end

function DirectoryPresenter:Refresh()
    if not (self.view and self.view:IsVisible()) then return end
    local filter = self:BuildFilter()
    local rows = {}
    for _, row in ipairs(self.directory:Query(filter)) do
        local e = row.entry
        local c = { key = row.key, name = e.name, classFile = e.classFile, languages = e.languages,
            source = e.source, lastSeen = e.lastSeen, professions = e.professions }
        if filter.skillLineID then
            c.skillLineID = filter.skillLineID
            c.level = e.professions[filter.skillLineID].level
        end
        rows[#rows + 1] = self.formatter:Format(c)
    end
    self.view:ShowRows(rows, L.DIRECTORY_EMPTY)
end

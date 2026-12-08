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

-- deps: { bus, directory, catalog, identity, formatter, contacts, reports, settings }
function DirectoryPresenter:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.filters = {}
    self.refresh = NS.Debounce(0.5, function() self:Refresh() end)
    for _, event in ipairs({ "DIRECTORY_UPDATED", "CONTACTS_CHANGED", "REPORTS_CHANGED", "SETTINGS_CHANGED" }) do
        self.bus:Subscribe(NS.Events[event], function() self.refresh() end)
    end
end

function DirectoryPresenter:Attach(view)
    self.view = view
end

-- Is this profession listed in the window? (setting "Professions listed in the directory")
function DirectoryPresenter:IsListed(id)
    return not self.settings or self.settings:IsListedInDirectory(id)
end

-- Options of the profession filter (several can be ticked; none = all listed ones).
function DirectoryPresenter:ProfessionOptions()
    local options = {}
    for _, id in ipairs(self.catalog:Ids()) do
        if self:IsListed(id) then options[#options + 1] = { value = id, label = self.catalog:Name(id) } end
    end
    return options
end

function DirectoryPresenter:LanguageOptions()
    local options = {}
    for _, code in ipairs(NS.LANGUAGES) do
        options[#options + 1] = { value = code, label = L[string.format("LANG_%s", code)] or code }
    end
    return options
end

-- key: skillLineIDs (set) | languages (set) | minLevel | zoneOnly | verifiedOnly | recentOnly | favoritesOnly
function DirectoryPresenter:SetFilter(key, value)
    self.filters[key] = value or nil
    self:Refresh()
end

function DirectoryPresenter:BuildFilter()
    local f = self.filters
    return {
        skillLineIDs = f.skillLineIDs, languages = f.languages, minLevel = tonumber(f.minLevel),
        zone = f.zoneOnly and self.identity:CurrentZone() or nil,
        verifiedOnly = f.verifiedOnly, recentSeconds = f.recentOnly and RECENT_SECONDS or nil,
    }
end

function DirectoryPresenter:Refresh()
    if not (self.view and self.view:IsVisible()) then return end
    local filter = self:BuildFilter()
    local favorites, others = {}, {}
    for _, row in ipairs(self.directory:Query(filter)) do
        local e = row.entry
        local favorite = self.contacts:IsFavorite(row.key)
        local professions = self.catalog:Listed(e.professions)
        for id in pairs(professions) do
            -- Only the professions listed in the window, and the ones asked for.
            if not self:IsListed(id) or (filter.skillLineIDs and not filter.skillLineIDs[id]) then professions[id] = nil end
        end
        if next(professions) and not self.contacts:IsBlocked(row.key) and (favorite or not self.filters.favoritesOnly) then
            local c = { key = row.key, name = e.name, classFile = e.classFile, languages = e.languages,
                source = e.source, lastSeen = e.lastSeen, professions = professions, note = e.note, demo = e.demo,
                tradeLinks = e.tradeLinks, cooldowns = e.cooldowns,
                cooldownsKnown = NS.DirectoryRepository.Trust(e.source) >= NS.VERIFIED_TRUST }
            table.insert(favorite and favorites or others, self.formatter:Format(c))
        end
    end
    for _, vm in ipairs(others) do favorites[#favorites + 1] = vm end
    self.view:ShowRows(favorites, L.DIRECTORY_EMPTY)
end

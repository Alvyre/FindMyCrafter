-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- CrafterActions: what a right click on a crafter row offers (favorite, block, remove a
-- crafter seen without the addon, report, withdraw a report, trust anyway). Builds menu items for Widgets.ShowMenu (Command).

local ADDON, NS = ...
local L = NS.L

local CrafterActions = NS.Class()
NS.CrafterActions = CrafterActions

-- directory: optional DirectoryRepository, for "Remove from the list".
function CrafterActions:Init(contacts, reports, directory)
    self.contacts = contacts
    self.reports = reports
    self.directory = directory
end

local function Toggle(label, on)
    return on and string.format("|cff40c040%s|r", label) or label
end

-- Report a player: prints why it was refused, if it was.
function CrafterActions:Report(key, reason)
    local ok, why = self.reports:Report(key, reason)
    if ok then NS.Print(L.REPORT_SENT, key) else NS.Print(L[why] or why) end
    return ok
end

function CrafterActions:Items(key)
    local contacts, reports = self.contacts, self.reports
    local items = {
        { label = Toggle(L.MENU_FAVORITE, contacts:IsFavorite(key)), fn = function() contacts:Toggle("favorites", key) end },
        { label = Toggle(L.MENU_BLOCK, contacts:IsBlocked(key)), fn = function() contacts:Toggle("blocked", key) end },
    }
    local entry = self.directory and self.directory:Get(key)
    if entry and NS.DirectoryRepository.Trust(entry.source) < NS.VERIFIED_TRUST then
        items[#items + 1] = { label = L.MENU_REMOVE, fn = function() self.directory:Remove(key) end }
    end
    if reports:IsEnabled() then
        local canReport = reports:CanReport(key)
        for _, reason in ipairs(NS.ReportService.REASONS) do
            items[#items + 1] = {
                label = string.format(L.MENU_REPORT, L[string.format("REPORT_REASON_%d", reason)]),
                disabled = not canReport,
                fn = function() self:Report(key, reason) end,
            }
        end
        if reports.repository:Mine()[key] then
            items[#items + 1] = { label = L.MENU_WITHDRAW, fn = function() reports:Withdraw(key) end }
        end
        if contacts:IsTrusted(key) or reports:Score(key) > 0 then
            items[#items + 1] = { label = Toggle(L.MENU_TRUST, contacts:IsTrusted(key)), fn = function() contacts:Toggle("trusted", key) end }
        end
    end
    return items
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- WatchService: alerts when a crafter who knows a watched item shows up (an announce, a
-- reply, a chat ad: any directory update about them). Option watchAlert. One alert per
-- crafter and item per hour.

local ADDON, NS = ...
local L = NS.L

local WatchService = NS.Class()
NS.WatchService = WatchService

local ALERT_COOLDOWN = 3600
local FRESH = 10    -- only entries updated just now (not a directory refresh)

-- deps: { bus, settings, watchList, directory, identity, contacts, reports, toast }
function WatchService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.lastAlert = {}
    self.bus:Subscribe(NS.Events.DIRECTORY_UPDATED, function(key) self:OnUpdated(key) end)
end

-- Public for tests: returns the item id an alert was raised for, or nil.
function WatchService:OnUpdated(key)
    if self.settings:Get("watchAlert") ~= true or type(key) ~= "string" then return nil end
    local e = self.directory:Get(key)
    if not e or e.optedOut or e.demo or time() - (e.lastSeen or 0) > FRESH then return nil end
    if self.contacts:IsBlocked(key) or self.reports:IsBlacklisted(key) then return nil end
    for _, itemID in ipairs(self.watchList:Items()) do
        local id = string.format("%s:%d", key, itemID)
        if e.knownItems[itemID] and (not self.lastAlert[id] or GetTime() - self.lastAlert[id] > ALERT_COOLDOWN) then
            self.lastAlert[id] = GetTime()
            local link = NS.LinkParser.ItemLink(itemID)
            local name = e.name or key
            self.toast:Show(string.format(L.WATCH_ALERT, name, link), {
                label = L.WHISPER,
                fn = function() NS.Widgets.Whisper(key, string.format(L.WHISPER_TEMPLATE, link)) end,
            })
            return itemID
        end
    end
    return nil
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- EventBus: internal events between layers (Observer pattern). A layer publishes what
-- happened; others subscribe without a direct dependency on the publisher.

local ADDON, NS = ...

-- Internal event names, in one place so a typo fails loudly instead of silently.
NS.Events = {
    SETTINGS_CHANGED = "SETTINGS_CHANGED",             -- key, value
    OWN_PROFESSIONS_CHANGED = "OWN_PROFESSIONS_CHANGED",
    OWN_RECIPES_CHANGED = "OWN_RECIPES_CHANGED",       -- skillLineID, count
    LINKED_PROFESSION_READ = "LINKED_PROFESSION_READ", -- snapshot of another player's window
    CRAFTER_OBSERVED = "CRAFTER_OBSERVED",             -- observation (see DirectoryRepository)
    CRAFTER_LEFT = "CRAFTER_LEFT",                     -- key: crafter no longer available
    DIRECTORY_UPDATED = "DIRECTORY_UPDATED",
    CHANNEL_STATE_CHANGED = "CHANNEL_STATE_CHANGED",   -- state, channelName
    PEER_JOINED = "PEER_JOINED",                       -- name: someone else on the hidden channel
    PEER_LEFT = "PEER_LEFT",                           -- name
    DELIVERY_MODE_CHANGED = "DELIVERY_MODE_CHANGED",   -- "channel" or "whisper"
    QUERY_STARTED = "QUERY_STARTED",                   -- query
    QUERY_RESULTS_UPDATED = "QUERY_RESULTS_UPDATED",   -- query, results
    CONTACTS_CHANGED = "CONTACTS_CHANGED",             -- key: favorite, blocked or trusted changed
    REPORTS_CHANGED = "REPORTS_CHANGED",               -- key: reports about this player changed
    WATCH_CHANGED = "WATCH_CHANGED",                   -- itemID
}

local EventBus = NS.Class()
NS.EventBus = EventBus

function EventBus:Init()
    self.listeners = {}
end

-- Returns a token to pass to Unsubscribe.
function EventBus:Subscribe(event, fn)
    assert(NS.Events[event], string.format("unknown event %s", tostring(event)))
    local list = self.listeners[event] or {}
    self.listeners[event] = list
    local token = { event = event, fn = fn }
    list[#list + 1] = token
    return token
end

function EventBus:Unsubscribe(token)
    local list = token and self.listeners[token.event]
    if not list then return end
    for i = #list, 1, -1 do
        if list[i] == token then table.remove(list, i) end
    end
end

function EventBus:Publish(event, ...)
    assert(NS.Events[event], string.format("unknown event %s", tostring(event)))
    -- Copy: a listener may subscribe or unsubscribe while we iterate.
    for _, token in ipairs(NS.CopyList(self.listeners[event])) do
        NS.SafeCall(token.fn, ...)
    end
end

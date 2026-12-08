-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- WatchList: items the player waits for a crafter of (FindMyCrafterDB.watch, itemID -> true).
-- WatchService raises an alert when a crafter who knows one of them shows up.

local ADDON, NS = ...

local WatchList = NS.Class()
NS.WatchList = WatchList

local MAX_ITEMS = 50

function WatchList:Init(store, bus)
    self.store = store
    self.bus = bus
end

function WatchList:Has(itemID)
    return self.store[itemID] == true
end

-- Returns false when the list is full.
function WatchList:Set(itemID, on)
    if type(itemID) ~= "number" then return false end
    if on and not self.store[itemID] and #self:Items() >= MAX_ITEMS then return false end
    self.store[itemID] = on and true or nil
    self.bus:Publish(NS.Events.WATCH_CHANGED, itemID)
    return true
end

function WatchList:Items()
    local out = {}
    for id in pairs(self.store) do out[#out + 1] = id end
    table.sort(out)
    return out
end

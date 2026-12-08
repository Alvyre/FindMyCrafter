-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ContactsRepository: the player's own lists of other players, kept on this account
-- only and never sent (Repository over FindMyCrafterDB.contacts):
--   favorites: shown first, and their thief reports weigh double;
--   blocked:   hidden everywhere, their queries and reports ignored;
--   trusted:   "trust anyway", shared thief reports don't hide them.

local ADDON, NS = ...

local ContactsRepository = NS.Class()
NS.ContactsRepository = ContactsRepository

ContactsRepository.FAVORITES = "favorites"
ContactsRepository.BLOCKED = "blocked"
ContactsRepository.TRUSTED = "trusted"

local LISTS = { favorites = true, blocked = true, trusted = true }

function ContactsRepository:Init(store, bus)
    self.store = store
    self.bus = bus
    for list in pairs(LISTS) do
        if type(store[list]) ~= "table" then store[list] = {} end
    end
end

function ContactsRepository:Has(list, key)
    return key ~= nil and self.store[list][key] == true
end

function ContactsRepository:Set(list, key, on)
    assert(LISTS[list], string.format("unknown list %s", tostring(list)))
    if type(key) ~= "string" then return end
    self.store[list][key] = on and true or nil
    -- A blocked player is no favorite, and the other way round.
    if on and list == "blocked" then self.store.favorites[key] = nil end
    if on and list == "favorites" then self.store.blocked[key] = nil end
    self.bus:Publish(NS.Events.CONTACTS_CHANGED, key)
end

function ContactsRepository:Toggle(list, key)
    self:Set(list, key, not self:Has(list, key))
    return self:Has(list, key)
end

function ContactsRepository:IsFavorite(key) return self:Has("favorites", key) end
function ContactsRepository:IsBlocked(key) return self:Has("blocked", key) end
function ContactsRepository:IsTrusted(key) return self:Has("trusted", key) end

-- Sorted keys of a list.
function ContactsRepository:Keys(list)
    local out = {}
    for key in pairs(self.store[list]) do out[#out + 1] = key end
    table.sort(out)
    return out
end

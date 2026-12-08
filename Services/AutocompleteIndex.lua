-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- AutocompleteIndex: suggestions for the search box, from what the client already knows:
-- recipes of our characters, items crafters are known for, the watch list. A suggestion
-- with an item id searches that item exactly (better across languages than text).

local ADDON, NS = ...

local AutocompleteIndex = NS.Class()
NS.AutocompleteIndex = AutocompleteIndex

local MAX_SUGGESTIONS = 6
local MIN_LENGTH = 3

-- deps: { bus, characters, directory, watchList }
function AutocompleteIndex:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.entries = nil      -- built on first use, dropped when the sources change
    local reset = function() self.entries = nil end
    for _, event in ipairs({ "OWN_RECIPES_CHANGED", "DIRECTORY_UPDATED", "WATCH_CHANGED" }) do
        self.bus:Subscribe(NS.Events[event], reset)
    end
end

local function ItemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    return type(name) == "string" and not NS.IsSecret(name) and name or nil
end

function AutocompleteIndex:Build()
    local entries, seen = {}, {}
    local function add(label, query)
        local id = string.format("%s:%s", query.kind, tostring(query.value))
        if label and not seen[id] then
            seen[id] = true
            entries[#entries + 1] = { label = label, lower = label:lower(), query = query }
        end
    end
    for _, c in pairs(self.characters.store) do
        for recipeID, r in pairs(c.recipes or {}) do
            if r.itemID and r.itemID > 0 then
                add(ItemName(r.itemID) or r.name, { kind = "item", value = r.itemID })
            else
                add(r.name, { kind = "spell", value = recipeID })
            end
        end
    end
    for _, e in pairs(self.directory.store) do
        for itemID in pairs(e.knownItems or {}) do add(ItemName(itemID), { kind = "item", value = itemID }) end
    end
    for _, itemID in ipairs(self.watchList:Items()) do add(ItemName(itemID), { kind = "item", value = itemID }) end
    self.entries = entries
end

-- List of { label, query }: names that start with the text first, then the others.
function AutocompleteIndex:Suggest(text)
    if type(text) ~= "string" or #text < MIN_LENGTH or text:find("|", 1, true) then return {} end
    if not self.entries then self:Build() end
    local needle = text:lower()
    local starts, contains = {}, {}
    for _, e in ipairs(self.entries) do
        local at = e.lower:find(needle, 1, true)
        if at == 1 then starts[#starts + 1] = e elseif at then contains[#contains + 1] = e end
    end
    local byLabel = function(a, b) return a.label < b.label end
    table.sort(starts, byLabel)
    table.sort(contains, byLabel)
    local out = {}
    for _, list in ipairs({ starts, contains }) do
        for _, e in ipairs(list) do
            if #out < MAX_SUGGESTIONS then out[#out + 1] = { label = e.label, query = e.query } end
        end
    end
    return out
end

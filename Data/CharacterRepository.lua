-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- CharacterRepository: our own characters, their professions and the recipes read from
-- their profession windows (Repository over FindMyCrafterDB.characters).

local ADDON, NS = ...

local CharacterRepository = NS.Class()
NS.CharacterRepository = CharacterRepository

-- store: FindMyCrafterDB.characters; identity: PlayerIdentity.
function CharacterRepository:Init(store, identity)
    self.store = store
    self.identity = identity
end

function CharacterRepository:Current()
    local key = self.identity:MyKey()
    local c = self.store[key]
    if not c then
        c = { professions = {}, recipes = {} }
        self.store[key] = c
    end
    c.classFile = self.identity:MyClass() or c.classFile
    return c
end

-- professions: [skillLineID] = { level = , maxLevel = }. Returns true if anything changed.
function CharacterRepository:SetProfessions(professions)
    local c = self:Current()
    local changed = false
    for id, p in pairs(professions) do
        local old = c.professions[id]
        if not old or old.level ~= p.level or old.maxLevel ~= p.maxLevel then changed = true end
    end
    for id in pairs(c.professions) do
        if not professions[id] then changed = true end
    end
    c.professions = professions
    -- Recipes of a profession the character dropped are no longer valid.
    for recipeID, r in pairs(c.recipes) do
        if not professions[r.skillLineID] then c.recipes[recipeID] = nil end
    end
    return changed
end

-- Replaces the recipes of one profession with what its window shows.
-- recipes: list of { recipeID = , itemID = , name = }.
function CharacterRepository:SetRecipes(skillLineID, recipes)
    local c = self:Current()
    for recipeID, r in pairs(c.recipes) do
        if r.skillLineID == skillLineID then c.recipes[recipeID] = nil end
    end
    for _, r in ipairs(recipes) do
        c.recipes[r.recipeID] = { skillLineID = skillLineID, itemID = r.itemID, name = r.name }
    end
end

function CharacterRepository:Professions()
    return self:Current().professions
end

-- Recipes of the current character that answer a query, skipping the professions
-- that `isShared(skillLineID)` refuses. query: { kind = "item"|"spell"|"text", value = }.
-- Returns a list of { recipeID, itemID, skillLineID }, sorted by recipe id.
function CharacterRepository:FindRecipes(query, isShared)
    local out = {}
    local text = query.kind == "text" and tostring(query.value):lower() or nil
    for recipeID, r in pairs(self:Current().recipes) do
        if isShared(r.skillLineID) then
            local match
            if query.kind == "item" then
                match = r.itemID == query.value
            elseif query.kind == "spell" then
                match = recipeID == query.value
            elseif text and text ~= "" and r.name then
                match = r.name:lower():find(text, 1, true) ~= nil
            end
            if match then
                out[#out + 1] = { recipeID = recipeID, itemID = r.itemID or 0, skillLineID = r.skillLineID }
            end
        end
    end
    table.sort(out, function(a, b) return a.recipeID < b.recipeID end)
    return out
end

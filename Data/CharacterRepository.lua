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
    c.faction = self.identity:MyFaction()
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
        c.recipes[r.recipeID] = { skillLineID = skillLineID, itemID = r.itemID, name = r.name,
            reagents = r.reagents and #r.reagents > 0 and r.reagents or nil,
            hasCooldown = r.hasCooldown, cooldownEnd = r.cooldownEnd }
    end
end

function CharacterRepository:Professions()
    return self:Current().professions
end

local function Matches(query, recipeID, r, text)
    if query.kind == "item" then return r.itemID == query.value end
    if query.kind == "spell" then return recipeID == query.value end
    return text ~= nil and text ~= "" and r.name ~= nil and r.name:lower():find(text, 1, true) ~= nil
end

-- Recipes of one character that answer a query, skipping the professions that
-- `isShared(skillLineID)` refuses. query: { kind = "item"|"spell"|"text", value = }.
-- Returns a list of { recipeID, itemID, skillLineID, reagents, hasCooldown, cooldownEnd,
-- owner = character key }, sorted by recipe id.
function CharacterRepository:FindRecipesOf(key, query, isShared)
    local out = {}
    local c = self.store[key]
    if not c then return out end
    local text = query.kind == "text" and tostring(query.value):lower() or nil
    for recipeID, r in pairs(c.recipes or {}) do
        if isShared(r.skillLineID) and Matches(query, recipeID, r, text) then
            out[#out + 1] = { recipeID = recipeID, itemID = r.itemID or 0, skillLineID = r.skillLineID,
                reagents = r.reagents, hasCooldown = r.hasCooldown, cooldownEnd = r.cooldownEnd, owner = key }
        end
    end
    table.sort(out, function(a, b) return a.recipeID < b.recipeID end)
    return out
end

function CharacterRepository:FindRecipes(query, isShared)
    self:Current()
    return self:FindRecipesOf(self.identity:MyKey(), query, isShared)
end

-- Same search over our other characters on this realm and side (their recipes come
-- from their last session). The current character comes first.
function CharacterRepository:FindRecipesAll(query, isShared)
    local me = self.identity:MyKey()
    local out = self:FindRecipes(query, isShared)
    local realm = self.identity:MyRealm()
    local faction = self.identity:MyFaction()
    for key, c in pairs(self.store) do
        local sameRealm = realm == "" or key:sub(-#realm) == realm
        if key ~= me and sameRealm and (c.faction == nil or c.faction == faction) then
            for _, r in ipairs(self:FindRecipesOf(key, query, isShared)) do out[#out + 1] = r end
        end
    end
    return out
end

-- Profession link of the current character, read when its window opens.
function CharacterRepository:SetTradeLink(skillLineID, link)
    local c = self:Current()
    c.tradeLinks = c.tradeLinks or {}
    c.tradeLinks[skillLineID] = link
end

function CharacterRepository:TradeLinks()
    return self:Current().tradeLinks or {}
end

-- Recipes of the current character that have a cooldown, in shared professions:
-- list of { recipeID, itemID, minutes } (minutes left, 0 = ready), by recipe id.
function CharacterRepository:Cooldowns(isShared)
    local out = {}
    for recipeID, r in pairs(self:Current().recipes) do
        if r.hasCooldown and isShared(r.skillLineID) then
            local left = (r.cooldownEnd or 0) - time()
            out[#out + 1] = { recipeID = recipeID, itemID = r.itemID or 0, minutes = left > 0 and math.ceil(left / 60) or 0 }
        end
    end
    table.sort(out, function(a, b) return a.recipeID < b.recipeID end)
    return out
end

-- Professions of any of our characters (key -> professions).
function CharacterRepository:ProfessionsOf(key)
    local c = self.store[key]
    return c and c.professions or {}
end

-- Display name of one of our characters ("Name" out of "Name-Realm").
function CharacterRepository:NameOf(key)
    return (key:match("^(.-)%-") or key)
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ClassicRecipeReader: fallback Strategy with the classic GetTradeSkill* functions, for a
-- build that would drop C_TradeSkillUI. Same snapshot shape as ModernRecipeReader.
-- Collapsed headers hide their recipes: what is hidden is simply not read this time.

local ADDON, NS = ...

local ClassicRecipeReader = NS.Class()
NS.ClassicRecipeReader = ClassicRecipeReader

function ClassicRecipeReader:Init(catalog)
    self.catalog = catalog
end

function ClassicRecipeReader:IsAvailable()
    return GetNumTradeSkills ~= nil and GetTradeSkillInfo ~= nil and GetTradeSkillLine ~= nil
end

function ClassicRecipeReader:Read()
    local name, level, maxLevel = GetTradeSkillLine()
    local skillLineID = type(name) == "string" and self.catalog:NameIndex()[name:lower()]
    if not skillLineID then return nil end
    local linkedPlayer
    if IsTradeSkillLinked then
        local isLinked, player = IsTradeSkillLinked()
        linkedPlayer = isLinked and player or nil
    end

    local recipes = {}
    for i = 1, GetNumTradeSkills() or 0 do
        local recipeName, kind = GetTradeSkillInfo(i)
        if recipeName and kind ~= "header" and kind ~= "subheader" then
            local recipeLink = GetTradeSkillRecipeLink and GetTradeSkillRecipeLink(i)
            local itemLink = GetTradeSkillItemLink and GetTradeSkillItemLink(i)
            local recipeID = recipeLink and tonumber(recipeLink:match("enchant:(%d+)") or recipeLink:match("spell:(%d+)"))
            local itemID = itemLink and tonumber(itemLink:match("item:(%d+)")) or 0
            if recipeID then
                recipes[#recipes + 1] = { recipeID = recipeID, itemID = itemID, name = recipeName }
            end
        end
    end
    return {
        skillLineID = skillLineID,
        level = tonumber(level) or 0,
        maxLevel = tonumber(maxLevel) or 0,
        linkedPlayer = linkedPlayer,
        recipes = recipes,
    }
end

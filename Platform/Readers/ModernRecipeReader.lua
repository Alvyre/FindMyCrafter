-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ModernRecipeReader: reads the open profession window with C_TradeSkillUI (Strategy;
-- the reading UsedIn does on Forever). Works for our own window and for a window opened
-- from another player's profession link.
--
-- Read() returns a snapshot, or nil when nothing readable is open:
--   { skillLineID, level, maxLevel, linkedPlayer = name or nil,
--     recipes = { { recipeID, itemID, name, reagents, hasCooldown, cooldownEnd }, ... } }
--   learned recipes only; reagents = { { itemID, count } }, basic reagents only.

local ADDON, NS = ...

local ModernRecipeReader = NS.Class()
NS.ModernRecipeReader = ModernRecipeReader

function ModernRecipeReader:Init(catalog)
    self.catalog = catalog
end

function ModernRecipeReader:IsAvailable()
    return C_TradeSkillUI ~= nil and C_TradeSkillUI.GetAllRecipeIDs ~= nil and C_TradeSkillUI.GetRecipeInfo ~= nil
end

local function Call(fn, ...)
    if not fn then return nil end
    local ok, a, b, c, d = pcall(fn, ...)
    if ok then return a, b, c, d end
    return nil
end

local MAX_REAGENTS = 8

-- Basic reagents of a schematic: { { itemID, count } }.
local function Reagents(schematic)
    local out = {}
    for _, slot in ipairs(schematic and schematic.reagentSlotSchematics or {}) do
        local basic = Enum and Enum.CraftingReagentType and Enum.CraftingReagentType.Basic
        local reagent = slot.reagents and slot.reagents[1]
        if reagent and reagent.itemID and (basic == nil or slot.reagentType == basic) and #out < MAX_REAGENTS then
            out[#out + 1] = { itemID = reagent.itemID, count = tonumber(slot.quantityRequired) or 1 }
        end
    end
    return out
end

-- hasCooldown, end time (time() based, 0 when ready).
local function Cooldown(recipeID)
    local cooldown, _, charges, maxCharges = Call(C_TradeSkillUI.GetRecipeCooldown, recipeID)
    if cooldown == nil and not (maxCharges and maxCharges > 0) then return false, 0 end
    if (cooldown or 0) > 0 and not (charges and charges > 0) then return true, time() + math.floor(cooldown) end
    return true, 0
end

function ModernRecipeReader:Read()
    local ui = C_TradeSkillUI
    if Call(ui.IsTradeSkillGuild) or Call(ui.IsNPCCrafting) then return nil end
    local isLinked, linkedPlayer = Call(ui.IsTradeSkillLinked)
    local base = Call(ui.GetBaseProfessionInfo)
    local skillLineID = base and self.catalog:BaseId(base.professionID, base.parentProfessionID)
    if not skillLineID then return nil end

    local recipes = {}
    for _, recipeID in ipairs(Call(ui.GetAllRecipeIDs) or {}) do
        local info = Call(ui.GetRecipeInfo, recipeID)
        if info and info.learned and not info.isRecraft then
            local schematic = Call(ui.GetRecipeSchematic, recipeID, false)
            local itemID = schematic and schematic.outputItemID or 0
            local hasCooldown, cooldownEnd = Cooldown(recipeID)
            recipes[#recipes + 1] = { recipeID = recipeID, itemID = itemID or 0, name = info.name,
                reagents = Reagents(schematic), hasCooldown = hasCooldown or nil, cooldownEnd = cooldownEnd }
        end
    end
    return {
        skillLineID = skillLineID,
        level = tonumber(base.skillLevel) or 0,
        maxLevel = tonumber(base.maxSkillLevel) or 0,
        linkedPlayer = isLinked and linkedPlayer or nil,
        recipes = recipes,
    }
end

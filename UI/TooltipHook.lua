-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- TooltipHook: "Who can craft" lines in item tooltips, from the local directory (no
-- network): number of known crafters and the first names, our own characters first.
-- Option showTooltip. Same hook as UsedIn's Tooltip.lua.

local ADDON, NS = ...
local L = NS.L

local TooltipHook = NS.Class()
NS.TooltipHook = TooltipHook

local MAX_NAMES = 3

-- deps: { settings, directory, characters, contacts, reports }
function TooltipHook:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
end

function TooltipHook:Install()
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType) then return false end
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
        if tooltip ~= GameTooltip and tooltip ~= ItemRefTooltip then return end
        local itemID = data and data.id
        if type(itemID) ~= "number" or NS.IsSecret(itemID) then return end
        NS.SafeCall(self.AddLines, self, tooltip, itemID)
    end)
    return true
end

-- Names of who can craft itemID: our characters ("me"), then other crafters.
function TooltipHook:Crafters(itemID)
    local mine, others = {}, {}
    local query = { kind = "item", value = itemID }
    for key in pairs(self.characters.store) do
        if #self.characters:FindRecipesOf(key, query, function() return true end) > 0 then
            mine[#mine + 1] = self.characters:NameOf(key)
        end
    end
    for _, row in ipairs(self.directory:CraftersOf("item", itemID)) do
        if not row.entry.demo and not self.contacts:IsBlocked(row.key) and not self.reports:IsBlacklisted(row.key) then
            others[#others + 1] = row.entry.name or row.key
        end
    end
    table.sort(mine)
    return mine, others
end

function TooltipHook:AddLines(tooltip, itemID)
    if self.settings:Get("showTooltip") ~= true then return end
    local mine, others = self:Crafters(itemID)
    if #mine == 0 and #others == 0 then return end
    if #mine > 0 then tooltip:AddLine(string.format(L.TOOLTIP_MINE, table.concat(mine, ", ")), 0.4, 0.8, 1) end
    if #others > 0 then
        local names = {}
        for i = 1, math.min(MAX_NAMES, #others) do names[i] = others[i] end
        local text = table.concat(names, ", ")
        if #others > MAX_NAMES then text = string.format("%s, +%d", text, #others - MAX_NAMES) end
        tooltip:AddLine(string.format(L.TOOLTIP_CRAFTERS, #others, text), 0.4, 0.8, 1)
    end
    if tooltip.Show then tooltip:Show() end
end

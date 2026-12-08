-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- CrafterRowFormatter: turns a crafter (from the directory or a query reply) into the
-- view model a CrafterRow displays. Shared by both presenters.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local CrafterRowFormatter = NS.Class()
NS.CrafterRowFormatter = CrafterRowFormatter

function CrafterRowFormatter:Init(catalog)
    self.catalog = catalog
end

-- All professions of an entry, best level first: "Alchemy 245, Mining 120".
function CrafterRowFormatter:ProfessionList(professions)
    local ids = {}
    for id in pairs(professions or {}) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return (professions[a].level or 0) > (professions[b].level or 0) end)
    local parts = {}
    for _, id in ipairs(ids) do parts[#parts + 1] = Widgets.Profession(self.catalog, id, professions[id].level) end
    return table.concat(parts, ", ")
end

-- c: { key, name, classFile, languages, source, lastSeen, professions or skillLineID + level,
--      recipes = { { recipeID, itemID } } }
function CrafterRowFormatter:Format(c)
    local profession
    if c.skillLineID then
        profession = Widgets.Profession(self.catalog, c.skillLineID, c.level)
    else
        profession = self:ProfessionList(c.professions)
    end
    local catalog = self.catalog
    return {
        name = Widgets.ClassColoredName(c.name, c.classFile),
        languages = Widgets.Languages(c.languages),
        profession = profession,
        source = Widgets.SourceBadge(c.source),
        seen = c.answered and L.ONLINE or Widgets.Ago(c.lastSeen),
        target = c.key,
        tooltip = function(tooltip)
            tooltip:AddLine(Widgets.ClassColoredName(c.name, c.classFile))
            tooltip:AddLine(Widgets.SourceBadge(c.source))
            if c.professions then
                for id, p in pairs(c.professions) do
                    tooltip:AddLine(Widgets.Profession(catalog, id, p.level), 1, 1, 1)
                end
            end
            for _, r in ipairs(c.recipes or {}) do
                local name = r.itemID > 0 and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(r.itemID)
                name = name or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(r.recipeID))
                if name then tooltip:AddLine(string.format("- %s", name), 0.8, 0.8, 0.8) end
            end
            if c.source == "chat" then tooltip:AddLine(L.UNVERIFIED_HINT, 0.7, 0.7, 0.7, true) end
        end,
    }
end

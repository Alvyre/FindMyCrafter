-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- DemoService: "/fmc test" fills the directory with made-up crafters, to try the window
-- without anyone else online. Demo entries carry demo = true: no whisper button, never
-- forwarded, removed by the next "/fmc test" and at the next login.

local ADDON, NS = ...

local DemoService = NS.Class()
NS.DemoService = DemoService

-- name, class, languages, zone, { [skillLineID] = level }, known items
local CRAFTERS = {
    { "Demo Aline", "MAGE", { "frFR" }, "Stormwind", { [197] = 300 }, { 14154, 4245, 2996 } },
    { "Demo Bjorn", "WARRIOR", { "deDE", "enUS" }, "Ironforge", { [164] = 290, [186] = 300 }, { 12773, 3859 } },
    { "Demo Carmen", "PRIEST", { "esES" }, "Stormwind", { [171] = 280, [182] = 300 }, { 13444, 3928 } },
    { "Demo Dylan", "ROGUE", { "enUS" }, "Orgrimmar", { [165] = 260, [393] = 300 }, { 15047, 4251 } },
    { "Demo Elise", "PALADIN", { "frFR", "enUS" }, "Darnassus", { [333] = 300, [197] = 225 }, { 14154 } },
    { "Demo Farid", "HUNTER", { "frFR" }, "Undercity", { [202] = 250, [186] = 240 }, { 10645, 4384 } },
    { "Demo Greta", "DRUID", { "deDE" }, "Ironforge", { [185] = 300, [129] = 300 }, { 13931, 14530 } },
    { "Demo Hugo", "WARLOCK", { "frFR", "esES" }, "Stormwind", { [197] = 150 }, { 2996, 4245 } },
}

-- Simulated answers to a search while the demo is on (screenshots, trying the addon):
-- level, alt, minutes of cooldown left (nil = no cooldown).
local ANSWERS = {
    { "Demo Carmen", 300, nil, 0 },
    { "Demo Aline", 295, nil, nil },
    { "Demo Elise", 285, nil, 95 },
    { "Demo Bjorn", 275, "Demo Brann", nil },
    { "Demo Hugo", 260, nil, nil },
    { "Demo Farid", 240, nil, 600 },
    { "Demo Greta", 225, nil, nil },
}

-- Known recipes for the answers: item -> { recipe spell, profession, reagents }.
local RECIPES = {
    [9187] = { 11467, 171, { { itemID = 8838, count = 1 }, { itemID = 3821, count = 1 }, { itemID = 3372, count = 1 } } },
}
local DEFAULT_REAGENTS = { { itemID = 2589, count = 3 }, { itemID = 2320, count = 1 } }

-- requester: RequesterService, fed with the simulated answers.
function DemoService:Init(bus, directory, requester)
    self.bus = bus
    self.directory = directory
    self.requester = requester
    if bus and requester then
        bus:Subscribe(NS.Events.QUERY_STARTED, function(query) self:OnQuery(query) end)
    end
end

-- The profession that makes an item: our own recipes or what the directory knows.
function DemoService:ProfessionOf(query)
    local known = RECIPES[query.value]
    if query.kind == "item" and known then return known[2] end
    for _, row in ipairs(self.directory:CraftersOf(query.kind == "spell" and "spell" or "item", query.value)) do
        local e = row.entry
        local id = query.kind == "spell" and e.knownSpells[query.value] or e.knownItems[query.value]
        if id and id ~= 0 then return id end
    end
    return 171
end

-- Demo on: the demo crafters answer the search one after the other, as real players do.
function DemoService:OnQuery(query)
    if not self:IsActive() or query.kind == "text" then return end
    local queryId = self.requester:Current().queryId
    local known = query.kind == "item" and RECIPES[query.value]
    local skillLineID = self:ProfessionOf(query)
    local recipeID = known and known[1] or (query.kind == "spell" and query.value or query.value)
    local itemID = query.kind == "item" and query.value or 0
    local reagents = known and known[3] or DEFAULT_REAGENTS
    for i, answer in ipairs(ANSWERS) do
        local name, level, alt, cooldown = answer[1], answer[2], answer[3], answer[4]
        local entry = self.directory:Get(name)
        C_Timer.After(0.4 * i + math.random() * 0.3, function()
            local current = self.requester:Current()
            if not current or current.queryId ~= queryId then return end
            local context = { sender = name, name = name }
            self.requester:OnReply({ queryId = queryId, languages = entry and entry.languages or { "enUS" },
                skillLineID = skillLineID, level = level, alt = alt,
                recipes = { { recipeID = recipeID, itemID = itemID, cooldownMinutes = cooldown } } }, context)
            self.requester:OnReagents({ queryId = queryId, recipeID = recipeID, reagents = reagents }, context)
        end)
    end
end

function DemoService:IsActive()
    for _, e in pairs(self.directory.store) do
        if e.demo then return true end
    end
    return false
end

-- Adds the demo crafters, or removes them when they are there. Returns true if added.
function DemoService:Toggle()
    if self:IsActive() then
        for key, e in pairs(self.directory.store) do
            if e.demo then self.directory.store[key] = nil end
        end
        self.bus:Publish(NS.Events.DIRECTORY_UPDATED)
        return false
    end
    for _, c in ipairs(CRAFTERS) do
        local professions, items = {}, {}
        for id, level in pairs(c[5]) do professions[id] = { level = level, maxLevel = 300 } end
        local first = next(c[5])
        for _, itemID in ipairs(c[6]) do items[itemID] = first end
        self.directory:Observe({ key = c[1], name = c[1], classFile = c[2], languages = c[3], zone = c[4],
            source = "addon", professions = professions, replaceProfessions = true, knownItems = items, demo = true })
    end
    return true
end

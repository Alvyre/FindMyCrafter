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

function DemoService:Init(bus, directory)
    self.bus = bus
    self.directory = directory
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

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ProfessionReader: the character's professions and levels (Adapter). Same sources as
-- UsedIn on Forever: C_SkillInfo first, then GetProfessions()/GetProfessionInfo().

local ADDON, NS = ...

local ProfessionReader = NS.Class()
NS.ProfessionReader = ProfessionReader

function ProfessionReader:Init(catalog)
    self.catalog = catalog
end

local function Put(found, id, level, maxLevel)
    if not id then return end
    level = tonumber(level) or 0
    local old = found[id]
    if not old or level > old.level then
        found[id] = { level = level, maxLevel = tonumber(maxLevel) or level }
    end
end

-- Returns [skillLineID] = { level, maxLevel }, or nil if the client has no API for it.
function ProfessionReader:Read()
    local found, ok = {}, false
    if C_SkillInfo and C_SkillInfo.GetNumSkillLines and C_SkillInfo.GetSkillLineInfo then
        ok = true
        for i = 1, C_SkillInfo.GetNumSkillLines() or 0 do
            local info = C_SkillInfo.GetSkillLineInfo(i)
            if type(info) == "table" and not info.isHeader then
                Put(found, self.catalog:BaseId(info.skillID), info.rank, info.maxRank)
            end
        end
    end
    if GetProfessions and GetProfessionInfo then
        ok = true
        for _, index in pairs({ GetProfessions() }) do
            local _, _, rank, maxRank, _, _, skillLine = GetProfessionInfo(index)
            Put(found, self.catalog:BaseId(skillLine), rank, maxRank)
        end
    end
    if not ok then return nil end
    return found
end

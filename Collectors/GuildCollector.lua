-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- GuildCollector: guild members' professions from the guild profession list, when the
-- client has that API (GetGuildTradeSkillInfo). Not confirmed on Forever: `/fmc probe`
-- tells. Without it, this collector stays off and the UsedIn bridge covers the guild.

local ADDON, NS = ...

local GuildCollector = NS.Class(NS.Collector)
NS.GuildCollector = GuildCollector

function GuildCollector:Init(bus, identity, catalog)
    self:Setup(bus, "guild", "collectGuild")
    self.identity = identity
    self.catalog = catalog
    self.refresh = NS.Debounce(2, function() self:Read() end)
    NS.RegisterModule(self)
end

function GuildCollector:IsAvailable()
    return GetNumGuildTradeSkill ~= nil and GetGuildTradeSkillInfo ~= nil
end

function GuildCollector:OnEnable()
    if QueryGuildRecipes then pcall(QueryGuildRecipes) end
    self.refresh()
end

-- Rows are headers (one per profession) followed by that profession's members.
function GuildCollector:Read()
    if not self.enabled or not (IsInGuild and IsInGuild()) then return end
    local current
    for i = 1, GetNumGuildTradeSkill() or 0 do
        local skillID, _, _, headerName, _, _, _, playerName, playerNameWithRealm, _, _, _, skill, classFile =
            GetGuildTradeSkillInfo(i)
        if headerName then
            current = self.catalog:BaseId(skillID)
        elseif current and playerName and not NS.IsSecret(playerName) then
            local key, name = self.identity:Normalize(playerNameWithRealm or playerName)
            name = self.identity:CleanName(name)
            if key and name and not self.identity:IsMe(playerNameWithRealm or playerName) then
                self:Observe({
                    key = key, name = name, classFile = self.identity:CleanClass(classFile),
                    professions = { [current] = { level = tonumber(skill) or 0 } },
                })
            end
        end
    end
end

function GuildCollector:GUILD_TRADESKILL_UPDATE() self.refresh() end
function GuildCollector:GUILD_RECIPE_KNOWN_BY_MEMBERS() self.refresh() end
function GuildCollector:PLAYER_GUILD_UPDATE() self.refresh() end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ArtisanNetworkCollector: listens to the "hello" messages of the Artisan Network addon
-- (prefix "ArtisanNet", on guild, group and whispers) to list its users as crafters.
-- Read only: FindMyCrafter never sends on that prefix and never asks for their recipe
-- lists. Their players send it themselves, so entries count as verified.
--
-- Artisan Network hello (fields split by "^", numbers in base 36; read from its Comm.lua):
--   H^ver^scope^hash^login^summary^class^level^session^busy^outside^faction^note
--   scope A/G/N = everyone / guild / nobody; summary = "id.rank.max[.spec],..." and note
--   are only filled in when the receiver may see them.

local ADDON, NS = ...
local Base36 = NS.Base36

local ArtisanNetworkCollector = NS.Class(NS.Collector)
NS.ArtisanNetworkCollector = ArtisanNetworkCollector

local PREFIX = "ArtisanNet"
local MAX_NOTE = 40

function ArtisanNetworkCollector:Init(bus, identity, catalog, transport)
    self:Setup(bus, "artisanNet", "collectArtisanNet")
    self.identity = identity
    self.catalog = catalog
    transport:Subscribe(PREFIX, function(text, chatType, sender) self:OnMessage(text, chatType, sender) end)
end

-- "a.b.c,d.e.f" -> { [id] = { level, maxLevel } } for the professions we know.
function ArtisanNetworkCollector:DecodeSummary(summary)
    local out = {}
    for token in (summary or ""):gmatch("[^,]+") do
        local id, level, maxLevel = token:match("^(%w+)%.(%w+)%.(%w+)")
        id, level, maxLevel = Base36.Decode(id), Base36.Decode(level), Base36.Decode(maxLevel)
        id = id and self.catalog:BaseId(id)
        if id and self.catalog:IsKnown(id) and level and level <= 1000 then
            out[id] = { level = level, maxLevel = maxLevel or level }
        end
    end
    return out
end

-- Public for tests: returns the observation published, or nil.
function ArtisanNetworkCollector:OnMessage(text, chatType, sender)
    if not self.enabled or text:sub(1, 2) ~= "H^" or self.identity:IsMe(sender) then return nil end
    local fields = NS.MessageCodec.Split(text, "^")
    local scope, summary, class, busy, faction, note = fields[3], fields[6], fields[7], fields[10], fields[12], fields[13]
    if scope == "N" then return nil end
    local professions = self:DecodeSummary(summary)
    if next(professions) == nil or busy == "1" then return nil end
    if faction == "A" or faction == "H" then
        if not self.identity:SameSide(faction) then return nil end
    else
        faction = nil
    end
    local key, name = self.identity:Normalize(sender)
    name = self.identity:CleanName(name)
    if not key or not name then return nil end
    local obs = { key = key, name = name, classFile = self.identity:CleanClass(class), faction = faction,
        note = NS.MessageCodec.CleanText(note, MAX_NOTE), professions = professions, replaceProfessions = true }
    self:Observe(obs)
    return obs
end

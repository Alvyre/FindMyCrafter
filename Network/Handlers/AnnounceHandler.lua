-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- AnnounceHandler: an "A" message is a crafter telling everyone what they can do.

local ADDON, NS = ...

local AnnounceHandler = NS.Class()
NS.AnnounceHandler = AnnounceHandler

function AnnounceHandler:Init(bus, catalog)
    self.bus = bus
    self.catalog = catalog
end

function AnnounceHandler:Handle(msg, context)
    local professions = {}
    for id, p in pairs(msg.professions) do
        if self.catalog:IsKnown(id) then professions[id] = p end
    end
    self.bus:Publish(NS.Events.CRAFTER_OBSERVED, {
        key = context.sender, name = context.name, source = "addon", classFile = msg.classFile,
        languages = msg.languages, zone = msg.zone, professions = professions, replaceProfessions = true,
        faction = msg.faction, note = msg.note,
    })
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- CooldownsHandler: "C" messages, sent with each announce by crafters who know recipes
-- with a cooldown (transmutes, Mooncloth...). Stored on their directory entry.

local ADDON, NS = ...

local CooldownsHandler = NS.Class()
NS.CooldownsHandler = CooldownsHandler

function CooldownsHandler:Init(directory)
    self.directory = directory
end

function CooldownsHandler:Handle(msg, context)
    self.directory:SetCooldowns(context.sender, msg.cooldowns)
end

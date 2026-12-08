-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ByeHandler: a "B" message is a crafter who turned their availability off.

local ADDON, NS = ...

local ByeHandler = NS.Class()
NS.ByeHandler = ByeHandler

function ByeHandler:Init(bus)
    self.bus = bus
end

function ByeHandler:Handle(_, context)
    self.bus:Publish(NS.Events.CRAFTER_LEFT, context.sender)
end

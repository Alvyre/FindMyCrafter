-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- PeersHandler: "N" messages, names of other FindMyCrafter users the sender knows
-- (peer propagation). They join the whisper fan-out for an hour.

local ADDON, NS = ...

local PeersHandler = NS.Class()
NS.PeersHandler = PeersHandler

function PeersHandler:Init(presence)
    self.presence = presence
end

function PeersHandler:Handle(msg)
    for _, name in ipairs(msg.names) do self.presence:AddRemote(name) end
end

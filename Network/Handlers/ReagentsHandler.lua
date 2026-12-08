-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ReagentsHandler: "G" messages, the reagents a crafter attached to their reply.

local ADDON, NS = ...

local ReagentsHandler = NS.Class()
NS.ReagentsHandler = ReagentsHandler

function ReagentsHandler:Init(requester)
    self.requester = requester
end

function ReagentsHandler:Handle(msg, context)
    self.requester:OnReagents(msg, context)
end

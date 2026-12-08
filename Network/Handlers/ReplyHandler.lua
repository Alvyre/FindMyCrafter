-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ReplyHandler: an "R" message is a crafter answering one of our queries.

local ADDON, NS = ...

local ReplyHandler = NS.Class()
NS.ReplyHandler = ReplyHandler

function ReplyHandler:Init(requester)
    self.requester = requester
end

function ReplyHandler:Handle(msg, context)
    self.requester:OnReply(msg, context)
end

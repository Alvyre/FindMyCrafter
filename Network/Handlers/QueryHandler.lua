-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- QueryHandler: a "Q" message is someone looking for a crafter. The responder decides.

local ADDON, NS = ...

local QueryHandler = NS.Class()
NS.QueryHandler = QueryHandler

function QueryHandler:Init(responder)
    self.responder = responder
end

function QueryHandler:Handle(msg, context)
    self.responder:OnQuery(msg, context)
end

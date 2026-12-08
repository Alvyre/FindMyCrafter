-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- TradeLinkHandler: "L" messages, the profession link of a crafter who runs the addon,
-- sent with their announces. It makes their profession clickable in our lists.

local ADDON, NS = ...

local TradeLinkHandler = NS.Class()
NS.TradeLinkHandler = TradeLinkHandler

function TradeLinkHandler:Init(directory, catalog)
    self.directory = directory
    self.catalog = catalog
end

function TradeLinkHandler:Handle(msg, context)
    if not self.catalog:IsKnown(msg.skillLineID) then return end
    local link = NS.LinkParser.TradeLink(msg.data, string.format("[%s]", msg.label))
    if link then self.directory:SetTradeLink(context.sender, msg.skillLineID, link) end
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- DataBroker: a LibDataBroker launcher for Titan Panel, ElvUI, ChocolateBar and other
-- bars. Only when another addon loaded LibStub and LibDataBroker-1.1: FindMyCrafter does
-- not ship the library.

local ADDON, NS = ...
local L = NS.L

local DataBroker = NS.Class()
NS.DataBroker = DataBroker

function DataBroker:Init(directory, onLeft, onRight)
    self.directory = directory
    self.onLeft = onLeft
    self.onRight = onRight
end

-- Returns true if the launcher was registered.
function DataBroker:Create()
    local ldb = LibStub and LibStub("LibDataBroker-1.1", true)
    if not ldb or self.object then return self.object ~= nil end
    self.object = ldb:NewDataObject("FindMyCrafter", {
        type = "launcher",
        label = "FindMyCrafter",
        icon = "Interface\\Icons\\INV_Misc_Book_11",
        OnClick = function(_, button)
            if button == "RightButton" then self.onRight() else self.onLeft() end
        end,
        OnTooltipShow = function(tooltip)
            tooltip:AddLine("FindMyCrafter")
            tooltip:AddLine(string.format(L.LDB_COUNT, self.directory:Count()), 1, 1, 1)
            tooltip:AddLine(L.MINIMAP_TOOLTIP, 0.7, 0.7, 0.7)
        end,
    })
    return true
end

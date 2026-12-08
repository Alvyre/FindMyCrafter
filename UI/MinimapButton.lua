-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- MinimapButton: round button on the minimap edge, dragged around it (same build as
-- UsedIn's). Left click: window. Right click: options.

local ADDON, NS = ...
local L = NS.L

local MinimapButton = NS.Class()
NS.MinimapButton = MinimapButton

function MinimapButton:Init(bus, settings, onLeftClick, onRightClick)
    self.settings = settings
    self.onLeftClick = onLeftClick
    self.onRightClick = onRightClick
    bus:Subscribe(NS.Events.SETTINGS_CHANGED, function(key)
        if key == "minimap" then self:UpdateVisibility() end
    end)
end

function MinimapButton:UpdatePosition()
    local angle = math.rad(self.settings:Get("minimap").angle or 200)
    local radius = (Minimap:GetWidth() / 2) + 5
    self.button:ClearAllPoints()
    self.button:SetPoint("CENTER", Minimap, "CENTER", math.cos(angle) * radius, math.sin(angle) * radius)
end

function MinimapButton:OnDragUpdate()
    local mx, my = Minimap:GetCenter()
    local px, py = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    px, py = px / scale, py / scale
    self.settings:Get("minimap").angle = math.deg(math.atan2(py - my, px - mx)) % 360
    self:UpdatePosition()
end

function MinimapButton:Create()
    local b = CreateFrame("Button", "FindMyCrafterMinimapButton", Minimap)
    b:SetSize(31, 31)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(8)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:RegisterForDrag("LeftButton")
    b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

    local background = b:CreateTexture(nil, "BACKGROUND")
    background:SetSize(20, 20)
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    background:SetPoint("TOPLEFT", 7, -5)

    local icon = b:CreateTexture(nil, "ARTWORK")
    icon:SetSize(17, 17)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Book_11")
    icon:SetTexCoord(0.05, 0.95, 0.05, 0.95)
    icon:SetPoint("TOPLEFT", 7, -6)

    local border = b:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetPoint("TOPLEFT")

    b:SetScript("OnClick", function(_, mouse)
        if mouse == "RightButton" then self.onRightClick() else self.onLeftClick() end
    end)
    b:SetScript("OnDragStart", function(frame)
        frame:SetScript("OnUpdate", function() self:OnDragUpdate() end)
    end)
    b:SetScript("OnDragStop", function(frame) frame:SetScript("OnUpdate", nil) end)
    b:SetScript("OnEnter", function(frame)
        GameTooltip:SetOwner(frame, "ANCHOR_LEFT")
        GameTooltip:AddLine("FindMyCrafter")
        GameTooltip:AddLine(L.MINIMAP_TOOLTIP, 1, 1, 1)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    self.button = b
    self:UpdatePosition()
    self:UpdateVisibility()
end

function MinimapButton:UpdateVisibility()
    if not self.button then return end
    self.button:SetShown(not self.settings:Get("minimap").hide)
end

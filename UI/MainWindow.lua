-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- MainWindow: the movable window with two tabs (Search, Directory) and a status line
-- (channel state, number of crafters known). Created on first open.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local MainWindow = NS.Class()
NS.MainWindow = MainWindow

local WIDTH, HEIGHT = 660, 470
MainWindow.CONTENT_WIDTH = WIDTH - 24

local STATE_TEXT = {
    idle = "CHANNEL_IDLE", joining = "CHANNEL_JOINING", connected = "CHANNEL_CONNECTED",
    paused = "CHANNEL_PAUSED", refused = "CHANNEL_REFUSED",
}

-- tabs: list of { label, create = function(parent) -> view with Show/Hide/OnShown? }
-- openOptions: opens the options page (button at the top right).
function MainWindow:Init(bus, gateway, directory, tabs, openOptions)
    self.openOptions = openOptions
    self.gateway = gateway
    self.directory = directory
    self.tabs = tabs
    bus:Subscribe(NS.Events.CHANNEL_STATE_CHANGED, function() self:UpdateStatus() end)
    bus:Subscribe(NS.Events.DIRECTORY_UPDATED, function() self:UpdateStatus() end)
end

function MainWindow:Create()
    local f = CreateFrame("Frame", "FindMyCrafterWindow", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetFrameStrata("HIGH")
    f:Hide()
    table.insert(UISpecialFrames, "FindMyCrafterWindow")

    local title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    title:SetPoint("TOP", f, "TOP", 0, -5)
    title:SetText("FindMyCrafter")

    self.status = Widgets.Label(f, "", "GameFontDisableSmall")
    self.status:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", 14, 10)

    self.views, self.tabButtons = {}, {}
    for i, tab in ipairs(self.tabs) do
        local content = CreateFrame("Frame", nil, f)
        content:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -62)
        content:SetSize(MainWindow.CONTENT_WIDTH, HEIGHT - 90)
        local view = tab.create(content)
        self.views[i] = { frame = content, view = view }
        local button = Widgets.Button(f, tab.label, 120)
        button:SetPoint("TOPLEFT", f, "TOPLEFT", 12 + (i - 1) * 126, -30)
        button:SetScript("OnClick", function() self:Select(i) end)
        self.tabButtons[i] = button
    end
    if self.openOptions then
        local options = Widgets.Button(f, L.OPTIONS_BUTTON, 100)
        options:SetPoint("TOPRIGHT", f, "TOPRIGHT", -12, -30)
        options:SetScript("OnClick", function() self.openOptions() end)
    end
    f:SetScript("OnShow", function()
        self:UpdateStatus()
        local selected = self.views[self.selected]
        if selected and selected.view.OnShown then selected.view:OnShown() end
    end)
    self.frame = f
    self:Select(1)
end

function MainWindow:Select(index)
    self.selected = index
    for i, v in ipairs(self.views) do
        v.frame:SetShown(i == index)
        self.tabButtons[i]:SetEnabled(i ~= index)
    end
    local selected = self.views[index]
    if selected.view.OnShown then selected.view:OnShown() end
end

function MainWindow:UpdateStatus()
    if not (self.frame and self.frame:IsShown()) then return end
    local state = L[STATE_TEXT[self.gateway:State()] or "CHANNEL_IDLE"]
    self.status:SetText(string.format(L.STATUS_LINE, state, self.directory:Count()))
end

function MainWindow:Show()
    if not self.frame then self:Create() end
    if self.docked then
        self.docked = nil
        self.frame:ClearAllPoints()
        self.frame:SetPoint("CENTER")
    end
    self.frame:Show()
end

-- Opens the window next to another one (the profession window), or closes it when it
-- is already docked there.
function MainWindow:ShowDocked(anchor)
    if not self.frame then self:Create() end
    if self.frame:IsShown() and self.docked == anchor then
        self.frame:Hide()
        return
    end
    self.frame:ClearAllPoints()
    if anchor then
        self.frame:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 48, 0)
    else
        self.frame:SetPoint("CENTER")
    end
    self.docked = anchor
    self.frame:Show()
end

function MainWindow:Toggle()
    if self.frame and self.frame:IsShown() then self.frame:Hide() else self:Show() end
end

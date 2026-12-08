-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Toast: a small notice at the top of the screen with an optional action button
-- (trade alerts, watch list alerts). One at a time; a newer toast replaces the older.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local Toast = NS.Class()
NS.Toast = Toast

local DURATION = 20

function Toast:Init()
    self.frame = nil
    self.generation = 0
end

function Toast:Build()
    local f = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    f:SetSize(420, 58)
    f:SetPoint("TOP", UIParent, "TOP", 0, -140)
    f:SetFrameStrata("DIALOG")
    if f.SetBackdrop then
        f:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
            edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
            insets = { left = 3, right = 3, top = 3, bottom = 3 } })
        f:SetBackdropColor(0, 0, 0, 0.85)
    end
    f.title = Widgets.Label(f, "FindMyCrafter", "GameFontNormalSmall")
    f.title:SetPoint("TOPLEFT", f, "TOPLEFT", 10, -8)
    f.text = Widgets.Label(f, "")
    f.text:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -4)
    f.text:SetWidth(300)
    f.action = Widgets.Button(f, "", 90)
    f.action:SetPoint("RIGHT", f, "RIGHT", -30, 0)
    f.close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    f.close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    f.close:SetScript("OnClick", function() f:Hide() end)
    f:Hide()
    self.frame = f
end

-- text: the notice; action: { label, fn } or nil.
function Toast:Show(text, action)
    if not self.frame then self:Build() end
    local f = self.frame
    f.text:SetText(text)
    f.action:SetShown(action ~= nil)
    if action then
        f.action:SetText(action.label)
        f.action:SetScript("OnClick", function()
            f:Hide()
            action.fn()
        end)
    end
    f:Show()
    if PlaySound and SOUNDKIT and SOUNDKIT.TELL_MESSAGE then pcall(PlaySound, SOUNDKIT.TELL_MESSAGE) end
    self.generation = self.generation + 1
    local mine = self.generation
    C_Timer.After(DURATION, function()
        if mine == self.generation then f:Hide() end
    end)
    self.lastText = text
end

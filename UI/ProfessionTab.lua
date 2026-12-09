-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ProfessionTab: a FindMyCrafter tab on the right edge of the profession window, like
-- the profession tabs other addons (SkillUp Forever...) put there. It goes below the
-- tabs already on that edge, and opens the FindMyCrafter window next to the profession
-- window. Setting professionTab shows or hides it.

local ADDON, NS = ...
local L = NS.L

local ProfessionTab = NS.Class()
NS.ProfessionTab = ProfessionTab

-- The profession window: ProfessionsFrame on modern clients, TradeSkillFrame on old ones.
local FRAME_NAMES = { "ProfessionsFrame", "TradeSkillFrame" }
local SIZE = 36
local GAP = 14
local EDGE = 60      -- a frame whose left side is this close to the window's right side is a tab
local ICON = "Interface\\Icons\\INV_Misc_Book_11"

function ProfessionTab:Init(settings, openWindow, bus)
    self.settings = settings
    self.openWindow = openWindow
    if bus then
        bus:Subscribe(NS.Events.SETTINGS_CHANGED, function(key)
            if key == "professionTab" then self:Update() end
        end)
    end
    NS.RegisterModule(self)
end

function ProfessionTab:Host()
    for _, name in ipairs(FRAME_NAMES) do
        local frame = _G[name]
        if frame and frame.IsShown and frame:IsShown() then return frame end
    end
    return nil
end

function ProfessionTab:Create(host)
    local tab = CreateFrame("Button", "FindMyCrafterProfessionTab", host)
    tab:SetSize(SIZE, SIZE)
    local bg = tab:CreateTexture(nil, "BACKGROUND")
    bg:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    bg:SetSize(64, 64)
    bg:SetPoint("TOPLEFT", tab, "TOPLEFT", -3, 11)
    local icon = tab:CreateTexture(nil, "ARTWORK")
    icon:SetTexture(ICON)
    icon:SetAllPoints()
    tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    tab:SetScript("OnClick", function() self.openWindow(self.host) end)
    NS.Widgets.Tooltip(tab, "FindMyCrafter", L.PROFESSION_TAB_TOOLTIP)
    self.tab = tab
    return tab
end

-- Is f a tab of another addon on the window's right edge? Forbidden (protected Blizzard)
-- frames can't even be asked whether they are shown: skip them.
local function IsEdgeTab(f, right, top)
    if type(f) ~= "table" or (f.IsForbidden and f:IsForbidden()) then return nil end
    if not (f.IsShown and f:IsShown() and f.GetLeft) then return nil end
    local left, bottom, width = f:GetLeft(), f:GetBottom(), f:GetWidth()
    if left and bottom and width and width <= 64 and left >= right - 8 and left <= right + EDGE and bottom <= top then
        return bottom
    end
    return nil
end

-- Lowest bottom of the tabs other addons put on the window's right edge, or nil.
function ProfessionTab:LowestTab(host)
    local right, top = host:GetRight(), host:GetTop()
    if not right or not top then return nil end
    local lowest
    local function scan(...)
        for i = 1, select("#", ...) do
            local f = select(i, ...)
            if f ~= self.tab then
                local ok, bottom = pcall(IsEdgeTab, f, right, top)
                if ok and bottom then lowest = lowest and math.min(lowest, bottom) or bottom end
            end
        end
    end
    scan(host:GetChildren())
    scan(UIParent:GetChildren())
    return lowest
end

function ProfessionTab:Place(host)
    local tab = self.tab or self:Create(host)
    if tab:GetParent() ~= host then tab:SetParent(host) end
    tab:ClearAllPoints()
    local ok, lowest = pcall(self.LowestTab, self, host)
    if not ok then lowest = nil end
    if lowest then
        tab:SetPoint("TOPLEFT", host, "TOPRIGHT", 0, lowest - host:GetTop() - GAP)
    else
        tab:SetPoint("TOPLEFT", host, "TOPRIGHT", 0, -48)
    end
    tab:Show()
end

function ProfessionTab:Update()
    local host = self:Host()
    self.host = host
    if not host or self.settings:Get("professionTab") ~= true then
        if self.tab then self.tab:Hide() end
        return
    end
    NS.SafeCall(self.Place, self, host)
end

-- Other addons add their tabs when the window opens: place ours a moment later.
function ProfessionTab:TRADE_SKILL_SHOW()
    C_Timer.After(0.3, function() self:Update() end)
end

function ProfessionTab:TRADE_SKILL_CLOSE()
    if self.tab then self.tab:Hide() end
end

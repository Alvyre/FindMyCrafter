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
local SIZE = 36      -- used when no other tab is there to copy
local GAP = 4        -- used when fewer than two other tabs show their spacing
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
    self.icon = tab:CreateTexture(nil, "ARTWORK")
    self.icon:SetTexture(ICON)
    self.icon:SetAllPoints()
    tab:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    tab:SetScript("OnClick", function() self.openWindow(self.host) end)
    NS.Widgets.Tooltip(tab, "FindMyCrafter", L.PROFESSION_TAB_TOOLTIP)
    self.tab = tab
    return tab
end

-- Default look, when there is no other tab to copy: the old spellbook skill-line tab.
function ProfessionTab:DefaultStyle(tab)
    local bg = tab:CreateTexture(nil, "BACKGROUND")
    self.defaultBg = bg
    bg:SetTexture("Interface\\SpellBook\\SpellBook-SkillLineTab")
    bg:SetSize(64 * tab:GetWidth() / 32, 64 * tab:GetHeight() / 32)
    bg:SetPoint("TOPLEFT", tab, "TOPLEFT", -3 * tab:GetWidth() / 32, 11 * tab:GetHeight() / 32)
    self.styled = "default"
end

-- Offset of region r's center from frame f's center, and its size.
local function Rect(r, f)
    local rx, ry = r:GetCenter()
    local fx, fy = f:GetCenter()
    if not (rx and ry and fx and fy) then return nil end
    return rx - fx, ry - fy, r:GetWidth(), r:GetHeight()
end

-- Copies one texture's image (atlas or file, coords, color) onto dst.
local function CopyImage(src, dst)
    local atlas = src.GetAtlas and src:GetAtlas()
    if atlas then
        dst:SetAtlas(atlas)
    else
        dst:SetTexture(src:GetTexture())
        if src.GetTexCoord then dst:SetTexCoord(src:GetTexCoord()) end
    end
    if src.GetVertexColor then dst:SetVertexColor(src:GetVertexColor()) end
    if src.GetBlendMode and src:GetBlendMode() then dst:SetBlendMode(src:GetBlendMode()) end
end

local function Place(region, tab, dx, dy, w, h)
    region:ClearAllPoints()
    region:SetSize(w, h)
    region:SetPoint("CENTER", tab, "CENTER", dx, dy)
end

-- The icon of another addon's tab: its normal texture, or its ARTWORK texture.
local function IconOf(ref)
    local normal = ref.GetNormalTexture and ref:GetNormalTexture()
    if normal and normal:GetTexture() then return normal end
    for _, r in ipairs({ ref:GetRegions() }) do
        if r.GetObjectType and r:GetObjectType() == "Texture" and r:GetDrawLayer() == "ARTWORK" and r:IsShown() then return r end
    end
    return nil
end

-- Prototype pattern: our tab copies the frame, border and icon mask of the tab above it,
-- so it looks like the other addons' tabs whatever addon drew them.
function ProfessionTab:CopyStyle(tab, ref)
    self.styled = "copied"  -- one try only: a failed copy must not stack textures
    if self.defaultBg then self.defaultBg:Hide() end
    local icon = IconOf(ref)
    for _, r in ipairs({ ref:GetRegions() }) do
        if r ~= icon and r.GetObjectType and r:GetObjectType() == "Texture" and r:IsShown() and (r:GetAtlas() or r:GetTexture()) then
            local dx, dy, w, h = Rect(r, ref)
            if dx then
                local layer, sub = r:GetDrawLayer()
                local t = tab:CreateTexture(nil, layer, nil, sub)
                CopyImage(r, t)
                Place(t, tab, dx, dy, w, h)
            end
        end
    end
    if icon then
        local dx, dy, w, h = Rect(icon, ref)
        if dx then Place(self.icon, tab, dx, dy, w, h) end
        if icon.GetTexCoord then self.icon:SetTexCoord(icon:GetTexCoord()) end
        for i = 1, (icon.GetNumMaskTextures and icon:GetNumMaskTextures() or 0) do
            local m = icon:GetMaskTexture(i)
            local mdx, mdy, mw, mh = Rect(m, ref)
            if mdx then
                local mask = tab:CreateMaskTexture()
                local atlas = m.GetAtlas and m:GetAtlas()
                if atlas then mask:SetAtlas(atlas) else mask:SetTexture(m:GetTexture(), "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE") end
                Place(mask, tab, mdx, mdy, mw, mh)
                self.icon:AddMaskTexture(mask)
            end
        end
    end
    local hl = ref.GetHighlightTexture and ref:GetHighlightTexture()
    if hl and (hl:GetAtlas() or hl:GetTexture()) then
        local mine = tab:GetHighlightTexture()
        local dx, dy, w, h = Rect(hl, ref)
        if mine and dx then
            CopyImage(hl, mine)
            Place(mine, tab, dx, dy, w, h)
        end
    end
end

-- Is f a tab of another addon on the window's right edge? Forbidden (protected Blizzard)
-- frames can't even be asked whether they are shown: skip them.
local function IsEdgeTab(f, right, top)
    if type(f) ~= "table" or (f.IsForbidden and f:IsForbidden()) then return false end
    if not (f.IsShown and f:IsShown() and f.GetLeft) then return false end
    local left, bottom, width = f:GetLeft(), f:GetBottom(), f:GetWidth()
    return (left and bottom and width and width <= 64 and left >= right - 8 and left <= right + EDGE and bottom <= top) and true or false
end

-- The tabs other addons put on the window's right edge, from top to bottom.
function ProfessionTab:EdgeTabs(host)
    local right, top = host:GetRight(), host:GetTop()
    local tabs = {}
    if not right or not top then return tabs end
    local function scan(...)
        for i = 1, select("#", ...) do
            local f = select(i, ...)
            if f ~= self.tab then
                local ok, isTab = pcall(IsEdgeTab, f, right, top)
                if ok and isTab then tabs[#tabs + 1] = f end
            end
        end
    end
    scan(host:GetChildren())
    scan(UIParent:GetChildren())
    table.sort(tabs, function(a, b) return a:GetTop() > b:GetTop() end)
    return tabs
end

-- Spacing between the other tabs: the smallest gap between two neighbours, or GAP.
local function Spacing(tabs)
    local gap
    for i = 2, #tabs do
        local g = tabs[i - 1]:GetBottom() - tabs[i]:GetTop()
        if g >= 0 and (not gap or g < gap) then gap = g end
    end
    return gap or GAP
end

-- The tab ours goes under: the last one before a hole wide enough for our tab (SkillUp
-- Forever leaves one above its "?" tab), else the lowest one.
local function Anchor(tabs, gap)
    for i = 2, #tabs do
        local above = tabs[i - 1]
        if above:GetBottom() - tabs[i]:GetTop() >= above:GetHeight() + 2 * gap then return above end
    end
    return tabs[#tabs]
end

function ProfessionTab:Place(host)
    local tab = self.tab or self:Create(host)
    if tab:GetParent() ~= host then tab:SetParent(host) end
    tab:ClearAllPoints()
    local ok, tabs = pcall(self.EdgeTabs, self, host)
    local gap = ok and Spacing(tabs) or GAP
    local ref = ok and #tabs > 0 and Anchor(tabs, gap) or nil
    if ref then
        tab:SetSize(ref:GetWidth(), ref:GetHeight())
        if self.styled ~= "copied" then pcall(self.CopyStyle, self, tab, ref) end
        tab:SetPoint("TOPLEFT", host, "TOPRIGHT", ref:GetLeft() - host:GetRight(), ref:GetBottom() - host:GetTop() - gap)
    else
        if not self.styled then self:DefaultStyle(tab) end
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

-- Shows the tab as soon as the window opens, then places it again once other addons
-- have added their own tabs.
function ProfessionTab:Refresh()
    self:Update()
    C_Timer.After(0.2, function() self:Update() end)
    C_Timer.After(1, function() self:Update() end)
end

-- Hooks OnShow of the profession window (Blizzard loads it on demand), which comes
-- before TRADE_SKILL_SHOW.
function ProfessionTab:HookHosts()
    self.hooked = self.hooked or {}
    for _, name in ipairs(FRAME_NAMES) do
        local frame = _G[name]
        if frame and frame.HookScript and not self.hooked[name] then
            self.hooked[name] = true
            frame:HookScript("OnShow", function() self:Refresh() end)
        end
    end
end

function ProfessionTab:ADDON_LOADED()
    self:HookHosts()
end

function ProfessionTab:TRADE_SKILL_SHOW()
    self:HookHosts()
    self:Refresh()
end

function ProfessionTab:TRADE_SKILL_CLOSE()
    if self.tab then self.tab:Hide() end
end

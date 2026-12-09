-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- WelcomeWindow: "Welcome" on first launch, "What's new" after an update, as in UsedIn.
-- Opens by itself a few seconds after login, once per version (FindMyCrafterDB.seenVersion).
-- /fmc welcome and /fmc news open it again.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local WelcomeWindow = NS.Class()
NS.WelcomeWindow = WelcomeWindow

WelcomeWindow.WELCOME = "welcome"
WelcomeWindow.NEWS = "news"
local LOGIN_DELAY = 5
local WIDTH, HEIGHT, TEXT_WIDTH = 480, 440, 420

-- db: FindMyCrafterDB (keeps seenVersion); openOptions: function.
function WelcomeWindow:Init(db, openOptions)
    self.db = db
    self.openOptions = openOptions
    self.frame = nil
    self.page = nil
end

function WelcomeWindow:WelcomeText()
    local lines = NS.Changelog.WelcomeLines()
    local parts = { lines[1] }
    for i = 2, #lines do parts[#parts + 1] = string.format("- %s", lines[i]) end
    return table.concat(parts, "\n\n")
end

function WelcomeWindow:NewsText(since)
    local parts = {}
    for _, entry in ipairs(NS.Changelog.ChangesSince(since)) do
        parts[#parts + 1] = string.format("|cffffd100%s|r", string.format(L.NEWS_VERSION, entry.version))
        for _, line in ipairs(entry.lines) do parts[#parts + 1] = string.format("- %s", line) end
        parts[#parts + 1] = ""
    end
    return table.concat(parts, "\n")
end

function WelcomeWindow:Create()
    local f = CreateFrame("Frame", "FindMyCrafterWelcomeFrame", UIParent, "BasicFrameTemplateWithInset")
    f:SetSize(WIDTH, HEIGHT)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    tinsert(UISpecialFrames, "FindMyCrafterWelcomeFrame")   -- Escape closes it
    f:SetToplevel(true)
    -- Opaque body: another addon's window of the same kind (UsedIn's What's new opens at
    -- login too) must not show through.
    local bg = f:CreateTexture(nil, "BACKGROUND", nil, -7)
    bg:SetColorTexture(0.04, 0.04, 0.05, 1)
    bg:SetPoint("TOPLEFT", f, "TOPLEFT", 4, -24)
    bg:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -4, 4)

    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.title:SetPoint("TOP", 0, -5)
    f.heading = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.heading:SetPoint("TOPLEFT", 16, -34)

    local scroll = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 16, -62)
    scroll:SetPoint("BOTTOMRIGHT", -34, 46)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(TEXT_WIDTH, 1)
    scroll:SetScrollChild(content)
    f.scroll, f.content = scroll, content

    f.text = content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("TOPLEFT")
    f.text:SetWidth(TEXT_WIDTH)
    f.text:SetJustifyH("LEFT")
    f.text:SetSpacing(2)

    f.switch = Widgets.Button(f, "", 140)
    f.switch:SetPoint("BOTTOMLEFT", 14, 14)
    f.switch:SetScript("OnClick", function()
        if self.page == WelcomeWindow.WELCOME then self:ShowNews() else self:ShowWelcome() end
    end)

    local options = Widgets.Button(f, L.WELCOME_OPTIONS, 120)
    options:SetPoint("LEFT", f.switch, "RIGHT", 8, 0)
    options:SetScript("OnClick", function()
        f:Hide()
        self.openOptions()
    end)

    local ok = Widgets.Button(f, OKAY or "OK", 100)
    ok:SetPoint("BOTTOMRIGHT", -14, 14)
    ok:SetScript("OnClick", function() f:Hide() end)
    self.frame = f
end

function WelcomeWindow:Show(page, heading, text)
    if not self.frame then self:Create() end
    local f = self.frame
    self.page = page
    f.title:SetText(string.format("FindMyCrafter %s", NS.VERSION))
    f.heading:SetText(heading)
    f.text:SetText(text)
    f.content:SetHeight((f.text:GetStringHeight() or 0) + 10)
    f.scroll:SetVerticalScroll(0)
    f.switch:SetText(page == WelcomeWindow.WELCOME and L.NEWS_TITLE or L.WELCOME_SHORT)
    local label = f.switch:GetFontString()
    local textWidth = label and label:GetStringWidth() or 0
    f.switch:SetWidth(math.max(120, textWidth + 30))
    f:Show()
end

function WelcomeWindow:ShowWelcome()
    self:Show(WelcomeWindow.WELCOME, L.WELCOME_TITLE, self:WelcomeText())
end

-- since: last version seen (nil = whole history).
function WelcomeWindow:ShowNews(since)
    self:Show(WelcomeWindow.NEWS, L.NEWS_TITLE, self:NewsText(since))
end

-- First use (no version seen): welcome only. After an update: what's new since the last
-- version seen. Then nothing until the next version. Returns the page shown, or nil.
function WelcomeWindow:ShowForVersion()
    local seen = self.db.seenVersion
    if seen == NS.VERSION then return nil end
    self.db.seenVersion = NS.VERSION
    if not seen then
        self:ShowWelcome()
        return WelcomeWindow.WELCOME
    end
    self:ShowNews(seen)
    return WelcomeWindow.NEWS
end

-- Windows of other addons that open at login in the same place: ours waits for them.
local OTHER_WINDOWS = { "UsedInWelcomeFrame" }

-- The first other welcome window still open, or nil.
local function OtherWindowOpen()
    for _, name in ipairs(OTHER_WINDOWS) do
        local f = _G[name]
        if f and f.IsShown and f:IsShown() then return f end
    end
    return nil
end

-- Shows ours now, or once the other addon's window is closed (never both stacked).
function WelcomeWindow:ShowWhenFree()
    local other = OtherWindowOpen()
    if not other then
        NS.SafeCall(self.ShowForVersion, self)
        return
    end
    if self.waiting then return end
    self.waiting = true
    other:HookScript("OnHide", function()
        if not self.waiting then return end
        self.waiting = false
        C_Timer.After(0.2, function() self:ShowWhenFree() end)
    end)
end

function WelcomeWindow:PLAYER_LOGIN()
    C_Timer.After(LOGIN_DELAY, function() self:ShowWhenFree() end)
end

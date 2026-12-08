-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- SearchView: "Search" tab. A box that takes a shift-clicked item or recipe (or text),
-- an Ask button, a status line and the crafters who can make it. No logic: the
-- SearchPresenter decides everything.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local SearchView = NS.Class()
NS.SearchView = SearchView

local ROWS = 13

function SearchView:Init(parent, presenter)
    self.presenter = presenter
    local width = parent:GetWidth()

    self.box = Widgets.EditBox(parent, width - 130)
    self.box:SetPoint("TOPLEFT", parent, "TOPLEFT", 6, 0)
    self.box:SetScript("OnEnterPressed", function(box)
        box:ClearFocus()
        presenter:Submit(box:GetText())
    end)
    self.box:SetScript("OnTextChanged", function(box, userInput)
        if userInput then presenter:OnTextChanged(box:GetText()) end
    end)

    local ask = Widgets.Button(parent, L.ASK, 110)
    ask:SetPoint("LEFT", self.box, "RIGHT", 8, 0)
    ask:SetScript("OnClick", function() presenter:Submit(self.box:GetText()) end)

    self.status = Widgets.Label(parent, "")
    self.status:SetPoint("TOPLEFT", self.box, "BOTTOMLEFT", -4, -6)
    self.status:SetWidth(width - 120)

    self.watch = Widgets.Button(parent, L.WATCH, 110)
    self.watch:SetPoint("TOPRIGHT", parent, "TOPRIGHT", -4, -26)
    self.watch:SetScript("OnClick", function() presenter:ToggleWatch() end)

    -- Autocomplete: up to 6 lines under the box, over the results.
    self.suggestions = {}
    for i = 1, 6 do
        local b = CreateFrame("Button", nil, parent)
        b:SetSize(width - 130, 18)
        b:SetPoint("TOPLEFT", self.box, "BOTTOMLEFT", -4, -(i - 1) * 18 - 2)
        b:SetFrameLevel(parent:GetFrameLevel() + 10)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        b.bg:SetColorTexture(0.05, 0.05, 0.05, 0.95)
        b:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight", "ADD")
        b.label = Widgets.Label(b, "")
        b.label:SetPoint("LEFT", b, "LEFT", 6, 0)
        b:SetScript("OnClick", function() presenter:PickSuggestion(i) end)
        b:Hide()
        self.suggestions[i] = b
    end

    local header = Widgets.Header(parent)
    header:SetPoint("TOPLEFT", parent, "TOPLEFT", 0, -46)
    self.list = Widgets.RowList(parent, width, ROWS)
    self.list:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -2)

    -- Shift-click an item or a recipe while the box has focus: paste its link.
    local function OnInsertLink(link)
        if self.box:IsVisible() and self.box:HasFocus() and type(link) == "string" then
            self.box:SetText(link)
            presenter:Submit(link)
        end
    end
    if ChatEdit_InsertLink then hooksecurefunc("ChatEdit_InsertLink", OnInsertLink) end
    if ChatFrameUtil and ChatFrameUtil.InsertLink then hooksecurefunc(ChatFrameUtil, "InsertLink", OnInsertLink) end

    presenter:Attach(self)
end

function SearchView:ShowStatus(text)
    self.status:SetText(text)
end

function SearchView:ShowRows(rows, emptyText)
    self.list:SetData(rows, emptyText)
end

function SearchView:ShowSuggestions(labels)
    for i, b in ipairs(self.suggestions) do
        b.label:SetText(labels[i] or "")
        b:SetShown(labels[i] ~= nil)
    end
end

function SearchView:SetText(text)
    self.box:SetText(text)
end

-- watched: nil hides the button, else true/false.
function SearchView:ShowWatch(watched)
    self.watch:SetShown(watched ~= nil)
    if watched ~= nil then self.watch:SetText(watched and L.UNWATCH or L.WATCH) end
end

function SearchView:OnShown()
    self.box:SetFocus()
end

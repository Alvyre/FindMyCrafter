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

    local ask = Widgets.Button(parent, L.ASK, 110)
    ask:SetPoint("LEFT", self.box, "RIGHT", 8, 0)
    ask:SetScript("OnClick", function() presenter:Submit(self.box:GetText()) end)

    self.status = Widgets.Label(parent, "")
    self.status:SetPoint("TOPLEFT", self.box, "BOTTOMLEFT", -4, -6)
    self.status:SetWidth(width - 8)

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

function SearchView:OnShown()
    self.box:SetFocus()
end

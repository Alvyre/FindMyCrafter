-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- SearchPresenter: logic of the "Search" tab (MVP). The view only shows what this
-- presenter gives it: status text and crafter rows.

local ADDON, NS = ...
local L = NS.L

local SearchPresenter = NS.Class()
NS.SearchPresenter = SearchPresenter

-- deps: { bus, requester, linkParser, formatter, gateway, contacts, reports, watchList, autocomplete }
function SearchPresenter:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.query = nil
    self.bus:Subscribe(NS.Events.QUERY_RESULTS_UPDATED, function(query, results) self:OnResults(query, results) end)
    local again = function() if self.query then self:OnResults(self.query, self.requester:Results()) end end
    self.bus:Subscribe(NS.Events.CONTACTS_CHANGED, again)
    self.bus:Subscribe(NS.Events.REPORTS_CHANGED, again)
    self.bus:Subscribe(NS.Events.WATCH_CHANGED, function() self:UpdateWatch() end)
end

function SearchPresenter:Attach(view)
    self.view = view
    view:ShowStatus(L.SEARCH_HELP)
    view:ShowRows({}, "")
    view:ShowWatch(nil)
end

function SearchPresenter:Submit(text)
    self:SubmitQuery(self.linkParser:ParseQuery(text))
end

function SearchPresenter:SubmitQuery(query)
    self.view:ShowSuggestions({})
    if not query or (query.kind == "text" and #query.value < 3) then
        self.view:ShowStatus(L.SEARCH_TOO_SHORT)
        return
    end
    local wait = self.requester:Cooldown()
    if wait > 0 then
        self.view:ShowStatus(string.format(L.SEARCH_WAIT, math.ceil(wait)))
        return
    end
    self.query = query
    self.requester:Ask(query)
    self:UpdateWatch()
    if self.gateway:ChannelId() then
        self.view:ShowStatus(L.SEARCHING)
    else
        self.view:ShowStatus(L.SEARCH_OFFLINE)
    end
end

-- Suggestions while typing (autocomplete).
function SearchPresenter:OnTextChanged(text)
    self.suggestions = self.autocomplete:Suggest(text)
    local labels = {}
    for i, s in ipairs(self.suggestions) do labels[i] = s.label end
    self.view:ShowSuggestions(labels)
end

function SearchPresenter:PickSuggestion(index)
    local s = self.suggestions and self.suggestions[index]
    if not s then return end
    self.view:SetText(s.label)
    self:SubmitQuery(s.query)
end

-- Watch button: shown for an item query only.
function SearchPresenter:UpdateWatch()
    if not self.view then return end
    local q = self.query
    if not q or q.kind ~= "item" then
        self.view:ShowWatch(nil)
    else
        self.view:ShowWatch(self.watchList:Has(q.value))
    end
end

function SearchPresenter:ToggleWatch()
    local q = self.query
    if not q or q.kind ~= "item" then return end
    if not self.watchList:Set(q.value, not self.watchList:Has(q.value)) then NS.Print(L.WATCH_FULL) end
end

-- Hides blocked and blacklisted players, puts favorites first (order kept otherwise).
function SearchPresenter:Visible(results)
    local favorites, others = {}, {}
    for _, r in ipairs(results) do
        if not self.contacts:IsBlocked(r.key) and not self.reports:IsBlacklisted(r.key) then
            table.insert(self.contacts:IsFavorite(r.key) and favorites or others, r)
        end
    end
    for _, r in ipairs(others) do favorites[#favorites + 1] = r end
    return favorites
end

function SearchPresenter:OnResults(query, results)
    if not self.view then return end
    self.query = query
    local visible = self:Visible(results)
    local whisperText = string.format(L.WHISPER_TEMPLATE, NS.LinkParser.QueryText(query))
    local rows = {}
    for _, r in ipairs(visible) do rows[#rows + 1] = self.formatter:Format(r, whisperText) end
    local empty = query.kind == "text" and L.NO_RESULT_TEXT or L.NO_RESULT
    self.view:ShowRows(rows, empty)
    if #visible > 0 then
        local status = string.format(L.RESULTS_COUNT, #visible)
        -- A recipe only one or two crafters are known for.
        if query.kind ~= "text" and #visible <= 2 then status = string.format("%s  |cffff9900%s|r", status, L.RARE_RECIPE) end
        self.view:ShowStatus(status)
    end
end

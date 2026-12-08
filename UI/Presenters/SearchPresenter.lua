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

function SearchPresenter:Init(bus, requester, linkParser, formatter, gateway)
    self.requester = requester
    self.linkParser = linkParser
    self.formatter = formatter
    self.gateway = gateway
    bus:Subscribe(NS.Events.QUERY_RESULTS_UPDATED, function(query, results) self:OnResults(query, results) end)
end

function SearchPresenter:Attach(view)
    self.view = view
    view:ShowStatus(L.SEARCH_HELP)
    view:ShowRows({}, "")
end

function SearchPresenter:Submit(text)
    local query = self.linkParser:ParseQuery(text)
    if not query or (query.kind == "text" and #query.value < 3) then
        self.view:ShowStatus(L.SEARCH_TOO_SHORT)
        return
    end
    local wait = self.requester:Cooldown()
    if wait > 0 then
        self.view:ShowStatus(string.format(L.SEARCH_WAIT, math.ceil(wait)))
        return
    end
    self.requester:Ask(query)
    if self.gateway:ChannelId() then
        self.view:ShowStatus(L.SEARCHING)
    else
        self.view:ShowStatus(L.SEARCH_OFFLINE)
    end
end

function SearchPresenter:OnResults(query, results)
    if not self.view then return end
    local rows = {}
    for _, r in ipairs(results) do rows[#rows + 1] = self.formatter:Format(r) end
    local empty = query.kind == "text" and L.NO_RESULT_TEXT or L.NO_RESULT
    self.view:ShowRows(rows, empty)
    if #results > 0 then self.view:ShowStatus(string.format(L.RESULTS_COUNT, #results)) end
end

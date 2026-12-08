-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ReportRepository: shared thief reports (Repository over FindMyCrafterDB.reports).
--   trades   [key] = time of the last trade window opened with that player
--   mine     [target] = { reason, day }            our own active reports
--   received [target][author] = { reason, day, at } reports heard from their author
--   disputes [target] = code                        the target's answer (1 contested, 2 settled)
--   firstSeen[author] = time we first heard from that author
-- day = days since the epoch of the trade. A report expires 30 days after that day.
-- The scoring rules live in ReportService; this file only stores and caps.

local ADDON, NS = ...

local ReportRepository = NS.Class()
NS.ReportRepository = ReportRepository

ReportRepository.EXPIRY_DAYS = 30
local MAX_PER_TARGET = 50
local MAX_TOTAL = 1000

function ReportRepository:Init(store, clock)
    self.store = store
    self.clock = clock or time
    for _, key in ipairs({ "trades", "mine", "received", "disputes", "firstSeen" }) do
        if type(store[key]) ~= "table" then store[key] = {} end
    end
end

function ReportRepository:Today()
    return math.floor(self.clock() / 86400)
end

function ReportRepository:IsExpired(day)
    return day + ReportRepository.EXPIRY_DAYS < self:Today()
end

-- Trades ----------------------------------------------------------------------------

function ReportRepository:RecordTrade(key)
    self.store.trades[key] = self.clock()
end

function ReportRepository:LastTrade(key)
    return self.store.trades[key]
end

-- Our own reports -------------------------------------------------------------------

function ReportRepository:Mine()
    return self.store.mine
end

function ReportRepository:SetMine(target, reason, day)
    self.store.mine[target] = reason and { reason = reason, day = day } or nil
end

-- Reports heard from others ---------------------------------------------------------

function ReportRepository:NoteAuthor(author)
    self.store.firstSeen[author] = self.store.firstSeen[author] or self.clock()
end

function ReportRepository:FirstSeen(author)
    return self.store.firstSeen[author]
end

local function Count(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

function ReportRepository:Total()
    local n = 0
    for _, byAuthor in pairs(self.store.received) do n = n + Count(byAuthor) end
    return n
end

-- Drops the oldest received report (to stay under MAX_TOTAL).
function ReportRepository:DropOldest()
    local oldTarget, oldAuthor, oldAt
    for target, byAuthor in pairs(self.store.received) do
        for author, r in pairs(byAuthor) do
            if not oldAt or (r.at or 0) < oldAt then oldTarget, oldAuthor, oldAt = target, author, r.at or 0 end
        end
    end
    if oldTarget then self:Remove(oldTarget, oldAuthor) end
end

-- Returns true if stored.
function ReportRepository:Add(target, author, reason, day)
    if self:IsExpired(day) or day > self:Today() + 1 then return false end
    local byAuthor = self.store.received[target] or {}
    if byAuthor[author] == nil then
        if Count(byAuthor) >= MAX_PER_TARGET then return false end
        if self:Total() >= MAX_TOTAL then self:DropOldest() end
    end
    self.store.received[target] = byAuthor
    byAuthor[author] = { reason = reason, day = day, at = self.clock() }
    return true
end

function ReportRepository:Remove(target, author)
    local byAuthor = self.store.received[target]
    if not byAuthor or not byAuthor[author] then return false end
    byAuthor[author] = nil
    if next(byAuthor) == nil then self.store.received[target] = nil end
    return true
end

-- Active reports about a target: { [author] = { reason, day, at } }.
function ReportRepository:About(target)
    local out = {}
    for author, r in pairs(self.store.received[target] or {}) do
        if not self:IsExpired(r.day) then out[author] = r end
    end
    return out
end

function ReportRepository:SetDispute(target, code)
    self.store.disputes[target] = code
end

function ReportRepository:Dispute(target)
    return self.store.disputes[target]
end

-- Removes expired reports (ours and received) and trades older than 7 days.
function ReportRepository:Prune()
    for target, byAuthor in pairs(self.store.received) do
        for author, r in pairs(byAuthor) do
            if self:IsExpired(r.day) then byAuthor[author] = nil end
        end
        if next(byAuthor) == nil then
            self.store.received[target] = nil
            self.store.disputes[target] = nil
        end
    end
    for target, r in pairs(self.store.mine) do
        if self:IsExpired(r.day) then self.store.mine[target] = nil end
    end
    local limit = self.clock() - 7 * 86400
    for key, t in pairs(self.store.trades) do
        if t < limit then self.store.trades[key] = nil end
    end
end

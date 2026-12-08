-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ReportService: shared thief reports (requesters or crafters who kept the reagents, did
-- not deliver, or did not pay). Rules, against false reports by a group:
--   - we may report a player only after a trade window with them in the last 7 days,
--     once per player, 10 active reports at most;
--   - a report counts only when its author sent it (never relayed);
--   - weight of an author: 0 if seen for the first time less than 3 days ago or blocked
--     locally, 2 if favorite, else 1;
--   - a player whose weighted reports reach the threshold (default 3) is blacklisted:
--     badge in the directory, hidden from results, queries ignored. "Trust anyway" lifts it.
--   - reports expire 30 days after the trade day; the reported player sees the count and
--     the reasons, never the authors, and may answer (contested or settled).
-- Our reports go out at login and then every 60 minutes, not with each announce.

local ADDON, NS = ...
local L = NS.L

local ReportService = NS.Class()
NS.ReportService = ReportService

ReportService.REASONS = { 1, 2, 3 }     -- 1 reagents kept, 2 item not delivered, 3 not paid
local TRADE_WINDOW = 7 * 86400
local MAX_MINE = 10
local NEW_AUTHOR = 3 * 86400
local SEND_INTERVAL = 3600
local FIRST_SEND_MIN, FIRST_SEND_MAX = 60, 120

-- deps: { bus, repository, contacts, directory, settings, identity, codec, broadcaster, clock }
function ReportService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.clock = self.clock or time
    self.started = false
    self.repository:Prune()
    self.bus:Subscribe(NS.Events.CHANNEL_STATE_CHANGED, function(state)
        if state == NS.ChannelGateway.CONNECTED then self:Start() end
    end)
    NS.RegisterModule(self)
end

function ReportService:IsEnabled()
    return self.settings:Get("reportsEnabled") == true
end

-- Trades --------------------------------------------------------------------------------

function ReportService:TRADE_SHOW()
    local name = UnitName and UnitName("NPC")
    if type(name) ~= "string" or NS.IsSecret(name) then return end
    local key = self.identity:Normalize(name)
    if key then self.repository:RecordTrade(key) end
end

-- Can we report this player now? Returns ok, reason key for L when not.
function ReportService:CanReport(key)
    if not self:IsEnabled() then return false, "REPORT_DISABLED" end
    local traded = self.repository:LastTrade(key)
    if not traded or self.clock() - traded > TRADE_WINDOW then return false, "REPORT_NO_TRADE" end
    if self.repository:Mine()[key] then return false, "REPORT_ALREADY" end
    local n = 0
    for _ in pairs(self.repository:Mine()) do n = n + 1 end
    if n >= MAX_MINE then return false, "REPORT_TOO_MANY" end
    return true
end

-- Our reports ---------------------------------------------------------------------------

function ReportService:Report(key, reason)
    local ok, why = self:CanReport(key)
    if not ok then return false, why end
    local day = math.floor(self.repository:LastTrade(key) / 86400)
    self.repository:SetMine(key, reason, day)
    self:SendMine()
    self.bus:Publish(NS.Events.REPORTS_CHANGED, key)
    return true
end

function ReportService:Withdraw(key)
    if not self.repository:Mine()[key] then return false end
    self.repository:SetMine(key, nil)
    self.broadcaster:Broadcast(self.codec:Encode({ type = "U", target = key }), NS.SendQueue.LOW)
    self.bus:Publish(NS.Events.REPORTS_CHANGED, key)
    return true
end

-- Our answer to reports about us: 1 contested, 2 settled.
function ReportService:Dispute(code)
    self.broadcaster:Broadcast(self.codec:Encode({ type = "D", code = code }), NS.SendQueue.LOW)
end

function ReportService:SendMine()
    if not self:IsEnabled() then return end
    local reports = {}
    for target, r in pairs(self.repository:Mine()) do
        reports[#reports + 1] = { target = target, reason = r.reason, day = r.day }
    end
    if #reports == 0 then return end
    table.sort(reports, function(a, b) return a.target < b.target end)
    self.broadcaster:Broadcast(self.codec:Encode({ type = "S", reports = reports }), NS.SendQueue.LOW)
end

function ReportService:Start()
    if self.started then return end
    self.started = true
    C_Timer.After(math.random(FIRST_SEND_MIN, FIRST_SEND_MAX), function()
        self:SendMine()
        C_Timer.NewTicker(SEND_INTERVAL, function()
            self.repository:Prune()
            self:SendMine()
        end)
    end)
end

-- Reports from others -------------------------------------------------------------------

-- msg.type S, U or D, from context.sender (the author, never a relay).
function ReportService:Handle(msg, context)
    if not self:IsEnabled() then return end
    local author = context.sender
    self.repository:NoteAuthor(author)
    if msg.type == "S" then
        for _, r in ipairs(msg.reports) do
            local target = self.identity:Normalize(r.target)
            if target and target ~= author and self.repository:Add(target, author, r.reason, r.day) then
                self:Changed(target)
            end
        end
    elseif msg.type == "U" then
        local target = self.identity:Normalize(msg.target)
        if target and self.repository:Remove(target, author) then self:Changed(target) end
    elseif msg.type == "D" then
        if next(self.repository:About(author)) then
            self.repository:SetDispute(author, msg.code)
            self:Changed(author)
        end
    end
end

function ReportService:Changed(target)
    if self.identity:IsMe(target) then
        local count, reasons = self:Summary(target)
        NS.Print(L.REPORTED_ABOUT_ME, count, reasons)
    end
    self.bus:Publish(NS.Events.REPORTS_CHANGED, target)
end

-- Scoring -------------------------------------------------------------------------------

function ReportService:Weight(author)
    if self.contacts:IsBlocked(author) then return 0 end
    local first = self.repository:FirstSeen(author)
    local entry = self.directory:Get(author)
    if entry and entry.firstSeen and (not first or entry.firstSeen < first) then first = entry.firstSeen end
    if not first or self.clock() - first < NEW_AUTHOR then return 0 end
    if self.contacts:IsFavorite(author) then return 2 end
    return 1
end

function ReportService:Score(target)
    local score = 0
    for author in pairs(self.repository:About(target)) do score = score + self:Weight(author) end
    return score
end

function ReportService:IsBlacklisted(target)
    if not self:IsEnabled() or not target or self.contacts:IsTrusted(target) then return false end
    return self:Score(target) >= self.settings:Get("reportThreshold")
end

-- Count and reasons of active reports about a target ("2: not delivered, not paid").
function ReportService:Summary(target)
    local count, byReason = 0, {}
    for _, r in pairs(self.repository:About(target)) do
        count = count + 1
        byReason[r.reason] = true
    end
    local reasons = {}
    for _, reason in ipairs(ReportService.REASONS) do
        if byReason[reason] then reasons[#reasons + 1] = L[string.format("REPORT_REASON_%d", reason)] end
    end
    return count, table.concat(reasons, ", ")
end

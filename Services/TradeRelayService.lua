-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- TradeRelayService: players in a city pass the crafter ads they see in Trade and
-- General on to the other addon users, who are often far from any city (setting
-- tradeRelay). Relayed crafters stay unverified ("chat" source).
--
-- Limits, so the relay stays quiet:
--   - only what our own collectors read in a game channel is relayed (obs.relayable):
--     a relayed entry is never relayed again, so no loop;
--   - one batch of at most 8 crafters every 60 to 120 seconds;
--   - a crafter is relayed once per 30 minutes by all relayers together: hearing another
--     relayer's batch silences ours for the crafters it carried;
--   - one batch per relayer per 30 seconds is read, the rest is ignored.

local ADDON, NS = ...

local TradeRelayService = NS.Class()
NS.TradeRelayService = TradeRelayService

local FLUSH_MIN, FLUSH_MAX = 60, 120
local QUIET_SECONDS = 30 * 60
local MAX_BATCH = 8
local MAX_IDS = 4
local SENDER_GAP = 30

-- deps: { bus, settings, identity, codec, broadcaster, catalog, contacts, reports, linkRelay }
function TradeRelayService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.pending, self.order, self.recent, self.heard = {}, {}, {}, {}
    self.bus:Subscribe(NS.Events.CRAFTER_OBSERVED, function(obs) self:OnObserved(obs) end)
end

function TradeRelayService:IsEnabled()
    return self.settings:Get("tradeRelay") == true
end

function TradeRelayService:IsRecent(key, now)
    local t = self.recent[key]
    return t ~= nil and now - t < QUIET_SECONDS
end

function TradeRelayService:IsIgnored(key)
    return self.identity:IsMe(key) or self.contacts:IsBlocked(key) or self.reports:IsBlacklisted(key)
end

-- Sorted ids of a table's keys, at most MAX_IDS.
local function FirstIds(t, accept)
    local ids = {}
    for id in pairs(t or {}) do
        if type(id) == "number" and id > 0 and accept(id) then ids[#ids + 1] = id end
    end
    table.sort(ids)
    while #ids > MAX_IDS do table.remove(ids) end
    return ids
end

-- A crafter seen by one of our own collectors in Trade or General.
function TradeRelayService:OnObserved(obs)
    if not obs.relayable or not self:IsEnabled() or type(obs.key) ~= "string" then return end
    -- LinkRelayService sends link crafters, with their link.
    if (obs.shareLink and obs.tradeLinks) or (self.linkRelay and self.linkRelay:Knows(obs.key)) then return end
    if self.pending[obs.key] or self:IsRecent(obs.key, GetTime()) or self:IsIgnored(obs.key) then return end
    local catalog = self.catalog
    local professions = FirstIds(obs.professions, function(id) return catalog:IsKnown(id) and not catalog:IsGathering(id) end)
    local items = FirstIds(obs.knownItems, function() return true end)
    if #professions == 0 and #items == 0 then return end
    self.pending[obs.key] = { name = obs.key, classFile = obs.classFile, professions = professions, items = items,
        language = obs.languages and obs.languages[1] }
    self.order[#self.order + 1] = obs.key
    self:Schedule()
end

function TradeRelayService:Schedule()
    if self.scheduled then return end
    self.scheduled = true
    local delay = FLUSH_MIN + math.random() * (FLUSH_MAX - FLUSH_MIN)
    C_Timer.After(delay, function()
        self.scheduled = false
        NS.SafeCall(self.Flush, self)
    end)
end

-- Sends one batch; what doesn't fit waits for the next one.
function TradeRelayService:Flush()
    local now = GetTime()
    local batch, rest = {}, {}
    for _, key in ipairs(self.order) do
        local c = self.pending[key]
        if c and not self:IsRecent(key, now) then
            if #batch < MAX_BATCH then
                batch[#batch + 1] = c
                self.recent[key] = now
                self.pending[key] = nil
            else
                rest[#rest + 1] = key
            end
        else
            self.pending[key] = nil
        end
    end
    self.order = rest
    for key, t in pairs(self.recent) do
        if now - t >= QUIET_SECONDS then self.recent[key] = nil end
    end
    if #batch > 0 and self:IsEnabled() then
        local msg = { type = "T", zone = self.identity:CurrentZone(), faction = self.identity:MyFaction(), crafters = batch }
        self.broadcaster:Broadcast(self.codec:Encode(msg), NS.SendQueue.LOW)
    end
    if #rest > 0 then self:Schedule() end
end

-- "T" message from another relayer (MessageDispatcher handler).
function TradeRelayService:Handle(msg, context)
    if not self:IsEnabled() then return end
    local now = GetTime()
    local last = self.heard[context.sender]
    if last and now - last < SENDER_GAP then return end
    self.heard[context.sender] = now
    for _, c in ipairs(msg.crafters) do
        local key, name = self.identity:Normalize(c.name)
        name = self.identity:CleanName(name)
        if key and name and not self:IsIgnored(key) then
            self.recent[key] = now
            self.pending[key] = nil
            local professions, knownItems = {}, {}
            for _, id in ipairs(c.professions) do
                if self.catalog:IsKnown(id) and not self.catalog:IsGathering(id) then professions[id] = { level = 0 } end
            end
            for _, id in ipairs(c.items) do knownItems[id] = 0 end
            if next(professions) or next(knownItems) then
                self.bus:Publish(NS.Events.CRAFTER_OBSERVED, { key = key, name = name, source = "chat",
                    classFile = self.identity:CleanClass(c.classFile), zone = msg.zone ~= "" and msg.zone or nil,
                    professions = professions, knownItems = knownItems,
                    languages = c.language and { c.language } or nil })
            end
        end
    end
end

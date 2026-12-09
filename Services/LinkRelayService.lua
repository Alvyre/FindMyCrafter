-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- LinkRelayService: a profession link pasted in chat ("[Enchanting]") goes at once to the
-- other addon users ("K" message), who add the crafter with a clickable link if they
-- don't have it. Same setting as the Trade relay (tradeRelay). Entries stay unverified.
--
-- Limits:
--   - only links our own TradeLinkCollector read (obs.shareLink): a relayed link is never
--     relayed again, so no loop;
--   - one send per crafter and profession per 30 minutes, for all users together: each
--     user waits a random 0.5 to 2.5 s, and a K heard meanwhile cancels its own send;
--   - at most 10 K per sender per minute are read.

local ADDON, NS = ...

local LinkRelayService = NS.Class()
NS.LinkRelayService = LinkRelayService

local QUIET_SECONDS = 30 * 60
local JITTER_MIN, JITTER_MAX = 0.5, 2.5
local SENDER_WINDOW, SENDER_MAX = 60, 10

-- deps: { bus, settings, identity, codec, broadcaster, catalog, contacts, reports, linkParser }
function LinkRelayService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.recent, self.pending, self.heard, self.crafters = {}, {}, {}, {}
    self.bus:Subscribe(NS.Events.CRAFTER_OBSERVED, function(obs) self:OnObserved(obs) end)
end

function LinkRelayService:IsEnabled()
    return self.settings:Get("tradeRelay") == true
end

function LinkRelayService:IsIgnored(key)
    return self.identity:IsMe(key) or self.contacts:IsBlocked(key) or self.reports:IsBlacklisted(key)
end

local function SlotKey(key, skillLineID)
    return string.format("%s#%d", key, skillLineID)
end

-- Was a link of this crafter sent or heard in the last 30 minutes? (TradeRelayService
-- then leaves the crafter's plain ads alone.)
function LinkRelayService:Knows(key)
    local t = self.crafters[key]
    return t ~= nil and GetTime() - t < QUIET_SECONDS
end

function LinkRelayService:IsRecent(slot, now)
    local t = self.recent[slot]
    return t ~= nil and now - t < QUIET_SECONDS
end

-- A link read by our TradeLinkCollector.
function LinkRelayService:OnObserved(obs)
    if not obs.shareLink or not self:IsEnabled() or type(obs.key) ~= "string" or self:IsIgnored(obs.key) then return end
    local now = GetTime()
    for skillLineID, link in pairs(obs.tradeLinks or {}) do
        local slot = SlotKey(obs.key, skillLineID)
        local data = NS.LinkParser.LinkData(link)
        local label = type(link) == "string" and link:match("|h%[([^|]+)%]|h")
        if data and label and self.catalog:IsKnown(skillLineID) and not self.catalog:IsGathering(skillLineID)
            and not self.pending[slot] and not self:IsRecent(slot, now) then
            self.crafters[obs.key] = now
            self.pending[slot] = { type = "K", zone = obs.zone or "", faction = self.identity:MyFaction(),
                name = obs.key, classFile = obs.classFile, language = obs.languages and obs.languages[1],
                skillLineID = skillLineID, data = data, label = label }
            C_Timer.After(JITTER_MIN + math.random() * (JITTER_MAX - JITTER_MIN), function()
                NS.SafeCall(self.Send, self, slot)
            end)
        end
    end
end

function LinkRelayService:Send(slot)
    local msg = self.pending[slot]
    self.pending[slot] = nil
    if not msg or not self:IsEnabled() or self:IsRecent(slot, GetTime()) then return end
    self.recent[slot] = GetTime()
    self.crafters[msg.name] = GetTime()
    self.broadcaster:Broadcast(self.codec:Encode(msg), NS.SendQueue.LOW)
end

-- Rate limit per sender: true when this K may be read.
function LinkRelayService:Admit(sender, now)
    local h = self.heard[sender]
    if not h or now - h.since >= SENDER_WINDOW then
        h = { since = now, count = 0 }
        self.heard[sender] = h
    end
    h.count = h.count + 1
    return h.count <= SENDER_MAX
end

-- "K" message from another user (MessageDispatcher handler).
function LinkRelayService:Handle(msg, context)
    if not self:IsEnabled() then return end
    local now = GetTime()
    if not self:Admit(context.sender, now) then return end
    local key, name = self.identity:Normalize(msg.name)
    name = self.identity:CleanName(name)
    if not key or not name or self:IsIgnored(key) then return end
    if not self.catalog:IsKnown(msg.skillLineID) or self.catalog:IsGathering(msg.skillLineID) then return end
    local slot = SlotKey(key, msg.skillLineID)
    self.recent[slot] = now
    self.crafters[key] = now
    self.pending[slot] = nil
    local link = NS.LinkParser.TradeLink(msg.data, string.format("[%s]", msg.label))
    if not link then return end
    self.bus:Publish(NS.Events.CRAFTER_OBSERVED, { key = key, name = name, source = "tradeLink",
        classFile = self.identity:CleanClass(msg.classFile), zone = msg.zone ~= "" and msg.zone or nil,
        professions = { [msg.skillLineID] = { level = 0 } }, tradeLinks = { [msg.skillLineID] = link },
        languages = msg.language and { msg.language } or nil })
end

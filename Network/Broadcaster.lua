-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Broadcaster: sends a message to "everyone who runs FindMyCrafter", whatever works on
-- this build (Strategy, chosen at run time):
--   channel mode: one message on the hidden channel;
--   whisper mode: one whisper to each channel member (capped), plus one guild message.
-- Forever stopped delivering custom channel addon messages in November 2026, so the
-- addon starts in whisper mode and sends an echo probe ("P") on the channel: if our own
-- probe comes back, the channel works again and channel mode takes over.

local ADDON, NS = ...

local Broadcaster = NS.Class()
NS.Broadcaster = Broadcaster

Broadcaster.CHANNEL = "channel"
Broadcaster.WHISPER = "whisper"

local ECHO_TIMEOUT = 15
local MAX_FANOUT = 40
local RECENT_PEER = 3600     -- addon users seen within this delay are whispered too

Broadcaster.EVERYONE = "everyone"
Broadcaster.GUILD = "guild"

-- deps: { bus, transport, queue, codec, presence, identity, directory, bnet, prefix }
function Broadcaster:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.mode = Broadcaster.WHISPER
    self.probeNonce = nil
    self.transport:Subscribe(self.prefix, function(text, chatType, sender) self:OnMessage(text, chatType, sender) end)
    self.bus:Subscribe(NS.Events.CHANNEL_STATE_CHANGED, function(state)
        if state == NS.ChannelGateway.CONNECTED then self:Probe() end
    end)
end

function Broadcaster:Mode()
    return self.mode
end

function Broadcaster:SetMode(mode)
    if self.mode == mode then return end
    self.mode = mode
    NS.Debug("delivery mode: %s", mode)
    self.bus:Publish(NS.Events.DELIVERY_MODE_CHANGED, mode)
end

-- Echo probe: sends "P;1;nonce" on the channel and waits for our own copy.
function Broadcaster:Probe()
    local nonce = math.random(1, 36 ^ 4 - 1)
    self.probeNonce = nonce
    self.queue:PushAll(self.codec:Encode({ type = "P", nonce = nonce }), "CHANNEL", nil, NS.SendQueue.HIGH)
    C_Timer.After(ECHO_TIMEOUT, function()
        if self.probeNonce == nonce then
            self.probeNonce = nil
            self:SetMode(Broadcaster.WHISPER)
        end
    end)
end

function Broadcaster:OnMessage(text, chatType, sender)
    if chatType ~= "CHANNEL" or not self.probeNonce or not self.identity:IsMe(sender) then return end
    local msg = self.codec:Decode(text)
    if msg and msg.type == "P" and msg.nonce == self.probeNonce then
        self.probeNonce = nil
        self:SetMode(Broadcaster.CHANNEL)
    end
end

-- Names to whisper: channel members and names other users gave us, plus addon users
-- heard from lately (guild, group, Battle.net, other channels).
function Broadcaster:Candidates()
    local names, seen = {}, {}
    local function add(name)
        local key = name and self.identity:Normalize(name)
        if key and not seen[key] and not self.identity:IsMe(name) then
            seen[key] = true
            names[#names + 1] = name
        end
    end
    for _, name in ipairs(self.presence:Peers()) do add(name) end
    local limit = time() - RECENT_PEER
    for _, row in ipairs(self.directory:Query({ verifiedOnly = true })) do
        if row.entry.source == "addon" and (row.entry.lastSeen or 0) >= limit then add(row.key) end
    end
    return names
end

-- Peers to whisper, best first: crafters already known through the addon, then the
-- others. `preferred(entry)` may favour some (e.g. crafters of the asked profession).
function Broadcaster:Targets(preferred)
    local scored = {}
    for _, name in ipairs(self:Candidates()) do
        local key = self.identity:Normalize(name)
        local e = key and self.directory:Get(key)
        local score = 0
        if e and e.source == "addon" then score = score + 1 end
        if e and preferred and preferred(e) then score = score + 2 end
        scored[#scored + 1] = { name = name, score = score }
    end
    table.sort(scored, function(a, b)
        if a.score ~= b.score then return a.score > b.score end
        return a.name < b.name
    end)
    local out = {}
    for i = 1, math.min(#scored, MAX_FANOUT) do out[i] = scored[i].name end
    return out
end

local function GroupChannel()
    if IsInRaid and IsInRaid() then return "RAID" end
    if IsInGroup and IsInGroup() then return "PARTY" end
    return nil
end

-- texts: encoded strings; priority: SendQueue priority; preferred: see Targets;
-- scope: EVERYONE (default) or GUILD (privacy setting "guild only").
function Broadcaster:Broadcast(texts, priority, preferred, scope)
    local inGuild = IsInGuild and IsInGuild()
    if scope == Broadcaster.GUILD then
        if inGuild then self.queue:PushAll(texts, "GUILD", nil, priority) end
        return
    end
    if self.mode == Broadcaster.CHANNEL then
        self.queue:PushAll(texts, "CHANNEL", nil, priority)
        return
    end
    if inGuild then self.queue:PushAll(texts, "GUILD", nil, priority) end
    local group = GroupChannel()
    if group then self.queue:PushAll(texts, group, nil, priority) end
    local sent = {}
    for _, name in ipairs(self:Targets(preferred)) do
        sent[name] = true
        self.queue:PushAll(texts, "WHISPER", name, priority)
    end
    for _, target in ipairs(self.bnet and self.bnet:Targets() or {}) do
        if not sent[target] then self.queue:PushAll(texts, "WHISPER", target, priority) end
    end
end

-- One peer only (e.g. a newcomer on the channel). Useless in channel mode: they hear
-- the next periodic announce anyway.
function Broadcaster:SendTo(name, texts, priority)
    if self.mode == Broadcaster.CHANNEL then return end
    self.queue:PushAll(texts, "WHISPER", name, priority)
end

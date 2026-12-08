-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ChannelPresence: who else is on the hidden channel (the "peers"). Since early
-- November 2026, Forever accepts addon messages sent to a custom channel but never
-- delivers them (bff-wow PR 133). The channel still says who is online: its member list
-- (ListChannelByName -> CHAT_MSG_CHANNEL_LIST) and the join and leave notices.
-- The list reply would print in chat: a message filter hides the ones we asked for.

local ADDON, NS = ...

local ChannelPresence = NS.Class()
NS.ChannelPresence = ChannelPresence

local LIST_REFRESH = 300   -- seconds between two member lists
local LIST_HIDE = 5        -- a list reply within this delay after asking is ours: hidden
local MAX_PEERS = 500
local MAX_REMOTE = 200
local REMOTE_TTL = 3600

function ChannelPresence:Init(bus, gateway, identity)
    self.bus = bus
    self.gateway = gateway
    self.identity = identity
    self.peers = {}          -- name as the game gives it -> list generation it was seen in
    self.generation = 0
    self.remote = {}         -- name -> GetTime() until which it is kept
    self.listAsked = nil
    self.ticker = nil
    bus:Subscribe(NS.Events.CHANNEL_STATE_CHANGED, function(state) self:OnChannelState(state) end)
    self:InstallChatFilter()
    NS.RegisterModule(self)
end

local function Readable(text)
    return type(text) == "string" and not NS.IsSecret(text)
end

function ChannelPresence:IsOurChannel(baseName)
    return Readable(baseName) and self.gateway.name ~= nil and baseName:upper() == self.gateway.name:upper()
end

function ChannelPresence:InstallChatFilter()
    local add = ChatFrame_AddMessageEventFilter or (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter)
    if not add then return end
    local function filter(_, _, _, _, _, _, _, _, _, _, baseName)
        return self:IsOurChannel(baseName) or (self.listAsked ~= nil and GetTime() - self.listAsked < LIST_HIDE)
    end
    for _, event in ipairs({ "CHAT_MSG_CHANNEL_LIST", "CHAT_MSG_CHANNEL_JOIN", "CHAT_MSG_CHANNEL_LEAVE",
        "CHAT_MSG_CHANNEL_NOTICE", "CHAT_MSG_CHANNEL_NOTICE_USER" }) do
        pcall(add, event, filter)
    end
end

function ChannelPresence:OnChannelState(state)
    if state == NS.ChannelGateway.CONNECTED then
        self:AskList()
        if not self.ticker then
            self.ticker = C_Timer.NewTicker(LIST_REFRESH, function() self:AskList() end)
        end
    end
end

-- A long member list arrives in several CHAT_MSG_CHANNEL_LIST events, so a peer is
-- dropped only when a whole refresh period went by without any list naming it.
function ChannelPresence:AskList()
    if not (ListChannelByName and self.gateway.name) then return end
    if self.listAsked then
        for name, seen in pairs(self.peers) do
            if seen ~= true and seen < self.generation then self:Remove(name) end
        end
    end
    self.generation = self.generation + 1
    self.listAsked = GetTime()
    pcall(ListChannelByName, self.gateway.name)
end

function ChannelPresence:Count()
    local n = 0
    for _ in pairs(self.peers) do n = n + 1 end
    return n
end

-- Peer names, in no particular order: channel members, then names other users told
-- us about (still fresh).
function ChannelPresence:Peers()
    local list, seen = {}, {}
    for name in pairs(self.peers) do
        list[#list + 1] = name
        seen[name] = true
    end
    local now = GetTime()
    for name, until_ in pairs(self.remote) do
        if until_ < now then
            self.remote[name] = nil
        elseif not seen[name] then
            list[#list + 1] = name
        end
    end
    return list
end

-- A name another FindMyCrafter user gave us (N message): kept REMOTE_TTL seconds.
function ChannelPresence:AddRemote(name)
    if not Readable(name) or self.identity:IsMe(name) then return end
    local count = 0
    for _ in pairs(self.remote) do count = count + 1 end
    if self.remote[name] == nil and count >= MAX_REMOTE then return end
    self.remote[name] = GetTime() + REMOTE_TTL
end

-- seen: list generation (number) or true for a join notice.
function ChannelPresence:Add(name, seen)
    if not Readable(name) or self.identity:IsMe(name) then return end
    local known = self.peers[name] ~= nil
    if not known and self:Count() >= MAX_PEERS then return end
    self.peers[name] = seen or self.generation
    if not known then self.bus:Publish(NS.Events.PEER_JOINED, name) end
end

function ChannelPresence:Remove(name)
    if not Readable(name) or not self.peers[name] then return end
    self.peers[name] = nil
    self.bus:Publish(NS.Events.PEER_LEFT, name)
end

-- A member list reads "*Owner, @Moderator, First Last, Name-Realm".
function ChannelPresence:ParseList(text)
    local names = {}
    for entry in text:gmatch("[^,]+") do
        local name = entry:gsub("^%s*[%*@%+]*", ""):gsub("%s+$", "")
        if name ~= "" then names[#names + 1] = name end
    end
    return names
end

-- arguments: text, ..., arg 4 = "5. FMCrafterHall", arg 9 = channel base name.
function ChannelPresence:CHAT_MSG_CHANNEL_LIST(text, _, _, _, _, _, _, _, baseName)
    if not self:IsOurChannel(baseName) or not Readable(text) then return end
    for _, name in ipairs(self:ParseList(text)) do self:Add(name, self.generation) end
end

function ChannelPresence:CHAT_MSG_CHANNEL_JOIN(_, sender, _, _, _, _, _, _, baseName)
    if self:IsOurChannel(baseName) then self:Add(sender, self.generation) end
end

-- A logout leaves the channel before any goodbye could be sent.
function ChannelPresence:CHAT_MSG_CHANNEL_LEAVE(_, sender, _, _, _, _, _, _, baseName)
    if self:IsOurChannel(baseName) then self:Remove(sender) end
end

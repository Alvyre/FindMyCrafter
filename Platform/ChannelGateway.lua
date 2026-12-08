-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ChannelGateway: joins the hidden channel and keeps it out of the chat frames (Adapter),
-- with an explicit state (State pattern):
--   idle -> joining -> connected <-> paused (in an instance)
--                   -> refused (every candidate name failed)
-- A name that fails (password set by someone else, ban, invalid name) moves on to the
-- next candidate: FMCrafterHall, FMCrafterHall2..5, then FMCrafterHallB..E.

local ADDON, NS = ...

local ChannelGateway = NS.Class()
NS.ChannelGateway = ChannelGateway

ChannelGateway.IDLE = "idle"
ChannelGateway.JOINING = "joining"
ChannelGateway.CONNECTED = "connected"
ChannelGateway.PAUSED = "paused"
ChannelGateway.REFUSED = "refused"

-- Joined too early, a custom channel takes number 1 before General: wait after login.
local JOIN_DELAY = 10
local CHECK_DELAY = 4
local FAILURE_NOTICES = { WRONG_PASSWORD = true, BANNED = true, INVALID_NAME = true, NOT_MEMBER = true }

function ChannelGateway:Init(bus, candidates)
    self.bus = bus
    self.candidates = candidates
    self.attempt = 1
    self.state = ChannelGateway.IDLE
    self.name = nil
    NS.RegisterModule(self)
end

function ChannelGateway:SetState(state)
    if self.state == state then return end
    self.state = state
    NS.Debug("channel %s: %s", tostring(self.name), state)
    self.bus:Publish(NS.Events.CHANNEL_STATE_CHANGED, state, self.name)
end

function ChannelGateway:State()
    return self.state
end

-- Channel number to send on, or nil when we can't send right now.
function ChannelGateway:ChannelId()
    if self.state ~= ChannelGateway.CONNECTED or not self.name then return nil end
    local id = GetChannelName(self.name)
    if type(id) == "number" and id > 0 then return id end
    return nil
end

local function InInstance()
    return IsInInstance ~= nil and IsInInstance() == true
end

function ChannelGateway:Hide(name)
    for i = 1, (NUM_CHAT_WINDOWS or 10) do
        local frame = _G[string.format("ChatFrame%d", i)]
        if frame then
            if ChatFrame_RemoveChannel then
                pcall(ChatFrame_RemoveChannel, frame, name)
            elseif ChatFrameUtil and ChatFrameUtil.RemoveChannel then
                pcall(ChatFrameUtil.RemoveChannel, frame, name)
            elseif frame.RemoveChannel then
                pcall(frame.RemoveChannel, frame, name)
            end
        end
    end
end

function ChannelGateway:Connected()
    self:Hide(self.name)
    self:SetState(InInstance() and ChannelGateway.PAUSED or ChannelGateway.CONNECTED)
end

function ChannelGateway:TryCurrent()
    self.name = self.candidates[self.attempt]
    if not self.name then
        self:SetState(ChannelGateway.REFUSED)
        return
    end
    local id = GetChannelName(self.name)
    if type(id) == "number" and id > 0 then
        self:Connected()
        return
    end
    self:SetState(ChannelGateway.JOINING)
    pcall(JoinTemporaryChannel, self.name)
    local name = self.name
    C_Timer.After(CHECK_DELAY, function()
        if self.name == name and self.state == ChannelGateway.JOINING then self:Check() end
    end)
end

function ChannelGateway:Check()
    local id = GetChannelName(self.name)
    if type(id) == "number" and id > 0 then
        self:Connected()
    else
        self:Next()
    end
end

function ChannelGateway:Next()
    self.attempt = self.attempt + 1
    self:TryCurrent()
end

function ChannelGateway:Start()
    if self.state ~= ChannelGateway.IDLE or not JoinTemporaryChannel then return end
    self.state = ChannelGateway.JOINING
    C_Timer.After(JOIN_DELAY, function() self:TryCurrent() end)
end

function ChannelGateway:PLAYER_ENTERING_WORLD()
    if self.state == ChannelGateway.IDLE then
        self:Start()
    elseif self.state == ChannelGateway.CONNECTED or self.state == ChannelGateway.PAUSED then
        self:Connected()
    end
end

ChannelGateway.ZONE_CHANGED_NEW_AREA = ChannelGateway.PLAYER_ENTERING_WORLD

-- text = "YOU_JOINED", "WRONG_PASSWORD"...; arg 9 = channel name without its number.
function ChannelGateway:CHAT_MSG_CHANNEL_NOTICE(text, _, _, _, _, _, _, _, baseName)
    if self.state ~= ChannelGateway.JOINING or baseName ~= self.name then return end
    if text == "YOU_JOINED" or text == "YOU_CHANGED" then
        self:Connected()
    elseif FAILURE_NOTICES[text] then
        self:Next()
    end
end

ChannelGateway.CHAT_MSG_CHANNEL_NOTICE_USER = ChannelGateway.CHAT_MSG_CHANNEL_NOTICE

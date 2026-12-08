-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- SendQueue: one addon message every 1.1 s, as in UsedIn and FlyIdle, so the game never
-- throttles us (Priority queue). Replies and queries go before announces. A message the
-- game refuses for throttling stays first in line; a message that fails is dropped.

local ADDON, NS = ...

local SendQueue = NS.Class()
NS.SendQueue = SendQueue

SendQueue.HIGH = 1
SendQueue.LOW = 2

local INTERVAL = 1.1
local MAX_QUEUED = 300

-- transport: AddonTransport; prefix: our prefix; channelId: function returning the hidden
-- channel number (or nil while it's not usable).
function SendQueue:Init(transport, prefix, channelId)
    self.transport = transport
    self.prefix = prefix
    self.channelId = channelId
    self.queues = { {}, {} }
    self.ticker = nil
end

function SendQueue:Size()
    return #self.queues[1] + #self.queues[2]
end

-- chatType "CHANNEL" needs no target: the hidden channel is used.
function SendQueue:Push(text, chatType, target, priority)
    if self:Size() >= MAX_QUEUED then return false end
    local queue = self.queues[priority or SendQueue.LOW] or self.queues[SendQueue.LOW]
    queue[#queue + 1] = { text = text, chatType = chatType, target = target }
    if not self.ticker then
        self.ticker = C_Timer.NewTicker(INTERVAL, function() self:Pump() end)
    end
    return true
end

function SendQueue:PushAll(texts, chatType, target, priority)
    for _, text in ipairs(texts) do self:Push(text, chatType, target, priority) end
end

function SendQueue:Peek()
    for _, queue in ipairs(self.queues) do
        if queue[1] then return queue end
    end
    return nil
end

function SendQueue:Stop()
    if self.ticker then
        self.ticker:Cancel()
        self.ticker = nil
    end
end

-- Sends the first message in line, if the way is clear.
function SendQueue:Pump()
    local queue = self:Peek()
    if not queue then
        self:Stop()
        return
    end
    local msg = queue[1]
    local target = msg.target
    if msg.chatType == "CHANNEL" then
        target = self.channelId()
        if not target then return end -- channel not usable yet: wait
    end
    local result = self.transport:Send(self.prefix, msg.text, msg.chatType, target)
    if result ~= NS.AddonTransport.THROTTLED then table.remove(queue, 1) end
end

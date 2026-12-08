-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- MessageDispatcher: decodes each message received on our prefix and hands it to the
-- handler of its type (Command pattern: one handler object per message type).
-- Messages from ourselves (the channel echoes them) are ignored.

local ADDON, NS = ...

local MessageDispatcher = NS.Class()
NS.MessageDispatcher = MessageDispatcher

-- Which chat type each message type may arrive on. Anything else is ignored: a reply
-- only comes by whisper. Broadcasts come on the channel, or by whisper and guild when
-- the channel doesn't deliver (see Broadcaster).
local BROADCAST = { CHANNEL = true, WHISPER = true, GUILD = true }
local ALLOWED = {
    A = BROADCAST,
    Q = BROADCAST,
    R = { WHISPER = true },
    B = BROADCAST,
}

function MessageDispatcher:Init(codec, identity)
    self.codec = codec
    self.identity = identity
    self.handlers = {}
end

-- handler:Handle(msg, context) with context = { sender = key, name = bare name, rawSender = }.
function MessageDispatcher:Register(messageType, handler)
    self.handlers[messageType] = handler
end

function MessageDispatcher:OnMessage(text, chatType, rawSender)
    if self.identity:IsMe(rawSender) then return end
    local msg = self.codec:Decode(text)
    if not msg or not (ALLOWED[msg.type] and ALLOWED[msg.type][chatType]) then return end
    local handler = self.handlers[msg.type]
    if not handler then return end
    local key, name = self.identity:Normalize(rawSender)
    name = self.identity:CleanName(name)
    if not key or not name then return end
    handler:Handle(msg, { sender = key, name = name, rawSender = rawSender })
end

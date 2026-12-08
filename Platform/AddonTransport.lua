-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- AddonTransport: sends and receives addon messages (Adapter over C_ChatInfo), with one
-- list of listeners per prefix (Observer). Nothing is sent in instances: Midnight and
-- Forever block or throttle addon messages there.

local ADDON, NS = ...

local AddonTransport = NS.Class()
NS.AddonTransport = AddonTransport

AddonTransport.OK = "ok"
AddonTransport.THROTTLED = "throttled"
AddonTransport.FAILED = "failed"

function AddonTransport:Init()
    self.listeners = {}
    NS.RegisterModule(self)
end

function AddonTransport:RegisterPrefix(prefix)
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        pcall(C_ChatInfo.RegisterAddonMessagePrefix, prefix)
    end
end

-- fn(text, chatType, sender) is called for every message on that prefix.
function AddonTransport:Subscribe(prefix, fn)
    self:RegisterPrefix(prefix)
    local list = self.listeners[prefix] or {}
    self.listeners[prefix] = list
    list[#list + 1] = fn
end

function AddonTransport:CanSend()
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    return not (IsInInstance and IsInInstance())
end

local function IsThrottle(result)
    local codes = Enum and Enum.SendAddonMessageResult
    return codes ~= nil and type(result) == "number"
        and (result == codes.AddonMessageThrottle or result == codes.ChannelThrottle)
end

local function IsSuccess(result)
    if result == nil or result == true then return true end
    local codes = Enum and Enum.SendAddonMessageResult
    if type(result) == "number" then return codes == nil or result == codes.Success end
    return false
end

-- Returns OK, THROTTLED (try again later) or FAILED (drop the message).
function AddonTransport:Send(prefix, text, chatType, target)
    if not self:CanSend() then return AddonTransport.THROTTLED end
    local ok, result = pcall(C_ChatInfo.SendAddonMessage, prefix, text, chatType, target)
    if not ok then return AddonTransport.FAILED end
    if IsThrottle(result) then return AddonTransport.THROTTLED end
    if IsSuccess(result) then return AddonTransport.OK end
    return AddonTransport.FAILED
end

function AddonTransport:CHAT_MSG_ADDON(prefix, text, chatType, sender)
    local list = self.listeners[prefix]
    if not list or NS.IsSecret(text) or NS.IsSecret(sender) then return end
    if type(text) ~= "string" or type(sender) ~= "string" then return end
    for _, fn in ipairs(list) do NS.SafeCall(fn, text, chatType, sender) end
end

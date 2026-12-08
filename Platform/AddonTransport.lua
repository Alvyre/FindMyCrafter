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

-- Midnight blocks addon messages during boss encounters and PvP matches.
local function Locked()
    local info = C_ChatInfo
    for _, name in ipairs({ "InChatMessagingLockdown", "AreOutgoingAddonChatMessagesRestricted" }) do
        local fn = info and info[name]
        if fn then
            local ok, locked = pcall(fn)
            if ok and locked == true then return true end
        end
    end
    return false
end

function AddonTransport:CanSend()
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    if IsInInstance and IsInInstance() then return false end
    return not Locked()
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
    local bnet = chatType == "WHISPER" and type(target) == "string" and tonumber(target:match("^bn:(%d+)$"))
    if bnet then
        if not BNSendGameData then return AddonTransport.FAILED end
        local ok = pcall(BNSendGameData, bnet, prefix, text)
        return ok and AddonTransport.OK or AddonTransport.FAILED
    end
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

-- Name of the character behind a Battle.net game account, or "bn:<id>" when Forever
-- hides it. Messages sent back to "bn:<id>" go through BNSendGameData again.
function AddonTransport.BattleNetSender(gameAccountID)
    local g = C_BattleNet and C_BattleNet.GetGameAccountInfoByID and C_BattleNet.GetGameAccountInfoByID(gameAccountID)
    local name = g and g.characterName
    if type(name) ~= "string" or name == "" or NS.IsSecret(name) then
        return string.format("bn:%d", gameAccountID)
    end
    if g.realmName and g.realmName ~= "" then return string.format("%s-%s", name, g.realmName) end
    return name
end

-- Battle.net addon data: prefix, text, channel, sender's game account id.
function AddonTransport:BN_CHAT_MSG_ADDON(prefix, text, _, gameAccountID)
    if NS.IsSecret(gameAccountID) or type(gameAccountID) ~= "number" then return end
    self:CHAT_MSG_ADDON(prefix, text, "WHISPER", AddonTransport.BattleNetSender(gameAccountID))
end

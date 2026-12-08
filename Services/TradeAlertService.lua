-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- TradeAlertService: someone on Trade or General asks for an item we can craft (a buyer
-- ad with an item link): a toast offers to whisper them. Option tradeAlert. Our own
-- characters count when "answer for my alts" is on. One alert per buyer every 2 minutes.

local ADDON, NS = ...
local L = NS.L

local TradeAlertService = NS.Class()
NS.TradeAlertService = TradeAlertService

local SENDER_COOLDOWN = 120

-- deps: { settings, policy, characters, identity, linkParser, contacts, reports, toast }
function TradeAlertService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.lastAlert = {}
    NS.RegisterModule(self)
end

-- Returns the first linked item we can craft, or nil.
function TradeAlertService:CraftableItem(text)
    local isShared = function(id) return self.policy:IsShared(id) end
    for _, itemID in ipairs(self.linkParser:ItemIds(text)) do
        local query = { kind = "item", value = itemID }
        local found = self.settings:Get("answerForAlts") and self.characters:FindRecipesAll(query, isShared)
            or self.characters:FindRecipes(query, isShared)
        if #found > 0 then return itemID end
    end
    return nil
end

-- Public for tests: returns the item id an alert was raised for, or nil.
function TradeAlertService:Check(text, sender)
    if self.settings:Get("tradeAlert") ~= true or not self.policy:CanAnswer() then return nil end
    if type(text) ~= "string" or NS.IsSecret(text) or type(sender) ~= "string" or NS.IsSecret(sender) then return nil end
    if self.identity:IsMe(sender) then return nil end
    local key = self.identity:Normalize(sender)
    if not key or self.contacts:IsBlocked(key) or self.reports:IsBlacklisted(key) then return nil end
    local words = NS.ChatWords
    if not words.HasAny(words.Plain(text), words.BUYER) then return nil end
    local itemID = self:CraftableItem(text)
    if not itemID then return nil end
    local now = GetTime()
    if self.lastAlert[key] and now - self.lastAlert[key] < SENDER_COOLDOWN then return nil end
    self.lastAlert[key] = now
    local link = NS.LinkParser.ItemLink(itemID)
    self.toast:Show(string.format(L.TRADE_ALERT, sender, link), {
        label = L.WHISPER,
        fn = function() NS.Widgets.Whisper(sender, string.format(L.TRADE_ALERT_WHISPER, link)) end,
    })
    return itemID
end

-- Arguments: text, sender, ..., arg 7 = zone channel id (non zero for Trade, General...).
function TradeAlertService:CHAT_MSG_CHANNEL(text, sender, _, _, _, _, zoneChannelID)
    if not zoneChannelID or zoneChannelID == 0 then return end
    self:Check(text, sender)
end

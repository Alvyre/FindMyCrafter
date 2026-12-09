-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- TradeLinkCollector: profession links pasted in chat ("[Alchemy]"). The game builds the
-- link, so the profession is certain; the level and recipes come when the player clicks
-- the link and the profession window opens (LINKED_PROFESSION_READ).

local ADDON, NS = ...

local TradeLinkCollector = NS.Class(NS.Collector)
NS.TradeLinkCollector = TradeLinkCollector

-- Chat types where a link counts as "seen around you" (zone kept).
local LOCAL_CHAT = { CHAT_MSG_SAY = true, CHAT_MSG_YELL = true, CHAT_MSG_CHANNEL = true }

function TradeLinkCollector:Init(bus, identity, linkParser, catalog, languages)
    self:Setup(bus, "tradeLink", "collectTradeLinks")
    self.languages = languages
    self.identity = identity
    self.linkParser = linkParser
    self.catalog = catalog
    bus:Subscribe(NS.Events.LINKED_PROFESSION_READ, function(snapshot) self:OnLinkedWindow(snapshot) end)
    NS.RegisterModule(self)
end

-- Name and class of the link's owner, from the GUID in the link.
function TradeLinkCollector:Owner(guid, sender)
    if GetPlayerInfoByGUID and guid then
        local ok, _, classFile, _, _, _, name, realm = pcall(GetPlayerInfoByGUID, guid)
        if ok and type(name) == "string" and name ~= "" and not NS.IsSecret(name) then
            local full = (realm and realm ~= "") and string.format("%s-%s", name, realm) or name
            return full, classFile
        end
    end
    return sender, nil
end

-- gameChannel: the link was pasted in a game channel (Trade, General): it may be relayed.
-- Links from any chat but whispers are shared with the other addon users (LinkRelayService).
function TradeLinkCollector:OnChat(event, text, sender, guid, gameChannel)
    if not self:CanReadChat() or NS.IsSecret(text) then return end
    for _, link in ipairs(self.linkParser:TradeLinks(text)) do
        local skillLineID = self.catalog:BaseId(link.skillLineID)
        if skillLineID then
            local full, classFile = self:Owner(link.guid or guid, sender)
            local key, name = self.identity:Normalize(full)
            name = self.identity:CleanName(name)
            if key and name and not self.identity:IsMe(full) then
                local label = link.link and link.link:match("|h(%[[^|]+%])|h")
                local language = self.languages and self.languages:Guess(text, { label })
                self:Observe({
                    languages = language and { language } or nil,
                    key = key, name = name, classFile = self.identity:CleanClass(classFile),
                    zone = LOCAL_CHAT[event] and self.identity:CurrentZone() or nil,
                    professions = { [skillLineID] = { level = 0 } },
                    tradeLinks = link.link and { [skillLineID] = link.link } or nil,
                    relayable = gameChannel or nil,
                    shareLink = event ~= "CHAT_MSG_WHISPER" or nil,
                })
            end
        end
    end
end

function TradeLinkCollector:OnLinkedWindow(snapshot)
    local key, name = self.identity:Normalize(snapshot.linkedPlayer)
    name = self.identity:CleanName(name)
    if not key or not name then return end
    local knownSpells, knownItems = {}, {}
    for _, r in ipairs(snapshot.recipes) do
        knownSpells[r.recipeID] = snapshot.skillLineID
        if r.itemID and r.itemID > 0 then knownItems[r.itemID] = snapshot.skillLineID end
    end
    self:Observe({
        key = key, name = name, knownSpells = knownSpells, knownItems = knownItems,
        professions = { [snapshot.skillLineID] = { level = snapshot.level, maxLevel = snapshot.maxLevel } },
    })
end

-- Every chat event carries (text, sender, ...), the game channel id as argument 7 (0 for
-- custom channels and other chat types) and the sender's GUID as argument 12.
local function Handler(event)
    return function(self, text, sender, _, _, _, _, zoneChannelID, _, _, _, _, guid)
        local gameChannel = event == "CHAT_MSG_CHANNEL" and type(zoneChannelID) == "number" and zoneChannelID ~= 0
        self:OnChat(event, text, sender, guid, gameChannel)
    end
end

for _, event in ipairs({ "CHAT_MSG_CHANNEL", "CHAT_MSG_SAY", "CHAT_MSG_YELL", "CHAT_MSG_GUILD",
    "CHAT_MSG_OFFICER", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER", "CHAT_MSG_WHISPER" }) do
    TradeLinkCollector[event] = Handler(event)
end

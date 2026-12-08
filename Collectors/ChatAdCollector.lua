-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ChatAdCollector: crafter ads in the game's own channels (Trade, General...).
-- A message counts when it has a "crafter" word, names a profession or links an item,
-- and has no "buyer" word. It is a guess: entries are marked unverified (source "chat").
-- Keywords cover every language whatever the client's own, since players mix them.

local ADDON, NS = ...

local ChatAdCollector = NS.Class(NS.Collector)
NS.ChatAdCollector = ChatAdCollector

-- Lower-case words or phrases, matched as plain substrings.
local CRAFTER_WORDS = {
    -- enUS
    "craft", "crafting", "crafter", "can make", "your mats", "ur mats", "tips", "wts", "lfw",
    -- frFR
    "fabrique", "fabriquer", "dispo", "vos compos", "vos mats", "pourboire", "vds", "vend ",
    -- deDE
    "herstellen", "stelle her", "biete", "eure mats", "deine mats", "trinkgeld",
    -- esES / esMX
    "fabrico", "hago", "tus mats", "vendo", "propina",
}

local BUYER_WORDS = {
    "lf ", "lfm", "wtb", "looking for", "need ", "anyone can", "who can",
    "cherche", "recherche", "ach ", "achète", "besoin", "qui peut",
    "suche", "kaufe", "wer kann",
    "busco", "compro", "quien puede", "alguien puede",
}

function ChatAdCollector:Init(bus, identity, linkParser, catalog, languages)
    self:Setup(bus, "chat", "collectChatAds")
    self.languages = languages
    self.identity = identity
    self.linkParser = linkParser
    self.catalog = catalog
    NS.RegisterModule(self)
end

local function HasAny(text, words)
    for _, w in ipairs(words) do
        if text:find(w, 1, true) then return true end
    end
    return false
end

-- Shared with TradeAlertService, which looks for the opposite: buyers.
NS.ChatWords = {
    HasAny = HasAny,
    BUYER = BUYER_WORDS,
    CRAFTER = CRAFTER_WORDS,
    -- Lower case text without link texts or color codes, padded with spaces.
    Plain = function(text)
        return (" " .. text:gsub("|H.-|h.-|h", " "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. " "):lower()
    end,
}

-- Profession ids named in the text (lower case, links removed).
function ChatAdCollector:NamedProfessions(text)
    local found = {}
    for name, id in pairs(self.catalog:NameIndex()) do
        if text:find(name, 1, true) then found[id] = { level = 0 } end
    end
    return found
end

-- Returns an observation (without key) for an ad, or nil. Public for tests.
function ChatAdCollector:Analyze(text)
    if type(text) ~= "string" or NS.IsSecret(text) then return nil end
    -- Link texts ("[Runecloth Boots]") must not count as words: strip links first.
    local plain = (" " .. text:gsub("|H.-|h.-|h", " "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "") .. " "):lower()
    if HasAny(plain, BUYER_WORDS) or not HasAny(plain, CRAFTER_WORDS) then return nil end
    local professions = self:NamedProfessions(plain)
    local knownItems = {}
    for _, itemID in ipairs(self.linkParser:ItemIds(text)) do knownItems[itemID] = 0 end
    if next(professions) == nil and next(knownItems) == nil then return nil end
    return { professions = professions, knownItems = knownItems }
end

-- zoneChannelID (argument 7) is not 0 only for the game's own channels.
function ChatAdCollector:CHAT_MSG_CHANNEL(text, sender, _, _, _, _, zoneChannelID, _, _, _, _, guid)
    if not self:CanReadChat() or not zoneChannelID or zoneChannelID == 0 then return end
    if self.identity:IsMe(sender) then return end
    local ad = self:Analyze(text)
    if not ad then return end
    local key, name = self.identity:Normalize(sender)
    name = self.identity:CleanName(name)
    if not key or not name then return end
    local classFile
    if GetPlayerInfoByGUID and guid then
        local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
        if ok then classFile = self.identity:CleanClass(class) end
    end
    ad.key, ad.name, ad.classFile = key, name, classFile
    ad.zone = self.identity:CurrentZone()
    ad.relayable = true
    local language = self.languages and self.languages:Guess(text)
    if language then ad.languages = { language } end
    self:Observe(ad)
end

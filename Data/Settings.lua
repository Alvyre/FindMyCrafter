-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Settings: the player's choices, with defaults and validation (Repository pattern over
-- FindMyCrafterDB.settings). Every change is published on the EventBus.

local ADDON, NS = ...

-- Languages a crafter can say they speak (game locale codes).
NS.LANGUAGES = { "enUS", "frFR", "deDE", "esES", "esMX", "itIT", "ptBR", "ruRU", "koKR", "zhCN", "zhTW" }

local function ClientLanguage()
    local locale = GetLocale and GetLocale() or "enUS"
    if locale == "enGB" then locale = "enUS" end
    return locale
end
NS.ClientLanguage = ClientLanguage

local DEFAULTS = {
    isAvailable = true,          -- "Available as a crafter": off hides every profession
    -- Professions we share: [skillLineID] = true (hidden) or false (shared). Kept even
    -- when isAvailable is off. Everything is shared by default.
    hiddenProfessions = {},
    -- Professions the directory window lists: [skillLineID] = true (left out) or false.
    -- Fishing and First Aid start left out; false is stored so a choice is never refilled.
    directoryHidden = { [356] = true, [129] = true },
    settingsVersion = 0,         -- migrations of saved settings already applied
    languages = nil,             -- filled with the client language on first load
    cacheRetentionDays = 10,
    shareZone = true,            -- zone sent with announces ("around me" filter)
    collectTradeLinks = true,    -- profession links pasted in chat
    collectChatAds = true,       -- crafter ads in Trade and General
    collectGuild = true,         -- guild professions, if the client has the API
    collectUsedIn = true,        -- profiles shared by the UsedIn addon
    collectArtisanNet = true,    -- hello messages of the Artisan Network addon
    tradeRelay = true,           -- pass Trade ads on to addon users far from a city, and read theirs
    minimap = { angle = 200, hide = false },
    shareWith = "everyone",      -- who sees us and gets answers: everyone | guild | nobody
    answerForAlts = false,       -- answer with the recipes of our other characters too
    autoBusy = true,             -- AFK, in combat or in an instance: no announce, no answer
    crafterNote = "",            -- short terms sent with announces ("your mats, free")
    showTooltip = true,          -- "Who can craft" lines in item tooltips
    professionTab = true,        -- FindMyCrafter tab on the profession window
    tradeAlert = true,           -- toast when Trade asks for something we can craft
    watchAlert = true,           -- toast when a crafter of a watched item shows up
    reportsEnabled = true,       -- shared thief reports
    reportThreshold = 3,         -- weighted reports that blacklist a player
}

-- Allowed range for numbers, and allowed types for the rest.
local RULES = {
    cacheRetentionDays = { min = 1, max = 60 },
    reportThreshold = { min = 1, max = 10 },
}

-- Allowed values for the settings that are a choice.
local CHOICES = {
    shareWith = { everyone = true, guild = true, nobody = true },
}
local MAX_NOTE = 40

local Settings = NS.Class()
NS.Settings = Settings

local function Fill(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            Fill(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- store: the saved table (FindMyCrafterDB.settings); bus: EventBus.
function Settings:Init(store, bus)
    self.store = store
    self.bus = bus
    Fill(store, DEFAULTS)
    if type(store.languages) ~= "table" or #store.languages == 0 then
        store.languages = { ClientLanguage() }
    end
    for key, rule in pairs(RULES) do
        store[key] = self:Clamp(store[key], rule)
    end
    for key, allowed in pairs(CHOICES) do
        if not allowed[store[key]] then store[key] = DEFAULTS[key] end
    end
    self:Migrate()
end

-- 0.2.1 to 0.2.5 hid Fishing and First Aid from sharing by default; that default now
-- belongs to the directory window, so sharing them comes back.
function Settings:Migrate()
    local store = self.store
    if (store.settingsVersion or 0) < 1 then
        for _, id in ipairs({ 356, 129 }) do
            if store.hiddenProfessions[id] == true then store.hiddenProfessions[id] = nil end
        end
        store.settingsVersion = 1
    end
    -- 0.2.6: the announce interval is no longer a setting.
    store.announceIntervalSec = nil
end

function Settings:Clamp(value, rule)
    value = tonumber(value) or rule.min
    return math.max(rule.min, math.min(rule.max, math.floor(value)))
end

function Settings:Get(key)
    return self.store[key]
end

function Settings:Set(key, value)
    assert(DEFAULTS[key] ~= nil or key == "languages", string.format("unknown setting %s", tostring(key)))
    if RULES[key] then value = self:Clamp(value, RULES[key]) end
    if CHOICES[key] and not CHOICES[key][value] then return end
    if key == "crafterNote" then value = NS.MessageCodec.CleanText(value, MAX_NOTE) end
    self.store[key] = value
    self.bus:Publish(NS.Events.SETTINGS_CHANGED, key, value)
end

-- Per-profession availability (kept apart from the global switch).
function Settings:IsProfessionHidden(id)
    return self.store.hiddenProfessions[id] == true
end

function Settings:SetProfessionHidden(id, hidden)
    self.store.hiddenProfessions[id] = hidden and true or false
    self.bus:Publish(NS.Events.SETTINGS_CHANGED, "hiddenProfessions", id)
end

-- Professions listed in the directory window (independent of what we share).
function Settings:IsListedInDirectory(id)
    return self.store.directoryHidden[id] ~= true
end

function Settings:SetListedInDirectory(id, listed)
    self.store.directoryHidden[id] = not listed
    self.bus:Publish(NS.Events.SETTINGS_CHANGED, "directoryHidden", id)
end

function Settings:SpeaksLanguage(code)
    for _, c in ipairs(self.store.languages) do
        if c == code then return true end
    end
    return false
end

-- Adds or removes a language; at least one language always stays.
function Settings:SetLanguage(code, spoken)
    local list = {}
    for _, c in ipairs(self.store.languages) do
        if c ~= code then list[#list + 1] = c end
    end
    if spoken then list[#list + 1] = code end
    if #list == 0 then return false end
    self:Set("languages", list)
    return true
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- DirectoryRepository: the crafters we know about, whatever the source (Repository over
-- FindMyCrafterDB.directory). Every source sends the same "observation" shape:
--
--   { key, name, classFile, source, languages, zone, faction, note, demo,
--     professions = { [skillLineID] = { level, maxLevel } },
--     knownSpells = { [recipeID] = skillLineID },
--     knownItems  = { [itemID] = skillLineID or 0 },
--     tradeLinks  = { [skillLineID] = profession link pasted in chat },
--     replaceProfessions = true when the list is complete (announces) }
--
-- Merge rules: a more trusted source is never overwritten by a less trusted one, and a
-- crafter who said they're unavailable is never re-created from chat or links.

local ADDON, NS = ...

-- Trust of each source. 3 = the player runs FindMyCrafter or UsedIn and sent it themselves.
NS.SOURCES = { addon = 3, usedIn = 3, artisanNet = 3, tradeLink = 2, guild = 2, chat = 1 }
NS.VERIFIED_TRUST = 3

local MAX_ENTRIES = 1000
local MAX_KNOWN = 400          -- recipes or items kept per crafter
local MAX_LEVEL = 1000

local DirectoryRepository = NS.Class()
NS.DirectoryRepository = DirectoryRepository

-- store: FindMyCrafterDB.directory; bus: EventBus; clock: function returning seconds.
function DirectoryRepository:Init(store, bus, clock)
    self.store = store
    self.bus = bus
    self.clock = clock or time
end

local function Trust(source)
    return NS.SOURCES[source] or 0
end
DirectoryRepository.Trust = Trust

function DirectoryRepository:Get(key)
    return self.store[key]
end

function DirectoryRepository:Count()
    local n = 0
    for _, e in pairs(self.store) do
        if not e.optedOut then n = n + 1 end
    end
    return n
end

local function CountKeys(t)
    local n = 0
    for _ in pairs(t) do n = n + 1 end
    return n
end

-- Adds the entries of `from` into `into`, up to MAX_KNOWN keys.
local function MergeKnown(into, from)
    if type(from) ~= "table" then return end
    local n = CountKeys(into)
    for id, skillLineID in pairs(from) do
        if type(id) == "number" and id > 0 and into[id] == nil and n < MAX_KNOWN then
            into[id] = tonumber(skillLineID) or 0
            n = n + 1
        end
    end
end

-- Keeps the newest profession link of each profession (checked by LinkParser.TradeLink).
local function MergeLinks(e, links)
    if type(links) ~= "table" then return end
    for id, link in pairs(links) do
        local data = NS.LinkParser.LinkData(link)
        local label = type(link) == "string" and link:match("|h(%[[^|]+%])|h")
        local clean = data and NS.LinkParser.TradeLink(data, label)
        if type(id) == "number" and clean then
            e.tradeLinks = e.tradeLinks or {}
            e.tradeLinks[id] = clean
        end
    end
end

local function CleanProfessions(list)
    local out = {}
    for id, p in pairs(list or {}) do
        local level = tonumber(p.level)
        if type(id) == "number" and level and level >= 0 and level <= MAX_LEVEL then
            out[id] = { level = level, maxLevel = tonumber(p.maxLevel) or level }
        end
    end
    return out
end

-- Makes room for a new entry: drops the least trusted, oldest one. False if full of
-- entries more trusted than the newcomer.
function DirectoryRepository:MakeRoom(newTrust)
    if CountKeys(self.store) < MAX_ENTRIES then return true end
    local victim, victimTrust, victimSeen
    for key, e in pairs(self.store) do
        local t = e.optedOut and -1 or Trust(e.source)
        local seen = e.lastSeen or 0
        if not victim or t < victimTrust or (t == victimTrust and seen < victimSeen) then
            victim, victimTrust, victimSeen = key, t, seen
        end
    end
    if victim and victimTrust <= newTrust then
        self.store[victim] = nil
        return true
    end
    return false
end

-- Records an observation. Returns true if the directory changed.
function DirectoryRepository:Observe(obs)
    if type(obs) ~= "table" or type(obs.key) ~= "string" or not NS.SOURCES[obs.source] then return false end
    local trust = Trust(obs.source)
    local e = self.store[obs.key]
    if e and e.optedOut and obs.source ~= "addon" then return false end
    if not e then
        if not self:MakeRoom(trust) then return false end
        e = { professions = {}, knownSpells = {}, knownItems = {}, firstSeen = self.clock() }
        self.store[obs.key] = e
    end
    e.firstSeen = e.firstSeen or self.clock()
    if obs.demo then e.demo = true end

    local now = self.clock()
    local outranked = e.source and Trust(e.source) > trust and not e.optedOut
    e.name = obs.name or e.name
    -- seenAt: when a saved source (UsedIn) last saw the crafter, not when we read it.
    local seenAt = tonumber(obs.seenAt)
    e.lastSeen = seenAt and math.max(e.lastSeen or 0, math.min(seenAt, now)) or now
    if obs.zone and obs.zone ~= "" then e.zone = obs.zone end
    if obs.classFile then e.classFile = obs.classFile end
    if obs.faction and obs.faction ~= "N" then e.faction = obs.faction end
    MergeKnown(e.knownSpells, obs.knownSpells)
    MergeKnown(e.knownItems, obs.knownItems)
    MergeLinks(e, obs.tradeLinks)
    if not outranked then
        e.source = obs.source
        e.optedOut = nil
        if obs.languages and #obs.languages > 0 then e.languages = obs.languages end
        if obs.note ~= nil then e.note = obs.note ~= "" and obs.note or nil end
        local profs = CleanProfessions(obs.professions)
        if obs.replaceProfessions then
            e.professions = profs
        else
            for id, p in pairs(profs) do e.professions[id] = p end
        end
    end
    self.bus:Publish(NS.Events.DIRECTORY_UPDATED, obs.key)
    return true
end

-- The crafter turned their availability off: forget their data, remember the refusal.
function DirectoryRepository:MarkOptedOut(key)
    if type(key) ~= "string" then return end
    local old = self.store[key]
    self.store[key] = { optedOut = true, name = old and old.name, lastSeen = self.clock(),
        professions = {}, knownSpells = {}, knownItems = {} }
    self.bus:Publish(NS.Events.DIRECTORY_UPDATED, key)
end

-- Profession link sent by a crafter who runs the addon (already checked by the codec).
function DirectoryRepository:SetTradeLink(key, skillLineID, link)
    local e = self.store[key]
    if not e or e.optedOut or Trust(e.source) < NS.VERIFIED_TRUST then return false end
    MergeLinks(e, { [skillLineID] = link })
    self.bus:Publish(NS.Events.DIRECTORY_UPDATED, key)
    return true
end

-- Cooldowns sent by a crafter who runs the addon: list of { recipeID, itemID, minutes }.
-- Stored as { recipeID, itemID, readyAt } in our own clock.
function DirectoryRepository:SetCooldowns(key, cooldowns)
    local e = self.store[key]
    if not e or e.optedOut or Trust(e.source) < NS.VERIFIED_TRUST then return false end
    local now = self.clock()
    local list = {}
    for _, c in ipairs(cooldowns or {}) do
        list[#list + 1] = { recipeID = c.recipeID, itemID = c.itemID, readyAt = now + c.minutes * 60 }
    end
    e.cooldowns = #list > 0 and list or nil
    self.bus:Publish(NS.Events.DIRECTORY_UPDATED, key)
    return true
end

-- Removes a crafter seen without our protocol ("link" or "unverified"): they come back
-- if they post again. Crafters running the addon can't be removed this way.
function DirectoryRepository:Remove(key)
    local e = self.store[key]
    if not e or Trust(e.source) >= NS.VERIFIED_TRUST then return false end
    self.store[key] = nil
    self.bus:Publish(NS.Events.DIRECTORY_UPDATED, key)
    return true
end

-- Drops entries not seen for `days` days, and demo entries (never kept across sessions).
function DirectoryRepository:Prune(days)
    local limit = self.clock() - days * 86400
    local removed = 0
    for key, e in pairs(self.store) do
        if (e.lastSeen or 0) < limit or e.demo then
            self.store[key] = nil
            removed = removed + 1
        end
    end
    return removed
end

-- Does entry e match the filter? See Query for the fields.
local function Matches(e, f, now)
    if e.optedOut then return false end
    if f.verifiedOnly and Trust(e.source) < NS.VERIFIED_TRUST then return false end
    if f.recentSeconds and now - (e.lastSeen or 0) > f.recentSeconds then return false end
    if f.zone and e.zone ~= f.zone then return false end
    if f.languages then
        local speaks = false
        for _, code in ipairs(e.languages or {}) do
            if f.languages[code] then speaks = true end
        end
        if not speaks then return false end
    end
    if f.itemID and not e.knownItems[f.itemID] then return false end
    if f.spellID and not e.knownSpells[f.spellID] then return false end
    if f.skillLineIDs or f.minLevel then
        -- Any of the asked professions (all of them when none is asked) at the minimum level.
        local ok = false
        for id, p in pairs(e.professions) do
            if (not f.skillLineIDs or f.skillLineIDs[id]) and (p.level or 0) >= (f.minLevel or 0) then ok = true end
        end
        if not ok then return false end
    end
    return true
end

-- Entries that know an item (kind "item") or a recipe (kind "spell"): list of { key, entry }.
function DirectoryRepository:CraftersOf(kind, id)
    local filter = kind == "item" and { itemID = id } or { spellID = id }
    return self:Query(filter)
end

-- filter: { skillLineIDs = set, minLevel, languages = set, zone, verifiedOnly, recentSeconds,
--          itemID, spellID }.
-- Returns a list of { key = , entry = }, most recently seen first.
function DirectoryRepository:Query(filter)
    local now = self.clock()
    local out = {}
    for key, e in pairs(self.store) do
        if Matches(e, filter or {}, now) then out[#out + 1] = { key = key, entry = e } end
    end
    table.sort(out, function(a, b)
        if (a.entry.lastSeen or 0) ~= (b.entry.lastSeen or 0) then
            return (a.entry.lastSeen or 0) > (b.entry.lastSeen or 0)
        end
        return a.key < b.key
    end)
    return out
end

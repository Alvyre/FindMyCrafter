-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- RequesterService: "who can make this?". Sends the query on the channel, shows at once
-- the crafters the directory already knows for it, then adds each whispered reply.
-- Results are published as QUERY_RESULTS_UPDATED (Observer).

local ADDON, NS = ...

local RequesterService = NS.Class()
NS.RequesterService = RequesterService

local COOLDOWN = 5
local MAX_QUERY_ID = 36 ^ 4 - 1
local MAX_RECIPES_PER_RESULT = 20

-- deps: { bus, codec, broadcaster, directory, identity, clock }
function RequesterService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.clock = self.clock or GetTime
    self.lastAsk = -COOLDOWN
    self.current = nil
end

-- Seconds before the next query is allowed (0 = now).
function RequesterService:Cooldown()
    return math.max(0, COOLDOWN - (self.clock() - self.lastAsk))
end

function RequesterService:Current()
    return self.current
end

-- query: { kind = "item"|"spell"|"text", value = }. Returns true if sent.
function RequesterService:Ask(query)
    if not query or self:Cooldown() > 0 then return false end
    if query.kind == "text" and #query.value < 3 then return false end
    self.lastAsk = self.clock()
    self.current = { queryId = math.random(1, MAX_QUERY_ID), query = query, results = {} }
    self:AddKnownCrafters()
    self.bus:Publish(NS.Events.QUERY_STARTED, query)
    local texts = self.codec:Encode({ type = "Q", queryId = self.current.queryId, kind = query.kind, value = query.value,
        faction = self.identity:MyFaction() })
    self.broadcaster:Broadcast(texts, NS.SendQueue.HIGH, function(e) return self:KnowsAsked(e) end)
    self:PublishResults()
    return true
end

-- Does a directory entry already link this crafter to the current query?
function RequesterService:KnowsAsked(e)
    local q = self.current and self.current.query
    if not q then return false end
    if q.kind == "item" then return e.knownItems[q.value] ~= nil end
    if q.kind == "spell" then return e.knownSpells[q.value] ~= nil end
    return false
end

-- Crafters the directory already links to this item or recipe (any source).
function RequesterService:AddKnownCrafters()
    local q = self.current.query
    local filter
    if q.kind == "item" then filter = { itemID = q.value } elseif q.kind == "spell" then filter = { spellID = q.value } end
    if not filter then return end
    for _, row in ipairs(self.directory:Query(filter)) do
        local e = row.entry
        local skillLineID = q.kind == "item" and e.knownItems[q.value] or e.knownSpells[q.value]
        local p = e.professions[skillLineID]
        self.current.results[row.key] = {
            key = row.key, name = e.name, classFile = e.classFile, languages = e.languages,
            source = e.source, skillLineID = skillLineID ~= 0 and skillLineID or nil,
            level = p and p.level, recipes = {}, answered = false, lastSeen = e.lastSeen,
            tradeLinks = e.tradeLinks,
            -- Profession unknown (UsedIn profiles list recipes without it): the row shows
            -- all the crafter's professions, so their links can still be opened.
            professions = skillLineID == 0 and e.professions or nil,
        }
    end
end

function RequesterService:OnReply(msg, context)
    local current = self.current
    if not current or msg.queryId ~= current.queryId then return end
    local result = current.results[context.sender] or { key = context.sender, recipes = {} }
    current.results[context.sender] = result
    result.name = context.name
    result.languages = msg.languages
    result.skillLineID = msg.skillLineID
    result.level = msg.level
    result.source = "addon"
    result.answered = true
    result.lastSeen = time()
    result.alt = msg.alt

    local knownSpells, knownItems = {}, {}
    for _, r in ipairs(msg.recipes) do
        if #result.recipes < MAX_RECIPES_PER_RESULT then result.recipes[#result.recipes + 1] = r end
        if r.cooldownMinutes then result.cooldownMinutes = math.min(result.cooldownMinutes or r.cooldownMinutes, r.cooldownMinutes) end
        knownSpells[r.recipeID] = msg.skillLineID
        if r.itemID > 0 then knownItems[r.itemID] = msg.skillLineID end
    end
    local entry = self.directory:Get(context.sender)
    result.classFile = entry and entry.classFile or result.classFile
    result.tradeLinks = entry and entry.tradeLinks or result.tradeLinks
    self.bus:Publish(NS.Events.CRAFTER_OBSERVED, {
        key = context.sender, name = context.name, source = "addon", languages = msg.languages, faction = msg.faction,
        professions = { [msg.skillLineID] = { level = msg.level } },
        knownSpells = knownSpells, knownItems = knownItems,
    })
    self:PublishResults()
end

-- Reagents of the recipe a crafter answered with (G message, after their reply).
function RequesterService:OnReagents(msg, context)
    local current = self.current
    if not current or msg.queryId ~= current.queryId then return end
    local result = current.results[context.sender]
    if not result then return end
    result.reagents = msg.reagents
    self:PublishResults()
end

-- Results as a list: crafters who answered first, then by level, then by name.
function RequesterService:Results()
    local list = {}
    if not self.current then return list end
    for _, r in pairs(self.current.results) do list[#list + 1] = r end
    table.sort(list, function(a, b)
        if a.answered ~= b.answered then return a.answered end
        if (a.level or 0) ~= (b.level or 0) then return (a.level or 0) > (b.level or 0) end
        return (a.name or "") < (b.name or "")
    end)
    return list
end

function RequesterService:PublishResults()
    self.bus:Publish(NS.Events.QUERY_RESULTS_UPDATED, self.current.query, self:Results())
end

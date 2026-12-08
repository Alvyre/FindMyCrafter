-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ResponderService: answers a query when we can craft what is asked. Each query goes
-- through a chain of checks (Chain of responsibility): available, not already answered,
-- under the reply rate limit, then a recipe search. The reply is whispered after a random
-- delay, so a hundred crafters don't answer in the same second.

local ADDON, NS = ...

local ResponderService = NS.Class()
NS.ResponderService = ResponderService

local MAX_REPLIES_PER_MINUTE = 6
local MAX_TEXT_RESULTS = 10
local SEEN_TTL = 300
local DELAY_MIN, DELAY_MAX = 0.5, 3

-- deps: { policy, characters, settings, codec, queue, clock }
function ResponderService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.clock = self.clock or GetTime
    self.seen = {}          -- "queryId:sender" -> time
    self.replies = {}       -- times of recent replies
    self.checks = {
        function(_, _) return self.policy:IsAvailable() end,
        function(msg, context) return self:FirstTime(msg, context) end,
        function(_, _) return self:UnderRateLimit() end,
    }
end

function ResponderService:FirstTime(msg, context)
    local now = self.clock()
    for key, t in pairs(self.seen) do
        if now - t > SEEN_TTL then self.seen[key] = nil end
    end
    local key = string.format("%d:%s", msg.queryId, context.sender)
    if self.seen[key] then return false end
    self.seen[key] = now
    return true
end

function ResponderService:UnderRateLimit()
    local now, recent = self.clock(), {}
    for _, t in ipairs(self.replies) do
        if now - t < 60 then recent[#recent + 1] = t end
    end
    self.replies = recent
    return #recent < MAX_REPLIES_PER_MINUTE
end

-- Matching recipes grouped by profession: { [skillLineID] = { recipes } }.
function ResponderService:Matches(msg)
    local found = self.characters:FindRecipes(msg, function(id) return self.policy:IsShared(id) end)
    if msg.kind == "text" then
        while #found > MAX_TEXT_RESULTS do table.remove(found) end
    end
    local groups = {}
    for _, r in ipairs(found) do
        groups[r.skillLineID] = groups[r.skillLineID] or {}
        table.insert(groups[r.skillLineID], r)
    end
    return groups
end

-- Builds the reply strings for a query, or nil when we have nothing to offer.
function ResponderService:BuildReplies(msg)
    local groups = self:Matches(msg)
    if next(groups) == nil then return nil end
    local professions = self.characters:Professions()
    local texts = {}
    for skillLineID, recipes in pairs(groups) do
        local p = professions[skillLineID]
        local encoded = self.codec:Encode({ type = "R", queryId = msg.queryId, languages = self.settings:Get("languages"),
            skillLineID = skillLineID, level = p and p.level or 0, recipes = recipes })
        for _, text in ipairs(encoded) do texts[#texts + 1] = text end
    end
    return texts
end

function ResponderService:OnQuery(msg, context)
    for _, check in ipairs(self.checks) do
        if not check(msg, context) then return end
    end
    local texts = self:BuildReplies(msg)
    if not texts then return end
    self.replies[#self.replies + 1] = self.clock()
    local delay = DELAY_MIN + math.random() * (DELAY_MAX - DELAY_MIN)
    C_Timer.After(delay, function()
        self.queue:PushAll(texts, "WHISPER", context.rawSender, NS.SendQueue.HIGH)
    end)
end

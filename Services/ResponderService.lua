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

-- deps: { policy, characters, settings, identity, codec, queue, clock }
function ResponderService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.clock = self.clock or GetTime
    self.seen = {}          -- "queryId:sender" -> time
    self.replies = {}       -- times of recent replies
    -- Chain of responsibility: every check must pass.
    self.checks = {
        function(_, _) return self.policy:CanAnswer() end,
        function(_, context) return self.policy:SharesWith(context) end,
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

-- Matching recipes grouped by character and profession: list of
-- { owner, skillLineID, recipes }. Other characters only with "answer for my alts".
function ResponderService:Matches(msg)
    local isShared = function(id) return self.policy:IsShared(id) end
    local found
    if self.settings:Get("answerForAlts") then
        found = self.characters:FindRecipesAll(msg, isShared)
    else
        found = self.characters:FindRecipes(msg, isShared)
    end
    if msg.kind == "text" then
        while #found > MAX_TEXT_RESULTS do table.remove(found) end
    end
    local groups, order = {}, {}
    for _, r in ipairs(found) do
        local id = string.format("%s:%d", r.owner, r.skillLineID)
        if not groups[id] then
            groups[id] = { owner = r.owner, skillLineID = r.skillLineID, recipes = {} }
            order[#order + 1] = groups[id]
        end
        table.insert(groups[id].recipes, r)
    end
    return order
end

-- Minutes left on a recipe cooldown (0 = ready), nil for a recipe without cooldown.
local function CooldownMinutes(r)
    if not r.hasCooldown then return nil end
    local left = (r.cooldownEnd or 0) - time()
    return left > 0 and math.ceil(left / 60) or 0
end

-- Builds the reply strings for a query, or nil when we have nothing to offer.
-- Item and recipe queries also get the reagents of the first matching recipe.
function ResponderService:BuildReplies(msg)
    local groups = self:Matches(msg)
    if #groups == 0 then return nil end
    local me = self.identity:MyKey()
    local texts, reagentsSent = {}, false
    local function add(list) for _, text in ipairs(list) do texts[#texts + 1] = text end end
    for _, g in ipairs(groups) do
        local p = self.characters:ProfessionsOf(g.owner)[g.skillLineID]
        local recipes = {}
        for i, r in ipairs(g.recipes) do
            recipes[i] = { recipeID = r.recipeID, itemID = r.itemID, cooldownMinutes = CooldownMinutes(r) }
        end
        add(self.codec:Encode({ type = "R", queryId = msg.queryId, languages = self.settings:Get("languages"),
            skillLineID = g.skillLineID, level = p and p.level or 0, faction = self.identity:MyFaction(),
            alt = g.owner ~= me and self.characters:NameOf(g.owner) or nil, recipes = recipes }))
        local first = g.recipes[1]
        if msg.kind ~= "text" and not reagentsSent and first.reagents then
            reagentsSent = true
            add(self.codec:Encode({ type = "G", queryId = msg.queryId, recipeID = first.recipeID, reagents = first.reagents }))
        end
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

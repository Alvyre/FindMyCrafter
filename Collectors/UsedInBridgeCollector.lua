-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- UsedInBridgeCollector: crafters known through the UsedIn addon (same author). Reads
-- the profiles UsedIn saved (UsedInDB.remote) and listens to the profiles UsedIn users
-- send to their guild and friends (prefix "UsedIn"). Never sends anything on that prefix.
--
-- UsedIn protocol (see its Comm.lua): fields separated by ";", numbers in base 36.
--   H;seq;1;class;faction;profs(id:rank,...);Name-Realm   profile start
--   R;seq;recipeID,...                                    learned recipes
--   L;seq;skillLine;trade:guid:spell:skill;Label          profession link (UsedIn 0.3.9+)
--   E;seq                                                 profile end
-- UsedInDB.remote[key] = { name, fullName, class, profs = { [id] = rank },
--   learned = { ["prof:itemID"] = true or ["s:spellID"] = true },
--   links = { [skillLine] = { d = "trade:...", l = "Label" } } (0.3.9+), time }

local ADDON, NS = ...
local Base36 = NS.Base36

local UsedInBridgeCollector = NS.Class(NS.Collector)
NS.UsedInBridgeCollector = UsedInBridgeCollector

local PREFIX = "UsedIn"
local PROTOCOL = "1"
local MAX_AGE = 30 * 86400
local MAX_PENDING = 50

function UsedInBridgeCollector:Init(bus, identity, catalog, transport)
    self:Setup(bus, "usedIn", "collectUsedIn")
    self.identity = identity
    self.catalog = catalog
    self.pending = {}
    self.savedRead = false
    self.live = {}   -- key -> { name, profs, links } of profiles received this session
    transport:Subscribe(PREFIX, function(text, chatType, sender) self:OnMessage(text, chatType, sender) end)
end

function UsedInBridgeCollector:OnEnable()
    if not self.savedRead then
        self.savedRead = true
        self:ReadSaved()
    end
end

-- "171:13446" -> item 13446 of profession 171; "s:17556" -> recipe 17556.
local function AddLearned(key, knownItems, knownSpells)
    local prof, item = key:match("^(%d+):(%d+)$")
    if prof then
        knownItems[tonumber(item)] = tonumber(prof)
        return
    end
    local spell = key:match("^s:(%d+)$")
    if spell then knownSpells[tonumber(spell)] = 0 end
end

function UsedInBridgeCollector:ProfessionsFrom(profs)
    local out = {}
    for id, rank in pairs(profs or {}) do
        local base = self.catalog:BaseId(tonumber(id))
        if base then out[base] = { level = tonumber(rank) or 0 } end
    end
    return out
end

-- { [skillLine] = { d = data, l = label } } -> { [base id] = clickable link }, or nil.
function UsedInBridgeCollector:LinksFrom(links)
    local out
    for id, link in pairs(type(links) == "table" and links or {}) do
        local base = self.catalog:BaseId(tonumber(id))
        local clean = base and type(link) == "table" and type(link.l) == "string"
            and NS.LinkParser.TradeLink(link.d, string.format("[%s]", link.l))
        if clean then
            out = out or {}
            out[base] = clean
        end
    end
    return out
end

function UsedInBridgeCollector:ReadSaved()
    local remote = type(UsedInDB) == "table" and type(UsedInDB.remote) == "table" and UsedInDB.remote
    if not remote then return end
    local now = time()
    for k, p in pairs(remote) do
        if type(p) == "table" and now - (tonumber(p.time) or 0) <= MAX_AGE then
            local key, name = self.identity:Normalize(p.fullName or k)
            name = self.identity:CleanName(p.name or name)
            if key and name then
                local knownItems, knownSpells = {}, {}
                for learnedKey in pairs(p.learned or {}) do AddLearned(tostring(learnedKey), knownItems, knownSpells) end
                self:Observe({
                    key = key, name = name, classFile = self.identity:CleanClass(p.class),
                    professions = self:ProfessionsFrom(p.profs), knownItems = knownItems, knownSpells = knownSpells,
                    tradeLinks = self:LinksFrom(p.links), seenAt = tonumber(p.time),
                })
            end
        end
    end
end

function UsedInBridgeCollector:OnMessage(text, chatType, sender)
    if not self.enabled or (chatType ~= "GUILD" and chatType ~= "WHISPER") then return end
    if self.identity:IsMe(sender) then return end
    local f = NS.MessageCodec.Split(text, ";")
    local kind, seq = f[1], f[2]
    if kind == "H" and f[3] == PROTOCOL then
        local count = 0
        for _ in pairs(self.pending) do count = count + 1 end
        if count >= MAX_PENDING then return end
        local profs = {}
        for pair in string.gmatch(f[6] or "", "[^,]+") do
            local id, rank = pair:match("^(%w+):(%w+)$")
            id, rank = Base36.Decode(id), Base36.Decode(rank)
            if id and rank and rank <= 1000 then profs[id] = rank end
        end
        self.pending[sender] = { seq = seq, class = f[4], profs = profs, spells = {}, nSpells = 0, links = {} }
    elseif kind == "R" then
        local p = self.pending[sender]
        if not p or p.seq ~= seq then return end
        for piece in string.gmatch(f[3] or "", "[^,]+") do
            local id = Base36.Decode(piece)
            if id and id > 0 and p.nSpells < 400 then
                p.spells[id] = 0
                p.nSpells = p.nSpells + 1
            end
        end
    elseif kind == "L" then
        local p = self.pending[sender]
        local id = Base36.Decode(f[3] or "")
        local data, label = f[4], NS.MessageCodec.CleanText(f[5], 40)
        if not p or p.seq ~= seq or not id or type(data) ~= "string" or #data > 120
            or not data:match("^trade:[%w%-:]+$") or label == "" then return end
        p.links[id] = { d = data, l = label }
    elseif kind == "E" then
        local p = self.pending[sender]
        if not p or p.seq ~= seq then return end
        self.pending[sender] = nil
        local key, name = self.identity:Normalize(sender)
        name = self.identity:CleanName(name)
        if not key or not name then return end
        self.live[key] = { name = name, profs = p.profs, links = p.links }
        self:Observe({
            key = key, name = name, classFile = self.identity:CleanClass(p.class),
            professions = self:ProfessionsFrom(p.profs), knownSpells = p.spells,
            tradeLinks = self:LinksFrom(p.links),
        })
    end
end

-- Link state of each UsedIn profile, saved or received this session, sorted by name:
-- { name, professions = count, links = { skillLine ids }, age = seconds or nil (live) }.
function UsedInBridgeCollector:LinkReport()
    local byKey = {}
    local remote = type(UsedInDB) == "table" and type(UsedInDB.remote) == "table" and UsedInDB.remote or {}
    local now = time()
    for k, p in pairs(remote) do
        if type(p) == "table" then
            byKey[k] = { name = tostring(p.name or k), profs = p.profs, links = p.links, age = now - (tonumber(p.time) or now) }
        end
    end
    for k, p in pairs(self.live) do byKey[k] = p end
    local out = {}
    for _, p in pairs(byKey) do
        local professions, links = 0, {}
        for _ in pairs(type(p.profs) == "table" and p.profs or {}) do professions = professions + 1 end
        for id in pairs(type(p.links) == "table" and p.links or {}) do
            local base = self.catalog:BaseId(tonumber(id))
            if base then links[#links + 1] = base end
        end
        table.sort(links)
        out[#out + 1] = { name = p.name, professions = professions, links = links, age = p.age }
    end
    table.sort(out, function(a, b) return a.name < b.name end)
    return out
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- MessageCodec: turns protocol messages into addon message strings and back.
-- One schema per message type (Strategy), kept in a registry. A message is
--   TYPE;VERSION;header fields...;item,item,...
-- Fields are separated by ";", list items by ",", numbers are in base 36 (as in UsedIn).
-- A message with a long item list is split in several strings of at most 250 bytes, each
-- one repeating the header, so every string can be decoded on its own.
--
--   A;1;langs;zone;class;faction;note;prof:level:max,...   announce             (broadcast)
--   Q;1;queryId;kind;value;faction                         query, kind i|s|t    (broadcast)
--   R;1;queryId;langs;prof:level;faction;alt;recipe:item[:cd],...  reply        (WHISPER)
--   G;1;queryId;recipe;item:count,...                      reagents of a reply  (WHISPER)
--   N;1;name,...                                           known addon users    (WHISPER)
--   S;1;target:reason:day,...                              thief reports        (broadcast)
--   U;1;target                                             report withdrawn     (broadcast)
--   D;1;code                                               reported player's answer (broadcast)
--   B;1                                                    bye: unavailable     (broadcast)
--   P;1;nonce                                              echo probe           (CHANNEL, to ourselves)
--   L;1;skillLineID;trade:guid:spell:skill;label           our profession link (broadcast)
--   C;1;recipe:item:minutes,...                            recipe cooldowns, 0 = ready (broadcast)
--   T;1;zone;faction;name:class:prof.prof:item.item[:lang],...  Trade ads relayed (broadcast)
--   K;1;zone;faction;name;class;lang;skillLineID;trade:...;label  profession link seen in chat (broadcast)
-- faction: A, H or N (unknown).
-- Without channel delivery, A, Q and B travel by whisper and guild instead (Broadcaster).

local ADDON, NS = ...
local Base36 = NS.Base36

local PROTOCOL = "1"
local MAX_BYTES = 250       -- the game allows 255
local MAX_ZONE = 40
local MAX_TEXT = 60
local MAX_LEVEL = 1000
local MAX_NOTE = 40

local MessageCodec = NS.Class()
NS.MessageCodec = MessageCodec
MessageCodec.PROTOCOL = PROTOCOL
MessageCodec.MAX_BYTES = MAX_BYTES

-- Helpers ---------------------------------------------------------------------------

-- Split "a;b;;c" into { "a", "b", "", "c" }.
local function Split(text, sep)
    local parts, start = {}, 1
    while true do
        local i = string.find(text, sep, start, true)
        if not i then
            parts[#parts + 1] = string.sub(text, start)
            return parts
        end
        parts[#parts + 1] = string.sub(text, start, i - 1)
        start = i + 1
    end
end
MessageCodec.Split = Split

local function Items(field)
    local out = {}
    for piece in string.gmatch(field or "", "[^,]+") do out[#out + 1] = piece end
    return out
end

-- Cuts a UTF-8 string to at most maxBytes without leaving half a character.
local function TruncateUtf8(s, maxBytes)
    if #s <= maxBytes then return s end
    s = s:sub(1, maxBytes)
    local i = #s
    while i > 0 do
        local b = s:byte(i)
        if b < 0x80 then return s end              -- plain ASCII: complete
        if b >= 0xC0 then return s:sub(1, i - 1) end -- lead byte whose tail was cut
        i = i - 1                                    -- continuation byte: look back
    end
    return ""
end
MessageCodec.TruncateUtf8 = TruncateUtf8

-- Free text sent by a player: no separators, escape codes or control characters.
local function CleanText(s, maxBytes)
    if type(s) ~= "string" or NS.IsSecret(s) then return "" end
    -- Escape codes go first, or their letters would stay ("|cffff0000red" -> "red").
    s = s:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):gsub("|T.-|t", "")
    s = s:gsub("[%c;,:|]", " "):gsub("%s+", " "):gsub("^%s+", ""):gsub("%s+$", "")
    return TruncateUtf8(s, maxBytes)
end
MessageCodec.CleanText = CleanText

local function EncodeLanguages(list)
    local out = {}
    for _, code in ipairs(list or {}) do
        if type(code) == "string" and code:match("^%l%l%u%u$") then out[#out + 1] = code end
    end
    return table.concat(out, ",")
end

local function DecodeLanguages(field)
    local out = {}
    for _, code in ipairs(Items(field)) do
        if code:match("^%l%l%u%u$") and #out < 11 then out[#out + 1] = code end
    end
    return out
end

local function ValidLevel(n)
    return n ~= nil and n <= MAX_LEVEL
end

-- Schemas: encode(msg) -> header fields, item list (or nil); decode(fields, items) -> msg.
local SCHEMAS = {}

local function Faction(field)
    return (field == "A" or field == "H") and field or "N"
end

local function CleanName(name)
    if type(name) ~= "string" or #name < 2 or #name > 48 or name:find("[%c|;,/:]") then return nil end
    return name
end
MessageCodec.CleanName = CleanName

SCHEMAS.A = {
    encode = function(msg)
        local items, ids = {}, {}
        for id in pairs(msg.professions or {}) do ids[#ids + 1] = id end
        table.sort(ids)
        for _, id in ipairs(ids) do
            local p = msg.professions[id]
            items[#items + 1] = string.format("%s:%s:%s", Base36.Encode(id), Base36.Encode(p.level), Base36.Encode(p.maxLevel or p.level))
        end
        local class = type(msg.classFile) == "string" and msg.classFile:match("^%u+$") or ""
        return { EncodeLanguages(msg.languages), CleanText(msg.zone, MAX_ZONE), class, Faction(msg.faction),
            CleanText(msg.note, MAX_NOTE) }, items
    end,
    decode = function(fields, items)
        local professions = {}
        for _, item in ipairs(items) do
            local id, level, maxLevel = item:match("^(%w+):(%w+):(%w+)$")
            id, level, maxLevel = Base36.Decode(id), Base36.Decode(level), Base36.Decode(maxLevel)
            if id and ValidLevel(level) and ValidLevel(maxLevel) then
                professions[id] = { level = level, maxLevel = maxLevel }
            end
        end
        local class = fields[3] and #fields[3] <= 20 and fields[3]:match("^%u+$") or nil
        return { languages = DecodeLanguages(fields[1]), zone = CleanText(fields[2], MAX_ZONE),
            classFile = class, faction = Faction(fields[4]), note = CleanText(fields[5], MAX_NOTE),
            professions = professions }
    end,
}

local QUERY_KINDS = { i = "item", s = "spell", t = "text" }
local QUERY_CODES = { item = "i", spell = "s", text = "t" }

SCHEMAS.Q = {
    encode = function(msg)
        local value = msg.kind == "text" and CleanText(msg.value, MAX_TEXT) or Base36.Encode(msg.value)
        return { Base36.Encode(msg.queryId), QUERY_CODES[msg.kind], value, Faction(msg.faction) }, nil
    end,
    decode = function(fields)
        local queryId, kind = Base36.Decode(fields[1]), QUERY_KINDS[fields[2] or ""]
        if not queryId or not kind then return nil end
        local value
        if kind == "text" then
            value = CleanText(fields[3], MAX_TEXT)
            if #value < 3 then return nil end
        else
            value = Base36.Decode(fields[3])
            if not value then return nil end
        end
        return { queryId = queryId, kind = kind, value = value, faction = Faction(fields[4]) }
    end,
}

-- Reply items: recipe:item, or recipe:item:minutes for a recipe with a cooldown
-- (minutes left, 0 = ready).
SCHEMAS.R = {
    encode = function(msg)
        local items = {}
        for _, r in ipairs(msg.recipes or {}) do
            local item = string.format("%s:%s", Base36.Encode(r.recipeID), Base36.Encode(r.itemID or 0))
            if r.cooldownMinutes then item = string.format("%s:%s", item, Base36.Encode(r.cooldownMinutes)) end
            items[#items + 1] = item
        end
        local profession = string.format("%s:%s", Base36.Encode(msg.skillLineID), Base36.Encode(msg.level or 0))
        return { Base36.Encode(msg.queryId), EncodeLanguages(msg.languages), profession, Faction(msg.faction),
            CleanName(msg.alt) or "" }, items
    end,
    decode = function(fields, items)
        local queryId = Base36.Decode(fields[1])
        local skill, level = (fields[3] or ""):match("^(%w+):(%w+)$")
        skill, level = Base36.Decode(skill), Base36.Decode(level)
        if not queryId or not skill or not ValidLevel(level) then return nil end
        local recipes = {}
        for _, item in ipairs(items) do
            local recipeID, itemID, minutes = item:match("^(%w+):(%w+):?(%w*)$")
            recipeID, itemID = Base36.Decode(recipeID), Base36.Decode(itemID)
            if recipeID and recipeID > 0 and itemID then
                recipes[#recipes + 1] = { recipeID = recipeID, itemID = itemID,
                    cooldownMinutes = minutes ~= "" and Base36.Decode(minutes) or nil }
            end
        end
        return { queryId = queryId, languages = DecodeLanguages(fields[2]), skillLineID = skill, level = level,
            faction = Faction(fields[4]), alt = CleanName(fields[5]), recipes = recipes }
    end,
}

-- Reagents of one recipe of a reply: item:count,...
SCHEMAS.G = {
    encode = function(msg)
        local items = {}
        for _, r in ipairs(msg.reagents or {}) do
            items[#items + 1] = string.format("%s:%s", Base36.Encode(r.itemID), Base36.Encode(r.count or 1))
        end
        return { Base36.Encode(msg.queryId), Base36.Encode(msg.recipeID) }, items
    end,
    decode = function(fields, items)
        local queryId, recipeID = Base36.Decode(fields[1]), Base36.Decode(fields[2])
        if not queryId or not recipeID then return nil end
        local reagents = {}
        for _, item in ipairs(items) do
            local itemID, count = item:match("^(%w+):(%w+)$")
            itemID, count = Base36.Decode(itemID), Base36.Decode(count)
            if itemID and itemID > 0 and count and count <= 1000 and #reagents < 8 then
                reagents[#reagents + 1] = { itemID = itemID, count = count }
            end
        end
        return { queryId = queryId, recipeID = recipeID, reagents = reagents }
    end,
}

-- Peers: names of other FindMyCrafter users the sender knows.
SCHEMAS.N = {
    encode = function(msg)
        local items = {}
        for _, name in ipairs(msg.names or {}) do items[#items + 1] = CleanName(name) end
        return {}, items
    end,
    decode = function(_, items)
        local names = {}
        for _, item in ipairs(items) do
            local name = CleanName(item)
            if name and #names < 30 then names[#names + 1] = name end
        end
        return { names = names }
    end,
}

-- Thief reports by their author: target:reason:day,... (day = days since the epoch).
local REASONS = { [1] = true, [2] = true, [3] = true }
SCHEMAS.S = {
    encode = function(msg)
        local items = {}
        for _, r in ipairs(msg.reports or {}) do
            local target = CleanName(r.target)
            if target and REASONS[r.reason] then
                items[#items + 1] = string.format("%s:%d:%s", target, r.reason, Base36.Encode(r.day))
            end
        end
        return {}, items
    end,
    decode = function(_, items)
        local reports = {}
        for _, item in ipairs(items) do
            local target, reason, day = item:match("^([^:]+):(%d):(%w+)$")
            target, reason, day = CleanName(target), tonumber(reason), Base36.Decode(day)
            if target and REASONS[reason] and day and #reports < 10 then
                reports[#reports + 1] = { target = target, reason = reason, day = day }
            end
        end
        return { reports = reports }
    end,
}

-- Report withdrawn by its author.
SCHEMAS.U = {
    encode = function(msg) return { CleanName(msg.target) or "" }, nil end,
    decode = function(fields)
        local target = CleanName(fields[1])
        return target and { target = target } or nil
    end,
}

-- Answer of a reported player: 1 = contested, 2 = settled.
SCHEMAS.D = {
    encode = function(msg) return { tostring(msg.code) }, nil end,
    decode = function(fields)
        local code = tonumber(fields[1])
        return (code == 1 or code == 2) and { code = code } or nil
    end,
}

SCHEMAS.P = {
    encode = function(msg) return { Base36.Encode(msg.nonce) }, nil end,
    decode = function(fields)
        local nonce = Base36.Decode(fields[1])
        return nonce and { nonce = nonce } or nil
    end,
}

-- Profession link of the sender: data ("trade:...") and label ("Enchanting", no brackets).
SCHEMAS.L = {
    encode = function(msg)
        return { Base36.Encode(msg.skillLineID), msg.data, CleanText(msg.label, 40) }, nil
    end,
    decode = function(fields)
        local skillLineID = Base36.Decode(fields[1])
        local data = fields[2]
        local label = CleanText(fields[3], 40)
        if not skillLineID or type(data) ~= "string" or #data > 120 or not data:match("^trade:[%w%-:]+$") or label == "" then
            return nil
        end
        return { skillLineID = skillLineID, data = data, label = label }
    end,
}

-- Cooldowns of the sender's recipes that have one: minutes left, 0 = ready.
local MAX_COOLDOWNS = 8
local MAX_MINUTES = 60 * 24 * 7
SCHEMAS.C = {
    encode = function(msg)
        local items = {}
        for _, c in ipairs(msg.cooldowns or {}) do
            if #items < MAX_COOLDOWNS then
                items[#items + 1] = string.format("%s:%s:%s", Base36.Encode(c.recipeID), Base36.Encode(c.itemID or 0), Base36.Encode(c.minutes))
            end
        end
        return {}, items
    end,
    decode = function(_, items)
        local cooldowns = {}
        for _, item in ipairs(items) do
            local recipeID, itemID, minutes = item:match("^(%w+):(%w+):(%w+)$")
            recipeID, itemID, minutes = Base36.Decode(recipeID), Base36.Decode(itemID), Base36.Decode(minutes)
            if recipeID and recipeID > 0 and itemID and minutes and minutes <= MAX_MINUTES and #cooldowns < MAX_COOLDOWNS then
                cooldowns[#cooldowns + 1] = { recipeID = recipeID, itemID = itemID, minutes = minutes }
            end
        end
        return { cooldowns = cooldowns }
    end,
}

-- Crafter ads seen in Trade or General, relayed for players far from a city. The
-- receiver keeps them unverified. Up to 4 professions and 4 items per crafter.
local MAX_RELAYED = 8
local function DotList(ids, max)
    local out = {}
    for _, id in ipairs(ids or {}) do
        if #out < max then out[#out + 1] = Base36.Encode(id) end
    end
    return table.concat(out, ".")
end
local function DotDecode(field, max)
    local out = {}
    for piece in string.gmatch(field or "", "[^.]+") do
        local id = Base36.Decode(piece)
        if id and id > 0 and #out < max then out[#out + 1] = id end
    end
    return out
end
SCHEMAS.T = {
    encode = function(msg)
        local items = {}
        for _, c in ipairs(msg.crafters or {}) do
            local name = CleanName(c.name)
            local class = type(c.classFile) == "string" and c.classFile:match("^%u+$") or ""
            if name and #items < MAX_RELAYED then
                local item = string.format("%s:%s:%s:%s", name, class, DotList(c.professions, 4), DotList(c.items, 4))
                if type(c.language) == "string" and c.language:match("^%l%l%u%u$") then
                    item = string.format("%s:%s", item, c.language)
                end
                items[#items + 1] = item
            end
        end
        return { CleanText(msg.zone, MAX_ZONE), Faction(msg.faction) }, items
    end,
    decode = function(fields, items)
        local crafters = {}
        for _, item in ipairs(items) do
            local name, class, profs, ids, language = item:match("^([^:]+):(%u*):([%w.]*):([%w.]*):?(%a*)$")
            name = CleanName(name)
            if name and #crafters < MAX_RELAYED and #class <= 20 then
                local c = { name = name, classFile = class ~= "" and class or nil,
                    professions = DotDecode(profs, 4), items = DotDecode(ids, 4),
                    language = language:match("^%l%l%u%u$") }
                if #c.professions > 0 or #c.items > 0 then crafters[#crafters + 1] = c end
            end
        end
        if #crafters == 0 then return nil end
        return { zone = CleanText(fields[1], MAX_ZONE), faction = Faction(fields[2]), crafters = crafters }
    end,
}

-- A crafter's profession link that one of our users saw in chat, passed on at once.
SCHEMAS.K = {
    encode = function(msg)
        local class = type(msg.classFile) == "string" and msg.classFile:match("^%u+$") or ""
        local language = type(msg.language) == "string" and msg.language:match("^%l%l%u%u$") or ""
        return { CleanText(msg.zone, MAX_ZONE), Faction(msg.faction), CleanName(msg.name) or "", class, language,
            Base36.Encode(msg.skillLineID), msg.data, CleanText(msg.label, 40) }, nil
    end,
    decode = function(fields)
        local name = CleanName(fields[3])
        local class = fields[4] or ""
        local skillLineID = Base36.Decode(fields[6])
        local data = fields[7]
        local label = CleanText(fields[8], 40)
        if not name or not skillLineID or #class > 20 or not class:match("^%u*$") or type(data) ~= "string"
            or #data > 120 or not data:match("^trade:[%w%-:]+$") or label == "" then
            return nil
        end
        return { zone = CleanText(fields[1], MAX_ZONE), faction = Faction(fields[2]), name = name,
            classFile = class ~= "" and class or nil, language = (fields[5] or ""):match("^%l%l%u%u$"),
            skillLineID = skillLineID, data = data, label = label }
    end,
}

SCHEMAS.B = {
    encode = function() return {}, nil end,
    decode = function() return {} end,
}

-- Number of header fields per type (the item list, when there is one, comes after).
local HEADER_SIZE = { A = 5, Q = 4, R = 5, G = 2, N = 0, S = 0, U = 1, D = 1, B = 0, P = 1, T = 2, C = 0, L = 3, K = 8 }
local HAS_ITEMS = { A = true, R = true, G = true, N = true, S = true, T = true, C = true }

-- Encoding --------------------------------------------------------------------------

-- Returns the list of strings to send for msg ({ type = "A", ... }).
function MessageCodec:Encode(msg)
    local schema = SCHEMAS[msg.type]
    assert(schema, string.format("unknown message type %s", tostring(msg.type)))
    local header, items = schema.encode(msg)
    local prefix = table.concat({ msg.type, PROTOCOL, unpack(header) }, ";")
    if not HAS_ITEMS[msg.type] then return { prefix } end

    local out, line = {}, ""
    for _, item in ipairs(items) do
        if line ~= "" and #prefix + 1 + #line + 1 + #item > MAX_BYTES then
            out[#out + 1] = string.format("%s;%s", prefix, line)
            line = ""
        end
        line = line == "" and item or string.format("%s,%s", line, item)
    end
    out[#out + 1] = string.format("%s;%s", prefix, line)
    return out
end

-- Returns the decoded message ({ type = , ... }) or nil for anything malformed, unknown
-- or from another protocol version.
function MessageCodec:Decode(text)
    if type(text) ~= "string" or #text > 255 then return nil end
    local fields = Split(text, ";")
    local kind, version = fields[1], fields[2]
    local schema = SCHEMAS[kind]
    if not schema or version ~= PROTOCOL then return nil end
    local size = HEADER_SIZE[kind]
    local header = {}
    for i = 1, size do header[i] = fields[i + 2] end
    local items = HAS_ITEMS[kind] and Items(fields[size + 3]) or {}
    local msg = schema.decode(header, items)
    if msg then msg.type = kind end
    return msg
end

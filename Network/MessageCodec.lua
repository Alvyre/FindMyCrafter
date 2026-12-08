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
--   A;1;langs;zone;class;prof:level:max,...     announce          (CHANNEL)
--   Q;1;queryId;kind;value                      query, kind i|s|t (CHANNEL)
--   R;1;queryId;langs;prof:level;recipe:item,... reply            (WHISPER)
--   B;1                                         bye: unavailable  (CHANNEL)
--   P;1;nonce                                   echo probe        (CHANNEL, to ourselves)
-- Without channel delivery, A, Q and B travel by whisper and guild instead (Broadcaster).

local ADDON, NS = ...
local Base36 = NS.Base36

local PROTOCOL = "1"
local MAX_BYTES = 250       -- the game allows 255
local MAX_ZONE = 40
local MAX_TEXT = 60
local MAX_LEVEL = 1000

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
        return { EncodeLanguages(msg.languages), CleanText(msg.zone, MAX_ZONE), class }, items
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
            classFile = class, professions = professions }
    end,
}

local QUERY_KINDS = { i = "item", s = "spell", t = "text" }
local QUERY_CODES = { item = "i", spell = "s", text = "t" }

SCHEMAS.Q = {
    encode = function(msg)
        local value = msg.kind == "text" and CleanText(msg.value, MAX_TEXT) or Base36.Encode(msg.value)
        return { Base36.Encode(msg.queryId), QUERY_CODES[msg.kind], value }, nil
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
        return { queryId = queryId, kind = kind, value = value }
    end,
}

SCHEMAS.R = {
    encode = function(msg)
        local items = {}
        for _, r in ipairs(msg.recipes or {}) do
            items[#items + 1] = string.format("%s:%s", Base36.Encode(r.recipeID), Base36.Encode(r.itemID or 0))
        end
        local profession = string.format("%s:%s", Base36.Encode(msg.skillLineID), Base36.Encode(msg.level or 0))
        return { Base36.Encode(msg.queryId), EncodeLanguages(msg.languages), profession }, items
    end,
    decode = function(fields, items)
        local queryId = Base36.Decode(fields[1])
        local skill, level = (fields[3] or ""):match("^(%w+):(%w+)$")
        skill, level = Base36.Decode(skill), Base36.Decode(level)
        if not queryId or not skill or not ValidLevel(level) then return nil end
        local recipes = {}
        for _, item in ipairs(items) do
            local recipeID, itemID = item:match("^(%w+):(%w+)$")
            recipeID, itemID = Base36.Decode(recipeID), Base36.Decode(itemID)
            if recipeID and recipeID > 0 and itemID then
                recipes[#recipes + 1] = { recipeID = recipeID, itemID = itemID }
            end
        end
        return { queryId = queryId, languages = DecodeLanguages(fields[2]), skillLineID = skill, level = level, recipes = recipes }
    end,
}

SCHEMAS.P = {
    encode = function(msg) return { Base36.Encode(msg.nonce) }, nil end,
    decode = function(fields)
        local nonce = Base36.Decode(fields[1])
        return nonce and { nonce = nonce } or nil
    end,
}

SCHEMAS.B = {
    encode = function() return {}, nil end,
    decode = function() return {} end,
}

-- Number of header fields per type (the item list, when there is one, comes after).
local HEADER_SIZE = { A = 3, Q = 3, R = 3, B = 0, P = 1 }
local HAS_ITEMS = { A = true, R = true }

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

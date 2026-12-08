-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- LinkParser: reads the ids carried by chat links. Pure functions, no game state.
--   item link        |Hitem:13446:...|h[Major Healing Potion]|h
--   spell link       |Hspell:17556...|h[...]|h
--   enchant link     |Henchant:17556|h[...]|h  (older recipe links)
--   profession link  |Htrade:Player-GUID:spellID:skillLineID|h[Alchemy]|h

local ADDON, NS = ...

local LinkParser = NS.Class()
NS.LinkParser = LinkParser

local function Number(s)
    local n = tonumber(s)
    if n and n > 0 and n <= 10000000 and n == math.floor(n) then return n end
    return nil
end

-- What a search box text asks for: { kind = "item"|"spell", value = id } for the first
-- item, spell or enchant link, else { kind = "text", value = trimmed text }, else nil.
function LinkParser:ParseQuery(text)
    if type(text) ~= "string" or NS.IsSecret(text) then return nil end
    local item = Number(text:match("|Hitem:(%d+)"))
    if item then return { kind = "item", value = item } end
    local spell = Number(text:match("|Hspell:(%d+)") or text:match("|Henchant:(%d+)"))
    if spell then return { kind = "spell", value = spell } end
    local plain = text:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
    plain = plain:gsub("^%s+", ""):gsub("%s+$", "")
    if plain == "" then return nil end
    return { kind = "text", value = plain }
end

-- Every item id linked in a chat message.
function LinkParser:ItemIds(text)
    local ids = {}
    if type(text) ~= "string" or NS.IsSecret(text) then return ids end
    for id in text:gmatch("|Hitem:(%d+)") do
        local n = Number(id)
        if n then ids[#ids + 1] = n end
    end
    return ids
end

-- Every profession link in a chat message: list of { guid, spellID, skillLineID }.
function LinkParser:TradeLinks(text)
    local links = {}
    if type(text) ~= "string" or NS.IsSecret(text) then return links end
    for guid, spell, skill in text:gmatch("|Htrade:([^:|]+):(%d+):(%d+)") do
        links[#links + 1] = { guid = guid, spellID = Number(spell), skillLineID = Number(skill) }
    end
    return links
end

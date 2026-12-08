-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- LanguageGuesser: guesses the language of a crafter seen without the addon, from what
-- they wrote in chat. Two clues, in this order:
--   1. the text of a profession link ("[Enchantement]"): the game writes it in the
--      language of the writer's client;
--   2. common words of the message ("vos compos", "your mats", "eure mats").
-- Returns a locale code (enUS, frFR, deDE, esES) or nil when the clues disagree or miss.

local ADDON, NS = ...

local LanguageGuesser = NS.Class()
NS.LanguageGuesser = LanguageGuesser

-- Whole words, lower case. Only words one language uses: "craft" or "mats" say nothing.
local WORDS = {
    enUS = { "your", "can", "make", "tips", "anyone", "pst", "free", "cheap", "the", "and", "for", "with", "my", "any", "pm" },
    frFR = { "dispo", "vos", "tes", "compos", "pourboire", "je", "mp", "gratuit", "les", "des", "pour", "avec", "mes", "fabrique", "et", "sur" },
    deDE = { "biete", "eure", "deine", "ich", "und", "für", "mit", "herstellen", "trinkgeld", "kostenlos", "gerne" },
    esES = { "tus", "hago", "propina", "gratis", "los", "las", "para", "con", "yo", "vendo", "susurra", "mis" },
}

function LanguageGuesser:Init(catalog)
    self.catalog = catalog
    self.words = {}
    for locale, list in pairs(WORDS) do
        for _, w in ipairs(list) do self.words[w] = locale end
    end
end

-- Language of a profession link text ("[Enchanting]" -> enUS), or nil.
function LanguageGuesser:FromLinkLabel(label)
    if type(label) ~= "string" then return nil end
    return self.catalog:LanguageOfName(label:gsub("^%[", ""):gsub("%]$", ""))
end

-- Language of the words of a message, or nil when no language leads.
function LanguageGuesser:FromText(text)
    if type(text) ~= "string" or NS.IsSecret(text) then return nil end
    local plain = text:gsub("|H.-|h.-|h", " "):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):lower()
    local scores = {}
    for word in plain:gmatch("[^%s%p%d]+") do
        local locale = self.words[word]
        if locale then scores[locale] = (scores[locale] or 0) + 1 end
    end
    local best, bestScore, second = nil, 0, 0
    for locale, score in pairs(scores) do
        if score > bestScore then
            best, second, bestScore = locale, bestScore, score
        elseif score > second then
            second = score
        end
    end
    if best and bestScore > second then return best end
    return nil
end

-- labels: texts of the profession links of the message.
function LanguageGuesser:Guess(text, labels)
    for _, label in ipairs(labels or {}) do
        local locale = self:FromLinkLabel(label)
        if locale then return locale end
    end
    return self:FromText(text)
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ProfessionCatalog: the professions the addon knows (skill line ids, same list as UsedIn),
-- their names in every supported language, and the mapping of variant ids to base ids.

local ADDON, NS = ...

local ProfessionCatalog = NS.Class()

-- Icons shown next to the profession names in the options.
local ICONS = {
    [171] = "Interface\\Icons\\Trade_Alchemy",
    [164] = "Interface\\Icons\\Trade_BlackSmithing",
    [333] = "Interface\\Icons\\Trade_Engraving",
    [202] = "Interface\\Icons\\Trade_Engineering",
    [165] = "Interface\\Icons\\Trade_LeatherWorking",
    [197] = "Interface\\Icons\\Trade_Tailoring",
    [185] = "Interface\\Icons\\INV_Misc_Food_15",
    [129] = "Interface\\Icons\\Spell_Holy_SealOfSacrifice",
    [356] = "Interface\\Icons\\Trade_Fishing",
}
NS.ProfessionCatalog = ProfessionCatalog

-- crafts = true: the profession makes items or enchants, so it can answer requests.
-- names: enUS, frFR, deDE, esES (esMX uses the same words). Used as a fallback when the
-- game gives no name, and to spot profession names in chat whatever the writer's language.
-- crafters: what players call the crafter ("tailleur dispo"), lower case, chat only.
-- gathering = true: herbalism, mining and skinning. Still read from every source (chat
-- detection, UsedIn profiles), but never listed, shared or shown in the windows.
local PROFESSIONS = {
    [164] = { crafts = true, names = { "Blacksmithing", "Forge", "Schmiedekunst", "Herrería" }, crafters = { "blacksmith", "forgeron", "schmied", "herrero" } },
    [165] = { crafts = true, names = { "Leatherworking", "Travail du cuir", "Lederverarbeitung", "Peletería" }, crafters = { "leatherworker", "travailleur du cuir", "lederer", "peletero" } },
    [171] = { crafts = true, names = { "Alchemy", "Alchimie", "Alchemie", "Alquimia" }, crafters = { "alchemist", "alchimiste", "alchemist", "alquimista" } },
    [182] = { crafts = false, gathering = true, names = { "Herbalism", "Herboristerie", "Kräuterkunde", "Herboristería" }, crafters = { "herbalist", "herboriste", "kräutersammler", "herborista" } },
    [185] = { crafts = true, names = { "Cooking", "Cuisine", "Kochkunst", "Cocina" }, crafters = { "cook", "cuisinier", "koch", "cocinero" } },
    [186] = { crafts = false, gathering = true, names = { "Mining", "Minage", "Bergbau", "Minería" }, crafters = { "miner", "mineur", "bergbauer", "minero" } },
    [197] = { crafts = true, names = { "Tailoring", "Couture", "Schneiderei", "Sastrería" }, crafters = { "tailor", "tailleur", "couturier", "schneider", "sastre" } },
    [202] = { crafts = true, names = { "Engineering", "Ingénierie", "Ingenieurskunst", "Ingeniería" }, crafters = { "engineer", "ingénieur", "ingenieur", "ingeniero" } },
    [333] = { crafts = true, names = { "Enchanting", "Enchantement", "Verzauberkunst", "Encantamiento" }, crafters = { "enchanter", "enchanteur", "verzauberer", "encantador" } },
    [356] = { crafts = false, names = { "Fishing", "Pêche", "Angeln", "Pesca" }, crafters = { "fisherman", "pêcheur", "angler", "pescador" } },
    [393] = { crafts = false, gathering = true, names = { "Skinning", "Dépeçage", "Kürschnerei", "Desuello" }, crafters = { "skinner", "dépeceur", "kürschner", "desollador" } },
    [129] = { crafts = true, names = { "First Aid", "Secourisme", "Erste Hilfe", "Primeros auxilios" }, crafters = { "medic", "secouriste", "sanitäter", "socorrista" } },
}

-- Display order of the listed professions (gathering ones left out).
local ORDER = { 171, 164, 333, 202, 165, 197, 185, 129, 356 }

function ProfessionCatalog:Init()
    self.professions = PROFESSIONS
    self.order = ORDER
end

function ProfessionCatalog:IsKnown(id)
    return type(id) == "number" and self.professions[id] ~= nil
end

function ProfessionCatalog:Crafts(id)
    local p = self.professions[id]
    return p ~= nil and p.crafts
end

function ProfessionCatalog:Icon(id)
    return ICONS[id] or "Interface\\Icons\\INV_Misc_QuestionMark"
end

function ProfessionCatalog:IsGathering(id)
    local p = self.professions[id]
    return p ~= nil and p.gathering == true
end

-- Professions shown in lists, filters and settings, in display order.
function ProfessionCatalog:Ids()
    return ORDER
end

-- The professions of a table ([id] = data) that the windows show: gathering ones dropped.
function ProfessionCatalog:Listed(professions)
    local out = {}
    for id, p in pairs(professions or {}) do
        if not self:IsGathering(id) then out[id] = p end
    end
    return out
end

-- Base profession of a skill line: some APIs return a variant (expansion) id.
function ProfessionCatalog:BaseId(id, parentId)
    if self:IsKnown(id) then return id end
    if self:IsKnown(parentId) then return parentId end
    if C_TradeSkillUI and C_TradeSkillUI.GetProfessionInfoBySkillLineID and type(id) == "number" then
        local ok, info = pcall(C_TradeSkillUI.GetProfessionInfoBySkillLineID, id)
        if ok and info and self:IsKnown(info.parentProfessionID) then return info.parentProfessionID end
    end
    return nil
end

-- Name in the client's language: the game's own name first, then our table.
function ProfessionCatalog:Name(id)
    if C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillDisplayName then
        local ok, name = pcall(C_TradeSkillUI.GetTradeSkillDisplayName, id)
        if ok and type(name) == "string" and name ~= "" then return name end
    end
    local p = self.professions[id]
    if not p then return string.format("#%s", tostring(id)) end
    local column = ({ frFR = 2, deDE = 3, esES = 4, esMX = 4 })[GetLocale()] or 1
    return p.names[column]
end

-- Language of each column of names.
local NAME_LOCALES = { "enUS", "frFR", "deDE", "esES" }

-- Locale whose name of a profession is `name` ("Enchantement" -> frFR), or nil.
function ProfessionCatalog:LanguageOfName(name)
    if type(name) ~= "string" then return nil end
    name = name:lower()
    for _, p in pairs(self.professions) do
        for column, n in ipairs(p.names) do
            if n:lower() == name then return NAME_LOCALES[column] end
        end
    end
    return nil
end

-- Every known name, lower case, mapped to its profession id (for chat detection).
function ProfessionCatalog:NameIndex()
    if self.nameIndex then return self.nameIndex end
    local index = {}
    for id, p in pairs(self.professions) do
        for _, name in ipairs(p.names) do index[name:lower()] = id end
        for _, noun in ipairs(p.crafters or {}) do index[noun] = id end
        local own = self:Name(id)
        if own then index[own:lower()] = id end
    end
    self.nameIndex = index
    return index
end

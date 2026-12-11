-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- CrafterRowFormatter: turns a crafter (from the directory or a query reply) into the
-- view model a CrafterRow displays. Shared by both presenters.

local ADDON, NS = ...
local L = NS.L
local Widgets = NS.Widgets

local CrafterRowFormatter = NS.Class()
NS.CrafterRowFormatter = CrafterRowFormatter

function CrafterRowFormatter:Init(catalog, contacts, reports, actions)
    self.catalog = catalog
    self.contacts = contacts
    self.reports = reports
    self.actions = actions
end

local LINK_COLOR = "ffffd000"

-- One profession, in link color when the crafter pasted its link.
function CrafterRowFormatter:ProfessionText(id, level, tradeLinks)
    local text = Widgets.Profession(self.catalog, id, level)
    if tradeLinks and tradeLinks[id] then return string.format("|c%s%s|r", LINK_COLOR, text) end
    return text
end

-- Professions of an entry, best level first: "Alchemy 245, Tailoring 120". Gathering
-- professions are left out.
function CrafterRowFormatter:ProfessionList(professions, tradeLinks)
    professions = self.catalog:Listed(professions)
    local ids = {}
    for id in pairs(professions) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b)
        if (professions[a].level or 0) ~= (professions[b].level or 0) then
            return (professions[a].level or 0) > (professions[b].level or 0)
        end
        return a < b
    end)
    local parts = {}
    for _, id in ipairs(ids) do parts[#parts + 1] = self:ProfessionText(id, professions[id].level, tradeLinks) end
    return table.concat(parts, ", "), ids
end

-- Profession links the row can open: { { label, link } }, in the order shown.
function CrafterRowFormatter:Links(ids, tradeLinks)
    local links = {}
    for _, id in ipairs(ids) do
        if tradeLinks and tradeLinks[id] then
            links[#links + 1] = { label = self.catalog:Name(id), link = tradeLinks[id] }
        end
    end
    return links
end

-- "Name", with a star for a favorite, "(via Alt)" for an answer made for an alt, and a
-- red mark for a player reported as a thief.
function CrafterRowFormatter:DisplayName(c)
    local name = Widgets.ClassColoredName(c.name, c.classFile)
    if self.contacts:IsFavorite(c.key) then name = string.format("|cffffd100*|r %s", name) end
    if c.alt then name = string.format("%s |cff999999(%s)|r", name, string.format(L.VIA_ALT, c.alt)) end
    if self.reports:IsBlacklisted(c.key) then name = string.format("|cffff4040!|r %s", name) end
    if c.demo then name = string.format("%s |cff999999%s|r", name, L.DEMO_BADGE) end
    return name
end

-- Directory cooldowns { recipeID, itemID, readyAt } -> list of { name, minutes } and a
-- short badge for the row: green "CD" when one is ready, grey "CD 3h" otherwise.
local function RecipeName(recipeID, itemID)
    local name = itemID and itemID > 0 and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    name = name or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(recipeID))
    return name or string.format("spell:%d", recipeID)
end

function CrafterRowFormatter:Cooldowns(list)
    local out, soonest = {}, nil
    local now = time()
    for _, c in ipairs(list or {}) do
        local minutes = math.max(0, math.ceil((c.readyAt - now) / 60))
        out[#out + 1] = { name = RecipeName(c.recipeID, c.itemID), minutes = minutes }
        soonest = soonest and math.min(soonest, minutes) or minutes
    end
    if not soonest then return out, nil end
    if soonest == 0 then return out, string.format("|cff40c040%s|r", L.CD_BADGE) end
    local wait = soonest < 120 and string.format("%dm", soonest) or string.format("%dh", math.ceil(soonest / 60))
    return out, string.format("|cff999999%s %s|r", L.CD_BADGE, wait)
end

local function CooldownText(minutes)
    if minutes == 0 then return L.COOLDOWN_READY end
    if minutes < 120 then return string.format(L.COOLDOWN_MINUTES, minutes) end
    return string.format(L.COOLDOWN_HOURS, math.ceil(minutes / 60))
end

-- Links the game can open, and whether some were left out (other server id).
local function OpenableLinks(tradeLinks)
    local out, skipped = {}, false
    for id, link in pairs(tradeLinks or {}) do
        if NS.LinkParser.IsOpenable(link) then out[id] = link else skipped = true end
    end
    return out, skipped
end

-- c: { key, name, classFile, languages, source, lastSeen, professions or skillLineID + level,
--      recipes = { { recipeID, itemID, cooldownMinutes } }, note, alt, reagents, demo,
--      tradeLinks = { [skillLineID] = profession link } }
-- whisperText: text typed in the whisper box when the row's button is pressed.
function CrafterRowFormatter:Format(c, whisperText)
    local profession, ids
    local tradeLinks, foreignLinks = OpenableLinks(c.tradeLinks)
    if c.skillLineID then
        profession, ids = self:ProfessionText(c.skillLineID, c.level, tradeLinks), { c.skillLineID }
    else
        profession, ids = self:ProfessionList(c.professions, tradeLinks)
    end
    local catalog, reports = self.catalog, self.reports
    local cooldowns, badge = self:Cooldowns(c.cooldowns)
    if badge then profession = string.format("%s %s", badge, profession) end
    local whisperTo = c.key
    if c.demo or (type(c.key) == "string" and c.key:match("^bn:")) then whisperTo = nil end
    return {
        name = self:DisplayName(c),
        languages = Widgets.Languages(c.languages),
        profession = profession,
        source = Widgets.SourceBadge(c.source),
        seen = c.answered and L.ONLINE or Widgets.Ago(c.lastSeen),
        target = whisperTo,
        whisperText = whisperText,
        links = self:Links(ids, tradeLinks),
        menu = not c.demo and function() return self.actions:Items(c.key) end or nil,
        tooltip = function(tooltip)
            tooltip:AddLine(Widgets.ClassColoredName(c.name, c.classFile))
            tooltip:AddLine(Widgets.SourceBadge(c.source))
            if c.note then tooltip:AddLine(string.format("\"%s\"", c.note), 1, 0.82, 0, true) end
            if c.professions then
                for id, p in pairs(catalog:Listed(c.professions)) do
                    tooltip:AddLine(Widgets.Profession(catalog, id, p.level), 1, 1, 1)
                end
            end
            for _, r in ipairs(c.recipes or {}) do
                local name = r.itemID > 0 and C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(r.itemID)
                name = name or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(r.recipeID))
                if name and r.cooldownMinutes then name = string.format("%s (%s)", name, CooldownText(r.cooldownMinutes)) end
                if name then tooltip:AddLine(string.format("- %s", name), 0.8, 0.8, 0.8) end
            end
            if #cooldowns > 0 then
                tooltip:AddLine(L.COOLDOWNS, 1, 0.82, 0)
                for _, cd in ipairs(cooldowns) do
                    local color = cd.minutes == 0 and "ff40c040" or "ffaaaaaa"
                    tooltip:AddLine(string.format("%s: |c%s%s|r", cd.name, color, CooldownText(cd.minutes)), 0.9, 0.9, 0.9)
                end
            elseif c.cooldownsKnown == false then
                tooltip:AddLine(L.COOLDOWNS_UNKNOWN, 0.6, 0.6, 0.6, true)
            end
            if c.reagents and #c.reagents > 0 then
                tooltip:AddLine(L.REAGENTS, 1, 0.82, 0)
                for _, r in ipairs(c.reagents) do
                    local have = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(r.itemID, true) or 0
                    local color = have >= r.count and "ff40c040" or "ffff6060"
                    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(r.itemID) or string.format("item:%d", r.itemID)
                    tooltip:AddLine(string.format("|c%s%d/%d|r %s", color, have, r.count, name), 0.9, 0.9, 0.9)
                end
            end
            local count, reasons = reports:Summary(c.key)
            if count > 0 then
                tooltip:AddLine(string.format(L.REPORTED_TOOLTIP, count, reasons), 1, 0.25, 0.25, true)
                local dispute = reports.repository:Dispute(c.key)
                if dispute then tooltip:AddLine(L[string.format("DISPUTE_%d", dispute)], 1, 0.6, 0.6, true) end
            end
            if foreignLinks then tooltip:AddLine(L.LINK_OTHER_SERVER, 0.7, 0.7, 0.7, true) end
            if c.source == "chat" then tooltip:AddLine(L.UNVERIFIED_HINT, 0.7, 0.7, 0.7, true) end
            if not c.demo then tooltip:AddLine(L.ROW_MENU_HINT, 0.5, 0.5, 0.5) end
        end,
    }
end

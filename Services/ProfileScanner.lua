-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- ProfileScanner: keeps our own professions and recipes up to date. Professions are read
-- when skills change; recipes when a profession window opens (open each one once).
-- A window opened from another player's link is handed over as LINKED_PROFESSION_READ.

local ADDON, NS = ...

local ProfileScanner = NS.Class()
NS.ProfileScanner = ProfileScanner

-- readers: recipe reader strategies, tried in order.
function ProfileScanner:Init(bus, characters, professionReader, readers)
    self.bus = bus
    self.characters = characters
    self.professionReader = professionReader
    self.readers = readers
    self.refreshProfessions = NS.Debounce(2, function() self:RefreshProfessions() end)
    self.scanWindow = NS.Debounce(0.5, function() self:ScanWindow() end)
    NS.RegisterModule(self)
end

function ProfileScanner:RefreshProfessions()
    local professions = self.professionReader:Read()
    if not professions then return end
    -- A profession only seen in its window (not in the skill list) keeps its window level.
    for id, p in pairs(self.characters:Professions()) do
        if professions[id] == nil and p.fromWindow then professions[id] = p end
    end
    if self.characters:SetProfessions(professions) then
        self.bus:Publish(NS.Events.OWN_PROFESSIONS_CHANGED)
    end
end

-- First reader that can read the open window.
function ProfileScanner:ReadWindow()
    for _, reader in ipairs(self.readers) do
        if reader:IsAvailable() then
            local ok, snapshot = pcall(reader.Read, reader)
            if ok and snapshot and #snapshot.recipes > 0 then return snapshot end
        end
    end
    return nil
end

function ProfileScanner:ScanWindow()
    local snapshot = self:ReadWindow()
    if not snapshot then return end
    if snapshot.linkedPlayer then
        self.bus:Publish(NS.Events.LINKED_PROFESSION_READ, snapshot)
        return
    end
    self.characters:SetRecipes(snapshot.skillLineID, snapshot.recipes)
    self:ReadOwnLink(snapshot.skillLineID)
    local professions = self.characters:Professions()
    local old = professions[snapshot.skillLineID]
    if not old or (snapshot.level > 0 and old.level ~= snapshot.level) then
        professions[snapshot.skillLineID] = { level = snapshot.level, maxLevel = snapshot.maxLevel, fromWindow = true }
        self.bus:Publish(NS.Events.OWN_PROFESSIONS_CHANGED)
    end
    self.bus:Publish(NS.Events.OWN_RECIPES_CHANGED, snapshot.skillLineID, #snapshot.recipes)
end

-- Our own profession link, as the game builds it for the chat ([Enchanting]): sent with
-- our announces so other players can open our recipes.
function ProfileScanner:ReadOwnLink(skillLineID)
    if not (C_TradeSkillUI and C_TradeSkillUI.GetTradeSkillListLink) then return end
    local ok, text = pcall(C_TradeSkillUI.GetTradeSkillListLink)
    if not ok or type(text) ~= "string" or NS.IsSecret(text) then return end
    local link = NS.LinkParser:TradeLinks(text)[1]
    if link and link.link then self.characters:SetTradeLink(skillLineID, link.link) end
end

function ProfileScanner:PLAYER_ENTERING_WORLD() self.refreshProfessions() end
function ProfileScanner:SKILL_LINES_CHANGED() self.refreshProfessions() end
function ProfileScanner:TRADE_SKILL_SHOW() self.scanWindow() end
function ProfileScanner:TRADE_SKILL_LIST_UPDATE() self.scanWindow() end
function ProfileScanner:TRADE_SKILL_DATA_SOURCE_CHANGED() self.scanWindow() end
function ProfileScanner:TRADE_SKILL_UPDATE() self.scanWindow() end

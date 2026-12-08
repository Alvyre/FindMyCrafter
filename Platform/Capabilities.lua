-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Capabilities: which game APIs this client has (feature detection). Forever builds
-- differ, and WOW_PROJECT_ID is not reliable there, so the addon probes what exists.

local ADDON, NS = ...

local Capabilities = NS.Class()
NS.Capabilities = Capabilities

local function Has(path)
    local t = _G
    for part in path:gmatch("[^%.]+") do
        if type(t) ~= "table" then return false end
        t = t[part]
    end
    return t ~= nil
end

-- name -> API path checked. The order is the one `/fmc probe` prints.
local CHECKS = {
    { "addonMessages", "C_ChatInfo.SendAddonMessage" },
    { "joinChannel", "JoinTemporaryChannel" },
    { "skillInfo", "C_SkillInfo.GetNumSkillLines" },
    { "getProfessions", "GetProfessions" },
    { "modernTradeSkill", "C_TradeSkillUI.GetAllRecipeIDs" },
    { "classicTradeSkill", "GetNumTradeSkills" },
    { "linkedTradeSkill", "C_TradeSkillUI.IsTradeSkillLinked" },
    { "recipeLink", "C_TradeSkillUI.GetRecipeLink" },
    { "guildTradeSkill", "GetGuildTradeSkillInfo" },
    { "playerInfoByGuid", "GetPlayerInfoByGUID" },
    { "settingsApi", "Settings.RegisterVerticalLayoutCategory" },
    { "proxySettings", "Settings.RegisterProxySetting" },
    { "secretValues", "issecretvalue" },
    { "messagingLockdown", "C_ChatInfo.InChatMessagingLockdown" },
    { "addonRestriction", "C_ChatInfo.AreOutgoingAddonChatMessagesRestricted" },
    { "recipeCooldown", "C_TradeSkillUI.GetRecipeCooldown" },
    { "recipeSchematic", "C_TradeSkillUI.GetRecipeSchematic" },
    { "battleNetData", "BNSendGameData" },
    { "tooltipPostCall", "TooltipDataProcessor.AddTooltipPostCall" },
    { "dataBroker", "LibStub" },
}

function Capabilities:Init()
    self.flags = {}
    for _, check in ipairs(CHECKS) do
        self.flags[check[1]] = Has(check[2])
    end
end

function Capabilities:Has(name)
    return self.flags[name] == true
end

-- Lines for `/fmc probe`: { label, present }.
function Capabilities:Report()
    local lines = {}
    for _, check in ipairs(CHECKS) do
        lines[#lines + 1] = { check[2], self.flags[check[1]] }
    end
    return lines
end

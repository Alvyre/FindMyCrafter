-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- AvailabilityPolicy: may we show this profession to others? (Specification pattern)
-- The global switch wins: off hides every profession. The per-profession choices are kept,
-- so turning the global switch back on restores them.

local ADDON, NS = ...

local AvailabilityPolicy = NS.Class()
NS.AvailabilityPolicy = AvailabilityPolicy

-- catalog: optional ProfessionCatalog; gathering professions are never shared.
function AvailabilityPolicy:Init(settings, catalog)
    self.settings = settings
    self.catalog = catalog
end

-- The switch, and the privacy setting ("nobody" hides us as well).
function AvailabilityPolicy:IsAvailable()
    return self.settings:Get("isAvailable") == true and self.settings:Get("shareWith") ~= "nobody"
end

-- Automatic "busy": away, in combat or in an instance (setting autoBusy).
function AvailabilityPolicy:IsBusy()
    if self.settings:Get("autoBusy") ~= true then return false end
    if UnitIsAFK and UnitIsAFK("player") then return true end
    if InCombatLockdown and InCombatLockdown() then return true end
    return IsInInstance ~= nil and IsInInstance() == true
end

-- Answering now: available and not busy.
function AvailabilityPolicy:CanAnswer()
    return self:IsAvailable() and not self:IsBusy()
end

-- Privacy: may this sender see us? context: { sender, name, chatType }.
function AvailabilityPolicy:SharesWith(context)
    local scope = self.settings:Get("shareWith")
    if scope == "everyone" then return true end
    if scope == "guild" then
        return context.chatType == "GUILD" or NS.IsGuildMember(context.name)
    end
    return false
end

-- Scope for broadcasts (Broadcaster.EVERYONE or Broadcaster.GUILD).
function AvailabilityPolicy:BroadcastScope()
    return self.settings:Get("shareWith") == "guild" and NS.Broadcaster.GUILD or NS.Broadcaster.EVERYONE
end

function AvailabilityPolicy:IsShared(skillLineID)
    if self.catalog and self.catalog:IsGathering(skillLineID) then return false end
    return self:IsAvailable() and not self.settings:IsProfessionHidden(skillLineID)
end

-- The subset of professions ([id] = data) we may show.
function AvailabilityPolicy:SharedProfessions(professions)
    local out = {}
    for id, p in pairs(professions or {}) do
        if self:IsShared(id) then out[id] = p end
    end
    return out
end

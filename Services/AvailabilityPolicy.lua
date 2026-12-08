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

function AvailabilityPolicy:Init(settings)
    self.settings = settings
end

function AvailabilityPolicy:IsAvailable()
    return self.settings:Get("isAvailable") == true
end

function AvailabilityPolicy:IsShared(skillLineID)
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

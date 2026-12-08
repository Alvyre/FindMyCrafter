-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- CollectorRegistry: turns each collector on or off from its setting and from what the
-- client supports (Registry). Settings changes apply at once.

local ADDON, NS = ...

local CollectorRegistry = NS.Class()
NS.CollectorRegistry = CollectorRegistry

function CollectorRegistry:Init(bus, settings)
    self.settings = settings
    self.collectors = {}
    bus:Subscribe(NS.Events.SETTINGS_CHANGED, function(key)
        for _, c in ipairs(self.collectors) do
            if c.settingKey == key then self:Apply(c) end
        end
    end)
end

function CollectorRegistry:Register(collector)
    self.collectors[#self.collectors + 1] = collector
    return collector
end

function CollectorRegistry:Apply(collector)
    collector:SetEnabled(self.settings:Get(collector.settingKey) == true and collector:IsAvailable())
end

function CollectorRegistry:ApplyAll()
    for _, c in ipairs(self.collectors) do self:Apply(c) end
end

function CollectorRegistry:All()
    return self.collectors
end

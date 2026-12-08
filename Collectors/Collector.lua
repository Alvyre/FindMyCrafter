-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Collector: base class of every source that finds crafters without our protocol.
-- A collector has a key, a setting that turns it on, an availability check (does the
-- client have the API?) and publishes CRAFTER_OBSERVED only while enabled.
-- Adding a source = one new file in Collectors/ registered in Bootstrap.lua.

local ADDON, NS = ...

local Collector = NS.Class()
NS.Collector = Collector

-- key: source name (NS.SOURCES); settingKey: Settings key that turns it on.
function Collector:Setup(bus, key, settingKey)
    self.bus = bus
    self.key = key
    self.settingKey = settingKey
    self.enabled = false
end

function Collector:IsAvailable()
    return true
end

function Collector:IsEnabled()
    return self.enabled
end

function Collector:SetEnabled(enabled)
    if self.enabled == enabled then return end
    self.enabled = enabled
    if enabled and self.OnEnable then NS.SafeCall(self.OnEnable, self) end
end

function Collector:Observe(obs)
    if not self.enabled then return end
    obs.source = self.key
    self.bus:Publish(NS.Events.CRAFTER_OBSERVED, obs)
end

-- Chat from instances can hold secret values and isn't about the open world: skip it.
function Collector:CanReadChat()
    return self.enabled and not (IsInInstance and IsInInstance())
end

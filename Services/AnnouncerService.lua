-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- AnnouncerService: tells the channel what we can craft. Once after joining (random
-- delay, so a crowd logging in at once doesn't burst), then every announce interval
-- with some jitter, and after a level-up or a settings change. When the player is not
-- available (or hides every profession), a single "bye" replaces the announces.

local ADDON, NS = ...

local AnnouncerService = NS.Class()
NS.AnnouncerService = AnnouncerService

local FIRST_DELAY_MIN, FIRST_DELAY_MAX = 5, 30
local CHANGE_DELAY = 30

-- deps: { bus, settings, policy, characters, identity, codec, broadcaster }
function AnnouncerService:Init(deps)
    for k, v in pairs(deps) do self[k] = v end
    self.connected = false
    self.byeSent = false
    self.announced = false   -- the first announce reaches every peer already listed
    self.generation = 0
    self.announceSoon = NS.Debounce(CHANGE_DELAY, function() self:Announce() end)
    self.bus:Subscribe(NS.Events.CHANNEL_STATE_CHANGED, function(state) self:OnChannelState(state) end)
    self.bus:Subscribe(NS.Events.OWN_PROFESSIONS_CHANGED, function() self.announceSoon() end)
    self.bus:Subscribe(NS.Events.SETTINGS_CHANGED, function(key) self:OnSetting(key) end)
    self.bus:Subscribe(NS.Events.PEER_JOINED, function(name) self:Welcome(name) end)
end

-- Someone joined the channel: in whisper mode they hear nothing until our next
-- announce, so tell them right away.
function AnnouncerService:Welcome(name)
    if not (self.connected and self.announced) or not self.policy:IsAvailable() then return end
    local msg = self:BuildMessage()
    if msg then self.broadcaster:SendTo(name, self.codec:Encode(msg), NS.SendQueue.LOW) end
end

function AnnouncerService:OnChannelState(state)
    local connected = state == NS.ChannelGateway.CONNECTED
    if connected and not self.connected then
        self:Schedule(math.random(FIRST_DELAY_MIN, FIRST_DELAY_MAX))
    end
    self.connected = connected
end

-- Next periodic announce in `delay` seconds; any older schedule is dropped.
function AnnouncerService:Schedule(delay)
    self.generation = self.generation + 1
    local mine = self.generation
    C_Timer.After(delay, function()
        if mine ~= self.generation then return end
        self:Announce()
        local interval = self.settings:Get("announceIntervalSec")
        self:Schedule(interval * (0.9 + math.random() * 0.2))
    end)
end

function AnnouncerService:OnSetting(key)
    if key == "isAvailable" then
        if self.policy:IsAvailable() then self:Announce() else self:SendBye() end
    elseif key == "hiddenProfessions" or key == "languages" or key == "shareZone" then
        self.announceSoon()
    end
end

function AnnouncerService:BuildMessage()
    local professions = self.policy:SharedProfessions(self.characters:Professions())
    if next(professions) == nil then return nil end
    local clean = {}
    for id, p in pairs(professions) do clean[id] = { level = p.level, maxLevel = p.maxLevel } end
    return {
        type = "A",
        languages = self.settings:Get("languages"),
        zone = self.settings:Get("shareZone") and self.identity:CurrentZone() or "",
        classFile = self.identity:MyClass(),
        professions = clean,
    }
end

function AnnouncerService:Announce()
    if not self.connected then return end
    local msg = self.policy:IsAvailable() and self:BuildMessage()
    if not msg then
        self:SendBye()
        return
    end
    self.byeSent = false
    self.announced = true
    self.broadcaster:Broadcast(self.codec:Encode(msg), NS.SendQueue.LOW)
end

function AnnouncerService:SendBye()
    if self.byeSent or not self.connected then return end
    self.byeSent = true
    self.broadcaster:Broadcast(self.codec:Encode({ type = "B" }), NS.SendQueue.HIGH)
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Bootstrap: composition root. Creates every object once the saved variables are loaded
-- and hands each one its dependencies (constructor injection). Nothing else in the addon
-- creates services, so this file is the map of how the parts fit together.

local ADDON, NS = ...
local L = NS.L

NS.PREFIX = "FindMyCrafter"
NS.CHANNELS = {
    "FMCrafterHall", "FMCrafterHall2", "FMCrafterHall3", "FMCrafterHall4", "FMCrafterHall5",
    -- Used only if the server refuses digits in channel names.
    "FMCrafterHallB", "FMCrafterHallC", "FMCrafterHallD", "FMCrafterHallE",
}
local SCHEMA_VERSION = 1

local function LoadDatabase()
    FindMyCrafterDB = type(FindMyCrafterDB) == "table" and FindMyCrafterDB or {}
    local db = FindMyCrafterDB
    db.schemaVersion = db.schemaVersion or SCHEMA_VERSION
    for _, key in ipairs({ "settings", "characters", "directory" }) do
        if type(db[key]) ~= "table" then db[key] = {} end
    end
    return db
end

local function BuildUI(app)
    local formatter = NS.CrafterRowFormatter.New(app.catalog)
    local search = NS.SearchPresenter.New(app.bus, app.requester, app.linkParser, formatter, app.gateway)
    local directory = NS.DirectoryPresenter.New(app.bus, app.directory, app.catalog, app.identity, formatter)
    app.mainWindow = NS.MainWindow.New(app.bus, app.gateway, app.directory, {
        { label = L.TAB_SEARCH, create = function(parent) return NS.SearchView.New(parent, search) end },
        { label = L.TAB_DIRECTORY, create = function(parent) return NS.DirectoryView.New(parent, directory) end },
    })
    app.settingsPanel = NS.SettingsPanel.New(app.settings, app.catalog, app.capabilities, app.registry)
    app.minimapButton = NS.MinimapButton.New(app.bus, app.settings,
        function() app.mainWindow:Toggle() end,
        function() app.settingsPanel:Open() end)
end

local function RegisterCommands(app)
    NS.RegisterCommand({ "" }, function() app.mainWindow:Toggle() end)
    NS.RegisterCommand({ "options", "config" }, function() app.settingsPanel:Open() end)
    NS.RegisterCommand({ "help" }, function() NS.Print(L.USAGE) end)
    NS.RegisterCommand({ "debug" }, function()
        NS.DEBUG = not NS.DEBUG
        NS.Print(NS.DEBUG and L.DEBUG_ON or L.DEBUG_OFF)
    end)
    NS.RegisterCommand({ "announce" }, function() app.announcer:Announce() end)
    NS.RegisterCommand({ "purge" }, function()
        for key in pairs(app.directory.store) do app.directory.store[key] = nil end
        app.bus:Publish(NS.Events.DIRECTORY_UPDATED)
        NS.Print(L.PURGED)
    end)
    NS.RegisterCommand({ "echo" }, function() app.broadcaster:Probe() end)
    NS.RegisterCommand({ "probe" }, function()
        NS.Print(L.PROBE_TITLE, NS.VERSION)
        for _, line in ipairs(app.capabilities:Report()) do
            print(string.format("  %s %s", line[2] and "|cff40c040OK|r" or "|cffff4040--|r", line[1]))
        end
        print(string.format("  %s: %s (%s)", L.PROBE_CHANNEL, tostring(app.gateway.name), app.gateway:State()))
        print(string.format("  %s: %s", L.PROBE_DELIVERY, L["DELIVERY_" .. app.broadcaster:Mode()]))
        print(string.format("  %s: %d", L.PROBE_PEERS, app.presence:Count()))
        local count = 0
        for _ in pairs(app.characters:Current().recipes) do count = count + 1 end
        for id, p in pairs(app.characters:Professions()) do
            print(string.format("  %s %d/%d", app.catalog:Name(id), p.level or 0, p.maxLevel or 0))
        end
        print(string.format("  %s: %d", L.PROBE_RECIPES, count))
        print(string.format("  %s: %d", L.PROBE_DIRECTORY, app.directory:Count()))
    end)
end

function NS.Bootstrap()
    local db = LoadDatabase()
    local app = {}
    NS.app = app

    -- Core, data and platform
    app.bus = NS.EventBus.New()
    app.catalog = NS.ProfessionCatalog.New()
    app.settings = NS.Settings.New(db.settings, app.bus)
    app.identity = NS.PlayerIdentity.New()
    app.capabilities = NS.Capabilities.New()
    app.linkParser = NS.LinkParser.New()
    app.characters = NS.CharacterRepository.New(db.characters, app.identity)
    app.directory = NS.DirectoryRepository.New(db.directory, app.bus)
    app.directory:Prune(app.settings:Get("cacheRetentionDays"))
    app.transport = NS.AddonTransport.New()
    app.gateway = NS.ChannelGateway.New(app.bus, NS.CHANNELS)
    app.presence = NS.ChannelPresence.New(app.bus, app.gateway, app.identity)

    -- Network
    app.codec = NS.MessageCodec.New()
    app.queue = NS.SendQueue.New(app.transport, NS.PREFIX, function() return app.gateway:ChannelId() end)
    app.broadcaster = NS.Broadcaster.New({ bus = app.bus, transport = app.transport, queue = app.queue,
        codec = app.codec, presence = app.presence, identity = app.identity, directory = app.directory,
        prefix = NS.PREFIX })

    -- Services
    app.policy = NS.AvailabilityPolicy.New(app.settings)
    app.scanner = NS.ProfileScanner.New(app.bus, app.characters, NS.ProfessionReader.New(app.catalog),
        { NS.ModernRecipeReader.New(app.catalog), NS.ClassicRecipeReader.New(app.catalog) })
    app.announcer = NS.AnnouncerService.New({ bus = app.bus, settings = app.settings, policy = app.policy,
        characters = app.characters, identity = app.identity, codec = app.codec, broadcaster = app.broadcaster })
    app.requester = NS.RequesterService.New({ bus = app.bus, codec = app.codec, broadcaster = app.broadcaster,
        directory = app.directory })
    app.responder = NS.ResponderService.New({ policy = app.policy, characters = app.characters,
        settings = app.settings, codec = app.codec, queue = app.queue })

    app.dispatcher = NS.MessageDispatcher.New(app.codec, app.identity)
    app.dispatcher:Register("A", NS.AnnounceHandler.New(app.bus, app.catalog))
    app.dispatcher:Register("Q", NS.QueryHandler.New(app.responder))
    app.dispatcher:Register("R", NS.ReplyHandler.New(app.requester))
    app.dispatcher:Register("B", NS.ByeHandler.New(app.bus))
    app.transport:Subscribe(NS.PREFIX, function(text, chatType, sender)
        app.dispatcher:OnMessage(text, chatType, sender)
    end)

    -- Every source feeds the directory the same way.
    app.bus:Subscribe(NS.Events.CRAFTER_OBSERVED, function(obs)
        if not app.identity:IsMe(obs.key) then app.directory:Observe(obs) end
    end)
    app.bus:Subscribe(NS.Events.CRAFTER_LEFT, function(key) app.directory:MarkOptedOut(key) end)
    app.bus:Subscribe(NS.Events.SETTINGS_CHANGED, function(key, value)
        if key == "cacheRetentionDays" then app.directory:Prune(value) end
    end)

    -- Sources without our protocol
    app.registry = NS.CollectorRegistry.New(app.bus, app.settings)
    app.registry:Register(NS.TradeLinkCollector.New(app.bus, app.identity, app.linkParser, app.catalog))
    app.registry:Register(NS.ChatAdCollector.New(app.bus, app.identity, app.linkParser, app.catalog))
    app.registry:Register(NS.GuildCollector.New(app.bus, app.identity, app.catalog))
    app.registry:Register(NS.UsedInBridgeCollector.New(app.bus, app.identity, app.catalog, app.transport))

    BuildUI(app)
    RegisterCommands(app)

    -- Other addons' saved variables (UsedInDB) are loaded by login: start the sources then.
    NS.RegisterModule({
        PLAYER_LOGIN = function()
            app.registry:ApplyAll()
            if app.settingsPanel:IsSupported() then NS.SafeCall(app.settingsPanel.Build, app.settingsPanel) end
            app.minimapButton:Create()
        end,
    })
end

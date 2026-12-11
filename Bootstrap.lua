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
    for _, key in ipairs({ "settings", "characters", "directory", "contacts", "watch", "reports" }) do
        if type(db[key]) ~= "table" then db[key] = {} end
    end
    return db
end

local function BuildUI(app)
    local actions = NS.CrafterActions.New(app.contacts, app.reports, app.directory)
    local formatter = NS.CrafterRowFormatter.New(app.catalog, app.contacts, app.reports, actions)
    local search = NS.SearchPresenter.New({ bus = app.bus, requester = app.requester, linkParser = app.linkParser,
        formatter = formatter, gateway = app.gateway, contacts = app.contacts, reports = app.reports,
        watchList = app.watchList, autocomplete = app.autocomplete })
    local directory = NS.DirectoryPresenter.New({ bus = app.bus, directory = app.directory, catalog = app.catalog,
        identity = app.identity, formatter = formatter, contacts = app.contacts, reports = app.reports,
        settings = app.settings })
    app.actions, app.formatter, app.directoryPresenter = actions, formatter, directory
    app.mainWindow = NS.MainWindow.New(app.bus, app.gateway, app.directory, {
        { label = L.TAB_SEARCH, create = function(parent) return NS.SearchView.New(parent, search) end },
        { label = L.TAB_DIRECTORY, create = function(parent) return NS.DirectoryView.New(parent, directory) end },
        { label = L.TAB_CRAFTER, create = function(parent) return app.settingsPanel:CreateCrafterTab(parent) end },
    }, function()
        app.mainWindow:Toggle()
        app.settingsPanel:Open()
    end)
    app.professionTab = NS.ProfessionTab.New(app.settings, function(host) app.mainWindow:ShowDocked(host) end, app.bus)
    app.settingsPanel = NS.SettingsPanel.New(app.settings, app.catalog, app.capabilities, app.registry, app.characters)
    local toggle = function() app.mainWindow:Toggle() end
    local options = function() app.settingsPanel:Open() end
    app.minimapButton = NS.MinimapButton.New(app.bus, app.settings, toggle, options)
    app.dataBroker = NS.DataBroker.New(app.directory, toggle, options)
    app.welcome = NS.WelcomeWindow.New(FindMyCrafterDB, options)
    app.tooltipHook = NS.TooltipHook.New({ settings = app.settings, directory = app.directory,
        characters = app.characters, contacts = app.contacts, reports = app.reports })
end

-- "/fmc report Name 2" -> key, rest of the arguments.
local function PlayerArgument(app, args)
    local name, rest = (args or ""):match("^%s*(%S+)%s*(.-)%s*$")
    local key = name and app.identity:Normalize(name)
    return key, rest
end

local function ItemArgument(args)
    return tonumber((args or ""):match("|Hitem:(%d+)") or (args or ""):match("^%s*(%d+)%s*$"))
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
    NS.RegisterCommand({ "welcome" }, function() app.welcome:ShowWelcome() end)
    NS.RegisterCommand({ "news" }, function() app.welcome:ShowNews() end)
    NS.RegisterCommand({ "note" }, function(args)
        app.settings:Set("crafterNote", args or "")
        NS.Print(L.NOTE_SET, app.settings:Get("crafterNote"))
    end)
    NS.RegisterCommand({ "test" }, function()
        NS.Print(app.demo:Toggle() and L.DEMO_ON or L.DEMO_OFF)
    end)
    NS.RegisterCommand({ "watch" }, function(args)
        local itemID = ItemArgument(args)
        if not itemID then
            for _, id in ipairs(app.watchList:Items()) do NS.Print("%s", NS.LinkParser.ItemLink(id)) end
            return
        end
        if app.watchList:Set(itemID, true) then NS.Print(L.WATCH_ADDED, NS.LinkParser.ItemLink(itemID)) else NS.Print(L.WATCH_FULL) end
    end)
    NS.RegisterCommand({ "unwatch" }, function(args)
        local itemID = ItemArgument(args)
        if itemID then app.watchList:Set(itemID, false) end
    end)
    for _, list in ipairs({ { "fav", "favorites" }, { "block", "blocked" }, { "trust", "trusted" } }) do
        NS.RegisterCommand({ list[1] }, function(args)
            local key = PlayerArgument(app, args)
            if not key then
                NS.Print("%s", table.concat(app.contacts:Keys(list[2]), ", "))
                return
            end
            local on = app.contacts:Toggle(list[2], key)
            NS.Print(L[string.format("CONTACT_%s_%s", list[2]:upper(), on and "ON" or "OFF")], key)
        end)
    end
    NS.RegisterCommand({ "report" }, function(args)
        local key, rest = PlayerArgument(app, args)
        local reason = tonumber(rest)
        if not key or not (reason == 1 or reason == 2 or reason == 3) then
            NS.Print(L.REPORT_USAGE)
            return
        end
        app.actions:Report(key, reason)
    end)
    NS.RegisterCommand({ "unreport" }, function(args)
        local key = PlayerArgument(app, args)
        if key and app.reports:Withdraw(key) then NS.Print(L.REPORT_WITHDRAWN, key) end
    end)
    NS.RegisterCommand({ "dispute" }, function(args)
        local code = tonumber(args)
        if code ~= 1 and code ~= 2 then
            NS.Print(L.DISPUTE_USAGE)
            return
        end
        app.reports:Dispute(code)
    end)
    NS.RegisterCommand({ "reports" }, function()
        local count, reasons = app.reports:Summary(app.identity:MyKey())
        NS.Print(L.REPORTS_ABOUT_ME, count, reasons)
        for target, r in pairs(app.reportRepository:Mine()) do
            NS.Print(L.REPORTS_MINE_LINE, target, L[string.format("REPORT_REASON_%d", r.reason)])
        end
    end)
    -- Prints a crafter's stored profession links: raw data, and the link itself, clickable
    -- in the chat (tells a bad link from a bad click in the window).
    NS.RegisterCommand({ "links" }, function(args)
        local key = app.identity:Normalize((args or ""):match("^%s*(.-)%s*$"))
        local entry = key and app.directory:Get(key)
        if not entry or not entry.tradeLinks or not next(entry.tradeLinks) then
            NS.Print(L.LINKS_NONE, tostring(key or args or ""))
            return
        end
        NS.Print(L.LINKS_TITLE, key, L[string.format("SOURCE_%s", tostring(entry.source))] or tostring(entry.source))
        local mine = UnitGUID and UnitGUID("player")
        NS.Print(L.LINKS_MY_SERVER, tostring(mine and mine:match("^Player%-(%d+)%-") or "?"))
        for id, link in pairs(entry.tradeLinks) do
            local data = NS.LinkParser.LinkData(link) or "?"
            print(string.format("  %s: %s", app.catalog:Name(id), link))
            print(string.format("  %s", data:gsub("|", "||")))
            -- Who the game says owns the link's GUID: nil when it doesn't know them.
            local guid = data:match("^trade:(Player%-[%w%-]+):")
            local ok, _, _, _, _, _, name, realm = pcall(GetPlayerInfoByGUID or error, guid)
            local owner = ok and type(name) == "string" and name ~= "" and not NS.IsSecret(name)
                and string.format("%s%s", name, (realm and realm ~= "") and string.format("-%s", realm) or "") or L.LINKS_OWNER_UNKNOWN
            print(string.format("  %s", string.format(L.LINKS_OWNER, owner)))
        end
    end)
    NS.RegisterCommand({ "usedin" }, function()
        local bridge = app.usedInBridge
        local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata("UsedIn", "Version")
        NS.Print(L.USEDIN_TITLE, tostring(version or "-"))
        local report = bridge and bridge:LinkReport() or {}
        if #report == 0 then NS.Print(L.USEDIN_NONE) end
        for _, r in ipairs(report) do
            local names = {}
            for _, id in ipairs(r.links) do names[#names + 1] = app.catalog:Name(id) end
            local age = not r.age and L.USEDIN_LIVE
                or r.age >= 86400 and string.format(L.USEDIN_AGE_DAYS, math.floor(r.age / 86400))
                or string.format(L.USEDIN_AGE_HOURS, math.floor(r.age / 3600))
            print(string.format(string.format("  %s", L.USEDIN_LINE), r.name, r.professions,
                #names > 0 and table.concat(names, ", ") or L.USEDIN_NO_LINK, age))
        end
        NS.Print(L.USEDIN_HINT)
    end)
    NS.RegisterCommand({ "probe" }, function()
        NS.Print(L.PROBE_TITLE, NS.VERSION)
        for _, line in ipairs(app.capabilities:Report()) do
            print(string.format("  %s %s", line[2] and "|cff40c040OK|r" or "|cffff4040--|r", line[1]))
        end
        print(string.format("  %s: %s (%s)", L.PROBE_CHANNEL, tostring(app.gateway.name), app.gateway:State()))
        print(string.format("  %s: %s", L.PROBE_DELIVERY, L["DELIVERY_" .. app.broadcaster:Mode()]))
        print(string.format("  %s: %d", L.PROBE_PEERS, app.presence:Count()))
        print(string.format("  %s: %s", L.PROBE_FACTION, app.identity:MyFaction()))
        print(string.format("  %s: %d", L.PROBE_BNET, #app.bnet:Targets()))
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
    app.languageGuesser = NS.LanguageGuesser.New(app.catalog)
    app.characters = NS.CharacterRepository.New(db.characters, app.identity)
    app.directory = NS.DirectoryRepository.New(db.directory, app.bus)
    app.directory:Prune(app.settings:Get("cacheRetentionDays"))
    app.contacts = NS.ContactsRepository.New(db.contacts, app.bus)
    app.watchList = NS.WatchList.New(db.watch, app.bus)
    app.reportRepository = NS.ReportRepository.New(db.reports)
    app.transport = NS.AddonTransport.New()
    app.bnet = NS.BattleNetFriends.New()
    app.gateway = NS.ChannelGateway.New(app.bus, NS.CHANNELS)
    app.presence = NS.ChannelPresence.New(app.bus, app.gateway, app.identity)

    -- Network
    app.codec = NS.MessageCodec.New()
    app.queue = NS.SendQueue.New(app.transport, NS.PREFIX, function() return app.gateway:ChannelId() end)
    app.broadcaster = NS.Broadcaster.New({ bus = app.bus, transport = app.transport, queue = app.queue,
        codec = app.codec, presence = app.presence, identity = app.identity, directory = app.directory,
        bnet = app.bnet, prefix = NS.PREFIX })

    -- Services
    app.policy = NS.AvailabilityPolicy.New(app.settings, app.catalog)
    app.scanner = NS.ProfileScanner.New(app.bus, app.characters, NS.ProfessionReader.New(app.catalog),
        { NS.ModernRecipeReader.New(app.catalog), NS.ClassicRecipeReader.New(app.catalog) })
    app.announcer = NS.AnnouncerService.New({ bus = app.bus, settings = app.settings, policy = app.policy,
        characters = app.characters, identity = app.identity, codec = app.codec, broadcaster = app.broadcaster,
        presence = app.presence })
    app.requester = NS.RequesterService.New({ bus = app.bus, codec = app.codec, broadcaster = app.broadcaster,
        identity = app.identity,
        directory = app.directory })
    app.responder = NS.ResponderService.New({ policy = app.policy, characters = app.characters,
        settings = app.settings, identity = app.identity, codec = app.codec, queue = app.queue })
    app.reports = NS.ReportService.New({ bus = app.bus, repository = app.reportRepository, contacts = app.contacts,
        directory = app.directory, settings = app.settings, identity = app.identity, codec = app.codec,
        broadcaster = app.broadcaster })
    app.toast = NS.Toast.New()
    app.tradeAlert = NS.TradeAlertService.New({ settings = app.settings, policy = app.policy,
        characters = app.characters, identity = app.identity, linkParser = app.linkParser,
        contacts = app.contacts, reports = app.reports, toast = app.toast })
    app.watch = NS.WatchService.New({ bus = app.bus, settings = app.settings, watchList = app.watchList,
        directory = app.directory, identity = app.identity, contacts = app.contacts, reports = app.reports,
        toast = app.toast })
    app.linkRelay = NS.LinkRelayService.New({ bus = app.bus, settings = app.settings, identity = app.identity,
        codec = app.codec, broadcaster = app.broadcaster, catalog = app.catalog, contacts = app.contacts,
        reports = app.reports })
    app.tradeRelay = NS.TradeRelayService.New({ bus = app.bus, settings = app.settings, identity = app.identity,
        codec = app.codec, broadcaster = app.broadcaster, catalog = app.catalog, contacts = app.contacts,
        reports = app.reports, linkRelay = app.linkRelay })
    app.demo = NS.DemoService.New(app.bus, app.directory, app.requester)
    app.autocomplete = NS.AutocompleteIndex.New({ bus = app.bus, characters = app.characters,
        directory = app.directory, watchList = app.watchList })

    app.dispatcher = NS.MessageDispatcher.New(app.codec, app.identity)
    app.dispatcher:Register("A", NS.AnnounceHandler.New(app.bus, app.catalog))
    app.dispatcher:Register("Q", NS.QueryHandler.New(app.responder))
    app.dispatcher:Register("R", NS.ReplyHandler.New(app.requester))
    app.dispatcher:Register("B", NS.ByeHandler.New(app.bus))
    app.dispatcher:Register("G", NS.ReagentsHandler.New(app.requester))
    app.dispatcher:Register("N", NS.PeersHandler.New(app.presence))
    app.dispatcher:Register("T", app.tradeRelay)
    app.dispatcher:Register("K", app.linkRelay)
    app.dispatcher:Register("C", NS.CooldownsHandler.New(app.directory))
    app.dispatcher:Register("L", NS.TradeLinkHandler.New(app.directory, app.catalog))
    for _, kind in ipairs({ "S", "U", "D" }) do app.dispatcher:Register(kind, app.reports) end
    -- Blocked and blacklisted players are not heard, except a blacklisted player's answer
    -- to the reports about them.
    app.dispatcher:SetGuard(function(context, msg)
        if app.contacts:IsBlocked(context.sender) then return false end
        return msg.type == "D" or not app.reports:IsBlacklisted(context.sender)
    end)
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
    app.registry:Register(NS.TradeLinkCollector.New(app.bus, app.identity, app.linkParser, app.catalog, app.languageGuesser))
    app.registry:Register(NS.ChatAdCollector.New(app.bus, app.identity, app.linkParser, app.catalog, app.languageGuesser))
    app.registry:Register(NS.GuildCollector.New(app.bus, app.identity, app.catalog))
    app.usedInBridge = NS.UsedInBridgeCollector.New(app.bus, app.identity, app.catalog, app.transport)
    app.registry:Register(app.usedInBridge)
    app.registry:Register(NS.ArtisanNetworkCollector.New(app.bus, app.identity, app.catalog, app.transport))

    BuildUI(app)
    RegisterCommands(app)

    -- Other addons' saved variables (UsedInDB) are loaded by login: start the sources then.
    NS.RegisterModule({
        PLAYER_LOGIN = function()
            app.registry:ApplyAll()
            if app.settingsPanel:IsSupported() then NS.SafeCall(app.settingsPanel.Build, app.settingsPanel) end
            app.minimapButton:Create()
            app.dataBroker:Create()
            app.tooltipHook:Install()
            app.welcome:PLAYER_LOGIN()
        end,
    })
end

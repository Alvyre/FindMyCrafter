-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- FindMyCrafter: namespace helpers, class helper, game event routing, slash commands.
-- Every other file builds on what this one defines; Bootstrap.lua wires the objects.

local ADDON, NS = ...
local L = NS.L

NS.VERSION = "0.3.10"
NS.DEBUG = false

function NS.Print(fmt, ...)
    print(string.format("|cffe6b34dFindMyCrafter|r : " .. fmt, ...))
end

function NS.Debug(fmt, ...)
    if NS.DEBUG then NS.Print("|cff999999" .. fmt .. "|r", ...) end
end

-- Runs fn without ever breaking the game UI if the addon errors.
function NS.SafeCall(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then NS.Print("|cffff4040%s|r", string.format(L.ERROR, tostring(err))) end
    return ok, err
end

-- Minimal class helper: Class.New(...) creates an instance and calls its Init(...).
-- A class can extend another one: NS.Class(Base).
function NS.Class(base)
    local cls = {}
    cls.__index = cls
    if base then setmetatable(cls, { __index = base }) end
    cls.New = function(...)
        local instance = setmetatable({}, cls)
        if instance.Init then instance:Init(...) end
        return instance
    end
    return cls
end

-- Returns true if v is a Midnight "secret value" that addons can't read.
function NS.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) == true
end

-- Returns a function that runs fn once, `delay` seconds after the last call (Debounce).
function NS.Debounce(delay, fn)
    local generation = 0
    return function(...)
        generation = generation + 1
        local mine, args, n = generation, { ... }, select("#", ...)
        C_Timer.After(delay, function()
            if mine == generation then NS.SafeCall(fn, unpack(args, 1, n)) end
        end)
    end
end

-- Is `name` (bare or "Name-Realm") in our guild? Reads the roster, cached 60 seconds.
local guildCache, guildCacheAt = {}, -math.huge
function NS.IsGuildMember(name)
    if type(name) ~= "string" or not (IsInGuild and IsInGuild()) or not GetGuildRosterInfo then return false end
    if GetTime() - guildCacheAt > 60 then
        guildCache, guildCacheAt = {}, GetTime()
        for i = 1, (GetNumGuildMembers and GetNumGuildMembers() or 0) do
            local full = GetGuildRosterInfo(i)
            if type(full) == "string" and not NS.IsSecret(full) then
                guildCache[full] = true
                guildCache[full:match("^(.-)%-") or full] = true
            end
        end
    end
    return guildCache[name] == true or guildCache[name:match("^(.-)%-") or name] == true
end

-- Shallow copy of a list.
function NS.CopyList(list)
    local out = {}
    for i, v in ipairs(list or {}) do out[i] = v end
    return out
end

---------------------------------------------------------------------------
-- Game events: a module exposes methods named after the events it handles
-- (FlyIdle pattern). Methods found on the instance or on its class chain count.
---------------------------------------------------------------------------
local events = CreateFrame("Frame")
local modules = {}

local function EventNames(mod)
    local names, seen = {}, {}
    local t = mod
    while type(t) == "table" do
        for key, value in pairs(t) do
            if type(value) == "function" and type(key) == "string" and key:match("^[A-Z][A-Z0-9_]+$")
                and key ~= "New" and not seen[key] then
                seen[key] = true
                names[#names + 1] = key
            end
        end
        local meta = getmetatable(t)
        t = meta and meta.__index
        if type(t) ~= "table" then break end
    end
    return names
end

function NS.RegisterModule(mod)
    modules[#modules + 1] = mod
    for _, name in ipairs(EventNames(mod)) do
        -- An event the client doesn't know raises an error: ignore it.
        pcall(events.RegisterEvent, events, name)
    end
    return mod
end

events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" and ... == ADDON then
        if NS.Bootstrap then NS.SafeCall(NS.Bootstrap) end
    end
    for _, mod in ipairs(modules) do
        local handler = mod[event]
        if handler then NS.SafeCall(handler, mod, ...) end
    end
end)

---------------------------------------------------------------------------
-- Slash commands (Command pattern): each command registers itself by name.
---------------------------------------------------------------------------
local commands = {}

function NS.RegisterCommand(names, fn)
    for _, name in ipairs(names) do commands[name] = fn end
end

local function RunCommand(msg)
    local text = strtrim and strtrim(msg or "") or (msg or "")
    local name, rest = text:match("^(%S*)%s*(.-)$")
    name = (name or ""):lower()
    local fn = commands[name]
    if fn then
        fn(rest)
    else
        NS.Print(L.USAGE)
    end
end

SLASH_FINDMYCRAFTER1 = "/fmc"
SLASH_FINDMYCRAFTER2 = "/findmycrafter"
SLASH_FINDMYCRAFTER3 = "/artisans"
SlashCmdList.FINDMYCRAFTER = function(msg) NS.SafeCall(RunCommand, msg) end

-- Click on the addon compartment icon (AddonCompartmentFunc in the TOC):
-- left click = window, right click = options.
function FindMyCrafter_OnAddonCompartmentClick(_, button)
    local app = NS.app
    if not app then return end
    if button == "RightButton" then
        app.settingsPanel:Open()
    else
        app.mainWindow:Toggle()
    end
end

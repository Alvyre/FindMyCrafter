-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- PlayerIdentity: player names as keys (Adapter over the name and realm APIs).
-- Same rules as UsedIn's Comm.lua: "Name-Realm" with the realm stripped of spaces and
-- hyphens, so a player has one key whether seen on a channel, a whisper or a link.
-- Forever names can hold a space ("First Last") and Forever can have no realm name.

local ADDON, NS = ...

local PlayerIdentity = NS.Class()
NS.PlayerIdentity = PlayerIdentity

local MAX_NAME = 48

function PlayerIdentity:MyRealm()
    local realm = GetNormalizedRealmName and GetNormalizedRealmName()
    if not realm or realm == "" then realm = GetRealmName and GetRealmName() or "" end
    return (realm:gsub("[%s%-]", ""))
end

-- Returns the key ("Name-Realm", or "Name" when there is no realm) and the bare name.
function PlayerIdentity:Normalize(full)
    if type(full) ~= "string" or NS.IsSecret(full) then return nil end
    local name, realm = full:match("^(.-)%-(.*)$")
    if not name then name, realm = full, "" end
    realm = realm:gsub("[%s%-]", "")
    if realm == "" then realm = self:MyRealm() end
    if realm == "" then return name, name end
    return string.format("%s-%s", name, realm), name
end

-- Our own name. UnitName can give only the first name on Forever ("Maze" for
-- "Maze Kean"): take the longest name the game gives.
function PlayerIdentity:MyName()
    local short = UnitName and UnitName("player") or ""
    local full = GetUnitName and GetUnitName("player", false) or ""
    full = full:match("^(.-)%-") or full
    return #full > #short and full or short
end

function PlayerIdentity:MyKey()
    return (self:Normalize(self:MyName()))
end

function PlayerIdentity:IsMe(sender)
    local key, name = self:Normalize(sender)
    if not key then return false end
    return key == self:MyKey() or name == self:MyName() or name == (UnitName and UnitName("player"))
end

-- A name received from another player: kept only if it looks like a character name.
-- No "|" (escape codes: colors, textures, links), no control or separator characters.
function PlayerIdentity:CleanName(name)
    if type(name) ~= "string" or NS.IsSecret(name) or #name < 2 or #name > MAX_NAME then return nil end
    if name:find("[%c|;,/:]") then return nil end
    return name
end

function PlayerIdentity:CleanClass(class)
    return type(class) == "string" and #class <= 20 and class:match("^%u+$") or nil
end

function PlayerIdentity:MyClass()
    local _, class = UnitClass("player")
    return class
end

-- "A" (Alliance), "H" (Horde) or "N" (neutral, unknown): sent in messages so that each
-- side only lists crafters it can trade with.
local FACTIONS = { Alliance = "A", Horde = "H" }
function PlayerIdentity:MyFaction()
    local faction = UnitFactionGroup and UnitFactionGroup("player")
    return FACTIONS[faction] or "N"
end

-- Can two factions trade? Unknown ("N" or nil) never blocks.
function PlayerIdentity:SameSide(faction)
    local mine = self:MyFaction()
    return faction == nil or faction == "" or faction == "N" or mine == "N" or faction == mine
end

function PlayerIdentity:CurrentZone()
    local zone = GetRealZoneText and GetRealZoneText() or ""
    if NS.IsSecret(zone) then return "" end
    return zone
end

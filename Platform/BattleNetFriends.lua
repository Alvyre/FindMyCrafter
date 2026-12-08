-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- BattleNetFriends: Battle.net friends in game on WoW, as whisper targets. A target is
-- "Name-Realm" when the game gives the character name, else "bn:<game account id>"
-- (AddonTransport sends those with BNSendGameData). Same reading as UsedIn's Comm.lua:
-- every game account of a friend, and wowProjectID 0 accepted (seen on Forever).

local ADDON, NS = ...

local BattleNetFriends = NS.Class()
NS.BattleNetFriends = BattleNetFriends

local MAX_TARGETS = 20

function BattleNetFriends:Init()
end

local function GameAccounts(index)
    local games = {}
    local n = C_BattleNet.GetFriendNumGameAccounts and C_BattleNet.GetFriendNumGameAccounts(index) or 0
    for j = 1, n do games[#games + 1] = C_BattleNet.GetFriendGameAccountInfo(index, j) end
    if n == 0 then
        local account = C_BattleNet.GetFriendAccountInfo(index)
        games[#games + 1] = account and account.gameAccountInfo
    end
    return games
end

local function IsOurGame(g)
    local project = g.wowProjectID
    return g.isOnline and g.clientProgram == (BNET_CLIENT_WOW or "WoW") and g.gameAccountID ~= nil
        and (not WOW_PROJECT_ID or not project or project == 0 or project == WOW_PROJECT_ID)
end

-- List of targets (see above), at most MAX_TARGETS.
function BattleNetFriends:Targets()
    local out = {}
    if not (BNGetNumFriends and C_BattleNet and C_BattleNet.GetFriendAccountInfo) then return out end
    for i = 1, (BNGetNumFriends() or 0) do
        for _, g in ipairs(GameAccounts(i)) do
            if g and IsOurGame(g) and #out < MAX_TARGETS then
                out[#out + 1] = NS.AddonTransport.BattleNetSender(g.gameAccountID)
            end
        end
    end
    return out
end

-- FindMyCrafter, Copyright (C) 2026 Romain
-- This program is free software: you can redistribute it and/or modify it under the terms of
-- the GNU General Public License as published by the Free Software Foundation, either version 3
-- of the License, or (at your option) any later version. It comes WITHOUT ANY WARRANTY.
-- See the LICENSE file.

-- Base36: compact numbers for addon messages (same encoding as UsedIn).

local ADDON, NS = ...

local Base36 = {}
NS.Base36 = Base36

local DIGITS = "0123456789abcdefghijklmnopqrstuvwxyz"
local MAX = 2 ^ 31

function Base36.Encode(n)
    n = math.floor(tonumber(n) or 0)
    if n <= 0 then return "0" end
    local out = {}
    while n > 0 do
        local d = n % 36
        table.insert(out, 1, DIGITS:sub(d + 1, d + 1))
        n = math.floor(n / 36)
    end
    return table.concat(out)
end

-- Returns nil for anything that is not a base 36 number in range.
function Base36.Decode(s)
    if type(s) ~= "string" or s == "" or #s > 7 or s:find("[^0-9a-z]") then return nil end
    local n = tonumber(s, 36)
    if not n or n >= MAX then return nil end
    return n
end

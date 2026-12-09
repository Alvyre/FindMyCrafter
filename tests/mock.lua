-- Mock WoW Forever client for the FindMyCrafter tests (Lua 5.1): frames, events, timers,
-- chat channels and addon messages, just enough to load every file of the addon.
-- SENT records each SendAddonMessage call; CHANNEL_DELIVERS says whether the hidden
-- channel delivers addon messages (Forever stopped doing it in November 2026).

-- Stub: anything goes (Settings and other UI plumbing we don't test).
local Stub
Stub = setmetatable({}, {
    __index = function() return Stub end,
    __call = function() return Stub end,
})
STUB = Stub

-- Time and timers -----------------------------------------------------------------
NOW = 1000
TIMERS = {}
function GetTime() return NOW end
function time() return 1700000000 + math.floor(NOW) end
C_Timer = {
    After = function(d, fn) table.insert(TIMERS, { at = NOW + d, fn = fn }) end,
    NewTicker = function(d, fn, n)
        local t = { cancelled = false }
        function t:Cancel() self.cancelled = true end
        function t:IsCancelled() return self.cancelled end
        local runs = 0
        local function tick()
            if t.cancelled then return end
            runs = runs + 1
            if n and runs > n then return end
            fn(t)
            table.insert(TIMERS, { at = NOW + d, fn = tick })
        end
        table.insert(TIMERS, { at = NOW + d, fn = tick })
        return t
    end,
}
function Advance(dt)
    local limit = NOW + dt
    local guard = 0
    while guard < 20000 do
        guard = guard + 1
        table.sort(TIMERS, function(a, b) return a.at < b.at end)
        local t = TIMERS[1]
        if not t or t.at > limit then break end
        table.remove(TIMERS, 1)
        if t.at > NOW then NOW = t.at end
        t.fn()
    end
    NOW = limit
end

-- Widgets -------------------------------------------------------------------------
WIDGETS = {}
local EVENTS = {}  -- list of { frame, event }
local Widget = {}
local NUMERIC = { GetFrameLevel = 1, GetWidth = 30, GetHeight = 20, GetStringWidth = 50, GetEffectiveScale = 1,
    GetLeft = 0, GetTop = 0, GetRight = 0, GetBottom = 0, GetVerticalScroll = 0, GetNumPoints = 0, GetID = 0 }
local wmeta = {
    __index = function(_, k)
        local m = Widget[k]
        if m then return m end
        if NUMERIC[k] then return function() return NUMERIC[k] end end
        if type(k) == "string" and k:match("^%u") then return function() return nil end end
        return nil
    end,
}
local function NewWidget(kind, parent, name)
    local w = setmetatable({ _kind = kind, _parent = parent, _shown = true, _scripts = {}, _hooks = {} }, wmeta)
    table.insert(WIDGETS, w)
    if name then _G[name] = w end
    return w
end
function Widget:Show() self._shown = true; local s = self._scripts.OnShow; if s then s(self) end end
function Widget:Hide() local was = self._shown; self._shown = false; if was and self._scripts.OnHide then self._scripts.OnHide(self) end end
function Widget:SetShown(v) if v then self:Show() else self:Hide() end end
function Widget:IsShown() return self._shown end
function Widget:IsVisible()
    local w = self
    while w do if not w._shown then return false end w = w._parent end
    return true
end
function Widget:GetParent() return self._parent end
function Widget:SetParent(p) self._parent = p end
function Widget:GetChildren()
    local out = {}
    for _, w in ipairs(WIDGETS) do if w._parent == self and w._kind ~= "Texture" and w._kind ~= "FontString" then out[#out + 1] = w end end
    return unpack(out)
end
function Widget:SetText(t) self._text = t end
function Widget:GetText() return self._text end
function Widget:SetFormattedText(f, ...) self._text = string.format(f, ...) end
function Widget:SetChecked(v) self._checked = v and true or false end
function Widget:GetChecked() return self._checked end
function Widget:SetEnabled(v) self._enabled = v end
function Widget:Enable() self._enabled = true end
function Widget:Disable() self._enabled = false end
function Widget:IsEnabled() return self._enabled ~= false end
function Widget:SetScript(n, f) self._scripts[n] = f end
function Widget:GetScript(n) return self._scripts[n] end
function Widget:HookScript(n, f) self._hooks[n] = self._hooks[n] or {}; table.insert(self._hooks[n], f) end
function Widget:RunScript(n, ...)
    local s = self._scripts[n]; if s then s(self, ...) end
    for _, h in ipairs(self._hooks[n] or {}) do h(self, ...) end
end
function Widget:RegisterEvent(e) table.insert(EVENTS, { self, e }) end
function Widget:UnregisterEvent(e) for i = #EVENTS, 1, -1 do if EVENTS[i][1] == self and EVENTS[i][2] == e then table.remove(EVENTS, i) end end end
function Widget:CreateTexture(name) return NewWidget("Texture", self, name) end
function Widget:CreateFontString(name) return NewWidget("FontString", self, name) end
function Widget:GetFontString() self._fs = self._fs or NewWidget("FontString", self); return self._fs end
function Widget:SetFocus() self._focus = true end
function Widget:SetSize(w, h) self._w, self._h = w, h end
function Widget:ClearFocus() self._focus = false end
function Widget:HasFocus() return self._focus end
function Widget:GetName() return nil end
function Widget:GetObjectType() return self._kind end
function Widget:GetCenter() return 0, 0 end
function Widget:GetSize() return 30, 20 end
function CreateFrame(kind, name, parent, template)
    local w = NewWidget(kind, parent, name)
    if template and template:find("UIPanelScrollFrameTemplate") then w.ScrollBar = NewWidget("Slider", w) end
    if template and template:find("BasicFrameTemplate") then w.TitleText = NewWidget("FontString", w); w.CloseButton = NewWidget("Button", w) end
    if template and template:find("UICheckButtonTemplate") then w.Text = NewWidget("FontString", w); w.text = w.Text end
    return w
end
function FireEvent(event, ...)
    local list = {}
    for _, r in ipairs(EVENTS) do if r[2] == event then table.insert(list, r[1]) end end
    for _, f in ipairs(list) do
        local s = f._scripts.OnEvent
        if s then s(f, event, ...) end
    end
end
function hooksecurefunc(a, b, c)
    local tbl, name, fn = a, b, c
    if type(a) == "string" then tbl, name, fn = _G, a, b end
    local orig = tbl[name] or function() end
    tbl[name] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end
end

UIParent = NewWidget("Frame")
Minimap = NewWidget("Frame", UIParent)
GameTooltip = NewWidget("GameTooltip", UIParent, "GameTooltip")
function GameTooltip:AddLine() end
function GameTooltip:SetOwner() end
NUM_CHAT_WINDOWS = 1
ChatFrame1 = NewWidget("ScrollingMessageFrame", UIParent)
RAID_CLASS_COLORS = setmetatable({}, { __index = function(_, k) return { colorStr = "ffffffff", r = 1, g = 1, b = 1 } end })

-- Player ------------------------------------------------------------------------------
PLAYER = { name = "Alvyre", realm = "", class = "MAGE", zone = "Stormwind", guild = false, instance = false,
    faction = "Alliance", afk = false, combat = false, group = nil, npc = nil, lockdown = false }
function UnitFactionGroup() return PLAYER.faction end
function UnitIsAFK() return PLAYER.afk end
function InCombatLockdown() return PLAYER.combat end
function IsInGroup() return PLAYER.group ~= nil end
function IsInRaid() return PLAYER.group == "RAID" end
GUILD_ROSTER = {}
function GetNumGuildMembers() return #GUILD_ROSTER end
function GetGuildRosterInfo(i) return GUILD_ROSTER[i] end
function UnitName(u) if u == "player" then return PLAYER.name end if u == "NPC" then return PLAYER.npc end end
function GetUnitName(u) if u == "player" then return PLAYER.name end end
function UnitClass() return "Mage", PLAYER.class end
function GetNormalizedRealmName() return PLAYER.realm end
function GetRealmName() return PLAYER.realm end
function GetRealZoneText() return PLAYER.zone end
function IsInInstance() return PLAYER.instance end
function IsInGuild() return PLAYER.guild end
function GetLocale() return "frFR" end
function GetPlayerInfoByGUID() return nil end

-- Professions: Tailoring 150/300, Enchanting 120/300.
SKILLS = { { skillID = 197, rank = 150, maxRank = 300, isHeader = false, name = "Tailoring" },
    { skillID = 333, rank = 120, maxRank = 300, isHeader = false, name = "Enchanting" } }
C_SkillInfo = { GetNumSkillLines = function() return #SKILLS end, GetSkillLineInfo = function(i) return SKILLS[i] end }
function GetProfessions() return 1, 2 end
function GetProfessionInfo(i)
    local s = SKILLS[i]
    return s.name, nil, s.rank, s.maxRank, 0, 0, s.skillID
end
C_TradeSkillUI = {}
C_Spell = { GetSpellName = function(id) return string.format("Spell %d", id) end }
BAG_COUNTS = {}
C_Item = { GetItemNameByID = function(id) return string.format("Item %d", id) end,
    GetItemInfo = function(id) return string.format("Item %d", id), string.format("|cff1eff00|Hitem:%d::::|h[Item %d]|h|r", id, id) end,
    GetItemCount = function(id) return BAG_COUNTS[id] or 0 end }
TOOLTIP_POST = {}
TooltipDataProcessor = { AddTooltipPostCall = function(kind, fn) table.insert(TOOLTIP_POST, fn) end }
BNET_FRIENDS = {}   -- list of { gameAccountID, characterName }
BNET_SENT = {}
BNET_CLIENT_WOW = "WoW"
function BNGetNumFriends() return #BNET_FRIENDS end
function BNSendGameData(id, prefix, text) table.insert(BNET_SENT, { id = id, text = text }) end
C_BattleNet = {
    GetFriendNumGameAccounts = function() return 1 end,
    GetFriendGameAccountInfo = function(i) local f = BNET_FRIENDS[i]; return { isOnline = true, clientProgram = "WoW", gameAccountID = f.gameAccountID, characterName = f.characterName } end,
    GetFriendAccountInfo = function() return {} end,
    GetGameAccountInfoByID = function(id) for _, f in ipairs(BNET_FRIENDS) do if f.gameAccountID == id then return { characterName = f.characterName } end end end,
}
C_ClassColor = { GetClassColor = function() return { WrapTextInColorCode = function(_, t) return t end } end }

-- Chat channels and addon messages --------------------------------------------------
JOINED = {}             -- channel name -> number
CHANNEL_MEMBERS = {}    -- names listed by ListChannelByName
CHANNEL_DELIVERS = false
SENT = {}               -- { prefix, text, chatType, target }
Enum = { SendAddonMessageResult = { Success = 0, AddonMessageThrottle = 3, ChannelThrottle = 8 },
    TooltipDataType = { Item = 0 }, CraftingReagentType = { Basic = 1 } }
function JoinTemporaryChannel(name)
    JOINED[name] = 5
    C_Timer.After(0.5, function() FireEvent("CHAT_MSG_CHANNEL_NOTICE", "YOU_JOINED", "", "", "5. " .. name, "", "", 0, 5, name) end)
end
function GetChannelName(name) return JOINED[name] or 0, JOINED[name] and name or nil end
function ListChannelByName(name)
    C_Timer.After(0.2, function()
        FireEvent("CHAT_MSG_CHANNEL_LIST", table.concat(CHANNEL_MEMBERS, ", "), "", "", "5. " .. name, "", "", 0, 5, name)
    end)
end
function ChatFrame_RemoveChannel() end
FILTERS = {}
function ChatFrame_AddMessageEventFilter(event, fn) FILTERS[event] = fn end
C_ChatInfo = {
    InChatMessagingLockdown = function() return PLAYER.lockdown end,
    RegisterAddonMessagePrefix = function() return true end,
    SendAddonMessage = function(prefix, text, chatType, target)
        table.insert(SENT, { prefix = prefix, text = text, chatType = chatType, target = target })
        if chatType == "CHANNEL" and CHANNEL_DELIVERS then
            C_Timer.After(0.1, function() FireEvent("CHAT_MSG_ADDON", prefix, text, "CHANNEL", PLAYER.name) end)
        end
        return 0
    end,
}
function Receive(text, chatType, sender) FireEvent("CHAT_MSG_ADDON", "FindMyCrafter", text, chatType, sender) end
function SentOf(chatType, kind)
    local out = {}
    for _, m in ipairs(SENT) do
        if (not chatType or m.chatType == chatType) and (not kind or m.text:sub(1, 1) == kind) then out[#out + 1] = m end
    end
    return out
end

-- Misc globals ---------------------------------------------------------------------
Settings = Stub
SettingsPanel = NewWidget("Frame", UIParent)
SlashCmdList = {}
function issecretvalue() return false end
function ChatEdit_InsertLink() return false end
WHISPER_OPEN = {}
local editBox = { Insert = function(_, t) WHISPER_OPEN.text = t end }
function ChatFrame_SendTell(name) WHISPER_OPEN = { target = name } end
function ChatEdit_GetActiveWindow() return editBox end
function PlaySound() end
SOUNDKIT = Stub
STANDARD_TEXT_FONT = "font"
UISpecialFrames = {}
strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
PRINTED = {}
function print(...) local t = {} for i = 1, select("#", ...) do t[i] = tostring(select(i, ...)) end table.insert(PRINTED, table.concat(t, " ")) end
tinsert, tremove = table.insert, table.remove

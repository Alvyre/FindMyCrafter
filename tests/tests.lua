-- Targeted tests: protocol, directory rules, delivery modes and the query/reply flow.
local ns = ADDON_NS
local results, failed = {}, 0
local function check(name, ok, detail)
    if not ok then failed = failed + 1 end
    table.insert(results, string.format("%s %s%s", ok and "PASS" or "FAIL", name, detail ~= nil and (" (" .. tostring(detail) .. ")") or ""))
end

FireEvent("ADDON_LOADED", "FindMyCrafter")
FireEvent("PLAYER_LOGIN")
FireEvent("PLAYER_ENTERING_WORLD")
Advance(20)
local app = ns.app

-- 1. Base36 -------------------------------------------------------------------------
local B = ns.Base36
local okRound = true
for _, n in ipairs({ 0, 1, 35, 36, 197, 12345, 9999999 }) do
    if B.Decode(B.Encode(n)) ~= n then okRound = false end
end
check("base36 round trip", okRound)
check("base36 rejects junk", B.Decode("!!") == nil and B.Decode("") == nil)

-- 2. Codec ----------------------------------------------------------------------------
local codec = app.codec
local announce = { type = "A", languages = { "frFR", "enUS" }, zone = "Stormwind", classFile = "MAGE",
    professions = { [197] = { level = 150, maxLevel = 300 }, [333] = { level = 120, maxLevel = 300 } } }
local texts = codec:Encode(announce)
local back = codec:Decode(texts[1])
check("announce round trip", #texts == 1 and back.type == "A" and back.professions[197].level == 150
    and back.languages[2] == "enUS" and back.zone == "Stormwind" and back.classFile == "MAGE", texts[1])

local recipes = {}
for i = 1, 120 do recipes[i] = { recipeID = 100000 + i, itemID = 20000 + i } end
local replies = codec:Encode({ type = "R", queryId = 77, languages = { "frFR" }, skillLineID = 197, level = 150, recipes = recipes })
local total, maxLen, allDecode = 0, 0, true
for _, t in ipairs(replies) do
    maxLen = math.max(maxLen, #t)
    local m = codec:Decode(t)
    if not m or m.queryId ~= 77 then allDecode = false else total = total + #m.recipes end
end
check("long reply split under 250 bytes", #replies > 1 and maxLen <= 250, string.format("%d parts, max %d", #replies, maxLen))
check("every part decodes on its own", allDecode and total == 120, total)
local q = codec:Decode(codec:Encode({ type = "Q", queryId = 5, kind = "text", value = "bottes; |cffff0000rouges" })[1])
check("query text cleaned", q and q.value == "bottes rouges", q and q.value)
check("unknown protocol version ignored", codec:Decode("A;2;frFR;;MAGE;5h:46:8c") == nil)
check("reply without profession ignored", codec:Decode("R;1;5;frFR;;1:2") == nil)
check("utf8 truncation keeps whole characters", codec.TruncateUtf8("ééé", 5) == "éé")

-- 3. Directory -------------------------------------------------------------------------
local dir = app.directory
dir:Observe({ key = "Bob", name = "Bob", source = "chat", professions = { [164] = { level = 0 } }, knownItems = { [2000] = 0 } })
dir:Observe({ key = "Bob", name = "Bob", source = "addon", languages = { "enUS" }, replaceProfessions = true,
    professions = { [164] = { level = 250, maxLevel = 300 } } })
check("addon data replaces chat data", dir:Get("Bob").source == "addon" and dir:Get("Bob").professions[164].level == 250)
dir:Observe({ key = "Bob", name = "Bob", source = "chat", languages = { "deDE" }, professions = { [171] = { level = 0 } } })
check("chat never overwrites addon data", dir:Get("Bob").languages[1] == "enUS" and dir:Get("Bob").professions[171] == nil)
check("chat still adds known items", dir:Get("Bob").knownItems[2000] ~= nil)
dir:MarkOptedOut("Bob")
dir:Observe({ key = "Bob", name = "Bob", source = "chat", professions = { [164] = { level = 0 } } })
check("opted-out crafter not re-created from chat", dir:Get("Bob").optedOut == true and dir:Count() == 0)
check("query skips opted-out crafters", #dir:Query({}) == 0)
dir:Observe({ key = "Old", name = "Old", source = "guild", professions = { [164] = { level = 1 } } })
dir:Get("Old").lastSeen = time() - 11 * 86400
check("prune drops entries older than the retention", dir:Prune(10) >= 1 and dir:Get("Old") == nil)

-- 4. Link parsing and chat ads ------------------------------------------------------
local lp = app.linkParser
local pq = lp:ParseQuery("|cff1eff00|Hitem:14154::::|h[Robe of the Void]|h|r")
check("item link parsed", pq and pq.kind == "item" and pq.value == 14154)
local tl = lp:TradeLinks("|cffffd000|Htrade:Player-1-00AB:3908:197|h[Couture]|h|r")
check("trade link parsed", tl[1] and tl[1].skillLineID == 197 and tl[1].spellID == 3908)
local chatAd
for _, c in ipairs(app.registry:All()) do if c.Analyze then chatAd = c end end
check("crafter ad detected", chatAd and chatAd:Analyze("Tailleur dispo, je craft vos sacs !") ~= nil)
check("buyer ad ignored", chatAd and chatAd:Analyze("WTB tailoring craft, who can make bags?") == nil)

-- 5. Delivery modes -----------------------------------------------------------------
check("starts in whisper mode", app.broadcaster:Mode() == "whisper")
check("echo probe sent on the channel", #SentOf("CHANNEL", "P") == 1)
Advance(20)
check("no echo: stays in whisper mode", app.broadcaster:Mode() == "whisper")

CHANNEL_MEMBERS = { "*Alvyre", "Bob", "Carla", "Dan" }
app.presence:AskList()
Advance(1)
check("channel members become peers, without us", app.presence:Count() == 3, app.presence:Count())
Advance(40)   -- past the first scheduled announce
SENT = {}
PLAYER.guild = true
app.announcer:Announce()
Advance(10)
local whisperedA = SentOf("WHISPER", "A")
check("whisper mode: announce whispered to each peer", #whisperedA == 3, #whisperedA)
check("whisper mode: one guild copy", #SentOf("GUILD", "A") == 1)
PLAYER.guild = false

FireEvent("CHAT_MSG_CHANNEL_JOIN", "", "Eve", "", "5. " .. app.gateway.name, "", "", 0, 5, app.gateway.name)
Advance(5)
local welcome = SentOf("WHISPER", "A")
check("newcomer gets a welcome announce", welcome[#welcome].target == "Eve")
FireEvent("CHAT_MSG_CHANNEL_LEAVE", "", "Eve", "", "5. " .. app.gateway.name, "", "", 0, 5, app.gateway.name)
check("leaver removed from peers", app.presence:Count() == 3)

CHANNEL_DELIVERS = true
SENT = {}
app.broadcaster:Probe()
Advance(5)
check("echo received: channel mode", app.broadcaster:Mode() == "channel")
SENT = {}
app.announcer:Announce()
Advance(5)
check("channel mode: one channel message, no whisper", #SentOf("CHANNEL", "A") == 1 and #SentOf("WHISPER") == 0)

-- 6. Responder ----------------------------------------------------------------------
app.characters:SetRecipes(197, { { recipeID = 3908, itemID = 2996, name = "Bolt of Linen Cloth" },
    { recipeID = 3914, itemID = 2569, name = "Linen Bag" } })
SENT = {}
Receive("Q;1;a;i;" .. B.Encode(2996), "CHANNEL", "Bob")
Advance(5)
local r = SentOf("WHISPER", "R")
local rm = r[1] and codec:Decode(r[1].text)
check("available crafter answers by whisper", #r == 1 and r[1].target == "Bob" and rm.recipes[1].recipeID == 3908)
SENT = {}
Receive("Q;1;a;i;" .. B.Encode(2996), "WHISPER", "Bob")
Advance(5)
check("same query answered once", #SentOf("WHISPER", "R") == 0)
Receive("Q;1;b;t;linen", "CHANNEL", "Carla")
Advance(5)
local rt = SentOf("WHISPER", "R")[1]
check("text query matches recipe names", rt and #codec:Decode(rt.text).recipes == 2)
app.settings:Set("hiddenProfessions", { [197] = true })
SENT = {}
Receive("Q;1;c;i;" .. B.Encode(2996), "CHANNEL", "Dan")
Advance(5)
check("hidden profession not offered", #SentOf("WHISPER", "R") == 0)
app.settings:Set("hiddenProfessions", {})
app.settings:Set("isAvailable", false)
Advance(3)
check("turning availability off sends a bye", #SentOf(nil, "B") >= 1)
SENT = {}
Receive("Q;1;d;i;" .. B.Encode(2996), "CHANNEL", "Dan")
Advance(5)
check("unavailable crafter stays silent", #SentOf("WHISPER", "R") == 0)
app.settings:Set("isAvailable", true)

-- 7. Requester ----------------------------------------------------------------------
SENT = {}
local asked = app.requester:Ask({ kind = "item", value = 2996 })
Advance(3)
local qm = SentOf("CHANNEL", "Q")[1]
local qd = qm and codec:Decode(qm.text)
check("query sent", asked and qd and qd.value == 2996)
check("second query blocked by the cooldown", app.requester:Ask({ kind = "item", value = 1 }) == false)
Receive(codec:Encode({ type = "R", queryId = qd.queryId, languages = { "deDE" }, skillLineID = 197, level = 260,
    recipes = { { recipeID = 3908, itemID = 2996 } } })[1], "WHISPER", "Hans")
local res = app.requester:Results()
check("reply listed with its language", res[1] and res[1].name == "Hans" and res[1].languages[1] == "deDE")
check("reply feeds the directory", dir:Get("Hans") and dir:Get("Hans").knownItems[2996] == 197)
Receive(codec:Encode({ type = "R", queryId = qd.queryId, languages = { "deDE" }, skillLineID = 197, level = 260,
    recipes = {} })[1], "CHANNEL", "Mallory")
check("reply on the channel ignored", dir:Get("Mallory") == nil)
Receive(codec:Encode({ type = "R", queryId = qd.queryId + 1, languages = { "deDE" }, skillLineID = 197, level = 1,
    recipes = {} })[1], "WHISPER", "Zed")
check("reply to another query ignored", #app.requester:Results() == 1)

-- 8. Instance: nothing sent -----------------------------------------------------------
PLAYER.instance = true
SENT = {}
app.announcer:Announce()
Advance(5)
check("no addon message inside an instance", #SENT == 0)
PLAYER.instance = false

-- 9. Slash commands -----------------------------------------------------------------
PRINTED = {}
SlashCmdList.FINDMYCRAFTER("probe")
local probeText = table.concat(PRINTED, "\n")
check("/fmc probe prints delivery and peers", probeText:find("canal caché", 1, true) ~= nil, #PRINTED)


-- 10. Faction -------------------------------------------------------------------------
local ann = codec:Decode(codec:Encode({ type = "A", languages = { "frFR" }, zone = "", classFile = "MAGE",
    faction = "H", note = "vos compos; pourboire libre", professions = { [164] = { level = 10, maxLevel = 75 } } })[1])
check("announce carries faction and cleaned note", ann.faction == "H" and ann.note == "vos compos pourboire libre", ann.note)
Receive(codec:Encode({ type = "A", languages = { "enUS" }, faction = "H", professions = { [164] = { level = 10 } } })[1], "WHISPER", "Hordie")
check("other faction announce ignored", dir:Get("Hordie") == nil)
Receive(codec:Encode({ type = "A", languages = { "enUS" }, faction = "A", note = "free", professions = { [164] = { level = 10 } } })[1], "WHISPER", "Ally")
check("same faction announce kept with note", dir:Get("Ally") and dir:Get("Ally").faction == "A" and dir:Get("Ally").note == "free")
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 900, kind = "item", value = 2996, faction = "H" })[1], "WHISPER", "Hordie")
Advance(5)
check("other faction query not answered", #SentOf("WHISPER", "R") == 0)

-- 11. Messaging lockdown ----------------------------------------------------------------
PLAYER.lockdown = true
SENT = {}
app.queue:Push("B;1", "GUILD", nil, ns.SendQueue.HIGH)
Advance(3)
check("nothing sent during messaging lockdown", #SENT == 0)
PLAYER.lockdown = false
Advance(3)
check("queue resumes after lockdown", #SENT == 1)

-- 12. Busy ------------------------------------------------------------------------------
PLAYER.afk = true
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 901, kind = "item", value = 2996, faction = "A" })[1], "WHISPER", "Ally")
app.announcer:Announce()
Advance(5)
check("busy: no answer and no announce", #SENT == 0)
PLAYER.afk = false

-- 13. Privacy ---------------------------------------------------------------------------
app.settings:Set("shareWith", "guild")
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 902, kind = "item", value = 2996 })[1], "WHISPER", "Stranger")
Advance(5)
check("guild only: stranger gets no answer", #SentOf("WHISPER", "R") == 0)
GUILD_ROSTER = { "Mate-Realm" }
PLAYER.guild = true
Receive(codec:Encode({ type = "Q", queryId = 903, kind = "item", value = 2996 })[1], "WHISPER", "Mate")
Advance(5)
check("guild only: guild mate answered", #SentOf("WHISPER", "R") == 1)
SENT = {}
app.announcer:Announce()
Advance(5)
check("guild only: announce goes to the guild only", #SentOf("GUILD", "A") == 1 and #SentOf("CHANNEL", "A") == 0 and #SentOf("WHISPER", "A") == 0)
PLAYER.guild = false
app.settings:Set("shareWith", "nobody")
Advance(3)
check("nobody: bye sent", #SentOf(nil, "B") >= 1)
app.settings:Set("shareWith", "everyone")
app.settings:Set("shareWith", "bogus")
check("invalid share setting refused", app.settings:Get("shareWith") == "everyone")

-- 14. Alts, reagents and cooldowns -----------------------------------------------------
ADDON_NS.app.characters.store["Altchar"] = { faction = "A", professions = { [171] = { level = 280, maxLevel = 300 } },
    recipes = { [17187] = { skillLineID = 171, itemID = 12360, name = "Transmute: Arcanite", hasCooldown = true, cooldownEnd = time() + 7200 } } }
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 904, kind = "item", value = 12360 })[1], "WHISPER", "Ally")
Advance(5)
check("alts off by default: no answer for an alt recipe", #SentOf("WHISPER", "R") == 0)
app.settings:Set("answerForAlts", true)
Receive(codec:Encode({ type = "Q", queryId = 905, kind = "item", value = 12360 })[1], "WHISPER", "Ally")
Advance(5)
local altReply = SentOf("WHISPER", "R")[1]
local ar = altReply and codec:Decode(altReply.text)
check("alts on: answer names the alt", ar and ar.alt == "Altchar" and ar.level == 280)
check("cooldown minutes sent", ar and ar.recipes[1].cooldownMinutes == 120, ar and ar.recipes[1].cooldownMinutes)
app.settings:Set("answerForAlts", false)
app.characters:SetRecipes(197, { { recipeID = 3908, itemID = 2996, name = "Bolt of Linen Cloth", reagents = { { itemID = 2589, count = 2 } } } })
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 906, kind = "item", value = 2996 })[1], "WHISPER", "Ally")
Advance(5)
local g = SentOf("WHISPER", "G")[1]
local gm = g and codec:Decode(g.text)
check("reagents sent after the reply", gm and gm.reagents[1].itemID == 2589 and gm.reagents[1].count == 2)

-- 15. Requester gets alt, cooldown and reagents ----------------------------------------
NOW = NOW + 10
app.requester:Ask({ kind = "item", value = 12360 })
Advance(3)
local q2 = codec:Decode(SentOf(nil, "Q")[#SentOf(nil, "Q")].text)
Receive(codec:Encode({ type = "R", queryId = q2.queryId, languages = { "frFR" }, skillLineID = 171, level = 300, faction = "A",
    alt = "Altiste", recipes = { { recipeID = 17187, itemID = 12360, cooldownMinutes = 0 } } })[1], "WHISPER", "Pierre")
Receive(codec:Encode({ type = "G", queryId = q2.queryId, recipeID = 17187, reagents = { { itemID = 12359, count = 1 } } })[1], "WHISPER", "Pierre")
local pr
for _, r in ipairs(app.requester:Results()) do if r.key == "Pierre" then pr = r end end
check("result keeps alt, cooldown and reagents", pr and pr.alt == "Altiste" and pr.cooldownMinutes == 0 and pr.reagents[1].itemID == 12359)

-- 16. Whisper pre-filled ---------------------------------------------------------------
ns.Widgets.Whisper("Pierre", "Salut")
check("whisper opens with text typed, not sent", WHISPER_OPEN.target == "Pierre" and WHISPER_OPEN.text == "Salut")

-- 17. Peers propagation and Battle.net -------------------------------------------------
Receive(codec:Encode({ type = "N", names = { "Remote One", "Remote Two" } })[1], "WHISPER", "Ally")
local peers = {}
for _, n in ipairs(app.presence:Peers()) do peers[n] = true end
check("names from N join the peers", peers["Remote One"] and peers["Remote Two"])
BNET_FRIENDS = { { gameAccountID = 77, characterName = "" }, { gameAccountID = 78, characterName = "Buddy" } }
app.broadcaster:SetMode("whisper")
SENT, BNET_SENT = {}, {}
app.announcer:Announce()
Advance(80)
check("whisper mode reaches Battle.net friends", #BNET_SENT >= 1 and BNET_SENT[1].id == 77)
local toBuddy = false
for _, m in ipairs(SentOf("WHISPER", "A")) do if m.target == "Buddy" then toBuddy = true end end
check("Battle.net friend with a name gets a normal whisper", toBuddy)
SENT = {}
FireEvent("BN_CHAT_MSG_ADDON", "FindMyCrafter", codec:Encode({ type = "Q", queryId = 907, kind = "item", value = 2996 })[1], "WHISPER", 77)
Advance(5)
check("hidden Battle.net friend answered through Battle.net", #BNET_SENT >= 1 and BNET_SENT[#BNET_SENT].text:sub(1, 1) == "G" or BNET_SENT[#BNET_SENT].text:sub(1, 1) == "R")
BNET_FRIENDS = {}
app.broadcaster:SetMode("channel")
PLAYER.group = "PARTY"
app.broadcaster:SetMode("whisper")
SENT = {}
app.announcer:Announce()
Advance(80)
check("whisper mode copies to the group", #SentOf("PARTY", "A") == 1)
PLAYER.group = nil
app.broadcaster:SetMode("channel")

-- 18. Favorites and local block --------------------------------------------------------
app.contacts:Set("blocked", "Pierre", true)
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 908, kind = "item", value = 2996 })[1], "WHISPER", "Pierre")
Advance(5)
check("blocked player's query ignored", #SentOf("WHISPER", "R") == 0)
local vis = app.mainWindow and true
app.contacts:Set("favorites", "Pierre", true)
check("favorite unblocks", not app.contacts:IsBlocked("Pierre") and app.contacts:IsFavorite("Pierre"))

-- 19. Thief reports ---------------------------------------------------------------------
local rs = app.reports
local ok, why = rs:Report("Thief", 2)
check("report refused without a trade", not ok and why == "REPORT_NO_TRADE")
PLAYER.npc = "Thief"
FireEvent("TRADE_SHOW")
SENT = {}
ok = rs:Report("Thief", 2)
Advance(5)
local sm = SentOf(nil, "S")[1]
check("report sent after a trade", ok and sm and codec:Decode(sm.text).reports[1].target == "Thief")
check("second report on the same player refused", select(2, rs:Report("Thief", 1)) == "REPORT_ALREADY")
local today = math.floor(time() / 86400)
local function reportFrom(author, target, reason)
    Receive(codec:Encode({ type = "S", reports = { { target = target, reason = reason or 1, day = today } } })[1], "WHISPER", author)
end
reportFrom("New1", "Scammer"); reportFrom("New2", "Scammer"); reportFrom("New3", "Scammer")
check("authors seen for less than 3 days weigh nothing", rs:Score("Scammer") == 0 and not rs:IsBlacklisted("Scammer"))
NOW = NOW + 4 * 86400
check("after 3 days their reports count", rs:Score("Scammer") == 3 and rs:IsBlacklisted("Scammer"))
SENT = {}
Receive(codec:Encode({ type = "Q", queryId = 909, kind = "item", value = 2996 })[1], "WHISPER", "Scammer")
Advance(5)
check("blacklisted player's query ignored", #SentOf("WHISPER", "R") == 0)
Receive(codec:Encode({ type = "D", code = 1 })[1], "WHISPER", "Scammer")
check("blacklisted player can still contest", app.reportRepository:Dispute("Scammer") == 1)
app.contacts:Set("trusted", "Scammer", true)
check("trust anyway lifts the blacklist", not rs:IsBlacklisted("Scammer"))
app.contacts:Set("trusted", "Scammer", false)
Receive(codec:Encode({ type = "U", target = "Scammer" })[1], "WHISPER", "New1")
check("withdrawn report no longer counts", rs:Score("Scammer") == 2 and not rs:IsBlacklisted("Scammer"))
app.contacts:Set("favorites", "New2", true)
check("a favorite's report weighs double", rs:Score("Scammer") == 3)
app.contacts:Set("blocked", "New2", true)
check("a blocked author's report weighs nothing", rs:Score("Scammer") == 1)
NOW = NOW + 31 * 86400
check("reports expire after 30 days", rs:Score("Scammer") == 0)
today = math.floor(time() / 86400)
reportFrom("New4", "Alvyre", 3)
check("reports about me are summarized", select(1, rs:Summary("Alvyre")) == 1)

-- 20. Watch list and trade alert -------------------------------------------------------
app.watchList:Set(14154, true)
app.toast.lastText = nil
Receive(codec:Encode({ type = "R", queryId = 1, languages = {}, skillLineID = 197, level = 1, recipes = {} })[1], "WHISPER", "Nobody")
dir:Observe({ key = "Watcher", name = "Watcher", source = "addon", knownItems = { [14154] = 197 } })
check("watched item: alert when its crafter shows up", app.toast.lastText ~= nil and app.toast.lastText:find("Watcher", 1, true) ~= nil, app.toast.lastText)
app.toast.lastText = nil
local alerted = app.tradeAlert:Check("WTB |cff1eff00|Hitem:2996::::|h[Bolt]|h|r please", "Buyer")
check("trade alert for an item we craft", alerted == 2996 and app.toast.lastText ~= nil)
check("trade alert ignores sellers", app.tradeAlert:Check("WTS |cff1eff00|Hitem:2996::::|h[Bolt]|h|r", "Seller") == nil)
check("trade alert for a recipe link we know", app.tradeAlert:Check("LF crafter |cffffd000|Hspell:3908:0|h[Bolt of Linen Cloth]|h|r", "Buyer2") == 3908)
check("trade alert for an old enchant link", app.tradeAlert:Check("WTB |cffffd000|Henchant:3908|h[Bolt]|h|r", "Buyer3") == 3908)
check("no alert for a recipe we don't know", app.tradeAlert:Check("WTB |cffffd000|Hspell:99999|h[Other]|h|r", "Buyer4") == nil)

local openMenu = ns.Widgets.ShowMenu(UIParent, { { label = "A", fn = function() end } })
check("a menu opens with its click catcher", openMenu:IsShown() and openMenu.catcher:IsShown())
openMenu.catcher:RunScript("OnClick", "LeftButton")
check("a click outside the menu closes it", not openMenu:IsShown() and not openMenu.catcher:IsShown())

-- 21. Tooltip, autocomplete, demo ------------------------------------------------------
local tip = { lines = {} }
function tip:AddLine(t) table.insert(self.lines, t) end
app.tooltipHook:AddLines(tip, 14154)
check("tooltip lists who can craft", #tip.lines >= 1 and tip.lines[#tip.lines]:find("Watcher", 1, true) ~= nil, tip.lines[1])
local sugg = app.autocomplete:Suggest("item 29")
check("autocomplete suggests our recipes", #sugg >= 1 and sugg[1].query.kind == "item")
check("demo adds crafters", app.demo:Toggle() == true and dir:Get("Demo Aline") ~= nil)
check("demo removes them", app.demo:Toggle() == false and dir:Get("Demo Aline") == nil)


-- 22. Artisan Network users -----------------------------------------------------------
FireEvent("CHAT_MSG_ADDON", "ArtisanNet", "H^1.4.0^A^abc^0^" .. B.Encode(197) .. "." .. B.Encode(250) .. "." .. B.Encode(300) .. "^PRIEST^60^s1^0^1^A^your mats", "GUILD", "Artie")
local artie = dir:Get("Artie")
check("Artisan Network hello lists its user", artie and artie.source == "artisanNet" and artie.professions[197].level == 250 and artie.note == "your mats")
FireEvent("CHAT_MSG_ADDON", "ArtisanNet", "H^1.4.0^N^^0^^PRIEST^60^s1^0^1^A^", "GUILD", "Hidden")
check("Artisan Network user sharing with nobody ignored", dir:Get("Hidden") == nil)
FireEvent("CHAT_MSG_ADDON", "ArtisanNet", "H^1.4.0^A^abc^0^" .. B.Encode(164) .. ".a.b^ROGUE^60^s1^0^1^H^", "WHISPER", "Hordeart")
check("Artisan Network user of the other faction ignored", dir:Get("Hordeart") == nil)


-- 23. Welcome and What's new -------------------------------------------------------------
FindMyCrafterDB.seenVersion = nil
check("first launch shows the welcome page", app.welcome:ShowForVersion() == "welcome")
check("same version: nothing shown again", app.welcome:ShowForVersion() == nil)
FindMyCrafterDB.seenVersion = "0.1.0"
check("after an update: what's new", app.welcome:ShowForVersion() == "news" and FindMyCrafterDB.seenVersion == ns.VERSION)
local news = app.welcome:NewsText("0.1.0")
check("what's new lists only newer versions", news:find("0.2.0", 1, true) ~= nil and news:find("0.1.0", 1, true) == nil)
check("changelog top entry matches the addon version", ns.Changelog.CHANGES[1].version == ns.VERSION)

-- 24. Adjustments after the first game test ----------------------------------------------
local catalog = app.catalog
local listed = {}
for _, id in ipairs(catalog:Ids()) do listed[id] = true end
check("gathering professions not listed", not listed[182] and not listed[186] and not listed[393] and listed[356] and listed[129])
check("gathering profession never shared", app.policy:IsShared(186) == false)
local profOptions = {}
for _, o in ipairs(app.directoryPresenter:ProfessionOptions()) do profOptions[o.value or 0] = true end
check("directory filter without gathering professions", profOptions[333] and not profOptions[182])
local freshStore = {}
local fresh = ns.Settings.New(freshStore, app.bus)
check("every profession shared by default", not fresh:IsProfessionHidden(356) and not fresh:IsProfessionHidden(129) and not fresh:IsProfessionHidden(197))
check("fishing and first aid left out of the directory by default", not fresh:IsListedInDirectory(356) and not fresh:IsListedInDirectory(129) and fresh:IsListedInDirectory(197))
fresh:SetListedInDirectory(356, true)
local reloaded = ns.Settings.New(freshStore, app.bus)
check("a listed fishing stays listed after reload", reloaded:IsListedInDirectory(356))
local oldStore = { hiddenProfessions = { [356] = true, [129] = true, [197] = true }, announceIntervalSec = 900 }
local migrated = ns.Settings.New(oldStore, app.bus)
check("0.2.1 sharing defaults migrated", not migrated:IsProfessionHidden(356) and migrated:IsProfessionHidden(197) and oldStore.announceIntervalSec == nil)

local data = "trade:Player-1-00AB:7411:333"
local tlinks = lp:TradeLinks(string.format("WTS enchants |cffffd000|H%s|h[Enchantement]|h|r tips", data))
check("trade link kept whole", tlinks[1] and tlinks[1].link == string.format("|cffffd000|H%s|h[Enchantement]|h|r", data), tlinks[1] and tlinks[1].link)
check("forged trade link refused", ns.LinkParser.TradeLink("trade:x|h", "[a]") == nil and ns.LinkParser.TradeLink(data, "[a|Hb]") == nil)

SENT = {}
FireEvent("CHAT_MSG_CHANNEL", string.format("Enchanteur dispo |cffffd000|H%s|h[Enchantement]|h|r", data), "Annastasia", "", "2. Commerce", "", "", 2, 2, "Commerce", 0, 0, "")
local anna = dir:Get("Annastasia")
check("profession link stored with the crafter", anna and anna.tradeLinks and anna.tradeLinks[333] ~= nil)
local vm = app.formatter:Format({ key = "Annastasia", name = "Annastasia", professions = anna.professions,
    tradeLinks = anna.tradeLinks, source = anna.source, languages = {} })
check("row offers the profession link", #vm.links == 1 and vm.profession:find("ffd000", 1, true) ~= nil)
local opened
SetItemRef = function(link, text, button) opened = link end
ns.Widgets.OpenTradeLink(vm.links[1].link)
check("click on the profession opens the link", opened == data, opened)
local hints = {}
local printBefore = print
print = function(text) hints[#hints + 1] = tostring(text) end
Advance(2)
print = printBefore
check("no recipe window: the player learns why and that we retry", table.concat(hints, " "):find("20 s", 1, true) ~= nil, table.concat(hints, " | "))
local tries = 0
SetItemRef = function() tries = tries + 1 end
ns.Widgets.OpenTradeLink(vm.links[1].link)
Advance(45)
local triesBefore = tries
ProfessionsFrame = CreateFrame("Frame", nil, UIParent)
hints = {}
print = function(text) hints[#hints + 1] = tostring(text) end
SetItemRef = function() tries = tries + 1; ProfessionsFrame:Show() end
ProfessionsFrame:Hide()
Advance(25)
print = printBefore
check("retries until the crafter's layer is shared", triesBefore >= 3 and table.concat(hints, " "):find(ns.L.PROFESSION_LINK_OPENED, 1, true) ~= nil, triesBefore)
local triesDone = tries
Advance(100)
check("no more retries once opened", tries == triesDone)
ProfessionsFrame:Hide()
ProfessionsFrame = nil
SetItemRef = function(link) opened = link end
local layerVm = app.formatter:Format({ key = "Maze", name = "Maze", professions = { [333] = { level = 300 } }, source = "usedIn",
    tradeLinks = { [333] = "|cffffd000|Htrade:Player-6949-006CB797:13920:333|h[Enchantement]|h|r" } })
check("links of any server id stay clickable (layers, not servers)", #layerVm.links == 1)
dir:Observe({ key = "Sleeper", name = "Sleeper", source = "usedIn", seenAt = time() - 7200, professions = { [165] = { level = 150 } } })
check("a saved UsedIn profile keeps its own last-seen time", math.abs(dir:Get("Sleeper").lastSeen - (time() - 7200)) <= 5, dir:Get("Sleeper").lastSeen)

Advance(10)
local shared = SentOf(nil, "K")
local km = shared[1] and codec:Decode(shared[1].text)
check("profession link shared at once with other addon users", km and km.name == "Annastasia" and km.skillLineID == 333 and km.data == data and km.label == "Enchantement", shared[1] and shared[1].text)
Advance(130)
check("link crafter not sent again in a Trade batch", #SentOf(nil, "T") == 0)
SENT = {}
FireEvent("CHAT_MSG_CHANNEL", string.format("Toujours dispo |cffffd000|H%s|h[Enchantement]|h|r", data), "Annastasia", "", "2. Commerce", "", "", 2, 2, "Commerce", 0, 0, "")
FireEvent("CHAT_MSG_CHANNEL", "Enchanteur dispo, vos compos", "Annastasia", "", "2. Commerce", "", "", 2, 2, "Commerce", 0, 0, "")
Advance(130)
check("same crafter not shared again within 30 min", #SentOf(nil, "K") == 0 and #SentOf(nil, "T") == 0)

local kData = "trade:Player-1-00CD:7411:197"
local kText = codec:Encode({ type = "K", zone = "Hurlevent", faction = "A", name = "Couturiere", classFile = "MAGE",
    language = "frFR", skillLineID = 197, data = kData, label = "Couture" })[1]
SENT = {}
FireEvent("CHAT_MSG_CHANNEL", string.format("Couture |cffffd000|H%s|h[Couture]|h|r", kData), "Couturiere", "", "2. Commerce", "", "", 2, 2, "Commerce", 0, 0, "")
Receive(kText, "WHISPER", "Sharer")
local couturiere = dir:Get("Couturiere")
check("shared link adds the crafter, clickable", couturiere and couturiere.source == "tradeLink" and couturiere.tradeLinks
    and couturiere.tradeLinks[197] == string.format("|cffffd000|H%s|h[Couture]|h|r", kData) and couturiere.languages and couturiere.languages[1] == "frFR")
Advance(10)
check("a link heard from another user cancels our own send", #SentOf(nil, "K") == 0)
Advance(130)
check("a shared link is never shared again", #SentOf(nil, "K") == 0 and #SentOf(nil, "T") == 0)
FireEvent("CHAT_MSG_WHISPER", string.format("|cffffd000|H%s|h[Couture]|h|r", "trade:Player-1-00EF:7411:197"), "Secret", "", "", "", "", 0, 0, "", 0, 0, "")
Advance(10)
check("links from whispers are not shared", #SentOf(nil, "K") == 0)
Receive(codec:Encode({ type = "K", zone = "", faction = "A", name = "Forgeron", skillLineID = 164,
    data = "trade:Player-1-00DD:2018:164", label = "Forge" })[1], "CHANNEL", "Sharer3")
local forgeron = dir:Get("Forgeron")
check("a crafter only another user saw is added with its link", forgeron and forgeron.source == "tradeLink"
    and forgeron.tradeLinks and forgeron.tradeLinks[164] ~= nil and forgeron.professions[164] ~= nil)

local relayText = codec:Encode({ type = "T", zone = "Orgrimmar", faction = "A",
    crafters = { { name = "Farmer", classFile = "DRUID", professions = { 171, 182 }, items = { 13446 } } } })[1]
Receive(relayText, "WHISPER", "Relayer")
local farmer = dir:Get("Farmer")
check("relayed crafter stored unverified", farmer and farmer.source == "chat" and farmer.professions[171] and farmer.professions[182] == nil and farmer.knownItems[13446])
Receive(codec:Encode({ type = "T", zone = "", faction = "A", crafters = { { name = "Other", professions = { 197 }, items = {} } } })[1], "WHISPER", "Relayer")
check("one batch per relayer per 30 s", dir:Get("Other") == nil)
SENT = {}
Advance(130)
check("relayed crafter never relayed again", #SentOf(nil, "T") == 0)
app.settings:Set("tradeRelay", false)
Advance(40)
Receive(codec:Encode({ type = "T", zone = "", faction = "A", crafters = { { name = "Other", professions = { 197 }, items = {} } } })[1], "WHISPER", "Relayer2")
check("relay off: nothing read", dir:Get("Other") == nil)
app.settings:Set("tradeRelay", true)

local picked
local dd = ns.Widgets.Dropdown(UIParent, 150, { { value = false, label = "All" }, { value = 197, label = "Tailoring" } }, function(v) picked = v end)
dd:Pick(197)
check("dropdown picks a value", picked == 197 and dd:Value() == 197 and dd:GetText() == "Tailoring")
dd:SetValue(999)
check("dropdown falls back to the first option", dd:Value() == false and dd:GetText() == "All")
local stepped
local st = ns.Widgets.Stepper(UIParent, 1, 10, 1, "%d", function(v) stepped = v end)
st:SetValue(10)
st:Step(1)
check("stepper stays in range", st:Value() == 10 and stepped == 10)
local optionsOnly = #app.settingsPanel.refreshers
app.mainWindow:Show()
check("options page and crafter tab built in framed boxes", optionsOnly > 15 and #app.settingsPanel.refreshers > optionsOnly + 20, #app.settingsPanel.refreshers)
check("main window has a crafter tab and an options button", #app.mainWindow.views == 3)
app.mainWindow:Select(3)
app.mainWindow:Toggle()
app.settingsPanel:Refresh()

-- 25. Second game test: remove, multiple filters, language guess ------------------------
check("language from the link text", app.languageGuesser:FromLinkLabel("[Enchanting]") == "enUS" and app.languageGuesser:FromLinkLabel("[Enchantement]") == "frFR")
check("language from the message words", app.languageGuesser:FromText("Enchanteur dispo, vos compos et un pourboire") == "frFR"
    and app.languageGuesser:FromText("LF tailoring? I can make bags with your mats") == "enUS"
    and app.languageGuesser:FromText("craft mats") == nil)
check("ad crafter gets a guessed language", anna.languages and anna.languages[1] == "frFR", anna.languages and anna.languages[1])
FireEvent("CHAT_MSG_CHANNEL", "Biete Verzauberkunst, eure Mats und Trinkgeld", "Hans", "", "2. Handel", "", "", 2, 2, "Handel", 0, 0, "")
check("German ad guessed deDE", dir:Get("Hans") and dir:Get("Hans").languages[1] == "deDE")
local relayGerman = codec:Decode(codec:Encode({ type = "T", zone = "", faction = "A",
    crafters = { { name = "Hans", professions = { 333 }, items = {}, language = "deDE" } } })[1])
check("relay carries the language", relayGerman.crafters[1].language == "deDE")

check("several professions: any of them", #dir:Query({ skillLineIDs = { [333] = true, [171] = true } }) >= 2)
check("several languages: any of them", #dir:Query({ languages = { deDE = true, frFR = true } }) >= 2
    and #dir:Query({ languages = { koKR = true } }) == 0)
local changed
local md = ns.Widgets.MultiDropdown(UIParent, 150, { { value = 197, label = "Tailoring" }, { value = 333, label = "Enchanting" } },
    { all = "All", many = "%d professions" }, function(set) changed = set end)
md:Toggle(197)
md:Toggle(333)
check("multiple choice list", changed[197] and changed[333] and md:GetText() == "2 professions")
md:Clear()
check("multiple choice cleared means all", changed == nil and md:GetText() == "All")

local function hasRemove(key)
    for _, item in ipairs(app.actions:Items(key)) do
        if item.label == ns.L.MENU_REMOVE then return item end
    end
end
local removeItem = hasRemove("Annastasia")
check("link crafter can be removed", removeItem ~= nil)
removeItem.fn()
check("removed from the list", dir:Get("Annastasia") == nil)
dir:Observe({ key = "Verified", name = "Verified", source = "addon", professions = { [197] = { level = 1 } } })
check("addon crafter can't be removed", hasRemove("Verified") == nil and dir:Remove("Verified") == false)

-- 26. Cooldowns in the directory ---------------------------------------------------------
local cdText = codec:Encode({ type = "C", cooldowns = { { recipeID = 17187, itemID = 12360, minutes = 0 }, { recipeID = 18560, itemID = 14342, minutes = 1500 } } })[1]
local cdBack = codec:Decode(cdText)
check("cooldowns round trip", cdBack and #cdBack.cooldowns == 2 and cdBack.cooldowns[2].minutes == 1500)
Receive(codec:Encode({ type = "A", languages = { "frFR" }, zone = "", classFile = "MAGE", faction = "A",
    professions = { [171] = { level = 300, maxLevel = 300 } } })[1], "WHISPER", "Transmuter")
Receive(cdText, "WHISPER", "Transmuter")
local tr = dir:Get("Transmuter")
check("cooldowns stored for an addon crafter", tr and tr.cooldowns and #tr.cooldowns == 2)
local trVm = app.formatter:Format({ key = "Transmuter", name = "Transmuter", professions = tr.professions, source = tr.source,
    languages = {}, cooldowns = tr.cooldowns, cooldownsKnown = true })
check("ready cooldown shows a green badge", trVm.profession:find("40c040", 1, true) ~= nil)
check("cooldowns of a link crafter ignored", dir:SetCooldowns("Farmer", { { recipeID = 1, itemID = 0, minutes = 0 } }) == false)
SENT = {}
app.characters:Current().recipes[17187] = { skillLineID = 171, itemID = 12360, name = "Transmute: Arcanite", hasCooldown = true, cooldownEnd = time() + 600 }
app.characters:Current().professions[171] = { level = 300, maxLevel = 300 }
app.announcer:Announce()
Advance(10)
local sentC = SentOf(nil, "C")[1]
local cm = sentC and codec:Decode(sentC.text)
check("announce followed by our cooldowns", cm and cm.cooldowns[1].recipeID == 17187 and cm.cooldowns[1].minutes == 10, sentC and sentC.text)

-- 27. Options page "C": switch summary --------------------------------------------------
local summaryOn = app.settingsPanel:Summary()
app.settings:Set("isAvailable", false)
local summaryOff = app.settingsPanel:Summary()
app.settings:Set("isAvailable", true)
check("options summary follows the switch", summaryOn:find("visible", 1, true) ~= nil and summaryOff:find("masqué", 1, true) ~= nil, summaryOn)
local learned = app.characters:Professions()
local expect = {}
for _, id in ipairs(app.catalog:Ids()) do
    if learned[id] and not app.settings:IsProfessionHidden(id) then expect[#expect + 1] = app.catalog:Name(id) end
end
app.settings:SetListedInDirectory(333, false)
local listedNow = {}
for _, o in ipairs(app.directoryPresenter:ProfessionOptions()) do listedNow[o.value] = true end
check("directory filter follows the listed professions", not listedNow[333] and listedNow[197])
app.settings:SetListedInDirectory(333, true)
check("summary names learned professions only", summaryOn:find(expect[1], 1, true) ~= nil and summaryOn:find("Pêche", 1, true) == nil, summaryOn)
check("every profession has an icon", app.catalog:Icon(333):find("Engraving", 1, true) ~= nil)

-- 28. Profession links of addon crafters --------------------------------------------------
local lmsg = { type = "L", skillLineID = 171, data = "trade:Player-1-00CD:2259:171", label = "Alchimie" }
local lback = codec:Decode(codec:Encode(lmsg)[1])
check("profession link round trip", lback and lback.skillLineID == 171 and lback.data == lmsg.data and lback.label == "Alchimie")
check("forged profession link refused", codec:Decode("L;1;4r;trade:x|Hitem:1;Alchimie") == nil)
Receive(codec:Encode(lmsg)[1], "WHISPER", "Transmuter")
local trl = dir:Get("Transmuter").tradeLinks
check("addon crafter's profession becomes clickable", trl and trl[171] == "|cffffd000|Htrade:Player-1-00CD:2259:171|h[Alchimie]|h|r", trl and trl[171])
Receive(codec:Encode({ type = "L", skillLineID = 197, data = "trade:Player-1-00EE:3908:197", label = "Couture" })[1], "WHISPER", "Farmer")
check("profession link from a non-addon entry ignored", not (dir:Get("Farmer").tradeLinks and dir:Get("Farmer").tradeLinks[197]))
C_TradeSkillUI = C_TradeSkillUI or {}
local oldListLink = C_TradeSkillUI.GetTradeSkillListLink
C_TradeSkillUI.GetTradeSkillListLink = function() return "|cffffd000|Htrade:Player-1-00AA:7411:333|h[Enchantement]|h|r" end
app.scanner:ReadOwnLink(333)
C_TradeSkillUI.GetTradeSkillListLink = oldListLink
check("own profession link read from the window", app.characters:TradeLinks()[333] ~= nil)
SENT = {}
app.announcer:Announce()
Advance(10)
local sentL = SentOf(nil, "L")[1]
local lm = sentL and codec:Decode(sentL.text)
check("announce followed by our profession link", lm and lm.skillLineID == 333 and lm.label == "Enchantement", sentL and sentL.text)

-- 29. Demo answers for screenshots ---------------------------------------------------------
app.demo:Toggle()
Advance(10)
app.requester:Ask({ kind = "item", value = 9187 })
Advance(5)
local demoResults = app.requester:Results()
local answeredDemo, withReagents, withCooldown = 0, 0, 0
for _, r in ipairs(demoResults) do
    if r.answered then answeredDemo = answeredDemo + 1 end
    if r.reagents and #r.reagents == 3 then withReagents = withReagents + 1 end
    if r.cooldownMinutes then withCooldown = withCooldown + 1 end
end
check("demo crafters answer a search", answeredDemo >= 7 and withReagents >= 7 and withCooldown >= 2 and demoResults[1].skillLineID == 171, answeredDemo)
local demoVm = app.formatter:Format(demoResults[1], "x")
check("demo answers show the whisper button", demoVm.target ~= nil)
app.demo:Toggle()

-- 30. Profession links shared by UsedIn ---------------------------------------------------
FireEvent("CHAT_MSG_ADDON", "UsedIn", "H;7;1;MAGE;Alliance;" .. B.Encode(197) .. ":" .. B.Encode(250) .. ";Linker", "GUILD", "Linker")
FireEvent("CHAT_MSG_ADDON", "UsedIn", "R;7;" .. B.Encode(18560), "GUILD", "Linker")
FireEvent("CHAT_MSG_ADDON", "UsedIn", "L;7;" .. B.Encode(197) .. ";trade:Player-1-00FF:3908:197;Couture", "GUILD", "Linker")
FireEvent("CHAT_MSG_ADDON", "UsedIn", "L;7;" .. B.Encode(197) .. ";trade:x|Hitem:1;Couture", "GUILD", "Linker")
FireEvent("CHAT_MSG_ADDON", "UsedIn", "E;7", "GUILD", "Linker")
local linker = dir:Get("Linker")
check("UsedIn profile link makes the profession clickable", linker and linker.tradeLinks and linker.tradeLinks[197] == "|cffffd000|Htrade:Player-1-00FF:3908:197|h[Couture]|h|r", linker and linker.tradeLinks and linker.tradeLinks[197])
local bridge
for _, c in ipairs(app.registry:All()) do if c.key == "usedIn" then bridge = c end end
local fromSaved = bridge:LinksFrom({ [333] = { d = "trade:Player-1-00AA:7411:333", l = "Enchantement" }, [197] = { d = "bad|", l = "x" } })
check("UsedIn saved links read", fromSaved and fromSaved[333] ~= nil and fromSaved[197] == nil)
Advance(10)
app.requester:Ask({ kind = "spell", value = 18560 })
local linkerResult
for _, r in ipairs(app.requester:Results()) do if r.key == "Linker" then linkerResult = r end end
local linkerVm = linkerResult and app.formatter:Format(linkerResult, "x")
check("search result of a UsedIn profile keeps its profession link", linkerVm and #linkerVm.links == 1
    and linkerVm.links[1].link == linker.tradeLinks[197], linkerVm and #linkerVm.links)
local usedInReport
for _, r in ipairs(app.usedInBridge:LinkReport()) do if r.name == "Linker" then usedInReport = r end end
check("/fmc usedin lists the links of a live profile", usedInReport and usedInReport.links[1] == 197 and usedInReport.age == nil, usedInReport and #usedInReport.links)
local printed = {}
local realPrint = print
print = function(text) printed[#printed + 1] = tostring(text) end
SlashCmdList.FINDMYCRAFTER("usedin")
print = realPrint
check("/fmc usedin prints a line per profile", table.concat(printed, "\n"):find("Linker", 1, true) ~= nil, table.concat(printed, " | "))
local linkLines = {}
print = function(text) linkLines[#linkLines + 1] = tostring(text) end
SlashCmdList.FINDMYCRAFTER("links Linker")
print = realPrint
check("/fmc links prints the raw link data", table.concat(linkLines, "\n"):find("trade:Player-1-00FF:3908:197", 1, true) ~= nil, table.concat(linkLines, " | "))

-- 31. Tab on the profession window -------------------------------------------------------
ProfessionsFrame = CreateFrame("Frame", nil, UIParent)
local otherTab = CreateFrame("Button", nil, ProfessionsFrame)  -- another addon's tab
otherTab.GetWidth = function() return 46 end
otherTab.GetHeight = function() return 46 end
otherTab.GetTop = function() return -10 end
otherTab.GetBottom = function() return -56 end
local otherTab2 = CreateFrame("Button", nil, ProfessionsFrame)
otherTab2.GetWidth = function() return 46 end
otherTab2.GetHeight = function() return 46 end
otherTab2.GetTop = function() return 50 end
otherTab2.GetBottom = function() return 4 end
local forbidden = CreateFrame("Frame", nil, UIParent)
forbidden.IsForbidden = function() return true end
forbidden.IsShown = function() error("calling 'IsShown' on bad self (forbidden)") end
app.professionTab:Update()
local ptab = app.professionTab.tab
check("profession window gets our tab", ptab ~= nil and ptab:IsShown())
check("our tab takes the other tabs' size", ptab._w == 46 and ptab._h == 46, tostring(ptab._w))
local helpTab = CreateFrame("Button", nil, ProfessionsFrame)  -- SkillUp's "?" tab, after a hole
helpTab.GetWidth = function() return 46 end
helpTab.GetHeight = function() return 46 end
helpTab.GetTop = function() return -120 end
helpTab.GetBottom = function() return -166 end
local anchorY
local realSetPoint = ptab.SetPoint
ptab.SetPoint = function(_, _, _, _, _, y) anchorY = y end
app.professionTab:Update()
check("our tab goes in the hole above the help tab", anchorY and anchorY <= -56 and anchorY >= -120 + 46, tostring(anchorY))
ptab.SetPoint = realSetPoint
helpTab:Hide()
ptab:RunScript("OnClick")
check("tab opens the window docked", app.mainWindow.frame:IsShown() and app.mainWindow.docked == ProfessionsFrame)
ptab:RunScript("OnClick")
check("second click closes it", not app.mainWindow.frame:IsShown())
app.settings:Set("professionTab", false)
check("setting hides the tab", not ptab:IsShown())
app.settings:Set("professionTab", true)
check("setting shows it again", ptab:IsShown())
ProfessionsFrame:Hide()
FireEvent("TRADE_SKILL_CLOSE")
check("tab hidden with the window", not ptab:IsShown())
ProfessionsFrame = nil

-- 32. Welcome window waits for UsedIn's ---------------------------------------------------
UsedInWelcomeFrame = CreateFrame("Frame", nil, UIParent)
UsedInWelcomeFrame:Show()
FindMyCrafterDB.seenVersion = "0.2.0"
if app.welcome.frame then app.welcome.frame:Hide() end
app.welcome:ShowWhenFree()
check("what's new waits while UsedIn's window is open", not (app.welcome.frame and app.welcome.frame:IsShown()) and FindMyCrafterDB.seenVersion == "0.2.0")
UsedInWelcomeFrame:Hide()
UsedInWelcomeFrame:RunScript("OnHide")
Advance(1)
check("what's new shows once UsedIn's window closes", app.welcome.frame and app.welcome.frame:IsShown() and FindMyCrafterDB.seenVersion == ns.VERSION)
UsedInWelcomeFrame = nil

table.insert(results, string.format("%d failed", failed))
return table.concat(results, "\n") .. "\n"

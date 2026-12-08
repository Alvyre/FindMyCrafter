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

table.insert(results, string.format("%d failed", failed))
return table.concat(results, "\n") .. "\n"

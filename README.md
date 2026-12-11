# FindMyCrafter

![WoW Forever](https://img.shields.io/badge/WoW%20Forever-1.60.1%20(16001)-f8b700?logo=battledotnet&logoColor=white)

**English** · [Français](README.fr.md)

Addon for **World of Warcraft: Forever**, inspired by the crafter book of Dofus. Every player who installs it joins a shared directory: their professions, levels and recipes become visible to every other user, guild or not.

## Features

- **Find a crafter**: `/fmc` opens the window. In the "Search" tab, shift-click an item or a recipe, or type part of its name: suggestions show while you type. Available crafters who know the recipe answer within a few seconds. Each row shows their name, languages, profession, the recipe cooldown and a "Whisper" button that prepares the message with the link, without sending it. A row's tooltip lists the reagents, with what you have in your bags and bank. "Rare recipe" flags an item only one or two crafters can make.
- **Watch**: on an item search, the "Watch" button alerts you when a crafter of that item shows up.
- **Directory**: the "Directory" tab lists known crafters, with multiple choice lists for professions and languages, and filters for minimum level, language, zone, verified crafters, recently seen ones and favorites. Only crafters of your faction show.
- **Right-click a crafter**: favorite (top of the list), block (hidden everywhere, their requests ignored), report a thief, remove a crafter seen through a link or an ad (they come back if they post again).
- **Cooldowns**: crafters who run the addon share the state of their cooldown recipes (transmutes, Mooncloth...). A green "CD" badge in the directory means one is ready; the tooltip lists each recipe. Unknown for crafters seen without the addon.
- **Language guess**: a crafter seen without the addon gets a language from their profession link text or the words of their message.
- **Tooltips**: an item's tooltip tells which known crafters and which characters of your account can craft it.
- **Crafter tab**: the third tab of the window holds everything about you as a crafter (availability switch, shared professions, languages, note). The Options button at the top right opens the other settings.
- **Availability**: one main switch and one box per profession you have learned, all shared by default (gathering professions are never listed). A separate option picks the professions the directory window lists: Fishing and First Aid start left out. "Share my professions with" picks everyone (default), your guild or nobody. Away, in combat or in an instance, the addon pauses announces and answers.
- **Other characters** (off by default): the addon also answers with the recipes of your other characters on the same realm and side, with their name.
- **Crafter note**: `/fmc note your mats, tips welcome` adds 40 characters to your announces.
- **Trade alert**: when someone on Trade or General asks for an item you can craft, a notice offers to whisper them.
- **Languages**: tick the languages you speak. Your client's language by default.
- **Recipes**: open each profession window once so the addon can read your recipes, their reagents and cooldowns.
- **Crafters without FindMyCrafter** (one option each): profession links pasted in chat, ads in Trade and General, guild professions, UsedIn profiles, Artisan Network users. The directory marks the first three sources "unverified" and never forwards these crafters, except through the Trade relay.
- **Trade relay** (option, on by default): in a city, you pass the crafter ads seen in Trade and General on to the other addon users; far from a city, you get theirs. At most 8 crafters per batch every 1 to 2 minutes, each crafter once per 30 minutes whoever relays it, and a relayed crafter is never relayed again. They stay "unverified".
- **Profession links**: when a crafter pasted a profession link in chat, or runs FindMyCrafter and opened their profession window once, their profession shows in gold in the lists. Click it to open their recipes, as in the chat.
- **Welcome and What's new**: on first launch a page presents the addon; after an update, a window lists the changes.
- **Profession window tab**: a FindMyCrafter tab on the right edge of the profession window, below other addons' tabs, opens the window next to it (option in Display).
- **Minimap button**: left-click opens the window, right-click the settings. Titan Panel, ElvUI and other LibDataBroker bars show the same launcher when another addon loads LibDataBroker.

## Reporting a thief

After a trade that went wrong (reagents kept, item not delivered, not paid), right-click the player or type `/fmc report Name 1|2|3`. The rules limit abuse:

- you can only report a player you opened a trade window with in the last 7 days, once, with 10 active reports at most;
- a report counts only when its author sent it, never through a relay;
- an author seen for less than 3 days or blocked counts for nothing, a favorite counts double;
- from 3 weighted reports (configurable), the player gets a red mark in the directory, leaves the search results and gets no answers; "Trust anyway" lifts this for you;
- a report expires 30 days after the trade;
- the reported player sees the count and the reasons, never the authors, and can answer with `/fmc dispute 1` (I contest) or `2` (settled).

## Commands

| Command | Effect |
|---|---|
| `/fmc` (or `/findmycrafter`, `/artisans`) | Opens or closes the window |
| `/fmc options` | Settings |
| `/fmc welcome`, `/fmc news` | Opens the Welcome page or What's new |
| `/fmc test` | Adds or removes demo crafters |
| `/fmc note text` | Crafter note sent with announces |
| `/fmc watch [link]`, `/fmc unwatch [link]` | Watches an item; without a link, lists watched items |
| `/fmc fav Name`, `/fmc block Name`, `/fmc trust Name` | Toggles a favorite, a block, a trust; without a name, lists them |
| `/fmc report Name 1\|2\|3`, `/fmc unreport Name` | Reports a thief, withdraws a report |
| `/fmc reports`, `/fmc dispute 1\|2` | Your reports and the ones about you; answer the latter |
| `/fmc probe` | Diagnostics: APIs found, channel, delivery mode, players on the channel, recipes read |
| `/fmc links Name` | Profession links of a crafter, clickable, with their raw data |
| `/fmc usedin` | UsedIn profiles, with the professions that have a clickable link |
| `/fmc echo` | Tests again whether the hidden channel delivers messages |
| `/fmc announce` | Sends your announce now |
| `/fmc purge` | Empties the local directory |
| `/fmc debug` | Debug messages |

## How it works

The addon joins a hidden channel, `FMCrafterHall`. If the server refuses it, it tries `FMCrafterHall2` to `5`, then `FMCrafterHallB` to `E`. No chat window shows the channel.

Since November 2026, Forever accepts addon messages sent to a custom channel but no longer delivers them. FindMyCrafter adapts:

1. At start, it sends a test message on the channel and waits 15 seconds for its own echo.
2. If the echo comes back, everything goes through the channel (one message reaches everyone).
3. Otherwise the channel only tells who runs the addon. Announces and requests go out as whispers to those players and to users heard from in the last hour (40 at most per send, useful crafters first), with a copy to the guild, the group and Battle.net friends. Each user passes the names of the other users they know to newcomers.

Replies always come by whisper. Nothing is sent inside an instance or during a messaging lockdown (boss, PvP). Messages from the other faction are ignored. Every 10 minutes, each available crafter sends their professions again. The directory keeps a crafter for 10 days after their last announce (1 to 60, configurable).

## Known limits

- `/fmc probe` then `/fmc echo` show the delivery mode and the number of players on the hidden channel.
- Guild professions depend on `GetGuildTradeSkillInfo`, not confirmed on Forever.
- UsedIn crafters are clickable only when the crafter runs UsedIn 0.3.9 or later and has opened each profession window once since updating.
- Profession links of characters that come from another server (a different number in their character id, shown by `/fmc links Name`) can't be opened: the game refuses them, even in a group with the crafter. FindMyCrafter shows these professions without the link and says why in the tooltip.

## Development

```
pip install lupa
python3 tests/check_syntax.py
python3 tests/run.py tests/tests.lua
```

`tests/mock.lua` fakes the client (frames, events, timers, channels, addon messages). `CHANNEL_DELIVERS = true` fakes a channel that delivers messages.

## License

GPL v3, see [LICENSE](LICENSE).

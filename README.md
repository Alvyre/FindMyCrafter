# FindMyCrafter

![WoW Forever](https://img.shields.io/badge/WoW%20Forever-1.60.1%20(16001)-f8b700?logo=battledotnet&logoColor=white)

**English** · [Français](README.fr.md)

Addon for **World of Warcraft: Forever**, inspired by the crafter book of Dofus. Every player who installs it joins a shared directory: their professions, levels and recipes become visible to every other user, guild or not.

> **Draft version (0.1.0).** The code passes the offline tests but has not run in game yet. See [To check in game](#to-check-in-game).

## Features

- **Find a crafter**: `/fmc` opens the window. In the "Search" tab, shift-click an item or a recipe, or type part of its name. Available crafters who know the recipe answer within a few seconds. Each row shows their name, languages, profession and a "Whisper" button.
- **Directory**: the "Directory" tab lists known crafters, with filters for profession, minimum level, language, zone, verified crafters and recently seen ones.
- **Availability**: one "Available as a crafter" switch and one box per profession. With the switch off, you leave everyone's directory and answer no request. Your per-profession choices stay saved.
- **Languages**: tick the languages you speak. Your client's language by default.
- **Recipes**: open each profession window once so the addon can read your recipes.
- **Crafters without the addon** (one option each): profession links pasted in chat, ads in Trade and General, guild professions, UsedIn profiles. The directory marks these crafters "unverified" and never forwards them.
- **Minimap button**: left-click opens the window, right-click the settings.

## Commands

| Command | Effect |
|---|---|
| `/fmc` (or `/findmycrafter`, `/artisans`) | Opens or closes the window |
| `/fmc options` | Settings |
| `/fmc probe` | Diagnostics: APIs found, channel, delivery mode, players on the channel, recipes read |
| `/fmc echo` | Tests again whether the hidden channel delivers messages |
| `/fmc announce` | Sends your announce now |
| `/fmc purge` | Empties the local directory |
| `/fmc debug` | Debug messages |

## How it works

The addon joins a hidden channel, `FMCrafterHall`. If the server refuses it, it tries `FMCrafterHall2` to `5`, then `FMCrafterHallB` to `E`. No chat window shows the channel.

Since November 2026, Forever accepts addon messages sent to a custom channel but no longer delivers them. FindMyCrafter adapts:

1. At start, it sends a test message on the channel and waits 15 seconds for its own echo.
2. If the echo comes back, everything goes through the channel (one message reaches everyone).
3. Otherwise the channel only tells who runs the addon. Announces and requests go out as whispers to those players (40 at most per send, useful crafters first), plus one copy to the guild.

Replies always come by whisper. Nothing is sent inside an instance. Every 10 minutes, each available crafter sends their professions again. The directory keeps a crafter for 10 days after their last announce (1 to 60, configurable).

## To check in game

- `/fmc probe` then `/fmc echo`: delivery mode and number of players on the channel.
- Does the server accept a digit in the channel name?
- Do addon messages arrive on GUILD and WHISPER?
- Profession link format (`|Htrade:`) and `GetGuildTradeSkillInfo` on Forever.

## Development

```
pip install lupa
python3 tests/check_syntax.py
python3 tests/run.py tests/tests.lua
```

`tests/mock.lua` fakes the client (frames, events, timers, channels, addon messages). `CHANNEL_DELIVERS = true` fakes a channel that delivers messages.

## License

GPL v3, see [LICENSE](LICENSE).

# TrailDuo for WoW Forever

[Download the Windows installer](https://github.com/noahlincke/trailduo-installer/releases/latest/download/TrailDuo-Setup.exe)

Close WoW and your addon manager, open the download and choose **Yes**. Keep the game closed until setup finishes. Allow about 2.1 GB of downloads and 4 GB of free space. Windows may show an additional publisher warning because the executable is unsigned.

Setup finds common World of Warcraft installations on local drives. If prompted, select Wow.exe inside the _forever_ folder. No GitHub account or addon manager is needed.

[Open the illustrated first-login guide](https://noahlincke.github.io/trailduo-installer/) for class plans, profession pairs, group setup and an addon reference.

## Already installed?

[Update just the in-game guide on Windows](https://github.com/noahlincke/trailduo-installer/releases/latest/download/TrailDuo-Guide.exe) with WoW closed. This keeps custom bindings and other addons. It backs up the previous manifest and any existing guide in a TrailGuideBackup folder under _forever_.

The four-page guide opens once per character and resumes after Later on the next login. Use /trail setup anytime. At level 10 and above, TrailDuo fills an empty active Wowdee plan only if the whole class build fits. Learned professions take priority over the suggested pair. You still train skills, spend points and buy equipment in game.

Use /trail town to show your money and shopping priorities. Rest areas and merchants trigger reminders up to once every ten minutes per character. These are class suggestions, not a live vendor price comparison.

## What's included

The Alliance setup includes BuddiesQuestForever, Questie, QuestieDB, QuestieTrace, Leatrix Plus and Maps, Auto Spell Ranks, Baganator, Syndicator, Auctionator, Wowdee, Spoken with Alliance, Shared, Gossip, Places and Readables audio, and TrailDuo.

The installer fetches 17 pinned releases directly from ForgeCDN. [The manifest](packages.txt) lists their SHA-256 checksums, links and folders. Setup verifies and unpacks all packages before moving any addons. TrailDuo is embedded in the installer. No account files, chat history, saves or personal settings are included.

Existing folders with matching names move into a dated TrailBackup folder inside _forever_. To restore them, close WoW, move the corresponding new folders out of Interface\AddOns and move the originals back. Unrelated addons stay in place. Running this installer again replaces matching addons even if you have upgraded them.

## In game

Run /trail check after logging in. Use /bqf to set up your own route. Check party sharing and Scout preferences in Buddies, and review QuestieTrace data collection and Wowdee whisper history before use.

Optional after Buddies setup, /trail apply then /reload applies the leveling preset, including party progress sharing, auto-loot, grey item sales and personal repairs. Use /trail undo then /reload to reverse the preset. These commands can affect shared profiles.

## Build

Run build.ps1 in Windows PowerShell with the .NET Framework 4.x compiler installed. The build embeds the manifest and the four TrailDuo files. Third-party addons remain hosted by their publishers.

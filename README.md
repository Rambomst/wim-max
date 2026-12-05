# WIM Max 1.0.0-beta.1 (r289)
Author: Nicola Farina (Angor)
Supported client: WoW Forever only (Interface 16001)
Tested with WIM 3.20.1. Newer versions of WIM may also work.

WIM Max is an extension for WoW Instant Messenger (WIM) that lets you keep important whisper windows visible, see the status of characters and Battle.net contacts, and pick up conversations where you left off with unread message indicators and draft reminders. It also brings an emoticon picker and much more to WIM Classic, WIM Modern, and the included Max skin.

## Installation
Install and enable WIM. With the game closed, extract this archive into
_forever_/Interface/AddOns. WIM_Max/WIM_Max.toc should sit alongside the
separate WIM addon folder. Start the game and type /wimmax.

## Choosing a skin
A fresh installation selects WIM Max the first time WIM is available.
Use the WIM skin dropdown in /wimmax or the window skin selector in WIM to switch.
WIM remembers later choices. Open windows update immediately.

Supported skins are WIM Max, WIM Classic (Default, Blue, Green, Red,
Yellow) and WIM Modern (Default and Compact). Selecting another skin
turns off the enhancements. The /wimmax information page remains available
and shows whether WIM and a supported skin are active.

## Whisper windows
The contact indicator shows presence. The pin keeps a window visible.
A jump-to-bottom button and unread count help you catch up. Session
separators make conversations easier to scan.

The input box shows message length and an estimated whisper count for long
drafts. The emoticon picker inserts WIM emoticons at the cursor. Small
arrows indicate text outside the visible area. The Max skin includes a send
button and a choice of single-line or expanding input (2 to 6 visible lines).
Appearance, Status Indicators, Notifications and Sessions in /wimmax control these features.

## Feedback
Try a normal conversation using your usual font and UI scale. If something
looks wrong, include the skin name, WIM version, what you did and what you
expected. A screenshot or the first Lua error helps reproduce the issue.

## Building the addon

Run `./Build-Release.ps1` from PowerShell. The script refreshes the release notes from CHANGELOG.md and writes the installation ZIP to `dist/`. Use `-OutputDirectory` to select another output directory.

[Project repository](https://github.com/nicolafarina/wim-max)

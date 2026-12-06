# WIM Max

WIM Max is an independent addon for **WoW Forever** that expands the chat windows in WoW Instant Messenger (WIM). Switch conversations and the tabs show where new messages arrived and where you left a reply unfinished.

**[Download the beta (.zip)](https://github.com/nicolafarina/wim-max/releases/download/v1.0.0-beta.2/WIM-Max-1.0.0-beta.2-r312.zip)** · [Release notes](https://github.com/nicolafarina/wim-max/releases/tag/v1.0.0-beta.2)

Requires **WoW Instant Messenger**. Beta 2 was tested with **WIM 3.20.1** on WoW Forever (Interface 16001). [Get WIM on CurseForge](https://www.curseforge.com/wow/addons/wim-3)

## Conversations and tabs

- **Spot an unfinished reply.** In WIM’s tabbed mode, a draft icon marks inactive whisper tabs where you’ve left text in the box. A separate icon marks inactive tabs with unread messages, including group chat tabs.
- **Catch up while reading back.** If whispers arrive while you’re scrolled up, a counter beside the jump-to-bottom button shows how many you’ve missed. Click the button to return to the newest message.
- **Compose a longer reply.** Insert an emoticon at the cursor and see how many whispers your message is likely to take. A pulse can remind you when a draft is still waiting to be sent.
- **Keep a whisper visible.** Pin the conversation to keep its window from fading when you move the mouse away.
- **See who’s available.** The contact indicator shows online, away, busy or offline status for character and Battle.net whispers. Hover for details.
- **Find your place in the history.** Dated separators mark the start of a session. You can also start a new session after a chosen period of inactivity.

## The WIM Max skin

The tab indicators, pin, unread counter and session separators also work with **WIM Classic** and **WIM Modern**. The included **WIM Max** skin adds a few features of its own.

- **Expanding text box.** Let a longer reply grow to a limit of 2–6 visible lines, or keep the input on one line. The send button sits beside your draft.
- **Group status rings.** In Party, Raid and Instance windows, the ring around the member count shows the group’s status. Hover to see who is away, busy or offline in groups of up to five. Larger groups show totals by status. Guild and Officer windows show the proportion online and offline.
- **Compact title bar.** Group action buttons in a menu when space is tight, or keep them grouped at all times.

## Installation and settings

1. Install and enable WIM.
2. With the game closed, extract the beta ZIP into `_forever_/Interface/AddOns/`. You should see `WIM_Max/WIM_Max.toc` alongside the separate `WIM` folder.
3. Start the game and type **`/wimmax`** to open the settings. Type **`/wimmax whatsnew`** to browse the changelog by version and publication date.

A fresh installation selects the WIM Max skin. Use the skin selector in `/wimmax` to switch to Classic (Default, Blue, Green, Red or Yellow) or Modern (Default or Compact).

WIM controls which conversations open as windows. For group status rings, enable the corresponding chat in **WIM → Conversations → Sources**. For tab indicators, configure **WIM → Windows → Tab Groups**.

## Beta feedback

If something looks wrong, include your WIM version, the active skin, what you did and what you expected to happen. A screenshot or the first Lua error is especially helpful. [Report an issue](https://github.com/nicolafarina/wim-max/issues)

<details>
<summary>Build the installation ZIP from source</summary>

From the repository root, run `./Build-Release.ps1` in PowerShell. The script refreshes the release notes from `CHANGELOG.md` and writes the installation ZIP to `dist/`. Use `-OutputDirectory` to choose another folder.

</details>

Maintained by **Nicola Farina (Angor)**.

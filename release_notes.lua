-- Generated from CHANGELOG.md by Build-Release.ps1.
local _, addon = ...
addon.releaseHistory = {
    {
        version = "1.0.0-beta.2",
        date = "December 6, 2026",
        build = "r312",
        blocks = {
            {"heading", "Highlights"},
            {"bullet", "Fixed an issue where opening a whisper could show an offline contact as online. WIM Max now checks available friend, Battle.net, and guild status. If it cannot confirm the contact's status, it shows Unknown."},
            {"heading", "Settings and emoticons"},
            {"bullet", "Browse past releases and their publication dates in |cffffd98aWhat's New|r. Select a version to read its full changelog."},
            {"bullet", "Added |cffffd98aReset all settings|r under |cffffd98aGeneral|r. After confirmation, it restores all WIM Max settings to their defaults."},
            {"bullet", "Reordered the emoticon picker so familiar expressions come first, starting with :). Hovering over an emoticon now shows the exact text sent in chat, such as {wasntme}."},
            {"heading", "WIM Max skin"},
            {"bullet", "Centered the tab bar above the conversation window and widened it to give conversation names more room."},
            {"bullet", "Fixed the chat window fading while the pointer was between icons in the title bar menu."},
            {"bullet", "Fixed minor visual issues with tabs and the text box."},
        },
    },
    {
        version = "1.0.0-beta.1",
        date = "December 5, 2026",
        build = "r289",
        blocks = {
            {"heading", "Highlights"},
            {"text", "Initial public beta release."},
            {"heading", "Included in the first beta"},
            {"bullet", "Unread and draft indicators on conversation tabs, a jump-to-bottom unread counter, and draft reminders."},
            {"bullet", "Pinned whisper windows, contact status indicators, session separators, and an emoticon picker."},
            {"bullet", "An optional WIM Max skin with an expanding text box, group status rings, and a compact title bar."},
        },
    },
}

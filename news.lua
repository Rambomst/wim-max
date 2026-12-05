local folder, addon = ...
local release = C_AddOns.GetAddOnMetadata(folder, "Version")
local revision = C_AddOns.GetAddOnMetadata(folder, "X-Build")
addon.buildLabel = release .. " (" .. revision .. ")"
local popup, never, later
local function chat(text)
    DEFAULT_CHAT_FRAME:AddMessage("|cffffd100WIM Max:|r " .. text, 1, 1, 1)
end

function addon.InitReleaseNotes(settings, existing)
    if not settings.releaseNotes then
        settings.releaseNotes = {}
        if not existing then
            settings.releaseNotes.announcedBuild = addon.buildLabel
            settings.releaseNotes.read = release
        end
    end
end

function addon.RefreshReleaseNotesControls()
    if not later then return end
    local automatic = addon.Option("showWhatsNew")
    never:SetChecked(not automatic)
    later:SetEnabled(automatic)
end

function addon.OpenReleaseNotes()
    if not popup then
        popup = CreateFrame("Frame", "WIMMaxReleaseNotes", UIParent, "BackdropTemplate")
        popup:SetFrameStrata("FULLSCREEN_DIALOG")
        popup:SetSize(420, 230)
        popup:SetPoint("CENTER")
        popup:EnableMouse(true)
        popup:SetBackdrop({bgFile = "Interface\\Buttons\\WHITE8X8",
            edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 24,
            insets = {left = 5, right = 5, top = 5, bottom = 5}})
        popup:SetBackdropColor(0.075, 0.06, 0.045, 1)
        table.insert(UISpecialFrames, "WIMMaxReleaseNotes")
        local close = CreateFrame("Button", nil, popup, "UIPanelCloseButton")
        close:SetPoint("TOPRIGHT", -4, -4)
        local title = popup:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 20, -20)
        title:SetText("What's New in WIM Max " .. release)
        local body = popup:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        body:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
        body:SetWidth(380)
        body:SetJustifyH("LEFT")
        body:SetText(addon.releaseHighlights)
        never = CreateFrame("CheckButton", nil, popup, "UICheckButtonTemplate")
        never:SetSize(24, 24)
        never:SetPoint("BOTTOMLEFT", 16, 51)
        local label = never:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        label:SetPoint("LEFT", never, "RIGHT", 3, 0)
        label:SetText("Never show automatically again")
        never:SetHitRectInsets(0, -label:GetStringWidth()-3, 0, 0)
        later = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
        later:SetSize(140, 24)
        later:SetPoint("BOTTOMLEFT", 20, 18)
        later:SetText("Remind me later")
        later:SetScript("OnClick", function()
            WIMMaxDB.releaseNotes.read = nil
            popup:Hide()
        end)
        never:SetScript("OnClick", function(self)
            WIMMaxDB.showWhatsNew = not self:GetChecked()
            addon.RefreshReleaseNotesControls()
            addon.RefreshNewsOptions()
        end)
        local ok = CreateFrame("Button", nil, popup, "UIPanelButtonTemplate")
        ok:SetSize(84, 24)
        ok:SetPoint("BOTTOMRIGHT", -20, 18)
        ok:SetText("Got it")
        ok:SetScript("OnClick", function()
            WIMMaxDB.releaseNotes.read = release
            popup:Hide()
        end)
    end
    addon.RefreshReleaseNotesControls()
    popup:Show()
    popup:Raise()
end

function addon.CheckReleaseNotes()
    local state = WIMMaxDB.releaseNotes
    if state.announcedBuild ~= addon.buildLabel then
        state.announcedBuild = addon.buildLabel
        chat("Updated to " .. addon.buildLabel .. ". Type \"/wimmax whatsnew\" to view the release notes.")
    end
    if state.read ~= release and addon.Option("showWhatsNew") then addon.OpenReleaseNotes() end
end

function addon.ResetReleaseNotes()
    WIMMaxDB.releaseNotes = {}
    WIMMaxDB.showWhatsNew = true
    if popup then popup:Hide() end
    addon.RefreshNewsOptions()
    chat("Update test ready. Type /reload to show the update notice and What's New.")
end

local _, addon = ...
if not addon.hasWIM then return end

local path = "Interface\\AddOns\\WIM_Max\\Textures\\"
local gold = {1, 0.83, 0.48}
local goldHover = {1, 0.92, 0.70}

local function makeIcons(tab)
    -- A mouse-transparent child paints above the skin's native highlight.
    local icons = CreateFrame("Frame", nil, tab)
    icons:SetAllPoints()
    icons:EnableMouse(false)
    local function glyph(file)
        local tex = icons:CreateTexture(nil, "ARTWORK")
        tex:SetTexture(path .. file)
        tex:SetTexCoord(2/16, 14/16, 2/16, 14/16)
        tex:SetSize(12, 12)
        tex:Hide()
        return tex
    end
    icons.draft = glyph("tab_draft.tga")
    icons.unread = glyph("tab_unread.tga")

    tab.wimMaxIcons = icons
    return icons
end

local function pulseUnread(icons)
    local tab = icons:GetParent()
    local win = tab.childObj
    local wave
    if win and (win.unreadCount or 0) > 0 then
        -- Peak during WIM's highlighted second; meet at mid-brightness on each toggle.
        local phase = math.min(1, tab.tabStrip.flashTrack_elapsed or 0)
        wave = math.sin(math.pi * phase) * (tab.flashOn and 1 or -1)
    else
        -- Max's unread rim takes 0.8 seconds per half-cycle.
        wave = math.cos((GetTime() - icons.pulseStart) * math.pi / 0.8)
    end
    icons.unread:SetAlpha(0.75 + 0.25 * wave)
end

local function updateTab(tab, padding, inset, y, force)
    local win = tab.childObj
    local background = padding and win and addon.IsBackgroundTab(win)
    local whisper = background and win.type == "whisper"
    local draft = whisper and addon.Option("showTabDraft") and win.wimMaxHasDraft or false
    local unread = false
    if whisper and addon.Option("showTabUnread") then
        unread = (win.unreadCount or 0) > 0
            or (win.wimMaxUnreadRim and win.wimMaxUnreadRim:IsShown())
            or (win.wimMaxHasScrollUnread and win.wimMaxHasScrollUnread()) or false
    elseif background and win.type == "chat" and addon.Option("showTabUnread") then
        unread = (win.unreadCount or 0) > 0
    end
    local icons = tab.wimMaxIcons
    if not icons then
        if not draft and not unread then return end
        icons = makeIcons(tab)
    end
    local hovered = (draft or unread) and tab:IsMouseOver() or false
    if not force and icons.inset == inset and icons.hasDraft == draft and icons.hasUnread == unread and icons.hovered == hovered and (not unread or icons.pulseOwner == win) then return end
    if unread and (not icons.hasUnread or icons.pulseOwner ~= win) then
        icons.pulseOwner = win
        icons.pulseStart = GetTime()
        icons:SetScript("OnUpdate", pulseUnread)
        pulseUnread(icons)
    elseif not unread and icons.hasUnread then
        icons:SetScript("OnUpdate", nil)
        icons.pulseOwner = nil
        icons.unread:SetAlpha(1)
    end
    icons.hasDraft, icons.hasUnread, icons.hovered = draft, unread, hovered
    icons.draft:SetShown(draft)
    icons.unread:SetShown(unread)
    icons.inset = inset
    icons.unread:SetPoint("RIGHT", icons, "RIGHT", -inset, y)
    icons.draft:SetPoint("RIGHT", icons, "RIGHT", -inset - (unread and 15 or 0), y)
    local color = hovered and goldHover or gold
    icons.draft:SetVertexColor(unpack(color))
    icons.unread:SetVertexColor(unpack(color))
    -- Keep WIM's active skin padding when no icon is displayed.
    local reserve = draft and unread and inset + 30 or (draft or unread) and inset + 15 or 0
    if padding then
        tab.text:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -math.max(padding[2] or 0, reserve), padding[4] or 0)
    end
end

-- WIM draws its 32-texel caps at 16 UI units. The face of the Max tab
-- starts at texel 4 and ends before texel 125 of the 128-texel artwork.
local faceLeft, faceRight = 4, 125
local leftInset, rightInset = faceLeft / 2, (128 - faceRight) / 2
local innerTop = 3.75
local function updateSelectedEdge(tab, selected, pixel)
    local line = tab.wimMaxSelectedLine
    local left, right, middle = tab.sleft, tab.sright, tab.smiddle
    if not selected then
        if not line or not line:IsShown() then return end
        line:Hide()
        left:SetWidth(tab.left:GetWidth())
        right:SetWidth(tab.right:GetWidth())
        left:SetTexCoord(tab.left:GetTexCoord())
        right:SetTexCoord(tab.right:GetTexCoord())
        middle:ClearAllPoints()
        middle:SetPoint("TOPLEFT", tab.left, "TOPRIGHT")
        middle:SetPoint("BOTTOMRIGHT", tab.right, "BOTTOMLEFT")
        return
    end

    if not line then
        line = tab:CreateTexture(nil, "BORDER", nil, 1)
        line:SetColorTexture(106/255, 96/255, 72/255, 1)
        -- The inner rule starts at row 5 of the 32-texel art in a 24-unit tab.
        line:SetPoint("TOPLEFT", tab, "TOPLEFT", leftInset, -innerTop)
        line:SetPoint("TOPRIGHT", tab, "TOPRIGHT", -rightInset, -innerTop)
        line:Hide()
        tab.wimMaxSelectedLine = line
    end
    if not line:IsShown() then
        left:SetWidth(leftInset)
        right:SetWidth(rightInset)
        left:SetTexCoord(0, faceLeft / 128, 0, 1)
        right:SetTexCoord(faceRight / 128, 1, 0, 1)
        middle:ClearAllPoints()
        middle:SetPoint("TOPLEFT", tab, "TOPLEFT", leftInset, 0)
        middle:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -rightInset, 0)
    end
    line:SetHeight(pixel)
    line:Show()
end

local function updateTabEdge(tab, maxSkin, selected)
    local bevel = tab.wimMaxBevel
    local pixel = maxSkin and (PixelUtil and PixelUtil.GetPixelToUIUnitFactor() / tab:GetEffectiveScale() or 1)
    updateSelectedEdge(tab, selected, pixel)
    if not maxSkin then
        if bevel then bevel:Hide() end
        return
    end

    -- One continuous row between the rim and the face, in each state's own bronze.
    if not bevel then
        bevel = tab:CreateTexture(nil, "BORDER", nil, 1)
        bevel:SetPoint("BOTTOMLEFT", tab, "TOPLEFT", leftInset, -innerTop)
        bevel:SetPoint("BOTTOMRIGHT", tab, "TOPRIGHT", -rightInset, -innerTop)
        tab.wimMaxBevel = bevel
    end
    if selected then
        bevel:SetColorTexture(124/255, 102/255, 66/255, 1)
    else
        bevel:SetColorTexture(72/255, 65/255, 53/255, 1)
    end
    bevel:SetHeight(math.min(pixel, innerTop - 1.5))
    bevel:Show()

    -- WIM resets highlight anchors when applying a skin.
    local highlight = tab:GetHighlightTexture()
    if highlight then
        local edge = selected and tab.wimMaxSelectedLine or bevel
        highlight:ClearAllPoints()
        highlight:SetPoint("TOPLEFT", edge, "BOTTOMLEFT")
        highlight:SetPoint("BOTTOMRIGHT", tab, "BOTTOMRIGHT", -rightInset, 1.5)
    end
end

local zeroPadding = {0, 0, 0, 0}
local function refresh(strip, force)
    local family = addon.SkinFamily()
    local skin = WIM.GetSelectedSkin()
    local style = skin and skin.tab_strip and skin.tab_strip.text
    local classic = family == "WIM Classic"
    local inset = classic and 9 or 5
    local y = classic and -2 or 0
    for _, tab in ipairs(strip.tabs) do
        if tab:IsShown() then
            if force then
                local maxSkin = family == "WIM Max"
                local selected = maxSkin and tab.childObj == strip.selected.obj
                updateTabEdge(tab, maxSkin, selected)
            end
            updateTab(tab, family and ((style and style.padding) or zeroPadding), inset, y, force)
        end
    end
end

-- WIM numbers its pooled strips consecutively and reassigns childObj on every UpdateTabs.
local nextStrip = 1
local function attachStrips()
    while _G["WIM_TabStrip" .. nextStrip] do
        local strip = _G["WIM_TabStrip" .. nextStrip]
        nextStrip = nextStrip + 1
        hooksecurefunc(strip, "UpdateTabs", function(self) refresh(self, true) end)
        local elapsed = 0
        strip:HookScript("OnUpdate", function(self, dt)
            elapsed = elapsed + dt
            if elapsed >= 0.1 then
                elapsed = 0
                refresh(self, false)
            end
        end)
        refresh(strip, true)
    end
end
hooksecurefunc(WIM, "GetAvailableTabGroup", attachStrips)
attachStrips()

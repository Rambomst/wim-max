local _, addon = ...
if not addon.hasWIM then return end

function addon.AttachInputLayout(win, box, send, separator, picker)
    local row = CreateFrame("Frame", nil, win)
    row:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 20, 12)
    row:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, 12)
    row:SetHeight(18)
    -- Include the padding painted around the input row.
    row:SetHitRectInsets(-9, -9, -5, -3)
    local function focusInput(_, button)
        if button == "LeftButton" and box:IsVisible() and box:IsMouseEnabled() then
            box:SetFocus()
        end
    end
    row:SetScript("OnMouseDown", focusInput)
    row:EnableMouse(false)
    local view = CreateFrame("ScrollFrame", nil, win)
    view.parentWindow = win
    view:SetClipsChildren(true)
    view:Hide()
    local background = CreateFrame("Frame", nil, win, "BackdropTemplate")
    background:SetBackdrop({bgFile="Interface\\Buttons\\WHITE8X8", edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    background:SetBackdropColor(0.06, 0.05, 0.04, 1)
    background:SetBackdropBorderColor(0.57, 0.47, 0.31)
    background:SetPoint("TOPLEFT", row, -9, 5)
    background:SetPoint("BOTTOMRIGHT", row, 9, -5)
    background:Hide()
    local lowerMargin = background:CreateTexture(nil, "BACKGROUND")
    lowerMargin:SetColorTexture(0.10, 0.085, 0.065, 1)
    lowerMargin:SetPoint("TOPLEFT", background, "BOTTOMLEFT")
    lowerMargin:SetPoint("TOPRIGHT", background, "BOTTOMRIGHT")
    lowerMargin:SetHeight(2)
    -- This border inherits the same animation as the send arrow.
    local draftBorder = CreateFrame("Frame", nil, send:GetParent(), "BackdropTemplate")
    draftBorder:SetAllPoints(background)
    draftBorder:SetBackdrop({edgeFile="Interface\\Buttons\\WHITE8X8", edgeSize=1})
    draftBorder:SetBackdropBorderColor(1, 0.79, 0.43, 1)
    draftBorder:Hide()
    win.wimMaxExpandedDraftBorder = draftBorder
    local marks = CreateFrame("Frame", nil, win)
    marks:EnableMouse(false)
    local function arrow()
        local a = marks:CreateTexture(nil, "OVERLAY")
        a:SetTexture("Interface\\AddOns\\WIM_Max\\Textures\\picker_tip.tga")
        a:SetVertexColor(0.92, 0.78, 0.55)
        a:SetSize(8, 8)
        a:Hide()
        return a
    end
    local first, last = arrow(), arrow()
    local measure = win:CreateFontString(nil, "ARTWORK")
    measure:Hide()
    local inner
    for _, region in ipairs({box:GetRegions()}) do
        if region:IsObjectType("FontString") then inner = region break end
    end
    local active, extra = false, 0
    local rightInset = -32
    local idleChild
    local function owner() return win end
    local cx, cy = 0, 0
    local caretByte, classicHidden = nil, 0
    local leftGap, rightGap = 0, 0
    local function layoutClassic(withPicker)
        local points = WIM.GetSelectedSkin().message_window.widgets.msg_box.points
        for _, point in ipairs(points) do
            local gap = point[1] == "BOTTOMRIGHT" and -(rightGap + (withPicker and 22 or 0)) or leftGap
            box:SetPoint(point[1], win, point[3], point[4] + gap, point[5])
        end
        if withPicker then picker:SetPoint("LEFT", box, "RIGHT", rightGap + 1, 0) end
    end
    local follow = false
    local function grow(amount)
        if extra == amount then return end
        local delta = amount - extra
        extra = amount
        win:SetHeight(win:GetHeight() + delta)
    end
    local function update()
        local family = addon.SkinFamily()
        if not family or not box:IsVisible() then first:Hide() last:Hide() return end
        local input = win.wimChrome and win.wimChrome.input
        local scroll = active and view or (win.wimBoxInScroll and input and input.scroll)
        local _, fontHeight = box:GetFont()
        local line = inner and inner.GetLineHeight and inner:GetLineHeight() or fontHeight
        line = math.max(1, line or 14)
        if active then
            view.lineHeight = line
            local lines = inner and inner:GetNumLines() or math.ceil(box:GetHeight()/line)
            grow(math.max(0, math.min(lines, addon.Option("maxInputLines")) - 1) * line)
            if math.abs(row:GetHeight() - (18 + extra)) > 0.01 then row:SetHeight(18 + extra) end
            local padding = math.max(0, 18 - line)
            local inset = math.min(padding, math.floor(padding / 2 + 0.5))
            local bottomInset = extra > 0 and padding - inset or 0
            if view.bottomInset ~= bottomInset then
                view.bottomInset = bottomInset
                view:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", rightInset, bottomInset)
            end
            if view.textInset ~= inset then
                view.textInset = inset
                view:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -inset)
            end
            if win.wimMaxExpandedInput ~= (extra > 0) then
                win.wimMaxExpandedInput = extra > 0
                addon.SyncExpandedArtwork(win)
            end
            addon.SyncTextboxFocus(win)
            local margin = extra > 0 and 2 or 0
            if row.margin ~= margin then
                row.margin = margin
                row:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 20, 12 + margin)
                row:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, 12 + margin)
            end
            separator:SetHeight(13 + extra)
            background:SetShown(extra > 0)
            if extra > 0 then
                local c = addon.Option("accent")
                local r, g, b = 0.57, 0.47, 0.31
                if c then r, g, b = unpack(c) end
                if box:HasFocus() and addon.Option("highlightTextbox") then
                    r, g, b = 0.22 + 0.78*r, 0.22 + 0.78*g, 0.22 + 0.78*b
                end
                background:SetBackdropBorderColor(r, g, b)
            end
            if win.wimMaxFooter then win.wimMaxFooter() end
        end
        first:ClearAllPoints()
        last:ClearAllPoints()
        if scroll then
            local range = math.max(0, box:GetHeight() - scroll:GetHeight())
            local offset = scroll:GetVerticalScroll()
            if not active and family == "WIM Modern" then
                range = math.max(range, scroll:GetVerticalScrollRange())
                offset = win.wimInputScrollOfs or offset
            end
            if active and follow then
                local top = math.max(0, -cy)
                offset = math.max(0, math.min(range, math.min(top, math.max(offset, top + line - scroll:GetHeight()))))
                scroll:SetVerticalScroll(offset)
                follow = false
            end
            first:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", -2, 0)
            last:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", -2, 0)
            -- Keep the arrows clear of the picker on the first row.
            if family == "WIM Modern" or active then
                first:SetPoint("TOPRIGHT", scroll, "TOPRIGHT", active and 10 or 11, 0)
                last:SetPoint("BOTTOMRIGHT", scroll, "BOTTOMRIGHT", active and 10 or 11, 0)
            end
            first:SetRotation(math.pi)
            last:SetRotation(0)
            first:SetShown(offset > 1)
            last:SetShown(range - offset > 1)
        else
            local l, r = box:GetTextInsets()
            local width = box:GetWidth() - l - r
            local text = box:GetText() or ""
            measure:SetFont(box:GetFont())
            measure:SetText(text)
            local total = measure:GetUnboundedStringWidth()
            local hidden = 0
            if total > width then
                local pos = box:GetCursorPosition()
                if family == "WIM Classic" then
                    -- The byte index may advance before the client reports the new caret geometry.
                    if pos == 0 then
                        classicHidden = 0
                    elseif pos == caretByte then
                        measure:SetText(text:sub(1, pos))
                        classicHidden = math.max(0, measure:GetUnboundedStringWidth() - cx)
                    end
                    hidden = classicHidden
                else
                    measure:SetText(text:sub(1, pos))
                    hidden = math.max(0, measure:GetUnboundedStringWidth() - cx)
                end
            elseif family == "WIM Classic" then
                classicHidden = 0
            end
            first:SetRotation(-math.pi/2)
            last:SetRotation(math.pi/2)
            first:SetPoint("RIGHT", box, "LEFT", family == "WIM Classic" and -3 or l, 0)
            last:SetPoint("LEFT", box, "RIGHT", family == "WIM Classic" and 3 or -r, 0)
            local showLeft = total > width and hidden > 1
            local showRight = total - hidden > width + 1
            if family == "WIM Classic" then
                -- Decide whether the draft fits using the width with both arrow slots released.
                local overflow = total > width + leftGap + rightGap + 1
                local pos = box:GetCursorPosition()
                showLeft = overflow and pos > 0 and (pos == #text or showLeft)
                showRight = overflow and pos < #text and (pos == 0 or showRight)
                local left = showLeft and 10 or 0
                local right = showRight and 13 or 0
                if left ~= leftGap or right ~= rightGap then
                    leftGap, rightGap = left, right
                    layoutClassic(picker.enabled)
                end
            end
            first:SetShown(showLeft)
            last:SetShown(showRight)
        end
    end
    local queued = false
    local function queue()
        if queued then return end
        queued = true
        C_Timer.After(0, function() queued = false update() end)
    end
    -- WIM resets non-custom windows to their base size in UpdateProps,
    -- including when it assigns a pooled window to a new conversation.
    hooksecurefunc(win, "UpdateProps", function()
        if active and extra > 0 and not win.customSize then
            extra = 0
            queue()
        end
    end)
    box:HookScript("OnCursorChanged", function(_, x, y)
        local pos = box:GetCursorPosition()
        if x ~= cx or y ~= cy or pos ~= caretByte then
            cx, cy, caretByte, follow = x, y, pos, true
            queue()
        end
    end)
    box:HookScript("OnTextChanged", function() follow = true queue() end)
    box:HookScript("OnSizeChanged", queue)
    box:HookScript("OnEditFocusGained", queue)
    box:HookScript("OnEditFocusLost", queue)
    box:HookScript("OnHide", function() row:EnableMouse(false) queue() end)
    box:HookScript("OnShow", queue)
    win:HookScript("OnSizeChanged", queue)
    view:SetScript("OnSizeChanged", function(_, width)
        if active and width > 0 and math.abs(box:GetWidth()-width)>0.1 then box:SetWidth(width) end
        queue()
    end)
    view:SetScript("OnMouseDown", focusInput)
    view:EnableMouseWheel(true)
    view:SetScript("OnMouseWheel", function(_, delta)
        view:SetVerticalScroll(math.max(0, math.min(view:GetVerticalScrollRange(), view:GetVerticalScroll()-delta*(view.lineHeight or 16))))
        queue()
    end)
    local layingOut = false
    return function(withPicker)
        if layingOut then return end
        layingOut = true
        local max = addon.SkinFamily() == "WIM Max"
        local wanted = max and addon.Option("maxMultiline")
        local input = win.wimChrome and win.wimChrome.input
        if addon.SkinFamily() == "WIM Modern" and input and input.scroll and not input.scroll.wimMaxArrowHook then
            input.scroll.wimMaxArrowHook = true
            input.scroll:HookScript("OnVerticalScroll", queue)
            input.scroll:HookScript("OnScrollRangeChanged", queue)
            input.scroll:HookScript("OnSizeChanged", queue)
            hooksecurefunc(input.scroll, "SetVerticalScroll", queue)
        end
        if wanted then
            rightInset = withPicker and -54 or -32
            active = true
            win.wimMaxInputView = row
            view:SetPoint("TOPLEFT", row, "TOPLEFT", 0, -(view.textInset or 0))
            view:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", rightInset, view.bottomInset or 0)
            view:SetFrameLevel(win.widgets.Backdrop:GetFrameLevel()+3)
            background:SetFrameLevel(view:GetFrameLevel()-1)
            row:SetHeight(18 + extra)
            view:Show()
            if view:GetScrollChild() ~= box then view:SetScrollChild(box) end
            box.GetParent = owner
            if not box:IsMultiLine() then box:SetMultiLine(true) end
            box:ClearAllPoints()
            box:SetPoint("TOPLEFT", view)
            box:SetWidth(math.max(1,view:GetWidth()))
            box:SetFrameLevel(view:GetFrameLevel()+1)
            send:GetParent():SetParent(win)
            send:GetParent():SetFrameLevel(box:GetFrameLevel()+4)
            send:ClearAllPoints()
            send:SetPoint("RIGHT", row, "RIGHT", 4, 1)
        elseif active then
            active = false
            win.wimMaxInputView = nil
            win.wimMaxExpandedInput = nil
            if max then addon.SyncExpandedArtwork(win) end
            -- WIM may already have moved the EditBox into the new Modern scroller.
            local nativeScroll = win.wimBoxInScroll and input and input.scroll
            if not (nativeScroll and nativeScroll:GetScrollChild() == box) then
                if box.GetParent == owner then box.GetParent = nil end
                box:SetParent(win)
                if view:GetScrollChild() == box then
                    if not idleChild then
                        idleChild = CreateFrame("Frame", nil, view)
                        idleChild:SetSize(1, 1)
                    end
                    view:SetScrollChild(idleChild)
                end
                box:SetFrameLevel(win.widgets.Backdrop:GetFrameLevel() + 1)
                box:SetMultiLine(false)
                if max or addon.SkinFamily() == "WIM Classic" or select(2, box:GetPoint(1)) == view then
                    box:ClearAllPoints()
                    local points = WIM.GetSelectedSkin().message_window.widgets.msg_box.points
                    for _, point in ipairs(points) do
                        local target = point[2] == "window" and win or win.widgets[point[2]]
                        box:SetPoint(point[1], target, point[3], point[4], point[5])
                    end
                end
            end
            view:Hide()
            background:Hide()
            draftBorder:Hide()
            separator:SetHeight(13)
            send:GetParent():SetParent(box)
            send:ClearAllPoints()
            send:SetPoint("RIGHT", box, "RIGHT", 4, 1)
            grow(0)
        end
        if max then
            if not wanted then
                row:SetHeight(18)
                row.margin = 0
                row:SetPoint("BOTTOMLEFT", win, "BOTTOMLEFT", 20, 12)
                row:SetPoint("BOTTOMRIGHT", win, "BOTTOMRIGHT", -20, 12)
            end
            -- Keep text selection and the footer buttons above the padding.
            row:SetFrameLevel(math.max(0, (wanted and view or box):GetFrameLevel() - 1))
        end
        row:EnableMouse(max and box:IsVisible() and box:IsMouseEnabled())
        layingOut = false
        marks:SetFrameLevel(math.max(view:GetFrameLevel(), box:GetFrameLevel())+8)
        queue()
    end, layoutClassic
end

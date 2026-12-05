local _, addon = ...
if not addon.hasWIM then return end

local atlas = "Interface\\AddOns\\WIM_Max\\Textures\\roster_arcs.png"
local order = {"online", "afk", "dnd", "offline"}
local labels = {online = "Online", afk = "AFK", dnd = "DND", offline = "Offline"}
local guildOrder = {"online", "offline"}
local ringOption = {party = "partyRing", raid = "raidRing", guild = "guildRing", officer = "officerRing", battleground = "instanceRing"}
local visible = {}

local function addMember(list, unit, name, connected)
    local status = "online"
    if not connected then status = "offline"
    elseif UnitIsAFK(unit) then status = "afk"
    elseif UnitIsDND(unit) then status = "dnd" end
    list[#list + 1] = {name = name or UNKNOWN, status = status}
end

local function roster(kind)
    local list = {}
    local instance = kind == "battleground"
    if instance and not IsInGroup(LE_PARTY_CATEGORY_INSTANCE) then return list end
    if kind == "raid" or (instance and IsInRaid(LE_PARTY_CATEGORY_INSTANCE)) then
        if not IsInRaid() then return list end
        for i = 1, GetNumGroupMembers(instance and LE_PARTY_CATEGORY_INSTANCE or nil) do
            local name, _, _, _, _, _, _, connected = GetRaidRosterInfo(i)
            if name then addMember(list, "raid"..i, name, connected) end
        end
    else
        addMember(list, "player", UnitName("player"), true)
        for i = 1, 4 do
            local unit = "party"..i
            if UnitExists(unit) then
                addMember(list, unit, GetUnitName(unit, true), UnitIsConnected(unit))
            end
        end
    end
    if #list <= 5 then
        table.sort(list, function(a, b) return a.name < b.name end)
    end
    return list
end

-- Each cell contains a clockwise white arc beginning at twelve o'clock.
-- Rotate the sample coordinates inside its padded cell to place the arc.
local function setArc(tex, first, last, status)
    local cell = last - first - 1
    local cx = (cell % 16) * 64 + 32
    local cy = math.floor(cell / 16) * 64 + 32
    local angle = first * 2 * math.pi / 128
    local c, s = math.cos(angle), math.sin(angle)
    local function uv(x, y)
        return (cx + c*x + s*y)/1024, (cy - s*x + c*y)/512
    end
    local ulx, uly = uv(-22, -22)
    local llx, lly = uv(-22, 22)
    local urx, ury = uv(22, -22)
    local lrx, lry = uv(22, 22)
    tex:SetTexCoord(ulx, uly, llx, lly, urx, ury, lrx, lry)
    tex:SetVertexColor(unpack(addon.presenceColors[status]))
    tex:Show()
end

local function tooltip(button)
    local ring = button.wimMaxRoster
    if not ring or not ring:IsVisible() then return end
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:SetText(ring.window.widgets.from:GetText() or "")
    local list = ring.members
    if list and #list <= 5 then
        for _, member in ipairs(list) do
            if member.status ~= "online" then
                local color = addon.presenceColors[member.status]
                GameTooltip:AddDoubleLine(member.name, labels[member.status], 1, 1, 1, unpack(color))
            end
        end
        if ring.totals.online == #list then
            GameTooltip:AddLine(#list == 1 and "1 member online" or ("All %d members online"):format(#list), 1, 1, 1)
        end
    else
        for _, status in ipairs(list and order or guildOrder) do
            local color = addon.presenceColors[status]
            local value = tostring(ring.totals[status])
            if not list then
                local onlinePercent = math.floor(100 * ring.totals.online / ring.total + 0.5)
                value = ("%s (%d%%)"):format(value, status == "online" and onlinePercent or 100 - onlinePercent)
            end
            GameTooltip:AddDoubleLine(labels[status], value, color[1], color[2], color[3], 1, 1, 1)
        end
    end
    GameTooltip:Show()
end

local function refresh(window)
    local button = window.widgets.chat_info
    local ring = button.wimMaxRoster
    local kind = window.chatType
    local eligible = addon.SkinFamily() == "WIM Max" and window.type == "chat"
        and ringOption[kind] and button:IsVisible()
    visible[window] = eligible or nil
    if not eligible or not addon.Option(ringOption[kind]) then
        if ring then
            ring:Hide()
            if GameTooltip:IsOwned(button) then GameTooltip:Hide() end
        end
        return
    end
    if not ring then
        ring = CreateFrame("Frame", nil, button)
        ring:SetSize(36, 36)
        ring:SetPoint("CENTER", window.widgets.class_icon)
        ring:EnableMouse(false)
        ring.window = window
        ring.arcs = {}
        button.wimMaxRoster = ring
    end
    local list, total
    local totals = {online = 0, afk = 0, dnd = 0, offline = 0}
    if kind == "officer" then
        total = 0
        local canListen = {}
        for i = 1, GetNumGuildMembers(true) do
            local name, _, rank, _, _, _, _, _, online = GetGuildRosterInfo(i)
            if name and rank then
                if canListen[rank] == nil then
                    canListen[rank] = not not select(3, C_GuildInfo.GuildControlGetRankFlags(rank))
                end
                if canListen[rank] then
                    total = total + 1
                    local status = online and "online" or "offline"
                    totals[status] = totals[status] + 1
                end
            end
        end
    elseif kind == "guild" then
        local members, online = GetNumGuildMembers(true)
        total = members or 0
        if online == nil then
            online = 0
            for i = 1, total do
                if select(9, GetGuildRosterInfo(i)) then online = online + 1 end
            end
        end
        totals.online = math.min(total, online)
        totals.offline = total - totals.online
    else
        list = roster(kind)
        total = #list
        for _, m in ipairs(list) do totals[m.status] = totals[m.status] + 1 end
    end
    ring.members, ring.totals, ring.total = list, totals, total
    local used, before, previous = 0, 0, 0
    local function segment(status, count)
        if count == 0 then return end
        before = before + count
        local boundary = math.floor(before * 128 / total + 0.5)
        if boundary == previous then return end
        used = used + 1
        local tex = ring.arcs[used]
        if not tex then
            tex = ring:CreateTexture(nil, "ARTWORK")
            tex:SetAllPoints()
            tex:SetTexture(atlas, "CLAMP", "CLAMP", "LINEAR")
            ring.arcs[used] = tex
        end
        setArc(tex, previous, boundary, status)
        previous = boundary
    end
    if list and #list <= 5 then
        for _, m in ipairs(list) do segment(m.status, 1) end
    else
        for _, status in ipairs(list and order or guildOrder) do segment(status, totals[status]) end
    end
    for i = used + 1, #ring.arcs do ring.arcs[i]:Hide() end
    if list and kind ~= "battleground" then button:SetText(total) end
    ring:SetShown(used > 0)
    if GameTooltip:IsOwned(button) then
        if used > 0 then tooltip(button) else GameTooltip:Hide() end
    end
end

function addon.RefreshRosterRings()
    for window in pairs(visible) do refresh(window) end
end

hooksecurefunc(WIM, "ApplySkinToWindow", function(window)
    local button = window.widgets.chat_info
    if not button then return end
    if not button.wimMaxRosterHooks then
        button.wimMaxRosterHooks = true
        local function update() refresh(window) end
        button:HookScript("OnShow", update)
        button:HookScript("OnHide", update)
        hooksecurefunc(button, "SetActive", update)
        button:HookScript("OnEnter", tooltip)
        button:HookScript("OnLeave", function(self)
            if self.wimMaxRoster and GameTooltip:IsOwned(self) then GameTooltip:Hide() end
        end)
    end
    refresh(window)
end)

local events = CreateFrame("Frame")
events:RegisterEvent("GUILD_ROSTER_UPDATE")
events:RegisterEvent("GROUP_ROSTER_UPDATE")
events:RegisterEvent("PLAYER_FLAGS_CHANGED")
events:RegisterEvent("UNIT_FLAGS")
events:RegisterEvent("UNIT_CONNECTION")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
local queued, guildChanged, groupChanged = false, false, false
events:SetScript("OnEvent", function(_, event, unit)
    if not next(visible) then return end
    if unit and (event == "UNIT_FLAGS" or event == "PLAYER_FLAGS_CHANGED" or event == "UNIT_CONNECTION")
        and unit ~= "player" and not unit:match("^party%d+$") and not unit:match("^raid%d+$") then return end
    guildChanged = guildChanged or event == "GUILD_ROSTER_UPDATE" or event == "PLAYER_ENTERING_WORLD"
    groupChanged = groupChanged or event ~= "GUILD_ROSTER_UPDATE"
    if queued then return end
    queued = true
    C_Timer.After(0, function()
        queued = false
        for window in pairs(visible) do
            local guildRoster = window.chatType == "guild" or window.chatType == "officer"
            if (guildRoster and guildChanged) or (not guildRoster and groupChanged) then
                refresh(window)
            end
        end
        guildChanged, groupChanged = false, false
    end)
end)

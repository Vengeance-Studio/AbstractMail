-- AbstractMail | Components/FastSend.lua
-- Autocomplete system for mail recipient field

local AM = AbstractMail
local R = AM.Render
local FastSend = {}
AM:AddComponent("FastSend", FastSend)

-- ============================================================
-- Local state
-- ============================================================

local nameDatabase = nil
local lastRefreshTime = 0
local REFRESH_INTERVAL = 5

-- ============================================================
-- Name database builder
-- ============================================================

local function BuildNameDatabase()
    nameDatabase = {}
    local realmName = GetRealmName()
    local factionGroup = UnitFactionGroup("player")
    local playerName = UnitName("player")
    
    -- Add characters
    local characters = AM.storage.global.characters
    for _, entry in ipairs(characters) do
        local name, realm, faction, level, classToken = strsplit("|", entry)
        if realm == realmName and faction == factionGroup and name ~= playerName then
            nameDatabase[name:lower()] = { name = name, source = "character", class = classToken }
        end
    end
    
    -- Add guild members
    if IsInGuild() then
        local memberCount = GetNumGuildMembers()
        for i = 1, memberCount do
            local fullName, _, _, _, _, _, _, _, _, _, classToken = GetGuildRosterInfo(i)
            if fullName then
                local shortName = strsplit("-", fullName)
                if shortName ~= playerName then
                    local key = shortName:lower()
                    if not nameDatabase[key] then
                        nameDatabase[key] = { name = shortName, source = "guild", class = classToken }
                    end
                end
            end
        end
    end
    
    -- Add recent recipients
    local recentList = AM.storage.profile.recentList
    for _, entry in ipairs(recentList) do
        local recentName = strsplit("|", entry)
        if recentName and recentName ~= "" then
            local key = recentName:lower()
            if not nameDatabase[key] then
                nameDatabase[key] = { name = recentName, source = "recent", class = nil }
            end
        end
    end
    
    lastRefreshTime = GetTime()
end

local function GetNameDatabase()
    if not nameDatabase or (GetTime() - lastRefreshTime) > REFRESH_INTERVAL then
        BuildNameDatabase()
    end
    return nameDatabase
end

-- ============================================================
-- Component lifecycle
-- ============================================================

function FastSend:OnLoad() end

function FastSend:OnMailboxOpen()
    if AM.storage.profile.enableAutocomplete then
        self:AttachAutocomplete()
    end
    nameDatabase = nil
end

function FastSend:OnMailboxClose()
    self:DetachAutocomplete()
    if self.suggestionPanel then
        self.suggestionPanel:Hide()
    end
end

function FastSend:AttachAutocomplete()
    if self._attached then return end
    self._attached = true
    self._enabled = true
    
    SendMailNameEditBox:HookScript("OnTextChanged", function(editBox, isUserInput)
        if not isUserInput then return end
        FastSend:HandleTextChange(editBox)
    end)
    
    SendMailNameEditBox:HookScript("OnEditFocusGained", function(editBox)
        FastSend:HandleTextChange(editBox)
    end)
    
    SendMailNameEditBox:HookScript("OnEditFocusLost", function()
        C_Timer.After(0.15, function()
            if FastSend.suggestionPanel then
                FastSend.suggestionPanel:Hide()
            end
        end)
    end)
end

function FastSend:DetachAutocomplete()
    self._enabled = false
end

-- ============================================================
-- Suggestion panel
-- ============================================================

local MAX_SUGGESTIONS = 8

local function CreateSuggestionPanel()
    if FastSend.suggestionPanel then return FastSend.suggestionPanel end
    
    local panel = CreateFrame("Frame", "AbstractMailSuggestions", UIParent, "BackdropTemplate")
    panel:SetBackdrop(R.FRAME_BACKDROP)
    panel:SetBackdropColor(unpack(R.PALETTE.darkBg))
    panel:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    panel:SetFrameStrata("TOOLTIP")
    panel:EnableMouse(true)
    panel:Hide()
    
    panel.rows = {}
    for i = 1, MAX_SUGGESTIONS do
        local row = CreateFrame("Button", nil, panel)
        row:SetHeight(22)
        
        R:AddHoverHighlight(row)
        
        row.nameText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.nameText:SetPoint("LEFT", row, "LEFT", 10, 0)
        row.nameText:SetJustifyH("LEFT")
        
        row.sourceTag = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        row.sourceTag:SetPoint("RIGHT", row, "RIGHT", -10, 0)
        
        row:SetScript("OnClick", function(self)
            local suggName = self._suggestionName
            if suggName then
                SendMailNameEditBox:SetText(suggName)
                SendMailNameEditBox:SetCursorPosition(#suggName)
                panel:Hide()
            end
        end)
        row:Hide()
        
        panel.rows[i] = row
    end
    
    FastSend.suggestionPanel = panel
    return panel
end

-- ============================================================
-- Source tag styling
-- ============================================================

local SOURCE_INFO = {
    character = { label = "char", color = "|cff00CCFF" },
    guild     = { label = "guild", color = "|cff00FF99" },
    recent    = { label = "recent", color = "|cffAAAAAA" },
}

-- ============================================================
-- Text change handler
-- ============================================================

function FastSend:HandleTextChange(editBox)
    if not AM.storage.profile.enableAutocomplete then return end
    if self._enabled == false then return end
    
    local inputText = editBox:GetText()
    if not inputText or #inputText < 2 then
        local panel = CreateSuggestionPanel()
        panel:Hide()
        return
    end
    
    local searchLower = inputText:lower()
    local database = GetNameDatabase()
    local matches = {}
    
    -- Find matches
    for key, data in pairs(database) do
        if key:find(searchLower, 1, true) then
            table.insert(matches, data)
            if #matches >= MAX_SUGGESTIONS then break end
        end
    end
    
    -- Sort matches: exact prefix first, then alphabetical
    table.sort(matches, function(a, b)
        local aKey = a.name:lower()
        local bKey = b.name:lower()
        local aStarts = aKey:sub(1, #searchLower) == searchLower
        local bStarts = bKey:sub(1, #searchLower) == searchLower
        if aStarts ~= bStarts then return aStarts end
        return a.name < b.name
    end)
    
    if #matches == 0 then
        local panel = CreateSuggestionPanel()
        panel:Hide()
        return
    end
    
    -- Display suggestions
    local panel = CreateSuggestionPanel()
    
    for i = 1, MAX_SUGGESTIONS do
        local row = panel.rows[i]
        if i <= #matches then
            local match = matches[i]
            
            -- Highlight matching portion
            local displayName = match.name
            local lowerName = displayName:lower()
            local pos = lowerName:find(searchLower, 1, true)
            if pos then
                local before = displayName:sub(1, pos - 1)
                local matched = displayName:sub(pos, pos + #searchLower - 1)
                local after = displayName:sub(pos + #searchLower)
                
                local classColor = match.class and AM:GetClassColor(match.class) or "|cffDEDEDE"
                displayName = classColor .. before .. "|cff00CCFF" .. matched .. classColor .. after .. "|r"
            else
                local classColor = match.class and AM:GetClassColor(match.class) or "|cffDEDEDE"
                displayName = classColor .. displayName .. "|r"
            end
            
            row.nameText:SetText(displayName)
            
            local sourceInfo = SOURCE_INFO[match.source] or SOURCE_INFO.recent
            row.sourceTag:SetText(sourceInfo.color .. sourceInfo.label .. "|r")
            
            row._suggestionName = match.name
            row:Show()
        else
            row:Hide()
        end
    end
    
    -- Size and position
    local rowCount = math.min(#matches, MAX_SUGGESTIONS)
    panel:SetHeight(rowCount * 22 + 4)
    panel:SetWidth(240)
    
    for i = 1, rowCount do
        local row = panel.rows[i]
        row:SetPoint("TOPLEFT", panel, "TOPLEFT", 2, -2 - (i - 1) * 22)
        row:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -2, -2 - (i - 1) * 22)
    end
    
    -- Position below edit box
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", SendMailNameEditBox, "BOTTOMLEFT", 0, -2)
    panel:Show()
end

-- AbstractMail | Components/AddressBook.lua
-- Contact panel with tabs for characters, guild, and recent recipients

local AM = AbstractMail
local R = AM.Render
local AddressBook = {}
AM:AddComponent("AddressBook", AddressBook)

-- ============================================================
-- Local state
-- ============================================================

local contactPanel = nil
local contactButton = nil
local isMailboxVisible = false
local currentTab = "GUILD"

-- Guild roster cache
local guildData = {}
local guildDataTime = 0
local GUILD_REFRESH_INTERVAL = 10

-- Row pooling
local rowPool = {}
local activeRowList = {}

-- ============================================================
-- Guild roster caching
-- ============================================================

local function UpdateGuildCache()
    guildData = {}
    if not IsInGuild() then return end
    
    if C_GuildInfo and C_GuildInfo.GuildRoster then
        C_GuildInfo.GuildRoster()
    end
    
    local playerName = UnitName("player")
    local filterOnline = AM.storage.profile.guildFilterOnline
    local memberCount = GetNumGuildMembers()
    
    for i = 1, memberCount do
        local name, _, _, level, _, _, _, _, online, _, classToken = GetGuildRosterInfo(i)
        if name then
            local shortName = strsplit("-", name)
            if shortName ~= playerName then
                if not filterOnline or online then
                    local firstLetter = shortName:sub(1, 1):upper()
                    if not guildData[firstLetter] then
                        guildData[firstLetter] = {}
                    end
                    table.insert(guildData[firstLetter], {
                        name = shortName,
                        level = level or 0,
                        class = classToken,
                        online = online,
                    })
                end
            end
        end
    end
    
    -- Sort each letter group
    for _, group in pairs(guildData) do
        table.sort(group, function(a, b)
            if a.online ~= b.online then return a.online end
            return a.name < b.name
        end)
    end
    
    guildDataTime = GetTime()
end

local function GetGuildRoster()
    if not guildData or (GetTime() - guildDataTime) > GUILD_REFRESH_INTERVAL then
        UpdateGuildCache()
    end
    return guildData
end

-- ============================================================
-- Class resolution for mail sender coloring
-- ============================================================

function AddressBook:LookupClass(senderName)
    if not senderName or senderName == "" then return nil end
    local cleanName = strsplit("-", senderName)
    local lowerName = (cleanName or senderName):lower()
    
    -- Check account characters
    if AM.storage and AM.storage.global and AM.storage.global.characters then
        for _, entry in ipairs(AM.storage.global.characters) do
            local charName, _, _, _, classToken = strsplit("|", entry)
            if charName and classToken and charName:lower() == lowerName then
                return classToken
            end
        end
    end
    
    -- Check guild cache
    local roster = GetGuildRoster()
    if roster then
        for _, letterGroup in pairs(roster) do
            for _, member in ipairs(letterGroup) do
                if member.name and member.class and member.name:lower() == lowerName then
                    return member.class
                end
            end
        end
    end
    
    return nil
end

-- ============================================================
-- Data providers for each tab
-- ============================================================

local function GetCharacterList()
    local characters = AM.storage.global.characters
    local realmName = GetRealmName()
    local factionGroup = UnitFactionGroup("player")
    local playerName = UnitName("player")
    local results = {}
    
    for _, entry in ipairs(characters) do
        local name, realm, faction, level, classToken = strsplit("|", entry)
        if realm == realmName and faction == factionGroup and name ~= playerName then
            table.insert(results, {
                name = name,
                level = tonumber(level) or 0,
                class = classToken,
                online = false,
                dataSource = "character",
            })
        end
    end
    table.sort(results, function(a, b) return a.name < b.name end)
    return results
end

local function GetGuildList()
    local roster = GetGuildRoster()
    local results = {}
    local sortedLetters = {}
    
    for letter in pairs(roster) do
        table.insert(sortedLetters, letter)
    end
    table.sort(sortedLetters)
    
    for _, letter in ipairs(sortedLetters) do
        -- Add letter header
        table.insert(results, {
            isHeaderRow = true,
            letter = letter,
            count = #roster[letter],
        })
        for _, member in ipairs(roster[letter]) do
            table.insert(results, {
                name = member.name,
                level = member.level,
                class = member.class,
                online = member.online,
                dataSource = "guild",
            })
        end
    end
    return results
end

local function GetRecentList()
    local recentList = AM.storage.profile.recentList
    local results = {}
    
    for _, entry in ipairs(recentList) do
        local name = strsplit("|", entry)
        if name and name ~= "" then
            table.insert(results, {
                name = name,
                level = 0,
                class = nil,
                online = false,
                dataSource = "recent",
            })
        end
    end
    return results
end

-- ============================================================
-- Row management
-- ============================================================

local ROW_HEIGHT = 22
local HEADER_HEIGHT = 20

local function GetRow(parent, isHeader)
    local row = table.remove(rowPool)
    if row then
        row:SetParent(parent)
        row:Show()
        return row
    end
    
    -- Create new row
    row = CreateFrame("Button", nil, parent)
    row:SetHeight(isHeader and HEADER_HEIGHT or ROW_HEIGHT)
    
    if not isHeader then
        R:AddHoverHighlight(row)
        
        row.nameLabel = R:CreateFontString(row, "normal")
        row.nameLabel:SetPoint("LEFT", row, "LEFT", 12, 0)
        row.nameLabel:SetJustifyH("LEFT")
        
        row.levelLabel = R:CreateFontString(row, "small")
        row.levelLabel:SetPoint("RIGHT", row, "RIGHT", -12, 0)
        row.levelLabel:SetTextColor(unpack(R.PALETTE.dimText))
        
        row.statusDot = row:CreateTexture(nil, "OVERLAY")
        row.statusDot:SetSize(6, 6)
        row.statusDot:SetPoint("LEFT", row, "LEFT", 2, 0)
        row.statusDot:Hide()
    else
        row.headerText = R:CreateFontString(row, "small")
        row.headerText:SetPoint("LEFT", row, "LEFT", 8, 0)
        row.headerText:SetTextColor(unpack(R.PALETTE.primary))
    end
    
    return row
end

local function RecycleRows()
    for _, row in ipairs(activeRowList) do
        row:Hide()
        row:ClearAllPoints()
        if row.statusDot then row.statusDot:Hide() end
        table.insert(rowPool, row)
    end
    wipe(activeRowList)
end

function AddressBook:OnLoad() end

function AddressBook:OnMailboxOpen()
    if AM.storage.profile.displayGuild or AM.storage.profile.displayCharacters or AM.storage.profile.displayRecent then
        -- Hook will be set up when panel is built
    end
end

function AddressBook:OnMailboxClose()
    if contactPanel then
        contactPanel:Hide()
    end
end

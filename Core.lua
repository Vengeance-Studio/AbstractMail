-- AbstractMail | Core.lua
-- Lightweight address book dropdown for WoW mail

local ADDON_NAME = "AbstractMail"
AbstractMail = AbstractMail or {}
local AM = AbstractMail

AM.version = "1.0.0"
AM.storage = nil
local T = {}

-- ============================================================
-- Utilities
-- ============================================================

function AM:ShowMessage(msg)
    DEFAULT_CHAT_FRAME:AddMessage("|cff9D5FFF[AbstractMail]|r " .. msg)
end

function AM:GetText(key)
    if AbstractMailLocale and AbstractMailLocale[key] then
        return AbstractMailLocale[key]
    end
    return key
end

function AM:GetClassColor(classToken)
    if classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken] then
        local c = RAID_CLASS_COLORS[classToken]
        return c.r, c.g, c.b
    end
    return 0.78, 0.78, 0.78
end

-- ============================================================
-- Database management
-- ============================================================

local function SetupDatabase()
    AbstractMailData = AbstractMailData or {}
    
    if not AbstractMailData.characters then
        AbstractMailData.characters = {}
    end
    if not AbstractMailData.recentList then
        AbstractMailData.recentList = {}
    end
    
    AM.storage = AbstractMailData
end

function AM:RegisterCharacter()
    if not AM.storage then return end
    
    local name = UnitName("player")
    local realm = GetRealmName()
    local faction = UnitFactionGroup("player")
    
    if not name or not realm or not faction then return end
    
    local fullName = name .. "-" .. realm
    local _, className = UnitClass("player")
    
    -- Remove if exists
    for i = #AM.storage.characters, 1, -1 do
        if AM.storage.characters[i].name == fullName then
            table.remove(AM.storage.characters, i)
        end
    end
    
    -- Add current character
    table.insert(AM.storage.characters, {
        name = fullName,
        realm = realm,
        faction = faction,
        class = className
    })
end

function AM:ScanAccountCharacters()
    if not AM.storage then return end
    
    -- Use C_AccountInfo to get all characters if available
    if C_AccountInfo and C_AccountInfo.GetIDsForConnectedCharacters then
        local characterGUIDs = C_AccountInfo.GetIDsForConnectedCharacters()
        if characterGUIDs then
            for _, guid in ipairs(characterGUIDs) do
                local info = C_AccountInfo.GetAccountInfoByGUID(guid)
                if info and info.characterName and info.realmName then
                    local fullName = info.characterName .. "-" .. info.realmName
                    
                    -- Check if already exists
                    local exists = false
                    for _, char in ipairs(AM.storage.characters) do
                        if char.name == fullName then
                            exists = true
                            break
                        end
                    end
                    
                    if not exists then
                        table.insert(AM.storage.characters, {
                            name = fullName,
                            realm = info.realmName,
                            faction = info.factionName or "Unknown",
                            class = info.className or "WARRIOR"
                        })
                    end
                end
            end
        end
    end
    
    -- Also scan BNet friends for same-account characters
    if BNConnected() and C_BattleNet then
        local numBNetTotal, numBNetOnline = BNGetNumFriends()
        if numBNetTotal and numBNetTotal > 0 then
            for i = 1, numBNetTotal do
                local accountInfo = C_BattleNet.GetFriendAccountInfo(i)
                if accountInfo and accountInfo.gameAccountInfo and accountInfo.gameAccountInfo.isOnline then
                    local gameInfo = accountInfo.gameAccountInfo
                    if gameInfo.characterName and gameInfo.realmName then
                        local fullName = gameInfo.characterName .. "-" .. gameInfo.realmName
                        local exists = false
                        for _, char in ipairs(AM.storage.characters) do
                            if char.name == fullName then
                                exists = true
                                break
                            end
                        end
                        
                        if not exists then
                            table.insert(AM.storage.characters, {
                                name = fullName,
                                realm = gameInfo.realmName,
                                faction = gameInfo.factionName or "Unknown",
                                class = gameInfo.className or "WARRIOR"
                            })
                        end
                    end
                end
            end
        end
    end
end

function AM:LogRecent(recipientName)
    if not AM.storage or not recipientName or recipientName == "" then return end
    
    -- Remove if exists
    for i = #AM.storage.recentList, 1, -1 do
        if AM.storage.recentList[i] == recipientName then
            table.remove(AM.storage.recentList, i)
        end
    end
    
    table.insert(AM.storage.recentList, 1, recipientName)
    
    -- Keep max 10
    while #AM.storage.recentList > 10 do
        table.remove(AM.storage.recentList)
    end
end

-- ============================================================
-- Event handling
-- ============================================================

local mainFrame = CreateFrame("Frame")
mainFrame:RegisterEvent("ADDON_LOADED")
mainFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
mainFrame:RegisterEvent("MAIL_SEND_SUCCESS")
mainFrame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")

mainFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == ADDON_NAME then
            T = AbstractMailLocale or {}
            SetupDatabase()
            
            AM:ShowMessage("v" .. AM.version .. " loaded. Address book enabled.")
            mainFrame:UnregisterEvent("ADDON_LOADED")
        end
        
    elseif event == "PLAYER_ENTERING_WORLD" then
        AM:RegisterCharacter()
        -- Delay character scan to ensure APIs are ready
        C_Timer.After(2, function()
            AM:ScanAccountCharacters()
        end)
        
    elseif event == "MAIL_SEND_SUCCESS" then
        local recipientName = SendMailNameEditBox and SendMailNameEditBox:GetText() or ""
        if recipientName ~= "" then
            AM:LogRecent(recipientName)
        end
        
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        local interactionType = ...
        if interactionType == Enum.PlayerInteractionType.MailInfo then
            -- Mailbox opened - attach address book dropdown if needed
            if AM.AddressBook and AM.AddressBook.AttachToMailFrame then
                C_Timer.After(0.1, function()
                    AM.AddressBook:AttachToMailFrame()
                end)
            end
        end
    end
end)

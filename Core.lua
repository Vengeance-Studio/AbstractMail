-- AbstractMail | Core.lua
-- Lightweight address book dropdown for WoW mail

local ADDON_NAME = "AbstractMail"
AbstractMail = AbstractMail or {}
local AM = AbstractMail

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
    if not AbstractMailData.settings then
        AbstractMailData.settings = {
            colorScheme = "class",
            fontSize = "medium",
        }
    end
    
    AM.storage = AbstractMailData
end

function AM:RegisterCharacter()
    if not AM.storage then return end
    
    local name = UnitName("player")
    local realm = GetRealmName()
    local faction = UnitFactionGroup("player")
    local level = UnitLevel("player")
    local _, className = UnitClass("player")
    
    if not name or not realm or not faction then return end
    
    local fullName = name .. "-" .. realm
    
    -- Remove if exists (to update level/class if changed)
    for i = #AM.storage.characters, 1, -1 do
        if AM.storage.characters[i].name == fullName then
            table.remove(AM.storage.characters, i)
        end
    end
    
    -- Add/update current character
    table.insert(AM.storage.characters, {
        name = fullName,
        realm = realm,
        faction = faction,
        level = level or 1,
        class = className
    })
end

-- Remove the ScanAccountCharacters function - it doesn't work reliably
-- Characters will be discovered as you log into them (like TomoMail does)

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

function AM:RemoveCharacter(fullName)
    if not AM.storage or not fullName then return end
    
    for i = #AM.storage.characters, 1, -1 do
        if AM.storage.characters[i].name == fullName then
            table.remove(AM.storage.characters, i)
            AM:ShowMessage("Removed character: " .. fullName)
            return true
        end
    end
    return false
end

function AM:RemoveRecent(name)
    if not AM.storage or not name then return end
    
    for i = #AM.storage.recentList, 1, -1 do
        if AM.storage.recentList[i] == name then
            table.remove(AM.storage.recentList, i)
            AM:ShowMessage("Removed from recent: " .. name)
            return true
        end
    end
    return false
end

-- ============================================================
-- Event handling
-- ============================================================

local lastRecipient = nil

-- Hook SendMail to capture the recipient before it's cleared
local originalSendMail = SendMail
function SendMail(recipient, subject)
    if recipient and recipient ~= "" then
        lastRecipient = recipient
    end
    return originalSendMail(recipient, subject)
end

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
            mainFrame:UnregisterEvent("ADDON_LOADED")
        end
        
    elseif event == "PLAYER_ENTERING_WORLD" then
        AM:RegisterCharacter()
        
    elseif event == "MAIL_SEND_SUCCESS" then
        if lastRecipient and lastRecipient ~= "" then
            AM:LogRecent(lastRecipient)
            lastRecipient = nil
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

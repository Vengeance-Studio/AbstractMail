-- AbstractMail | Main.lua
-- Core addon initialization and module management

local ADDON_NAME = "AbstractMail"
local T = nil  -- Localization table

-- ============================================================
-- Global namespace
-- ============================================================
AbstractMail = {
    version = "1.0.0",
    components = {},
    storage = nil,
}

local AM = AbstractMail

-- ============================================================
-- Public utilities
-- ============================================================

function AM:AddComponent(name, component)
    self.components[name] = component
    component.componentName = name
end

function AM:GetClassColor(classToken)
    if classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken] then
        local c = RAID_CLASS_COLORS[classToken]
        return string.format("|cFF%02x%02x%02x", c.r * 255, c.g * 255, c.b * 255)
    end
    return "|cFFFFFFFF"
end

function AM:GetClassColorRGB(classToken)
    if classToken and RAID_CLASS_COLORS and RAID_CLASS_COLORS[classToken] then
        local c = RAID_CLASS_COLORS[classToken]
        return c.r, c.g, c.b
    end
    return 1, 1, 1
end

function AM:GetText(key)
    return (T and T[key]) or key
end

function AM:ShowMessage(message)
    DEFAULT_CHAT_FRAME:AddMessage("|cff00CCFFAbstractMail|r " .. (message or ""))
end

function AM:SetMailRecipient(recipientName)
    if SendMailNameEditBox then
        SendMailNameEditBox:SetText(recipientName)
        SendMailNameEditBox:SetFocus()
        self:LogRecent(recipientName)
    end
end

-- ============================================================
-- Database management
-- ============================================================

local function MergeDefaultData(target, defaults)
    for key, value in pairs(defaults) do
        if type(value) == "table" then
            if type(target[key]) ~= "table" then
                target[key] = {}
            end
            MergeDefaultData(target[key], value)
        elseif target[key] == nil then
            target[key] = value
        end
    end
end

local function SetupDatabase()
    if type(AbstractMailData) ~= "table" then
        AbstractMailData = {}
    end
    if type(AbstractMailData.global) ~= "table" then
        AbstractMailData.global = {}
    end
    if type(AbstractMailData.profiles) ~= "table" then
        AbstractMailData.profiles = {}
    end
    
    MergeDefaultData(AbstractMailData.global, AbstractMailData_Defaults.global)
    
    local profileID = UnitName("player") .. "-" .. GetRealmName()
    if type(AbstractMailData.profiles[profileID]) ~= "table" then
        AbstractMailData.profiles[profileID] = {}
    end
    MergeDefaultData(AbstractMailData.profiles[profileID], AbstractMailData_Defaults.profile)
    
    AM.storage = {
        global = AbstractMailData.global,
        profile = AbstractMailData.profiles[profileID],
    }
end

-- ============================================================
-- Recent recipients tracking
-- ============================================================

function AM:LogRecent(recipientName)
    if not recipientName or recipientName == "" then return end
    local realmName = GetRealmName()
    local factionGroup = UnitFactionGroup("player") or "Neutral"
    local entryData = recipientName .. "|" .. realmName .. "|" .. factionGroup
    
    local recentList = self.storage.profile.recentList
    
    -- Remove existing entry
    for i = #recentList, 1, -1 do
        local name = strsplit("|", recentList[i])
        if name == recipientName then
            table.remove(recentList, i)
        end
    end
    
    -- Add to front
    table.insert(recentList, 1, entryData)
    
    -- Trim to max size
    local maxCount = self.storage.profile.maxRecentCount or 10
    while #recentList > maxCount do
        table.remove(recentList)
    end
end

-- ============================================================
-- Main event frame
-- ============================================================

local mainFrame = CreateFrame("Frame", "AbstractMailFrame")

mainFrame:RegisterEvent("ADDON_LOADED")
mainFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
mainFrame:RegisterEvent("MAIL_SEND_SUCCESS")
mainFrame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_SHOW")
mainFrame:RegisterEvent("PLAYER_INTERACTION_MANAGER_FRAME_HIDE")
mainFrame:RegisterEvent("MAIL_INBOX_UPDATE")

mainFrame:SetScript("OnEvent", function(self, event, ...)
    if event == "ADDON_LOADED" then
        local addonName = ...
        if addonName == ADDON_NAME then
            T = AbstractMailLocale
            SetupDatabase()
            
            for _, component in pairs(AM.components) do
                if component.OnLoad then
                    component:OnLoad()
                end
            end
            
            AM:ShowMessage("v" .. AM.version .. " loaded. Type |cff00CCFF/amail|r for settings.")
            mainFrame:UnregisterEvent("ADDON_LOADED")
        end
        
    elseif event == "PLAYER_ENTERING_WORLD" then
        AM:RegisterCharacter()
        for _, component in pairs(AM.components) do
            if component.OnWorldEnter then
                component:OnWorldEnter()
            end
        end
        
    elseif event == "MAIL_SEND_SUCCESS" then
        local recipientName = SendMailNameEditBox and SendMailNameEditBox:GetText() or ""
        if recipientName ~= "" then
            AM:LogRecent(recipientName)
        end
        for _, component in pairs(AM.components) do
            if component.OnMailSent then
                component:OnMailSent(recipientName)
            end
        end
        
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_SHOW" then
        local interactionType = ...
        if interactionType == Enum.PlayerInteractionType.MailInfo then
            for _, component in pairs(AM.components) do
                if component.OnMailboxOpen then
                    component:OnMailboxOpen()
                end
            end
        end
        
    elseif event == "PLAYER_INTERACTION_MANAGER_FRAME_HIDE" then
        local interactionType = ...
        if interactionType == Enum.PlayerInteractionType.MailInfo then
            for _, component in pairs(AM.components) do
                if component.OnMailboxClose then
                    component:OnMailboxClose()
                end
            end
        end
    
    elseif event == "MAIL_INBOX_UPDATE" then
        -- Inbox data received from server, refresh mail list
        for _, component in pairs(AM.components) do
            if component.OnInboxUpdate then
                component:OnInboxUpdate()
            end
        end
    end
end)

-- ============================================================
-- Character registration
-- ============================================================

function AM:RegisterCharacter()
    local realmName = GetRealmName()
    local factionGroup = UnitFactionGroup("player")
    local playerName = UnitName("player")
    local playerLevel = UnitLevel("player")
    local _, classToken = UnitClass("player")
    
    if not realmName or not factionGroup or not playerName or not playerLevel or not classToken then
        return
    end
    
    local characterData = table.concat({playerName, realmName, factionGroup, playerLevel, classToken}, "|")
    local characters = self.storage.global.characters
    
    -- Remove old entry for this character
    for i = #characters, 1, -1 do
        local name, realm, faction = strsplit("|", characters[i])
        if name == playerName and realm == realmName and faction == factionGroup then
            table.remove(characters, i)
        end
    end
    
    table.insert(characters, characterData)
end

-- ============================================================
-- Slash commands
-- ============================================================

SLASH_ABSTRACTMAIL1 = "/amail"
SLASH_ABSTRACTMAIL2 = "/abstractmail"

SlashCmdList["ABSTRACTMAIL"] = function(msg)
    if AbstractMailSettings and AbstractMailSettings.TogglePanel then
        AbstractMailSettings:TogglePanel()
    end
end

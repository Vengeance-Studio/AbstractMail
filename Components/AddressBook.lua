-- AbstractMail | AddressBook.lua
-- Dropdown address book panel for mail recipient selection

local AM = AbstractMail
AM.AddressBook = {}
local AddressBook = AM.AddressBook

local dropdownPanel = nil
local searchBox = nil
local contentFrame = nil
local tabButtons = {}
local currentTab = "CHARACTERS"

local guildCache = {}
local guildCacheTime = 0
local GUILD_CACHE_TTL = 30

-- Color scheme presets
local COLOR_SCHEMES = {
    class = {
        name = "Class Colored",
        bg = { 24/255, 21/255, 18/255 },
        panel = { 28/255, 28/255, 28/255 },
        useClassColor = true,  -- Use player's class color for accents
    },
    purple = {
        name = "Purple",
        bg = { 24/255, 21/255, 18/255 },
        panel = { 28/255, 28/255, 28/255 },
        primary = { 0.80, 0.27, 1.00 },  -- Purple
    },
    blue = {
        name = "Blue",
        bg = { 18/255, 21/255, 24/255 },
        panel = { 24/255, 28/255, 32/255 },
        primary = { 0.25, 0.65, 1.00 },  -- Blue
    },
    green = {
        name = "Green",
        bg = { 18/255, 24/255, 21/255 },
        panel = { 24/255, 32/255, 28/255 },
        primary = { 0.25, 0.90, 0.45 },  -- Green
    },
    red = {
        name = "Red",
        bg = { 24/255, 18/255, 18/255 },
        panel = { 32/255, 24/255, 24/255 },
        primary = { 1.00, 0.30, 0.30 },  -- Red
    },
    dark = {
        name = "Dark",
        bg = { 15/255, 15/255, 15/255 },
        panel = { 22/255, 22/255, 22/255 },
        primary = { 0.70, 0.70, 0.70 },  -- Grey
    },
}

-- Current active colors (updated based on settings)
local COLORS = {
    bg = { 24/255, 21/255, 18/255 },
    panel = { 28/255, 28/255, 28/255 },
    border = { 0.50, 0.25, 0.75 },
    primary = { 0.80, 0.27, 1.00 },
    dimText = { 0.60, 0.60, 0.65 },
    normalText = { 0.90, 0.90, 0.92 },
}

-- Font sizes
local FONT_SIZES = {
    small = { name = "Small", title = 13, label = 11, text = 10 },
    medium = { name = "Medium", title = 15, label = 13, text = 11 },
    large = { name = "Large", title = 18, label = 15, text = 13 },
}

local currentFontSize = "medium"

-- Apply color scheme based on settings
local function ApplyColorScheme(schemeName)
    local scheme = COLOR_SCHEMES[schemeName] or COLOR_SCHEMES.class
    COLORS.bg = scheme.bg
    COLORS.panel = scheme.panel
    COLORS.dimText = { 0.60, 0.60, 0.65 }
    COLORS.normalText = { 0.90, 0.90, 0.92 }
    
    if scheme.useClassColor then
        local _, playerClass = UnitClass("player")
        local r, g, b = AM:GetClassColor(playerClass)
        COLORS.primary = { r, g, b }
        COLORS.border = { r, g, b }
    else
        COLORS.primary = scheme.primary
        COLORS.border = scheme.primary
    end
end

-- ============================================================
-- Guild caching
-- ============================================================

local function GetClassTokenFromName(className)
    if not className then return nil end
    
    -- Try to get the token directly if it's already a token
    if RAID_CLASS_COLORS[className] then
        return className
    end
    
    -- Convert localized class name to token
    local classes = {
        ["Warrior"] = "WARRIOR",
        ["Paladin"] = "PALADIN",
        ["Hunter"] = "HUNTER",
        ["Rogue"] = "ROGUE",
        ["Priest"] = "PRIEST",
        ["Death Knight"] = "DEATHKNIGHT",
        ["Shaman"] = "SHAMAN",
        ["Mage"] = "MAGE",
        ["Warlock"] = "WARLOCK",
        ["Monk"] = "MONK",
        ["Druid"] = "DRUID",
        ["Demon Hunter"] = "DEMONHUNTER",
        ["Evoker"] = "EVOKER",
    }
    
    -- Try English name
    if classes[className] then
        return classes[className]
    end
    
    -- Try to find by checking all localized class names
    for i = 1, GetNumClasses() do
        local localizedName, token = GetClassInfo(i)
        if localizedName == className then
            return token
        end
    end
    
    return nil
end

local function UpdateGuildCache()
    -- Only update if the panel is visible
    if not dropdownPanel or not dropdownPanel:IsVisible() then
        return
    end
    
    local now = GetTime()
    if now - guildCacheTime < GUILD_CACHE_TTL then
        return -- Cache still valid
    end
    
    guildCache = {}
    
    local numTotal, numOnline = GetNumGuildMembers()
    if not numTotal or numTotal == 0 then return end
    
    for i = 1, numTotal do
        -- GetGuildRosterInfo returns many values, including guid
        local name, rank, rankIndex, level, class, zone, note, officernote, isOnline, status, classFileName, 
              achievementPoints, achievementRank, isMobile, canSoR, repStanding, guid = GetGuildRosterInfo(i)
        
        if name then
            local shortName, realm = strsplit("-", name)
            local classToken = GetClassTokenFromName(class)
            
            -- Get faction from guid
            local faction = nil
            if guid then
                -- Try GetPlayerInfoByGUID - returns: locClass, engClass, locRace, engRace, sex, name, realm
                local _, engClass, _, engRace, sex, playerName, playerRealm = GetPlayerInfoByGUID(guid)
                
                if engRace then
                    -- Remove spaces and convert to lowercase for reliable matching
                    local raceKey = engRace:gsub(" ", ""):lower()
                    
                    -- Use lowercase race names without spaces for matching
                    local allianceRaces = {
                        ["human"] = true, ["dwarf"] = true, ["nightelf"] = true, ["gnome"] = true, 
                        ["draenei"] = true, ["worgen"] = true, ["voidelf"] = true, 
                        ["lightforgeddraenei"] = true, ["kultiran"] = true, 
                        ["darkirondwarf"] = true, ["mechagnome"] = true
                    }
                    local hordeRaces = {
                        ["orc"] = true, ["scourge"] = true, ["undead"] = true, ["tauren"] = true, 
                        ["troll"] = true, ["goblin"] = true, ["bloodelf"] = true,
                        ["nightborne"] = true, ["highmountaintauren"] = true, 
                        ["zandalari"] = true, ["zandalaritroll"] = true, ["vulpera"] = true, 
                        ["magharorc"] = true, ["maghar"] = true
                    }
                    
                    if allianceRaces[raceKey] then
                        faction = "Alliance"
                    elseif hordeRaces[raceKey] then
                        faction = "Horde"
                    else
                        -- Neutral races (Pandaren, Dracthyr, Earthen) or unknown
                        -- Try to query if they're online
                        if isOnline then
                            local unitName = realm and (shortName .. "-" .. realm) or shortName
                            faction = UnitFactionGroup(unitName)
                        end
                    end
                end
            end
            
            table.insert(guildCache, {
                name = shortName,
                realm = realm,
                class = classToken,
                level = level,
                online = isOnline,
                faction = faction,
            })
        end
    end
    
    table.sort(guildCache, function(a, b) return a.name < b.name end)
    guildCacheTime = now
end

-- ============================================================
-- Data providers
-- ============================================================

local function GetCharacterList()
    local list = {}
    local myName = UnitName("player")
    local myRealm = GetRealmName()
    
    if not AM.storage or not AM.storage.characters then
        return list
    end
    
    for _, char in ipairs(AM.storage.characters) do
        local displayName = strsplit("-", char.name)
        local fullName = char.name
        
        -- Skip current character
        if fullName ~= (myName .. "-" .. myRealm) then
            -- Show realm if different from current
            local showRealm = (char.realm ~= myRealm)
            local displayText = showRealm and fullName or displayName
            
            table.insert(list, {
                name = displayText,
                class = char.class,
                category = "character",
                realm = char.realm,
                faction = char.faction,
            })
        end
    end
    
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

local function GetGuildList()
    UpdateGuildCache()
    local list = {}
    
    for _, member in ipairs(guildCache) do
        table.insert(list, {
            name = member.name,
            realm = member.realm,
            class = member.class,
            category = "guild",
            online = member.online,
            level = member.level,
            faction = member.faction,  -- May be nil if unknown
        })
    end
    
    return list
end

local function GetRecentList()
    local list = {}
    
    if not AM.storage or not AM.storage.recentList then
        return list
    end
    
    for _, name in ipairs(AM.storage.recentList) do
        local classToken = nil
        
        -- Try to find class from characters
        if AM.storage.characters then
            for _, char in ipairs(AM.storage.characters) do
                local charName = strsplit("-", char.name)
                if charName == name then
                    classToken = char.class
                    break
                end
            end
        end
        
        -- Try to find class from guild cache
        if not classToken then
            for _, member in ipairs(guildCache) do
                if member.name == name then
                    classToken = member.class
                    break
                end
            end
        end
        
        table.insert(list, {
            name = name,
            class = classToken,
            category = "recent",
        })
    end
    
    return list
end

-- ============================================================
-- UI Building
-- ============================================================
-- UI Building
-- ============================================================

local settingsPanel = nil

local function CreateSettingsPanel()
    local panel = CreateFrame("Frame", "AbstractMailSettings", UIParent, "BackdropTemplate")
    panel:SetSize(350, 300)
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(110)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    })
    panel:SetBackdropColor(unpack(COLORS.bg))
    panel:SetBackdropBorderColor(unpack(COLORS.primary))
    panel:Hide()
    
    -- Make draggable
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    
    -- Title
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOP", 0, -15)
    title:SetText("Settings")
    title:SetTextColor(unpack(COLORS.primary))
    
    -- Close button
    local closeBtn = CreateFrame("Button", nil, panel)
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", -10, -10)
    local closeTxt = closeBtn:CreateFontString(nil, "OVERLAY")
    closeTxt:SetFont("Fonts\\\\FRIZQT__.TTF", 24)
    closeTxt:SetText("×")
    closeTxt:SetPoint("CENTER")
    closeTxt:SetTextColor(unpack(COLORS.dimText))
    closeBtn:SetScript("OnEnter", function() closeTxt:SetTextColor(1, 1, 1) end)
    closeBtn:SetScript("OnLeave", function() closeTxt:SetTextColor(unpack(COLORS.dimText)) end)
    closeBtn:SetScript("OnClick", function() panel:Hide() end)
    
    -- Color Scheme Section
    local schemeLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    schemeLabel:SetPoint("TOPLEFT", 20, -50)
    schemeLabel:SetText("Color Scheme:")
    schemeLabel:SetTextColor(unpack(COLORS.normalText))
    
    local schemeButtons = {}
    local yOffset = -75
    local schemes = {"class", "purple", "blue", "green", "red", "dark"}
    
    for i, key in ipairs(schemes) do
        local scheme = COLOR_SCHEMES[key]
        local btn = CreateFrame("Button", nil, panel, "BackdropTemplate")
        btn:SetSize(300, 28)
        btn:SetPoint("TOP", 0, yOffset)
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        btn:SetBackdropColor(unpack(COLORS.panel))
        btn:SetBackdropBorderColor(0.4, 0.4, 0.451)
        
        btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.text:SetPoint("CENTER")
        btn.text:SetText(scheme.name)
        btn.text:SetTextColor(unpack(COLORS.normalText))
        
        btn._schemeKey = key
        btn:SetScript("OnClick", function(self)
            AM.storage.settings.colorScheme = self._schemeKey
            ApplyColorScheme(self._schemeKey)
            
            -- Update all button appearances
            for _, b in ipairs(schemeButtons) do
                if b._schemeKey == self._schemeKey then
                    b:SetBackdropBorderColor(unpack(COLORS.primary))
                    b:SetBackdropColor(unpack(COLORS.primary))
                    b.text:SetTextColor(1, 1, 1)
                else
                    b:SetBackdropBorderColor(0.4, 0.4, 0.451)
                    b:SetBackdropColor(unpack(COLORS.panel))
                    b.text:SetTextColor(unpack(COLORS.normalText))
                end
            end
            
            -- Refresh main panel if open
            if dropdownPanel and dropdownPanel:IsShown() then
                dropdownPanel:Hide()
                dropdownPanel = nil
            end
            
            AM:ShowMessage("Settings saved! Reopen the address book to see changes.")
        end)
        
        schemeButtons[i] = btn
        yOffset = yOffset - 32
    end
    
    -- Font Size Section
    local fontLabel = panel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fontLabel:SetPoint("TOPLEFT", 20, yOffset - 10)
    fontLabel:SetText("Font Size:")
    fontLabel:SetTextColor(unpack(COLORS.normalText))
    
    yOffset = yOffset - 35
    local fontButtons = {}
    local fontSizes = {"small", "medium", "large"}
    
    for i, key in ipairs(fontSizes) do
        local size = FONT_SIZES[key]
        local btn = CreateFrame("Button", nil, panel, "BackdropTemplate")
        btn:SetSize(95, 28)
        btn:SetPoint("TOPLEFT", 20 + (i-1) * 100, yOffset)
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        btn:SetBackdropColor(unpack(COLORS.panel))
        btn:SetBackdropBorderColor(0.4, 0.4, 0.451)
        
        btn.text = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        btn.text:SetPoint("CENTER")
        btn.text:SetText(size.name)
        btn.text:SetTextColor(unpack(COLORS.normalText))
        
        btn._sizeKey = key
        btn:SetScript("OnClick", function(self)
            AM.storage.settings.fontSize = self._sizeKey
            currentFontSize = self._sizeKey
            
            -- Update all button appearances
            for _, b in ipairs(fontButtons) do
                if b._sizeKey == self._sizeKey then
                    b:SetBackdropBorderColor(unpack(COLORS.primary))
                    b:SetBackdropColor(unpack(COLORS.primary))
                    b.text:SetTextColor(1, 1, 1)
                else
                    b:SetBackdropBorderColor(0.4, 0.4, 0.451)
                    b:SetBackdropColor(unpack(COLORS.panel))
                    b.text:SetTextColor(unpack(COLORS.normalText))
                end
            end
            
            -- Refresh main panel if open
            if dropdownPanel and dropdownPanel:IsShown() then
                dropdownPanel:Hide()
                dropdownPanel = nil
            end
            
            AM:ShowMessage("Settings saved! Reopen the address book to see changes.")
        end)
        
        fontButtons[i] = btn
    end
    
    -- Function to update selections based on current settings
    panel.UpdateSelections = function()
        local currentScheme = AM.storage.settings.colorScheme or "class"
        for _, btn in ipairs(schemeButtons) do
            if btn._schemeKey == currentScheme then
                btn:SetBackdropBorderColor(unpack(COLORS.primary))
                btn:SetBackdropColor(unpack(COLORS.primary))
                btn.text:SetTextColor(1, 1, 1)
            else
                btn:SetBackdropBorderColor(0.4, 0.4, 0.451)
                btn:SetBackdropColor(unpack(COLORS.panel))
                btn.text:SetTextColor(unpack(COLORS.normalText))
            end
        end
        
        local currentSize = AM.storage.settings.fontSize or "medium"
        for _, btn in ipairs(fontButtons) do
            if btn._sizeKey == currentSize then
                btn:SetBackdropBorderColor(unpack(COLORS.primary))
                btn:SetBackdropColor(unpack(COLORS.primary))
                btn.text:SetTextColor(1, 1, 1)
            else
                btn:SetBackdropBorderColor(0.4, 0.4, 0.451)
                btn:SetBackdropColor(unpack(COLORS.panel))
                btn.text:SetTextColor(unpack(COLORS.normalText))
            end
        end
    end
    
    return panel
end

local function CreateDropdownPanel()
    local panel = CreateFrame("Frame", "AbstractMailAddressBook", UIParent, "BackdropTemplate")
    panel:SetSize(300, 420)
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(100)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 2,
    })
    panel:SetBackdropColor(unpack(COLORS.bg))
    
    -- Use color from current scheme
    panel:SetBackdropBorderColor(unpack(COLORS.border))
    panel:Hide()
    
    -- Close when clicking outside
    panel:SetScript("OnHide", function(self)
        if searchBox then searchBox:SetText("") end
        -- Clear guild cache when panel closes
        guildCache = {}
        guildCacheTime = 0
    end)
    
    -- Refresh guild data when panel opens
    panel:SetScript("OnShow", function(self)
        -- Force refresh guild roster data (if available)
        if IsInGuild and IsInGuild() then
            local success, err = pcall(function()
                if C_GuildInfo and C_GuildInfo.GuildRoster then
                    C_GuildInfo.GuildRoster()
                end
            end)
            -- Force cache refresh after a brief delay to allow roster data to load
            C_Timer.After(0.5, function()
                guildCacheTime = 0  -- Force cache refresh
                if currentTab == "GUILD" and AddressBook.RefreshList then
                    AddressBook:RefreshList()
                end
            end)
        end
    end)
    
    -- Title (class-colored)
    local sizes = FONT_SIZES[currentFontSize]
    local title = panel:CreateFontString(nil, "OVERLAY")
    title:SetFont("Fonts\\\\FRIZQT__.TTF", sizes.title)
    title:SetPoint("TOP", 0, -12)
    title:SetText("AbstractMail")
    title:SetTextColor(unpack(COLORS.primary))
    
    -- Close button
    local closeBtn = CreateFrame("Button", nil, panel)
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("TOPRIGHT", -8, -8)
    local closeTxt = closeBtn:CreateFontString(nil, "OVERLAY")
    closeTxt:SetFont("Fonts\\FRIZQT__.TTF", 24)
    closeTxt:SetText("×")
    closeTxt:SetPoint("CENTER")
    closeTxt:SetTextColor(unpack(COLORS.dimText))
    closeBtn:SetScript("OnEnter", function() closeTxt:SetTextColor(1, 1, 1) end)
    closeBtn:SetScript("OnLeave", function() closeTxt:SetTextColor(unpack(COLORS.dimText)) end)
    closeBtn:SetScript("OnClick", function() panel:Hide() end)
    
    -- Search box
    local searchContainer = CreateFrame("Frame", nil, panel, "BackdropTemplate")
    searchContainer:SetSize(280, 32)
    searchContainer:SetPoint("TOP", 0, -40)
    searchContainer:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    searchContainer:SetBackdropColor(unpack(COLORS.panel))
    searchContainer:SetBackdropBorderColor(0.4, 0.4, 0.451)  -- #666673
    
    searchBox = CreateFrame("EditBox", nil, searchContainer)
    searchBox:SetSize(260, 28)
    searchBox:SetPoint("LEFT", 10, 0)
    searchBox:SetFont("Fonts\\\\FRIZQT__.TTF", sizes.text)
    searchBox:SetTextColor(unpack(COLORS.normalText))
    searchBox:SetAutoFocus(false)
    searchBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    searchBox:SetScript("OnTextChanged", function(self)
        AddressBook:RefreshList()
    end)
    
    -- Tab buttons
    local tabRow = CreateFrame("Frame", nil, panel)
    tabRow:SetSize(280, 30)
    tabRow:SetPoint("TOP", searchContainer, "BOTTOM", 0, -8)
    
    local tabDefs = {
        { key = "CHARACTERS", label = AM:GetText("MY_CHARACTERS") or "My Chars" },
        { key = "GUILD", label = AM:GetText("GUILD_ROSTER") or "Guild" },
        { key = "RECENT", label = AM:GetText("RECENT_MAIL") or "Recent" },
    }
    
    local tabWidth = 280 / 3
    for i, def in ipairs(tabDefs) do
        local btn = CreateFrame("Button", nil, tabRow, "BackdropTemplate")
        btn:SetSize(tabWidth - 4, 28)
        btn:SetPoint("LEFT", (i - 1) * tabWidth, 0)
        btn:SetBackdrop({
            bgFile = "Interface\\Buttons\\WHITE8x8",
            edgeFile = "Interface\\Buttons\\WHITE8x8",
            edgeSize = 1,
        })
        btn:SetBackdropColor(unpack(COLORS.panel))
        btn:SetBackdropBorderColor(0.4, 0.4, 0.451)  -- #666673
        
        btn.text = btn:CreateFontString(nil, "OVERLAY")
        btn.text:SetFont("Fonts\\\\FRIZQT__.TTF", sizes.label)
        btn.text:SetPoint("CENTER")
        btn.text:SetText(def.label)
        btn.text:SetTextColor(unpack(COLORS.dimText))
        
        btn._tabKey = def.key
        btn:SetScript("OnClick", function(self)
            AddressBook:SelectTab(self._tabKey)
        end)
        
        tabButtons[i] = btn
    end
    
    -- Content scroll frame
    local scrollFrame = CreateFrame("ScrollFrame", nil, panel)
    scrollFrame:SetPoint("TOPLEFT", tabRow, "BOTTOMLEFT", 0, -8)
    scrollFrame:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -10, 50)
    scrollFrame:EnableMouseWheel(true)
    
    contentFrame = CreateFrame("Frame", nil, scrollFrame)
    contentFrame:SetSize(280, 10)
    scrollFrame:SetScrollChild(contentFrame)
    
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = math.max(contentFrame:GetHeight() - self:GetHeight(), 0)
        local currentScroll = self:GetVerticalScroll()
        local newScroll = math.max(0, math.min(currentScroll - (delta * 30), maxScroll))
        self:SetVerticalScroll(newScroll)
    end)
    
    -- Status text at bottom
    local statusText = panel:CreateFontString(nil, "OVERLAY")
    statusText:SetFont("Fonts\\FRIZQT__.TTF", sizes.text)
    statusText:SetPoint("BOTTOM", 0, 12)
    statusText:SetTextColor(unpack(COLORS.dimText))
    panel.statusText = statusText
    
    -- Settings button at bottom
    local settingsBtn = CreateFrame("Button", nil, panel)
    settingsBtn:SetSize(80, 24)
    settingsBtn:SetPoint("BOTTOMRIGHT", -10, 10)
    settingsBtn.text = settingsBtn:CreateFontString(nil, "OVERLAY")
    settingsBtn.text:SetFont("Fonts\\FRIZQT__.TTF", sizes.text)
    settingsBtn.text:SetText("Settings")
    settingsBtn.text:SetPoint("CENTER")
    settingsBtn.text:SetTextColor(unpack(COLORS.dimText))
    settingsBtn:SetScript("OnEnter", function(s) s.text:SetTextColor(unpack(COLORS.primary)) end)
    settingsBtn:SetScript("OnLeave", function(s) s.text:SetTextColor(unpack(COLORS.dimText)) end)
    settingsBtn:SetScript("OnClick", function()
        if not settingsPanel then
            settingsPanel = CreateSettingsPanel()
        end
        settingsPanel:UpdateSelections()
        settingsPanel:Show()
    end)
    
    return panel
end

local function CreateNameRow(parent, yOffset, data)
    local row = CreateFrame("Button", nil, parent)
    row:SetSize(270, 26)
    row:SetPoint("TOPLEFT", 5, -yOffset)
    
    -- For guild members, show online status dot on left
    -- For others, show class color bar
    if data.category == "guild" and data.online ~= nil then
        -- Online status dot (left side)
        local onlineDot = row:CreateTexture(nil, "OVERLAY")
        onlineDot:SetSize(8, 8)
        onlineDot:SetPoint("LEFT", 4, 0)
        onlineDot:SetTexture("Interface\\Buttons\\WHITE8x8")
        if data.online then
            onlineDot:SetVertexColor(0, 0.95, 0.5)  -- Green for online
        else
            onlineDot:SetVertexColor(0.4, 0.4, 0.45)  -- Gray for offline
        end
    else
        -- Class color indicator bar
        local colorBar = row:CreateTexture(nil, "ARTWORK")
        colorBar:SetSize(3, 20)
        colorBar:SetPoint("LEFT", 2, 0)
        if data.class then
            local r, g, b = AM:GetClassColor(data.class)
            colorBar:SetColorTexture(r, g, b)
        else
            colorBar:SetColorTexture(0.5, 0.5, 0.55)
        end
    end
    
    -- Name text
    local sizes = FONT_SIZES[currentFontSize]
    local nameText = row:CreateFontString(nil, "OVERLAY")
    nameText:SetFont("Fonts\\\\FRIZQT__.TTF", sizes.text)
    nameText:SetPoint("LEFT", 16, 0)
    nameText:SetText(data.name)
    if data.class then
        local r, g, b = AM:GetClassColor(data.class)
        nameText:SetTextColor(r, g, b)
    else
        nameText:SetTextColor(unpack(COLORS.normalText))
    end
    
    -- Delete button (only for CHARACTERS and RECENT tabs)
    local deleteBtn = nil
    if data.category == "character" or data.category == "recent" then
        deleteBtn = CreateFrame("Button", nil, row)
        deleteBtn:SetSize(18, 18)
        deleteBtn:SetPoint("RIGHT", -5, 0)
        
        local deleteTxt = deleteBtn:CreateFontString(nil, "OVERLAY")
        deleteTxt:SetFont("Fonts\\FRIZQT__.TTF", 20)
        deleteTxt:SetText("×")
        deleteTxt:SetPoint("CENTER")
        deleteTxt:SetTextColor(0.5, 0.5, 0.55)
        
        deleteBtn:SetScript("OnEnter", function(self)
            deleteTxt:SetTextColor(1, 0.3, 0.3)
        end)
        deleteBtn:SetScript("OnLeave", function(self)
            deleteTxt:SetTextColor(0.5, 0.5, 0.55)
        end)
        deleteBtn:SetScript("OnClick", function(self)
            if data.category == "character" then
                -- For characters, we need to find the full name with realm
                local fullName = data.name
                if not fullName:find("-") and data.realm then
                    fullName = fullName .. "-" .. data.realm
                end
                if AM:RemoveCharacter(fullName) then
                    AddressBook:RefreshList()
                end
            elseif data.category == "recent" then
                if AM:RemoveRecent(data.name) then
                    AddressBook:RefreshList()
                end
            end
        end)
        deleteBtn:Hide() -- Initially hidden
        row.deleteBtn = deleteBtn
    end
    
    -- Right side indicators
    local rightOffset = deleteBtn and -28 or -10
    
    if data.category == "guild" then
        -- Guild members: Show level and faction
        if data.level then
            local levelText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            levelText:SetPoint("RIGHT", rightOffset, 0)
            levelText:SetText(tostring(data.level))
            levelText:SetTextColor(unpack(COLORS.dimText))
        end
        
        -- Show faction indicator for all guild members
        if data.faction then
            local factionText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
            factionText:SetPoint("RIGHT", rightOffset - 22, 0)
            if data.faction == "Horde" then
                factionText:SetText("|cffFF0000H|r")
            elseif data.faction == "Alliance" then
                factionText:SetText("|cff0080FFA|r")
            else
                factionText:SetText("?")
            end
        end
    elseif data.faction then
        -- For character alts: Show faction indicator for all characters
        local factionText = row:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        factionText:SetPoint("RIGHT", rightOffset, 0)
        if data.faction == "Horde" then
            factionText:SetText("|cffFF0000H|r")
        elseif data.faction == "Alliance" then
            factionText:SetText("|cff0080FFA|r")
        else
            factionText:SetText("?")
        end
    end
    
    -- Hover effect
    row:SetScript("OnEnter", function(self)
        local bg = self:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(0.15, 0.10, 0.20, 0.5)
        self.hoverBg = bg
        if self.deleteBtn then
            self.deleteBtn:Show()
        end
    end)
    row:SetScript("OnLeave", function(self)
        if self.hoverBg then
            self.hoverBg:Hide()
            self.hoverBg = nil
        end
        if self.deleteBtn then
            self.deleteBtn:Hide()
        end
    end)
    
    -- Click to insert name
    row:SetScript("OnClick", function(self, button)
        -- Ignore if clicking delete button
        if button == "LeftButton" and SendMailNameEditBox then
            local nameToInsert = data.name
            
            -- Only append realm for characters from "My Chars" tab
            -- Guild mail works without realm suffix (WoW handles routing internally)
            if data.category == "character" and data.realm then
                local myRealm = GetRealmName()
                if data.realm ~= myRealm and not nameToInsert:find("-") then
                    nameToInsert = nameToInsert .. "-" .. data.realm
                end
            end
            
            SendMailNameEditBox:SetText(nameToInsert)
            SendMailNameEditBox:SetFocus()
            
            if dropdownPanel then
                dropdownPanel:Hide()
            end
        end
    end)
    
    return row
end

function AddressBook:SelectTab(tabKey)
    currentTab = tabKey
    
    -- Determine text color based on color scheme
    -- Use dark text for lighter color schemes (Priest, Rogue, Monk classes)
    local textR, textG, textB = 1, 1, 1  -- Default white
    local scheme = AM.storage.settings.colorScheme or "class"
    if scheme == "class" then
        local _, playerClass = UnitClass("player")
        if playerClass == "PRIEST" or playerClass == "ROGUE" or playerClass == "MONK" then
            textR, textG, textB = 0.102, 0.102, 0.149  -- #1A1A26
        end
    end
    
    -- Update tab appearance
    for i, btn in ipairs(tabButtons) do
        if btn._tabKey == tabKey then
            btn:SetBackdropColor(unpack(COLORS.primary))
            btn:SetBackdropBorderColor(unpack(COLORS.primary))
            btn.text:SetTextColor(textR, textG, textB)
        else
            btn:SetBackdropColor(unpack(COLORS.panel))
            btn:SetBackdropBorderColor(0.4, 0.4, 0.451)  -- #666673
            btn.text:SetTextColor(unpack(COLORS.dimText))
        end
    end
    
    -- Force guild roster refresh when switching to Guild tab
    if tabKey == "GUILD" and IsInGuild and IsInGuild() then
        guildCacheTime = 0  -- Force cache refresh
        local success, err = pcall(function()
            if C_GuildInfo and C_GuildInfo.GuildRoster then
                C_GuildInfo.GuildRoster()
            end
        end)
        -- Delay refresh slightly to let roster data load
        C_Timer.After(0.3, function()
            if currentTab == "GUILD" then
                self:RefreshList()
            end
        end)
    else
        self:RefreshList()
    end
end

function AddressBook:RefreshList()
    if not contentFrame then return end
    
    -- Clear existing rows
    local children = { contentFrame:GetChildren() }
    for _, child in ipairs(children) do
        child:Hide()
        child:SetParent(nil)
    end
    
    -- Get data based on current tab
    local dataList = {}
    if currentTab == "CHARACTERS" then
        dataList = GetCharacterList()
    elseif currentTab == "GUILD" then
        dataList = GetGuildList()
    elseif currentTab == "RECENT" then
        dataList = GetRecentList()
    end
    
    -- Filter by search (match from beginning of name only)
    local searchQuery = (searchBox and searchBox:GetText() or ""):lower()
    if searchQuery ~= "" then
        local filtered = {}
        for _, data in ipairs(dataList) do
            if data.name then
                local lowerName = data.name:lower()
                -- Check if name starts with the search query
                if lowerName:sub(1, #searchQuery) == searchQuery then
                    table.insert(filtered, data)
                end
            end
        end
        dataList = filtered
    end
    
    -- Create rows
    local yOffset = 0
    for _, data in ipairs(dataList) do
        CreateNameRow(contentFrame, yOffset, data)
        yOffset = yOffset + 28
    end
    
    contentFrame:SetHeight(math.max(yOffset, 10))
    
    -- Update status text
    if dropdownPanel and dropdownPanel.statusText then
        local statusText
        if currentTab == "GUILD" then
            -- For guild, count online vs total
            local onlineCount = 0
            for _, data in ipairs(dataList) do
                if data.online then
                    onlineCount = onlineCount + 1
                end
            end
            statusText = string.format("%d online · %d total", onlineCount, #dataList)
        elseif currentTab == "CHARACTERS" then
            -- For characters, none are online (current char is excluded from list)
            statusText = string.format("%d total", #dataList)
        else
            -- For recent, just show count
            statusText = string.format("%d total", #dataList)
        end
        dropdownPanel.statusText:SetText(statusText)
    end
end

-- ============================================================
-- Attachment to mail frame
-- ============================================================

function AddressBook:Init()
    -- Load and apply saved settings
    if AM.storage and AM.storage.settings then
        local scheme = AM.storage.settings.colorScheme or "class"
        currentFontSize = AM.storage.settings.fontSize or "medium"
        ApplyColorScheme(scheme)
    end
end

function AddressBook:AttachToMailFrame()
    if not SendMailFrame or not SendMailNameEditBox then return end
    if self.dropdownButton then return end -- Already attached
    
    -- Initialize settings
    self:Init()
    
    -- Create dropdown button next to To: field
    local btn = CreateFrame("Button", "AbstractMailDropdownButton", SendMailFrame)
    btn:SetSize(20, 20)
    btn:SetPoint("LEFT", SendMailNameEditBox, "RIGHT", 5, 0)
    
    -- Friends/Social icon
    btn.icon = btn:CreateTexture(nil, "ARTWORK")
    btn.icon:SetAllPoints()
    btn.icon:SetTexture("Interface\\FriendsFrame\\UI-Toast-ChatInviteIcon")
    btn.icon:SetVertexColor(0.8, 0.8, 0.8)  -- Neutral grey
    
    btn:SetScript("OnEnter", function(s) s.icon:SetVertexColor(1, 1, 1) end)
    btn:SetScript("OnLeave", function(s) s.icon:SetVertexColor(0.8, 0.8, 0.8) end)
    btn:SetScript("OnClick", function()
        if not dropdownPanel then
            dropdownPanel = CreateDropdownPanel()
        end
        
        if dropdownPanel:IsShown() then
            dropdownPanel:Hide()
        else
            dropdownPanel:ClearAllPoints()
            dropdownPanel:SetPoint("TOPLEFT", btn, "BOTTOMLEFT", -10, -5)
            dropdownPanel:Show()
            AddressBook:SelectTab("CHARACTERS")
        end
    end)
    
    -- Close address book when mail window closes
    SendMailFrame:HookScript("OnHide", function()
        if dropdownPanel and dropdownPanel:IsShown() then
            dropdownPanel:Hide()
        end
    end)
    
    -- Also close when mailbox closes
    if MailFrame then
        MailFrame:HookScript("OnHide", function()
            if dropdownPanel and dropdownPanel:IsShown() then
                dropdownPanel:Hide()
            end
        end)
    end
    
    self.dropdownButton = btn
end

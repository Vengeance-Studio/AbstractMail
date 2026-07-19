-- AbstractMail | Settings.lua
-- Configuration panel with toggle switches and sliders

AbstractMailSettings = {}
local Settings = AbstractMailSettings
local AM = AbstractMail

-- ============================================================
-- Panel state
-- ============================================================

local settingsPanel = nil
local toggleList = {}

-- ============================================================
-- Config row builder
-- ============================================================

local function BuildConfigRow(parent, labelText, subtitleText, yPosition, getter, setter, indent)
    local R = AM.Render
    indent = indent or 0
    
    local rowFrame = CreateFrame("Frame", nil, parent)
    rowFrame:SetSize(parent:GetWidth() - 32, 28)
    rowFrame:SetPoint("TOPLEFT", parent, "TOPLEFT", 16 + indent, yPosition)
    
    local label = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("LEFT", rowFrame, "LEFT", 0, subtitleText and 4 or 0)
    label:SetText(labelText)
    label:SetTextColor(0.82, 0.82, 0.82)
    
    if subtitleText then
        local subtitle = rowFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
        subtitle:SetPoint("TOPLEFT", label, "BOTTOMLEFT", 0, -1)
        subtitle:SetText(subtitleText)
        subtitle:SetTextColor(0.35, 0.35, 0.35)
        rowFrame:SetHeight(36)
    end
    
    local toggle = R:BuildToggleSwitch(rowFrame, getter, setter)
    toggle:SetPoint("RIGHT", rowFrame, "RIGHT", 0, 0)
    
    table.insert(toggleList, toggle)
    return rowFrame
end

-- ============================================================
-- Slider builder
-- ============================================================

local function BuildConfigSlider(parent, labelText, minVal, maxVal, stepVal, yPosition, getter, setter)
    local R = AM.Render
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(parent:GetWidth() - 32, 44)
    container:SetPoint("TOPLEFT", parent, "TOPLEFT", 16, yPosition)
    
    local label = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    label:SetPoint("TOPLEFT", container, "TOPLEFT", 0, 0)
    label:SetText(labelText)
    label:SetTextColor(0.82, 0.82, 0.82)
    
    local valueDisplay = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    valueDisplay:SetPoint("TOPRIGHT", container, "TOPRIGHT", 0, 0)
    valueDisplay:SetTextColor(unpack(R.PALETTE.primary))
    
    local sliderName = "AbstractMailSlider_" .. labelText:gsub("%s", "_"):gsub("[^%w_]", "")
    local slider = CreateFrame("Slider", sliderName, container, "OptionsSliderTemplate")
    slider:SetPoint("TOPLEFT", container, "TOPLEFT", 0, -18)
    slider:SetWidth(container:GetWidth())
    slider:SetMinMaxValues(minVal, maxVal)
    slider:SetValueStep(stepVal)
    slider:SetObeyStepOnDrag(true)
    
    if slider.Low then slider.Low:SetText("") end
    if slider.High then slider.High:SetText("") end
    
    pcall(function()
        local thumb = slider:GetThumbTexture()
        if thumb then
            thumb:SetSize(14, 14)
            thumb:SetColorTexture(unpack(R.PALETTE.primary))
        end
    end)
    
    function container:UpdateDisplay()
        local currentValue = getter()
        slider:SetValue(currentValue)
        valueDisplay:SetText(tostring(currentValue))
    end
    
    slider:SetScript("OnValueChanged", function(self, value)
        value = math.floor(value + 0.5)
        valueDisplay:SetText(tostring(value))
        setter(value)
    end)
    
    table.insert(toggleList, container)
    return container
end

-- ============================================================
-- Panel builder
-- ============================================================

local PANEL_WIDTH = 320
local PANEL_HEIGHT = 520

local function BuildSettingsPanel()
    local R = AM.Render
    
    settingsPanel = R:BuildPanel(UIParent, "AbstractMailSettingsPanel", PANEL_WIDTH, PANEL_HEIGHT)
    settingsPanel:SetPoint("CENTER")
    settingsPanel:SetMovable(true)
    settingsPanel:RegisterForDrag("LeftButton")
    settingsPanel:SetScript("OnDragStart", settingsPanel.StartMoving)
    settingsPanel:SetScript("OnDragStop", settingsPanel.StopMovingOrSizing)
    settingsPanel:Hide()
    
    tinsert(UISpecialFrames, "AbstractMailSettingsPanel")
    
    -- Header
    local headerTitle = settingsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    headerTitle:SetPoint("TOPLEFT", settingsPanel, "TOPLEFT", 14, -12)
    headerTitle:SetText("|cff00CCFFAbstract|r|cffFFFFFFMail|r |cff595959— Settings|r")
    
    local closeButton = CreateFrame("Button", nil, settingsPanel)
    closeButton:SetSize(16, 16)
    closeButton:SetPoint("TOPRIGHT", settingsPanel, "TOPRIGHT", -8, -10)
    local closeText = closeButton:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    closeText:SetAllPoints()
    closeText:SetText("|cff595959×|r")
    closeButton:SetScript("OnClick", function() settingsPanel:Hide() end)
    closeButton:SetScript("OnEnter", function() closeText:SetText("|cffFFFFFF×|r") end)
    closeButton:SetScript("OnLeave", function() closeText:SetText("|cff595959×|r") end)
    
    -- Divider
    local divider1 = settingsPanel:CreateTexture(nil, "ARTWORK")
    divider1:SetSize(PANEL_WIDTH - 2, 1)
    divider1:SetPoint("TOPLEFT", settingsPanel, "TOPLEFT", 1, -32)
    divider1:SetColorTexture(unpack(R.PALETTE.edgeDim))
    
    -- Section: Display
    local sectionDisplay = R:BuildSectionHeader(settingsPanel, AM:GetText("CONFIG_DISPLAY") or "DISPLAY")
    sectionDisplay:SetPoint("TOPLEFT", settingsPanel, "TOPLEFT", 16, -42)
    
    local profile = AM.storage.profile
    local yPos = -58
    
    BuildConfigRow(settingsPanel,
        AM:GetText("SHOW_CHARACTERS") or "My characters",
        AM:GetText("SHOW_CHARACTERS_SUB") or "Same realm & faction",
        yPos,
        function() return profile.displayCharacters end,
        function(v) profile.displayCharacters = v end)
    yPos = yPos - 40
    
    BuildConfigRow(settingsPanel,
        AM:GetText("SHOW_GUILD") or "Guild members",
        AM:GetText("SHOW_GUILD_SUB") or "Alphabetical directory",
        yPos,
        function() return profile.displayGuild end,
        function(v) profile.displayGuild = v end)
    yPos = yPos - 40
    
    BuildConfigRow(settingsPanel,
        AM:GetText("SHOW_RECENT") or "Recent recipients",
        nil,
        yPos,
        function() return profile.displayRecent end,
        function(v) profile.displayRecent = v end)
    yPos = yPos - 34
    
    BuildConfigRow(settingsPanel,
        AM:GetText("GUILD_FILTER_ONLINE") or "Online only",
        nil,
        yPos,
        function() return profile.guildFilterOnline end,
        function(v) profile.guildFilterOnline = v end,
        16)
    yPos = yPos - 34
    
    BuildConfigRow(settingsPanel,
        AM:GetText("ENABLE_AUTOCOMPLETE") or "Autocomplete",
        AM:GetText("AUTOCOMPLETE_SUB") or "Smart suggestions",
        yPos,
        function() return profile.enableAutocomplete end,
        function(v) profile.enableAutocomplete = v end)
    yPos = yPos - 40
    
    BuildConfigSlider(settingsPanel,
        AM:GetText("MAX_RECENT") or "Recent history size",
        5, 20, 1,
        yPos,
        function() return profile.maxRecentCount end,
        function(v) profile.maxRecentCount = v end)
    yPos = yPos - 50
    
    -- Section: Appearance
    local sectionAppearance = R:BuildSectionHeader(settingsPanel, AM:GetText("CONFIG_APPEARANCE") or "APPEARANCE")
    sectionAppearance:SetPoint("TOPLEFT", settingsPanel, "TOPLEFT", 16, yPos)
    yPos = yPos - 16
    
    BuildConfigRow(settingsPanel,
        AM:GetText("THEME_ENABLED") or "Dark theme",
        AM:GetText("THEME_ENABLED_SUB") or "Apply custom UI theme",
        yPos,
        function() return profile.themeEnabled end,
        function(v) profile.themeEnabled = v end)
    yPos = yPos - 40
    
    local reloadNote = settingsPanel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    reloadNote:SetPoint("TOPLEFT", settingsPanel, "TOPLEFT", 32, yPos)
    reloadNote:SetText(AM:GetText("THEME_RELOAD_NOTE") or "Requires UI reload (/reload).")
    reloadNote:SetTextColor(0.90, 0.68, 0.25)
    yPos = yPos - 22
    
    BuildConfigSlider(settingsPanel,
        AM:GetText("UI_SCALE") or "Interface scale",
        0.8, 1.2, 0.05,
        yPos,
        function() return profile.uiScale end,
        function(v) profile.uiScale = v end)
end

-- ============================================================
-- Public interface
-- ============================================================

function Settings:TogglePanel()
    if not settingsPanel then BuildSettingsPanel() end
    
    if settingsPanel:IsShown() then
        settingsPanel:Hide()
    else
        -- Refresh toggle states
        for _, toggle in ipairs(toggleList) do
            if toggle.UpdateDisplay then
                toggle:UpdateDisplay()
            elseif toggle.UpdateState then
                toggle:UpdateState()
            end
        end
        settingsPanel:Show()
    end
end

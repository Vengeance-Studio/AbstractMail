-- AbstractMail | Components/MailView.lua
-- Main standalone mail window that replaces Blizzard's interface

local AM = AbstractMail
local R = AM.Render
local MailView = {}
AM:AddComponent("MailView", MailView)
AM.MailView = MailView

local mainWindow, lettersPage, writePage, settingsPanel, fontPicker
local tabButtons = {}
local activeTab = "LETTERS"

local WINDOW_W, WINDOW_H = 450, 650

-- ============================================================
-- Feature check
-- ============================================================

local function IsModernUIEnabled()
    if not AM.storage then return false end
    local profile = AM.storage.profile
    return profile.themeEnabled ~= false and profile.useModernUI ~= false
end

-- ============================================================
-- Hide native mail frame chrome
-- ============================================================

local function HideNativeMailFrame()
    pcall(function()
        if MailFrame then
            MailFrame:SetAlpha(0)
            MailFrame:EnableMouse(false)
        end
        if InboxFrame then InboxFrame:EnableMouse(false) end
        for _, tabName in ipairs({ "MailFrameTab1", "MailFrameTab2" }) do
            local tab = _G[tabName]
            if tab then tab:EnableMouse(false) end
        end
    end)
end

-- ============================================================
-- Engine flag for right-click mail attachment
-- ============================================================
local function UpdateSendMailFlag(isActive)
    if type(SetSendMailShowing) == "function" then
        pcall(SetSendMailShowing, isActive and true or false)
    end
end

-- ============================================================
-- Position persistence
-- ============================================================

local function SaveWindowPosition()
    if not (mainWindow and AM.storage and AM.storage.global) then return end
    local anchor, _, _, x, y = mainWindow:GetPoint()
    if anchor then
        AM.storage.global.windowPos = { anchor = anchor, x = x, y = y }
    end
end

local function RestoreWindowPosition()
    if not mainWindow then return end
    mainWindow:ClearAllPoints()
    local pos = AM.storage and AM.storage.global and AM.storage.global.windowPos
    if pos and pos.anchor and tostring(pos.anchor):find("TOP") then
        mainWindow:SetPoint(pos.anchor, UIParent, pos.anchor, pos.x or 0, pos.y or 0)
    else
        mainWindow:SetPoint("TOP", UIParent, "TOP", -180, -120)
    end
end

local function AdjustWindowHeight(tabKey)
    if not mainWindow then return end
    if tabKey == "WRITE" then
        C_Timer.After(0.05, function()
            if not mainWindow then return end
            local newHeight = 550
            pcall(function()
                local frameHeight = SendMailFrame and SendMailFrame:GetHeight()
                if frameHeight and frameHeight > 120 then
                    newHeight = 70 + 8 + frameHeight + 12
                end
            end)
            if newHeight < 370 then newHeight = 370 elseif newHeight > 850 then newHeight = 850 end
            mainWindow:SetHeight(newHeight)
        end)
    else
        mainWindow:SetHeight(WINDOW_H)
    end
end

-- ============================================================
-- Tab button creation
-- ============================================================

local function CreateTab(parent, labelText, tabKey)
    local tab = CreateFrame("Button", nil, parent)
    tab.label = R:CreateFontString(tab, "normal")
    tab.label:SetPoint("CENTER", 0, 2)
    tab.label:SetText(labelText)
    
    tab.underline = tab:CreateTexture(nil, "ARTWORK")
    tab.underline:SetHeight(2)
    tab.underline:SetPoint("BOTTOMLEFT", 8, 0)
    tab.underline:SetPoint("BOTTOMRIGHT", -8, 0)
    tab.underline:SetColorTexture(unpack(R.PALETTE.primary))
    tab.underline:Hide()
    
    tab._tabKey = tabKey
    function tab:SetActive(isActive)
        if isActive then
            tab.label:SetTextColor(unpack(R.PALETTE.primary))
            tab.underline:Show()
        else
            tab.label:SetTextColor(unpack(R.PALETTE.dimText))
            tab.underline:Hide()
        end
    end
    tab:SetScript("OnEnter", function(s) if s._tabKey ~= activeTab then s.label:SetTextColor(0.72, 0.72, 0.72) end end)
    tab:SetScript("OnLeave", function(s) if s._tabKey ~= activeTab then s.label:SetTextColor(unpack(R.PALETTE.dimText)) end end)
    return tab
end

-- ============================================================
-- Font picker dropdown
-- ============================================================

local function BuildFontPicker(dropdownButton)
    if fontPicker then return fontPicker end
    fontPicker = R:BuildPanel(mainWindow, "AbstractMailFontPicker", 210, 220)
    fontPicker:SetFrameStrata("TOOLTIP")
    fontPicker:SetFrameLevel((settingsPanel and settingsPanel:GetFrameLevel() or mainWindow:GetFrameLevel()) + 50)
    fontPicker:SetPoint("TOPLEFT", dropdownButton, "BOTTOMLEFT", 0, -2)
    fontPicker:Hide()
    
    fontPicker:SetBackdropColor(R.PALETTE.darkBg[1], R.PALETTE.darkBg[2], R.PALETTE.darkBg[3], 1)
    local solidBg = fontPicker:CreateTexture(nil, "BACKGROUND")
    solidBg:SetAllPoints()
    solidBg:SetColorTexture(R.PALETTE.darkBg[1], R.PALETTE.darkBg[2], R.PALETTE.darkBg[3], 1)
    
    local scrollFrame = CreateFrame("ScrollFrame", nil, fontPicker)
    scrollFrame:SetPoint("TOPLEFT", 4, -4)
    scrollFrame:SetPoint("BOTTOMRIGHT", -6, 4)
    scrollFrame:EnableMouseWheel(true)
    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(10, 10)
    scrollFrame:SetScrollChild(scrollChild)
    
    local fontList = R:GetFontList()
    local yPos, rowHeight = 0, 22
    for _, fontInfo in ipairs(fontList) do
        local row = CreateFrame("Button", nil, scrollChild)
        row:SetHeight(rowHeight)
        row:SetPoint("TOPLEFT", 0, -yPos)
        row:SetPoint("TOPRIGHT", 0, -yPos)
        R:AddHoverHighlight(row)
        local fontString = row:CreateFontString(nil, "OVERLAY")
        pcall(function() fontString:SetFont(fontInfo.path, 13, "") end)
        if not fontString:GetFont() then fontString:SetFontObject(R._fontCache.small) end
        fontString:SetPoint("LEFT", 8, 0)
        fontString:SetText(fontInfo.name)
        fontString:SetTextColor(unpack(R.PALETTE.normalText))
        row:SetScript("OnClick", function()
            AM.storage.profile.fontFamily = fontInfo.path
            R:RefreshAllFonts()
            dropdownButton.label:SetText(R:GetCurrentFontName())
            fontPicker:Hide()
            PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
        end)
        yPos = yPos + rowHeight
    end
    scrollChild:SetHeight(math.max(yPos, 1))
    scrollChild:SetWidth(190)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = math.max(scrollChild:GetHeight() - self:GetHeight(), 0)
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScroll() - delta * rowHeight * 2, maxScroll)))
    end)
    return fontPicker
end

local function BuildSettingsPanel()
    settingsPanel = R:BuildPanel(mainWindow, "AbstractMailSettings", 240, 205)
    settingsPanel:SetFrameStrata("FULLSCREEN_DIALOG")
    settingsPanel:SetPoint("TOPRIGHT", mainWindow, "TOPRIGHT", -8, -32)
    settingsPanel:Hide()
    
    local header = R:CreateFontString(settingsPanel, "small")
    header:SetPoint("TOPLEFT", 12, -10)
    header:SetText(AM:GetText("SETTINGS") or "Settings")
    header:SetTextColor(unpack(R.PALETTE.primary))
    
    -- Font dropdown
    local fontLabel = R:CreateFontString(settingsPanel, "small")
    fontLabel:SetPoint("TOPLEFT", 12, -30)
    fontLabel:SetText(AM:GetText("FONT_LABEL") or "Font")
    fontLabel:SetTextColor(unpack(R.PALETTE.dimText))
    
    local fontDropdown = CreateFrame("Button", nil, settingsPanel, "BackdropTemplate")
    fontDropdown:SetSize(150, 22)
    fontDropdown:SetPoint("TOPRIGHT", settingsPanel, "TOPRIGHT", -12, -28)
    fontDropdown:SetBackdrop(R.FRAME_BACKDROP)
    fontDropdown:SetBackdropColor(R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    fontDropdown:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    fontDropdown.label = R:CreateFontString(fontDropdown, "small")
    fontDropdown.label:SetPoint("LEFT", 8, 0)
    fontDropdown.label:SetText(R:GetCurrentFontName())
    local arrow = R:CreateFontString(fontDropdown, "small")
    arrow:SetPoint("RIGHT", -8, 0)
    arrow:SetText("▼")
    arrow:SetTextColor(unpack(R.PALETTE.dimText))
    fontDropdown:SetScript("OnEnter", function(s) s:SetBackdropBorderColor(unpack(R.PALETTE.primary)) end)
    fontDropdown:SetScript("OnLeave", function(s) s:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine)) end)
    fontDropdown:SetScript("OnClick", function()
        local picker = BuildFontPicker(fontDropdown)
        if picker:IsShown() then picker:Hide() else picker:Show() end
    end)
    
    -- Font size slider
    local sizeSlider = CreateFrame("Slider", "AbstractMailFontSizeSlider", settingsPanel, "OptionsSliderTemplate")
    sizeSlider:SetPoint("TOPLEFT", 14, -76)
    sizeSlider:SetWidth(210)
    sizeSlider:SetMinMaxValues(0.8, 1.4)
    sizeSlider:SetValueStep(0.05)
    pcall(function() sizeSlider:SetObeyStepOnDrag(true) end)
    sizeSlider:SetValue(R:GetFontMultiplier())
    if _G["AbstractMailFontSizeSliderLow"] then _G["AbstractMailFontSizeSliderLow"]:SetText("A-") end
    if _G["AbstractMailFontSizeSliderHigh"] then _G["AbstractMailFontSizeSliderHigh"]:SetText("A+") end
    if _G["AbstractMailFontSizeSliderText"] then
        _G["AbstractMailFontSizeSliderText"]:SetText(AM:GetText("FONT_SIZE") or "Text Size")
    end
    sizeSlider:SetScript("OnValueChanged", function(_, val)
        if AM.storage and AM.storage.profile then AM.storage.profile.fontScale = val end
        R:RefreshAllFonts()
    end)
    
    -- Icon size slider
    local iconSlider = CreateFrame("Slider", "AbstractMailIconSizeSlider", settingsPanel, "OptionsSliderTemplate")
    iconSlider:SetPoint("TOPLEFT", 14, -120)
    iconSlider:SetWidth(210)
    iconSlider:SetMinMaxValues(18, 36)
    iconSlider:SetValueStep(2)
    pcall(function() iconSlider:SetObeyStepOnDrag(true) end)
    iconSlider:SetValue((AM.storage and AM.storage.profile and AM.storage.profile.attachIconSize) or 30)
    if _G["AbstractMailIconSizeSliderLow"] then _G["AbstractMailIconSizeSliderLow"]:SetText("-") end
    if _G["AbstractMailIconSizeSliderHigh"] then _G["AbstractMailIconSizeSliderHigh"]:SetText("+") end
    if _G["AbstractMailIconSizeSliderText"] then
        _G["AbstractMailIconSizeSliderText"]:SetText(AM:GetText("ICON_SIZE") or "Icon Size")
    end
    iconSlider:SetScript("OnValueChanged", function(_, val)
        val = math.floor((val or 30) + 0.5)
        if AM.storage and AM.storage.profile then AM.storage.profile.attachIconSize = val end
        local letters = AM.components and AM.components["Letters"]
        if letters and letters.RefreshIconSize then letters:RefreshIconSize() end
    end)
    
    -- Reset position button
    local resetBtn = R:BuildButton(settingsPanel, AM:GetText("RESET_POSITION") or "Reset Position", 210, 22, "panelBg")
    resetBtn:SetPoint("BOTTOMLEFT", 14, 10)
    resetBtn:SetScript("OnClick", function()
        if AM.storage and AM.storage.global then AM.storage.global.windowPos = nil end
        RestoreWindowPosition()
    end)
end

-- ============================================================
-- Build main window
-- ============================================================

local function BuildWindow()
    R:RefreshAllFonts()
    
    mainWindow = R:BuildPanel(UIParent, "AbstractMailWindow", WINDOW_W, WINDOW_H)
    mainWindow:SetFrameStrata("HIGH")
    mainWindow:SetToplevel(true)
    mainWindow:SetMovable(true)
    mainWindow:SetClampedToScreen(true)
    mainWindow:Hide()
    
    -- Title bar
    local titleBar = CreateFrame("Frame", nil, mainWindow)
    titleBar:SetPoint("TOPLEFT", 0, 0)
    titleBar:SetPoint("TOPRIGHT", 0, 0)
    titleBar:SetHeight(30)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() mainWindow:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() mainWindow:StopMovingOrSizing(); SaveWindowPosition() end)
    
    local titleDot = titleBar:CreateTexture(nil, "ARTWORK")
    titleDot:SetSize(8, 8)
    titleDot:SetPoint("LEFT", 12, 0)
    titleDot:SetColorTexture(unpack(R.PALETTE.primary))
    
    local titleText = R:CreateFontString(titleBar, "title")
    titleText:SetPoint("LEFT", 26, 0)
    titleText:SetText("|cff00CCFFAbstract|r|cffFFFFFFMail|r")
    
    -- Close button
    local closeBtn = CreateFrame("Button", nil, titleBar)
    closeBtn:SetSize(20, 20)
    closeBtn:SetPoint("RIGHT", -10, 0)
    closeBtn.text = R:CreateFontString(closeBtn, "large")
    closeBtn.text:SetAllPoints()
    closeBtn.text:SetText("×")
    closeBtn.text:SetTextColor(0.55, 0.55, 0.55)
    closeBtn:SetScript("OnEnter", function(s) s.text:SetTextColor(1, 1, 1) end)
    closeBtn:SetScript("OnLeave", function(s) s.text:SetTextColor(0.55, 0.55, 0.55) end)
    closeBtn:SetScript("OnClick", function()
        pcall(function()
            if CloseMail then CloseMail()
            elseif HideUIPanel and MailFrame then HideUIPanel(MailFrame) end
        end)
        MailView:Hide()
    end)
    
    -- Settings button
    local settingsBtn = CreateFrame("Button", nil, titleBar)
    settingsBtn:SetSize(18, 18)
    settingsBtn:SetPoint("RIGHT", closeBtn, "LEFT", -6, 0)
    settingsBtn.icon = settingsBtn:CreateTexture(nil, "ARTWORK")
    settingsBtn.icon:SetAllPoints()
    settingsBtn.icon:SetTexture("Interface\\Buttons\\UI-OptionsButton")
    settingsBtn.icon:SetVertexColor(0.6, 0.6, 0.6)
    settingsBtn:SetScript("OnEnter", function(s) s.icon:SetVertexColor(unpack(R.PALETTE.primary)) end)
    settingsBtn:SetScript("OnLeave", function(s) s.icon:SetVertexColor(0.6, 0.6, 0.6) end)
    settingsBtn:SetScript("OnClick", function()
        if not settingsPanel then BuildSettingsPanel() end
        if settingsPanel:IsShown() then
            settingsPanel:Hide()
            if fontPicker then fontPicker:Hide() end
        else
            settingsPanel:Show()
        end
    end)
    
    -- Dividers
    local divider1 = mainWindow:CreateTexture(nil, "ARTWORK")
    divider1:SetHeight(1)
    divider1:SetPoint("TOPLEFT", 1, -30)
    divider1:SetPoint("TOPRIGHT", -1, -30)
    divider1:SetColorTexture(unpack(R.PALETTE.edgeDim))
    
    -- Tab row
    local tabRow = CreateFrame("Frame", nil, mainWindow)
    tabRow:SetPoint("TOPLEFT", 10, -34)
    tabRow:SetPoint("TOPRIGHT", -10, -34)
    tabRow:SetHeight(28)
    
    local tabDefinitions = {
        { key = "LETTERS", label = AM:GetText("TAB_LETTERS") or "Letters" },
        { key = "WRITE", label = AM:GetText("TAB_WRITE") or "Write" },
    }
    local tabWidth = (WINDOW_W - 20) / 2
    for i, def in ipairs(tabDefinitions) do
        local tab = CreateTab(tabRow, def.label, def.key)
        tab:SetSize(tabWidth, 28)
        tab:SetPoint("LEFT", (i - 1) * tabWidth, 0)
        tab:SetScript("OnClick", function(self) MailView:SelectTab(self._tabKey) end)
        tabButtons[i] = tab
    end
    
    local divider2 = mainWindow:CreateTexture(nil, "ARTWORK")
    divider2:SetHeight(1)
    divider2:SetPoint("TOPLEFT", 1, -62)
    divider2:SetPoint("TOPRIGHT", -1, -62)
    divider2:SetColorTexture(unpack(R.PALETTE.edgeDim))
    
    -- Content pages
    lettersPage = CreateFrame("Frame", nil, mainWindow)
    lettersPage:SetPoint("TOPLEFT", 6, -66)
    lettersPage:SetPoint("BOTTOMRIGHT", -6, 8)
    
    writePage = CreateFrame("Frame", nil, mainWindow)
    writePage:SetPoint("TOPLEFT", 6, -66)
    writePage:SetPoint("BOTTOMRIGHT", -6, 8)
    writePage:Hide()
    
    -- Build sub-components
    local letters = AM.components["Letters"]
    if letters and letters.BuildUI then letters:BuildUI(lettersPage) end
    
    local write = AM.components["Write"]
    if write and write.BuildUI then write:BuildUI(writePage) end
    
    RestoreWindowPosition()
    MailView:SelectTab("LETTERS")
end

-- ============================================================
-- Component interface
-- ============================================================

function MailView:SelectTab(tabKey)
    activeTab = tabKey
    
    for i, tab in ipairs(tabButtons) do
        tab:SetActive(tab._tabKey == tabKey)
    end
    
    if tabKey == "LETTERS" then
        lettersPage:Show()
        writePage:Hide()
        UpdateSendMailFlag(false)
    elseif tabKey == "WRITE" then
        lettersPage:Hide()
        writePage:Show()
        UpdateSendMailFlag(true)
    end
    
    AdjustWindowHeight(tabKey)
end

function MailView:Show()
    if not mainWindow then BuildWindow() end
    mainWindow:Show()
    
    -- Force mail data update
    pcall(function() if CheckInbox then CheckInbox() end end)
    
    -- Refresh content after a delay to ensure mail data is loaded
    C_Timer.After(0.3, function()
        local letters = AM.components["Letters"]
        if letters and letters.RefreshList then letters:RefreshList() end
    end)
end

function MailView:Hide()
    if mainWindow then mainWindow:Hide() end
end

function MailView:OnMailboxOpen()
    if not IsModernUIEnabled() then return end
    HideNativeMailFrame()
    self:Show()
end

function MailView:OnMailboxClose()
    self:Hide()
end

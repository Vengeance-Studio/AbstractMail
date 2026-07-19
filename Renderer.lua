-- AbstractMail | Renderer.lua
-- Shared UI rendering utilities for modern dark interface

local AM = AbstractMail

-- ============================================================
-- UI renderer namespace
-- ============================================================

AM.Render = {}
local R = AM.Render

-- Theme color palette
R.PALETTE = {
    primary     = { 0.0, 0.8, 1.0 },          -- #00CCFF (cyan)
    primaryDim  = { 0.0, 0.55, 0.75 },        -- dimmed cyan
    darkBg      = { 0.06, 0.06, 0.08 },       -- #0F0F14
    panelBg     = { 0.09, 0.09, 0.13 },       -- #17171F
    hoverBg     = { 0.11, 0.11, 0.18 },       -- #1C1C2D
    edgeLine    = { 0.17, 0.17, 0.24 },       -- #2B2B3D
    edgeDim     = { 0.12, 0.12, 0.19 },       -- #1F1F30
    normalText  = { 0.87, 0.87, 0.87 },       -- #DEDEDE
    dimText     = { 0.42, 0.42, 0.42 },       -- #6B6B6B
    mutedText   = { 0.35, 0.35, 0.35 },       -- #595959
    whiteText   = { 1.0, 1.0, 1.0 },
    greenOnline = { 0.0, 0.95, 0.5 },         -- #00F27F
    redAlert    = { 1.0, 0.4, 0.4 },          -- #FF6666
    alertBg     = { 0.17, 0.09, 0.09 },       -- #2B1717
}

R.FRAME_BACKDROP = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}

-- ============================================================
-- Basic panel creation
-- ============================================================

function R:BuildPanel(parent, frameName, width, height)
    local panel = CreateFrame("Frame", frameName, parent or UIParent, "BackdropTemplate")
    panel:SetSize(width, height)
    panel:SetBackdrop(R.FRAME_BACKDROP)
    panel:SetBackdropColor(unpack(R.PALETTE.darkBg))
    panel:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    return panel
end

-- ============================================================
-- Tab button with underline indicator
-- ============================================================

function R:BuildTabButton(parent, labelText, tabIndex, totalTabs)
    local buttonWidth = parent:GetWidth() / totalTabs
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(buttonWidth, 30)
    
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.text:SetPoint("CENTER", 0, 0)
    button.text:SetText(labelText)
    button.text:SetTextColor(unpack(R.PALETTE.dimText))
    
    button.indicator = button:CreateTexture(nil, "OVERLAY")
    button.indicator:SetHeight(2)
    button.indicator:SetPoint("BOTTOMLEFT", button, "BOTTOMLEFT", 0, 0)
    button.indicator:SetPoint("BOTTOMRIGHT", button, "BOTTOMRIGHT", 0, 0)
    button.indicator:SetColorTexture(unpack(R.PALETTE.primary))
    button.indicator:Hide()
    
    button.counter = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.counter:SetPoint("LEFT", button.text, "RIGHT", 3, 0)
    button.counter:SetTextColor(unpack(R.PALETTE.mutedText))
    
    function button:SetActiveState(isActive)
        if isActive then
            button.text:SetTextColor(unpack(R.PALETTE.primary))
            button.counter:SetTextColor(unpack(R.PALETTE.primaryDim))
            button.indicator:Show()
        else
            button.text:SetTextColor(unpack(R.PALETTE.dimText))
            button.counter:SetTextColor(unpack(R.PALETTE.mutedText))
            button.indicator:Hide()
        end
    end
    
    function button:UpdateCounter(count)
        button.counter:SetText(count and ("(" .. count .. ")") or "")
    end
    
    button:SetScript("OnEnter", function(self)
        if not self._isActive then
            self.text:SetTextColor(0.72, 0.72, 0.72)
        end
    end)
    button:SetScript("OnLeave", function(self)
        if not self._isActive then
            self.text:SetTextColor(unpack(R.PALETTE.dimText))
        end
    end)
    
    return button
end

-- ============================================================
-- Search input field
-- ============================================================

function R:BuildSearchInput(parent, width)
    local container = CreateFrame("Frame", nil, parent)
    container:SetSize(width, 32)
    
    local background = container:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(unpack(R.PALETTE.panelBg))
    
    local borderFrame = CreateFrame("Frame", nil, container, "BackdropTemplate")
    borderFrame:SetAllPoints()
    borderFrame:SetBackdrop(R.FRAME_BACKDROP)
    borderFrame:SetBackdropColor(0, 0, 0, 0)
    borderFrame:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    
    local searchIcon = container:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    searchIcon:SetPoint("LEFT", container, "LEFT", 8, 0)
    searchIcon:SetText("|cff595959🔍|r")
    
    local inputBox = CreateFrame("EditBox", nil, container)
    inputBox:SetPoint("LEFT", container, "LEFT", 30, 0)
    inputBox:SetPoint("RIGHT", container, "RIGHT", -8, 0)
    inputBox:SetHeight(20)
    inputBox:SetAutoFocus(false)
    inputBox:SetFontObject(GameFontNormalSmall)
    inputBox:SetTextColor(0.87, 0.87, 0.87)
    inputBox:SetMaxLetters(50)
    
    inputBox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    
    container.input = inputBox
    return container
end

-- ============================================================
-- Toggle switch
-- ============================================================

function R:BuildToggleSwitch(parent, getterFunc, setterFunc)
    local switch = CreateFrame("Button", nil, parent)
    switch:SetSize(36, 20)
    
    switch.background = switch:CreateTexture(nil, "BACKGROUND")
    switch.background:SetAllPoints()
    switch:SetBackdropColor(0, 0, 0, 0)
    
    -- Track
    switch.track = switch:CreateTexture(nil, "ARTWORK")
    switch.track:SetSize(36, 20)
    switch.track:SetPoint("CENTER")
    switch.track:SetColorTexture(unpack(R.PALETTE.edgeLine))
    
    -- Knob
    switch.knob = switch:CreateTexture(nil, "OVERLAY")
    switch.knob:SetSize(16, 16)
    switch.knob:SetColorTexture(1, 1, 1, 1)
    
    function switch:UpdateState()
        local isOn = getterFunc()
        if isOn then
            switch.track:SetColorTexture(unpack(R.PALETTE.primary))
            switch.knob:ClearAllPoints()
            switch.knob:SetPoint("RIGHT", switch, "RIGHT", -2, 0)
        else
            switch.track:SetColorTexture(unpack(R.PALETTE.edgeLine))
            switch.knob:ClearAllPoints()
            switch.knob:SetPoint("LEFT", switch, "LEFT", 2, 0)
        end
    end
    
    switch:SetScript("OnClick", function(self)
        local newState = not getterFunc()
        setterFunc(newState)
        self:UpdateState()
        PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
    end)
    
    switch:UpdateState()
    return switch
end

-- ============================================================
-- Styled button
-- ============================================================

function R:BuildButton(parent, buttonText, width, height, paletteKey)
    paletteKey = paletteKey or "panelBg"
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(width, height)
    button:SetBackdrop(R.FRAME_BACKDROP)
    
    local colorSet = R.PALETTE[paletteKey] or R.PALETTE.panelBg
    button:SetBackdropColor(unpack(colorSet))
    button:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    
    button.text = button:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    button.text:SetPoint("CENTER")
    button.text:SetText(buttonText)
    
    if paletteKey == "alertBg" then
        button.text:SetTextColor(unpack(R.PALETTE.redAlert))
    else
        button.text:SetTextColor(unpack(R.PALETTE.dimText))
    end
    
    button:SetScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(R.PALETTE.primary))
    end)
    button:SetScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    end)
    
    return button
end

-- ============================================================
-- Divider line
-- ============================================================

function R:BuildDivider(parent, width, yOffset)
    local divider = parent:CreateTexture(nil, "ARTWORK")
    divider:SetSize(width, 1)
    divider:SetColorTexture(unpack(R.PALETTE.edgeDim))
    return divider
end

-- ============================================================
-- Section header text
-- ============================================================

function R:BuildSectionHeader(parent, headerText)
    local header = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    header:SetText(headerText)
    header:SetTextColor(unpack(R.PALETTE.primary))
    return header
end

-- ============================================================
-- Row hover highlight
-- ============================================================

function R:AddHoverHighlight(row)
    local highlight = row:CreateTexture(nil, "HIGHLIGHT")
    highlight:SetAllPoints()
    highlight:SetColorTexture(R.PALETTE.hoverBg[1], R.PALETTE.hoverBg[2], R.PALETTE.hoverBg[3], 0.65)
    return highlight
end

-- ============================================================
-- Font system
-- ============================================================

R._fontCache = R._fontCache or {}
local FONT_SCALE_MAP = { tiny = 10, small = 11, normal = 12, large = 14, title = 16 }
local fontObjectsReady = false

function R:GetFontFamily()
    local fontPath = AM.storage and AM.storage.profile and AM.storage.profile.fontFamily
    if type(fontPath) == "string" and fontPath ~= "" then
        return fontPath
    end
    return "Fonts\\FRIZQT__.TTF"
end

function R:GetFontMultiplier()
    local multiplier = AM.storage and AM.storage.profile and AM.storage.profile.fontScale
    multiplier = tonumber(multiplier) or 1.0
    if multiplier < 0.7 then
        multiplier = 0.7
    elseif multiplier > 1.6 then
        multiplier = 1.6
    end
    return multiplier
end

local function InitializeFontObjects()
    for scaleKey in pairs(FONT_SCALE_MAP) do
        if not R._fontCache[scaleKey] then
            R._fontCache[scaleKey] = CreateFont("AbstractMailFont_" .. scaleKey)
        end
    end
end

function R:RefreshAllFonts()
    InitializeFontObjects()
    local fontFamily = self:GetFontFamily()
    local multiplier = self:GetFontMultiplier()
    
    for scaleKey, baseSize in pairs(FONT_SCALE_MAP) do
        local fontObject = self._fontCache[scaleKey]
        local adjustedSize = math.floor(baseSize * multiplier + 0.5)
        local success = pcall(function() fontObject:SetFont(fontFamily, adjustedSize, "") end)
        if not success then
            pcall(function() fontObject:SetFont("Fonts\\FRIZQT__.TTF", adjustedSize, "") end)
        end
        fontObject:SetShadowColor(0, 0, 0, 1)
        fontObject:SetShadowOffset(1, -1)
        fontObject:SetTextColor(unpack(R.PALETTE.normalText))
    end
end

function R:CreateFontString(parent, scaleKey, drawLayer)
    InitializeFontObjects()
    scaleKey = scaleKey or "normal"
    drawLayer = drawLayer or "OVERLAY"
    local fontString = parent:CreateFontString(nil, drawLayer)
    local fontObject = self._fontCache[scaleKey]
    if fontObject then
        fontString:SetFontObject(fontObject)
    else
        fontString:SetFontObject(GameFontNormalSmall)
    end
    return fontString
end

function R:ApplyCustomFont(fontString)
    local fontFamily = self:GetFontFamily()
    local size = 12
    local flags = ""
    pcall(function() fontString:SetFont(fontFamily, size, flags) end)
end

-- Font list for picker
function R:GetFontList()
    return {
        { name = "Friz Quadrata (Default)", path = "Fonts\\FRIZQT__.TTF" },
        { name = "Morpheus", path = "Fonts\\MORPHEUS.TTF" },
        { name = "Skurri", path = "Fonts\\skurri.ttf" },
        { name = "Arial Narrow", path = "Fonts\\ARIALN.TTF" },
    }
end

function R:GetCurrentFontName()
    local currentPath = self:GetFontFamily()
    local fontList = self:GetFontList()
    for _, entry in ipairs(fontList) do
        if entry.path == currentPath then
            return entry.name
        end
    end
    return "Unknown Font"
end

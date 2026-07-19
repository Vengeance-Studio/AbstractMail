-- AbstractMail | Components/Write.lua
-- Compose mail interface - reparents native SendMailFrame with dark styling

local AM = AbstractMail
local R = AM.Render
local Write = {}
AM:AddComponent("Write", Write)

local styled = false
local mounted = false

-- ============================================================
-- Feature check
-- ============================================================

local function IsModernUIEnabled()
    if not AM.storage then return false end
    local profile = AM.storage.profile
    return profile.themeEnabled ~= false and profile.useModernUI ~= false
end

-- ============================================================
-- Styling utilities
-- ============================================================

local COMPOSE_BACKDROP = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}

local function StripFrameTextures(frame, ...)
    if not frame or not frame.GetRegions then return end
    local keepLayers = {}
    for i = 1, select("#", ...) do
        local layer = select(i, ...)
        if layer then keepLayers[layer] = true end
    end
    for _, region in pairs({ frame:GetRegions() }) do
        if region:IsObjectType("Texture") then
            local layer = region:GetDrawLayer()
            if not keepLayers[layer] then
                region:SetTexture(nil); region:SetAtlas(""); region:Hide()
            end
        end
    end
end

local function ApplyDarkBackdrop(frame, r, g, b, a)
    if not frame then return end
    r = r or R.PALETTE.darkBg[1]; g = g or R.PALETTE.darkBg[2]; b = b or R.PALETTE.darkBg[3]; a = a or 1
    if not frame.SetBackdrop then
        Mixin(frame, BackdropTemplateMixin)
        if frame.OnBackdropSizeChanged then
            frame:HookScript("OnSizeChanged", frame.OnBackdropSizeChanged)
        end
    end
    frame:SetBackdrop(COMPOSE_BACKDROP)
    frame:SetBackdropColor(r, g, b, a)
    frame:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
end

local function setFontObj(element, sizeKey)
    if element and element.SetFontObject and R._fontCache and R._fontCache[sizeKey] then
        pcall(function() element:SetFontObject(R._fontCache[sizeKey]) end)
    end
end

local function StyleSendButton(button, isPrimary)
    if not button then return end
    StripFrameTextures(button)
    ApplyDarkBackdrop(button, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    local textElement = (button.Text) or (button.GetFontString and button:GetFontString())
    if textElement then
        setFontObj(textElement, "normal")
        if isPrimary then textElement:SetTextColor(unpack(R.PALETTE.primary))
        else textElement:SetTextColor(unpack(R.PALETTE.normalText)) end
    end
    button:HookScript("OnEnter", function(self) self:SetBackdropBorderColor(unpack(R.PALETTE.primary)) end)
    button:HookScript("OnLeave", function(self) self:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine)) end)
end

local function StyleInputBox(inputBox, fontKey)
    if not inputBox then return end
    StripFrameTextures(inputBox)
    local frameName = inputBox:GetName()
    if frameName then
        for _, suffix in pairs({ "Left", "Right", "Mid", "Middle" }) do
            local texture = _G[frameName .. suffix]
            if texture then texture:SetTexture(nil); texture:Hide() end
        end
    end
    ApplyDarkBackdrop(inputBox, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    setFontObj(inputBox, fontKey or "normal")
    inputBox:SetTextColor(0.87, 0.87, 0.87)
end

local function AddColorDot(inputBox, r, g, b)
    if not inputBox or inputBox._colorDot then return end
    local dot = inputBox:CreateTexture(nil, "OVERLAY")
    dot:SetSize(7, 7)
    dot:SetPoint("RIGHT", inputBox, "LEFT", -3, 0)
    dot:SetColorTexture(r, g, b, 1)
    inputBox._colorDot = dot
end

local function StyleAttachmentSlot(slotButton)
    if not slotButton then return end
    local iconTexture = slotButton.icon or (slotButton.GetName and _G[(slotButton:GetName() or "") .. "IconTexture"])
    
    if slotButton.GetNormalTexture then
        local normalTex = slotButton:GetNormalTexture()
        if normalTex then normalTex:SetTexture(nil); normalTex:Hide() end
    end
    pcall(function() slotButton:SetNormalTexture("") end)
    
    for _, region in pairs({ slotButton:GetRegions() }) do
        if region ~= iconTexture and region:IsObjectType("Texture") then
            local layer = region:GetDrawLayer()
            if layer ~= "OVERLAY" and layer ~= "ARTWORK" then
                region:SetTexture(nil); region:SetAtlas(""); region:Hide()
            end
        end
    end
    
    ApplyDarkBackdrop(slotButton, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    
    if iconTexture then
        iconTexture:SetDrawLayer("BORDER")
        iconTexture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        iconTexture:ClearAllPoints()
        iconTexture:SetPoint("TOPLEFT", slotButton, "TOPLEFT", 1, -1)
        iconTexture:SetPoint("BOTTOMRIGHT", slotButton, "BOTTOMRIGHT", -1, 1)
    end
end

-- ============================================================
-- Message body field
-- ============================================================

local bodyContainer

local function SetupDarkBodyField()
    if not SendMailFrame or not SendMailBodyEditBox then return end
    
    if not bodyContainer then
        bodyContainer = CreateFrame("Frame", nil, SendMailFrame, "BackdropTemplate")
        bodyContainer:SetBackdrop(COMPOSE_BACKDROP)
        bodyContainer:SetBackdropColor(R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
        bodyContainer:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
        if SendMailScrollFrame then
            bodyContainer:SetPoint("TOPLEFT", SendMailScrollFrame, "TOPLEFT", 0, 0)
            bodyContainer:SetPoint("BOTTOMRIGHT", SendMailScrollFrame, "BOTTOMRIGHT", 0, 0)
        end
        bodyContainer:EnableMouse(true)
        bodyContainer:SetScript("OnMouseDown", function()
            if SendMailBodyEditBox then SendMailBodyEditBox:SetFocus() end
        end)
    end
    
    if SendMailScrollFrame then
        local scrollBar = SendMailScrollFrame.ScrollBar or _G["SendMailScrollFrameScrollBar"]
        if scrollBar and scrollBar.Hide then scrollBar:Hide() end
        SendMailScrollFrame:Hide()
    end
    
    if SendMailBodyEditBox:GetParent() ~= bodyContainer then
        SendMailBodyEditBox:SetParent(bodyContainer)
    end
    SendMailBodyEditBox:ClearAllPoints()
    SendMailBodyEditBox:SetPoint("TOPLEFT", bodyContainer, "TOPLEFT", 10, -8)
    SendMailBodyEditBox:SetPoint("BOTTOMRIGHT", bodyContainer, "BOTTOMRIGHT", -10, 8)
    pcall(function() SendMailBodyEditBox:SetMultiLine(true) end)
    SendMailBodyEditBox:SetAutoFocus(false)
    
    if SendMailBodyEditBox.GetScript and SendMailBodyEditBox:GetScript("OnUpdate") then
        SendMailBodyEditBox:SetScript("OnUpdate", nil)
    end
    if SendMailBodyEditBox.GetScript and SendMailBodyEditBox:GetScript("OnCursorChanged") then
        SendMailBodyEditBox:SetScript("OnCursorChanged", nil)
    end
    if SendMailBodyEditBox.GetScript and SendMailBodyEditBox:GetScript("OnTextChanged") then
        SendMailBodyEditBox:SetScript("OnTextChanged", nil)
    end
    
    setFontObj(SendMailBodyEditBox, "normal")
    SendMailBodyEditBox:SetTextColor(0.87, 0.87, 0.87)
end

-- ============================================================
-- Main styling function
-- ============================================================

local function ApplyComposeStyles()
    if not SendMailFrame then return end
    if styled then return end
    
    -- Strip and restyle the frame
    StripFrameTextures(SendMailFrame)
    ApplyDarkBackdrop(SendMailFrame, R.PALETTE.darkBg[1], R.PALETTE.darkBg[2], R.PALETTE.darkBg[3], 0)
    
    -- Style buttons
    StyleSendButton(SendMailMailButton, true)
    StyleSendButton(SendMailCancelButton)
    
    -- Style input fields
    StyleInputBox(SendMailNameEditBox, "normal")
    StyleInputBox(SendMailSubjectEditBox, "normal")
    
    -- Style money fields with color dots
    StyleInputBox(SendMailMoneyGold, "normal")
    StyleInputBox(SendMailMoneySilver, "normal")
    StyleInputBox(SendMailMoneyCopper, "normal")
    AddColorDot(SendMailMoneyGold, 1.0, 0.84, 0.0)
    AddColorDot(SendMailMoneySilver, 0.75, 0.75, 0.75)
    AddColorDot(SendMailMoneyCopper, 0.80, 0.50, 0.27)
    
    -- Style COD fields
    if SendMailCODGold then
        StyleInputBox(SendMailCODGold, "normal")
        StyleInputBox(SendMailCODSilver, "normal")
        StyleInputBox(SendMailCODCopper, "normal")
        AddColorDot(SendMailCODGold, 1.0, 0.4, 0.4)
        AddColorDot(SendMailCODSilver, 1.0, 0.4, 0.4)
        AddColorDot(SendMailCODCopper, 1.0, 0.4, 0.4)
    end
    
    -- Style attachment slots
    for i = 1, ATTACHMENTS_MAX_SEND do
        local slot = _G["SendMailAttachment" .. i]
        if slot then StyleAttachmentSlot(slot) end
    end
    
    -- Setup dark body field
    SetupDarkBodyField()
    
    styled = true
end

-- ============================================================
-- Mount native frame into our compose page
-- ============================================================

local function MountSendMailFrame(composePage)
    if not SendMailFrame or not composePage then return end
    if mounted then return end
    
    SendMailFrame:SetParent(composePage)
    SendMailFrame:ClearAllPoints()
    SendMailFrame:SetPoint("TOPLEFT", composePage, "TOPLEFT", 8, -8)
    SendMailFrame:SetPoint("TOPRIGHT", composePage, "TOPRIGHT", -8, -8)
    SendMailFrame:Show()
    SendMailFrame:SetAlpha(1)
    SendMailFrame:EnableMouse(true)
    
    mounted = true
end

-- ============================================================
-- Component interface
-- ============================================================

function Write:BuildUI(parentFrame)
    if not IsModernUIEnabled() then return end
    
    C_Timer.After(0.1, function()
        ApplyComposeStyles()
        MountSendMailFrame(parentFrame)
    end)
end

function Write:OnLoad() end

function Write:OnMailboxOpen()
    if not IsModernUIEnabled() then return end
    C_Timer.After(0.15, function()
        ApplyComposeStyles()
    end)
end

function Write:OnMailboxClose()
    mounted = false
end

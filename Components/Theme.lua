-- AbstractMail | Components/Theme.lua
-- Dark theme application to native Blizzard mail frames

local AM = AbstractMail
local R = AM.Render
local Theme = {}
AM:AddComponent("Theme", Theme)

local themeApplied = false

-- ============================================================
-- Helper functions
-- ============================================================

local THEME_BACKDROP = {
    bgFile   = "Interface\\Buttons\\WHITE8x8",
    edgeFile = "Interface\\Buttons\\WHITE8x8",
    edgeSize = 1,
}

local function RemoveTextures(frame, ...)
    if not frame or not frame.GetRegions then return end
    local preserveLayers = {}
    for i = 1, select("#", ...) do
        local layer = select(i, ...)
        if layer then preserveLayers[layer] = true end
    end
    
    for _, region in pairs({ frame:GetRegions() }) do
        if region:IsObjectType("Texture") then
            local layer = region:GetDrawLayer()
            if not preserveLayers[layer] then
                region:SetTexture(nil)
                region:SetAtlas("")
                region:Hide()
            end
        end
    end
end

local function ApplyThemeBackdrop(frame, r, g, b, a, br, bg, bb)
    r = r or R.PALETTE.darkBg[1]
    g = g or R.PALETTE.darkBg[2]
    b = b or R.PALETTE.darkBg[3]
    a = a or 1
    br = br or R.PALETTE.edgeLine[1]
    bg = bg or R.PALETTE.edgeLine[2]
    bb = bb or R.PALETTE.edgeLine[3]
    
    if not frame.SetBackdrop then
        Mixin(frame, BackdropTemplateMixin)
        frame:HookScript("OnSizeChanged", frame.OnBackdropSizeChanged)
    end
    
    frame:SetBackdrop(THEME_BACKDROP)
    frame:SetBackdropColor(r, g, b, a)
    frame:SetBackdropBorderColor(br, bg, bb, 1)
end

local function StyleButton(button, isPrimary)
    if not button then return end
    
    RemoveTextures(button)
    ApplyThemeBackdrop(button, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    
    if button.Text then
        if isPrimary then
            button.Text:SetTextColor(unpack(R.PALETTE.primary))
        else
            button.Text:SetTextColor(unpack(R.PALETTE.normalText))
        end
    elseif button.GetFontString then
        local fontString = button:GetFontString()
        if fontString then
            if isPrimary then
                fontString:SetTextColor(unpack(R.PALETTE.primary))
            else
                fontString:SetTextColor(unpack(R.PALETTE.normalText))
            end
        end
    end
    
    button:HookScript("OnEnter", function(self)
        self:SetBackdropBorderColor(unpack(R.PALETTE.primary))
    end)
    button:HookScript("OnLeave", function(self)
        self:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    end)
end

local function StyleEditBox(editBox)
    if not editBox then return end
    
    RemoveTextures(editBox)
    
    local frameName = editBox:GetName()
    if frameName then
        for _, suffix in pairs({ "Left", "Right", "Mid", "Middle" }) do
            local texture = _G[frameName .. suffix]
            if texture then
                texture:SetTexture(nil)
                texture:Hide()
            end
        end
    end
    
    ApplyThemeBackdrop(editBox, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    editBox:SetTextColor(0.87, 0.87, 0.87)
end

local function StyleItemSlot(slot)
    if not slot then return end
    local iconTexture = slot.icon or (slot.GetName and _G[(slot:GetName() or "") .. "IconTexture"])
    
    if slot.GetNormalTexture then
        local normalTex = slot:GetNormalTexture()
        if normalTex then normalTex:SetTexture(nil); normalTex:Hide() end
    end
    pcall(function() slot:SetNormalTexture("") end)
    
    for _, region in pairs({ slot:GetRegions() }) do
        if region ~= iconTexture and region:IsObjectType("Texture") then
            local layer = region:GetDrawLayer()
            if layer ~= "OVERLAY" and layer ~= "ARTWORK" then
                region:SetTexture(nil)
                region:SetAtlas("")
                region:Hide()
            end
        end
    end
    
    ApplyThemeBackdrop(slot, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    
    if iconTexture then
        iconTexture:SetDrawLayer("BORDER")
        iconTexture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
        iconTexture:ClearAllPoints()
        iconTexture:SetPoint("TOPLEFT", slot, "TOPLEFT", 1, -1)
        iconTexture:SetPoint("BOTTOMRIGHT", slot, "BOTTOMRIGHT", -1, 1)
    end
end

-- ============================================================
-- Apply theme to mail frames
-- ============================================================

local function ApplyMailFrameTheme()
    if not MailFrame then return end
    
    -- Style main mail frame
    RemoveTextures(MailFrame)
    ApplyThemeBackdrop(MailFrame)
    
    -- Style inbox frame
    if InboxFrame then
        RemoveTextures(InboxFrame)
        ApplyThemeBackdrop(InboxFrame, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    end
    
    -- Style send mail frame
    if SendMailFrame then
        RemoveTextures(SendMailFrame)
        ApplyThemeBackdrop(SendMailFrame, R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    end
    
    -- Style buttons
    StyleButton(SendMailMailButton, true)
    StyleButton(SendMailCancelButton)
    StyleButton(InboxPrevPageButton)
    StyleButton(InboxNextPageButton)
    
    -- Style edit boxes
    StyleEditBox(SendMailNameEditBox)
    StyleEditBox(SendMailSubjectEditBox)
    StyleEditBox(SendMailMoneyGold)
    StyleEditBox(SendMailMoneySilver)
    StyleEditBox(SendMailMoneyCopper)
    StyleEditBox(SendMailCODGold)
    StyleEditBox(SendMailCODSilver)
    StyleEditBox(SendMailCODCopper)
    
    -- Style attachment slots
    for i = 1, ATTACHMENTS_MAX_SEND do
        local slot = _G["SendMailAttachment" .. i]
        if slot then StyleItemSlot(slot) end
    end
    
    -- Style inbox item buttons
    for i = 1, INBOXITEMS_TO_DISPLAY do
        local button = _G["MailItem" .. i .. "Button"]
        if button then StyleItemSlot(button) end
    end
    
    -- Style open mail frame
    if OpenMailFrame then
        RemoveTextures(OpenMailFrame)
        ApplyThemeBackdrop(OpenMailFrame)
        
        StyleButton(OpenMailReplyButton)
        StyleButton(OpenMailDeleteButton)
        StyleButton(OpenMailCancelButton)
        
        for i = 1, ATTACHMENTS_MAX_RECEIVE do
            local slot = _G["OpenMailAttachmentButton" .. i]
            if slot then StyleItemSlot(slot) end
        end
    end
end

-- ============================================================
-- Component interface
-- ============================================================

function Theme:OnLoad()
    if not AM.storage.profile.themeEnabled then return end
    if not AM.storage.profile.useModernUI then return end
    
    -- Hook MailFrame OnShow script if the frame exists
    if MailFrame then
        MailFrame:HookScript("OnShow", function()
            if not themeApplied then
                ApplyMailFrameTheme()
                themeApplied = true
            end
        end)
    end
end

function Theme:OnMailboxOpen()
    if themeApplied then return end
    if not AM.storage.profile.themeEnabled then return end
    if not AM.storage.profile.useModernUI then return end
    
    ApplyMailFrameTheme()
    themeApplied = true
end

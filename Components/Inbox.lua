-- AbstractMail | Components/Letters.lua
-- Modern inbox list with filtering, search, and mail reader

local AM = AbstractMail
local R = AM.Render
local Letters = {}
AM:AddComponent("Letters", Letters)

-- ============================================================
-- Local state
-- ============================================================

local containerPanel = nil
local readerPanel = nil
local rowPool = {}
local activeRowList = {}
local currentFilter = "ALL"
local autoTakeTimer = nil

local CATEGORY_PLAYER = "PLAYER"
local CATEGORY_AUCTION = "AUCTION"
local CATEGORY_SYSTEM = "SYSTEM"

local COLOR_AUCTION = { 0.90, 0.72, 0.25 }
local COLOR_SYSTEM = { 0.78, 0.60, 0.90 }
local COLOR_GREEN = { 0.40, 0.85, 0.50 }
local COLOR_AMBER = { 0.90, 0.68, 0.25 }
local COLOR_RED = { 0.92, 0.35, 0.33 }

local ROW_HEIGHT = 44
local ICON_SIZE = 24

-- ============================================================
-- Helper functions
-- ============================================================

local function IsModernUIEnabled()
    if not AM.storage then return false end
    local profile = AM.storage.profile
    return profile.themeEnabled ~= false and profile.useModernUI ~= false
end

local function ResolveSenderClass(senderName)
    local addressBook = AM.components and AM.components["AddressBook"]
    if addressBook and addressBook.LookupClass then
        local success, classToken = pcall(function() return addressBook:LookupClass(senderName) end)
        if success then return classToken end
    end
    return nil
end

local function CategorizeMail(mailIndex, senderName)
    local isAuction = false
    pcall(function()
        local invoiceType = GetInboxInvoiceInfo and GetInboxInvoiceInfo(mailIndex)
        if invoiceType then isAuction = true end
    end)
    if isAuction then return CATEGORY_AUCTION, nil end
    if not senderName or senderName == "" then return CATEGORY_SYSTEM, nil end
    local classToken = ResolveSenderClass(senderName)
    if classToken then return CATEGORY_PLAYER, classToken end
    return CATEGORY_PLAYER, nil
end

local function FormatTimeRemaining(daysLeft)
    daysLeft = tonumber(daysLeft) or 0
    local displayText
    if daysLeft >= 1 then
        displayText = string.format("%dd", math.floor(daysLeft))
    else
        local hoursLeft = math.floor(daysLeft * 24 + 0.5)
        if hoursLeft < 1 then hoursLeft = 1 end
        displayText = string.format("%dh", hoursLeft)
    end
    local textColor
    if daysLeft >= 7 then textColor = COLOR_GREEN
    elseif daysLeft >= 3 then textColor = COLOR_AMBER
    else textColor = COLOR_RED end
    return displayText, textColor
end

local function GetCategoryColor(mailData)
    if mailData.category == CATEGORY_AUCTION then return unpack(COLOR_AUCTION) end
    if mailData.category == CATEGORY_SYSTEM then return unpack(COLOR_SYSTEM) end
    if mailData.classToken then return AM:GetClassColorRGB(mailData.classToken) end
    return 0.84, 0.84, 0.88
end

-- ============================================================
-- Data collection
-- ============================================================

local function BuildMailData()
    local mailList = {}
    local mailCount = 0
    pcall(function() mailCount = (GetInboxNumItems and GetInboxNumItems()) or 0 end)
    
    for mailIndex = 1, mailCount do
        local success, packageIcon, stationeryIcon, sender, subject, money,
              codAmount, daysLeft, hasItem, wasRead = pcall(GetInboxHeaderInfo, mailIndex)
        if success then
            sender = sender or ""
            subject = subject or ""
            
            local attachments, shownCount = {}, 0
            for slotIndex = 1, (ATTACHMENTS_MAX_RECEIVE or 16) do
                local itemSuccess, itemName, itemID, texture, count, quality = pcall(GetInboxItem, mailIndex, slotIndex)
                if itemSuccess and texture then
                    shownCount = shownCount + 1
                    if #attachments < 3 then
                        table.insert(attachments, { texture = texture, count = count or 0, quality = quality })
                    end
                end
            end
            local extraCount = (shownCount > 3) and (shownCount - 3) or 0
            local category, classToken = CategorizeMail(mailIndex, sender)
            
            table.insert(mailList, {
                index = mailIndex,
                sender = sender,
                subject = subject,
                money = tonumber(money) or 0,
                cod = tonumber(codAmount) or 0,
                daysLeft = tonumber(daysLeft) or 0,
                wasRead = wasRead and true or false,
                attachments = attachments,
                extraCount = extraCount,
                category = category,
                classToken = classToken,
            })
        end
    end
    return mailList
end

local function PassesCurrentFilters(mailData, searchQuery)
    if currentFilter ~= "ALL" and mailData.category ~= currentFilter then return false end
    if searchQuery and searchQuery ~= "" then
        local combinedText = (mailData.sender .. " " .. mailData.subject):lower()
        if not combinedText:find(searchQuery, 1, true) then return false end
    end
    return true
end

-- ============================================================
-- Row pooling
-- ============================================================

local ICON_MIN, ICON_MAX = 18, 36
local function GetAttachmentIconSize()
    local size = AM.storage and AM.storage.profile and AM.storage.profile.attachIconSize
    size = tonumber(size) or 30
    if size < ICON_MIN then size = ICON_MIN elseif size > ICON_MAX then size = ICON_MAX end
    return size
end

local function CreateAttachmentSlot(parent)
    local slot = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    local size = GetAttachmentIconSize()
    slot:SetSize(size, size)
    slot:SetBackdrop(R.FRAME_BACKDROP)
    slot:SetBackdropColor(R.PALETTE.darkBg[1], R.PALETTE.darkBg[2], R.PALETTE.darkBg[3], 1)
    slot:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    slot.texture = slot:CreateTexture(nil, "ARTWORK")
    slot.texture:SetPoint("TOPLEFT", 1, -1)
    slot.texture:SetPoint("BOTTOMRIGHT", -1, 1)
    slot.texture:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    slot.countText = R:CreateFontString(slot, "tiny")
    slot.countText:SetPoint("BOTTOMRIGHT", 0, 0)
    slot:Hide()
    return slot
end

local function CreateActionButton(parent, iconTexture, iconText)
    local button = CreateFrame("Button", nil, parent, "BackdropTemplate")
    button:SetSize(24, 24)
    button:SetBackdrop(R.FRAME_BACKDROP)
    button:SetBackdropColor(R.PALETTE.darkBg[1], R.PALETTE.darkBg[2], R.PALETTE.darkBg[3], 1)
    button:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    if iconTexture then
        button.icon = button:CreateTexture(nil, "ARTWORK")
        button.icon:SetPoint("CENTER")
        button.icon:SetSize(14, 14)
        button.icon:SetTexture(iconTexture)
        button.icon:SetTexCoord(0.1, 0.9, 0.1, 0.9)
    else
        button.label = R:CreateFontString(button, "normal")
        button.label:SetPoint("CENTER", 0, 0)
        button.label:SetText(iconText or "?")
        button.label:SetTextColor(unpack(R.PALETTE.dimText))
    end
    return button
end

local function AcquireMailRow(parent)
    local row = table.remove(rowPool)
    if row then
        row:SetParent(parent)
        row:Show()
        return row
    end
    
    -- Create new row
    row = CreateFrame("Button", nil, parent)
    row:SetHeight(ROW_HEIGHT)
    R:AddHoverHighlight(row)
    
    -- Category accent bar
    row.accentBar = row:CreateTexture(nil, "ARTWORK")
    row.accentBar:SetWidth(3)
    row.accentBar:SetPoint("TOPLEFT", 0, -3)
    row.accentBar:SetPoint("BOTTOMLEFT", 0, 3)
    
    -- Divider line
    row.divider = row:CreateTexture(nil, "BORDER")
    row.divider:SetHeight(1)
    row.divider:SetPoint("BOTTOMLEFT", 8, 0)
    row.divider:SetPoint("BOTTOMRIGHT", -4, 0)
    row.divider:SetColorTexture(unpack(R.PALETTE.edgeDim))
    
    -- Sender initial avatar
    row.avatar = CreateFrame("Frame", nil, row, "BackdropTemplate")
    row.avatar:SetSize(ICON_SIZE, ICON_SIZE)
    row.avatar:SetPoint("LEFT", row, "LEFT", 12, 0)
    row.avatar:SetBackdrop(R.FRAME_BACKDROP)
    row.avatar:SetBackdropColor(R.PALETTE.panelBg[1], R.PALETTE.panelBg[2], R.PALETTE.panelBg[3], 1)
    row.avatar.initial = R:CreateFontString(row.avatar, "normal")
    row.avatar.initial:SetPoint("CENTER")
    
    -- Unread indicator
    row.unreadBadge = row:CreateTexture(nil, "OVERLAY")
    row.unreadBadge:SetSize(7, 7)
    row.unreadBadge:SetPoint("TOPRIGHT", row.avatar, "TOPRIGHT", 2, 2)
    row.unreadBadge:SetColorTexture(unpack(R.PALETTE.primary))
    
    -- Text fields
    row.senderText = R:CreateFontString(row, "normal")
    row.senderText:SetPoint("TOPLEFT", row.avatar, "TOPRIGHT", 8, -1)
    row.senderText:SetJustifyH("LEFT")
    row.senderText:SetWordWrap(false)
    
    row.expiryText = R:CreateFontString(row, "small")
    row.expiryText:SetPoint("TOPRIGHT", row, "TOPRIGHT", -10, -5)
    row.expiryText:SetJustifyH("RIGHT")
    
    row.subjectText = R:CreateFontString(row, "small")
    row.subjectText:SetPoint("BOTTOMLEFT", row.avatar, "BOTTOMRIGHT", 8, 1)
    row.subjectText:SetJustifyH("LEFT")
    row.subjectText:SetWordWrap(false)
    row.subjectText:SetTextColor(unpack(R.PALETTE.dimText))
    
    -- Money/attachment preview
    row.moneyText = R:CreateFontString(row, "small")
    row.moneyText:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -10, 5)
    
    row.attachSlots = {}
    for i = 1, 3 do
        local slot = CreateAttachmentSlot(row)
        row.attachSlots[i] = slot
    end
    row.extraText = R:CreateFontString(row, "small")
    row.extraText:SetTextColor(unpack(R.PALETTE.dimText))
    
    -- Hover action buttons
    row.actionBar = CreateFrame("Frame", nil, row)
    row.actionBar:SetSize(56, ROW_HEIGHT)
    row.actionBar:SetPoint("RIGHT", row, "RIGHT", -6, 0)
    row.actionBar:Hide()
    local actionBg = row.actionBar:CreateTexture(nil, "BACKGROUND")
    actionBg:SetAllPoints()
    actionBg:SetColorTexture(R.PALETTE.hoverBg[1], R.PALETTE.hoverBg[2], R.PALETTE.hoverBg[3], 0.95)
    
    row.takeButton = CreateActionButton(row.actionBar, "Interface\\Icons\\INV_Misc_Coin_01", nil)
    row.takeButton:SetPoint("RIGHT", row.actionBar, "RIGHT", -2, 0)
    row.deleteButton = CreateActionButton(row.actionBar, nil, "×")
    row.deleteButton:SetPoint("RIGHT", row.takeButton, "LEFT", -4, 0)
    
    row:SetScript("OnEnter", function(self) if self._mailIndex then self.actionBar:Show() end end)
    row:SetScript("OnLeave", function(self)
        if not self.actionBar:IsMouseOver() then self.actionBar:Hide() end
    end)
    row.actionBar:SetScript("OnLeave", function(self)
        if not row:IsMouseOver() then self:Hide() end
    end)
    
    return row
end

local function ReleaseAllMailRows()
    for _, row in ipairs(activeRowList) do
        row:Hide()
        row:ClearAllPoints()
        row.actionBar:Hide()
        row._mailIndex = nil
        table.insert(rowPool, row)
    end
    wipe(activeRowList)
end

-- ============================================================
-- Mail actions with error guards
-- ============================================================

local function WithErrorGuard(actionFunc)
    local originalHandler = geterrorhandler and geterrorhandler()
    if originalHandler and seterrorhandler then
        seterrorhandler(function(errorMsg)
            if type(errorMsg) == "string" and errorMsg:find("Blizzard_Minimap", 1, true) then return end
            return originalHandler(errorMsg)
        end)
    end
    pcall(actionFunc)
    if originalHandler and seterrorhandler then seterrorhandler(originalHandler) end
end

local function GetMinimapMailFrame()
    local cluster = MinimapCluster
    if cluster and cluster.IndicatorFrame and cluster.IndicatorFrame.MailFrame then
        return cluster.IndicatorFrame.MailFrame
    end
    if MiniMapMailIcon and MiniMapMailIcon.GetParent then
        local parent = MiniMapMailIcon:GetParent()
        if parent and parent.SetShown then return parent end
    end
    if cluster and cluster.MailFrame then return cluster.MailFrame end
    if MiniMapMailFrame then return MiniMapMailFrame end
    return nil
end

local function ShouldShowMinimapMail()
    local hasNewMail = false
    pcall(function() hasNewMail = (HasNewMail and HasNewMail()) and true or false end)
    local mailboxOpen = false
    pcall(function() mailboxOpen = (MailFrame and MailFrame.IsShown and MailFrame:IsShown()) and true or false end)
    if mailboxOpen then
        local count
        pcall(function() count = GetInboxNumItems and GetInboxNumItems() end)
        if type(count) == "number" and count <= 0 then return false end
    end
    return hasNewMail
end

local function SyncMinimapIndicator()
    pcall(function()
        local indicator = GetMinimapMailFrame()
        if not indicator or not indicator.SetShown then return end
        indicator:SetShown(ShouldShowMinimapMail())
    end)
end

local function SafeGetMailBody(mailIndex)
    local bodyText = ""
    WithErrorGuard(function()
        local text = GetInboxText and GetInboxText(mailIndex)
        if text and text ~= "" then bodyText = text end
    end)
    return bodyText
end

local function RefreshSoon()
    pcall(function() if CheckInbox then CheckInbox() end end)
    C_Timer.After(0.10, function() Letters:RefreshList(); SyncMinimapIndicator() end)
end

local function TakeMailItems(mailIndex)
    WithErrorGuard(function()
        if GetInboxText then GetInboxText(mailIndex) end
        if AutoLootMailItem then AutoLootMailItem(mailIndex) end
    end)
    RefreshSoon()
end

local function DeleteMail(mailIndex)
    WithErrorGuard(function()
        if DeleteInboxItem then DeleteInboxItem(mailIndex) end
    end)
    RefreshSoon()
end

local function OpenAllMail()
    WithErrorGuard(function()
        local mailCount = 0
        pcall(function() mailCount = (GetInboxNumItems and GetInboxNumItems()) or 0 end)
        
        for mailIndex = 1, mailCount do
            pcall(function()
                if GetInboxText then GetInboxText(mailIndex) end
                if AutoLootMailItem then AutoLootMailItem(mailIndex) end
            end)
            -- Small delay between items to avoid throttling
            if mailIndex < mailCount then
                C_Timer.After(0.05 * mailIndex, function() end)
            end
        end
    end)
    C_Timer.After(0.5, function() RefreshSoon() end)
end

-- ============================================================
-- UI Building
-- ============================================================

function Letters:BuildUI(parentFrame)
    containerPanel = parentFrame
    
    -- Search box at top
    local searchBox = R:BuildSearchInput(containerPanel, 200)
    searchBox:SetPoint("TOPLEFT", containerPanel, "TOPLEFT", 8, -8)
    searchBox:SetPoint("TOPRIGHT", containerPanel, "TOPRIGHT", -8, -8)
    searchBox.input:SetScript("OnTextChanged", function() Letters:RefreshList() end)
    self.searchBox = searchBox
    
    -- Category filters below search
    local filterBar = CreateFrame("Frame", nil, containerPanel)
    filterBar:SetHeight(32)
    filterBar:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", -4, -8)
    filterBar:SetPoint("TOPRIGHT", searchBox, "BOTTOMRIGHT", 4, -8)
    
    local filterButtons = {}
    local filterDefs = {
        { key = "ALL", label = "All" },
        { key = CATEGORY_PLAYER, label = "Players" },
        { key = CATEGORY_AUCTION, label = "Auction House" },
        { key = CATEGORY_SYSTEM, label = "System" },
    }
    local filterX = 4
    for _, filterDef in ipairs(filterDefs) do
        local btn = R:BuildButton(filterBar, filterDef.label, 90, 26, "panelBg")
        btn:SetPoint("LEFT", filterBar, "LEFT", filterX, 0)
        btn._filterKey = filterDef.key
        btn:SetScript("OnClick", function(self)
            currentFilter = self._filterKey
            for _, fb in ipairs(filterButtons) do
                if fb._filterKey == currentFilter then
                    fb.text:SetTextColor(unpack(R.PALETTE.primary))
                else
                    fb.text:SetTextColor(unpack(R.PALETTE.dimText))
                end
            end
            Letters:RefreshList()
        end)
        table.insert(filterButtons, btn)
        filterX = filterX + 94
    end
    filterButtons[1].text:SetTextColor(unpack(R.PALETTE.primary))
    self.filterButtons = filterButtons
    
    -- Bottom status bar
    local bottomBar = CreateFrame("Frame", nil, containerPanel, "BackdropTemplate")
    bottomBar:SetHeight(36)
    bottomBar:SetPoint("BOTTOMLEFT", containerPanel, "BOTTOMLEFT", 0, 0)
    bottomBar:SetPoint("BOTTOMRIGHT", containerPanel, "BOTTOMRIGHT", 0, 0)
    bottomBar:SetBackdrop(R.FRAME_BACKDROP)
    bottomBar:SetBackdropColor(unpack(R.PALETTE.panelBg))
    bottomBar:SetBackdropBorderColor(unpack(R.PALETTE.edgeLine))
    
    -- Status text (left side)
    local statusText = R:CreateFontString(bottomBar, "normal")
    statusText:SetPoint("LEFT", bottomBar, "LEFT", 12, 0)
    statusText:SetTextColor(unpack(R.PALETTE.dimText))
    statusText:SetText("0 messages")
    self.statusText = statusText
    
    -- Open All button (right side)
    local openAllBtn = R:BuildButton(bottomBar, AM:GetText("OPEN_ALL"), 90, 26, "accent")
    openAllBtn:SetPoint("RIGHT", bottomBar, "RIGHT", -8, 0)
    openAllBtn:SetScript("OnClick", function()
        Letters:OpenAllMail()
    end)
    self.openAllBtn = openAllBtn
    
    -- Mail list scroll (between filters and bottom bar)
    local scrollFrame = CreateFrame("ScrollFrame", nil, containerPanel)
    scrollFrame:SetPoint("TOPLEFT", filterBar, "BOTTOMLEFT", 0, -8)
    scrollFrame:SetPoint("BOTTOMRIGHT", bottomBar, "TOPRIGHT", 0, -4)
    scrollFrame:EnableMouseWheel(true)
    local scrollChild = CreateFrame("Frame", nil, scrollFrame)
    scrollChild:SetSize(10, 10)
    scrollFrame:SetScrollChild(scrollChild)
    scrollFrame:SetScript("OnMouseWheel", function(self, delta)
        local maxScroll = math.max(scrollChild:GetHeight() - self:GetHeight(), 0)
        self:SetVerticalScroll(math.max(0, math.min(self:GetVerticalScroll() - delta * ROW_HEIGHT * 2, maxScroll)))
    end)
    self.scrollFrame = scrollFrame
    self.scrollChild = scrollChild
    
    -- Empty state message
    local emptyText = R:CreateFontString(scrollFrame, "large")
    emptyText:SetPoint("CENTER", scrollFrame, "CENTER", 0, 0)
    emptyText:SetTextColor(unpack(R.PALETTE.dimText))
    emptyText:SetText(AM:GetText("NO_MAIL"))
    emptyText:Hide()
    self.emptyText = emptyText
end

function Letters:RefreshList()
    if not containerPanel then return end
    
    ReleaseAllMailRows()
    
    local mailData = BuildMailData()
    local searchQuery = self.searchBox and self.searchBox.input:GetText():lower() or ""
    local filteredMail = {}
    local unreadCount = 0
    
    for _, mail in ipairs(mailData) do
        if PassesCurrentFilters(mail, searchQuery) then
            table.insert(filteredMail, mail)
            if not mail.wasRead then
                unreadCount = unreadCount + 1
            end
        end
    end
    
    -- Update status bar
    local totalCount = #filteredMail
    if self.statusText then
        if totalCount == 0 then
            self.statusText:SetText("0 messages")
        elseif unreadCount > 0 then
            self.statusText:SetText(string.format("%d messages · %d unread", totalCount, unreadCount))
        else
            self.statusText:SetText(string.format("%d messages", totalCount))
        end
    end
    
    -- Show/hide empty state
    if self.emptyText then
        if totalCount == 0 then
            self.emptyText:Show()
        else
            self.emptyText:Hide()
        end
    end
    
    -- Create rows
    local yOffset = 0
    for _, mail in ipairs(filteredMail) do
        local row = AcquireMailRow(self.scrollChild)
        row:SetPoint("TOPLEFT", self.scrollChild, "TOPLEFT", 0, -yOffset)
        row:SetPoint("TOPRIGHT", self.scrollChild, "TOPRIGHT", 0, -yOffset)
        
        -- Set data
        row._mailIndex = mail.index
        row.accentBar:SetColorTexture(GetCategoryColor(mail))
        row.avatar.initial:SetText(mail.sender:sub(1, 1):upper())
        row.senderText:SetText(mail.sender)
        row.senderText:SetTextColor(GetCategoryColor(mail))
        row.subjectText:SetText(mail.subject)
        
        local timeText, timeColor = FormatTimeRemaining(mail.daysLeft)
        row.expiryText:SetText(timeText)
        row.expiryText:SetTextColor(unpack(timeColor))
        
        if not mail.wasRead then
            row.unreadBadge:Show()
        else
            row.unreadBadge:Hide()
        end
        
        -- Money display
        if mail.money > 0 then
            local gold = math.floor(mail.money / 10000)
            row.moneyText:SetText(string.format("|cffFFD700%dg|r", gold))
        elseif mail.cod > 0 then
            local codGold = math.floor(mail.cod / 10000)
            row.moneyText:SetText(string.format("|cffFF6666COD: %dg|r", codGold))
        else
            row.moneyText:SetText("")
        end
        
        -- Attachments
        local iconSize = GetAttachmentIconSize()
        local iconX = -10
        for i = 1, 3 do
            local slot = row.attachSlots[i]
            if mail.attachments[i] then
                slot:SetSize(iconSize, iconSize)
                slot.texture:SetTexture(mail.attachments[i].texture)
                if mail.attachments[i].count > 1 then
                    slot.countText:SetText(mail.attachments[i].count)
                else
                    slot.countText:SetText("")
                end
                slot:ClearAllPoints()
                slot:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", iconX - (mail.money > 0 or mail.cod > 0) and 60 or 10, 5)
                slot:Show()
                iconX = iconX - iconSize - 2
            else
                slot:Hide()
            end
        end
        
        if mail.extraCount > 0 then
            row.extraText:SetText("+" .. mail.extraCount)
            row.extraText:ClearAllPoints()
            row.extraText:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", iconX - 2, 5)
        else
            row.extraText:SetText("")
        end
        
        -- Actions
        row.takeButton:SetScript("OnClick", function() TakeMailItems(mail.index) end)
        row.deleteButton:SetScript("OnClick", function() DeleteMail(mail.index) end)
        row:SetScript("OnClick", function()
            WithErrorGuard(function()
                -- Open the mail in WoW's native mail reader
                if InboxFrame_OnClick then
                    InboxFrame_OnClick(mail.index)
                end
                -- Also mark it as read
                if GetInboxText then
                    GetInboxText(mail.index)
                end
            end)
        end)
        
        table.insert(activeRowList, row)
        yOffset = yOffset + ROW_HEIGHT
    end
    
    self.scrollChild:SetHeight(math.max(yOffset, 1))
end

function Letters:RefreshIconSize()
    self:RefreshList()
end

function Letters:OpenAllMail()
    OpenAllMail()
end

function Letters:OnLoad() end

function Letters:OnMailboxOpen()
    -- Refresh is handled by MailView:Show()
end

function Letters:OnInboxUpdate()
    -- Triggered when server sends inbox data
    self:RefreshList()
end

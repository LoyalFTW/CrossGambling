local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG

CGChat = {} 

local addonObject = CrossGambling

local function GetFontSize()
    if CrossGambling and CrossGambling.db and CrossGambling.db.global then
        return CrossGambling.db.global.chatFontSize or CrossGambling.db.global.fontvalue or 12
    end
    return 12
end

local function GetFontColor()
    if CrossGambling and CrossGambling.db and CrossGambling.db.global and CrossGambling.db.global.colors then
        local fc = CrossGambling.db.global.colors.chatFontColor or CrossGambling.db.global.colors.fontColor
        return fc.r, fc.g, fc.b
    end
    return 1, 1, 1
end

function CGChat:BuildChatPanel(parentFrame, game, backdropApplyFn, sideColorApplyFn)
    local addon = addonObject
    local savedSize = addon.db.global.slickChatSize
    local width = math.max(180, math.min(800, tonumber(savedSize.width) or 220))
    local height = math.max(140, math.min(800, tonumber(savedSize.height) or parentFrame:GetHeight()))

    local CGRightMenu = CreateFrame("Frame", "CGRightMenuChat", parentFrame, "BackdropTemplate")
    CGRightMenu:SetPoint("TOPLEFT", parentFrame, "TOPRIGHT", 5, 0)
    CGRightMenu:SetSize(width, height)
    CGRightMenu:SetResizable(true)
    CGRightMenu:SetResizeBounds(180, 140, 800, 800)
    if sideColorApplyFn then sideColorApplyFn(CGRightMenu) end
    CGRightMenu:Hide()

    local function stopSizing(panel)
        if not panel.isSizing then return end
        panel:StopMovingOrSizing()
        panel.isSizing = false
        savedSize.width, savedSize.height = panel:GetSize()
        if panel.resizeDocked then
            panel:ClearAllPoints()
            panel:SetPoint("TOPLEFT", parentFrame, "TOPRIGHT", 5, 0)
        end
        panel.resizeDocked = nil
    end

    CGRightMenu:SetScript("OnSizeChanged", function(panel, width, height)
        if panel.isSizing then savedSize.width, savedSize.height = width, height end
    end)
    CGRightMenu:SetScript("OnHide", function(self)
        stopSizing(self)
    end)
    addon:EnableSidePanelDrag(CGRightMenu, parentFrame, "RIGHT", 5, 0)

    local header = CGTheme:CreateHeader(CGRightMenu, L["Chat_Chat"])

    local textField = CreateFrame("ScrollingMessageFrame", nil, CGRightMenu)
    textField:SetPoint("TOPLEFT",     header, "BOTTOMLEFT",  4,  -5)
    textField:SetPoint("BOTTOMRIGHT", CGRightMenu, "BOTTOMRIGHT", -4, 30)
    textField:SetFont(CGTheme:GetFontPath(), GetFontSize(), CGTheme:GetFontFlags())
    textField:SetFading(false)
    textField:SetJustifyH("LEFT")
    textField:SetMaxLines(50)
    textField:SetScript("OnMouseWheel", function(self, delta)
        if delta == 1 then self:ScrollUp() else self:ScrollDown() end
    end)
    CGRightMenu.TextField = textField

    local PLACEHOLDER = L["Chat_TypeHere"]

    local CGChatBox = CreateFrame("EditBox", "CGChatBoxFrame", CGRightMenu, "BackdropTemplate")
    CGChatBox:SetPoint("BOTTOMLEFT",  CGRightMenu, "BOTTOMLEFT",  5, 6)
    CGChatBox:SetPoint("BOTTOMRIGHT", CGRightMenu, "BOTTOMRIGHT", -48, 6)
    CGChatBox:SetHeight(22)
    CGChatBox:SetAutoFocus(false)
    CGChatBox:SetTextInsets(4, 4, 0, 0)
    if sideColorApplyFn then sideColorApplyFn(CGChatBox) end
    CGTheme:RegisterFont(CGChatBox)
    CGChatBox:SetMaxLetters(55)
    CGChatBox:SetText(PLACEHOLDER)

    CGChatBox:SetScript("OnEditFocusGained", function(self)
        if self:GetText() == PLACEHOLDER then self:SetText("") end
    end)
    CGChatBox:SetScript("OnEditFocusLost", function(self)
        if self:GetText() == "" then self:SetText(PLACEHOLDER) end
    end)
    CGChatBox:SetScript("OnEscapePressed", function(self)
        self:SetText(PLACEHOLDER)
        self:ClearFocus()
    end)
    CGChatBox:SetScript("OnEnterPressed", function(self)
        local message = self:GetText()
        if message ~= "" and message ~= PLACEHOLDER then
            local playerName     = addon:GetUnitPlayerName("player")
            local playerColor    = "|c" .. RAID_CLASS_COLORS[select(2, UnitClass("player"))].colorStr
            local r, g, b        = GetFontColor()
            local formatted      = string.format("[%s]|r: |cFF%02x%02x%02x%s", playerName, math.floor(r*255), math.floor(g*255), math.floor(b*255), message)
            local withPlayerInfo = string.format("%s:%s", playerColor .. playerName, formatted)
            addon:SendMsg("CHAT_MSG", withPlayerInfo)
            self:SetText("")
            self:ClearFocus()
        end
    end)

    local sendButton = CreateFrame("Button", nil, CGRightMenu, "BackdropTemplate")
    sendButton:SetSize(24, 22)
    sendButton:SetPoint("LEFT", CGChatBox, "RIGHT", 4, 0)
    sendButton:SetNormalFontObject("GameFontNormal")
    sendButton:SetText(">")
    if backdropApplyFn then backdropApplyFn(sendButton) end
    sendButton:SetScript("OnClick", function()
        CGChatBox:GetScript("OnEnterPressed")(CGChatBox)
    end)

    local resizeGrip = CreateFrame("Button", nil, CGRightMenu)
    resizeGrip:SetSize(16, 16)
    resizeGrip:SetPoint("BOTTOMRIGHT", CGRightMenu, "BOTTOMRIGHT", -3, 3)
    resizeGrip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
    resizeGrip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
    resizeGrip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
    resizeGrip:SetScript("OnMouseDown", function(_, button)
        if button ~= "LeftButton" or CGRightMenu.isMoving then return end
        local point, relativeTo, relativePoint = CGRightMenu:GetPoint(1)
        CGRightMenu.resizeDocked = point == "TOPLEFT" and relativeTo == parentFrame and relativePoint == "TOPRIGHT"
        CGRightMenu:SetScript("OnUpdate", nil)
        CGRightMenu.isSizing = true
        CGRightMenu:StartSizing("BOTTOMRIGHT")
    end)
    resizeGrip:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then stopSizing(CGRightMenu) end
    end)
    resizeGrip:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(L["Chat_ResizeChat"])
        GameTooltip:Show()
    end)
    resizeGrip:SetScript("OnLeave", function() GameTooltip:Hide() end)

    CGRightMenu.ChatBox = CGChatBox

    CGChat.RightMenu = CGRightMenu
    CGChat.TextField = textField
    CGChat.ChatBox   = CGChatBox
    CrossGambling.CGRightMenu = CGRightMenu

    return CGRightMenu
end

function CGChat:RefreshFont()
    if self.TextField then
        self.TextField:SetFont(CGTheme:GetFontPath(), GetFontSize(), CGTheme:GetFontFlags())
    end
end

function CGChat:SetFontSize(value)
    if CrossGambling and CrossGambling.db and CrossGambling.db.global then
        CrossGambling.db.global.chatFontSize = value
        CrossGambling.db.global.fontvalue = value
    end
    self:RefreshFont()
end

function CGChat:BuildToggleButton(headerFrame, panel, backdropApplyFn, game)
    local btn = CreateFrame("Button", nil, headerFrame, "BackdropTemplate")
    btn:SetSize(22, headerFrame:GetHeight())
    btn:SetPoint("TOPRIGHT", headerFrame, "TOPRIGHT", 0, 0)
    btn:SetFrameLevel(headerFrame:GetFrameLevel() + 3)
    btn:SetText(">")
    btn:SetNormalFontObject("GameFontNormal")
    if backdropApplyFn then backdropApplyFn(btn) end

    local function refresh()
        local shown = panel:IsShown()
        btn:SetText(shown and "<" or ">")
        if game then game.chatframeOption = not shown end
    end
    btn:RegisterForClicks("LeftButtonUp")
    btn:SetScript("OnClick", function()
        panel:SetShown(not panel:IsShown())
        refresh()
    end)
    panel:HookScript("OnShow", refresh)
    panel:HookScript("OnHide", refresh)
    refresh()

    CGChat.ToggleButton = btn
    return btn
end

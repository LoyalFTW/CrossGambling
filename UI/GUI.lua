local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG
local Foundry = _G.Foundry_1_0

local addonObject = CrossGambling
local playerNameColor = "|c" .. RAID_CLASS_COLORS[select(2, UnitClass("player"))].colorStr
local frameColor  = CGTheme._frameColor
local buttonColor = CGTheme._buttonColor
local sideColor   = CGTheme._sideColor
local fontColor   = CGTheme._fontColor
local BtnClr  = CGTheme._btnFrames
local SideClr = CGTheme._sideFrames

local ButtonColors = function(self)
    if not self.SetBackdrop then Mixin(self, BackdropTemplateMixin) end
    CGTheme:StyleRounded(self, 4)
    CGTheme:RegisterBtn(self)
    CGTheme:RegisterBorder(self)
end

local SideColor = function(self)
    if not self.SetBackdrop then Mixin(self, BackdropTemplateMixin) end
    CGTheme:StyleRounded(self, self:GetObjectType() == "EditBox" and 4 or 7)
    CGTheme:RegisterSide(self)
    CGTheme:RegisterBorder(self)
end

local function StyleSlickScrollBar(scrollFrame)
    if not scrollFrame then return end

    local bar = scrollFrame.ScrollBar or _G[(scrollFrame:GetName() or "") .. "ScrollBar"]
    if not bar then return end

    local function HideTexture(texture)
        if texture then
            texture:SetTexture(nil)
            texture:SetAlpha(0)
        end
    end

    HideTexture(bar.Background)
    HideTexture(bar.Track)
    HideTexture(bar.Top)
    HideTexture(bar.Middle)
    HideTexture(bar.Bottom)
    if bar.SetBackdrop then
        bar:SetBackdrop(nil)
    end

    local up = bar.ScrollUpButton or bar.ScrollUp or _G[(bar:GetName() or "") .. "ScrollUpButton"]
    local down = bar.ScrollDownButton or bar.ScrollDown or _G[(bar:GetName() or "") .. "ScrollDownButton"]

    local function StyleArrow(btn, text)
        if not btn then return end
        btn:SetNormalTexture("")
        btn:SetPushedTexture("")
        btn:SetDisabledTexture("")
        btn:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
        if not btn._cgArrow then
            btn._cgArrow = btn:CreateFontString(nil, "OVERLAY", "GameFontNormal")
            btn._cgArrow:SetAllPoints()
            btn._cgArrow:SetJustifyH("CENTER")
            btn._cgArrow:SetJustifyV("MIDDLE")
            if CGTheme and CGTheme.RegisterFont then CGTheme:RegisterFont(btn._cgArrow) end
        end
        btn._cgArrow:SetText(text)
    end

    StyleArrow(up, "^")
    StyleArrow(down, "v")

    local thumb = bar.ThumbTexture or bar.thumbTexture or _G[(bar:GetName() or "") .. "ThumbTexture"]
    if not thumb and bar.GetThumbTexture then
        thumb = bar:GetThumbTexture()
    end
    if thumb then
        thumb:SetTexture("Interface\\Buttons\\WHITE8X8")
        thumb:SetVertexColor(CGTheme._buttonColor.r, CGTheme._buttonColor.g, CGTheme._buttonColor.b, 0.95)
    end

    if not bar._cgTrack then
        bar._cgTrack = bar:CreateTexture(nil, "BACKGROUND")
        bar._cgTrack:SetPoint("TOP", bar, "TOP", 0, -14)
        bar._cgTrack:SetPoint("BOTTOM", bar, "BOTTOM", 0, 14)
        bar._cgTrack:SetWidth(6)
    end
    bar._cgTrack:SetColorTexture(0, 0, 0, 0.35)
end

local function GetAddonRef()
    return addonObject
end

local function GetAuditRetentionOptionsLocal()
    return GetAddonRef():GetAuditRetentionOptions()
end

local function GetAuditRetentionValueLocal()
    return GetAddonRef():GetAuditRetentionValue()
end

local function SetAuditRetentionLocal(retention)
    GetAddonRef():SetAuditRetention(retention)
end

local function RefreshAuditLogLocal(filter)
    GetAddonRef():RefreshAuditFrame(filter)
end
local CrossGamblingUI

function CrossGambling:toggleUi()
	self:BuildUI()
	if not CrossGamblingUI then return end
	if (CrossGamblingUI:IsVisible()) then
		CrossGamblingUI:Hide()
	else
		LoadColor()
		CrossGamblingUI:Show()
	end
end

function CrossGambling:ShowSlick(info)
	self:BuildUI()
	if not CrossGamblingUI then return end
	CrossGamblingUI:Show()
	LoadColor()
end

function CrossGambling:HideSlick(info)
	self:BuildUI()
	if not CrossGamblingUI then return end
	if (CrossGamblingUI:IsVisible()) then
		CrossGamblingUI:Hide()
	end
end

function CrossGambling:DrawMainEvents()
    local theme = self.db and self.db.global and self.db.global.theme or "Slick"
    local isSlick = (theme == "Slick")
    local frameName = isSlick and "CrossGamblingSlick" or "CrossGamblingClassic"
    local frameTemplate = isSlick and "BackdropTemplate" or "InsetFrameTemplate"
    local mainWidth, mainHeight = isSlick and 248 or 320, isSlick and 218 or 195
    local controlWidth = isSlick and (mainWidth - 22) / 2 or 150
    local controlHeight = isSlick and 27 or 28

    CrossGamblingUI = CreateFrame("Frame", frameName, UIParent, frameTemplate)
CrossGamblingUI:SetSize(mainWidth, mainHeight)
CrossGamblingUI:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
if isSlick then
    CGTheme:StyleRounded(CrossGamblingUI, 8)
end
CrossGamblingUI:SetResizable(true)
self.db.global.scale = self.db.global.scale
CrossGamblingUI:SetScale(self.db.global.scale)
Foundry.Window:Attach(CrossGamblingUI, {
    handle = CrossGamblingUI,
    geometry = self.db.global.slickPosition,
    default = {"CENTER", "CENTER", 0, 0},
})
CrossGamblingUI:Hide()
if isSlick then
    CGTheme:RegisterMain(CrossGamblingUI)
end
CGTheme:Init()

local MainHeader = CreateFrame("Frame", nil, CrossGamblingUI, frameTemplate)
MainHeader:SetSize(isSlick and mainWidth - 8 or mainWidth, isSlick and 24 or 21)
MainHeader:SetPoint("TOPLEFT", CrossGamblingUI, isSlick and 4 or 0, isSlick and -4 or 0)
MainHeader:EnableMouse(false)
if isSlick then
    local dragGrip = CreateFrame("Frame", nil, MainHeader)
    dragGrip:SetSize(40, MainHeader:GetHeight())
    dragGrip:SetPoint("CENTER", MainHeader, "CENTER", 0, 0)
    dragGrip:SetFrameLevel(MainHeader:GetFrameLevel() + 1)
    dragGrip:EnableMouse(true)
    local startDrag = CrossGamblingUI:GetScript("OnDragStart")
    local stopDrag = CrossGamblingUI:GetScript("OnDragStop")
    local draggingHeader = false
    local function finishDrag()
        if not draggingHeader then return end
        draggingHeader = false
        dragGrip:SetScript("OnUpdate", nil)
        stopDrag()
    end
    dragGrip:SetScript("OnMouseDown", function(frame, button)
        if button ~= "LeftButton" or draggingHeader then return end
        draggingHeader = true
        startDrag()
        frame:SetScript("OnUpdate", function()
            if not IsMouseButtonDown("LeftButton") then finishDrag() end
        end)
    end)
    dragGrip:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then finishDrag() end
    end)
    dragGrip:SetScript("OnHide", finishDrag)
    for i = -1, 1 do
        local grip = dragGrip:CreateTexture(nil, "ARTWORK")
        grip:SetSize(3, 3)
        grip:SetPoint("CENTER", dragGrip, "CENTER", i * 7, 0)
        CGTheme:RegisterDivider(grip)
    end
    local divider = MainHeader:CreateTexture(nil, "ARTWORK")
    divider:SetPoint("BOTTOMLEFT", MainHeader, "BOTTOMLEFT", 6, -2)
    divider:SetPoint("BOTTOMRIGHT", MainHeader, "BOTTOMRIGHT", -6, -2)
    divider:SetHeight(1)
    CGTheme:RegisterDivider(divider)
end

local MainMenu = CreateFrame("Frame", nil, CrossGamblingUI)
MainMenu:SetPoint("TOPLEFT", CrossGamblingUI, "TOPLEFT", 0, isSlick and -30 or -21)
MainMenu:SetPoint("BOTTOMRIGHT", CrossGamblingUI, "BOTTOMRIGHT", 0, isSlick and 23 or 15)
MainMenu:EnableMouse(false)

local OptionsButton = CreateFrame("Frame", nil, CrossGamblingUI, frameTemplate)
OptionsButton:SetSize(CrossGamblingUI:GetSize(), 21)
OptionsButton:SetPoint("TOPLEFT", CrossGamblingUI, "TOPRIGHT", 10, 0)
OptionsButton:EnableMouse(false)
OptionsButton:Hide()

local CGMainMenu = CreateFrame("Button", nil, MainHeader, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGMainMenu:SetSize(isSlick and 74 or 100, isSlick and 24 or 21)
CGMainMenu:SetPoint("TOPLEFT", MainHeader, "TOPLEFT", isSlick and 26 or 30, 0)
CGMainMenu:SetFrameStrata("MEDIUM")
CGMainMenu:SetText(L["MainWindow_Ledger"])
CGMainMenu:SetNormalFontObject("GameFontNormal")
if isSlick then ButtonColors(CGMainMenu) end
CGMainMenu:SetScript("OnClick", function(self)
    CrossGambling:ShowPaymentLedger()
end)

local MainFooter = CreateFrame("Button", nil, CrossGamblingUI, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
MainFooter:SetSize(isSlick and mainWidth - 8 or mainWidth, isSlick and 19 or 15)
MainFooter:SetPoint("BOTTOMLEFT", CrossGamblingUI, isSlick and 4 or 0, isSlick and 4 or 0)
MainFooter:SetText("CrossGambling | Jay@Illidan")
MainFooter:SetNormalFontObject("GameFontNormal")
if isSlick then
    MainFooter:SetText("Cross|cffff8c21Gambling|r | Jay@Illidan")
    CGTheme:RegisterFont(MainFooter:GetFontString())
end

local CGOptionsBtn = CreateFrame("Button", nil, MainHeader, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGOptionsBtn:SetSize(isSlick and 74 or 100, isSlick and 24 or 21)
CGOptionsBtn:SetPoint("TOPRIGHT", MainHeader, "TOPRIGHT", isSlick and -26 or -25, 0)
CGOptionsBtn:SetFrameStrata("MEDIUM")
CGOptionsBtn:SetText(L["MainWindow_Options"])
CGOptionsBtn:SetNormalFontObject("GameFontNormal")
if isSlick then ButtonColors(CGOptionsBtn) end
CGOptionsBtn:SetScript("OnClick", function(self)
    CGOptions:Toggle()
end)

local GCchatMethod = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
GCchatMethod:SetSize(controlWidth, controlHeight)
GCchatMethod:SetPoint("TOPLEFT", MainHeader, "BOTTOMLEFT", isSlick and 4 or 5, isSlick and -9 or -2)
GCchatMethod.channel = self.game.chatMethod
GCchatMethod:SetText(self:GetChannelDisplayName(GCchatMethod.channel))
GCchatMethod:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(GCchatMethod)
    GCchatMethod:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = GCchatMethod:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    GCchatMethod:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    GCchatMethod:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end
GCchatMethod:SetScript("OnClick", function()
    self:chatMethod()
    GCchatMethod.channel = self.game.chatMethod
    GCchatMethod:SetText(self:GetChannelDisplayName(GCchatMethod.channel))
end)

local CGGameMode = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGGameMode:SetSize(controlWidth, controlHeight)
CGGameMode:SetPoint("TOPRIGHT", MainHeader, "BOTTOMRIGHT", -4, isSlick and -9 or -2)
CGGameMode.mode = self.game.mode
CGGameMode:SetText(self:GetModeDisplayName(CGGameMode.mode))
CGGameMode:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGGameMode)
    CGGameMode:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGGameMode:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGGameMode:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGGameMode:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end
CGGameMode:SetScript("OnClick", function()
    if IsShiftKeyDown() then
        self:PostModeRules()
    else
        self:changeGameMode()
        CGGameMode.mode = self.game.mode
        CGGameMode:SetText(self:GetModeDisplayName(CGGameMode.mode))
        self:RefreshGameModeTooltip(CGGameMode)
    end
end)
self:AttachGameModeTooltip(CGGameMode)

local CGEditBox = CreateFrame("EditBox", nil, MainMenu, isSlick and "BackdropTemplate" or "InputBoxTemplate")
CGEditBox:SetPoint("TOPLEFT",  GCchatMethod, "BOTTOMLEFT",  0, isSlick and -6 or -2)
CGEditBox:SetPoint("TOPRIGHT", CGGameMode,   "BOTTOMRIGHT", 0, isSlick and -6 or -2)
CGEditBox:SetHeight(22)
CGEditBox:SetAutoFocus(false)
CGEditBox:SetTextInsets(10, 10, 5, 5)
CGEditBox:SetMaxLetters(self:IsForeverClient() and 7 or 6)
CGEditBox:SetJustifyH("CENTER")
if isSlick then
    SideColor(CGEditBox)
    CGTheme:RegisterFont(CGEditBox)
end
CGEditBox:SetText(tostring(self:GetConfiguredWagerAmount()))
self.wagerInput = CGEditBox
self:AttachWagerCurrency(CGEditBox, MainMenu, CGGameMode, isSlick and ButtonColors or nil)
CGEditBox:SetScript("OnEnterPressed", function(box)
    CrossGambling:SetWager(box:GetText())
    box:ClearFocus()
end)
CGEditBox:SetScript("OnTextChanged", function(box, userInput)
    if userInput and not CrossGambling:IsForeverClient() then
        local value = tonumber(box:GetText())
        if value then CrossGambling.db.global.wager = CrossGambling:ValidateWager(value) or CrossGambling.db.global.wager end
    end
end)
CGEditBox:SetScript("OnEditFocusLost", function(box)
    CrossGambling:SetWager(box:GetText())
end)

local CGLastCall
local CGStartRoll
local CGEnter

local CGAcceptOnes = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGAcceptOnes:SetSize(controlWidth, controlHeight)
if isSlick then
    CGAcceptOnes:SetPoint("TOPLEFT", CGEditBox, "BOTTOMLEFT", 0, -6)
else
    CGAcceptOnes:SetPoint("TOPLEFT", GCchatMethod, "BOTTOMLEFT", 0, -25)
end
CGAcceptOnes:SetText(L["MainWindow_NewGame"])
CGAcceptOnes:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGAcceptOnes)
    CGAcceptOnes:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGAcceptOnes:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGAcceptOnes:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGAcceptOnes:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end

local CGGuildPercent = CreateFrame("EditBox", nil, OptionsButton, "InputBoxTemplate")
CGGuildPercent:SetSize(isSlick and 100 or 140, 30)
if isSlick then
    CGGuildPercent:SetPoint("TOPRIGHT", CGOptionsBtn, "BOTTOMRIGHT", 25, -47)
else
    CGGuildPercent:SetPoint("TOPLEFT", CGOptionsBtn, -22, -85)
end
CGGuildPercent:SetAutoFocus(false)
CGGuildPercent:SetTextInsets(10, 10, 5, 5)
CGGuildPercent:SetMaxLetters(3)
CGGuildPercent:SetJustifyH("CENTER")
CGGuildPercent:SetText(self.db.global.houseCut)
self.guildPercentInput = CGGuildPercent
CGGuildPercent:SetScript("OnEnterPressed", function(self)
    CrossGambling:SetHouseCut(self:GetText())
    self:ClearFocus()
end)
CGGuildPercent:SetScript("OnEditFocusGained", function(self) self:HighlightText() end)
CGGuildPercent:SetScript("OnEditFocusLost", function(self)
    self:HighlightText(0, 0)
    CrossGambling:SetHouseCut(self:GetText())
end)

CGAcceptOnes:SetScript("OnClick", function()
    CGAcceptOnes:Disable()
    local gameReady = true

    if CGAcceptOnes:GetText() == L["MainWindow_HostGame"] then
        CGAcceptOnes:SetText(L["MainWindow_NewGame"])
    else
        self:SetWager(CGEditBox:GetText())
        self.game.mode = CGGameMode.mode
        self.game.chatMethod = GCchatMethod.channel
        self:SetHouseCut(CGGuildPercent:GetText())
        gameReady = self:HostNewGame()
    end

    CGAcceptOnes:Enable()
    if gameReady then
        CGLastCall:Enable()
        CGStartRoll:Enable()
        CGLastCall:SetAlpha(1)
        CGStartRoll:SetAlpha(1)
    else
        CGLastCall:Disable()
        CGStartRoll:Disable()
        CGLastCall:SetAlpha(0.4)
        CGStartRoll:SetAlpha(0.4)
    end
end)



CGLastCall = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGLastCall:SetSize(controlWidth, controlHeight)
CGLastCall:SetPoint("TOPLEFT", CGAcceptOnes, "BOTTOMLEFT", 0, isSlick and -5 or -3)
CGLastCall:SetText(L["MainWindow_LastCall"])
CGLastCall:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGLastCall)
    CGLastCall:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGLastCall:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGLastCall:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGLastCall:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end
CGLastCall:SetScript("OnClick", function()
    self:Announce(L["Chat_LastCallToEnter"])
end)

CGStartRoll = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGStartRoll:SetSize(controlWidth, controlHeight)
CGStartRoll:SetPoint("TOPLEFT", CGLastCall, "BOTTOMLEFT", 0, isSlick and -5 or -3)
CGStartRoll:SetText(L["MainWindow_StartRolling"])
CGStartRoll:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGStartRoll)
    CGStartRoll:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGStartRoll:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGStartRoll:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGStartRoll:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end
CGStartRoll:SetScript("OnClick", function()
    self:CGRolls()
    if CrossGambling.game.host and CrossGambling.game.state == "ROLL" then
        CGStartRoll:SetText(L[isSlick and "MainWindow_RemindPendingPlayersCompact" or "MainWindow_RemindPendingPlayers"])
    end
end)

CGEnter = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGEnter:SetSize(controlWidth, controlHeight)
if isSlick then
    CGEnter:SetPoint("TOPLEFT", CGAcceptOnes, "TOPRIGHT", 6, 0)
else
    CGEnter:SetPoint("TOPLEFT", CGGameMode, "BOTTOMLEFT", 0, -25)
end
CGEnter:SetText(L["MainWindow_Join"])
CGEnter:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGEnter)
    CGEnter:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGEnter:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGEnter:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGEnter:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end

local function CGEnter_UpdateJoinText()
    CGEnter:SetText(L["MainWindow_Join"])
end

CGEnter:SetScript("OnClick", function()
    local joinWord  = self.db.global.joinWord  or "1"
    local leaveWord = self.db.global.leaveWord or "-1"
    if CGEnter:GetText() == L["MainWindow_Leave"] then
        self:SendChat(leaveWord)
        CGEnter:SetText(L["MainWindow_Join"])
    else
        self:SendChat(joinWord)
        CGEnter:SetText(L["MainWindow_Leave"])
    end
end)

local CGRollMe = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGRollMe:SetSize(controlWidth, controlHeight)
CGRollMe:SetPoint("TOPLEFT", CGEnter, "BOTTOMLEFT", 0, isSlick and -5 or -3)
CGRollMe:SetText(L["MainWindow_RollMe"])
CGRollMe:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGRollMe)
    CGRollMe:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGRollMe:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGRollMe:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGRollMe:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end
CGRollMe:SetScript("OnClick", function()
  self:rollMe()
end)

local CGCloseGame = CreateFrame("Button", nil, MainMenu, isSlick and "BackdropTemplate" or "UIPanelButtonTemplate")
CGCloseGame:SetSize(controlWidth, controlHeight)
CGCloseGame:SetPoint("TOPLEFT", CGRollMe, "BOTTOMLEFT", 0, isSlick and -5 or -3)
CGCloseGame:SetText(L["Common_Close"])
CGCloseGame:SetNormalFontObject("GameFontNormal")
if isSlick then
    ButtonColors(CGCloseGame)
    CGCloseGame:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
    local highlight = CGCloseGame:GetHighlightTexture()
    highlight:SetBlendMode("ADD")
    highlight:SetAllPoints()

    CGCloseGame:SetScript("OnEnter", function(self)
        highlight:Show()
    end)

    CGCloseGame:SetScript("OnLeave", function(self)
        highlight:Hide()
    end)
end
local closeTarget = CrossGamblingUI
CGCloseGame:EnableMouse(true)
CGCloseGame:RegisterForClicks("LeftButtonUp")
CGCloseGame:SetScript("OnClick", function() closeTarget:Hide() end)



local width, height = CrossGamblingUI:GetSize()
local auditFrame = CreateFrame("Frame", "CrossGamblingAuditLogFrame", UIParent, "BackdropTemplate")
auditFrame:SetSize(width, height)
auditFrame:SetResizeBounds(width, height, 800, 800)
auditFrame:SetClampedToScreen(true)
auditFrame:EnableMouse(true)
auditFrame:SetMovable(true)
auditFrame:SetResizable(true)
auditFrame:RegisterForDrag("LeftButton")
auditFrame:SetScript("OnDragStart", auditFrame.StartMoving)
auditFrame:SetScript("OnDragStop", auditFrame.StopMovingOrSizing)
SideColor(auditFrame)
auditFrame:Hide()

local function AnchorAuditFrame()
    if auditFrame.auditRestoreLayout then return end
    auditFrame:ClearAllPoints()
    auditFrame:SetPoint("TOP", CrossGamblingUI, "BOTTOM", 0, -30)
end

AnchorAuditFrame()

local closeButton = CreateFrame("Button", nil, auditFrame, "UIPanelCloseButton")
closeButton:SetPoint("TOPRIGHT", -5, -5)
closeButton:SetScript("OnClick", function() auditFrame:Hide() end)

local resizeButton = CreateFrame("Button", nil, auditFrame)
resizeButton:SetSize(16, 16)
resizeButton:SetPoint("BOTTOMRIGHT", -4, 4)
resizeButton:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
resizeButton:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
resizeButton:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
resizeButton:SetScript("OnMouseDown", function(_, btn)
    if btn == "LeftButton" then
        auditFrame:StartSizing("BOTTOMRIGHT")
        auditFrame.isSizing = true
    end
end)
resizeButton:SetScript("OnMouseUp", function(_, btn)
    if btn == "LeftButton" then
        auditFrame:StopMovingOrSizing()
        auditFrame.isSizing = false
        auditFrame:UpdateLayout()
    end
end)

local title = auditFrame:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOP", 0, -10)
title:SetText(L["MainWindow_HistoryLog"])

local summaryText = auditFrame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
summaryText:SetPoint("TOPLEFT", 20, -30)
summaryText:SetPoint("TOPRIGHT", -20, -30)
summaryText:SetJustifyH("CENTER")
summaryText:SetText(L["MainWindow_0Entries"])

local searchBox = CreateFrame("EditBox", nil, auditFrame, "InputBoxTemplate")
searchBox:SetSize(200, 20)
searchBox:SetPoint("TOPLEFT", 20, -54)
searchBox:SetAutoFocus(false)

local retentionDays = GetAuditRetentionOptionsLocal()
local retentionCheckboxes = {}

local function OnRetentionChanged(self)
    for _, cb in pairs(retentionCheckboxes) do cb:SetChecked(false) end
    self:SetChecked(true)
    SetAuditRetentionLocal(self.days)
    RefreshAuditLogLocal(searchBox:GetText() or "")
end

local purgeButton = CreateFrame("Button", nil, auditFrame, "BackdropTemplate")
purgeButton:SetSize(80, 20) 
purgeButton:SetPoint("TOPLEFT", searchBox, "BOTTOMLEFT", 0, -10)
purgeButton:SetText(L["MainWindow_PurgeNow"])
purgeButton:SetNormalFontObject("GameFontNormalSmall") 
ButtonColors(purgeButton)
purgeButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlightHistory = purgeButton:GetHighlightTexture()
highlightHistory:SetBlendMode("ADD")
highlightHistory:SetAllPoints()
purgeButton:SetScript("OnClick", function()
    self:ConfirmPurgeAuditLog()
end)

local checkboxSize = 14
local spacing = 16 

for i, val in ipairs(retentionDays) do
    local cb = CreateFrame("CheckButton", nil, auditFrame, "UICheckButtonTemplate")
    cb:SetSize(checkboxSize, checkboxSize)

    if i == 1 then
        cb:SetPoint("LEFT", purgeButton, "RIGHT", 5, 0)
    else
        cb:SetPoint("LEFT", retentionCheckboxes[i - 1], "RIGHT", spacing, 0)
    end

    if cb.Text then cb.Text:Hide() end

    local label = cb:CreateFontString(nil, "OVERLAY", "GameFontNormalTiny")
    label:SetPoint("BOTTOM", cb, "TOP", 0, 1)
    label:SetText(type(val) == "number" and (val .. L["History_DaySuffix"]) or L["Common_Never"])

    cb.days = val
    cb:SetScript("OnClick", OnRetentionChanged)
    retentionCheckboxes[i] = cb
end

local scrollFrame = CreateFrame("ScrollFrame", nil, auditFrame, "UIPanelScrollFrameTemplate")
scrollFrame:ClearAllPoints()
scrollFrame:SetPoint("TOPLEFT", purgeButton, "BOTTOMLEFT", 0, -10)
scrollFrame:SetPoint("BOTTOMRIGHT", -35, 20)

local content = CreateFrame("Frame", nil, scrollFrame)
scrollFrame:SetScrollChild(content)
content._fontPool = {}
content._fontUsed = 0

auditFrame.searchBox = searchBox
auditFrame.scrollFrame = scrollFrame
auditFrame.content = content
auditFrame.summaryText = summaryText
local expandButton = CrossGambling:CreateAuditExpandButton(auditFrame, true)
ButtonColors(expandButton)
expandButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
expandButton:GetHighlightTexture():SetBlendMode("ADD")
expandButton:GetHighlightTexture():SetAllPoints()

function auditFrame:UpdateLayout()
    local width, height = self:GetSize()
    scrollFrame:SetWidth(width - 55)
    content:SetWidth(scrollFrame:GetWidth())
    if self:IsShown() then
        RefreshAuditLogLocal(searchBox:GetText())
    end
end
auditFrame:SetScript("OnSizeChanged", auditFrame.UpdateLayout)

searchBox:SetScript("OnTextChanged", function(self, userInput)
    GetAddonRef():QueueAuditSearchRefresh(self, userInput)
end)

local CGHistoryLog = CreateFrame("Button", nil, OptionsButton, "BackdropTemplate")
CGHistoryLog:SetSize(105, 14)
CGHistoryLog:SetPoint("TOPRIGHT", MainHeader, "BOTTOMRIGHT", -4, -2)
CGHistoryLog:SetText(L["MainWindow_HistoryLog"])
CGHistoryLog:SetNormalFontObject("GameFontNormal")
ButtonColors(CGHistoryLog)
CGHistoryLog:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlightHistory = CGHistoryLog:GetHighlightTexture()
highlightHistory:SetBlendMode("ADD")
highlightHistory:SetAllPoints()

CGHistoryLog:SetScript("OnEnter", function() highlightHistory:Show() end)
CGHistoryLog:SetScript("OnLeave", function() highlightHistory:Hide() end)
CGHistoryLog:SetScript("OnMouseDown", function()
    if auditFrame:IsShown() then
        auditFrame:Hide()
    else
        CrossGambling:PurgeOldAuditEntries()
        AnchorAuditFrame()
        auditFrame:Show()
        auditFrame:UpdateLayout()
        RefreshAuditLogLocal(auditFrame.searchBox:GetText())
    end
end)

    GetAddonRef().auditFrame = auditFrame

C_Timer.After(0.1, function()
    if not CrossGambling.db or not CrossGambling.db.global then
        return 
    end

    for _, cb in pairs(retentionCheckboxes) do
        if GetAuditRetentionValueLocal() == cb.days then
            cb:SetChecked(true)
        end
    end
end)




local CGClassic = CreateFrame("Button", nil, OptionsButton, "BackdropTemplate")
CGClassic:SetSize(105, 30)
CGClassic:SetPoint("TOPRIGHT", CGGuildPercent, "BOTTOMRIGHT", 0, -25)
CGClassic:SetText(L["MainWindow_ClassicTheme"])
CGClassic:SetNormalFontObject("GameFontNormal")
ButtonColors(CGClassic)
CGClassic:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlight = CGClassic:GetHighlightTexture()
highlight:SetBlendMode("ADD")
highlight:SetAllPoints()

CGClassic:SetScript("OnEnter", function(self)
    highlight:Show()
end)

CGClassic:SetScript("OnLeave", function(self)
    highlight:Hide()
end)
CGClassic:SetScript("OnClick", function()
	local current = self.db.global.theme or "Slick"
	if current == "Classic" then
		DEFAULT_CHAT_FRAME:AddMessage(L["MainWindow_AlreadyUsingClassicTheme"])
		return
	end
	self.uiBuilt = false
	CGTheme:Switch("Classic")
end)

local ChangeColorButton = CreateFrame("Button", nil, OptionsButton, "BackdropTemplate")
ChangeColorButton:SetSize(57.5, 30)
ChangeColorButton:SetPoint("BOTTOMLEFT", MainFooter, "BOTTOMLEFT", 0, 15)
ChangeColorButton:SetText(L["MainWindow_ButtonColor"])
ChangeColorButton:SetNormalFontObject("GameFontNormal")
ButtonColors(ChangeColorButton)
ChangeColorButton:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlight = ChangeColorButton:GetHighlightTexture()
highlight:SetBlendMode("ADD")
highlight:SetAllPoints()

ChangeColorButton:SetScript("OnEnter", function(self)
    highlight:Show()
end)

ChangeColorButton:SetScript("OnLeave", function(self)
    highlight:Hide()
end)
ChangeColorButton:SetScript("OnMouseUp", function() CGTheme:ChangeColor("buttons") end)

local ChangeColorSide = CreateFrame("Button", nil, OptionsButton, "BackdropTemplate")
ChangeColorSide:SetSize(ChangeColorButton:GetSize()) 
ChangeColorSide:SetPoint("BOTTOMLEFT", ChangeColorButton, "BOTTOMRIGHT", 0, 0) 
ChangeColorSide:SetText(L["MainWindow_SideColor"])
ChangeColorSide:SetNormalFontObject("GameFontNormal")
ButtonColors(ChangeColorSide)
ChangeColorSide:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlight = ChangeColorSide:GetHighlightTexture()
highlight:SetBlendMode("ADD")
highlight:SetAllPoints()

ChangeColorSide:SetScript("OnEnter", function(self)
    highlight:Show()
end)

ChangeColorSide:SetScript("OnLeave", function(self)
    highlight:Hide()
end)
ChangeColorSide:SetScript("OnMouseUp", function() CGTheme:ChangeColor("sidecolor") end)

local ChangeColorFrame = CreateFrame("Button", nil, OptionsButton, "BackdropTemplate")
ChangeColorFrame:SetSize(ChangeColorButton:GetSize()) 
ChangeColorFrame:SetPoint("BOTTOMLEFT", ChangeColorSide, "BOTTOMRIGHT", 0, 0) 
ChangeColorFrame:SetText(L["MainWindow_FrameColor"])
ChangeColorFrame:SetNormalFontObject("GameFontNormal")
ButtonColors(ChangeColorFrame)
ChangeColorFrame:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlight = ChangeColorFrame:GetHighlightTexture()
highlight:SetBlendMode("ADD")
highlight:SetAllPoints()

ChangeColorFrame:SetScript("OnEnter", function(self)
    highlight:Show()
end)

ChangeColorFrame:SetScript("OnLeave", function(self)
    highlight:Hide()
end)
ChangeColorFrame:SetScript("OnMouseUp", function() CGTheme:ChangeColor("frame") end)

local ChangeColorReset = CreateFrame("Button", nil, OptionsButton, "BackdropTemplate")
ChangeColorReset:SetSize(ChangeColorButton:GetSize())
ChangeColorReset:SetPoint("BOTTOMLEFT", ChangeColorFrame, "BOTTOMRIGHT", 0, 0) 
ChangeColorReset:SetText(L["MainWindow_ResetColors"])
ChangeColorReset:SetNormalFontObject("GameFontNormal")
ButtonColors(ChangeColorReset)
ChangeColorReset:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
local highlight = ChangeColorReset:GetHighlightTexture()
highlight:SetBlendMode("ADD")
highlight:SetAllPoints()

ChangeColorReset:SetScript("OnEnter", function(self)
    highlight:Show()
end)

ChangeColorReset:SetScript("OnLeave", function(self)
    highlight:Hide()
end)
ChangeColorReset:SetScript("OnMouseUp", function() CGTheme:ChangeColor("resetColors") end)

local cgRightMenu = CGChat:BuildChatPanel(
    CrossGamblingUI,
    self.game,
    ButtonColors,
    SideColor
)


local cgChatToggle = CGChat:BuildToggleButton(
    MainHeader,
    cgRightMenu,
    ButtonColors,
    self.game
)

local CGRightMenu = cgRightMenu
local scaleBar = CreateFrame("Frame", nil, CrossGamblingUI, "BackdropTemplate")
scaleBar:SetPoint("TOPLEFT", CrossGamblingUI, "BOTTOMLEFT", 4, 0)
scaleBar:SetPoint("TOPRIGHT", CrossGamblingUI, "BOTTOMRIGHT", -4, 0)
scaleBar:SetHeight(18)
SideColor(scaleBar)

local scaleLabel = scaleBar:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
scaleLabel:SetPoint("RIGHT", scaleBar, "RIGHT", -7, 0)
CGTheme:RegisterFont(scaleLabel)

local scaleSlider = CreateFrame("Slider", nil, scaleBar)
scaleSlider:SetPoint("LEFT", scaleBar, "LEFT", 8, 0)
scaleSlider:SetPoint("RIGHT", scaleBar, "RIGHT", -47, 0)
scaleSlider:SetHeight(14)
scaleSlider:SetOrientation("HORIZONTAL")
scaleSlider:EnableMouse(true)
local scaleTrack = scaleSlider:CreateTexture(nil, "BACKGROUND")
scaleTrack:SetPoint("LEFT", scaleSlider, "LEFT", 3, 0)
scaleTrack:SetPoint("RIGHT", scaleSlider, "RIGHT", -3, 0)
scaleTrack:SetHeight(2)
CGTheme:RegisterDivider(scaleTrack)
local scaleThumb = scaleSlider:CreateTexture(nil, "ARTWORK")
scaleThumb:SetSize(9, 12)
CGTheme:RegisterDivider(scaleThumb)
scaleSlider:SetThumbTexture(scaleThumb)
scaleSlider:SetMinMaxValues(100, 250)
scaleSlider:SetValueStep(1)
scaleSlider:SetObeyStepOnDrag(true)
local scalePercent = math.max(100, math.min(250, math.floor((tonumber(self.db.global.scale) or 1) * 100 + 0.5)))
scaleSlider:SetValue(scalePercent)
scaleLabel:SetText(scalePercent .. "%")
scaleSlider:SetScript("OnValueChanged", function(_, value)
    scaleLabel:SetText(math.floor(value + 0.5) .. "%")
end)
scaleSlider:SetScript("OnMouseUp", function(control)
    local value = math.floor(control:GetValue() + 0.5)
    self.db.global.scalevalue = value
    self.db.global.scale = value / 100
    CrossGamblingUI:SetScale(self.db.global.scale)
end)

local CGLeftMenu = CreateFrame("Frame", "CGLeftMenu", CrossGamblingUI, "BackdropTemplate")
CGLeftMenu:SetPoint("TOPRIGHT", CrossGamblingUI, "TOPLEFT", -5, 0)
CGLeftMenu:SetSize(300, mainHeight)
SideColor(CGLeftMenu)
CGLeftMenu:Show()

self:EnableSidePanelDrag(CGLeftMenu, CrossGamblingUI, "LEFT", 5, 0)
CGLeftMenu:Hide()

local boardHeader, CGLeftMenuHeader = CGTheme:CreateHeader(CGLeftMenu, L["GameBoard_GameBoard2"])
local boardContext = boardHeader:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
boardContext:SetPoint("RIGHT", boardHeader, "RIGHT", 0, 0)
boardContext:SetWidth(130)
boardContext:SetJustifyH("RIGHT")
boardContext:SetWordWrap(false)
CGLeftMenuHeader:ClearAllPoints()
CGLeftMenuHeader:SetPoint("LEFT", boardHeader, "LEFT", 0, 0)
CGLeftMenuHeader:SetPoint("RIGHT", boardContext, "LEFT", -8, 0)
CGTheme:RegisterFont(boardContext)

local CGMenuToggle = CreateFrame("Button", nil, MainHeader,  "BackdropTemplate")
CGMenuToggle:SetSize(22, MainHeader:GetHeight())
CGMenuToggle:SetPoint("TOPLEFT", MainHeader, "TOPLEFT", 0, 0)
CGMenuToggle:SetFrameLevel(MainHeader:GetFrameLevel() + 3)
CGMenuToggle:SetText("<")
CGMenuToggle:SetNormalFontObject("GameFontNormal")
ButtonColors(CGMenuToggle)
CGMenuToggle:RegisterForClicks("LeftButtonUp")
CGMenuToggle:SetScript("OnClick", function(self)
   if CGLeftMenu:IsShown() then
		CGLeftMenu:Hide()
		CGMenuToggle:SetText("<")
	else
		CGLeftMenu:Show()
		CGMenuToggle:SetText(">")
	end
end)

CrossGamblingGameBoard:Create(CrossGambling, CGLeftMenu, {
    header = CGLeftMenuHeader,
    headerContext = boardContext,
    width = 300,
    height = mainHeight,
    headerHeight = 28,
    rowHeight = 27,
    modernList = true,
    styleRow = function(row) CGTheme:RegisterBorder(row) end,
    styleScrollBar = StyleSlickScrollBar,
})


CGCall["PLAYER_ROLL"] = function(playerName, value)
    CrossGambling:QueueGameBoardRefresh()
end

CGCall["R_NewGame"] = function()
	CrossGambling:ClearCompletedGameBoard()
	CrossGambling:QueueGameBoardRefresh()
	CGEnter_UpdateJoinText()
	CGStartRoll:SetText(L["MainWindow_StartRolling"])
	CGEnter:Enable()
end

local function SetHostButtonsEnabled(enabled)
    local buttons = { CGAcceptOnes, CGLastCall, CGStartRoll }
    for i = 1, #buttons do
        if enabled then
            buttons[i]:Enable()
            buttons[i]:SetAlpha(1)
        else
            buttons[i]:Disable()
            buttons[i]:SetAlpha(0.4)
        end
    end
end

CGCall["DisableClient"] = function()
    CrossGambling:QueueGameBoardRefresh()
    SetHostButtonsEnabled(false)
    if CrossGambling.game.host then
        SetHostButtonsEnabled(true)
    end
end

CGCall["Disable_Join"] = function()
    CrossGambling:QueueGameBoardRefresh()
    CGEnter:Disable()
end

CGCall["GAME_OVER"] = function()
    CrossGambling:QueueGameBoardRefresh()
    SetHostButtonsEnabled(true)
    CGStartRoll:SetText(L["MainWindow_StartRolling"])
    CGEnter_UpdateJoinText()
    CGEnter:Enable()
end

if not CrossGambling.game.host and CrossGambling.game.state ~= "START" then
    CGCall["DisableClient"]()
end
if CrossGambling.game.state == "ROLL" then
    CGCall["Disable_Join"]()
end

end

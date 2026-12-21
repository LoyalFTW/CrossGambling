local _, ns = ...
local L = ns.L
local CrossGambling = ns.CG
local Foundry = _G.Foundry_1_0

local uiThemes = {
    "Classic",
    "Slick"
}

local themePreviews = {
    Classic = "Interface\\AddOns\\CrossGambling\\Media\\ClassicTheme.tga",
    Slick = "Interface\\AddOns\\CrossGambling\\Media\\SlickTheme.tga",
}

function CrossGambling:GetThemePreview(theme)
    return themePreviews[theme] or themePreviews.Slick
end

local function StylePickerFrame(frame, radius, fill, border)
    CGTheme:StyleRounded(frame, radius)
    CGTheme:SetFill(frame, fill.r, fill.g, fill.b)
    CGTheme:SetBorder(frame, border.r, border.g, border.b)
end

local function PickerText(parent, fontSize, label)
    local color = ns.slickColorDefaults.fontColor
    local fontString = parent:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    fontString:SetFont(CGTheme:GetFontPath(), fontSize, CGTheme:GetFontFlags())
    fontString:SetTextColor(color.r, color.g, color.b)
    fontString:SetText(label)
    return fontString
end

function CrossGambling:CreateThemeChoices(parent, width, height, previewSize, top, inset)
    local colors = ns.slickColorDefaults
    local selector = {cards = {}}

    function selector:SelectTheme(theme)
        self.selectedTheme = self.cards[theme] and theme or "Slick"
        for name, card in pairs(self.cards) do
            local selected = name == self.selectedTheme
            CGTheme:SetBorder(card, selected and 0.74 or colors.borderColor.r, selected and 0.77 or colors.borderColor.g, selected and 0.81 or colors.borderColor.b)
            CGTheme:SetFill(card, selected and 0.13 or colors.sideColor.r, selected and 0.14 or colors.sideColor.g, selected and 0.16 or colors.sideColor.b)
            card.title:SetTextColor(selected and 1 or 0.76, selected and 1 or 0.78, selected and 1 or 0.81)
        end
    end

    local function themeCard(theme, label, anchor, offset)
        local card = CreateFrame("Button", nil, parent, "BackdropTemplate")
        card:SetSize(width, height)
        card:EnableMouse(true)
        card:RegisterForClicks("LeftButtonUp")
        card:SetPoint(anchor, parent, anchor, offset, top)
        StylePickerFrame(card, 7, colors.sideColor, colors.borderColor)
        local title = PickerText(card, width >= 240 and 16 or 14, label)
        title:SetPoint("TOPLEFT", card, "TOPLEFT", 12, -12)
        local preview = card:CreateTexture(nil, "ARTWORK")
        preview:SetSize(previewSize, previewSize)
        preview:SetPoint("CENTER", card, "CENTER", 0, -10)
        preview:SetTexture(self:GetThemePreview(theme))
        card.title = title
        selector.cards[theme] = card
        card:SetScript("OnClick", function() selector:SelectTheme(theme) end)
    end

    themeCard("Classic", L["Mode_Classic"], "TOPLEFT", inset)
    themeCard("Slick", L["Theme_Slick"], "TOPRIGHT", -inset)
    selector:SelectTheme(self.db.global.theme)
    return selector
end

function CrossGambling:EnableSidePanelDrag(panel, parent, side, gap, yOffset)
    local left = side == "LEFT"
    local function snap()
        local edge = left and panel:GetRight() or panel:GetLeft()
        local expectedEdge = left and parent:GetLeft() or parent:GetRight()
        local top, parentTop = panel:GetTop(), parent:GetTop()
        if edge and expectedEdge and top and parentTop
            and math.abs(edge - expectedEdge - (left and -gap or gap)) <= 20
            and math.abs(top - parentTop - yOffset) <= 20 then
            panel:ClearAllPoints()
            panel:SetPoint(left and "TOPRIGHT" or "TOPLEFT", parent, left and "TOPLEFT" or "TOPRIGHT", left and -gap or gap, yOffset)
        end
    end
    local function stop()
        if not panel.isMoving then return end
        panel:StopMovingOrSizing()
        panel.isMoving = false
        panel:SetScript("OnUpdate", nil)
        snap()
    end
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:SetUserPlaced(true)
    panel:SetClampedToScreen(true)
    panel:SetScript("OnMouseDown", function(frame, button)
        if button == "LeftButton" and not frame.isMoving and not frame.isSizing then
            frame:StartMoving()
            frame.isMoving = true
            frame:SetScript("OnUpdate", function()
                if not IsMouseButtonDown("LeftButton") then stop() end
            end)
        end
    end)
    panel:SetScript("OnMouseUp", function(_, button)
        if button == "LeftButton" then stop() end
    end)
    panel:HookScript("OnHide", stop)
end

function CrossGambling:AttachWagerCurrency(input, parent, rightAnchor, styleButton)
    if not self:IsForeverClient() then return end

    local choices = {
        { value = "g", text = L["Currency_Gold"] },
        { value = "s", text = L["Currency_Silver"] },
        { value = "c", text = L["Currency_Copper"] },
    }
    local currencyButton = CreateFrame("Button", nil, parent, styleButton and "BackdropTemplate" or "UIPanelButtonTemplate")
    currencyButton:SetSize(80, 18)
    currencyButton:SetPoint("TOPRIGHT", rightAnchor, "BOTTOMRIGHT", 0, styleButton and -8 or -4)
    currencyButton:SetNormalFontObject("GameFontNormalSmall")
    currencyButton:SetDisabledFontObject("GameFontDisableSmall")
    if styleButton then styleButton(currencyButton) end
    input:SetPoint("TOPRIGHT", currencyButton, "TOPLEFT", -4, 2)

    local menu = self.wagerCurrencyMenu
    if not menu then
        menu = CreateFrame("Frame", "CGWagerCurrencyMenu", UIParent, "UIDropDownMenuTemplate")
        self.wagerCurrencyMenu = menu
    end
    currencyButton:SetScript("OnClick", function()
        ToggleDropDownMenu(1, nil, menu, currencyButton, 0, 0)
    end)

    local function refresh()
        for _, choice in ipairs(choices) do
            if choice.value == self:GetWagerCurrency() then
                currencyButton:SetText(choice.text .. "  v")
                return
            end
        end
    end

    UIDropDownMenu_Initialize(menu, function(_, level)
        for _, choice in ipairs(choices) do
            local value = choice.value
            local info = UIDropDownMenu_CreateInfo()
            info.text = choice.text
            info.checked = self:GetWagerCurrency() == value
            info.func = function()
                if self.game.state ~= "START" then return end
                self.db.global.wagerCurrency = value
                self:SetWager(input:GetText())
                refresh()
            end
            UIDropDownMenu_AddButton(info, level)
        end
    end, "MENU")
    refresh()
    self.wagerCurrencyButton = currencyButton
    self.wagerControlsEditable = nil
    self:RefreshWagerControls()
end

function CrossGambling:RefreshWagerControls()
    if not self.wagerCurrencyButton then return end
    local editable = self.game.state == "START"
    if self.wagerControlsEditable == editable then return end
    self.wagerControlsEditable = editable
    if editable then
        self.wagerInput:Enable()
        self.wagerCurrencyButton:Enable()
    else
        self.wagerInput:ClearFocus()
        self.wagerInput:Disable()
        self.wagerCurrencyButton:Disable()
    end
end

function CrossGambling:BuildUI()
    if self.uiBuilt then return end
    if self.db.global.themechoice == 1 then
        self:ShowThemePicker()
        return
    end
    if self.db.global.theme == uiThemes[1] then
        self:DrawMainEvents2()
    else
        self.db.global.theme = uiThemes[2]
        self:DrawMainEvents()
    end
    self.uiBuilt = true
end

function CrossGambling:ShowThemePicker()
    if self.themePickerFrame then
        self.themePickerFrame:Show()
        return
    end

    local colors = ns.slickColorDefaults
    local function button(parent, label, width, height)
        local btn = CreateFrame("Button", nil, parent, "BackdropTemplate")
        btn:SetSize(width, height)
        btn:EnableMouse(true)
        btn:RegisterForClicks("LeftButtonUp")
        StylePickerFrame(btn, 5, colors.buttonColor, colors.borderColor)
        local title = PickerText(btn, 13, label)
        title:SetPoint("CENTER", btn, "CENTER", 0, 0)
        btn:SetScript("OnEnter", function(frame)
            CGTheme:SetFill(frame, colors.buttonColor.r + 0.05, colors.buttonColor.g + 0.05, colors.buttonColor.b + 0.05)
        end)
        btn:SetScript("OnLeave", function(frame)
            CGTheme:SetFill(frame, colors.buttonColor.r, colors.buttonColor.g, colors.buttonColor.b)
        end)
        return btn
    end

    local picker = CreateFrame("Frame", "CrossGamblingThemePicker", UIParent, "BackdropTemplate")
    picker:SetSize(690, 420)
    picker:SetFrameStrata("DIALOG")
    StylePickerFrame(picker, 9, colors.frameColor, colors.frameBorderColor)
    Foundry.Window:Attach(picker, {
        handle = picker,
        geometry = self.db.global.themePickerPosition,
        default = {"CENTER", "CENTER", 0, 0},
    })
    self.themePickerFrame = picker

    local header = PickerText(picker, 20, "CrossGambling | " .. L["Options_ChooseYourTheme"])
    header:SetPoint("TOPLEFT", picker, "TOPLEFT", 20, -13)
    local subtext = PickerText(picker, 12, L["Options_ThemeSwitchesInstantlyNoReloadNeeded"])
    subtext:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, -5)
    subtext:SetTextColor(0.64, 0.66, 0.70)

    local selector = self:CreateThemeChoices(picker, 318, 300, 256, -62, 18)

    local function confirmChoice(theme)
        self.db.global.themechoice = 0
        picker:Hide()
        if not self.uiBuilt or self.db.global.theme ~= theme then
            CGTheme:Switch(theme)
        end
    end

    local confirmBtn = button(picker, L["Options_ApplyTheme"], 140, 30)
    confirmBtn:SetPoint("BOTTOMRIGHT", picker, "BOTTOMRIGHT", -18, 14)
    confirmBtn:SetScript("OnClick", function()
        confirmChoice(selector.selectedTheme)
    end)

    local closeBtn = button(picker, L["Common_Close"], 96, 30)
    closeBtn:SetPoint("RIGHT", confirmBtn, "LEFT", -8, 0)
    closeBtn:SetScript("OnClick", function()
        if self.db.global.themechoice == 1 then confirmChoice("Slick") else picker:Hide() end
    end)

    picker:SetScript("OnShow", function() selector:SelectTheme(self.db.global.theme) end)
    picker:Show()
end

function CrossGambling:ToggleGUI(info, isShowing)
    self:BuildUI()
    local method = isShowing and "Show" or "Hide"
    local theme = self.db.global.theme

    if theme == uiThemes[1] then
        CrossGambling[method .. "Classic"](CrossGambling)
    elseif theme == uiThemes[2] then
        CrossGambling[method .. "Slick"](CrossGambling)
    end
end
